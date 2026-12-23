--- A plugin arena round on this client (server : services/pluginArenaGrid.lua). Same shape as
--- infectedRunner.lua : lobby, countdown freeze and camera lock, spawn, team paint, the reset and
--- station rules, the HUD and the results. The rules themselves are the plugin's, on the server ;
--- here a player who is "out" or "done" is frozen and ghosted, and the plugin's respawns land.

local CAMERA_RELEASE_SECONDS = 3
local RESET_MAX_SPEED = 2
local GHOST = "pluginArena"

local M = {
    dependencies = { "beamjoy_pluginArena", "beamjoy_vehicles", "beamjoy_players", "camera",
        "beamjoy_recoveryPolicy" },

    session = nil,
    gameStartTimeMs = nil,
    roundDeadlineTargetMs = nil,
    gridReadyTargetMs = nil,
    gridTimeoutTargetMs = nil,

    scenarioLocked = false,
    countdownStartMs = nil,
    countdownTotal = nil,
    lastSentSeconds = nil,
    cameraReleased = false,
    previousCamera = nil,

    myVehicleVid = nil,
    ---@type table? the car's own colors, before the round painted it
    originalPaints = nil,
    ---@type string? the hex color the car was last painted, nil when it has its own
    appliedHex = nil,
    ---@type boolean frozen and ghosted for being out / done
    benched = false,

    movingTooFastToReset = false,
    resetRelockUntilMs = nil,
    spawnQueueForced = false,
    previousSpawnQueueSetting = nil,

    openSessions = {},
    lastResultsPayload = nil,
    lastHudPushMs = nil,
    goStartedFor = nil,
}

local function getSelfParticipant()
    if not M.session then return nil end
    local selfName = MPConfig.getNickname()
    return table.find(M.session.participants or {}, function(p) return p.playerName == selfName end)
end

local function flushSpawnQueue()
    pcall(function() MPVehicleGE.applyQueuedEvents() end)
end

local function restoreSpawnQueue()
    if not M.spawnQueueForced then return end
    M.spawnQueueForced = false
    settings.setValue("enableSpawnQueue", M.previousSpawnQueueSetting == true)
    M.previousSpawnQueueSetting = nil
end

local function isGameLocked()
    return M.session ~= nil and (M.session.state == "COUNTDOWN" or M.session.state == "GAME")
end

local function myCurrentVehicle()
    return beamjoy_vehicles.getCurrentOwn() or (M.myVehicleVid and beamjoy_vehicles.getVehicle(M.myVehicleVid))
end

--- the player's own car, even while they're in an extra one (pluginArenaVehicles.lua)
local function myMainVehicle()
    if beamjoy_pluginArenaVehicles then return beamjoy_pluginArenaVehicles.mainVehicle() end
    return beamjoy_vehicles.getCurrentOwn()
end

-- ---------------------------------------------------------------------------------------------
-- colors

---@param hex string?
---@return BJColor?
local function hexColor(hex)
    if type(hex) ~= "string" then return nil end
    local h = hex:match("^#(%x+)$")
    if not h then return nil end
    if #h == 3 then h = h:sub(1, 1):rep(2) .. h:sub(2, 2):rep(2) .. h:sub(3, 3):rep(2) end
    if #h ~= 6 then return nil end
    return BJColor(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255)
end

---@param session table
---@param team string?
---@return table?
local function teamOf(session, team)
    return team and table.find(session.teams or {}, function(t) return t.id == team end) or nil
end

--- a participant's color : the plugin's own for them, else their team's (when team colors are on)
---@param session table
---@param p table
---@return string?
local function colorOf(session, p)
    if p.color then return p.color end
    if session.settings and session.settings.teamColors == false then return nil end
    local t = teamOf(session, p.team)
    return t and t.color or nil
end

local function snapshotField(p)
    if not p then return nil end
    return { x = p.x, y = p.y, z = p.z, w = p.w }
end

local function flatPaint(x, y, z, w)
    return { baseColor = { x, y, z, w }, metallic = .5, roughness = .5, clearCoat = .5, clearCoatRoughness = .5 }
end

local function restoreOriginalPaint()
    M.appliedHex = nil
    if not M.originalPaints then return end
    local snap = M.originalPaints
    M.originalPaints = nil
    local myVeh = myMainVehicle()
    if not myVeh then return end
    local data = {}
    for slot = 1, 3 do
        if snap[slot] then data[slot] = flatPaint(snap[slot].x, snap[slot].y, snap[slot].z, snap[slot].w) end
    end
    beamjoy_vehicles.paint(myVeh.veh, data)
