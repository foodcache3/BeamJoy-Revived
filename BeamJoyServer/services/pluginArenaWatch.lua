--- Watches plugin arena rounds (services/pluginArenaGrid.lua) from the server's own copy of car
--- positions (MP.GetPositionRaw, never a player's word for it) and tells the plugin :
--- - ArenaReached : a car came into a spot's radius (again only once it has left it, past a margin)
--- - ArenaContact : two cars came within the type's contactDistance (again only once they have
---   been apart by that plus CONTACT_MARGIN)
--- - ArenaBelow : a car stayed under the round's floor (arena.setFloor) for the floor's forS
---   seconds in a row (again only once it has been back above). The floor can rise over time
--- Only players still playing are watched. Checked every TICK_MS.

local M = {
    dependencies = { "services_pluginArenaGrid", "services_vehicles", "services_clockSync" },

    TICK_MS = 250,
    SPOT_MARGIN = 1,
    CONTACT_MARGIN = 2,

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
        st = { inside = {}, contacts = {}, below = {} }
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
        for _, place in ipairs(session.places) do
            if place.kind == "spots" then
                for i, spot in ipairs(session.arena.places[place.id] or {}) do
                    local sx, sy, sz = xyz(spot.pos)
                    local radius = spot.radius or place.radius
                    local best = math.huge
                    for _, c in ipairs(cars) do best = math.min(best, dist(c[1], c[2], c[3], sx, sy, sz)) end
                    local ref = place.id .. "#" .. i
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

--- one check of every running round
---@param nowS number seconds
local function tick(nowS)
    M.now = nowS
    for sid in pairs(M.state) do
        local s = services_pluginArenaGrid.sessions[sid]
        if not s or s.state ~= "GAME" then M.state[sid] = nil end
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
            local raw = M.positionsOf(p.playerID)
            local cars = {}
            for _, r in ipairs(raw or {}) do
                local x, y, z = xyz(r.pos)
                if x then cars[#cars + 1] = { x, y, z } end
            end
            if #cars > 0 then positions[p.playerID] = cars end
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
end

local function onUpdate()
    local ms = services_clockSync.nowMs()
    if M.lastTickMs and ms - M.lastTickMs < M.TICK_MS then return end
    M.lastTickMs = ms
    tick(ms / 1000)
end

M.onUpdate = onUpdate
M.tick = tick
M.setFloor = setFloor
M.floorAt = floorAt

return M
