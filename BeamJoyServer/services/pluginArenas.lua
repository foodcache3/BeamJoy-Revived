--- Arena types from plugins (the plugin API's arenas.*, direct request : plugins adding game modes
--- of their own next to derby, hunter and infected). A plugin describes a type : its teams (or
--- none), the places it needs (spawn points, and spots BeamJoy watches cars reach) and its own
--- options. Staff place those places per map in the activity editor, like any arena, and BeamJoy
--- runs the rounds (services/pluginArenaGrid.lua) and tells the plugin what happens
--- (services/pluginArenaWatch.lua).
---
--- Types live only in memory : each plugin registers them again whenever BeamJoy starts (the
--- helper does it for it). Arenas are saved per map, in activities/<map>_pluginArenas.json, keyed by
--- "<plugin>:<type id>", and stay saved while their plugin is gone : its type just stops showing.

local M = {
    dependencies = { "dao_activity", "services_core", "services_players", "services_permissions",
        "services_pluginOverlay", "services_pluginUi", "services_props", "communications_tx", "communications_rx" },

    ACTIVITY_TYPE = "pluginArenas",
    MAX_TYPES = 4,
    MAX_PLACES = 8,
    MAX_POINTS = 64,
    MAX_OPTIONS = 24,
    MAX_PLAYERS = 32,
    MIN_TEAMS = 2,
    MAX_TEAMS = 4,
    NAME_MAX = 40,
    SPOT_RADIUS_DEFAULT = 8,
    CONTACT_DEFAULT = 5,

    ---@type table<string, table> "<plugin>:<id>" -> type
    types = {},
    ---@type table<string, table[]> the current map's arenas, by type key (types gone included)
    data = {},
}

local ID_PATTERN = "^%a[%w_%-]*$"
local KINDS = { spawns = true, spots = true }

---@param v any
---@param max integer
---@return string?
local function text(v, max)
    return services_pluginOverlay.cleanText(v, max)
end

---@param v any
---@return string?
local function id(v)
    if type(v) == "string" and #v <= 32 and v:find(ID_PATTERN) then return v end
end

---@param v any
---@return string? "#rrggbb" style colors only (they paint cars)
local function hexColor(v)
    if type(v) ~= "string" then return nil end
    if v:find("^#%x%x%x$") or v:find("^#%x%x%x%x%x%x$") then return v end
end

---@param v any
---@param default number
---@param min number
---@param max number
---@param whole boolean?
---@return number
local function num(v, default, min, max, whole)
    v = tonumber(v)
    if not v or v ~= v then v = default end
    if whole then v = math.floor(v) end
    return math.clamp(v, min, max)
end

-- ---------------------------------------------------------------------------------------------
-- types

--- the engine settings a type may give its own defaults for
local SETTING_KEYS = { "countdown", "gridReadyTimeout", "gridTimeout", "roundDuration", "endTimeout",
    "teamColors", "disableResets", "resetRelockSeconds", "allowStations" }

