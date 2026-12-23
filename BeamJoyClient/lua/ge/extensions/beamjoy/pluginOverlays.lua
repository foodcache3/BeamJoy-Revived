--- Activity overlays from the server's plugins, the GPS route one can set (the API's gps.set), and
--- the markers they place (markers.set : a waypoint ring, a GPS-style beam, or both).
--- Activity overlays from the server's plugins (BeamJoy's plugin API, overlay.show : the server's
--- services/pluginOverlay.lua checks and sends them). Kept here as they come (the UI is rebuilt on
--- every reload, this isn't), and handed whole to windows/pluginOverlays whenever they change or it
--- asks. Each carries how long ago it arrived (ageMs), so a running timer or a time limit picks up
--- where it was, not from when the UI happened to get it.

local M = {
    dependencies = { "shape", "beamjoy_communications", "beamjoy_communications_ui" },
    ---@type table<string, {data: table, receivedAt: integer}> key ("<plugin>/<id>") -> overlay
    overlays = {},
    ---@type {target: integer, plugin: string}? the API's gps.follow : whose car the route follows
    follow = nil,
    followLastPos = nil,
    followLastMs = 0,
    ---@type table<string, table<string, {pos: vec3, ring: table?, beam: boolean}>> plugin -> id -> marker
    markers = {},
}

local FOLLOW_EVERY_MS = 1000
local FOLLOW_MIN_MOVE = 5

local function push()
    local now = GetCurrentTimeMillis()
    local list = {}
    for key, o in pairs(M.overlays) do
        local age = now - o.receivedAt
        -- its time limit ran out : the UI took it down already, and it's gone here too
        if type(o.data.remainingMs) == "number" and age >= o.data.remainingMs then
            M.overlays[key] = nil
        else
            list[#list + 1] = { overlay = o.data, ageMs = age }
        end
    end
    table.sort(list, function(a, b) return (a.overlay.seq or 0) < (b.overlay.seq or 0) end)
    beamjoy_communications_ui.send("BJPluginOverlays", list)
end

--- the API's gps.set : the game's own route to a point, or nothing (cleared). The same native
--- route BeamJoy's own deliveries and stations set (core_groundMarkers.setPath), so a plugin's
--- route and one of those replace each other rather than stacking - last one set wins
---@param data table {pos: {x, y, z}?, plugin: string}
local function onGps(data)
    M.follow = nil
    if not extensions.core_groundMarkers then return end
    local pos = type(data) == "table" and type(data.pos) == "table" and data.pos or nil
    local ok, err = pcall(extensions.core_groundMarkers.setPath,
        pos and vec3(pos.x, pos.y, pos.z) or nil)
    if not ok then
        LogError("beamjoy_pluginOverlays : the plugin's GPS route couldn't be set : " .. tostring(err))
    end
end

--- the API's gps.follow : a route to a player's car, kept up as it moves
---@param data table {target: integer?, plugin: string}
local function onGpsFollow(data)
    local target = type(data) == "table" and tonumber(data.target) or nil
    local had = M.follow ~= nil
    M.follow = target and { target = target, plugin = data.plugin } or nil
    M.followLastPos, M.followLastMs = nil, 0
    if not target and had and extensions.core_groundMarkers then
        pcall(extensions.core_groundMarkers.setPath, nil)
    end
end

---@param playerID integer
---@return vec3?
local function carPosOf(playerID)
    local player = beamjoy_players.players:find(function(p) return p.playerID == playerID end)
    local mpVeh = player and beamjoy_vehicles.getPlayerCurrent(player) or
        beamjoy_vehicles.vehicles:find(function(v) return v.ownerID == playerID and not v.isAi end)
    if not mpVeh or not mpVeh.veh then return nil end
    return mpVeh.veh:getPosition()
end

local function updateFollow()
    if not M.follow or not extensions.core_groundMarkers then return end
    local now = GetCurrentTimeMillis()
    if now - M.followLastMs < FOLLOW_EVERY_MS then return end
    M.followLastMs = now
    local pos = carPosOf(M.follow.target)
    if not pos then return end
    pos = vec3(pos.x, pos.y, pos.z)
    if M.followLastPos and (pos - M.followLastPos):length() < FOLLOW_MIN_MOVE then return end
    M.followLastPos = pos
    local ok, err = pcall(extensions.core_groundMarkers.setPath, pos)
    if not ok then
        M.follow = nil
        LogError("beamjoy_pluginOverlays : the plugin's follow route couldn't be set : " .. tostring(err))
    end
end

local MAX_MARKERS = 64

local function hexColor(hex)
    local r, g, b = tostring(hex):match("^#(%x%x)(%x%x)(%x%x)$")
    if not r then return BJColor(1, .8, 0) end
    return BJColor(tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255)
end

--- every plugin's markers, redrawn on their own shape layer (only on change : the layer is drawn
--- every frame by the shape module itself)
local function drawMarkers()
    local layer = shape.layer("pluginMarkers")
    layer.reset()
    -- an always-on arena's only while driving around (beamjoy/pluginArenaMeasure.lua)
    local free = beamjoy_pluginArenaMeasure and beamjoy_pluginArenaMeasure.free
    for _, list in pairs(M.markers) do
        for _, m in pairs(list) do
            if not m.passive or free then
                if m.ring then layer.addRing(m.pos, m.ring.radius, hexColor(m.ring.color)) end
                if m.beam then layer.addBeam(m.pos) end
            end
        end
    end
end

--- the API's markers.set / markers.clear
---@param data table {action: "set"|"clear", plugin: string, id: string?, pos: table?, ring: table?, beam: boolean?}
local function onMarker(data)
    if type(data) ~= "table" or type(data.plugin) ~= "string" then return end
    if data.action == "set" and type(data.id) == "string" and type(data.pos) == "table" then
        local x, y, z = tonumber(data.pos.x), tonumber(data.pos.y), tonumber(data.pos.z)
        if not x or not y or not z then return end
        local list = M.markers[data.plugin] or {}
        if not list[data.id] and table.length(list) >= MAX_MARKERS then
            LogWarn("beamjoy_pluginOverlays : " .. data.plugin .. " has " .. MAX_MARKERS .. " markers already")
            return
        end
        local ring = type(data.ring) == "table" and tonumber(data.ring.radius) and
            { radius = math.max(1, tonumber(data.ring.radius)), color = data.ring.color } or nil
        list[data.id] = { pos = vec3(x, y, z), ring = ring, beam = data.beam == true,
            passive = data.passive == true or nil }
        M.markers[data.plugin] = list
    elseif data.action == "clear" then
        if type(data.id) == "string" then
            if M.markers[data.plugin] then M.markers[data.plugin][data.id] = nil end
        else
            M.markers[data.plugin] = nil
        end
    else
        return
    end
    local ok, err = pcall(drawMarkers)
    if not ok then LogError("beamjoy_pluginOverlays : the plugin markers couldn't be drawn : " .. tostring(err)) end
end

---@param action "show"|"hide"
---@param data table|string the overlay, or the key of the one to take down
local function onMessage(action, data)
    if action == "show" and type(data) == "table" and type(data.key) == "string" then
        M.overlays[data.key] = { data = data, receivedAt = GetCurrentTimeMillis() }
    elseif action == "hide" and type(data) == "string" then
        M.overlays[data] = nil
    else
        return
    end
    push()
end

--- the full set, with the caches (joining, a reload) : replaces whatever was here
---@param caches table
local function onCache(caches)
    -- the always-on arenas' markers, set before this player came
    if type(caches.pluginMarkers) == "table" then
        for _, m in pairs(caches.pluginMarkers) do onMarker(m) end
    end
    if caches.pluginOverlays == nil then return end
    M.overlays = {}
    local now = GetCurrentTimeMillis()
    if type(caches.pluginOverlays) == "table" then
        for _, o in pairs(caches.pluginOverlays) do
            if type(o) == "table" and type(o.key) == "string" then
                M.overlays[o.key] = { data = o, receivedAt = now }
            end
        end
    end
    push()
end

local function onInit()
    beamjoy_communications.addHandler("pluginOverlay", onMessage)
    beamjoy_communications.addHandler("pluginGps", onGps)
    beamjoy_communications.addHandler("pluginGpsFollow", onGpsFollow)
    beamjoy_communications.addHandler("pluginMarker", onMarker)
    beamjoy_communications.addHandler("sendCache", onCache)
    beamjoy_communications_ui.addHandler("BJPluginOverlaysRequest", push)
end

local function onServerLeave()
    M.follow = nil
    M.overlays = {}
    M.markers = {}
    pcall(drawMarkers)
    push()
end

M.onInit = onInit
M.onBJPassiveArenasFree = function() pcall(drawMarkers) end
M.onServerLeave = onServerLeave
M.onUpdate = updateFollow

return M
