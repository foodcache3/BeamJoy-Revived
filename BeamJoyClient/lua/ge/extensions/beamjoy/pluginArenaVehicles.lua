--- The extra vehicles a plugin gives this player during its arena round (server :
--- services/pluginArenaVehicles.lua). BeamMP only lets a player's own game spawn their vehicles, so
--- the server asks for one here : it's spawned like any other, without BeamJoy's own spawn limits
--- (the server lets that one in), and it goes with the round.

local M = {
    dependencies = { "vehicleSelector", "beamjoy_communications", "beamjoy_vehicles", "beamjoy_pluginArenaRunner" },

    ---@type table<integer, {sessionId: string, color: string?}> game vehicle ID -> what it's for
    extras = {},
}

--- how far beside the player's car one goes when the plugin gave no position
local BESIDE_M = 4

---@param vid integer?
---@return boolean
local function isExtra(vid)
    return vid ~= nil and M.extras[vid] ~= nil
end

--- the player's own car, not one of these
---@return BJVehicle?
local function mainVehicle()
    local own = beamjoy_vehicles.getCurrentOwn()
    if own and not M.extras[own.vid] then return own end
    local kept = beamjoy_pluginArenaRunner.myVehicleVid
    if kept and not M.extras[kept] and beamjoy_vehicles.vehicles[kept] then
        return beamjoy_vehicles.vehicles[kept]
    end
    return beamjoy_vehicles.vehicles:find(function(v)
        return v.isLocal and not v.isAi and not M.extras[v.vid] and v.jbeam ~= beamjoy_vehicles.WALKING
    end)
end

---@param model string
---@return boolean
local function installed(model)
    local all = beamjoy_vehicles.getAllVehicleConfigs(nil, { trailers = true, props = true })
    return all[model] ~= nil and beamjoy_vehicles.isModelLoadable(model)
end

--- where it goes : the plugin's position, else beside the player's car
---@param data table
---@return vec3? pos, vec3? dir
local function spotOf(data)
    local dir = type(data.dir) == "table" and vec3(data.dir.x, data.dir.y, 0) or nil
    if dir and dir:length() < 1e-4 then dir = nil end
    if type(data.pos) == "table" then
        return vec3(data.pos.x, data.pos.y, data.pos.z), dir and dir:normalized() or vec3(0, 1, 0)
    end
    local own = beamjoy_vehicles.getCurrentOwn()
    if not own then return nil end
    local pos, facing = beamjoy_vehicles.getVehiclePositionRotation(own.veh)
    facing = vec3(facing.x, facing.y, 0):normalized()
    return pos + vec3(facing.y, -facing.x, 0) * BESIDE_M, dir and dir:normalized() or facing
end

---@param data table {token, sessionId, model, config?, pos?, dir?, color?, enter?}
local function onSpawn(data)
    if type(data) ~= "table" then return end
    local function failed(why) beamjoy_communications.send("pluginArenaVehicleFailed", data.token, why) end
    local session = beamjoy_pluginArenaRunner.session
    if not session or session.id ~= data.sessionId then return failed("round") end
    if not installed(data.model) then return failed("model") end
    local pos, dir = spotOf(data)
    if not pos then return failed("position") end
    local ok, veh = pcall(vehicleSelector.spawnUnchecked, data.model, {
        pos = pos, rot = quatFromDir(dir, vec3(0, 0, 1)), config = data.config, autoEnterVehicle = false,
    })
    if not ok or not veh then
        if not ok then LogError("beamjoy_pluginArenaVehicles : " .. tostring(veh)) end
        return failed("spawn")
    end
    M.extras[veh:getID()] = { sessionId = data.sessionId, color = data.color }
    if data.enter then be:enterVehicle(0, veh) end
end

--- back in their own car, when they're in one that's about to go (or were told to)
---@return boolean
local function enterMain()
    local own = beamjoy_vehicles.getCurrentOwn()
    if own and not M.extras[own.vid] then return true end
    local main = mainVehicle()
    local veh = main and be:getObjectByID(main.vid)
    if not veh then return false end
    be:enterVehicle(0, veh)
    return true
end

--- takes extras away : one (vid), else all of them
---@param vid integer?
local function clear(vid)
    if not next(M.extras) or (vid and not M.extras[vid]) then return end
    local own = beamjoy_vehicles.getCurrentOwn()
    if own and M.extras[own.vid] and (vid == nil or own.vid == vid) then enterMain() end
    for id in pairs(table.clone(M.extras)) do
        if vid == nil or id == vid then
            M.extras[id] = nil
            beamjoy_vehicles.delete(id)
        end
    end
end

---@param sessionId string
---@param vid integer? every one of that round's when nil
local function onRemove(sessionId, vid)
    if vid ~= nil then return clear(vid) end
    for id, e in pairs(table.clone(M.extras)) do
        if e.sessionId == sessionId then clear(id) end
    end
end

---@param sessionId string
---@param vid integer? their own car when nil
local function onEnter(sessionId, vid)
    local session = beamjoy_pluginArenaRunner.session
    if not session or session.id ~= sessionId then return end
    if vid == nil then
        enterMain()
    elseif M.extras[vid] then
        local veh = be:getObjectByID(vid)
        if veh then be:enterVehicle(0, veh) end
    end
end

--- out of the round, or back in it (the runner's setBenched) : these too
---@param benched boolean
---@param reason string
local function setBenched(benched, reason)
    for vid in pairs(M.extras) do
        beamjoy_vehicles.setFreeze(vid, benched)
        beamjoy_vehicles.setGhostReason(vid, reason, benched, not benched)
    end
end

local function onBJVehicleInstantiated(vid)
    local e = M.extras[vid]
    if not e or not e.color then return end
    local r, g, b = e.color:match("^#(%x%x)(%x%x)(%x%x)$")
    local v = r and beamjoy_vehicles.getVehicle(vid, true)
    if not v then return end
    local paint = { baseColor = { tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255, 1 },
        metallic = .5, roughness = .5, clearCoat = .5, clearCoatRoughness = .5 }
    beamjoy_vehicles.paint(v.veh, { [1] = paint, [2] = paint, [3] = paint })
end

local function onVehicleDestroyed(vid)
    M.extras[vid] = nil
end

local function onInit()
    beamjoy_communications.addHandler("pluginArenaVehicleSpawn", onSpawn)
    beamjoy_communications.addHandler("pluginArenaVehicleRemove", onRemove)
    beamjoy_communications.addHandler("pluginArenaVehicleEnter", onEnter)
end

M.onInit = onInit
M.onBJVehicleInstantiated = onBJVehicleInstantiated
M.onVehicleDestroyed = onVehicleDestroyed
M.onServerLeave = function() M.extras = {} end

M.isExtra = isExtra
M.mainVehicle = mainVehicle
M.setBenched = setBenched
M.clear = clear

return M