end

--- paints this player's car their color, or gives it its own colors back
local function applyColor()
    local p = getSelfParticipant()
    if not M.session or not p or not isGameLocked() and M.session.state ~= "FINISHED" then return end
    local hex = colorOf(M.session, p)
    if hex == M.appliedHex then return end
    if not hex then return restoreOriginalPaint() end
    local color = hexColor(hex)
    local myVeh = myMainVehicle()
    if not color or not myVeh then return end
    if not M.originalPaints then
        local veh = myVeh.veh
        M.originalPaints = { snapshotField(veh.color), snapshotField(veh.colorPalette0), snapshotField(veh.colorPalette1) }
    end
    local paint = flatPaint(color.r, color.g, color.b, 1)
    beamjoy_vehicles.paint(myVeh.veh, { [1] = paint, [2] = paint, [3] = paint })
    M.appliedHex = hex
end

--- nametags.lua : a participant's tag in their color
---@param mpVeh table
---@return boolean, BJColor?, BJColor?
local function nametagColor(mpVeh)
    local session = M.session
    if not session or (session.state ~= "COUNTDOWN" and session.state ~= "GAME") then return false end
    local p = table.find(session.participants or {}, function(x) return x.playerName == mpVeh.ownerName end)
    if not p then return false end
    local color = hexColor(colorOf(session, p))
    if not color then return false end
    if p.status ~= "playing" then color = BJColor(.6, .6, .6) end
    return true, color, BJColor(0, 0, 0, .5)
end

-- ---------------------------------------------------------------------------------------------
-- restrictions

local function gameBlockedCameras()
    return { camera.CAMERAS.BIG_MAP, camera.CAMERAS.FREE, camera.CAMERAS.CINEMATIC, camera.CAMERAS.STEADYCAM }
end

local ALL_RESETS = {
    "recover_vehicle", "recover_vehicle_alt", "recover_to_last_road", "loadHome",
    "reset_physics", "reset_all_physics", "reload_vehicle", "recoverVehicle", "resetVehicle",
    "switch_next_vehicle", "switch_previous_vehicle",
}

local function onBJRequestRestrictions(restrictions)
    if not M.session then return end
    local p = getSelfParticipant()
    if not p then return end
    if M.session.state == "LOBBY" or M.session.state == "GAME" then
        restrictions:addAll({ "toggleWalkingMode", "dropPlayerAtCamera", "dropPlayerAtCameraNoReset" }, true)
    end
    if not isGameLocked() then return end
    restrictions:addAll({
        "nodegrabberAction", "nodegrabberGrab", "nodegrabberRender",
        "nodegrabberStrength", "nodegrabberPadGrab", "nodegrabberPadMode",
    }, true)
    restrictions:addAll({ "toggle_slow_motion", "slower_motion", "faster_motion", "pause" }, true)
    if M.session.state == "COUNTDOWN" or M.benched or M.session.settings.disableResets then
        restrictions:addAll(ALL_RESETS, true)
        return
    end
    restrictions:addAll({
        "recover_vehicle_alt", "recover_to_last_road", "loadHome", "reload_vehicle", "recoverVehicle",
        "switch_next_vehicle", "switch_previous_vehicle",
    }, true)
    if M.movingTooFastToReset or (M.resetRelockUntilMs and GetCurrentTimeMillis() < M.resetRelockUntilMs) then
        restrictions:addAll({ "recover_vehicle" }, true)
    end
end

local function resetGated()
    return M.movingTooFastToReset or (M.resetRelockUntilMs and GetCurrentTimeMillis() < M.resetRelockUntilMs)
end

local function onBJRequestCurrentVehicleReset(req, resetType)
    if not M.session or not getSelfParticipant() then return end
    local RESET = beamjoy_inputs.RESET
    if resetType == RESET.RECOVER_LAST_ROAD then
        if isGameLocked() then req.state = false end
        return
    end
    if resetType ~= RESET.REPAIR and resetType ~= RESET.FLIP_UPRIGHT then return end
    if M.session.state == "COUNTDOWN" then
        req.state = false
    elseif M.session.state == "GAME" and (M.benched or M.session.settings.disableResets or resetGated()) then
        req.state = false
    end
