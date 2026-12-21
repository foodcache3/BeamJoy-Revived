-- BJCaptureTheFlag's client mod : draws a flag over every flag carrier's car. The server plugin
-- (BJCaptureTheFlag/main.lua) sends who carries what with the BJCTF_Flags event, again every few
-- seconds while anyone does ; a list that isn't sent again in time is dropped, so a missed "nobody
-- carries" never leaves a flag behind.

local M = {}

local EVENT = "BJCTF_Flags"
local POLE_HEIGHT = 2.6
local POLE_RADIUS = 0.04
local FLAG_HEIGHT = 0.9
local FLAG_LENGTH = 1.4

local carriers = {} -- {playerId, team, color}
local receivedAt = 0
local keepS = 15
local registered = false

local function hexColor(hex)
    if type(hex) ~= "string" then return 1, 0.8, 0 end
    local h = hex:gsub("^#", "")
    if #h == 3 then h = h:gsub(".", "%0%0") end
    local r, g, b = tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)
    if not r or not g or not b then return 1, 0.8, 0 end
    return r / 255, g / 255, b / 255
end

local function onFlags(raw)
    local ok, data = pcall(jsonDecode, raw)
    if not ok or type(data) ~= "table" then return end
    local list = {}
    for _, c in ipairs(type(data.carriers) == "table" and data.carriers or {}) do
        local pid = tonumber(c.playerId)
        if pid then
            local r, g, b = hexColor(c.color)
            list[#list + 1] = { playerId = pid, r = r, g = g, b = b }
        end
    end
    carriers = list
    receivedAt = os.clockhp()
    keepS = math.max(5, (tonumber(data.resendS) or 5) * 3)
end

local function register()
    if registered or type(AddEventHandler) ~= "function" then return end
    AddEventHandler(EVENT, onFlags)
    registered = true
end

--- that player's car : the one BeamJoy says they're in, else any car of theirs
local function carOf(pid)
    if beamjoy_players and beamjoy_vehicles then
        local player = beamjoy_players.players:find(function(p) return p.playerID == pid end)
        local mpVeh = player and beamjoy_vehicles.getPlayerCurrent(player)
        if mpVeh and mpVeh.veh then return mpVeh.veh end
    end
    if MPVehicleGE and MPVehicleGE.getVehicles then
        for _, v in pairs(MPVehicleGE.getVehicles()) do
            if v.ownerID == pid and v.gameVehicleID then
                local veh = be:getObjectByID(v.gameVehicleID)
                if veh then return veh end
            end
        end
    end
end

local function drawFlag(veh, c, t)
    local pos = veh:getPosition()
    local height = veh.getInitialHeight and veh:getInitialHeight() or 1.5
    local bottom = vec3(pos.x, pos.y, pos.z + height + 0.3)
    local top = bottom + vec3(0, 0, POLE_HEIGHT)
    debugDrawer:drawCylinder(bottom, top, POLE_RADIUS, ColorF(0.9, 0.9, 0.9, 1))
    -- the cloth turns slowly round the pole, so it reads from every side
    local a = t * 0.8
    local side = vec3(math.cos(a), math.sin(a), 0) * FLAG_LENGTH
    local p1 = top
    local p2 = top - vec3(0, 0, FLAG_HEIGHT)
    local p3 = top - vec3(0, 0, FLAG_HEIGHT / 2) + side + vec3(0, 0, math.sin(t * 4) * 0.08)
    local packed = color(c.r * 255, c.g * 255, c.b * 255, 235)
    -- a triangle shows from its front only : both ways
    debugDrawer:drawTriSolid(p1, p2, p3, packed)
    debugDrawer:drawTriSolid(p3, p2, p1, packed)
end

local function onPreRender()
    register()
    if #carriers == 0 then return end
    if os.clockhp() - receivedAt > keepS then
        carriers = {}
        return
    end
    local t = os.clockhp()
    for _, c in ipairs(carriers) do
        local veh = carOf(c.playerId)
        if veh then pcall(drawFlag, veh, c, t) end
    end
end

local function clear() carriers = {} end

M.onExtensionLoaded = register
M.onPreRender = onPreRender
M.onServerLeave = clear
M.onExtensionUnloaded = clear

return M
