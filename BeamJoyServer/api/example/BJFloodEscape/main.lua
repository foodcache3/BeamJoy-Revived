--[[
BJFloodEscape : an example plugin for BeamJoy's plugin API, a game mode of its own (an arena type)
with no teams. Meant to be read, then copied and changed.

Escape the flood, in BeamJoy's Activities > Arenas :
- After a head start (15 s by default) the water rises from the arena's water start, 25 m over 4
  minutes by default (options). This plugin's client mod (client/bjflood.zip) moves the map's
  water for everyone on the server, and puts it back after.
- A car that stays under the water line for 5 seconds is out.
- Reach an escape point : you're safe, with your time. With the markers option on (the
  default), the round's players see a ring and a tall beam on each escape point (markers.set),
  gone for a player once they're out of the water.
- The round ends when nobody is still driving, or when the time is up (anyone still driving is
  out). Result : who escaped, fastest first, then the rest by how long they lasted.

Staff build arenas for it in BeamJoy's editor (Config > Arenas > Plugins) : spawns, escape points,
and the water start (its height is where the water starts).

What it shows : BJ.arena with no teams, arena.setFloor (a rising floor with a time under it before
it counts), arena.setStatus out / done with labels, arena.end with a full result, markers.set /
markers.clear, and a client mod kept in step with MP.TriggerClientEvent.

Install : `bj plugin install bj-flood-escape` in the server console, then restart the server.
The client mod goes to Resources/Client by itself.
]]

-- this file's own path : Resources/Server/BJFloodEscape/main.lua
local here = debug.getinfo(1).source:gsub("^@", ""):gsub("\\", "/")
local folder = here:match("^(.*)/[^/]*$") or "."
local BJ = dofile((folder:match("^(.*)/[^/]+$") or "..") .. "/BeamJoyServer/api/BeamJoyAPI.lua")

local NAME = "BJFloodEscape"
local TYPE = "flood"
--- seconds under the water line before a car is out
local DROWN_S = 5
--- the client mod's event : where the water is going, sent again every RESEND_S during a round
local CLIENT_EVENT = "BJFLOOD_Water"
local RESEND_S = 5

local function log(msg) print("[" .. NAME .. "] " .. msg) end

local MARKER_COLOR = "#73eb9e"

local function call(method, params)
    BJ.call(method, params, function(ok, err)
        if not ok then log(method .. " failed : " .. tostring(err and err.message)) end
    end)
end

--- 1:05
local function clock(s)
    s = math.max(0, math.floor(s + 0.5))
    return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

---@class FloodRound
---@field players table<integer, {name: string, status: string, at: integer?}> at : seconds into the round they escaped or went out
---@field order integer[] their ids
---@field z0 number the water's start
---@field z1 number its top
---@field headS integer
---@field riseS integer
---@field t integer seconds since the start
---@field startedSeq integer which round started last
---@field over boolean
---@field markers boolean whether the escape points are marked

---@type table<string, FloodRound>
local rounds = {}
local seq = 0

--- the water now, in that round
local function levelOf(r)
    local k = math.min(1, math.max(0, (r.t - r.headS) / math.max(1, r.riseS)))
    return r.z0 + (r.z1 - r.z0) * k
end

--- what the client mod moves the water to : the round that started last (the map's water is one
--- for everybody)
local function sendWater(target)
    local newest
    for _, r in pairs(rounds) do
        if not r.over and (not newest or r.startedSeq > newest.startedSeq) then newest = r end
    end
    local data
    if newest then
        data = { active = true, z0 = newest.z0, z1 = newest.z1, startsInS = newest.headS - newest.t,
            overS = newest.riseS, resendS = RESEND_S }
    else
        data = { active = false }
    end
    MP.TriggerClientEvent(target or -1, CLIENT_EVENT, Util.JsonEncode(data))
end

local function playingCount(r)
    local n = 0
    for _, p in pairs(r.players) do
        if p.status == "playing" then n = n + 1 end
    end
    return n
end