end

local function onBJRequestStationInteraction(req, kind)
    if isGameLocked() and getSelfParticipant() and not (M.session.settings and M.session.settings.allowStations) then
        req.state = false
    end
end

local function onBJRequestCanSpawnVehicle(req, model, config, action)
    if not M.session or not getSelfParticipant() then return end
    local forced = M.session.settings and M.session.settings.config
    if forced and (model ~= forced.model or config ~= forced.config) then
        req.state = false
        return
    end
    if not isGameLocked() then return end
    if action == "clone" or action == "replace" then
        req.state = false
    elseif action == "spawn" then
        local myVeh = beamjoy_vehicles.getCurrentOwn()
        if myVeh and myVeh.veh.jbeam ~= beamjoy_vehicles.WALKING then req.state = false end
    end
end

local function installRecovery()
    beamjoy_recoveryPolicy.claim("pluginArena", {
        active = function()
            return M.session ~= nil and M.session.state == "GAME" and getSelfParticipant() ~= nil
        end,
        allowRecovery = function() return not M.benched and not resetGated() end,
        vehicle = myCurrentVehicle,
    })
end

-- ---------------------------------------------------------------------------------------------
-- camera and freeze

local function restorePreviousCamera()
    camera.stopForcedCameras()
    if not M.previousCamera or not beamjoy_vehicles.getCurrentOwn() then return end
    local nonVehicle = { camera.CAMERAS.FREE, camera.CAMERAS.BIG_MAP, camera.CAMERAS.CINEMATIC, camera.CAMERAS.STEADYCAM }
    camera.setCamera(table.includes(nonVehicle, M.previousCamera) and camera.CAMERAS.ORBIT or M.previousCamera)
    camera.resetCamera()
    M.previousCamera = nil
end

local function unlockScenario()
    if not M.scenarioLocked then return end
    M.scenarioLocked = false
    M.cameraReleased = false
    M.countdownStartMs = nil
    restorePreviousCamera()
    local myVeh = beamjoy_vehicles.getCurrentOwn()
    if myVeh and not M.benched then beamjoy_vehicles.setFreeze(myVeh.vid, false) end
    extensions.hook("onBJScenarioChanged")
end

local function flashGo()
    beamjoy_communications_ui.send("BJPluginArenaCountdown", { active = true, seconds = 0 })
    async.delayTask(function()
        beamjoy_communications_ui.send("BJPluginArenaCountdown", { active = false })
    end, 1000, "BJPluginArenaGoHide")
end

--- out or done : frozen and ghosted, still watching ; back to playing : let go
---@param benched boolean
local function setBenched(benched)
    if benched == M.benched then return end
    M.benched = benched
    local myVeh = myCurrentVehicle()
    if myVeh then
        beamjoy_vehicles.setFreeze(myVeh.vid, benched or M.scenarioLocked)
        beamjoy_vehicles.setGhostReason(myVeh.vid, GHOST, benched, not benched)
    end
    local main = myMainVehicle()
    if main and (not myVeh or main.vid ~= myVeh.vid) then
        beamjoy_vehicles.setFreeze(main.vid, benched)
        beamjoy_vehicles.setGhostReason(main.vid, GHOST, benched, not benched)
    end
    if beamjoy_pluginArenaVehicles then beamjoy_pluginArenaVehicles.setBenched(benched, GHOST) end
    extensions.beamjoy_restrictions.update()
end

---@param pos table {x, y, z}
---@param dir table {x, y, z}
local function placeAt(pos, dir)
    local myVeh = myCurrentVehicle()
    if not myVeh or type(pos) ~= "table" or type(dir) ~= "table" then return end
    beamjoy_vehicles.setVehiclePositionRotation(myVeh.veh, vec3(pos.x, pos.y, pos.z), vec3(dir.x, dir.y, dir.z),
        vec3(0, 0, 1), { cling = false })
end

