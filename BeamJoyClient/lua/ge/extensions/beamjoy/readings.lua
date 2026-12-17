--- Live readings of this player's own car, for the server's plugins (the plugin API's
--- players.readings, direct request : measuring height, distance and speed, in the air too). The
--- server asks with a token, the answer goes straight back ; nothing is sent unasked.
--- Followed every frame for whichever car the player is in : the distance it has covered, and
--- its jumps (time in the air, distance flown, highest point). Height is the gap between the
--- bottom of the car's box and the ground straight under its middle, so a car on the edge of a
--- ramp or a steep slope reads a little high : close enough to tell a jump from a bump.

local M = {
    dependencies = { "beamjoy_communications", "beamjoy_vehicles" },
}

-- above this the car is in the air (tyres squash, a box is never exactly on the ground)
local AIR_HEIGHT = 0.3
-- a jump shorter than this was a bump
local AIR_MIN_S = 0.25
-- how far down the ground is looked for ; beyond it, "very high" (nil height)
local RAY_LENGTH = 500
-- the ray starts this far up inside the car's box, so a squashed tyre below ground still finds it
local RAY_LIFT = 1
-- a car moving more than this in one frame was teleported (a reset, a recovery) : not driven
local TELEPORT_M = 30

---@type table<integer, table> vehicle ID -> what it has done
local tracked = {}

local function newState()
    return { distance = 0, airborne = false, air = nil, lastAir = nil, lastPos = nil }
end

--- the car's box : its lowest point and its middle
---@param veh userdata
---@return vec3? middle, number? bottom
local function boxOf(veh)
    local ok, box = pcall(function() return veh:getWorldBox() end)
    if not ok or not box then return nil end
    local center, extents = box:getCenter(), box:getExtents()
    return vec3(center.x, center.y, center.z), center.z - extents.z * .5
end

---@param middle vec3
---@param bottom number
---@return number? height metres above the ground, nil when there's none within RAY_LENGTH
local function heightAt(middle, bottom)
    local from = vec3(middle.x, middle.y, bottom + RAY_LIFT)
    local hit = castRayStatic(from, vec3(0, 0, -1), RAY_LENGTH)
    if not hit or hit >= RAY_LENGTH then return nil end
    return math.max(0, hit - RAY_LIFT)
end

local function onUpdate(dtReal, dtSim)
    local veh = be:getPlayerVehicle(0)
    if not veh or not dtSim or dtSim <= 0 then return end
    local vid = veh:getID()
    local s = tracked[vid]
    if not s then
        s = newState()
        tracked[vid] = s
    end
    local pos = veh:getPosition()
    local here = vec3(pos.x, pos.y, pos.z)
    if s.lastPos then
        local step = (here - s.lastPos):length()
        if step < TELEPORT_M then
            s.distance = s.distance + step
        else
            -- a reset or a recovery : a jump in progress didn't land, it ended
            s.airborne, s.air = false, nil
        end
    end
    s.lastPos = here

    local middle, bottom = boxOf(veh)
    if not middle then return end
    local height = heightAt(middle, bottom)
    s.height = height
    local up = height == nil or height > AIR_HEIGHT
    if up and not s.airborne then
        s.airborne = true
        s.air = { seconds = 0, from = here, maxHeight = height or 0, distance = 0 }
    elseif s.airborne then
        local air = s.air
        air.seconds = air.seconds + dtSim
        if height and height > air.maxHeight then air.maxHeight = height end
        air.distance = vec3(here.x - air.from.x, here.y - air.from.y, 0):length()
        if not up then
            s.airborne = false
            if air.seconds >= AIR_MIN_S then
                s.lastAir = { seconds = air.seconds, distance = air.distance, maxHeight = air.maxHeight }
            end
            s.air = nil
        end
    end
end

local function round(v, places)
    if type(v) ~= "number" then return nil end
    local m = 10 ^ (places or 2)
    return math.floor(v * m + .5) / m
end

--- what this car reads now, the shape players.readings answers with (the server checks it)
---@return table?
local function current()
    local own = beamjoy_vehicles.getCurrentOwn()
    local veh = own and be:getObjectByID(own.vid)
    if not veh then return nil end
    local s = tracked[own.vid] or newState()
    local vel = veh:getVelocity()
    local speed = vel and vec3(vel.x, vel.y, vel.z):length() or 0
    local out = {
        model = own.jbeam,
        height = round(s.height),
        speed = round(speed),
        distance = round(s.distance, 1),
        airborne = s.airborne == true,
    }
    local air = s.airborne and s.air or s.lastAir
    if air and (s.airborne or air.seconds >= AIR_MIN_S) then
        out.air = { seconds = round(air.seconds), distance = round(air.distance), maxHeight = round(air.maxHeight),
            landed = not s.airborne }
    end
    return out
end
M.current = current

---@param token any the server's, sent back as is
local function onRequest(token)
    beamjoy_communications.send("readings", token, current() or false)
end

local function onVehicleDestroyed(vid)
    tracked[vid] = nil
end

local function onVehicleResetted(vid)
    local s = tracked[vid]
    if s then s.airborne, s.air, s.lastPos = false, nil, nil end
end

local function onServerLeave()
    tracked = {}
end

local function onInit()
    beamjoy_communications.addHandler("readingsRequest", onRequest)
end

M.onInit = onInit
M.onUpdate = onUpdate
M.onVehicleDestroyed = onVehicleDestroyed
M.onVehicleResetted = onVehicleResetted
M.onServerLeave = onServerLeave

return M
