--- Installs BeamJoy plugins from the server console : `bj plugin list`, `bj plugin install <id>`,
--- `bj plugin update <id>` and `bj plugin remove <id>`.
---
--- What can be installed comes from two places. The example plugins that ship inside BeamJoy
--- (api/example/) are copied out of this very folder, so they always match the BeamJoy running and
--- need no network at all. Everything else comes from the list at beamjoy.net/plugins.json, which
--- maps an id to a GitHub repository ; the plugin is taken from that repository's latest release.
---
--- The server console and the owners' Plugins tab (services/pluginStore.lua) only, deliberately : a
--- server plugin runs with the server's full rights (see api/README.md), so installing one is not
--- something a permission edit should hand out. BeamJoy does not review what a plugin does.
---
--- The downloading, unpacking and the swap with a backup are all in services_jobs, shared with the
--- updater : one job runs at a time, and the server thread never waits on it.

local M = {
    dependencies = { "services_jobs", "services_lang", "services_consoleCommands" },

    --- where the list lives : the same entries beamjoy.net/plugins/ shows
    LIST_URL = "https://beamjoy.net/plugins.json",
    --- the example plugins shipped inside BeamJoy, relative to this plugin's folder
    EXAMPLE_DIR = "/api/example",
    --- folders in Resources/Server a plugin may never be installed over
    RESERVED = { BeamJoyServer = true, BeamJoyServerHooks = true, BeamJoyData = true },
    --- files in Resources/Client a plugin may never install over, lower case
    RESERVED_CLIENT = { ["bj.zip"] = true },

    --- the last list beamjoy.net answered with (parseList)
    ---@type table[]?
    entries = nil,
    --- normalized id -> its latest release's tag, as far as this server looked
    ---@type table<string, string>
    latest = {},
    --- hears every message of the command running, when it came from the Plugins tab
    ---@type fun(key: string, vars: table?, isError: boolean?)?
    listener = nil,
}

-- MESSAGES ------------------------------------------------------------------------------------

---@param key string
---@param vars table?
---@param isError boolean?
local function reply(key, vars, isError)
    local text = services_lang.get(key):var(vars or {})
    if isError then LogWarn(text) else LogInfo(text) end
    if M.listener then M.listener(key, vars, isError) end
end

-- IDS -----------------------------------------------------------------------------------------

--- an id or a folder name reduced to what identifies it : "bj-hud-labels" and "BJHudLabels" both
--- become "bjhudlabels", so the site's ids and the folders inside BeamJoy match without a table
---@param s string
---@return string
local function normalizeId(s)
    return (tostring(s or ""):lower():gsub("[^%w]", ""))
end
M.normalizeId = normalizeId