---@param def any a type as a plugin describes it
---@return table? type, string? why not
local function cleanType(plugin, def)
    if type(def) ~= "table" then return nil, "an arena type must be an object" end
    local tid = id(def.id)
    if not tid then return nil, "an arena type's id must be a word (letters first, then letters, digits, _ or -, 32 at most)" end
    local name = text(def.name, 32)
    if not name then return nil, "arena type " .. tid .. " needs a name" end
    local out = {
        key = plugin .. ":" .. tid, plugin = plugin, id = tid, name = name,
        description = text(def.description, 200),
        teamPick = def.teamPick == true,
        -- always-on arenas : staff may switch an arena to it (true), or every arena is ("only")
        passive = def.passive == "only" and "only" or def.passive == true or nil,
        places = {}, options = {}, lockedOptions = {},
    }

    if def.teams ~= nil then
        if type(def.teams) ~= "table" or #def.teams < M.MIN_TEAMS or #def.teams > M.MAX_TEAMS then
            return nil, string.format("teams : %d to %d of them, or none", M.MIN_TEAMS, M.MAX_TEAMS)
        end
        out.teams = {}
        local seen = {}
        for _, t in ipairs(def.teams) do
            local teamId = type(t) == "table" and id(t.id)
            if not teamId or seen[teamId] then return nil, "each team needs its own id (a word)" end
            seen[teamId] = true
            local color = hexColor(t.color)
            if not color then return nil, "team " .. teamId .. " needs a color like \"#ff3030\"" end
            out.teams[#out.teams + 1] = { id = teamId, label = text(t.label, 32) or teamId, color = color }
        end
    end

    if type(def.places) ~= "table" or #def.places == 0 then return nil, "an arena type needs places" end
    if #def.places > M.MAX_PLACES then return nil, string.format("%d place lists at most", M.MAX_PLACES) end
    local seenPlace, hasSpawns = {}, false
    for _, p in ipairs(def.places) do
        local pid = type(p) == "table" and id(p.id)
        if not pid or seenPlace[pid] then return nil, "each place list needs its own id (a word)" end
        seenPlace[pid] = true
        if not KINDS[p.kind] then return nil, "place " .. pid .. " : kind must be \"spawns\" or \"spots\"" end
        local place = { id = pid, label = text(p.label, 32) or pid, kind = p.kind }
        if p.team ~= nil then
            if not out.teams or not table.find(out.teams, function(t) return t.id == p.team end) then
                return nil, "place " .. pid .. " : no team " .. tostring(p.team)
            end
            place.team = p.team
        end
        place.min = num(p.min, p.kind == "spawns" and 1 or 0, 0, M.MAX_POINTS, true)
        place.max = num(p.max, M.MAX_POINTS, 1, M.MAX_POINTS, true)
        if place.max < place.min then return nil, "place " .. pid .. " : max is under min" end
        if p.kind == "spots" then
            place.radius = num(p.radius, M.SPOT_RADIUS_DEFAULT, 1, 100)
            -- cars going through are measured (ArenaMeasured)
            place.measure = p.measure == true or nil
        end
        if p.kind == "spawns" then hasSpawns = true end
        out.places[#out.places + 1] = place
    end
    if not hasSpawns and out.passive ~= "only" then return nil, "an arena type needs a spawns list" end

    if def.options ~= nil then
        if type(def.options) ~= "table" then return nil, "options must be a list" end
        if #def.options > M.MAX_OPTIONS then return nil, string.format("%d options at most", M.MAX_OPTIONS) end
        for _, o in ipairs(def.options) do
            local opt, why = services_pluginUi.cleanOption(o, "arena")
            if not opt then return nil, why end
            if table.find(out.options, function(x) return x.id == opt.id end) then
                return nil, "option " .. opt.id .. " twice"
            end
            out.options[#out.options + 1] = opt
        end
    end
    if def.locked == true then
        for _, o in ipairs(out.options) do out.lockedOptions[#out.lockedOptions + 1] = o.id end
    elseif type(def.locked) == "table" then
        for _, oid in ipairs(def.locked) do
            if table.find(out.options, function(x) return x.id == oid end) then
                out.lockedOptions[#out.lockedOptions + 1] = oid
            end
        end
    end

    out.contactDistance = num(def.contactDistance, M.CONTACT_DEFAULT, 1, 50)
    out.minPlayers = num(def.minPlayers, 2, 1, M.MAX_PLAYERS, true)
    out.maxPlayers = num(def.maxPlayers, M.MAX_PLAYERS, out.minPlayers, M.MAX_PLAYERS, true)
    out.defaults = {}
    if type(def.defaults) == "table" then
        for _, k in ipairs(SETTING_KEYS) do out.defaults[k] = def.defaults[k] end
    end
    return out
end

---@param t table a type
---@return table what every player's game gets
local function typeOut(t)
    return {
        key = t.key, plugin = t.plugin, id = t.id, name = t.name, description = t.description,
        teams = t.teams, teamPick = t.teamPick, places = t.places, options = t.options,
        lockedOptions = t.lockedOptions, passive = t.passive, minPlayers = t.minPlayers, maxPlayers = t.maxPlayers,
        defaults = t.defaults,
    }
end

-- ---------------------------------------------------------------------------------------------
-- arenas

---@param point any
---@param place table
---@return table? point, string? why not
local function cleanPoint(point, place)
    if type(point) ~= "table" or type(point.pos) ~= "table" then return nil, "a point needs a position" end
    local x, y, z = tonumber(point.pos.x), tonumber(point.pos.y), tonumber(point.pos.z)
    if not x or not y or not z then return nil, "a point needs a position" end
    local out = { pos = { x = x, y = y, z = z } }
    if place.kind == "spawns" then
        local d = point.dir
        local dx, dy, dz = type(d) == "table" and tonumber(d.x), type(d) == "table" and tonumber(d.y),
            type(d) == "table" and tonumber(d.z)
        if not dx or not dy or not dz then return nil, place.label .. " : each spawn needs a direction" end
        out.dir = { x = dx, y = dy, z = dz }
    else
        out.radius = num(point.radius, place.radius, 1, 100)
    end
    return out
end

--- checks an arena against its type, in place
---@param t table
---@param arena table
---@return string? why not
local function cleanArena(t, arena)
    if type(arena) ~= "table" then return "an arena must be an object" end
    arena.name = type(arena.name) == "string" and arena.name:trim() or ""
    if #arena.name > M.NAME_MAX then arena.name = arena.name:sub(1, M.NAME_MAX) end
    if #arena.name == 0 then return "The arena needs a name" end
    arena.enabled = arena.enabled == true
    arena.passive = t.passive == "only" or (t.passive == true and arena.passive == true) or nil

    -- placed props (services/props.lua), spawned by each client for the arena's rounds
    local props, propsErr = services_props.sanitize(arena.props, "An arena")
    if not props then return propsErr end
    arena.props = props

    local places = {}
    local given = type(arena.places) == "table" and arena.places or {}
    for _, place in ipairs(t.places) do
        local list = {}
        if type(given[place.id]) == "table" then
            for _, p in ipairs(given[place.id]) do
                if #list >= place.max then break end
                local point, why = cleanPoint(p, place)
                if not point then return why end
                list[#list + 1] = point
            end
        end
        places[place.id] = list
    end
    arena.places = places
    if arena.enabled then
        for _, place in ipairs(t.places) do
            -- nobody spawns in an always-on arena
            if #places[place.id] < place.min and not (arena.passive and place.kind == "spawns") then
                return string.format("Enabling needs at least %d point(s) in %s", place.min, place.label)
            end
        end
    end

    local options = {}
    local givenOptions = type(arena.options) == "table" and arena.options or {}
    for _, o in ipairs(t.options) do
        local v = services_pluginUi.valueFor(o, givenOptions[o.id])
        if v == nil then v = o.default end
        options[o.id] = v
    end
    arena.options = options
    arena.settings = type(arena.settings) == "table" and arena.settings or {}
    return nil
end

--- spawn points a round on this arena has, all lists together
---@param t table
---@param arena table
---@return integer
local function capacity(t, arena)
    local n = 0
    for _, place in ipairs(t.places) do
        if place.kind == "spawns" then n = n + #((arena.places or {})[place.id] or {}) end
    end
    return math.min(n, t.maxPlayers)
end

--- an arena a round can start on right now
---@param t table?
---@param arena table?
---@return boolean
local function isPlayable(t, arena)
    if not t or not arena or arena.enabled ~= true or t.passive == "only" or (t.passive and arena.passive) then
        return false
    end
    for _, place in ipairs(t.places) do
        if #((arena.places or {})[place.id] or {}) < place.min then return false end
    end
    return capacity(t, arena) >= t.minPlayers
end

--- an arena that's always on (services/pluginArenaPassive.lua)
---@param t table?
---@param arena table?
---@return boolean
local function isPassive(t, arena)
    if not t or not arena or arena.enabled ~= true or not t.passive or
        (t.passive ~= "only" and arena.passive ~= true) then
        return false
    end
    for _, place in ipairs(t.places) do
        if place.kind == "spots" and #((arena.places or {})[place.id] or {}) < place.min then return false end
    end
    return true
end

--- the engine's settings for a round : the start form's, else the arena's, else the type's, else
--- BeamJoy's own (the same as infected's)
---@param t table
---@param arena table
---@param overrides table?
---@return table
local function buildSettings(t, arena, overrides)
    overrides = type(overrides) == "table" and overrides or {}
    local stored = type(arena.settings) == "table" and arena.settings or {}
    local function pick(k)
        if overrides[k] ~= nil then return overrides[k] end
        if stored[k] ~= nil then return stored[k] end
        return t.defaults[k]
    end
    local function flag(k, default)
        local v = pick(k)
        if v == nil then return default end
        return v == true
    end
    local config = overrides.config
    if type(config) ~= "table" then config = stored.config end
    if type(config) ~= "table" or type(config.model) ~= "string" or type(config.config) ~= "string" then
        config = nil
    end
    return {
        countdown = num(pick("countdown"), 10, 0, 600),
        gridReadyTimeout = num(pick("gridReadyTimeout"), 15, 0, 600),
        gridTimeout = num(pick("gridTimeout"), 120, 10, 3600),
        roundDuration = num(pick("roundDuration"), 10, 0, 120),
        endTimeout = num(pick("endTimeout"), 10, 3, 120),
        teamColors = flag("teamColors", true),
        disableResets = flag("disableResets", false),
        resetRelockSeconds = num(pick("resetRelockSeconds"), 1, 0, 60),
        allowStations = flag("allowStations", false),
        config = config,
    }
end

--- the plugin's options for a round : the arena's, with what the starter changed (locked ones
--- excepted)
---@param t table
---@param arena table
---@param chosen table?
---@return table
local function optionValues(t, arena, chosen)
    local out = {}
    chosen = type(chosen) == "table" and chosen or {}
    for _, o in ipairs(t.options) do
        local v = (arena.options or {})[o.id]
        if not table.includes(t.lockedOptions, o.id) then
            local c = services_pluginUi.valueFor(o, chosen[o.id])
            if c ~= nil then v = c end
        end
        if v == nil then v = o.default end
        out[o.id] = v
    end
    return out
end

-- ---------------------------------------------------------------------------------------------
-- storage and the players' copy

local function cacheOut()
    local types, arenas = {}, {}
    local keys = table.keys(M.types)
    table.sort(keys)
    for _, key in ipairs(keys) do
        types[#types + 1] = typeOut(M.types[key])
        arenas[key] = M.data[key] or {}
    end
    return { types = types, arenas = arenas }
end

local function pushCacheToAll()
    local caches = { pluginArenas = cacheOut() }
    communications_tx.sendToPlayer(communications_tx.ALL_PLAYERS, "sendCache", caches)
    if services_pluginArenaPassive then services_pluginArenaPassive.sync() end
end

local function loadData()
    local stored = dao_activity.get(services_core.getCurrentMap(), M.ACTIVITY_TYPE)
    M.data = {}
    if type(stored) == "table" then
        for key, list in pairs(stored) do
            if type(key) == "string" and table.isArray(list) then M.data[key] = list end
        end
    end
end

local function saveData()
    dao_activity.save(services_core.getCurrentMap(), M.ACTIVITY_TYPE, M.data)
end

---@param key string
---@return table[]
local function arenasOf(key)
    return M.data[key] or {}
end

---@param key string
---@param arenaId any
---@return table?, integer?
local function getArena(key, arenaId)
    arenaId = tonumber(arenaId)
    for i, a in ipairs(arenasOf(key)) do
        if a.id == arenaId then return a, i end
    end
end

-- ---------------------------------------------------------------------------------------------
-- registering

---@param plugin string
---@param def table
---@return boolean, string?
local function register(plugin, def)
    local t, why = cleanType(plugin, def)
    if not t then return false, why end
    if not M.types[t.key] then
        local count = 0
        for _, other in pairs(M.types) do
            if other.plugin == plugin then count = count + 1 end
        end
        if count >= M.MAX_TYPES then return false, string.format("%d arena types per plugin at most", M.MAX_TYPES) end
    end
    M.types[t.key] = t
    pushCacheToAll()
    return true
end

--- takes one type (or every type of the plugin's) away ; their rounds end (pluginArenaGrid)
---@param plugin string
---@param typeId string?
---@return string[] the keys removed
local function unregister(plugin, typeId)
    local removed = {}
    for key, t in pairs(M.types) do
        if t.plugin == plugin and (typeId == nil or t.id == typeId) then removed[#removed + 1] = key end
    end
    table.sort(removed)
    for _, key in ipairs(removed) do M.types[key] = nil end
    if #removed > 0 then
        if services_pluginArenaGrid then services_pluginArenaGrid.endType(removed, "pluginGone") end
        pushCacheToAll()
    end
    return removed
end

-- ---------------------------------------------------------------------------------------------
-- the editor

---@param ctxt table
---@return boolean
local function canEdit(ctxt)
    return not ctxt.sender or services_permissions.hasAllPermissions(ctxt.senderID, BJ_PERMISSIONS.EditInfectedArenas)
end

---@param ctxt table
---@param ok boolean
---@param err string
---@param arenaId integer?
local function answer(ctxt, ok, err, arenaId)
    if not ctxt.sender then return end
    if not ok and err ~= "" then communications_tx.sendToPlayer(ctxt.senderID, "toast", "error", err) end
    communications_tx.sendToPlayer(ctxt.senderID, "pluginArenaSaved", ok, err, arenaId)
end

local function arenaSave(ctxt, key, arena)
    if not canEdit(ctxt) then
        return answer(ctxt, false, services_lang.get("error.insufficientPermissions", ctxt.sender and ctxt.sender.lang))
    end
    local t = type(key) == "string" and M.types[key]
    if not t then return answer(ctxt, false, "That arena type isn't available") end
    local err = cleanArena(t, arena)
    if not err and table.any(arenasOf(key), function(a) return a.name == arena.name and a.id ~= tonumber(arena.id) end) then
        err = "Another arena of this type on this map already has that name"
    end
    if err then return answer(ctxt, false, err) end

    M.data[key] = M.data[key] or {}
    local _, index = getArena(key, arena.id)
    if index then
        M.data[key][index] = arena
    else
        local nextId = 0
        for _, a in ipairs(M.data[key]) do nextId = math.max(nextId, tonumber(a.id) or 0) end
        arena.id = nextId + 1
        table.insert(M.data[key], arena)
    end
    saveData()
    answer(ctxt, true, "", arena.id)
    pushCacheToAll()
end

local function arenaDelete(ctxt, key, arenaId)
    if not canEdit(ctxt) then
        return answer(ctxt, false, services_lang.get("error.insufficientPermissions", ctxt.sender and ctxt.sender.lang))
    end
    local _, index = getArena(key, arenaId)
    if not index then return answer(ctxt, false, "No such arena") end
    table.remove(M.data[key], index)
    saveData()
    answer(ctxt, true, "")
    pushCacheToAll()
end

local function onInit()
    loadData()
    communications_rx.addHandler("pluginArenaSave", M.arenaSave)
    communications_rx.addHandler("pluginArenaDelete", M.arenaDelete)
end

local function onMapChanged()
    loadData()
    pushCacheToAll()
end

local function onBJRequestCache(caches)
    caches.pluginArenas = cacheOut()
end

M.onInit = onInit
M.onMapChanged = onMapChanged
M.onBJRequestCache = onBJRequestCache

M.register = register
M.unregister = unregister
M.arenasOf = arenasOf
M.getArena = getArena
M.isPlayable = isPlayable
M.isPassive = isPassive
M.capacity = capacity
M.buildSettings = buildSettings
M.optionValues = optionValues
M.arenaSave = arenaSave
M.arenaDelete = arenaDelete

return M
