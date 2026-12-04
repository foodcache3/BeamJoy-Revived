--- Installs BeamJoy plugins from the server console : `bj plugin list` and
--- `bj plugin install <id>`.
---
--- What can be installed comes from two places. The example plugins that ship inside BeamJoy
--- (api/example/) are copied out of this very folder, so they always match the BeamJoy running and
--- need no network at all. Everything else comes from the list at beamjoy.net/plugins.json, which
--- maps an id to a GitHub repository ; the plugin is taken from that repository's latest release.
---
--- Console only, deliberately : a server plugin runs with the server's full rights (see
--- api/README.md), so installing one is not something a permission edit should hand out. BeamJoy
--- does not review what a plugin does.
---
--- The downloading, unpacking and the swap with a backup are all in services_jobs, shared with the
--- updater : one job runs at a time, and the server thread never waits on it.

local M = {
    dependencies = { "services_jobs", "services_lang", "services_consoleCommands" },

    --- where the list lives
    LIST_URL = "https://beamjoy.net/plugins.json",
    --- the example plugins shipped inside BeamJoy, relative to this plugin's folder
    EXAMPLE_DIR = "/api/example",
    --- folders in Resources/Server a plugin may never be installed over
    RESERVED = { BeamJoyServer = true, BeamJoyServerHooks = true, BeamJoyData = true },
}

-- MESSAGES ------------------------------------------------------------------------------------

---@param key string
---@param vars table?
---@param isError boolean?
local function reply(key, vars, isError)
    local text = services_lang.get(key):var(vars or {})
    if isError then LogWarn(text) else LogInfo(text) end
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
---@return {id: string, name: string, author: string, repo: string?}[]?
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
            local key = id and normalizeId(id)
            if id and name and author and repoOk and not seen[key] then
                seen[key] = true
                out[#out + 1] = { id = id, name = name, author = author, repo = repo }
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
        onDone(ok and parseList(data) or nil)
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
        out = out .. "\n" .. services_lang.get("plugin.listFetchFailed")
    end
    print(out)
end

-- INSTALL -------------------------------------------------------------------------------------

--- the staged copy takes the plugin's place, the one there goes to a backup folder, and if any of
--- that fails everything goes back
---@param id string
---@param folder string
---@param staged string the finished copy, in the work directory
---@param version string?
local function finishInstall(id, folder, staged, version)
    local dir = services_jobs.workDir("plugins")
    local backup = string.format("%s/backup-%s-%d", dir, id, GetCurrentTime())
    FS.CreateDirectory(backup)
    local ok, reason = services_jobs.swapIn({
        {
            current = services_jobs.resourcesServer() .. "/" .. folder,
            new = staged,
            saved = backup .. "/" .. folder,
        },
    })
    if not ok then
        return reply("plugin.installFailed", { name = folder, reason = reason }, true)
    end
    state().plugins[id] = { folder = folder, version = version, at = GetCurrentTime() }
    saveState()
    services_jobs.afterHotReload("plugins",
        { dirs = { "staged", "extract" }, files = { "pkg.zip" } }, function()
            reply("plugin.installed", { name = folder, backup = backup })
            reply("plugin.restartNeeded", { name = folder })
        end)
end

--- an example shipped inside BeamJoy : a folder copy, no network. Through a job like any other, so
--- the server thread never waits on it
---@param b {id: string, folder: string, path: string}
local function installBuiltin(b)
    local staged = "staged/" .. b.folder
    reply("plugin.installing", { name = b.folder })
    services_jobs.run({ dir = "plugins", timeout = services_jobs.SHORT_TIMEOUT, windows = {
        "if exist staged rmdir /s /q staged",
        "mkdir staged",
        "xcopy /e /i /y /q " .. services_jobs.qp(b.path) .. " " .. services_jobs.qp(staged),
        "if errorlevel 1 (echo copy> job.done) else (echo ok> job.done)",
    }, sh = {
        "rm -rf staged",
        "mkdir -p staged",
        "if cp -R " .. services_jobs.q(b.path) .. " " .. services_jobs.q(staged) ..
        "; then echo ok > job.done; else echo copy > job.done; fi",
    }, onDone = function(status)
        if status ~= "ok" then
            return reply("plugin.copyFailed", { name = b.folder }, true)
        end
        finishInstall(b.id, b.folder, services_jobs.workDir("plugins") .. "/" .. staged, nil)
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
    reply("plugin.unknown", { id = tostring(id) }, true)
end

-- COMMAND -------------------------------------------------------------------------------------

---@param args string[]
local function command(args)
    local arg = args[1] and args[1]:lower()
    if arg ~= "list" and arg ~= "install" then
        return reply("plugin.usage", nil, true)
    end
    if arg == "install" and not args[2] then
        return reply("plugin.usage", nil, true)
    end
    if services_jobs.busy() then return reply("plugin.busy", nil, true) end
    if arg == "list" then
        list()
    else
        install(args[2])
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