--- an example's folder as the site spells its id : BJHudLabels -> bj-hud-labels
---@param folder string
---@return string
local function folderToId(folder)
    local rest = folder:gsub("^BJ", "")
    local words = {}
    for word in rest:gmatch("%u%l*") do words[#words + 1] = word:lower() end
    if #words == 0 then return normalizeId(folder) end
    return "bj-" .. table.concat(words, "-")
end
M.folderToId = folderToId

-- BUILT-IN EXAMPLES ---------------------------------------------------------------------------

--- the example plugins shipped inside this BeamJoy : a folder holding a main.lua, sorted by name
---@return {id: string, folder: string, path: string}[]
local function builtins()
    local root = BJSPluginPath .. M.EXAMPLE_DIR
    local found = {}
    local ok, dirs = pcall(FS.ListDirectories, root)
    if not ok or type(dirs) ~= "table" then return found end
    for _, folder in pairs(dirs) do
        local path = root .. "/" .. folder
        if services_jobs.isFile(path .. "/main.lua") then
            found[#found + 1] = { id = folderToId(folder), folder = folder, path = path }
        end
    end
    table.sort(found, function(a, b) return a.folder < b.folder end)
    return found
end
M.builtins = builtins

--- a plugin of that folder name is in Resources/Server already
---@param folder string
---@return boolean
local function installedFolder(folder)
    return FS.Exists(services_jobs.resourcesServer() .. "/" .. folder)
end
M.installedFolder = installedFolder

-- THE LIST ON BEAMJOY.NET ---------------------------------------------------------------------

--- reads what beamjoy.net/plugins.json answered. Anything but a version 1 list is refused whole
--- (a Cloudflare error page, a redirect, a newer format this BeamJoy doesn't know) ; a single
--- entry that doesn't check out is skipped, so one bad line doesn't hide the rest
---@param data any already parsed : a table, or whatever the json reader made of the answer
---@return {id: string, name: string, author: string, repo: string?, description: string?, thumbnail: string?}[]?
local function parseList(data)
    if type(data) ~= "table" or data.version ~= 1 or type(data.plugins) ~= "table" then
        return nil
    end
    local out, seen = {}, {}
    for _, entry in ipairs(data.plugins) do
        if type(entry) == "table" then
            local id = type(entry.id) == "string" and entry.id:match("^[%w%-]+$") or nil
            local name = type(entry.name) == "string" and #entry.name > 0 and entry.name or nil
            local author = type(entry.author) == "string" and #entry.author > 0 and entry.author or nil
            -- a repository is owner/repo and nothing else : a download URL is built from it, so
            -- nothing a shell would read may get in
            local repo = nil
            local repoOk = entry.repo == nil
            if type(entry.repo) == "string" then
                repo = entry.repo:match("^[%w%-]+/[%w%.%-_]+$")
                repoOk = repo ~= nil
            end
            -- how it installs, when not the usual way : `to = "serverRoot"` (the whole zip goes in
            -- the server folder) and `asset`, the release zip to take on each OS. An install this
            -- BeamJoy doesn't know leaves the entry out rather than installing it the wrong way
            local install, installOk = nil, entry.install == nil
            if type(entry.install) == "table" then
                local i = entry.install
                local to = i.to == nil and nil or (i.to == "serverRoot" and "serverRoot" or false)
                local asset, assetOk = nil, i.asset == nil
                if type(i.asset) == "table" then
                    local function zipName(v) return type(v) == "string" and v:match("^[%w%.%-_]+%.zip$") or nil end
                    asset = { windows = zipName(i.asset.windows), linux = zipName(i.asset.linux) }
                    assetOk = asset.windows ~= nil and asset.linux ~= nil
                end
                if to ~= false and assetOk then
                    install = { to = to, asset = asset }
                    installOk = true
                end
            end
            local key = id and normalizeId(id)
            if id and name and author and repoOk and installOk and not seen[key] then
                seen[key] = true
                -- for the Plugins tab only : a wrong one is left out, the plugin still installs. The
                -- picture is a path on beamjoy.net itself, never another site's address
                local description = type(entry.description) == "string" and #entry.description <= 700 and
                    entry.description:gsub("%c", " ") or nil
                local thumbnail = type(entry.thumbnail) == "string" and #entry.thumbnail <= 200 and
                    not entry.thumbnail:find("..", 1, true) and
                    entry.thumbnail:match("^/[%w_%-][%w%._%-/]*%.webp$") or nil
                out[#out + 1] = { id = id, name = name, author = author, repo = repo, install = install,
                    description = description, thumbnail = thumbnail }
            end
        end
    end
    return out
end
M.parseList = parseList

--- fetches the list ; `onDone` gets nil if anything went wrong (the built-ins still work)
---@param onDone fun(entries: {id: string, name: string, author: string, repo: string?}[]?)
local function fetchList(onDone)
    local curl = "curl -s -L --fail --max-time 30 -H " ..
        services_jobs.q("User-Agent: BeamJoy-Server") .. " -o list.json " ..
        services_jobs.q(M.LIST_URL)
    services_jobs.run({ dir = "plugins", timeout = services_jobs.SHORT_TIMEOUT, windows = {
        "if exist list.json del /q list.json",
        curl,
        "if errorlevel 1 (echo download> job.done) else (echo ok> job.done)",
    }, sh = {
        "rm -f list.json",
        "if " .. curl .. "; then echo ok > job.done; else echo download > job.done; fi",
    }, onDone = function(status)
        if status ~= "ok" then return onDone(nil) end
        local file = io.open(services_jobs.workDir("plugins") .. "/list.json", "r")
        local raw = file and file:read("*a")
        if file then file:close() end
        local ok, data = false, nil
        if type(raw) == "string" and #raw > 0 then ok, data = pcall(utils_json.parse, raw) end
        local entries = ok and parseList(data) or nil
        if entries then M.entries = entries end
        onDone(entries)
    end })
end
M.fetchList = fetchList

---@param entries table?
---@param key string a normalized id
---@return table?
local function findEntry(entries, key)
    for _, e in ipairs(entries or {}) do
        if normalizeId(e.id) == key then return e end
    end
    return nil
end
M.findEntry = findEntry

-- A RELEASE'S PACKAGE -------------------------------------------------------------------------

--- a download BeamJoy will fetch : this very repository's own releases, over https, a zip, and
--- nothing in it a shell would read. The same rule the updater uses for its own package
---@param url any
---@param repo string owner/repo, already checked by parseList
---@return boolean
local function assetUrlOk(url, repo)
    if type(url) ~= "string" or type(repo) ~= "string" then return false end
    if not url:match("^[%w%.%-_/:]+$") then return false end
    if url:sub(-4) ~= ".zip" then return false end
    local prefix = "https://github.com/" .. repo .. "/releases/download/"
    return #url > #prefix and url:sub(1, #prefix) == prefix
end
M.assetUrlOk = assetUrlOk

--- the latest release's tag and the zip to download, from GitHub's releases/latest answer : the
--- first zip, or the one called `wanted`
---@param data any already parsed
---@param repo string
---@param wanted string? the zip's name, when the list names one
---@return {tag: string, url: string}?
local function readRelease(data, repo, wanted)
    if type(data) ~= "table" then return nil end
    local tag = type(data.tag_name) == "string" and #data.tag_name > 0 and data.tag_name or nil
    if not tag then return nil end
    for _, asset in ipairs(type(data.assets) == "table" and data.assets or {}) do
        if type(asset) == "table" and type(asset.name) == "string" and
            asset.name:sub(-4) == ".zip" and assetUrlOk(asset.browser_download_url, repo) and
            (not wanted or asset.browser_download_url:match("[^/]+$") == wanted) then
            return { tag = tag, url = asset.browser_download_url }
        end
    end
    return nil
end
M.readRelease = readRelease

--- what a plugin's release zip has to look like. Three shapes are accepted : a whole server
--- distribution with `Resources/Server/<Folder>/` in it and at most one
--- `Resources/Client/<mod>.zip` ; BeamJoy's own release layout, `Server/<Folder>/` and at most one
--- `Client/<mod>.zip` beside it ; or a zip that is nothing but the plugin's folder. Whatever else
--- sits beside Resources/ is the distribution's own (its docs, tools, licence) and is left where it
--- is. Anything else is refused and named, rather than guessed at. The plugin's folder needs a
--- `.lua` file in it, any name : BeamMP loads every one in the folder, and `main.lua` is only the
--- convention BeamJoy's own examples follow. Nothing may point outside the unpacked folder
---@param entries string[] paths relative to the unpacked folder, directories ending in "/"
---@return {folder: string, client: string?}? , string? why not
local function layoutOf(entries)
    if type(entries) ~= "table" then return nil, "nothing was unpacked" end

    for _, raw in ipairs(entries) do
        if type(raw) ~= "string" or #raw == 0 then
            return nil, "the zip holds a name that can't be read"
        end
        if raw:find("%.%.") or raw:sub(1, 1) == "/" or raw:match("^%a:") or
            raw:find("\\", 1, true) then
            return nil, "the zip holds a path that points outside itself : " .. raw
        end
    end

    -- what is at the top, and whether each is a folder
    local topDirs, topFiles, seenTop = {}, {}, {}
    for _, raw in ipairs(entries) do
        local first = raw:match("^([^/]+)")
        if first and not seenTop[first] then
            seenTop[first] = true
            if raw == first then
                topFiles[#topFiles + 1] = first
            else
                topDirs[#topDirs + 1] = first
            end
        end
    end

    local function found()
        local names = {}
        for _, d in ipairs(topDirs) do names[#names + 1] = d .. "/" end
        for _, f in ipairs(topFiles) do names[#names + 1] = f end
        table.sort(names)
        return #names > 0 and table.concat(names, ", ") or "nothing"
    end

    local function childrenOf(prefix)
        local out, seen = {}, {}
        for _, raw in ipairs(entries) do
            if raw:sub(1, #prefix) == prefix then
                local child = raw:sub(#prefix + 1):match("^([^/]+)")
                if child and not seen[child] then
                    seen[child] = true
                    out[#out + 1] = child
                end
            end
        end
        return out
    end

    --- a folder BeamMP would load something from : at least one .lua directly in it
    local function hasLuaIn(folder)
        local at = folder .. "/"
        for _, raw in ipairs(entries) do
            if raw:sub(1, #at) == at then
                local rest = raw:sub(#at + 1)
                if not rest:find("/", 1, true) and rest:sub(-4) == ".lua" then return true end
            end
        end
        return false
    end

    --- `Server/<Folder>/` plus at most one `Client/<mod>.zip`, either at the top of the zip or
    --- inside its Resources/ folder
    ---@param prefix string "" or "Resources/"
    ---@return {folder: string, client: string?}? , string? why not
    local function shapeUnder(prefix)
        local kids = childrenOf(prefix .. "Server/")
        if #kids ~= 1 then
            return nil, string.format(
                "%sServer/ holds %d entries, it should hold the plugin's one folder", prefix, #kids)
        end
        local folder = prefix .. "Server/" .. kids[1]
        if not hasLuaIn(folder) then
            return nil, folder .. " has no .lua file in it"
        end
        local zips = {}
        for _, raw in ipairs(entries) do
            if raw:sub(1, #prefix) == prefix and
                raw:sub(#prefix + 1):match("^Client/[^/]+%.zip$") then
                zips[#zips + 1] = raw
            end
        end
        if #zips > 1 then
            return nil, prefix ..
                "Client/ holds more than one zip, it should hold the one client mod"
        end
        -- the name becomes a file in Resources/Client, so it has to be a plain one
        if zips[1] and not zips[1]:sub(#prefix + 1):match("^Client/[%w_%-]+%.zip$") then
            return nil, zips[1] .. " is not a name a client mod can be installed under " ..
                "(letters, digits, _ and - only)"
        end
        return { folder = folder, client = zips[1] }
    end

    -- a whole server distribution : the plugin is under Resources/, the rest isn't ours to touch
    if seenTop["Resources"] then
        local inside = false
        for _, k in ipairs(childrenOf("Resources/")) do
            if k == "Server" then inside = true end
        end
        if not inside then
            return nil, "the zip has a Resources/ folder with no Resources/Server/ in it"
        end
        return shapeUnder("Resources/")
    end

    if seenTop["Server"] then
        return shapeUnder("")
    end

    if #topFiles > 0 or #topDirs ~= 1 then
        return nil, "the zip should hold Resources/Server/<the plugin's folder>/, or " ..
            "Server/<the plugin's folder>/, or be that folder. It holds : " .. found()
    end
    local folder = topDirs[1]
    if not hasLuaIn(folder) then
        return nil, folder .. " has no .lua file in it"
    end
    return { folder = folder, client = nil }
end
M.layoutOf = layoutOf

-- A SERVER-ROOT RELEASE -----------------------------------------------------------------------

--- names at the top of the server folder a release may never write over, lower case : the server
--- itself, its config and log, and Resources (that part is installed the usual way)
M.ROOT_PROTECTED = { ["beammp-server"] = true, ["beammp-server.exe"] = true, ["serverconfig.toml"] = true,
    ["server.log"] = true, ["resources"] = true }

--- what an unpacked server-root release puts beside Resources/ : its top-level names, or nil and
--- the first one it may not write
---@param extractDir string
---@return string[]? names, string? refused
local function rootExtras(extractDir)
    local names = {}
    local okD, dirs = pcall(FS.ListDirectories, extractDir)
    local okF, files = pcall(FS.ListFiles, extractDir)
    for _, list in ipairs({ okD and dirs or {}, okF and files or {} }) do
        for _, n in pairs(list) do
            if n ~= "Resources" then
                if type(n) ~= "string" or not n:match("^[%w%._%-][%w%._%- ]*$") or n:find("..", 1, true) or
                    M.ROOT_PROTECTED[n:lower()] then
                    return nil, tostring(n)
                end
                names[#names + 1] = n
            end
        end
    end
    table.sort(names)
    return names
end
M.rootExtras = rootExtras

--- moves src to dst, merging into a folder already there : a file replaces the one at its place,
--- a folder's contents go in one by one, and nothing else at dst is touched. Moves keep a file's
--- mode, so the release's Linux tools stay runnable
---@param src string
---@param dst string
---@return boolean ok, string? the path that failed
local function mergeInto(src, dst)
    if not FS.Exists(dst) then
        return services_jobs.move(src, dst), dst
    end
    if FS.IsDirectory(src) then
        if not FS.IsDirectory(dst) then return false, dst end
        local okD, dirs = pcall(FS.ListDirectories, src)
        for _, d in pairs(okD and dirs or {}) do
            local ok, at = mergeInto(src .. "/" .. d, dst .. "/" .. d)
            if not ok then return false, at end
        end
        local okF, files = pcall(FS.ListFiles, src)
        for _, f in pairs(okF and files or {}) do
            local ok, at = mergeInto(src .. "/" .. f, dst .. "/" .. f)
            if not ok then return false, at end
        end
        return true
    end
    if FS.IsDirectory(dst) then return false, dst end
    pcall(FS.Remove, dst)
    return services_jobs.move(src, dst), dst
end
M.mergeInto = mergeInto

--- every path under `root`, the way layoutOf wants them. Depth and count are capped : a plugin is
--- a handful of files, and a zip built to be enormous shouldn't tie the server up
---@param root string
---@return string[]
local function entriesUnder(root)
    local out = {}
    local function walk(rel, depth)
        if depth > 8 or #out > 2000 then return end
        local base = rel == "" and root or (root .. "/" .. rel:sub(1, -2))
        local ok, dirs = pcall(FS.ListDirectories, base)
        if ok and type(dirs) == "table" then
            for _, d in pairs(dirs) do
                out[#out + 1] = rel .. d .. "/"
                walk(rel .. d .. "/", depth + 1)
            end
        end
        local okFiles, files = pcall(FS.ListFiles, base)
        if okFiles and type(files) == "table" then
            for _, f in pairs(files) do out[#out + 1] = rel .. f end
        end
    end
    walk("", 1)
    return out
end

-- WHERE A PLUGIN GOES -------------------------------------------------------------------------

--- a folder name a plugin may be installed under, directly in Resources/Server : letters, digits,
--- _ and - only (so no traversal, no separator, nothing a shell would read), and never over one of
--- BeamJoy's own
---@param name any
---@return boolean
local function safeFolder(name)
    if type(name) ~= "string" then return false end
    if not name:match("^[%w_%-]+$") then return false end
    return not M.RESERVED[name]
end
M.safeFolder = safeFolder

--- a file name a plugin's client mod may take in Resources/Client. BJ.zip is BeamJoy's own, and a
--- plugin shipping one would replace the client mod every player downloads : whatever the case,
--- since the filesystems this runs on don't all tell cases apart
---@param name any
---@return boolean
local function safeClientZip(name)
    if type(name) ~= "string" then return false end
    if not name:match("^[%w_%-]+%.zip$") then return false end
    return not M.RESERVED_CLIENT[name:lower()]
end
M.safeClientZip = safeClientZip

-- WHAT IS INSTALLED ---------------------------------------------------------------------------

---@type {plugins: table<string, {folder: string, version: string?, client: string?, at: integer}>}?
local cached = nil

--- BeamJoyData/plugins/state.json : what this server installed, so `list` can say so and a
--- reinstall knows what it is replacing
---@return {plugins: table<string, {folder: string, version: string?, client: string?, at: integer}>}
local function state()
    if not cached then
        local file = io.open(services_jobs.workDir("plugins") .. "/state.json", "r")
        local raw = file and file:read("*a")
        if file then file:close() end
        -- no file yet (nothing installed) : the defaults, without handing the JSON reader nothing
        -- (it logs a warning for that)
        local ok, data = false, nil
        if type(raw) == "string" and #raw > 0 then ok, data = pcall(utils_json.parse, raw) end
        data = ok and type(data) == "table" and data or {}
        cached = { plugins = type(data.plugins) == "table" and data.plugins or {} }
    end
    return cached
end
M.state = state

local function saveState()
    local dir = services_jobs.workDir("plugins")
    local file = io.open(dir .. "/state.json", "w")
    if not file then
        return LogError("BeamJoy plugins : couldn't save " .. dir .. "/state.json")
    end
    file:write(utils_json.stringify(state()))
    file:close()
end
M.saveState = saveState

--- what the state file remembers about an id, however it is spelled
---@param id string
---@return {folder: string, version: string?, client: string?, at: integer}?
local function installedRecord(id)
    local key = normalizeId(id)
    for recorded, info in pairs(state().plugins) do
        if normalizeId(recorded) == key and type(info) == "table" then return info end
    end
    return nil
end
M.installedRecord = installedRecord

-- LIST ----------------------------------------------------------------------------------------

---@param id string
---@param name string
---@param author string
---@param status string
---@return string
local function entryLine(id, name, author, status)
    return services_lang.get("plugin.listEntry"):var({
        id = id, name = name, author = author, status = status,
    })
end

---@param version string?
---@return string
local function installedStatus(version)
    return services_lang.get("plugin.status.installed"):var({
        version = version and (" " .. version) or "",
    })
end

--- one line per plugin : what to type, who wrote it, and whether it's there already. The built-ins
--- come first and always ; the fetched entries give them their proper names when the fetch worked
---@param entries table?
local function printList(entries)
    local out = "\n" .. services_lang.get("plugin.listTitle")
    local shown = {}
    for _, b in ipairs(builtins()) do
        local key = normalizeId(b.id)
        shown[key] = true
        local e = findEntry(entries, key)
        local record = installedRecord(b.id)
        out = out .. "\n" .. entryLine(e and e.id or b.id, e and e.name or b.folder,
            e and e.author or "BeamJoy",
            installedFolder(b.folder) and installedStatus(record and record.version) or
            services_lang.get("plugin.status.builtin"))
    end
    for _, e in ipairs(entries or {}) do
        if not shown[normalizeId(e.id)] then
            local record = installedRecord(e.id)
            out = out .. "\n" .. entryLine(e.id, e.name, e.author,
                record and installedFolder(record.folder) and installedStatus(record.version) or
                services_lang.get("plugin.status.available"))
        end
    end
    if not entries then
        out = out .. "\n" .. services_lang.get("plugin.listFetchFailed"):var({ url = M.LIST_URL })
    end
    print(out)
end

--- through M, so a harness can stand in for the fetch without starting a job
local function list()
    M.fetchList(printList)
end

-- INSTALL -------------------------------------------------------------------------------------

--- the staged copy takes the plugin's place, the one there goes to a backup folder, and if any of
--- that fails everything goes back
--- the tools an install from a release needs, and hasn't got
---@return string[]
local function missingTools()
    return services_jobs.missingTools({ "curl",
        services_jobs.isWindows() and "powershell" or "unzip" })
end

---@param missing string[]
local function reportMissingTools(missing)
    for _, tool in ipairs(missing) do
        reply("update.toolMissing", {
            action = services_lang.get("update.action.install"),
            tool = tool,
            hint = services_lang.get(string.format("update.tool.%s.%s", tool,
                services_jobs.isWindows() and "windows" or "linux")),
        }, true)
    end
end

--- copies the files a plugin made for itself (its classes.json, a config) that the new copy doesn't
--- ship into it, so replacing a plugin keeps them. Lua files stay behind : one the new version
--- dropped would still run
---@param from string the copy in Resources/Server now
---@param to string the new copy
---@return integer kept
local function carryOver(from, to)
    local kept = 0
    local function walk(rel, depth)
        if depth > 8 then return end
        local src = rel == "" and from or (from .. "/" .. rel)
        local dst = rel == "" and to or (to .. "/" .. rel)
        local okFiles, names = pcall(FS.ListFiles, src)
        for _, name in pairs(okFiles and type(names) == "table" and names or {}) do
            local target = dst .. "/" .. name
            if not name:lower():find("%.lua$") and not FS.Exists(target) then
                local input = io.open(src .. "/" .. name, "rb")
                local data = input and input:read("*a")
                if input then input:close() end
                if data then
                    if not FS.Exists(dst) then FS.CreateDirectory(dst) end
                    local output = io.open(target, "wb")
                    if output then
                        output:write(data)
                        output:close()
                        kept = kept + 1
                    end
                end
            end
        end
        local okDirs, folders = pcall(FS.ListDirectories, src)
        for _, name in pairs(okDirs and type(folders) == "table" and folders or {}) do
            walk(rel == "" and name or (rel .. "/" .. name), depth + 1)
        end
    end
    walk("", 1)
    return kept
end
M.carryOver = carryOver

---@param id string
---@param folder string
---@param staged string the finished copy, in the work directory
---@param version string?
---@param stagedClient string? the client mod to put in Resources/Client, if the plugin has one
---@param updating boolean? `bj plugin update` : says "updated"
---@param root string[]? what a server-root release put in the server folder
local function finishInstall(id, folder, staged, version, stagedClient, updating, root)
    local dir = services_jobs.workDir("plugins")
    local backup = string.format("%s/backup-%s-%d", dir, id, GetCurrentTime())
    FS.CreateDirectory(backup)
    local previous = installedRecord(id)
    local currentPath = services_jobs.resourcesServer() .. "/" .. folder
    local kept = FS.Exists(currentPath) and carryOver(currentPath, staged) or 0
    local steps = {
        {
            current = services_jobs.resourcesServer() .. "/" .. folder,
            new = staged,
            saved = backup .. "/" .. folder,
        },
    }
    local clientName = nil
    if stagedClient then
        clientName = stagedClient:match("[^/]+$")
        local clientDir = services_jobs.resourcesClient()
        if not FS.Exists(clientDir) then FS.CreateDirectory(clientDir) end
        steps[#steps + 1] = {
            current = clientDir .. "/" .. clientName,
            new = stagedClient,
            saved = backup .. "/" .. clientName,
        }
    end
    local ok, reason, rolledBack = services_jobs.swapIn(steps)
    if not ok then
        return reply(rolledBack == false and "plugin.installFailedDirty" or "plugin.installFailed",
            { name = folder, reason = reason, backup = backup }, true)
    end
    -- its client mod changed name : the old one would still be sent to every player
    local oldClient = previous and previous.client
    local oldClientLeft = false
    if oldClient and oldClient ~= clientName and safeClientZip(oldClient) then
        local oldPath = services_jobs.resourcesClient() .. "/" .. oldClient
        if FS.Exists(oldPath) and not services_jobs.move(oldPath, backup .. "/" .. oldClient) then
            oldClientLeft = true
        end
    end
    state().plugins[id] = { folder = folder, version = version, client = clientName,
        root = root, at = GetCurrentTime() }
    saveState()
    services_jobs.afterHotReload("plugins",
        { dirs = { "staged", "extract" }, files = { "pkg.zip", "release.json", "list.json" } },
        function()
            if updating then
                reply("plugin.updated", { name = folder, version = version and (" " .. version) or "",
                    backup = backup })
            else
                reply("plugin.installed", { name = folder, backup = backup })
            end
            if kept > 0 then reply("plugin.keptFiles", { count = kept }) end
            if clientName then reply("plugin.clientMod", { zip = clientName }) end
            if root and #root > 0 then reply("plugin.rootFiles", { names = table.concat(root, ", ") }) end
            if oldClientLeft then reply("plugin.oldClientLeft", { zip = oldClient }, true) end
            reply("plugin.restartNeeded", { name = folder })
        end)
end

--- where an example sits as seen from the work directory, which is
--- <Resources/Server>/BeamJoyData/plugins : BeamJoy's own folder is two levels up from it. Relative
--- on purpose, because the job script has already `cd`'d there and BJSPluginPath may itself be
--- relative to the server process's working directory
---@param folder string
---@return string
local function builtinSource(folder)
    return "../../" .. (BJSPluginPath:match("[^/]+$") or "BeamJoyServer") ..
        M.EXAMPLE_DIR .. "/" .. folder
end
M.builtinSource = builtinSource

--- the client mod an example brought along : the one plain-named zip its `client` folder held,
--- moved to the work directory's staged/ by the copy job
---@param stagedDir string
---@return string? path
local function stagedBuiltinClient(stagedDir)
    local ok, files = pcall(FS.ListFiles, stagedDir)
    if not ok or type(files) ~= "table" then return nil end
    local zips = {}
    for _, f in pairs(files) do
        local name = tostring(f):match("[^/\\]+$")
        if name and safeClientZip(name) then zips[#zips + 1] = name end
    end
    table.sort(zips)
    return zips[1] and (stagedDir .. "/" .. zips[1]) or nil
end
M.stagedBuiltinClient = stagedBuiltinClient

--- an example shipped inside BeamJoy : a folder copy, no network. Through a job like any other, so
--- the server thread never waits on it. An example with a client mod keeps it as `client/<mod>.zip`
--- (its source beside it) : the zip goes to Resources/Client, the `client` folder doesn't go to
--- Resources/Server
---@param b {id: string, folder: string, path: string}
---@param updating boolean?
local function installBuiltin(b, updating)
    local staged = "staged/" .. b.folder
    local client = staged .. "/client"
    local src = builtinSource(b.folder)
    local qp, q = services_jobs.qp, services_jobs.q
    reply(updating and "plugin.updating" or "plugin.installing", { name = b.folder })
    services_jobs.run({ dir = "plugins", timeout = services_jobs.SHORT_TIMEOUT, windows = {
        "if exist staged rmdir /s /q staged",
        "mkdir staged",
        "xcopy /e /i /y /q " .. qp(src) .. " " .. qp(staged),
        "if errorlevel 1 (echo copy> job.done & exit /b)",
        "if exist " .. qp(client .. "/*.zip") .. " move /y " .. qp(client .. "/*.zip") .. " staged >nul",
        "if exist " .. qp(client) .. " rmdir /s /q " .. qp(client),
        "echo ok> job.done",
    }, sh = {
        "rm -rf staged",
        "mkdir -p staged",
        "if ! cp -R " .. q(src) .. " " .. q(staged) .. "; then echo copy > job.done; exit 0; fi",
        "for z in " .. q(client) .. "/*.zip; do [ -f \"$z\" ] && mv -f \"$z\" staged/; done",
        "rm -rf " .. q(client),
        "echo ok > job.done",
    }, onDone = function(status)
        if status ~= "ok" then
            return reply("plugin.copyFailed", { name = b.folder }, true)
        end
        local dir = services_jobs.workDir("plugins")
        finishInstall(b.id, b.folder, dir .. "/" .. staged, nil, stagedBuiltinClient(dir .. "/staged"),
            updating)
    end })
end

--- downloads the release's zip, unpacks it, works out what shape it is, and swaps it in
---@param e {id: string, name: string, repo: string}
---@param release {tag: string, url: string}
---@param current {folder: string, version: string?}? what an update replaces
local function downloadRelease(e, release, current)
    local curl = "curl -s -L --fail --max-time 300 -o pkg.zip " .. services_jobs.q(release.url)
    services_jobs.run({ dir = "plugins", timeout = services_jobs.LONG_TIMEOUT, windows = {
        "if exist extract rmdir /s /q extract",
        "if exist pkg.zip del /q pkg.zip",
        curl,
        "if errorlevel 1 (echo download> job.done & exit /b)",
        services_jobs.UNZIP_WINDOWS,
        "if errorlevel 1 (echo extract> job.done & exit /b)",
        "echo ok> job.done",
    }, sh = {
        "rm -rf extract pkg.zip",
        "if ! " .. curl .. "; then echo download > job.done; exit 0; fi",
        "mkdir extract",
        "if ! unzip -q -o pkg.zip -d extract; then echo extract > job.done; exit 0; fi",
        "echo ok > job.done",
    }, onDone = function(status)
        if status == "download" or status == "timeout" then
            return reply("plugin.downloadFailed", { name = e.name }, true)
        end
        if status ~= "ok" then
            return reply("plugin.extractFailed", { name = e.name }, true)
        end
        local dir = services_jobs.workDir("plugins")
        local layout, why = layoutOf(entriesUnder(dir .. "/extract"))
        if not layout then
            return reply("plugin.badLayout", { name = e.name, found = tostring(why) }, true)
        end
        local toRoot = e.install and e.install.to == "serverRoot"
        if toRoot and layout.folder:sub(1, #"Resources/Server/") ~= "Resources/Server/" then
            return reply("plugin.badLayout", { name = e.name,
                found = "it should unpack into the server folder, with Resources/Server/<the plugin's folder>/ in it" }, true)
        end
        local root
        if toRoot then
            local refused
            root, refused = rootExtras(dir .. "/extract")
            if not root then return reply("plugin.rootProtected", { name = e.name, file = refused }, true) end
        end
        local folder = layout.folder:match("[^/]+$")
        if not safeFolder(folder) then
            return reply("plugin.badFolder", { folder = tostring(folder) }, true)
        end
        local clientZip = layout.client and layout.client:match("[^/]+$") or nil
        if clientZip and not safeClientZip(clientZip) then
            return reply("plugin.badClientZip", { zip = clientZip }, true)
        end
        -- a new folder would run beside the old one, both copies at once
        if current and current.folder ~= folder then
            return reply("plugin.folderChanged",
                { name = e.name, old = current.folder, new = folder }, true)
        end
        -- the rest of a server-root release, merged into the server folder first
        for _, n in ipairs(root or {}) do
            local ok, at = mergeInto(dir .. "/extract/" .. n, services_jobs.serverRoot() .. "/" .. n)
            if not ok then return reply("plugin.rootFailed", { name = e.name, file = tostring(at) }, true) end
        end
        finishInstall(e.id, folder, dir .. "/extract/" .. layout.folder, release.tag,
            layout.client and (dir .. "/extract/" .. layout.client) or nil, current ~= nil, root)
    end })
end

--- asks GitHub for the repository's latest release, then downloads it
---@param e {id: string, name: string, repo: string}
---@param current {folder: string, version: string?}? what an update replaces
local function installRemote(e, current)
    reply(current and "plugin.checking" or "plugin.installing", { name = e.name })
    local api = string.format("https://api.github.com/repos/%s/releases/latest", e.repo)
    local curl = "curl -s -L --fail --max-time 30 -H " ..
        services_jobs.q("User-Agent: BeamJoy-Server") .. " -o release.json " ..
        services_jobs.q(api)
    services_jobs.run({ dir = "plugins", timeout = services_jobs.SHORT_TIMEOUT, windows = {
        "if exist release.json del /q release.json",
        curl,
        "if errorlevel 1 (echo download> job.done) else (echo ok> job.done)",
    }, sh = {
        "rm -f release.json",
        "if " .. curl .. "; then echo ok > job.done; else echo download > job.done; fi",
    }, onDone = function(status)
        if status ~= "ok" then
            return reply("plugin.noRelease", { name = e.name }, true)
        end
        local file = io.open(services_jobs.workDir("plugins") .. "/release.json", "r")
        local raw = file and file:read("*a")
        if file then file:close() end
        local ok, data = false, nil
        if type(raw) == "string" and #raw > 0 then ok, data = pcall(utils_json.parse, raw) end
        local wanted = e.install and e.install.asset and
            e.install.asset[services_jobs.isWindows() and "windows" or "linux"] or nil
        local release = ok and readRelease(data, e.repo, wanted) or nil
        if not release and wanted then
            return reply("plugin.assetMissing", { name = e.name, zip = wanted }, true)
        end
        if not release then
            return reply("plugin.noAsset", { name = e.name }, true)
        end
        M.latest[normalizeId(e.id)] = release.tag
        if current and current.version == release.tag then
            return reply("plugin.upToDate", { name = e.name, version = release.tag })
        end
        if current then reply("plugin.updating", { name = e.name }) end
        downloadRelease(e, release, current)
    end })
end

---@param id string
local function install(id)
    local key = normalizeId(id)
    for _, b in ipairs(builtins()) do
        if normalizeId(b.id) == key then
            if not safeFolder(b.folder) then
                return reply("plugin.badFolder", { folder = b.folder }, true)
            end
            return installBuiltin(b)
        end
    end
    -- not one of BeamJoy's own : the list says which repository it comes from
    local missing = missingTools()
    if #missing > 0 then return reportMissingTools(missing) end
    fetchList(function(entries)
        if not entries then
            return reply("plugin.listFetchFailed", { url = M.LIST_URL }, true)
        end
        local e = findEntry(entries, key)
        if not e then return reply("plugin.unknown", { id = tostring(id) }, true) end
        if not e.repo then return reply("plugin.noRelease", { name = e.name }, true) end
        installRemote(e)
    end)
end

-- UPDATE --------------------------------------------------------------------------------------

--- puts in the newest copy of a plugin this server installed : the latest release from its
--- repository (nothing, if that's the one installed), or for an example shipped with BeamJoy, the
--- copy in this BeamJoy. Its own files carry over, and the copy replaced goes to a backup
---@param id string
local function update(id)
    local key = normalizeId(id)
    local current = installedRecord(id)
    if not current then return reply("plugin.notInstalledUpdate", { id = tostring(id) }, true) end
    for _, b in ipairs(builtins()) do
        if normalizeId(b.id) == key then
            if not safeFolder(b.folder) then
                return reply("plugin.badFolder", { folder = b.folder }, true)
            end
            return installBuiltin(b, true)
        end
    end
    local missing = missingTools()
    if #missing > 0 then return reportMissingTools(missing) end
    fetchList(function(entries)
        if not entries then
            return reply("plugin.listFetchFailed", { url = M.LIST_URL }, true)
        end
        local e = findEntry(entries, key)
        if not e then return reply("plugin.unknown", { id = tostring(id) }, true) end
        if not e.repo then return reply("plugin.noRelease", { name = e.name }, true) end
        installRemote(e, current)
    end)
end
M.update = update

-- REMOVE --------------------------------------------------------------------------------------

--- deletes a plugin this server installed : its folder, and its client mod if it has one. Both are
--- moved out of Resources first, so a failure part way puts everything back, then deleted. Only
--- what the state file says BeamJoy put there, so a plugin someone copied in by hand, or BeamJoy
--- itself, is never touched. The plugin keeps running until the server restarts
---@param id string
local function remove(id)
    local key = normalizeId(id)
    local recordedId, info = nil, nil
    for recorded, i in pairs(state().plugins) do
        if normalizeId(recorded) == key and type(i) == "table" then
            recordedId, info = recorded, i
            break
        end
    end
    if not info then return reply("plugin.notInstalled", { id = tostring(id) }, true) end
    local folder = info.folder
    if not safeFolder(folder) then
        return reply("plugin.badFolder", { folder = tostring(folder) }, true)
    end
    if info.client ~= nil and not safeClientZip(info.client) then
        return reply("plugin.badClientZip", { zip = tostring(info.client) }, true)
    end

    local backup = string.format("%s/remove-%s-%d", services_jobs.workDir("plugins"),
        tostring(recordedId):gsub("[^%w_%-]", ""), GetCurrentTime())
    local moves = {}
    local serverPath = services_jobs.resourcesServer() .. "/" .. folder
    if FS.Exists(serverPath) then
        moves[#moves + 1] = { from = serverPath, to = backup .. "/" .. folder }
    end
    local clientPath = info.client and (services_jobs.resourcesClient() .. "/" .. info.client)
    if clientPath and FS.Exists(clientPath) then
        moves[#moves + 1] = { from = clientPath, to = backup .. "/" .. info.client, client = true }
    end

    if #moves > 0 then
        FS.CreateDirectory(backup)
        for i, m in ipairs(moves) do
            if not services_jobs.move(m.from, m.to) then
                -- put back what already moved, so a failure changes nothing
                local clean = true
                for j = i - 1, 1, -1 do
                    if not services_jobs.move(moves[j].to, moves[j].from) then clean = false end
                end
                return reply(clean and "plugin.removeFailed" or "plugin.removeFailedDirty", {
                    name = folder, reason = m.from, backup = backup,
                }, true)
            end
        end
    end

    state().plugins[recordedId] = nil
    saveState()
    if #moves == 0 then
        return reply("plugin.removedAlreadyGone", { name = folder })
    end
    FS.RemoveDirectory(backup)
    reply("plugin.removed", { name = folder })
    if FS.Exists(backup) then reply("plugin.removedLeftover", { backup = backup }, true) end
    for _, m in ipairs(moves) do
        if m.client then reply("plugin.clientModRemoved", { zip = info.client }) end
    end
    if type(info.root) == "table" and #info.root > 0 then
        reply("plugin.rootFilesKept", { names = table.concat(info.root, ", ") })
    end
    reply("plugin.restartToStop", { name = folder })
end
M.remove = remove

-- COMMAND -------------------------------------------------------------------------------------

---@param args string[]
---@param listener fun(key: string, vars: table?, isError: boolean?)? hears its messages too
local function command(args, listener)
    local arg = args[1] and args[1]:lower()
    if arg ~= "list" and arg ~= "install" and arg ~= "update" and arg ~= "remove" then
        return reply("plugin.usage", nil, true)
    end
    if arg ~= "list" and not args[2] then
        return reply("plugin.usage", nil, true)
    end
    if services_jobs.busy() then return reply("plugin.busy", nil, true) end
    M.listener = listener
    if arg == "list" then
        list()
    elseif arg == "install" then
        install(args[2])
    elseif arg == "update" then
        update(args[2])
    else
        remove(args[2])
    end
end

---@param args string[]
local function consoleCommand(args)
    command(args)
end

M.command = command

local function onInit()
    services_consoleCommands.register("plugin", "commands.bjplugin.args",
        "commands.bjplugin.desc", consoleCommand)
end

M.onInit = onInit

return M
