--- The Plugins tab of the config window : what beamjoy.net/plugins/ lists, with a picture, what's
--- installed here, and buttons to install, update and uninstall.
---
--- The game's UI can't reach a website, so this server does : the list, each plugin's small picture
--- (kept in BeamJoyData/plugins, its name changes when the picture does) and the latest release of
--- what's installed are fetched in the background (services_jobs) when an owner opens the tab, at
--- most once every REFRESH_INTERVAL unless they ask. The buttons run services_plugins' own commands,
--- the same as `bj plugin` in the console.
---
--- Owners only, like /bjupdate : a plugin runs with the server's full rights, so this follows the
--- rank itself and no permission hands it out. Checked here for every message, whatever the UI shows.

local M = {
    dependencies = { "services_jobs", "services_plugins", "services_lang", "services_players",
        "communications_rx", "communications_tx", "utils_sha", "utils_json" },

    SITE = "https://beamjoy.net",
    --- seconds the list is good for (GitHub allows a server 60 questions an hour)
    REFRESH_INTERVAL = 600,
    --- bytes a picture may be : the site's are about 10 KB
    THUMB_MAX = 60000,
    ACTIONS = { install = true, update = true, remove = true },

    refreshedAt = nil,
    refreshing = false,
    --- the last look at the site failed
    failed = false,
    --- owners with the tab open at some point -> the pictures they have
    ---@type table<integer, {sent: table<string, string>}>
    viewers = {},
    --- the action going on, or the last one, with its messages
    ---@type {id: string, action: string, by: integer, running: boolean, before: string, messages: table[]}?
    task = nil,
    --- normalized id -> true, changed since the server started : it takes a restart
    ---@type table<string, true>
    changed = {},
    startedAt = 0,
    dirty = false,
    wasBusy = false,
    --- file name -> its picture as base64, false when it isn't one
    ---@type table<string, string|false>
    thumbs = {},
}

---@param playerID integer
---@return BJSPlayer?
local function owner(playerID)
    return services_players.players:find(function(p) return p.playerID == playerID and p.group == "owner" end)
end

-- PICTURES ------------------------------------------------------------------------------------

--- the picture's file in the work directory
---@param path string as parseList let it through
---@return string
local function thumbFile(path)
    return "thumb-" .. path:match("[^/]+$")
end

---@param path string
---@return string? base64
local function thumb(path)
    local name = thumbFile(path)
    if M.thumbs[name] == nil then
        local file = io.open(services_jobs.workDir("plugins") .. "/" .. name, "rb")
        if not file then return nil end
        local raw = file:read("*a") or ""
        file:close()
        local ok = #raw <= M.THUMB_MAX and raw:sub(1, 4) == "RIFF" and raw:sub(9, 12) == "WEBP"
        M.thumbs[name] = ok and utils_sha.bin_to_base64(raw) or false
    end
    return M.thumbs[name] or nil
end

-- WHAT THE TAB SHOWS --------------------------------------------------------------------------

---@param path string
---@return string?
local function contentOf(path)
    local file = io.open(path, "rb")
    local raw = file and file:read("*a")
    if file then file:close() end
    return raw
end

--- an installed example isn't the copy in this BeamJoy any more : its Lua files, or its client mod.
--- Other files may be the owner's own settings, so they don't count
---@param b {folder: string, path: string}
---@return boolean
local function builtinDiffers(b)
    local differs = false
    local function walk(rel, depth)
        if differs or depth > 6 then return end
        local okF, names = pcall(FS.ListFiles, b.path .. rel)
        for _, name in pairs(okF and type(names) == "table" and names or {}) do
            if name:lower():sub(-4) == ".lua" and contentOf(b.path .. rel .. "/" .. name) ~=
                contentOf(services_jobs.resourcesServer() .. "/" .. b.folder .. rel .. "/" .. name) then
                differs = true
            end
        end
        local okD, dirs = pcall(FS.ListDirectories, b.path .. rel)
        for _, name in pairs(okD and type(dirs) == "table" and dirs or {}) do
            if not (rel == "" and name == "client") then walk(rel .. "/" .. name, depth + 1) end
        end
    end
    walk("", 1)
    local okZ, zips = pcall(FS.ListFiles, b.path .. "/client")
    for _, name in pairs(okZ and type(zips) == "table" and zips or {}) do
        if name:lower():sub(-4) == ".zip" and contentOf(b.path .. "/client/" .. name) ~=
            contentOf(services_jobs.resourcesClient() .. "/" .. name) then
            differs = true
        end
    end
    return differs
