-- BJFloodEscape's client mod : raises the map's water during a flood round. The server plugin
-- (BJFloodEscape/main.lua) sends where the water starts, where it ends, when it starts rising and
-- for how long, again every few seconds. Every water plane, and every water block lower than the
-- water, is lifted to it ; a map with no water plane gets one for the round. Everything goes back
-- when the round ends, on leaving the server, or when the plugin stops sending.

local M = {}

local EVENT = "BJFLOOD_Water"
local STEP_S = 0.1          -- how often the water is moved
local MIN_MOVE = 0.02       -- metres : smaller changes wait
local CREATED_NAME = "bjflood_water"

local flood = nil           -- {z0, z1, startsInS, overS, at, keepS}
local moved = {}            -- object name -> its own height before the round
local created = nil         -- the water plane made for the round, if any
local lastLevel = nil
local sinceStep = 0
local registered = false

local function now() return os.clockhp() end

local function levelNow()
    if not flood then return nil end
    local t = now() - flood.at - flood.startsInS
    local k = math.min(1, math.max(0, t / math.max(1, flood.overS)))
    return flood.z0 + (flood.z1 - flood.z0) * k
end

local function waterObjects(cls)
    local list = {}
    local ok, names = pcall(scenetree.findClassObjects, cls)
    if not ok or type(names) ~= "table" then return list end
    for _, name in ipairs(names) do
        local o = scenetree.findObject(name)
        if o then list[#list + 1] = { name = name, obj = o } end
    end
    return list
end

--- a water plane for maps that have none, at the flood's start
local function ensurePlane(z)
    if created or #waterObjects("WaterPlane") > 0 then return end
    local ok, err = pcall(function()
        local plane = createObject("WaterPlane")
        plane:setPosition(vec3(0, 0, z))
        plane:registerObject(CREATED_NAME)
        if scenetree.MissionGroup then scenetree.MissionGroup:addObject(plane) end
        created = plane
    end)
    if not ok then log("W", "bjflood", "couldn't add a water plane : " .. tostring(err)) end
end

local function apply(level)
    for _, cls in ipairs({ "WaterPlane", "WaterBlock" }) do
        for _, w in ipairs(waterObjects(cls)) do
            local p = w.obj:getPosition()
            local ours = w.name == CREATED_NAME
            if moved[w.name] == nil and not ours then
                -- a block above the water is left alone until the water reaches it
                if cls == "WaterPlane" or p.z < level then moved[w.name] = p.z end
            end
            local own = ours and -math.huge or moved[w.name]
            if own ~= nil then
                local z = math.max(own, level)
                if math.abs(p.z - z) > 0.001 then w.obj:setPosition(vec3(p.x, p.y, z)) end
            end
        end
    end
end

local function restore()
    for name, z in pairs(moved) do
        local o = scenetree.findObject(name)
        if o then
            local p = o:getPosition()
            pcall(function() o:setPosition(vec3(p.x, p.y, z)) end)
        end
    end
    moved = {}
    if created then
        pcall(function() created:delete() end)
        created = nil
    end
    flood = nil
    lastLevel = nil
end

local function onWater(raw)
    local ok, data = pcall(jsonDecode, raw)
    if not ok or type(data) ~= "table" then return end
    if not data.active then return restore() end
    local z0, z1 = tonumber(data.z0), tonumber(data.z1)
    if not z0 or not z1 then return end
    flood = {
        z0 = z0, z1 = z1, at = now(),
        startsInS = tonumber(data.startsInS) or 0,
        overS = tonumber(data.overS) or 60,
        keepS = math.max(10, (tonumber(data.resendS) or 5) * 3),
    }
    ensurePlane(z0)
end

local function register()
    if registered or type(AddEventHandler) ~= "function" then return end
    AddEventHandler(EVENT, onWater)
    registered = true
end

local function onUpdate(dtReal)
    register()
    if not flood then return end
    if now() - flood.at > flood.keepS then return restore() end
    sinceStep = sinceStep + (dtReal or 0)
    if sinceStep < STEP_S then return end
    sinceStep = 0
    local level = levelNow()
    if lastLevel and math.abs(level - lastLevel) < MIN_MOVE then return end
    lastLevel = level
    local ok, err = pcall(apply, level)
    if not ok then log("E", "bjflood", "moving the water failed : " .. tostring(err)) end
end

M.onExtensionLoaded = register
M.onUpdate = onUpdate
M.onServerLeave = restore
M.onClientEndMission = restore
M.onExtensionUnloaded = restore

return M
