--- Extra vehicles for the players of a plugin arena round (the plugin API's arena.spawnVehicle,
--- direct request). BeamMP only lets a player's own game spawn their vehicles, so the server asks
--- it to, and lets that one vehicle in over the player's vehicle cap when BeamMP announces it
--- (services/vehicles.lua's addVehicle asks claim() below). They belong to the round : gone when
--- it ends, or when their player leaves it.

local M = {
    dependencies = { "services_players", "services_vehicles", "services_clockSync", "services_pluginArenaGrid",
        "communications_tx", "communications_rx" },

    MAX_PER_PLAYER = 4,
    --- how long the player's game has to spawn it
    WAIT_MS = 9000,
    --- one that comes later still is let in and taken away again, up to this long after
    LATE_MS = 60000,
    --- how long the player's game has to take its extras away itself, before the server does
    REMOVE_AFTER_MS = 2000,

    --- `over` : answered already (too late, or the round ended), still watched for
    ---@type {token: string, playerID: integer, sessionId: string, model: string, deadline: number, respond: function, over: boolean?}[]
    pending = {},
    ---@type {playerID: integer, vid: integer?, sessionId: string, at: number}[] extras to be gone by `at`
    leaving = {},
}

---@param playerID integer
---@return table? player
local function playerOf(playerID)
    return services_players.players:find(function(p) return p.playerID == playerID end)
end

--- a player's extras (of one round when given)
---@param playerID integer
---@param sessionId string?
---@return table[] their vehicle records
local function extrasOf(playerID, sessionId)
    local player = playerOf(playerID)
    local list = {}
    for _, v in pairs(player and player.vehicles or {}) do
        if v.extra and (sessionId == nil or v.extra == sessionId) then list[#list + 1] = v end
    end
    table.sort(list, function(a, b) return (tonumber(a.vid) or 0) < (tonumber(b.vid) or 0) end)
    return list
end

---@param v any
---@param pattern string
---@return string?
local function word(v, pattern)
    return type(v) == "string" and #v > 0 and #v <= 64 and v:find(pattern) and v or nil
end

---@param v any
---@return table?
local function xyz(v)
    if type(v) ~= "table" then return nil end
    local x, y, z = tonumber(v.x or v[1]), tonumber(v.y or v[2]), tonumber(v.z or v[3])
    if not x or not y or not z or x ~= x or y ~= y or z ~= z then return nil end
    return { x = x, y = y, z = z }
end

--- where it goes : a position of the plugin's, one of the arena's points, or (nil) beside their car
---@param session table
---@param params table
---@return boolean ok, table|string? spot or why not
local function spotOf(session, params)
    if params.place ~= nil and params.place ~= "" then
        local list = type(params.place) == "string" and session.arena.places[params.place]
        if not list then return false, "no place " .. tostring(params.place) end
        local point = list[math.floor(tonumber(params.index) or 1)]
        if not point then return false, "no such point in " .. params.place end
        return true, { pos = point.pos, dir = xyz(params.dir) or point.dir }
    elseif params.pos ~= nil then
        local pos = xyz(params.pos)
        if not pos then return false, "pos needs x, y and z" end
        return true, { pos = pos, dir = xyz(params.dir) }
    end
    return true, nil
end

--- asks a player's game for one more vehicle ; answers through respond once it's there (or isn't)
---@param session table
---@param params table {playerId, model, config?, place?, index?, pos?, dir?, color?, enter?}
---@param respond fun(ok: boolean, result: table)
---@return boolean ok, string? why
local function spawn(session, params, respond)
    local playerID = tonumber(params.playerId)
    playerID = playerID and math.floor(playerID)
    if not playerID or not session.participants[playerID] then return false, "no such player in this round" end
    if session.state ~= "GAME" and session.state ~= "COUNTDOWN" then return false, "only during the round" end
    local model = word(params.model, "^[%w_%-]+$")
    if not model or model == services_vehicles.WALKING then return false, "model : a vehicle's name, like \"pickup\"" end
    local config
    if params.config ~= nil and params.config ~= "" then
        config = word(params.config, "^[%w_%- %.%(%)]+$")
        if not config then return false, "config : one of that model's configurations, by its file's name" end
    end
    local color
    if params.color ~= nil and params.color ~= "" then
        color = word(params.color, "^#%x%x%x%x%x%x$")
        if not color then return false, "color must look like \"#ffd700\"" end
    end
    local ok, spot = spotOf(session, params)
    if not ok then return false, spot --[[@as string]] end

    local count = #extrasOf(playerID)
    for _, p in ipairs(M.pending) do
        if p.playerID == playerID and not p.over then count = count + 1 end
    end
    if count >= M.MAX_PER_PLAYER then
        return false, string.format("%d extra vehicles per player at most", M.MAX_PER_PLAYER)
    end

    local token = UUID()
    M.pending[#M.pending + 1] = { token = token, playerID = playerID, sessionId = session.id, model = model,
        deadline = services_clockSync.nowMs() + M.WAIT_MS, respond = respond }
    communications_tx.sendToPlayer(playerID, "pluginArenaVehicleSpawn", {
        token = token, sessionId = session.id, model = model, config = config,
        pos = spot and spot.pos, dir = spot and spot.dir, color = color, enter = params.enter == true,
    })
    return true
end

--- answers that it won't come ; if it does all the same, claim() has it taken away
---@param p table one of M.pending
---@param code string
---@param why string
local function refuse(p, code, why)
    if p.over then return end
    p.over = true
    p.respond(false, { code = code, message = why })
end

--- a vehicle of this player's just arrived : whether it's one a round asked for
---@param playerID integer
---@param model string
---@param vid integer
---@return string? sessionId the round it belongs to
local function claim(playerID, model, vid)
    for i, p in ipairs(M.pending) do
        if p.playerID == playerID and p.model == model then
            table.remove(M.pending, i)
            if p.over then
                M.leaving[#M.leaving + 1] = { playerID = playerID, vid = vid, sessionId = p.sessionId,
                    at = services_clockSync.nowMs() + M.REMOVE_AFTER_MS }
            else
                p.respond(true, { playerId = playerID, vid = vid, model = model })
            end
            return p.sessionId
        end
    end
end

--- the player's game couldn't spawn it
---@param ctxt table
---@param token any
---@param why any
local function onFailed(ctxt, token, why)
    for i, p in ipairs(M.pending) do
        if p.token == token and p.playerID == ctxt.senderID then
            refuse(p, "failed", why == "model" and "that player's game doesn't have this vehicle" or
                "that player's game couldn't spawn it")
            table.remove(M.pending, i)
            return
        end
    end
end

---@param session table
---@param playerID any
---@param vid any
---@return table? record, string? why
local function ownExtra(session, playerID, vid)
    playerID, vid = tonumber(playerID), tonumber(vid)
    if not playerID or not session.participants[math.floor(playerID)] then return nil, "no such player in this round" end
    local veh = vid and table.find(extrasOf(math.floor(playerID), session.id), function(v) return v.vid == vid end)
    if not veh then return nil, "no such extra vehicle (vid, as arena.spawnVehicle answered)" end
    return veh
end

--- takes one extra away
---@return boolean, string?
local function remove(session, playerID, vid)
    local veh, why = ownExtra(session, playerID, vid)
    if not veh then return false, why end
    playerID = math.floor(tonumber(playerID))
    communications_tx.sendToPlayer(playerID, "pluginArenaVehicleRemove", session.id, veh.vid)
    M.leaving[#M.leaving + 1] = { playerID = playerID, vid = veh.vid, sessionId = session.id,
        at = services_clockSync.nowMs() + M.REMOVE_AFTER_MS }
    return true
end

--- puts a player in one of their extras, or back in their own car (no vid)
---@return boolean, string?
local function enter(session, playerID, vid)
    playerID = tonumber(playerID)
    playerID = playerID and math.floor(playerID)
    if not playerID or not session.participants[playerID] then return false, "no such player in this round" end
    if vid ~= nil and vid ~= "" then
        local veh, why = ownExtra(session, playerID, vid)
        if not veh then return false, why end
        vid = veh.vid
    else
        vid = nil
    end
    communications_tx.sendToPlayer(playerID, "pluginArenaVehicleEnter", session.id, vid)
    return true
end

--- a player's part in a round is over (they left it, or it ended) : their game takes its extras
--- away, the server whatever is left of them a moment later
---@param sessionId string
---@param playerID integer
local function release(sessionId, playerID)
    for _, p in ipairs(M.pending) do
        if p.playerID == playerID and p.sessionId == sessionId then refuse(p, "notFound", "the round is over") end
    end
    if #extrasOf(playerID, sessionId) == 0 then return end
    communications_tx.sendToPlayer(playerID, "pluginArenaVehicleRemove", sessionId)
    M.leaving[#M.leaving + 1] = { playerID = playerID, sessionId = sessionId,
        at = services_clockSync.nowMs() + M.REMOVE_AFTER_MS }
end

local function onSlowUpdate()
    local now = services_clockSync.nowMs()
    for i = #M.pending, 1, -1 do
        local p = M.pending[i]
        if now >= p.deadline then
            refuse(p, "timeout", "the vehicle never arrived (is MaxCars in ServerConfig.toml high enough?)")
        end
        if now >= p.deadline + M.LATE_MS then table.remove(M.pending, i) end
    end
    for i = #M.leaving, 1, -1 do
        local l = M.leaving[i]
        if now >= l.at then
            table.remove(M.leaving, i)
            local player = playerOf(l.playerID)
            for _, v in ipairs(extrasOf(l.playerID, l.sessionId)) do
                if l.vid == nil or l.vid == v.vid then services_vehicles.removeVehicle(player, v) end
            end
        end
    end
end

local function onPlayerDisconnect(playerID)
    for i = #M.pending, 1, -1 do
        if M.pending[i].playerID == playerID then
            refuse(M.pending[i], "notFound", "the player left")
            table.remove(M.pending, i)
        end
    end
end

local function onInit()
    communications_rx.addHandler("pluginArenaVehicleFailed", onFailed)
end

M.onInit = onInit
M.onSlowUpdate = onSlowUpdate
M.onPlayerDisconnect = onPlayerDisconnect

M.extrasOf = extrasOf
M.spawn = spawn
M.claim = claim
M.remove = remove
M.enter = enter
M.release = release

return M
