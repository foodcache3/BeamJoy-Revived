--- Measures this player's car through the spots of a plugin's arena that ask for it (a place with
--- `measure`, the plugin API's ArenaMeasured, direct request) : how fast, how high, how long, and
--- the jump it made there. Done here because only the player's own game sees every frame ; the
--- server checks the car really went there (services/pluginArenaWatch.lua). Sent once the car has
--- left the spot, and landed when it left it flying.
---
--- Works in a round, and in the always-on arenas (services/pluginArenaPassive.lua) while this
--- player is driving around : this also tells the server when that is.

local M = {
    dependencies = { "navigation", "beamjoy_communications", "beamjoy_pluginArena", "beamjoy_pluginArenaRunner",
        "beamjoy_readings", "beamjoy_vehicles" },

    --- driving around, in nothing else (what the server was last told)
    free = false,
    ---@type {sessionId: string, place: string, index: integer, x: number, y: number, z: number, radius: number}[]
    spots = {},
    ---@type table<table, table> spot -> its measure under way
    captures = {},
}

local CHECK_EVERY_MS = 500
--- how far out of a spot counts as having left it
local LEAVE_MARGIN = 1
--- a car still in the air this long after it left isn't waited for
local LAND_WAIT_S = 15
--- a shorter hop is a bump (beamjoy/readings.lua's own)
local AIR_MIN_S = .25
--- farther than that in one frame : put there, not driven
local TELEPORT_M = 30

local nextCheck = 0
local builtFor
local revision = 0
local lastPos

--- the id the server gives an always-on arena (services/pluginArenaPassive.lua)
---@param key string
---@param arenaId integer
---@return string
local function passiveId(key, arenaId)
    return string.format("passive:%s:%d", key, arenaId)
end

---@param out table[]
---@param sessionId string
---@param t table
---@param arena table
local function addSpots(out, sessionId, t, arena)
    for _, place in ipairs(t.places or {}) do
        if place.kind == "spots" and place.measure then
            for i, p in ipairs((arena.places or {})[place.id] or {}) do
                out[#out + 1] = { sessionId = sessionId, place = place.id, index = i,
                    x = p.pos.x, y = p.pos.y, z = p.pos.z, radius = p.radius or place.radius or 8 }
            end
        end
    end
end

--- the round being played, when this player still is
---@return table?
local function playingSession()
    local session = beamjoy_pluginArenaRunner.session
    if not session or session.state ~= "GAME" then return nil end
    local p = beamjoy_pluginArenaRunner.getSelfParticipant()
    return p and p.status == "playing" and session or nil
end

--- looks again at what's to be measured, and tells the server whether this player is free
local function check()
    local passives = beamjoy_pluginArena.passives()
    local free = #passives > 0 and not navigation.busyFor("arena")
    if free ~= M.free then
        M.free = free
        beamjoy_communications.send("pluginArenaPassiveFree", free)
        extensions.hook("onBJPassiveArenasFree", free)
    end
    local session = playingSession()
    local want = string.format("%s|%s|%d", session and session.id or "", tostring(free), revision)
    if want == builtFor then return end
    builtFor = want
    local out = {}
    if session then
        local t = beamjoy_pluginArena.getType(session.key)
        local arena = t and beamjoy_pluginArena.getArena(session.key, session.arenaId)
        if arena then addSpots(out, session.id, t, arena) end
    elseif free then
        for _, p in ipairs(passives) do addSpots(out, passiveId(p.type.key, p.arena.id), p.type, p.arena) end
    end
    M.spots, M.captures = out, {}
end

---@param spot table
---@param c table
local function finish(spot, c)
    M.captures[spot] = nil
    beamjoy_communications.send("pluginArenaMeasured", spot.sessionId, spot.place, spot.index, {
        seconds = c.seconds, distance = c.distance, model = c.model,
        enterSpeed = c.enterSpeed, exitSpeed = c.exitSpeed, maxSpeed = c.maxSpeed,
        averageSpeed = c.seconds > 0 and c.distance / c.seconds or c.enterSpeed,
        maxHeight = c.maxHeight, air = c.air,
    })
end

--- one frame of a measure
---@param spot table
---@param c table
---@param dist number the car's distance from the spot
---@param r table beamjoy_readings.current()
---@param dt number
local function step(spot, c, dist, r, dt)
    if not c.left then
        c.seconds = c.seconds + dt
        c.maxSpeed = math.max(c.maxSpeed, r.speed or 0)
        if r.height then c.maxHeight = math.max(c.maxHeight or 0, r.height) end
        c.distance = math.max(0, (r.distance or 0) - c.from)
        if dist > spot.radius + LEAVE_MARGIN then
            c.left, c.exitSpeed, c.landWait = true, r.speed or 0, 0
        end
    else
        c.landWait = c.landWait + dt
    end
    -- the jump : one it was already in when it came, or began here ; the longest, seen to its end
    if r.airborne and r.air then
        c.flying = r.air
    elseif c.flying then
        local flown = c.flying.seconds >= AIR_MIN_S and r.air or nil
        c.flying = nil
        if flown and (not c.air or flown.distance > c.air.distance) then
            c.air = { seconds = flown.seconds, distance = flown.distance, maxHeight = flown.maxHeight }
        end
    end
    if c.left and (not c.flying or c.landWait >= LAND_WAIT_S) then finish(spot, c) end
end

local function onUpdate(_, dtSim)
    local now = GetCurrentTimeMillis()
    if now >= nextCheck then
        nextCheck = now + CHECK_EVERY_MS
        check()
    end
    if #M.spots == 0 or not dtSim or dtSim <= 0 then return end
    local veh = be:getPlayerVehicle(0)
    local own = veh and beamjoy_vehicles.vehicles[veh:getID()]
    if not own or not own.isLocal or own.jbeam == beamjoy_vehicles.WALKING then
        M.captures, lastPos = {}, nil
        return
    end
    local x, y, z = veh:getPositionXYZ()
    if lastPos and (lastPos.vid ~= own.vid or
            (x - lastPos.x) ^ 2 + (y - lastPos.y) ^ 2 + (z - lastPos.z) ^ 2 > TELEPORT_M ^ 2) then
        M.captures = {}
    end
    lastPos = lastPos or {}
    lastPos.x, lastPos.y, lastPos.z, lastPos.vid = x, y, z, own.vid
    local readings
    for _, spot in ipairs(M.spots) do
        local d2 = (x - spot.x) ^ 2 + (y - spot.y) ^ 2 + (z - spot.z) ^ 2
        local c = M.captures[spot]
        if c or d2 <= spot.radius ^ 2 then
            readings = readings or beamjoy_readings.current()
            if not readings then return end
            if not c then
                c = { seconds = 0, distance = 0, from = readings.distance or 0, enterSpeed = readings.speed or 0,
                    maxSpeed = readings.speed or 0, model = readings.model }
                M.captures[spot] = c
            end
            step(spot, c, math.sqrt(d2), readings, dtSim)
        end
    end
end

--- a reset or a recovery : what was being measured isn't any more
local function onVehicleResetted(vid)
    if lastPos and lastPos.vid == vid then M.captures = {} end
end

local function onBJPluginArenasChanged()
    revision = revision + 1
    nextCheck = 0
end

--- the server forgets who's free when they leave : told again on the next join
local function onServerLeave()
    M.free, M.spots, M.captures, builtFor, lastPos = false, {}, {}, nil, nil
end

M.onUpdate = onUpdate
M.onVehicleResetted = onVehicleResetted
M.onBJPluginArenasChanged = onBJPluginArenasChanged
M.onServerLeave = onServerLeave

return M