local function clearGameState()
    local had = M.session ~= nil
    -- the extra vehicles first : everything below is for their own car
    if beamjoy_pluginArenaVehicles then beamjoy_pluginArenaVehicles.clear() end
    M.session = nil
    M.gameStartTimeMs, M.roundDeadlineTargetMs = nil, nil
    M.gridReadyTargetMs, M.gridTimeoutTargetMs = nil, nil
    M.movingTooFastToReset, M.resetRelockUntilMs = false, nil
    async.removeTask("BJPluginArenaResetRelock")
    beamjoy_recoveryPolicy.release("pluginArena")
    restoreOriginalPaint()
    local myVeh = myCurrentVehicle()
    if myVeh then
        beamjoy_vehicles.setGhostReason(myVeh.vid, GHOST, false)
        if M.benched then beamjoy_vehicles.setFreeze(myVeh.vid, false) end
    end
    M.benched = false
    M.myVehicleVid = nil
    restoreSpawnQueue()
    unlockScenario()
    beamjoy_communications_ui.send("BJPluginArenaCountdown", { active = false })
    camera.stopForcedCameras()
    camera.unblockCameras()
    return had
end

-- ---------------------------------------------------------------------------------------------
-- what the UI shows

local function secondsUntil(targetMs)
    return targetMs and math.max(0, math.ceil((targetMs - GetCurrentTimeMillis()) / 1000)) or nil
end

local function pushSessionStatus()
    local session = M.session
    local p = getSelfParticipant()
    if not session or not p then return beamjoy_communications_ui.send("BJPluginArenaSessionStatus", nil) end
    beamjoy_communications_ui.send("BJPluginArenaSessionStatus", {
        id = session.id, key = session.key, typeName = session.typeName, arenaName = session.arenaName,
        state = session.state, starterID = session.starterID, isStarter = session.starterID == p.playerID,
        teams = session.teams, teamPick = session.teamPick, team = p.team, ready = p.ready,
        participantCount = #(session.participants or {}),
        maxParticipants = session.maxParticipants, minParticipants = session.minParticipants,
        participants = table.map(session.participants or {}, function(x)
            return { playerID = x.playerID, playerName = x.playerName, displayName = x.displayName,
                ready = x.ready, team = x.team, status = x.status }
        end),
        options = session.options, settings = { roundDuration = session.settings.roundDuration },
        gridReadySecondsLeft = secondsUntil(M.gridReadyTargetMs),
        gridTimeoutSecondsLeft = secondsUntil(M.gridTimeoutTargetMs),
    })
end

local lastGridReadySec, lastGridTimeoutSec
local function updateGridCountdown()
    if not (M.gridReadyTargetMs or M.gridTimeoutTargetMs) then return end
    local a, b = secondsUntil(M.gridReadyTargetMs), secondsUntil(M.gridTimeoutTargetMs)
    if a ~= lastGridReadySec or b ~= lastGridTimeoutSec then
        lastGridReadySec, lastGridTimeoutSec = a, b
        pushSessionStatus()
    end
end

local function pushOpenSessions()
    beamjoy_communications_ui.send("BJPluginArenaOpenSessions", M.openSessions or {})
end

local function onSessionsList(list)
    list = type(list) == "table" and list or {}
    local previous = {}
    for _, s in ipairs(M.openSessions or {}) do previous[s.id] = true end
    local selfName = MPConfig.getNickname()
    for _, s in ipairs(list) do
        if not previous[s.id] and s.starterName ~= selfName and beamjoy_notices then
            beamjoy_notices.announce("arena", {
                id = s.id, state = s.state, starterName = s.starterName,
                raceName = string.format("%s - %s", tostring(s.typeName), tostring(s.arenaName)),
                participantCount = s.participantCount, maxParticipants = s.maxParticipants,
            })
        end
    end
    M.openSessions = list
    pushOpenSessions()
end

local function pushHud()
    local session = M.session
    if not session or session.state ~= "GAME" then
        return beamjoy_communications_ui.send("BJPluginArenaHud", { active = false })
    end
    local p = getSelfParticipant()
    local teams = {}
    for _, t in ipairs(session.teams or {}) do
        local playing = 0
        for _, x in ipairs(session.participants or {}) do
            if x.team == t.id and x.status == "playing" then playing = playing + 1 end
        end
        teams[#teams + 1] = { id = t.id, label = t.label, color = t.color, playing = playing,
            score = (session.scores and session.scores.teams or {})[t.id] }
    end
    local playing = 0
    for _, x in ipairs(session.participants or {}) do
        if x.status == "playing" then playing = playing + 1 end
    end
    local playerScores = session.scores and session.scores.players or {}
    beamjoy_communications_ui.send("BJPluginArenaHud", {
        active = true,
        typeName = session.typeName,
        gameElapsedMs = M.gameStartTimeMs and GetCurrentTimeMillis() - M.gameStartTimeMs or 0,
        roundSecondsLeft = secondsUntil(M.roundDeadlineTargetMs),
        teams = teams,
        playing = playing,
        total = #(session.participants or {}),
        team = p and p.team or nil,
        status = p and p.status or nil,
        label = p and p.label or nil,
        score = p and (playerScores[tostring(p.playerID)] or playerScores[p.playerID]) or nil,
        text = session.hudText,
        canUnstuck = p ~= nil and p.status == "playing" and not session.settings.disableResets,
    })
