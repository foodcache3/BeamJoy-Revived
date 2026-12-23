--- Watches plugin arena rounds (services/pluginArenaGrid.lua) from the server's own copy of car
--- positions (MP.GetPositionRaw, never a player's word for it) and tells the plugin :
--- - ArenaReached : a car came into a spot's radius (again only once it has left it, past a margin)
--- - ArenaContact : two cars came within the type's contactDistance (again only once they have
---   been apart by that plus CONTACT_MARGIN)
--- - ArenaBelow : a car stayed under the round's floor (arena.setFloor) for the floor's forS
---   seconds in a row (again only once it has been back above). The floor can rise over time
--- - ArenaMeasured : what a car did going through a spot of a place with `measure` (speed, height,
---   jump). Measured by the player's own game (beamjoy/pluginArenaMeasure.lua), which sees every
---   frame of it ; only taken when the car really was there (MEASURE_MARGIN)
--- Only players still playing are watched. Checked every TICK_MS. Always-on arenas
--- (services/pluginArenaPassive.lua) are watched for their spots only.

local M = {
    dependencies = { "services_pluginArenaGrid", "services_pluginArenaPassive", "services_vehicles",
        "services_clockSync", "communications_rx" },

    TICK_MS = 250,
    SPOT_MARGIN = 1,
    CONTACT_MARGIN = 2,
    --- how near a measured spot the car must have been seen (a fast one covers that between two checks)
    MEASURE_MARGIN = 40,
    --- and how long ago at most (a measure is sent once the car has left the spot, and landed)
    MEASURE_WITHIN_S = 30,
    --- a spot's measures by one player no nearer than this
    MEASURE_EVERY_S = .5,

    ---@type table<string, table> sessionId -> what was seen last
    state = {},
    ---@type number seconds, the clock of the latest check
    now = 0,
    lastTickMs = nil,
}

--- where a player's cars are : {pos = {x, y, z} | {1, 2, 3}}[]? (replaced in tests)
---@param playerID integer
M.positionsOf = function(playerID)
    return services_vehicles.playerPositions(playerID)
end

local function xyz(p)
    if type(p) ~= "table" then return nil end
    local x, y, z = tonumber(p.x or p[1]), tonumber(p.y or p[2]), tonumber(p.z or p[3])
    if x and y and z then return x, y, z end
end

local function dist(ax, ay, az, bx, by, bz)
    return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2 + (az - bz) ^ 2)
end

local function stateOf(session)
    local st = M.state[session.id]
    if not st then
        st = { inside = {}, contacts = {}, below = {}, near = {}, measured = {} }
        M.state[session.id] = st
    end
    return st
end

--- the floor's height at time t (seconds on this module's clock), nil when there's none
---@param session table
---@param t number?
---@return number?
local function floorAt(session, t)
    local st = M.state[session.id]
    local f = st and st.floor
    if not f then return nil end
    if not f.toZ or not f.overS or f.overS <= 0 then return f.z end
    local k = math.clamp(((t or M.now) - f.startS) / f.overS, 0, 1)
    return f.z + (f.toZ - f.z) * k
end

--- sets (or with clear = true removes) the floor of a round
---@param session table
---@param params table {z, toZ?, overS?, forS?} | {clear = true}
---@return boolean, string?
local function setFloor(session, params)
    params = type(params) == "table" and params or {}
    local st = stateOf(session)
    if params.clear == true then
        st.floor = nil
        st.below = {}
        return true
    end
    local z = tonumber(params.z)
    if not z then return false, "z is needed (or clear = true)" end
    local toZ, overS = tonumber(params.toZ), tonumber(params.overS)
    if (toZ == nil) ~= (overS == nil) then return false, "toZ and overS go together" end
    if overS and overS <= 0 then return false, "overS must be above 0" end
    st.floor = { z = z, toZ = toZ, overS = overS, forS = math.max(0, tonumber(params.forS) or 0), startS = M.now }
    st.below = {}
    return true
end

