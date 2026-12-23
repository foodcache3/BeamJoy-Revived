--- The plugin API's arena methods (services/api.lua carries the requests ; this adds to its
--- method table) : arena types (services/pluginArenas.lua), the plugin's own actions in its rounds
--- (services/pluginArenaGrid.lua, services/pluginArenaWatch.lua), and gps.follow, a GPS route that
--- follows a player's car. Also turns the rounds' events into plugin events (BJAPI_Arena*), each
--- with the plugin it's for, the session and the arena.

local M = {
    dependencies = { "services_api", "services_core", "services_pluginArenas", "services_pluginArenaGrid",
        "services_pluginArenaVehicles", "services_pluginArenaWatch", "services_pluginArenaPassive", "communications_tx" },

    ---@type table<integer, {target: integer, plugin: string, sessionId: string?}> viewer -> who their route follows
    follows = {},
}

local function absent(v)
    return v == nil or (type(v) == "table" and next(v) == nil)
end

local function pluginOf(ctx)
    if ctx.plugin then return ctx.plugin end
    return nil, "this method needs your plugin's name in the request's `from` (the helper sends it)"
end

---@param v any
---@return integer?
local function pid(v)
    v = tonumber(v)
    return v and math.floor(v) or nil
end

--- a round, or an always-on arena
---@param sessionId any
---@return table?
local function sessionOf(sessionId)
    if type(sessionId) ~= "string" then return nil end
    return services_pluginArenaGrid.sessions[sessionId] or services_pluginArenaPassive.sessions[sessionId]
end

--- one of the plugin's own sessions
---@return table? session, string? code, string? why
local function ownSession(params, plugin)
    local session = sessionOf(params.sessionId)
    if not session then return nil, "notFound", "no arena session " .. tostring(params.sessionId) end
    if session.plugin ~= plugin then return nil, "forbidden", "that session is another plugin's" end
    return session
end

