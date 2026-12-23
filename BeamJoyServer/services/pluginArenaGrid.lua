--- Rounds of plugin arena types (services/pluginArenas.lua) : the lobby, ready-up, countdown, the
--- game and the results, the same flow as infectedGrid.lua, with the rules left to the plugin. The
--- plugin hears what happens through events (services/api.lua's emitArena) and acts through
--- methods (arena.*), which land in the functions below.
---
--- States : LOBBY -> COUNTDOWN -> GAME -> FINISHED. Several rounds can run at once, one per player.
--- A participant is "playing", "out" (frozen and ghosted, still watching) or "done" (finished
--- safely, same treatment). When nobody is playing any more, or the round's time is up, the plugin
--- has END_GRACE_S seconds to end it with its own result before BeamJoy ends it itself : a plugin
--- that stopped answering never leaves a round running forever.

local M = {
    dependencies = { "services_pluginArenas", "services_clockSync", "services_identity", "utils_async",
        "communications_tx", "communications_rx" },

    ---@type tablelib<string, table>
    sessions = Table(),

    END_GRACE_S = 5,
    STATUSES = { playing = true, out = true, done = true },
    LABEL_MAX = 32,
    TEXT_MAX = 80,
}

--- replaced by services/api.lua (the plugin events) ; a no-op until then
---@param name string
---@param session table
---@param data table?
M.emit = function(name, session, data) end

local function taskKey(session, what)
    return "BJPluginArena-" .. session.id .. "-" .. what
end

---@param playerID integer
---@return table?
local function findSessionByParticipant(playerID)
    return M.sessions:find(function(s) return s.participants[playerID] ~= nil end)
end

local function displayName(p)
    return services_identity.getIdentityKey(p.playerID) or p.playerName
end

local function addParticipant(session, playerID, playerName)
    session.participants[playerID] = {
        playerID = playerID,
        playerName = playerName,
        ready = false,
        status = "playing",
    }
end

---@param session table
---@param p table
---@return table what plugins get for a player
local function playerOut(session, p)
    return {
        id = p.playerID, name = displayName(p), team = p.team, status = p.status, label = p.label,
        spawn = p.spawnPos and { pos = p.spawnPos, dir = p.spawnDir } or nil,
    }
end

---@param session table
---@return table[]
local function playersOut(session)
    local list = {}
    session.participants:forEach(function(p) list[#list + 1] = playerOut(session, p) end)
    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end

--- the arena's places as plugins get them : {<placeId> = [{pos, dir?, radius?}]}
---@param session table
---@return table
local function placesOut(session)
    local out = {}
    for _, place in ipairs(session.places) do
        local list = {}
        for i, pt in ipairs(session.arena.places[place.id] or {}) do
            list[i] = { pos = pt.pos, dir = pt.dir, radius = pt.radius or (place.kind == "spots" and place.radius or nil) }
        end
        out[place.id] = list
    end
    return out
end

local function teamExists(session, team)
    return session.teams ~= nil and table.find(session.teams, function(t) return t.id == team end) ~= nil
end

-- ---------------------------------------------------------------------------------------------
-- what players see

local function summarize(session)
    local starter = session.participants[session.starterID]
    return {
        id = session.id, key = session.key, typeName = session.typeName,
        arenaId = session.arenaId, arenaName = session.arenaName,
        starterName = starter and displayName(starter) or "?",
        participantCount = session.participants:length(),
        maxParticipants = session.maxParticipants,
        minParticipants = session.minParticipants,
        state = session.state,
    }
end

local function buildPayload(session)
    local now = GetCurrentTime()
    local payload = {
        id = session.id, key = session.key, plugin = session.plugin, typeName = session.typeName,
        arenaId = session.arenaId, arenaName = session.arenaName, starterID = session.starterID,
        state = session.state, settings = session.settings, options = session.options,
        teams = session.teams, teamPick = session.teamPick,
        maxParticipants = session.maxParticipants, minParticipants = session.minParticipants,
        scores = session.scores, hudText = session.hudText, goAtMs = session.goAtMs,
        result = session.result, winners = session.winners, reason = session.reason,
        participants = {},
    }
    session.participants:forEach(function(p)
        payload.participants[#payload.participants + 1] = {
            playerID = p.playerID, playerName = p.playerName, displayName = displayName(p),
            team = p.team, status = p.status, label = p.label, color = p.color, ready = p.ready,
            spawnPos = p.spawnPos, spawnDir = p.spawnDir,
        }
    end)
    table.sort(payload.participants, function(a, b) return a.playerID < b.playerID end)
    if session.state == "LOBBY" then
        payload.gridReadySecondsLeft = session.allReadyAt and
            math.max(0, math.ceil(session.settings.gridReadyTimeout - (now - session.allReadyAt))) or nil
        payload.gridTimeoutSecondsLeft = math.max(0, math.ceil(session.settings.gridTimeout - (now - session.createdAt)))
    elseif session.state == "GAME" and session.startedAt then
        payload.gameElapsedMs = math.floor((now - session.startedAt) * 1000)
        if session.roundDeadlineAt then
            payload.roundSecondsLeft = math.max(0, math.ceil(session.roundDeadlineAt - now))
        end
    end
    return payload
end

local function push(session)
    local payload = buildPayload(session)
    session.participants:forEach(function(_, playerID)
        communications_tx.sendToPlayer(playerID, "pluginArenaUpdate", payload)
    end)
end

local function pushList()
    local visible = M.sessions:filter(function(s) return s.state ~= "FINISHED" end):map(summarize):values()
    communications_tx.sendToPlayer(communications_tx.ALL_PLAYERS, "pluginArenaList", visible)
end

--- a player's extra vehicles go with their round (services/pluginArenaVehicles.lua)
local function releaseVehicles(session, playerID)
    if services_pluginArenaVehicles then services_pluginArenaVehicles.release(session.id, playerID) end
end

local function removeSession(session)
    for _, what in ipairs({ "readyTimeout", "gridTimeout", "countdown", "roundTimeout", "timeUpGrace",
        "nobodyGrace", "cleanup" }) do
        utils_async.removeTask(taskKey(session, what))
    end
    session.participants:forEach(function(_, playerID)
        communications_tx.sendToPlayer(playerID, "pluginArenaRemoved", session.id)
        releaseVehicles(session, playerID)
    end)
    M.sessions[session.id] = nil
    pushList()
end

-- ---------------------------------------------------------------------------------------------
-- the end

--- the results : the plugin's order first, then whoever it left out (done, then playing, then
--- out, in the order they stopped playing)
---@param session table
---@param given table[]?
---@return table[]
local function buildResult(session, given)
    local rows, listed = {}, {}
    if type(given) == "table" then
        for _, r in ipairs(given) do
            local pid = type(r) == "table" and tonumber(r.playerId)
            local p = pid and session.participants[math.floor(pid)]
            if p and not listed[p.playerID] then
                listed[p.playerID] = true
                rows[#rows + 1] = {
                    playerId = p.playerID, name = displayName(p), team = p.team, status = p.status,
                    place = tonumber(r.place) and math.floor(r.place) or nil,
                    label = services_pluginOverlay.cleanText(r.label, M.LABEL_MAX) or p.label,
                }
            end
        end
    end
    local rest = {}
    session.participants:forEach(function(p)
        if not listed[p.playerID] then rest[#rest + 1] = p end
    end)
    local rank = { done = 1, playing = 2, out = 3 }
    table.sort(rest, function(a, b)
        if rank[a.status] ~= rank[b.status] then return rank[a.status] < rank[b.status] end
        local ta, tb = a.statusAt or math.huge, b.statusAt or math.huge
        if a.status == "out" then ta, tb = -ta, -tb end -- out last is the better
        if ta ~= tb then return ta < tb end
        return a.playerID < b.playerID
    end)
    for _, p in ipairs(rest) do
        rows[#rows + 1] = { playerId = p.playerID, name = displayName(p), team = p.team, status = p.status, label = p.label }
    end
    return rows
end

---@param session table
---@param winners any
---@return table?
local function buildWinners(session, winners)
    if type(winners) ~= "table" or #winners == 0 then return nil end
    local teams, players = {}, {}
    for _, w in ipairs(winners) do
        if type(w) == "string" and teamExists(session, w) then
            teams[#teams + 1] = w
        else
            local pid = tonumber(w)
            if pid and session.participants[math.floor(pid)] then players[#players + 1] = math.floor(pid) end
        end
    end
    if #teams == 0 and #players == 0 then return nil end
    return { teams = #teams > 0 and teams or nil, players = #players > 0 and players or nil }
end

--- ends a round : FINISHED with its results, then gone after endTimeout. A lobby or a countdown
--- (nothing played yet) is just closed
---@param session table
---@param ending table? {winners?, result?}
---@param reason string
local function finish(session, ending, reason)
    if not M.sessions[session.id] or session.state == "FINISHED" then return end
    if session.state ~= "GAME" then
        M.emit("ArenaEnded", session, { reason = reason })
        return removeSession(session)
    end
    for _, what in ipairs({ "roundTimeout", "timeUpGrace", "nobodyGrace" }) do
        utils_async.removeTask(taskKey(session, what))
    end
    ending = type(ending) == "table" and ending or {}
    session.state = "FINISHED"
    session.reason = reason
    session.endedAt = GetCurrentTime()
    session.result = buildResult(session, ending.result)
    session.winners = buildWinners(session, ending.winners)
    M.emit("ArenaEnded", session, { reason = reason, result = session.result, winners = session.winners })
    push(session)
    pushList()
    session.participants:forEach(function(_, playerID) releaseVehicles(session, playerID) end)
    utils_async.delayTask(function() removeSession(session) end, session.settings.endTimeout,
        taskKey(session, "cleanup"))
end

--- nobody is playing any more : the plugin's moment to end it, else BeamJoy does
local function checkNobodyPlaying(session)
    if session.state ~= "GAME" then return end
    local playing = session.participants:any(function(p) return p.status == "playing" end)
    local key = taskKey(session, "nobodyGrace")
    if playing then return utils_async.removeTask(key) end
    utils_async.delayTask(function() finish(session, nil, "nobodyPlaying") end, M.END_GRACE_S, key)
end

local function onRoundTimeout(session)
    if not M.sessions[session.id] or session.state ~= "GAME" then return end
    M.emit("ArenaTimeUp", session, {})
    utils_async.delayTask(function() finish(session, nil, "timeUp") end, M.END_GRACE_S,
        taskKey(session, "timeUpGrace"))
end

-- ---------------------------------------------------------------------------------------------
-- teams and spawns

--- unpicked players go to the smallest team, one at a time (ties : the first team listed)
local function balanceTeams(session)
    if not session.teams then return end
    local counts = {}
    for _, t in ipairs(session.teams) do counts[t.id] = 0 end
    local unpicked = {}
    session.participants:forEach(function(p)
        if p.team and counts[p.team] then
            counts[p.team] = counts[p.team] + 1
        else
            p.team = nil
            unpicked[#unpicked + 1] = p
        end
    end)
    table.shuffle(unpicked)
    for _, p in ipairs(unpicked) do
        local best
        for _, t in ipairs(session.teams) do
            if not best or counts[t.id] < counts[best] then best = t.id end
        end
        p.team = best
        counts[best] = counts[best] + 1
    end
end

--- the spawn points a player may use : their team's lists, then the lists of no team, then any
---@param session table
---@param team string?
---@return table[] {pos, dir, ref}
local function spawnPools(session, team)
    local own, shared, all = {}, {}, {}
    for _, place in ipairs(session.places) do
        if place.kind == "spawns" then
            for i, pt in ipairs(session.arena.places[place.id] or {}) do
                local entry = { pos = pt.pos, dir = pt.dir, ref = place.id .. "#" .. i }
                all[#all + 1] = entry
                if place.team == nil then
                    shared[#shared + 1] = entry
                elseif place.team == team then
                    own[#own + 1] = entry
                end
            end
        end
    end
    return { own, shared, all }
end

---@param session table
---@param team string?
---@param used table<string, true>
---@return table?
local function pickSpawn(session, team, used)
    for _, pool in ipairs(spawnPools(session, team)) do
        local free = {}
        for _, e in ipairs(pool) do
            if not used[e.ref] then free[#free + 1] = e end
        end
        local pick = table.random(free)
        if pick then return pick end
    end
    local all = spawnPools(session, team)[3]
    return all[1]
end

local function assignSpawns(session)
    local used = {}
    local list = session.participants:values()
    table.sort(list, function(a, b) return a.playerID < b.playerID end)
    for _, p in ipairs(list) do
        local pick = pickSpawn(session, p.team, used)
        if pick then
            used[pick.ref] = true
            p.spawnPos, p.spawnDir = pick.pos, pick.dir
        end
    end
end

-- ---------------------------------------------------------------------------------------------
-- the flow

local tryStartFromLobby

local function beginGame(session)
    if not M.sessions[session.id] or session.state ~= "COUNTDOWN" then return end
    session.state = "GAME"
    session.startedAt = GetCurrentTime()
    local minutes = session.settings.roundDuration
    if minutes > 0 then
        session.roundDeadlineAt = session.startedAt + minutes * 60
        utils_async.delayTask(function() onRoundTimeout(session) end, minutes * 60, taskKey(session, "roundTimeout"))
    end
    M.emit("ArenaStarted", session, { players = playersOut(session), options = session.options,
        places = placesOut(session), roundSeconds = minutes > 0 and minutes * 60 or nil })
    push(session)
    pushList()
end

local function beginCountdown(session)
    session.state = "COUNTDOWN"
    balanceTeams(session)
    assignSpawns(session)
    session.goAtMs = services_clockSync.nowMs() + math.floor(session.settings.countdown * 1000)
    M.emit("ArenaCountdown", session, { players = playersOut(session), options = session.options,
        places = placesOut(session) })
    push(session)
    pushList()
    utils_async.task(function() return services_clockSync.nowMs() >= session.goAtMs end,
        function() beginGame(session) end, taskKey(session, "countdown"))
end

local function updateAllReadyState(session)
    local allReady = session.participants:length() > 0 and
        session.participants:every(function(p) return p.ready end)
    local key = taskKey(session, "readyTimeout")
    if allReady and not session.allReadyAt then
        session.allReadyAt = GetCurrentTime()
        utils_async.delayTask(function() tryStartFromLobby(session) end, session.settings.gridReadyTimeout, key)
    elseif not allReady and session.allReadyAt then
        session.allReadyAt = nil
        utils_async.removeTask(key)
    end
end

tryStartFromLobby = function(session)
    if not M.sessions[session.id] or session.state ~= "LOBBY" then return end
    if session.participants:length() < session.minParticipants then return end
    if not session.participants:every(function(p) return p.ready end) then return end
    updateAllReadyState(session)
    if not (session.allReadyAt and GetCurrentTime() - session.allReadyAt >= session.settings.gridReadyTimeout) then
        return
    end
    beginCountdown(session)
end

--- the lobby's hard deadline (or the leader's "start now") : the unready are dropped, and it
--- starts with whoever is left, if that's enough
local function onGridTimeout(session)
    if not M.sessions[session.id] or session.state ~= "LOBBY" then return end
    local dropped = session.participants:filter(function(p) return not p.ready end):values()
    session.participants = session.participants:filter(function(p) return p.ready end)
    for _, p in ipairs(dropped) do
        communications_tx.sendToPlayer(p.playerID, "pluginArenaRemoved", session.id)
        M.emit("ArenaPlayerLeft", session, { playerId = p.playerID, reason = "kicked" })
    end
    if session.participants:length() < session.minParticipants then
        M.emit("ArenaEnded", session, { reason = "notEnoughPlayers" })
        return removeSession(session)
    end
    if not session.participants[session.starterID] then session.starterID = session.participants:keys()[1] end
    beginCountdown(session)
end

---@param ctxt table
---@param opts table {key, arenaId, overrides?, options?}
---@return string? sessionId
local function start(ctxt, opts)
    if not ctxt.sender then return end
    local function refuse(key)
        communications_tx.sendToPlayer(ctxt.senderID, "toast", "error", services_lang.get(key, ctxt.sender.lang))
    end
    if findSessionByParticipant(ctxt.senderID) then return refuse("error.pluginArena.alreadyInSession") end
    opts = type(opts) == "table" and opts or {}
    local t = type(opts.key) == "string" and services_pluginArenas.types[opts.key]
    local arena = t and services_pluginArenas.getArena(opts.key, opts.arenaId)
    if not t or not services_pluginArenas.isPlayable(t, arena) then
        return refuse("error.pluginArena.arenaUnavailable")
    end
    local snapshot = table.clone(arena)
    local session = {
        id = UUID(),
        key = t.key, plugin = t.plugin, typeName = t.name,
        teams = t.teams and table.clone(t.teams) or nil, teamPick = t.teamPick,
        places = table.clone(t.places), contactDistance = t.contactDistance,
        starterID = ctxt.senderID,
        state = "LOBBY",
        createdAt = ctxt.time or GetCurrentTime(),
        settings = services_pluginArenas.buildSettings(t, arena, opts.overrides),
        options = services_pluginArenas.optionValues(t, arena, opts.options),
        arenaId = arena.id, arenaName = arena.name, arena = snapshot,
        maxParticipants = services_pluginArenas.capacity(t, arena),
        minParticipants = t.minPlayers,
        participants = Table(),
        scores = { teams = {}, players = {} },
    }
    addParticipant(session, ctxt.senderID, ctxt.sender.playerName)
    M.sessions[session.id] = session
    utils_async.delayTask(function() onGridTimeout(session) end, session.settings.gridTimeout,
        taskKey(session, "gridTimeout"))
    M.emit("ArenaOpened", session, { starter = playerOut(session, session.participants[ctxt.senderID]),
        options = session.options })
    push(session)
    pushList()
    return session.id
end

local function join(ctxt, sessionId)
    if not ctxt.sender then return end
    local session = M.sessions[sessionId]
    if not session or session.state ~= "LOBBY" or session.participants[ctxt.senderID] then return end
    if not services_pluginArenas.types[session.key] then return end
    if findSessionByParticipant(ctxt.senderID) then
        return communications_tx.sendToPlayer(ctxt.senderID, "toast", "error",
            services_lang.get("error.pluginArena.alreadyInSession", ctxt.sender.lang))
    end
    if session.participants:length() >= session.maxParticipants then
        return communications_tx.sendToPlayer(ctxt.senderID, "toast", "error",
            services_lang.get("error.pluginArena.full", ctxt.sender.lang))
    end
    addParticipant(session, ctxt.senderID, ctxt.sender.playerName)
    updateAllReadyState(session)
    M.emit("ArenaPlayerJoined", session, { player = playerOut(session, session.participants[ctxt.senderID]) })
    push(session)
    pushList()
end

local function pickTeam(ctxt, sessionId, team)
    if not ctxt.sender then return end
    local session = M.sessions[sessionId]
    if not session or session.state ~= "LOBBY" or not session.teamPick then return end
    local p = session.participants[ctxt.senderID]
    if not p then return end
    if team == nil or team == "" then
        p.team = nil
    elseif teamExists(session, team) then
        p.team = team
    else
        return
    end
    push(session)
end

local function ready(ctxt, sessionId, isReady, model)
    if not ctxt.sender then return end
    local session = M.sessions[sessionId]
    if not session or session.state ~= "LOBBY" then return end
    local p = session.participants[ctxt.senderID]
    if not p then return end
    p.ready = isReady == true
    if p.ready and type(model) == "string" and model ~= "" then p.vehicleModel = model end
    if p.ready then tryStartFromLobby(session) else updateAllReadyState(session) end
    if M.sessions[sessionId] then push(session) end
end

local function unreadyOnVehicleChange(playerID)
    local session = findSessionByParticipant(playerID)
    if not session or session.state ~= "LOBBY" then return end
    local p = session.participants[playerID]
    if not p or not p.ready then return end
    p.ready = false
    updateAllReadyState(session)
    push(session)
end

local function startNow(ctxt, sessionId)
    if not ctxt.sender then return end
    local session = M.sessions[sessionId]
    if not session or session.state ~= "LOBBY" or session.starterID ~= ctxt.senderID then return end
    session.participants[ctxt.senderID].ready = true
    utils_async.removeTask(taskKey(session, "gridTimeout"))
    onGridTimeout(session)
end

--- a participant going away, whatever the reason
---@param session table
---@param playerID integer
---@param reason "left"|"disconnected"
local function dropParticipant(session, playerID, reason)
    if not session.participants[playerID] then return end
    session.participants[playerID] = nil
    if reason ~= "disconnected" then releaseVehicles(session, playerID) end
    if session.state ~= "FINISHED" then
        M.emit("ArenaPlayerLeft", session, { playerId = playerID, reason = reason })
    end
    if session.participants:length() == 0 then
        if session.state ~= "FINISHED" then M.emit("ArenaEnded", session, { reason = "empty" }) end
        return removeSession(session)
    end
    if playerID == session.starterID then session.starterID = session.participants:keys()[1] end
    if session.state == "LOBBY" then
        tryStartFromLobby(session)
    elseif session.state == "GAME" then
        checkNobodyPlaying(session)
    end
    if M.sessions[session.id] then
        push(session)
        pushList()
    end
end

local function leave(ctxt, sessionId)
    if not ctxt.sender then return end
    local session = M.sessions[sessionId]
    if not session or not session.participants[ctxt.senderID] then return end
    communications_tx.sendToPlayer(ctxt.senderID, "pluginArenaRemoved", sessionId)
    dropParticipant(session, ctxt.senderID, "left")
end

local function cancel(ctxt, sessionId)
    if not ctxt.sender then return end
    local session = M.sessions[sessionId]
    if not session then return end
    if session.starterID ~= ctxt.senderID and not services_permissions.isStaff(ctxt.sender.playerName) then return end
    if session.state ~= "FINISHED" then M.emit("ArenaEnded", session, { reason = "cancelled" }) end
    removeSession(session)
end

local function onPlayerDisconnect(playerID)
    local session = findSessionByParticipant(playerID)
    if session then dropParticipant(session, playerID, "disconnected") end
end

--- a reset or a recover by a participant during the game (BeamMP's onVehicleReset)
local function onVehicleReset(playerID, vehID)
    local session = findSessionByParticipant(playerID)
    if not session or session.state ~= "GAME" then return end
    -- not one of their extra vehicles standing somewhere
    local player = services_players.players:find(function(x) return x.playerID == playerID end)
    local veh = player and player.vehicles and player.vehicles[vehID]
    if veh and veh.extra and player.currentVehicle ~= veh.vid then return end
    local p = session.participants[playerID]
    if p.status ~= "playing" then return end
    M.emit("ArenaReset", session, { playerId = playerID, kind = "reset" })
end

--- every round of these types ends (their plugin went away)
---@param keys string[]
---@param reason string
local function endType(keys, reason)
    M.sessions:forEach(function(session)
        if table.includes(keys, session.key) then finish(session, nil, reason) end
    end)
end

-- ---------------------------------------------------------------------------------------------
-- the plugin's actions (services/api.lua checks the session is the plugin's own)

---@return boolean, string?
local function setTeam(session, playerID, team)
    local p = session.participants[playerID]
    if not p then return false, "no such player in this round" end
    if session.state == "FINISHED" then return false, "the round is over" end
    if not teamExists(session, team) then return false, "no team " .. tostring(team) end
    p.team = team
    push(session)
    return true
end

local function setStatus(session, playerID, status, label)
    local p = session.participants[playerID]
    if not p then return false, "no such player in this round" end
    if session.state ~= "GAME" then return false, "only during the game" end
    if not M.STATUSES[status] then return false, "status must be \"playing\", \"out\" or \"done\"" end
    if p.status ~= status then p.statusAt = GetCurrentTime() end
    p.status = status
    if label ~= nil then p.label = services_pluginOverlay.cleanText(label, M.LABEL_MAX) end
    checkNobodyPlaying(session)
    push(session)
    return true
end

local function setColor(session, playerID, color)
    local p = session.participants[playerID]
    if not p then return false, "no such player in this round" end
    if color ~= nil and not (type(color) == "string" and (color:find("^#%x%x%x$") or color:find("^#%x%x%x%x%x%x$"))) then
        return false, "color must look like \"#ffd700\""
    end
    p.color = color
    push(session)
    return true
end

local function setScores(session, scores)
    scores = type(scores) == "table" and scores or {}
    if type(scores.teams) == "table" then
        local teams = {}
        for k, v in pairs(scores.teams) do
            if teamExists(session, k) and tonumber(v) then teams[k] = tonumber(v) end
        end
        session.scores.teams = teams
    end
    if type(scores.players) == "table" then
        local players = {}
        for k, v in pairs(scores.players) do
            local pid = tonumber(k)
            if pid and session.participants[math.floor(pid)] then
                players[math.floor(pid)] = services_pluginOverlay.cleanText(v, M.LABEL_MAX)
            end
        end
        session.scores.players = players
    end
    push(session)
    return true
end

local function setText(session, text)
    session.hudText = text ~= nil and services_pluginOverlay.cleanText(text, M.TEXT_MAX) or nil
    push(session)
    return true
end

local function respawn(session, playerID)
    local p = session.participants[playerID]
    if not p then return false, "no such player in this round" end
    if session.state ~= "GAME" and session.state ~= "COUNTDOWN" then return false, "only during the round" end
    local pick = pickSpawn(session, p.team, {})
    if not pick then return false, "no spawn point" end
    p.spawnPos, p.spawnDir = pick.pos, pick.dir
    communications_tx.sendToPlayer(playerID, "pluginArenaRespawn", session.id, { pos = pick.pos, dir = pick.dir })
    return true
end

local function onInit()
    communications_rx.addHandler("pluginArenaStart", M.start)
    communications_rx.addHandler("pluginArenaJoin", M.join)
    communications_rx.addHandler("pluginArenaLeave", M.leave)
    communications_rx.addHandler("pluginArenaReady", M.ready)
    communications_rx.addHandler("pluginArenaPickTeam", M.pickTeam)
    communications_rx.addHandler("pluginArenaStartNow", M.startNow)
    communications_rx.addHandler("pluginArenaCancel", M.cancel)
end

local function onBJRequestCache(caches)
    caches.pluginArenaSessions = M.sessions:filter(function(s) return s.state ~= "FINISHED" end):map(summarize):values()
end

M.onInit = onInit
M.onPlayerDisconnect = onPlayerDisconnect
M.onVehicleReset = onVehicleReset
M.onBJRequestCache = onBJRequestCache

M.findSessionByParticipant = findSessionByParticipant
M.playersOut = playersOut
M.placesOut = placesOut
M.start = start
M.join = join
M.leave = leave
M.ready = ready
M.pickTeam = pickTeam
M.startNow = startNow
M.cancel = cancel
M.unreadyOnVehicleChange = unreadyOnVehicleChange
M.endType = endType
M.finish = finish
M.push = push
M.setTeam = setTeam
M.setStatus = setStatus
M.setColor = setColor
M.setScores = setScores
M.setText = setText
M.respawn = respawn

return M