end

local function pushResults()
    local session = M.session
    if not session then
        if M.lastResultsPayload then beamjoy_communications_ui.send("BJPluginArenaResults", M.lastResultsPayload) end
        return
    end
    if session.state ~= "FINISHED" then
        return beamjoy_communications_ui.send("BJPluginArenaResults", { active = false })
    end
    M.lastResultsPayload = {
        active = true, typeName = session.typeName, arenaName = session.arenaName,
        teams = session.teams, winners = session.winners, reason = session.reason,
        scores = session.scores, result = session.result or {},
    }
    beamjoy_communications_ui.send("BJPluginArenaResults", M.lastResultsPayload)
end

local function updateCountdown()
    if not M.scenarioLocked or not M.countdownStartMs or not M.countdownTotal then return end
    local myVeh = beamjoy_vehicles.getCurrentOwn()
    if myVeh and myVeh.veh.froze ~= "1" then beamjoy_vehicles.setFreeze(myVeh.vid, true) end
    local remaining
    local serverNow = M.session and M.session.state == "COUNTDOWN" and M.session.goAtMs and beamjoy_clockSync.serverNowMs()
    if serverNow then
        remaining = math.max(0, math.ceil((M.session.goAtMs - serverNow) / 1000))
    else
        remaining = math.max(0, math.ceil(M.countdownTotal - (GetCurrentTimeMillis() - M.countdownStartMs) / 1000))
    end
    if remaining ~= M.lastSentSeconds then
        M.lastSentSeconds = remaining
        beamjoy_communications_ui.send("BJPluginArenaCountdown", { active = true, seconds = remaining })
    end
    if not M.cameraReleased and remaining <= CAMERA_RELEASE_SECONDS then
        M.cameraReleased = true
        if camera.getCamera() == camera.CAMERAS.EXTERNAL then restorePreviousCamera() end
        extensions.hook("onBJScenarioChanged")
    end
end

local function pushCountdown()
    if M.session and M.session.state == "COUNTDOWN" and M.lastSentSeconds ~= nil then
        beamjoy_communications_ui.send("BJPluginArenaCountdown", { active = true, seconds = M.lastSentSeconds })
    end
end

-- ---------------------------------------------------------------------------------------------
-- the round

local function goKey(session)
    return session.goAtMs and (tostring(session.id) .. ":" .. tostring(session.goAtMs)) or nil
end