--- the participants of an arena session (of one team when given ; an always-on arena's are the
--- players driving around) : nil when there's no such session
---@param sessionId any
---@param team string?
---@return integer[]?
local function arenaAudience(sessionId, team)
    local session = sessionOf(sessionId)
    if not session then return nil end
    if session.passive then return services_pluginArenaPassive.audience() end
    local list = {}
    session.participants:forEach(function(p)
        if absent(team) or p.team == team then list[#list + 1] = p.playerID end
    end)
    table.sort(list)
    return list
end

---@param session table
---@return table
local function sessionOut(session)
    return {
        sessionId = session.id, type = session.key, state = session.state,
        arena = { id = session.arenaId, name = session.arenaName },
        options = session.options, players = services_pluginArenaGrid.playersOut(session),
        passive = session.passive or nil,
        places = session.passive and services_pluginArenaGrid.placesOut(session) or nil,
    }
end

--- an arena action : checks the plugin and its round, then runs fn(session, params, ctx) -> ok, why
local function action(fn)
    return function(params, ctx)
        local plugin, perr = pluginOf(ctx)
        if not plugin then return nil, "badParams", perr end
        local session, code, why = ownSession(params, plugin)
        if not session then return nil, code, why end
        if session.passive then return nil, "badParams", "that's an always-on arena : it has no round" end
        local ok, err = fn(session, params, ctx)
        if not ok then return nil, "badParams", err end
        return ok == services_api.LATER and ok or {}
    end
end

local function install()
    local methods = services_api.methods

    methods["arenas.register"] = function(params, ctx)
        local plugin, perr = pluginOf(ctx)
        if not plugin then return nil, "badParams", perr end
        local ok, why = services_pluginArenas.register(plugin, params)
        if not ok then return nil, "badParams", why end
        return { key = plugin .. ":" .. params.id }
    end

    methods["arenas.unregister"] = function(params, ctx)
        local plugin, perr = pluginOf(ctx)
        if not plugin then return nil, "badParams", perr end
        return { removed = services_pluginArenas.unregister(plugin, not absent(params.id) and params.id or nil) }
    end

    methods["arenas.sessions"] = function(_, ctx)
        local plugin, perr = pluginOf(ctx)
        if not plugin then return nil, "badParams", perr end
        local list = {}
        services_pluginArenaGrid.sessions:forEach(function(s)
            if s.plugin == plugin then list[#list + 1] = sessionOut(s) end
        end)
        services_pluginArenaPassive.sessions:forEach(function(s)
            if s.plugin == plugin then list[#list + 1] = sessionOut(s) end
        end)
        return { sessions = list }
    end

    methods["arena.setTeam"] = action(function(s, p)
        return services_pluginArenaGrid.setTeam(s, pid(p.playerId), p.team)
    end)
    methods["arena.setColor"] = action(function(s, p)
        return services_pluginArenaGrid.setColor(s, pid(p.playerId), p.clear ~= true and p.color or nil)
    end)
    methods["arena.setStatus"] = action(function(s, p)
        return services_pluginArenaGrid.setStatus(s, pid(p.playerId), p.status, p.label)
    end)
    methods["arena.setScores"] = action(function(s, p)
        return services_pluginArenaGrid.setScores(s, { teams = p.teams, players = p.players })
    end)
    methods["arena.setText"] = action(function(s, p)
        return services_pluginArenaGrid.setText(s, p.text)
    end)
    methods["arena.setFloor"] = action(function(s, p)
        return services_pluginArenaWatch.setFloor(s, p)
    end)
    methods["arena.respawn"] = action(function(s, p)
        return services_pluginArenaGrid.respawn(s, pid(p.playerId))
    end)
    -- extra vehicles (services/pluginArenaVehicles.lua) : answered once the player's game has it
    methods["arena.spawnVehicle"] = action(function(s, p, ctx)
        if not ctx.respond then return false, "no way to answer later" end
        local ok, why = services_pluginArenaVehicles.spawn(s, p, ctx.respond)
        return ok and services_api.LATER, why
    end)
    methods["arena.removeVehicle"] = action(function(s, p)
        return services_pluginArenaVehicles.remove(s, p.playerId, p.vid)
    end)
    methods["arena.enterVehicle"] = action(function(s, p)
        return services_pluginArenaVehicles.enter(s, p.playerId, not absent(p.vid) and p.vid or nil)
    end)
    methods["arena.end"] = action(function(s, p)
        if s.state ~= "GAME" then return false, "only during the game" end
        services_pluginArenaGrid.finish(s, { winners = p.winners, result = p.result }, "plugin")
        return true
    end)

    --- a GPS route that follows a player's car, kept up by each viewer's own game ; targeted like
    --- gps.set (everyone, players, playerId, or a race or arena sessionId, an arena's with `team`)
    methods["gps.follow"] = function(params, ctx)
        local plugin, perr = pluginOf(ctx)
        if not plugin then return nil, "badParams", perr end
        local clear = params.clear == true
        local target = not clear and pid(params.target) or nil
        if not clear and not target then return nil, "badParams", "target (a player ID), or clear = true" end
        local targets = (params.players ~= nil and 1 or 0) + (not absent(params.playerId) and 1 or 0) +
            (not absent(params.sessionId) and 1 or 0)
        if targets > 1 then return nil, "badParams", "players, playerId or sessionId : one of them" end
        local audience, sessionId
        if params.players ~= nil then
            if type(params.players) ~= "table" then return nil, "badParams", "players must be a list of player IDs" end
            audience = {}
            for _, v in ipairs(params.players) do
                local id = pid(v)
                if not id then return nil, "badParams", "players must be a list of player IDs" end
                audience[#audience + 1] = id
            end
        elseif not absent(params.playerId) then
            local id = pid(params.playerId)
            if not id then return nil, "badParams", "playerId must be a player ID" end
            audience = { id }
        elseif not absent(params.sessionId) then
            audience = arenaAudience(params.sessionId, params.team)
            sessionId = params.sessionId
            if not audience and services_raceGrid and services_raceGrid.sessions[params.sessionId] then
                audience = services_raceGrid.audienceOf(services_raceGrid.sessions[params.sessionId], "all")
            end
            if not audience then return nil, "notFound", "no session " .. tostring(params.sessionId) end
        end
        local payload = { target = target, plugin = plugin }
        local function note(viewer)
            if target then
                M.follows[viewer] = { target = target, plugin = plugin, sessionId = sessionId }
            else
                M.follows[viewer] = nil
            end
        end
        if audience then
            for _, v in ipairs(audience) do note(v) end
            if #audience > 0 then communications_tx.sendToPlayers(audience, "pluginGpsFollow", payload) end
        else
            services_players.players:forEach(function(p) note(p.playerID) end)
            communications_tx.sendToPlayer(communications_tx.ALL_PLAYERS, "pluginGpsFollow", payload)
        end
        return { players = audience and #audience or nil }
    end
end

--- the rounds' events, out to the plugins
local function emitArena(name, session, data)
    local out = {}
    for k, v in pairs(data or {}) do out[k] = v end
    out.plugin = session.plugin
    out.sessionId = session.id
    out.arena = { type = session.key, id = session.arenaId, name = session.arenaName }
    out.map = services_core.getCurrentMap()
    out.passive = session.passive or nil
    services_api.emit(name, out)
    if name == "ArenaEnded" then
        for viewer, f in pairs(M.follows) do
            if f.sessionId == session.id then M.follows[viewer] = nil end
        end
        if services_api.clearSessionMarkers then services_api.clearSessionMarkers(session.id) end
    end
end

local function onInit()
    install()
    services_pluginArenaGrid.emit = emitArena
end

local function onPlayerDisconnect(playerID)
    M.follows[playerID] = nil
    local viewers = {}
    for viewer, f in pairs(M.follows) do
        if f.target == playerID then viewers[#viewers + 1] = viewer end
    end
    for _, viewer in ipairs(viewers) do
        local f = M.follows[viewer]
        M.follows[viewer] = nil
        communications_tx.sendToPlayer(viewer, "pluginGpsFollow", { target = nil, plugin = f.plugin })
    end
end

M.onInit = onInit
M.onPlayerDisconnect = onPlayerDisconnect
M.arenaAudience = arenaAudience
M.sessionOf = sessionOf
M.emitArena = emitArena

return M