local function finish(sessionId)
    local r = rounds[sessionId]
    if not r or r.over then return end
    r.over = true
    local escaped, rest = {}, {}
    for _, id in ipairs(r.order) do
        local p = r.players[id]
        if p then
            if p.status == "done" then escaped[#escaped + 1] = id else rest[#rest + 1] = id end
        end
    end
    table.sort(escaped, function(a, b)
        if r.players[a].at ~= r.players[b].at then return r.players[a].at < r.players[b].at end
        return a < b
    end)
    table.sort(rest, function(a, b)
        local ta, tb = r.players[a].at or r.t, r.players[b].at or r.t
        if ta ~= tb then return ta > tb end
        return a < b
    end)
    local result = {}
    for _, id in ipairs(escaped) do
        result[#result + 1] = { playerId = id, place = #result + 1, label = "Escaped " .. clock(r.players[id].at) }
    end
    for _, id in ipairs(rest) do
        result[#result + 1] = { playerId = id, place = #result + 1, label = "Lasted " .. clock(r.players[id].at or r.t) }
    end
    call("arena.end", { sessionId = sessionId, result = result, winners = #escaped > 0 and escaped or nil })
    sendWater()
end

local function setStatus(sessionId, id, status, label)
    local r = rounds[sessionId]
    local p = r and r.players[id]
    if not p or p.status ~= "playing" then return end
    p.status = status
    p.at = r.t
    call("arena.setStatus", { sessionId = sessionId, playerId = id, status = status, label = label })
    -- out of the water either way : the escape markers go for them (BeamJoy takes the rest down
    -- itself when the round ends)
    if r.markers then call("markers.clear", { playerId = id }) end
    if playingCount(r) == 0 then finish(sessionId) end
end

local function hudText(r)
    if r.t < r.headS then return string.format("Water rises in %ds", r.headS - r.t) end
    return string.format("Water +%d m", math.floor(levelOf(r) - r.z0 + 0.5))
end

-- ---------------------------------------------------------------------------------------------
-- the round

local function onStarted(d)
    local places = d.places or {}
    local start = places.waterStart and places.waterStart[1] and places.waterStart[1].pos
    if not start then
        log("arena " .. tostring(d.arena and d.arena.name) .. " has no water start")
        return
    end
    local opts = d.options or {}
    seq = seq + 1
    local r = {
        players = {}, order = {}, t = 0, startedSeq = seq, over = false,
        z0 = start.z,
        z1 = start.z + math.max(1, tonumber(opts.rise) or 25),
        headS = math.max(0, math.floor(tonumber(opts.headStart) or 15)),
        riseS = math.max(1, math.floor((tonumber(opts.riseMinutes) or 4) * 60)),
    }
    for _, p in ipairs(d.players or {}) do
        r.players[p.id] = { name = p.name, status = "playing" }
        r.order[#r.order + 1] = p.id
    end
    rounds[d.sessionId] = r
    -- a ring and a beam on each escape point, for the round's players
    r.markers = opts.markers ~= false
    if r.markers then
        for i, e in ipairs(places.escapes or {}) do
            call("markers.set", { id = "escape" .. i, sessionId = d.sessionId, pos = e.pos, beam = true,
                ring = { radius = tonumber(e.radius) or 8, color = MARKER_COLOR } })
        end
    end
    -- the water stays at its start during the head start, then rises
    if r.headS > 0 then
        call("arena.setFloor", { sessionId = d.sessionId, z = r.z0, forS = DROWN_S })
    else
        call("arena.setFloor", { sessionId = d.sessionId, z = r.z0, toZ = r.z1, overS = r.riseS, forS = DROWN_S })
    end
    call("arena.setText", { sessionId = d.sessionId, text = hudText(r) })
    sendWater()
end

--- one second of every round
local function tickRound(sessionId, r)
    r.t = r.t + 1
    if r.t == r.headS then
        call("arena.setFloor", { sessionId = sessionId, z = r.z0, toZ = r.z1, overS = r.riseS, forS = DROWN_S })
    end
    call("arena.setText", { sessionId = sessionId, text = hudText(r) })
end

local function onBelow(d)
    setStatus(d.sessionId, d.playerId, "out", "Drowned")
end

local function onReached(d)
    if d.place ~= "escapes" then return end
    local r = rounds[d.sessionId]
    if not r then return end
    setStatus(d.sessionId, d.playerId, "done", "Escaped " .. clock(r.t))
end

local function onPlayerLeft(d)
    local r = rounds[d.sessionId]
    if not r then return end
    r.players[d.playerId] = nil
    for i, id in ipairs(r.order) do
        if id == d.playerId then table.remove(r.order, i) break end
    end
    if not r.over and playingCount(r) == 0 then finish(d.sessionId) end
end

local function onTimeUp(d)
    local r = rounds[d.sessionId]
    if not r or r.over then return end
    -- still driving when the time is up : out, but not finishing the round one by one
    for _, id in ipairs(r.order) do
        local p = r.players[id]
        if p and p.status == "playing" then
            p.status = "out"
            p.at = r.t
            call("arena.setStatus", { sessionId = d.sessionId, playerId = id, status = "out", label = "Time up" })
        end
    end
    finish(d.sessionId)
end

local function onEnded(d)
    if not rounds[d.sessionId] then return end
    rounds[d.sessionId] = nil
    sendWater()
end

local function tick()
    for sessionId, r in pairs(rounds) do
        if not r.over then tickRound(sessionId, r) end
    end
end

local sinceResend = 0
function BJFLOOD_onTick()
    tick()
    sinceResend = sinceResend + 1
    if sinceResend < RESEND_S then return end
    sinceResend = 0
    if next(rounds) then sendWater() end
end

-- ---------------------------------------------------------------------------------------------

function onInit()
    BJ.init(NAME)
    BJ.arena({
        id = TYPE,
        name = "Escape the flood",
        description = "The water is rising : reach an escape point before it gets you.",
        places = {
            { id = "spawns", label = "Spawns", kind = "spawns" },
            { id = "escapes", label = "Escape points", kind = "spots", min = 1, radius = 8 },
            { id = "waterStart", label = "Water start", kind = "spots", min = 1, max = 1, radius = 3 },
        },
        options = {
            { id = "rise", type = "number", label = "Water rise (m)", default = 25, min = 1, max = 200 },
            { id = "riseMinutes", type = "number", label = "Rise time (minutes)", default = 4, min = 1, max = 30 },
            { id = "headStart", type = "number", label = "Head start (s)", default = 15, min = 0, max = 120 },
            { id = "markers", type = "toggle", label = "Escape markers", default = true,
                tooltip = "A ring and a tall beam on each escape point" },
        },
        minPlayers = 1,
        defaults = { roundDuration = 6 },
    })
    BJ.onArena("Started", onStarted)
    BJ.onArena("Below", onBelow)
    BJ.onArena("Reached", onReached)
    BJ.onArena("PlayerLeft", onPlayerLeft)
    BJ.onArena("TimeUp", onTimeUp)
    BJ.onArena("Ended", onEnded)
    MP.RegisterEvent("BJFLOOD_Tick", "BJFLOOD_onTick")
    MP.CreateEventTimer("BJFLOOD_Tick", 1000)
end

-- for tests
return { rounds = rounds, onStarted = onStarted, onBelow = onBelow, onReached = onReached,
    onPlayerLeft = onPlayerLeft, onTimeUp = onTimeUp, onEnded = onEnded, tick = tick, levelOf = levelOf }