local function onSessionUpdate(session)
    if type(session) ~= "table" then return end
    if session.state == "COUNTDOWN" and M.goStartedFor ~= nil and M.goStartedFor == goKey(session) then
        session.state = "GAME"
    end
    local wasInSession = M.session ~= nil
    local wasCountdown = wasInSession and M.session.state == "COUNTDOWN"
    local wasGame = wasInSession and M.session.state == "GAME"
    local wasFinished = wasInSession and M.session.state == "FINISHED"
    M.session = session

    local inLobby = session.state == "LOBBY"
    M.gridReadyTargetMs = inLobby and session.gridReadySecondsLeft and
        GetCurrentTimeMillis() + session.gridReadySecondsLeft * 1000 or nil
    M.gridTimeoutTargetMs = inLobby and session.gridTimeoutSecondsLeft and
        GetCurrentTimeMillis() + session.gridTimeoutSecondsLeft * 1000 or nil
    if session.state == "GAME" and session.roundSecondsLeft then
        M.roundDeadlineTargetMs = GetCurrentTimeMillis() + session.roundSecondsLeft * 1000
    elseif session.state ~= "GAME" then
        M.roundDeadlineTargetMs = nil
    end

    local p = getSelfParticipant()
    if not p then
        clearGameState()
        extensions.hook("onBJScenarioChanged")
        pushHud()
        pushSessionStatus()
        return
    end
    pushSessionStatus()

    local forced = session.settings and session.settings.config
    if inLobby and not wasInSession and forced then
        local myVeh = beamjoy_vehicles.getCurrentOwn()
        local full = myVeh and beamjoy_vehicles.getFullConfig(myVeh.veh)
        if not beamjoy_vehicles.configMatchesSnapshot(full, forced.model, forced.parts, forced.mainPartName) then
            if myVeh then beamjoy_vehicles.deleteCurrentOwnVehicle() end
            toast.warn(string.format("This round requires vehicle: %s. Pick it from the vehicle selector",
                forced.label or forced.model), nil, 6)
            extensions.ui_vehicleSelector_general.openFromPause("pause.vehicleSelector")
        end
    end

    if session.state == "COUNTDOWN" and not wasCountdown then
        if not M.spawnQueueForced then
            M.spawnQueueForced = true
            M.previousSpawnQueueSetting = settings.getValue("enableSpawnQueue") == true
            settings.setValue("enableSpawnQueue", true)
        end
        flushSpawnQueue()
        beamjoy_communications_ui.closeWindow("config")
        if beamjoy_ui_activityEditor then beamjoy_ui_activityEditor.onClose() end
        local myVeh = beamjoy_vehicles.getCurrentOwn()
        if myVeh then
            M.myVehicleVid = myVeh.vid
            placeAt(p.spawnPos, p.spawnDir)
            beamjoy_vehicles.setGhostReason(myVeh.vid, GHOST, true)
        end
        M.originalPaints, M.appliedHex = nil, nil
        applyColor()
        M.scenarioLocked = true
        M.cameraReleased = false
        M.countdownStartMs = GetCurrentTimeMillis()
        M.countdownTotal = session.settings.countdown or 10
        M.lastSentSeconds = nil
        M.previousCamera = camera.getCamera()
        if myVeh then
            camera.setCamera(camera.CAMERAS.EXTERNAL)
            camera.blockCameras(table.unpack(gameBlockedCameras()))
            beamjoy_vehicles.setFreeze(myVeh.vid, true)
        end
        extensions.hook("onBJScenarioChanged")
    end

    if session.state == "GAME" and not wasGame then
        installRecovery()
        M.gameStartTimeMs = GetCurrentTimeMillis() - (session.gameElapsedMs or 0)
        if M.scenarioLocked then
            unlockScenario()
            flashGo()
        end
        local myVeh = myCurrentVehicle()
        if myVeh then
            local vid = myVeh.vid
            beamjoy_vehicles.setFreeze(vid, false)
            beamjoy_vehicles.setGhostReason(vid, GHOST, false)
            async.delayTask(function()
                if not M.benched then beamjoy_vehicles.setGhostReason(vid, GHOST, false, true) end
            end, 2000, "BJPluginArenaGhostForce-" .. vid)
        end
    end

    if session.state == "GAME" then
        applyColor()
        setBenched(p.status ~= "playing")
        if beamjoy_vehicles.getCurrentOwn() then camera.blockCameras(table.unpack(gameBlockedCameras())) end
    end

    if session.state == "FINISHED" and not wasFinished then
        if beamjoy_pluginArenaVehicles then beamjoy_pluginArenaVehicles.clear() end
        unlockScenario()
        camera.unblockCameras()
        setBenched(false)
        local myVeh = myCurrentVehicle()
        if myVeh then beamjoy_vehicles.setGhostReason(myVeh.vid, GHOST, false) end
        beamjoy_recoveryPolicy.release("pluginArena")
        restoreOriginalPaint()
        beamjoy_communications_ui.send("BJPluginArenaCountdown", { active = true, finished = true,
            winners = session.winners, teams = session.teams,
            won = session.winners ~= nil and ((session.winners.teams and p.team and table.includes(session.winners.teams, p.team)) or
                (session.winners.players and table.includes(session.winners.players, p.playerID))) or false })
        async.delayTask(function()
            beamjoy_communications_ui.send("BJPluginArenaCountdown", { active = false })
        end, 8000, "BJPluginArenaFinishedHide")
    end

    pushHud()
    pushResults()
    if session.state == "FINISHED" and not wasFinished then
        beamjoy_communications_ui.send("BJPluginArenaResultsAutoOpen", {})
    end
end

local function onSessionRemoved(sessionId)
    if not M.session or M.session.id ~= sessionId then return end
    clearGameState()
    extensions.hook("onBJScenarioChanged")
    pushHud()
    pushSessionStatus()