end

---@return table[]
local function plugins()
    local P = services_plugins
    local list, seen = {}, {}
    ---@param e table? the site's entry
    ---@param b table? the example in this BeamJoy, or (`gone`) one installed that's on no list
    local function add(e, b)
        local id = e and e.id or b.id
        local key = P.normalizeId(id)
        if seen[key] then return end
        seen[key] = true
        local record = P.installedRecord(id)
        local folder = b and b.folder or record and record.folder
        local installed = folder ~= nil and P.installedFolder(folder)
        -- BeamJoy put it there : one copied in by hand is never touched
        local managed = record ~= nil
        local latest = not b and P.latest[key] or nil
        list[#list + 1] = {
            id = id,
            name = e and e.name or b.folder,
            author = e and e.author or (not b.gone and "BeamJoy" or nil),
            description = e and e.description or nil,
            repo = e and e.repo or nil,
            thumb = e and e.thumbnail and thumbFile(e.thumbnail) or nil,
            installed = installed,
            managed = managed,
            version = installed and record and record.version or nil,
            latest = latest,
            canInstall = (b ~= nil and not b.gone) or (e ~= nil and e.repo ~= nil),
            canUpdate = installed and managed and
                ((b ~= nil and not b.gone and builtinDiffers(b)) or (latest ~= nil and record.version ~= latest)) or false,
            restart = M.changed[key] == true or
                (record ~= nil and (tonumber(record.at) or 0) >= M.startedAt),
        }
    end
    for _, b in ipairs(P.builtins()) do
        add(P.findEntry(P.entries, P.normalizeId(b.id)), b)
    end
    for _, e in ipairs(P.entries or {}) do add(e, nil) end
    -- installed earlier, on no list any more (or the site can't be reached) : it can still be removed
    for id, record in pairs(P.state().plugins) do
        if type(record) == "table" and type(record.folder) == "string" then
            add(nil, { id = id, folder = record.folder, gone = true })
        end
    end
    table.sort(list, function(a, b)
        if a.name:lower() ~= b.name:lower() then return a.name:lower() < b.name:lower() end
        return a.id < b.id
    end)
    return list
end

---@param playerID integer
---@param lang string?
---@param list table[]
local function send(playerID, lang, list)
    local task = M.task
    local messages = {}
    for _, m in ipairs(task and task.messages or {}) do
        messages[#messages + 1] = { text = services_lang.get(m.key, lang):var(m.vars or {}), error = m.isError == true }
    end
    communications_tx.sendToPlayer(playerID, "pluginStore", {
        plugins = list,
        busy = services_jobs.busy(),
        refreshing = M.refreshing,
        failed = M.failed,
        task = task and { id = task.id, action = task.action, running = task.running, messages = messages } or nil,
    })
    local viewer = M.viewers[playerID]
    for _, e in ipairs(services_plugins.entries or {}) do
        local name = e.thumbnail and thumbFile(e.thumbnail)
        if name and viewer.sent[e.id] ~= name then
            local data = thumb(e.thumbnail)
            if data then
                viewer.sent[e.id] = name
                communications_tx.sendToPlayer(playerID, "pluginStoreThumb", name, data)
            end
        end
    end
end

local function push()
    M.dirty = false
    local list
    for playerID in pairs(M.viewers) do
        local p = owner(playerID)
        if p then
            list = list or plugins()
            send(playerID, p.lang, list)
        else
            M.viewers[playerID] = nil
        end
    end
end

-- FETCHING ------------------------------------------------------------------------------------

--- the pictures this server hasn't got, and the latest release of each installed plugin that has a
--- repository. One that fails is simply missing
---@param entries table[]
---@param onDone fun()
local function fetchDetails(entries, onDone)
    local q = services_jobs.q
    local windows, sh, releases = {}, {}, {}
    local function both(line)
        windows[#windows + 1] = line
        sh[#sh + 1] = line
    end
    local dir = services_jobs.workDir("plugins")
    for _, e in ipairs(entries) do
        if e.thumbnail and not services_jobs.isFile(dir .. "/" .. thumbFile(e.thumbnail)) then
            M.thumbs[thumbFile(e.thumbnail)] = nil
            both(string.format("curl -s -L --fail --max-time 20 --max-filesize %d -o %s %s", M.THUMB_MAX,
                q(thumbFile(e.thumbnail)), q(M.SITE .. e.thumbnail)))
        end
        if e.repo and services_plugins.installedRecord(e.id) then
            local name = string.format("latest-%d.json", #releases + 1)
            releases[#releases + 1] = { entry = e, file = name }
            -- emptied first : a failed look mustn't read the one before it
            both("echo.> " .. name)
            sh[#sh] = ": > " .. name
            both(string.format("curl -s -L --fail --max-time 20 -H %s -o %s %s", q("User-Agent: BeamJoy-Server"),
                name, q("https://api.github.com/repos/" .. e.repo .. "/releases/latest")))
        end
    end
    if #sh == 0 then return onDone() end
    windows[#windows + 1] = "echo ok> job.done"
    sh[#sh + 1] = "echo ok > job.done"
    services_jobs.run({ dir = "plugins", timeout = services_jobs.LONG_TIMEOUT, windows = windows, sh = sh,
        onDone = function()
            for _, r in ipairs(releases) do
                local raw = contentOf(dir .. "/" .. r.file)
                local ok, data = false, nil
                if raw and raw:find("{", 1, true) then ok, data = pcall(utils_json.parse, raw) end
                local asset = r.entry.install and r.entry.install.asset
                local release = ok and services_plugins.readRelease(data, r.entry.repo,
                    asset and asset[services_jobs.isWindows() and "windows" or "linux"] or nil)
                if release then
                    services_plugins.latest[services_plugins.normalizeId(r.entry.id)] = release.tag
                end
            end
            onDone()
        end })
end

---@param force boolean
local function refresh(force)
    if services_jobs.busy() then return end
    local now = GetCurrentTime()
    if not force and M.refreshedAt and now - M.refreshedAt < M.REFRESH_INTERVAL then return end
    M.refreshedAt = now
    M.refreshing = true
    services_plugins.fetchList(function(entries)
        M.failed = entries == nil
        if not entries then
            M.refreshing = false
            M.refreshedAt = nil -- opening the tab again tries again
            M.dirty = true
            return
        end
        M.dirty = true
        fetchDetails(entries, function()
            M.refreshing = false
            M.dirty = true
        end)
    end)
end

-- ACTIONS -------------------------------------------------------------------------------------

--- what tells one installed copy from another
---@param id string
---@return string
local function stamp(id)
    local record = services_plugins.installedRecord(id)
    return record and string.format("%s/%s/%s", record.folder, tostring(record.version), tostring(record.at)) or ""
end

---@param playerID integer
---@param action string
---@param id string
local function act(playerID, action, id)
    if services_jobs.busy() then
        M.dirty = true
        return
    end
    local task = { id = id, action = action, by = playerID, running = true, before = stamp(id), messages = {} }
    M.task = task
    LogInfo(string.format("Plugins tab : %s %s, by %s", action, id, tostring((owner(playerID) or {}).playerName)))
    services_plugins.command({ action, id }, function(key, vars, isError)
        task.messages[#task.messages + 1] = { key = key, vars = vars, isError = isError }
        M.dirty = true
    end)
end

local function onSlowUpdate()
    local busy = services_jobs.busy()
    if M.task and M.task.running and not busy then
        M.task.running = false
        services_plugins.listener = nil
        if stamp(M.task.id) ~= M.task.before then
            M.changed[services_plugins.normalizeId(M.task.id)] = true
        end
        M.dirty = true
    end
    if busy ~= M.wasBusy then
        M.wasBusy = busy
        M.dirty = true
    end
    if M.dirty and next(M.viewers) then push() end
end

---@param playerID integer
local function onPlayerDisconnect(playerID)
    M.viewers[playerID] = nil
end

local function onInit()
    M.startedAt = GetCurrentTime()
    -- the tab opened (or its refresh button)
    communications_rx.addHandler("pluginStoreRequest", function(ctxt, force)
        if not owner(ctxt.senderID) then return end
        -- a tab just opened has none of the pictures
        if force ~= true or not M.viewers[ctxt.senderID] then M.viewers[ctxt.senderID] = { sent = {} } end
        refresh(force == true)
        push()
    end)
    communications_rx.addHandler("pluginStoreAction", function(ctxt, action, id)
        if not owner(ctxt.senderID) or not M.ACTIONS[action] then return end
        if type(id) ~= "string" or #id > 64 or not id:match("^[%w%-_]+$") then return end
        M.viewers[ctxt.senderID] = M.viewers[ctxt.senderID] or { sent = {} }
        act(ctxt.senderID, action, id)
        push()
    end)
end

M.onInit = onInit
M.onSlowUpdate = onSlowUpdate
M.onPlayerDisconnect = onPlayerDisconnect
M.plugins = plugins
M.builtinDiffers = builtinDiffers

return M
