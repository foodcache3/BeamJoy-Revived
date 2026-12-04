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

-- LIST ----------------------------------------------------------------------------------------

--- one line per plugin : what to type, who wrote it, and whether it's there already
local function list()
    local out = "\n" .. services_lang.get("plugin.listTitle")
    for _, b in ipairs(builtins()) do
        local status = installedFolder(b.folder) and
            services_lang.get("plugin.status.installed"):var({ version = "" }) or
            services_lang.get("plugin.status.builtin")
        out = out .. "\n" .. services_lang.get("plugin.listEntry"):var({
            id = b.id,
            name = b.folder,
            author = "BeamJoy",
            status = status,
        })
    end
    print(out)
end

-- COMMAND -------------------------------------------------------------------------------------

---@param args string[]
local function command(args)
    local arg = args[1] and args[1]:lower()
    if arg == "list" then
        list()
    elseif arg == "install" then
        if services_jobs.busy() then return reply("plugin.busy", nil, true) end
        reply("plugin.usage", nil, true)
    else
        reply("plugin.usage", nil, true)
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