end

--- the plugin put this player back on a spawn point
local function onRespawn(sessionId, spawn)
    if not M.session or M.session.id ~= sessionId or type(spawn) ~= "table" then return end
    local p = getSelfParticipant()
    if p then p.spawnPos, p.spawnDir = spawn.pos, spawn.dir end
    placeAt(spawn.pos, spawn.dir)
end

--- back to your spawn point (the HUD's hold-to-confirm button)
local function onUnstuckRequest()
    if not M.session or M.session.state ~= "GAME" or M.session.settings.disableResets or M.benched then return end
    local p = getSelfParticipant()
    if p then placeAt(p.spawnPos, p.spawnDir) end
end

local function onVehicleResetted(vid)
    if not M.session or M.session.state ~= "GAME" or not getSelfParticipant() then return end
    local myVeh = beamjoy_vehicles.getCurrentOwn()
    if not myVeh or myVeh.vid ~= vid then return end
    beamjoy_vehicles.setGhostReason(vid, "respawn", false)
    local relock = M.session.settings.resetRelockSeconds or 0
    async.removeTask("BJPluginArenaResetRelock")
    if relock > 0 then
        M.resetRelockUntilMs = GetCurrentTimeMillis() + relock * 1000
        extensions.beamjoy_restrictions.update()
        async.delayTask(function() extensions.beamjoy_restrictions.update() end, relock * 1000, "BJPluginArenaResetRelock")
    end
end

local function onBJVehicleInstantiated(vid)
    if not M.session then return end
    local p = getSelfParticipant()
    if not p then return end
    local mpVeh = beamjoy_vehicles.getVehicle(vid, true)
    if not mpVeh or not mpVeh.isLocal then return end
    -- an extra one of the plugin's : not the car they play the round with
    if beamjoy_pluginArenaVehicles and beamjoy_pluginArenaVehicles.isExtra(vid) then
        if M.benched then beamjoy_pluginArenaVehicles.setBenched(true, GHOST) end
        return
    end
    if M.session.state == "GAME" then
        M.myVehicleVid = vid
        M.originalPaints, M.appliedHex = nil, nil
        applyColor()
        if M.benched then
            beamjoy_vehicles.setFreeze(vid, true)
            beamjoy_vehicles.setGhostReason(vid, GHOST, true)
        end
        camera.blockCameras(table.unpack(gameBlockedCameras()))
        camera.resetCamera()
        return
    end
    if M.session.state ~= "COUNTDOWN" then return end
    M.myVehicleVid = vid
    placeAt(p.spawnPos, p.spawnDir)
    beamjoy_vehicles.setFreeze(vid, true)
    beamjoy_vehicles.setGhostReason(vid, GHOST, true)
    beamjoy_vehicles.setGhostReason(vid, "respawn", false)
    M.originalPaints, M.appliedHex = nil, nil
    applyColor()
    if M.scenarioLocked then
        camera.setCamera(camera.CAMERAS.EXTERNAL)
        camera.blockCameras(table.unpack(gameBlockedCameras()))
    end
end

local function updateResetGate()
    if not M.session or M.session.state ~= "GAME" then
        M.movingTooFastToReset = false
        return
    end
    local myVeh = myCurrentVehicle()
    local tooFast = myVeh ~= nil and myVeh.veh:getVelocity():length() > RESET_MAX_SPEED or false
    if tooFast ~= M.movingTooFastToReset then
        M.movingTooFastToReset = tooFast
        extensions.beamjoy_restrictions.update()
    end
end

local function startAtGo()
    local session = M.session
    if not session or session.state ~= "COUNTDOWN" or not session.goAtMs then return end
    local serverNow = beamjoy_clockSync.serverNowMs()
    if not serverNow or serverNow < session.goAtMs then return end
    M.goStartedFor = goKey(session)
    local started = {}
    for k, v in pairs(session) do started[k] = v end
    started.state = "GAME"
    M.onSessionUpdate(started)
end

local function onUpdate()
    if M.scenarioLocked then updateCountdown() end
    startAtGo()
    updateResetGate()
end

local function onSlowUpdate()
    updateGridCountdown()
    local now = GetCurrentTimeMillis()
    if not M.lastHudPushMs or now - M.lastHudPushMs > 900 then
        M.lastHudPushMs = now
        pushHud()
    end
    if M.spawnQueueForced then
        flushSpawnQueue()
        if not (M.session and M.session.state == "COUNTDOWN") then restoreSpawnQueue() end
    end
end

-- ---------------------------------------------------------------------------------------------
-- actions

---@param opts table {key, arenaId, options?, overrides?}
local function start(opts)
    beamjoy_communications.send("pluginArenaStart", opts or {})
end

local function join(sessionId)
    beamjoy_communications.send("pluginArenaJoin", sessionId)
end

---@param state boolean
---@return boolean?
local function ready(state)
    if not M.session then return end
    local myVeh = beamjoy_vehicles.getCurrentOwn()
    if state == true and (not myVeh or myVeh.veh.jbeam == beamjoy_vehicles.WALKING) then
        toast.warn(beamjoy_lang.translate("beamjoy.activities.needVehicleToReady"), nil, 4)
        return
    end
    beamjoy_communications.send("pluginArenaReady", M.session.id, state == true, myVeh and myVeh.veh.jbeam or nil)
    return true
end

local function pickTeam(team)
    if M.session then beamjoy_communications.send("pluginArenaPickTeam", M.session.id, team) end
end

local function leave()
    if M.session then beamjoy_communications.send("pluginArenaLeave", M.session.id) end
end

local function cancel()
    if M.session then beamjoy_communications.send("pluginArenaCancel", M.session.id) end
end

local function onInit()
    beamjoy_communications.addHandler("pluginArenaUpdate", M.onSessionUpdate)
    beamjoy_communications.addHandler("pluginArenaRemoved", onSessionRemoved)
    beamjoy_communications.addHandler("pluginArenaList", onSessionsList)
    beamjoy_communications.addHandler("pluginArenaRespawn", onRespawn)
    beamjoy_communications.addHandler("sendCache", function(caches)
        if type(caches.pluginArenaSessions) == "table" then onSessionsList(caches.pluginArenaSessions) end
    end)

    beamjoy_communications_ui.addHandler("BJPluginArenaStart", start)
    beamjoy_communications_ui.addHandler("BJPluginArenaJoin", join)
    beamjoy_communications_ui.addHandler("BJPluginArenaReady", ready)
    beamjoy_communications_ui.addHandler("BJPluginArenaPickTeam", pickTeam)
    beamjoy_communications_ui.addHandler("BJPluginArenaLeave", leave)
    beamjoy_communications_ui.addHandler("BJPluginArenaCancel", cancel)
    beamjoy_communications_ui.addHandler("BJPluginArenaStartNow", function()
        if M.session and ready(true) then beamjoy_communications.send("pluginArenaStartNow", M.session.id) end
    end)
    beamjoy_communications_ui.addHandler("BJPluginArenaUnstuck", onUnstuckRequest)
    beamjoy_communications_ui.addHandler("BJPluginArenaSessionStatusRequest", pushSessionStatus)
    beamjoy_communications_ui.addHandler("BJPluginArenaOpenSessionsRequest", pushOpenSessions)
    beamjoy_communications_ui.addHandler("BJPluginArenaCountdownRequest", pushCountdown)
    beamjoy_communications_ui.addHandler("BJPluginArenaHudRequest", pushHud)
    beamjoy_communications_ui.addHandler("BJPluginArenaResultsRequest", pushResults)
end

local function onServerLeave()
    restoreSpawnQueue()
    M.openSessions = {}
end

M.onInit = onInit
M.onUpdate = onUpdate
M.onSlowUpdate = onSlowUpdate
M.onServerLeave = onServerLeave
M.onExtensionUnloaded = restoreSpawnQueue
M.onPreExit = restoreSpawnQueue
M.onBJRequestRestrictions = onBJRequestRestrictions
M.onBJRequestCurrentVehicleReset = onBJRequestCurrentVehicleReset
M.onBJRequestCanSpawnVehicle = onBJRequestCanSpawnVehicle
M.onBJRequestStationInteraction = onBJRequestStationInteraction
M.onBJVehicleInstantiated = onBJVehicleInstantiated
M.onVehicleResetted = onVehicleResetted

M.onSessionUpdate = onSessionUpdate
M.getSelfParticipant = getSelfParticipant
M.isGameLocked = isGameLocked
M.nametagColor = nametagColor
M.start = start
M.join = join
M.ready = ready
M.pickTeam = pickTeam
M.leave = leave
M.cancel = cancel

return M