---@param session table
---@param st table
---@param positions table<integer, number[]> playerID -> {x, y, z} of each car
local function checkSpots(session, st, positions)
    for pid, cars in pairs(positions) do
        st.inside[pid] = st.inside[pid] or {}
        st.near[pid] = st.near[pid] or {}
        for _, place in ipairs(session.places) do
            if place.kind == "spots" then
                for i, spot in ipairs(session.arena.places[place.id] or {}) do
                    local sx, sy, sz = xyz(spot.pos)
                    local radius = spot.radius or place.radius
                    local best = math.huge
                    for _, c in ipairs(cars) do best = math.min(best, dist(c[1], c[2], c[3], sx, sy, sz)) end
                    local ref = place.id .. "#" .. i
                    if place.measure and best <= radius + M.MEASURE_MARGIN then st.near[pid][ref] = M.now end
                    if best <= radius then
                        if not st.inside[pid][ref] then
                            st.inside[pid][ref] = true
                            services_pluginArenaGrid.emit("ArenaReached", session,
                                { playerId = pid, place = place.id, index = i })
                        end
                    elseif best > radius + M.SPOT_MARGIN then
                        st.inside[pid][ref] = nil
                    end
                end
            end
        end
    end
end

local function checkContacts(session, st, positions)
    local ids = {}
    for pid in pairs(positions) do ids[#ids + 1] = pid end
    table.sort(ids)
    local limit = session.contactDistance or 5
    for i = 1, #ids do
        for j = i + 1, #ids do
            local a, b = ids[i], ids[j]
            local best = math.huge
            for _, ca in ipairs(positions[a]) do
                for _, cb in ipairs(positions[b]) do
                    best = math.min(best, dist(ca[1], ca[2], ca[3], cb[1], cb[2], cb[3]))
                end
            end
            local key = a .. ":" .. b
            if best <= limit then
                if not st.contacts[key] then
                    st.contacts[key] = true
                    services_pluginArenaGrid.emit("ArenaContact", session, { a = a, b = b })
                end
            elseif best > limit + M.CONTACT_MARGIN then
                st.contacts[key] = nil
            end
        end
    end
end

local function checkFloor(session, st, positions)
    local floor = floorAt(session, M.now)
    if not floor then return end
    for pid, cars in pairs(positions) do
        local low = math.huge
        for _, c in ipairs(cars) do low = math.min(low, c[3]) end
        local b = st.below[pid]
        if low < floor then
            if not b then
                b = { since = M.now }
                st.below[pid] = b
            end
            if not b.fired and M.now - b.since >= st.floor.forS then
                b.fired = true
                services_pluginArenaGrid.emit("ArenaBelow", session, { playerId = pid, z = low, floor = floor })
            end
        else
            st.below[pid] = nil
        end
    end
end

--- what plugins get of a measure : only sane numbers of it (it's the player's game's word)
---@param data table
---@return table
local function measureOut(data)
    local function n(v, max)
        if type(v) ~= "number" or v ~= v or v < 0 or v > max then return nil end
        return math.floor(v * 100 + .5) / 100
    end
    local out = {
        seconds = n(data.seconds, 86400), distance = n(data.distance, 1e6), maxHeight = n(data.maxHeight, 1e5),
        enterSpeed = n(data.enterSpeed, 1e4), exitSpeed = n(data.exitSpeed, 1e4),
        maxSpeed = n(data.maxSpeed, 1e4), averageSpeed = n(data.averageSpeed, 1e4),
        model = type(data.model) == "string" and #data.model <= 64 and data.model or nil,
    }
    if out.maxSpeed then out.kmh = math.floor(out.maxSpeed * 3.6 * 100 + .5) / 100 end
    if type(data.air) == "table" then
        out.air = { seconds = n(data.air.seconds, 1e4), distance = n(data.air.distance, 1e5),
            maxHeight = n(data.air.maxHeight, 1e5) }
    end
    return out
end

--- a player's game measured its car through a spot
---@param ctxt table
---@param sessionId any
---@param placeId any
---@param index any
---@param data any
local function onMeasured(ctxt, sessionId, placeId, index, data)
    local pid = ctxt.senderID
    if not pid or type(sessionId) ~= "string" or type(data) ~= "table" then return end
    local session = services_pluginArenaGrid.sessions[sessionId]
    if session then
        local p = session.participants[pid]
        if session.state ~= "GAME" or not p or p.status ~= "playing" then return end
    else
        session = services_pluginArenaPassive.sessions[sessionId]
        if not session or not services_pluginArenaPassive.free[pid] then return end
    end
    local place = table.find(session.places, function(p) return p.id == placeId end)
    index = tonumber(index)
    if not place or not place.measure or not index or not (session.arena.places[place.id] or {})[index] then return end
    local st = stateOf(session)
    local ref = place.id .. "#" .. math.floor(index)
    -- no word against it when this server can't read positions at all, as every other check
    if M.positionsOf(pid) ~= nil then
        local seen = (st.near[pid] or {})[ref]
        if not seen or M.now - seen > M.MEASURE_WITHIN_S then return end
    end
    st.measured[pid] = st.measured[pid] or {}
    local last = st.measured[pid][ref]
    if last and M.now - last < M.MEASURE_EVERY_S then return end
    st.measured[pid][ref] = M.now
    local out = measureOut(data)
    out.playerId, out.place, out.index = pid, place.id, math.floor(index)
    services_pluginArenaGrid.emit("ArenaMeasured", session, out)
end

--- a player's cars as {x, y, z} each, nil when there are none to see
---@param playerID integer
---@return number[][]?
local function carsOf(playerID)
    local cars = {}
    for _, r in ipairs(M.positionsOf(playerID) or {}) do
        local x, y, z = xyz(r.pos)
        if x then cars[#cars + 1] = { x, y, z } end
    end
    return #cars > 0 and cars or nil
end

--- the always-on arenas' spots, for every player driving around
local function tickPassive()
    if services_pluginArenaPassive.sessions:length() == 0 then return end
    local positions = {}
    for pid in pairs(services_pluginArenaPassive.free) do positions[pid] = carsOf(pid) end
    services_pluginArenaPassive.sessions:forEach(function(session)
        local st = stateOf(session)
        for pid in pairs(st.inside) do
            if not positions[pid] then st.inside[pid] = nil end
        end
        local ok, err = pcall(checkSpots, session, st, positions)
        if not ok then LogError("[BJ arenas] watching an always-on arena failed : " .. tostring(err)) end
    end)
end

--- one check of every running round
---@param nowS number seconds
local function tick(nowS)
    M.now = nowS
    for sid in pairs(M.state) do
        local s = services_pluginArenaGrid.sessions[sid]
        if (not s or s.state ~= "GAME") and not services_pluginArenaPassive.sessions[sid] then M.state[sid] = nil end
    end
    services_pluginArenaGrid.sessions:forEach(function(session)
        if session.state ~= "GAME" then return end
        local st = stateOf(session)
        local positions = {}
        session.participants:forEach(function(p)
            if p.status ~= "playing" then
                st.inside[p.playerID], st.below[p.playerID] = nil, nil
                return
            end
            positions[p.playerID] = carsOf(p.playerID)
        end)
        for key in pairs(st.contacts) do
            local a, b = key:match("^(%-?%d+):(%-?%d+)$")
            if not positions[tonumber(a)] or not positions[tonumber(b)] then st.contacts[key] = nil end
        end
        local ok, err = pcall(function()
            checkSpots(session, st, positions)
            checkContacts(session, st, positions)
            checkFloor(session, st, positions)
        end)
        if not ok then LogError("[BJ arenas] watching a round failed : " .. tostring(err)) end
    end)
    tickPassive()
end

local function onUpdate()
    local ms = services_clockSync.nowMs()
    if M.lastTickMs and ms - M.lastTickMs < M.TICK_MS then return end
    M.lastTickMs = ms
    tick(ms / 1000)
end

local function onInit()
    communications_rx.addHandler("pluginArenaMeasured", onMeasured)
end

M.onInit = onInit
M.onUpdate = onUpdate
M.tick = tick
M.setFloor = setFloor
M.floorAt = floorAt

return M
