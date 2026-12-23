local M = {}

-- the runners whose `session` is set from joining a lobby until the game is over
local RUNNERS = { "beamjoy_raceRunner", "beamjoy_hunterRunner", "beamjoy_infectedRunner", "beamjoy_derbyRunner",
    "beamjoy_pluginArenaRunner" }

---@return boolean in a race, hunt, infected or derby (lobby or game), a delivery job or convoy, or a bus line
local function inActivity()
    for _, name in ipairs(RUNNERS) do
        local runner = extensions[name]
        if runner and runner.session then return true end
    end
    local delivery = extensions.beamjoy_delivery
    if delivery and (delivery.job or delivery.lobby) then return true end
    local bus = extensions.beamjoy_busRun
    return bus ~= nil and bus.run ~= nil
end

---@return string? "drift" or "drag" : one of the game's own spots or strips being run by this car
local function gameChallenge()
    if extensions.isExtensionLoaded("gameplay_drift_freeroam_driftSpots") and
        extensions.gameplay_drift_freeroam_driftSpots.getIsInFreeroamChallenge() then
        return "drift"
    end
    local core = extensions.isExtensionLoaded("gameplay_drag_core") and extensions.gameplay_drag_core
    local data = core and core.getData()
    local own = data and data.racers and beamjoy_vehicles.getCurrentOwn()
    local racer = own and data.racers[own.vid]
    -- from the tree on : staging alone is nothing yet, and a run that's over is over
    if racer and (racer.currentPhase or 1) > 1 and
        not (racer.isFinished or racer.isDesqualified or racer.isDisqualified) then
        return "drag"
    end
end

--- Passive activities (they start by driving into them) stay out of the way of anything else going
--- on, one another included (direct request)
---@param kind "race"|"drift"|"drag"|"game" the one asking, whose own run doesn't count ("game" : the
--- game's own drift spots and drag strips)
---@return boolean
local function busyFor(kind)
    if inActivity() then return true end
    local races = extensions.beamjoy_raceRunner
    if races and races.spectatingSession then return true end
    local race, drift, drag = extensions.beamjoy_raceFreeroam, extensions.beamjoy_driftZones, extensions.beamjoy_dragStrips
    if kind ~= "race" and race and race.run then return true end
    if kind ~= "drift" and drift and drift.run then return true end
    if kind ~= "drag" and drag and drag.active then
        local phase = drag.active.racer.currentPhase
        if phase == 2 or phase == 3 then return true end
    end
    return kind ~= "game" and gameChallenge() ~= nil
end

local wasInActivity = false
-- the route as it was the frame before joining : setPath always stores a new waypoint table, so a
-- route an activity sets the moment it starts is never this one
local ownRoute

--- a route set before joining an activity (the big map, a POI) is cleared when joining one
local function onUpdate()
    local gm = extensions.core_groundMarkers
    if not gm then return end
    local busy = inActivity()
    if busy and not wasInActivity and gm.endWP and gm.endWP == ownRoute then
        gm.setPath(nil)
    end
    wasInActivity = busy
    ownRoute = not busy and gm.endWP or nil
end

local function onSlowUpdate()
    local mpVeh = beamjoy_vehicles.getCurrent()
    if not mpVeh then return end
    local pos = beamjoy_vehicles.getVehiclePositionRotation(mpVeh.veh)

    local wps = extensions.core_groundMarkers.endWP or {}
    if wps[1] and pos:distance(vec3(wps[1])) < 5 then
        extensions.core_groundMarkers.setPath(table.filter(wps,
            function(_, i) return i > 1 end))
        if extensions.freeroam_bigMapMode.bigMapActive() then
            extensions.freeroam_bigMapMode.setNavFocus(extensions.core_groundMarkers.endWP[1])
        end
    end
end

M.onUpdate = onUpdate
M.onSlowUpdate = onSlowUpdate
-- also used by beamjoy_pursuit : no pursuits while in an activity
M.inActivity = inActivity
M.busyFor = busyFor

return M
