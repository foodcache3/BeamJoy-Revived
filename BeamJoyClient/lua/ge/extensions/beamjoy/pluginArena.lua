--- Client mirror of the plugins' arena types and this map's arenas for them (server :
--- services/pluginArenas.lua). Feeds the Activities start panel (trimmed rows), the editor (full
--- arenas) and the config tab, and sends the editor's saves.

local M = {
    dependencies = { "beamjoy_communications", "beamjoy_communications_ui" },

    ---@type table[] the registered types, in the server's order
    types = {},
    ---@type table<string, table[]> type key -> its arenas on this map
    arenas = {},
}

---@param key string?
---@return table?
local function getType(key)
    for _, t in ipairs(M.types) do
        if t.key == key then return t end
    end
end

---@param key string?
---@param id integer?
---@return table?
local function getArena(key, id)
    for _, a in ipairs(M.arenas[key] or {}) do
        if a.id == id then return a end
    end
end

--- the server's own rules (services/pluginArenas.lua's capacity / isPlayable)
---@param t table
---@param arena table
---@return integer
local function capacity(t, arena)
    local n = 0
    for _, place in ipairs(t.places or {}) do
        if place.kind == "spawns" then n = n + #((arena.places or {})[place.id] or {}) end
    end
    return math.min(n, t.maxPlayers or 32)
end

---@param t table
---@param arena table
---@return boolean
local function isPlayable(t, arena)
    if arena.enabled ~= true or t.passive == "only" or (t.passive and arena.passive) then return false end
    for _, place in ipairs(t.places or {}) do
        if #((arena.places or {})[place.id] or {}) < (place.min or 0) then return false end
    end
    return capacity(t, arena) >= (t.minPlayers or 2)
end

--- an arena that's always on (services/pluginArenaPassive.lua)
---@param t table
---@param arena table
---@return boolean
local function isPassive(t, arena)
    if arena.enabled ~= true or not t.passive or (t.passive ~= "only" and arena.passive ~= true) then return false end
    for _, place in ipairs(t.places or {}) do
        if place.kind == "spots" and #((arena.places or {})[place.id] or {}) < (place.min or 0) then return false end
    end
    return true
end

--- this map's always-on arenas
---@return {type: table, arena: table}[]
local function passives()
    local list = {}
    for _, t in ipairs(M.types) do
        if t.passive then
            for _, a in ipairs(M.arenas[t.key] or {}) do
                if isPassive(t, a) then list[#list + 1] = { type = t, arena = a } end
            end
        end
    end
    return list
end

--- one row per arena for the start panel (no geometry)
local function pushInfo()
    local types = {}
    for _, t in ipairs(M.types) do
        local rows = {}
        for _, a in ipairs(M.arenas[t.key] or {}) do
            rows[#rows + 1] = {
                id = a.id, name = a.name, enabled = isPlayable(t, a), places = capacity(t, a),
                passive = isPassive(t, a) or nil,
                options = a.options or {}, settings = a.settings or {},
            }
        end
        types[#types + 1] = {
            key = t.key, plugin = t.plugin, name = t.name, description = t.description,
            teams = t.teams, teamPick = t.teamPick, options = t.options or {},
            passive = t.passive, lockedOptions = t.lockedOptions, minPlayers = t.minPlayers, defaults = t.defaults or {},
            places = t.places, arenas = rows,
        }
    end
    beamjoy_communications_ui.send("BJPluginArenaInfo", { types = types })
end

---@param caches table
local function retrieveCache(caches)
    if caches.pluginArenas == nil then return end
    local c = type(caches.pluginArenas) == "table" and caches.pluginArenas or {}
    M.types = type(c.types) == "table" and c.types or {}
    M.arenas = type(c.arenas) == "table" and c.arenas or {}
    extensions.hook("onBJPluginArenasChanged")
    pushInfo()
end

---@param key string
---@param arena table
local function save(key, arena)
    beamjoy_communications.send("pluginArenaSave", key, arena)
end

---@param key string
---@param id integer
local function delete(key, id)
    beamjoy_communications.send("pluginArenaDelete", key, id)
end

---@param ok boolean
---@param err string?
---@param id integer?
local function onSaved(ok, err, id)
    extensions.hook("onBJPluginArenaSaved", ok, err, id)
    beamjoy_communications_ui.send("BJPluginArenaSaved", { ok = ok, error = err, id = id })
end

local function onInit()
    beamjoy_communications.addHandler("sendCache", retrieveCache)
    beamjoy_communications.addHandler("pluginArenaSaved", onSaved)
    beamjoy_communications_ui.addHandler("BJPluginArenaInfoRequest", pushInfo)
    beamjoy_communications_ui.addHandler("BJPluginArenaDelete", function(key, id) delete(key, id) end)
    beamjoy_communications_ui.addHandler("BJPluginArenaSaveSettings", function(key, id, settings, options, enabled)
        local a = getArena(key, id)
        if not a then return end
        local copy = {}
        for k, v in pairs(a) do copy[k] = v end
        if type(settings) == "table" then copy.settings = settings end
        if type(options) == "table" then copy.options = options end
        if enabled ~= nil then copy.enabled = enabled == true end
        save(key, copy)
    end)
end

local function onServerLeave()
    M.types, M.arenas = {}, {}
end

M.onInit = onInit
M.onServerLeave = onServerLeave
M.getType = getType
M.getArena = getArena
M.capacity = capacity
M.isPlayable = isPlayable
M.passives = passives
M.pushInfo = pushInfo
M.save = save
M.delete = delete

return M
