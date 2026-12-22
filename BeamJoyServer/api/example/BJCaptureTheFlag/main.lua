--[[
BJCaptureTheFlag : an example plugin for BeamJoy's plugin API, a game mode of its own (an arena
type). Meant to be read, then copied and changed.

Capture the flag, red against blue, in BeamJoy's Activities > Arenas :
- Each flag's spot has a ring and a tall beam in its team's color while the flag is home (an
  option, on by default).
- Drive into the enemy flag's spot : you carry their flag. Your car turns gold, a flag floats over
  it for everyone (this plugin's client mod, client/bjctf.zip), the enemy's GPS follows you and
  yours points home.
- Reach your own flag's spot with it : a capture, +1 for your team, the flag goes back. By default
  your own flag has to be home for that (an option).
- An enemy car touching the carrier, the carrier resetting, leaving or dropping out : the flag
  goes straight back home.
- First to the captures to win (an option, 3 by default), or the most captures when the time is
  up (10 minutes by default ; a tie is a draw).

Staff build arenas for it in BeamJoy's editor (Config > Arenas > Plugins) : red spawns, blue
spawns, and the two flag spots.

What it shows : BJ.arena (teams, places, options, defaults), BJ.onArena (Started, Reached,
Contact, Reset, PlayerLeft, TimeUp, Ended), arena.setColor / setScores / setText / end, gps.set
and gps.follow per player, markers.set / markers.clear for a session, hud.message to a session,
and a client mod fed with MP.TriggerClientEvent.

Install : `bj plugin install bj-capture-the-flag` in the server console, then restart the server.
The client mod goes to Resources/Client by itself.
]]

-- this file's own path : Resources/Server/BJCaptureTheFlag/main.lua
local here = debug.getinfo(1).source:gsub("^@", ""):gsub("\\", "/")
local folder = here:match("^(.*)/[^/]*$") or "."
local BJ = dofile((folder:match("^(.*)/[^/]+$") or "..") .. "/BeamJoyServer/api/BeamJoyAPI.lua")

local NAME = "BJCaptureTheFlag"
local TYPE = "ctf"
--- the carrier's paint
local GOLD = "#ffc400"
--- the client mod's event : who carries a flag, sent again every RESEND_S while anyone does, so a
--- player who joins mid-round sees them too
local CLIENT_EVENT = "BJCTF_Flags"
local RESEND_S = 5

local TEAMS = {
    { id = "red", label = "Red", color = "#e53935" },
    { id = "blue", label = "Blue", color = "#1e88e5" },
}
local ENEMY = { red = "blue", blue = "red" }
local LABEL = { red = "Red", blue = "Blue" }
local FLAG_PLACE = { red = "redFlag", blue = "blueFlag" }
--- how close counts as reaching a flag's spot, and so the size of its ring
local FLAG_RADIUS = 6

local function log(msg) print("[" .. NAME .. "] " .. msg) end

local function call(method, params)
    BJ.call(method, params, function(ok, err)
        if not ok then log(method .. " failed : " .. tostring(err and err.message)) end
    end)
end

---@class CtfRound
---@field players table<integer, {team: string, name: string}>
---@field home table<string, {x: number, y: number, z: number}> each team's flag spot
---@field carrier table<string, integer?> flag's team -> who carries it
---@field captures table<string, integer>
---@field toWin integer
---@field ownHome boolean your own flag has to be home to score
---@field markers boolean a ring and a beam on each flag's spot while the flag is home
---@field gps table<integer, string> what each player's GPS shows now
---@field over boolean

---@type table<string, CtfRound> sessionId -> its round
local rounds = {}

--- the flag that player carries, if any
---@param r CtfRound
---@param pid integer
---@return string? team of the flag
local function carrying(r, pid)
    for team, c in pairs(r.carrier) do
        if c == pid then return team end
    end
end

--- what the client mod draws : every carrier of every round
local function sendFlags(target)
    local list = {}
    for _, r in pairs(rounds) do
        if not r.over then
            for team, pid in pairs(r.carrier) do
                list[#list + 1] = { playerId = pid, team = team, color = TEAMS[team == "red" and 1 or 2].color }
            end
        end
    end
    table.sort(list, function(a, b) return a.playerId < b.playerId end)
    MP.TriggerClientEvent(target or -1, CLIENT_EVENT, Util.JsonEncode({ carriers = list, resendS = RESEND_S }))
    return #list
end

--- each player's GPS : a carrier goes home, a team whose flag is taken chases the carrier, anyone
--- else heads for the enemy flag. Only changes are sent
---@param sessionId string
local function refreshGps(sessionId)
    local r = rounds[sessionId]
    if not r or r.over then return end
    for pid, p in pairs(r.players) do
        local want, method, params
        local own = carrying(r, pid)
        local chaser = r.carrier[p.team]
        if own then
            local h = r.home[p.team]
            want, method, params = "home", "gps.set", { playerId = pid, pos = h }
        elseif chaser then
            want, method, params = "follow:" .. chaser, "gps.follow", { playerId = pid, target = chaser }
        else
            local h = r.home[ENEMY[p.team]]
            want, method, params = "flag", "gps.set", { playerId = pid, pos = h }
        end
        -- a route to a spot the arena doesn't have can't be drawn : skipped
        local drawable = method == "gps.follow" or params.pos ~= nil
        if r.gps[pid] ~= want and drawable then
            r.gps[pid] = want
            call(method, params)
        end
    end
end

local function pushScores(sessionId)
    local r = rounds[sessionId]
    call("arena.setScores", { sessionId = sessionId, teams = { red = r.captures.red, blue = r.captures.blue } })
    call("arena.setText", { sessionId = sessionId, text = string.format("First to %d", r.toWin) })
end

--- the ring and beam on a flag's spot : shown while the flag is home, gone while it's carried.
--- BeamJoy clears a round's markers by itself when the round ends
---@param sessionId string
---@param team string the flag's team
---@param home boolean
local function flagMarker(sessionId, team, home)
    local r = rounds[sessionId]
    if not r or not r.markers or not r.home[team] then return end
    if home then
        call("markers.set", { sessionId = sessionId, id = FLAG_PLACE[team], pos = r.home[team], beam = true,
            ring = { radius = FLAG_RADIUS, color = TEAMS[team == "red" and 1 or 2].color } })
    else
        call("markers.clear", { sessionId = sessionId, id = FLAG_PLACE[team] })
    end
end

local function say(sessionId, text, color)
    call("hud.message", { sessionId = sessionId, text = text, color = color, durationS = 4 })
end

--- the flag goes back to its spot
---@param sessionId string
---@param team string the flag's team
---@param why string? the message, nil for none
local function returnFlag(sessionId, team, why)
    local r = rounds[sessionId]
    local pid = r and r.carrier[team]
    if not pid then return end
    r.carrier[team] = nil
    if r.players[pid] then call("arena.setColor", { sessionId = sessionId, playerId = pid, clear = true }) end
    if why then say(sessionId, why, TEAMS[team == "red" and 1 or 2].color) end
    if not r.over then flagMarker(sessionId, team, true) end
    refreshGps(sessionId)
    sendFlags()
end

local function pickUp(sessionId, pid, team)
    local r = rounds[sessionId]
    r.carrier[team] = pid
    call("arena.setColor", { sessionId = sessionId, playerId = pid, color = GOLD })
    flagMarker(sessionId, team, false)
    say(sessionId, string.format("%s has the %s flag!", r.players[pid].name, LABEL[team]), GOLD)
    refreshGps(sessionId)
    sendFlags()
end

local function finish(sessionId, winner)
    local r = rounds[sessionId]
    r.over = true
    call("arena.end", { sessionId = sessionId, winners = winner and { winner } or nil })
    sendFlags()
end

local function capture(sessionId, pid, team)
    local r = rounds[sessionId]
    local flag = carrying(r, pid)
    r.carrier[flag] = nil
    r.captures[team] = r.captures[team] + 1
    call("arena.setColor", { sessionId = sessionId, playerId = pid, clear = true })
    say(sessionId, string.format("%s captured the %s flag! %s %d - %d", r.players[pid].name, LABEL[flag],
        LABEL[team], r.captures[team], r.captures[ENEMY[team]]), TEAMS[team == "red" and 1 or 2].color)
    pushScores(sessionId)
    if r.captures[team] >= r.toWin then return finish(sessionId, team) end
    flagMarker(sessionId, flag, true)
    refreshGps(sessionId)
    sendFlags()
end

-- ---------------------------------------------------------------------------------------------
-- the round

local function onStarted(d)
    local places = d.places or {}
    local function spot(team)
        local list = places[FLAG_PLACE[team]]
        return list and list[1] and list[1].pos
    end
    local opts = (d.options or {})
    local r = {
        players = {}, home = { red = spot("red"), blue = spot("blue") },
        carrier = {}, captures = { red = 0, blue = 0 }, gps = {},
        toWin = math.max(1, math.floor(tonumber(opts.capturesToWin) or 3)),
        ownHome = opts.ownFlagHome ~= false, markers = opts.flagMarkers ~= false, over = false,
    }
    for _, p in ipairs(d.players or {}) do
        if p.team == "red" or p.team == "blue" then r.players[p.id] = { team = p.team, name = p.name } end
    end
    rounds[d.sessionId] = r
    flagMarker(d.sessionId, "red", true)
    flagMarker(d.sessionId, "blue", true)
    pushScores(d.sessionId)
    refreshGps(d.sessionId)
end

local function onReached(d)
    local r = rounds[d.sessionId]
    local p = r and not r.over and r.players[d.playerId]
    if not p then return end
    local enemy = ENEMY[p.team]
    if d.place == FLAG_PLACE[enemy] then
        if not r.carrier[enemy] and not carrying(r, d.playerId) then pickUp(d.sessionId, d.playerId, enemy) end
    elseif d.place == FLAG_PLACE[p.team] and carrying(r, d.playerId) then
        if r.ownHome and r.carrier[p.team] then
            call("hud.message", { playerId = d.playerId, text = "Your own flag has to be home to score", durationS = 3 })
            return
        end
        capture(d.sessionId, d.playerId, p.team)
    end
end

local function onContact(d)
    local r = rounds[d.sessionId]
    if not r or r.over then return end
    for _, pair in ipairs({ { d.a, d.b }, { d.b, d.a } }) do
        local carrier, other = pair[1], pair[2]
        local flag = carrying(r, carrier)
        local o = r.players[other]
        -- tagged by a player of the flag's own team
        if flag and o and o.team == flag then
            returnFlag(d.sessionId, flag, string.format("%s stopped %s : the %s flag is home",
                o.name, r.players[carrier].name, LABEL[flag]))
        end
    end
end

local function onReset(d)
    local r = rounds[d.sessionId]
    local flag = r and not r.over and carrying(r, d.playerId)
    if flag then returnFlag(d.sessionId, flag, string.format("The %s flag is home (reset)", LABEL[flag])) end
end

local function onPlayerLeft(d)
    local r = rounds[d.sessionId]
    if not r then return end
    local flag = carrying(r, d.playerId)
    r.players[d.playerId] = nil
    r.gps[d.playerId] = nil
    if flag and not r.over then returnFlag(d.sessionId, flag, string.format("The %s flag is home", LABEL[flag])) end
end

local function onTimeUp(d)
    local r = rounds[d.sessionId]
    if not r or r.over then return end
    local red, blue = r.captures.red, r.captures.blue
    finish(d.sessionId, red > blue and "red" or blue > red and "blue" or nil)
end

local function onEnded(d)
    local r = rounds[d.sessionId]
    if not r then return end
    rounds[d.sessionId] = nil
    local ids = {}
    for pid in pairs(r.players) do ids[#ids + 1] = pid end
    table.sort(ids)
    if #ids > 0 then
        call("gps.follow", { players = ids, clear = true })
        call("gps.set", { players = ids, clear = true })
    end
    sendFlags()
end

-- the flags again every few seconds while anyone carries one
local sinceResend = 0
function BJCTF_onTick()
    sinceResend = sinceResend + 1
    if sinceResend < RESEND_S then return end
    sinceResend = 0
    for _, r in pairs(rounds) do
        if not r.over and next(r.carrier) then return sendFlags() end
    end
end

-- ---------------------------------------------------------------------------------------------

function onInit()
    BJ.init(NAME)
    BJ.arena({
        id = TYPE,
        name = "Capture the flag",
        description = "Red against blue : bring the enemy flag home.",
        teams = TEAMS,
        teamPick = true,
        places = {
            { id = "redSpawns", label = "Red spawns", kind = "spawns", team = "red" },
            { id = "blueSpawns", label = "Blue spawns", kind = "spawns", team = "blue" },
            { id = "redFlag", label = "Red flag", kind = "spots", team = "red", min = 1, max = 1, radius = FLAG_RADIUS },
            { id = "blueFlag", label = "Blue flag", kind = "spots", team = "blue", min = 1, max = 1, radius = FLAG_RADIUS },
        },
        options = {
            { id = "capturesToWin", type = "number", label = "Captures to win", default = 3, min = 1, max = 10 },
            { id = "ownFlagHome", type = "toggle", label = "Own flag must be home to score", default = true },
            { id = "flagMarkers", type = "toggle", label = "Flag markers", default = true,
                tooltip = "A ring and a tall beam on each flag's spot while it's home" },
        },
        contactDistance = 5,
        minPlayers = 2,
        defaults = { roundDuration = 10 },
    })
    BJ.onArena("Started", onStarted)
    BJ.onArena("Reached", onReached)
    BJ.onArena("Contact", onContact)
    BJ.onArena("Reset", onReset)
    BJ.onArena("PlayerLeft", onPlayerLeft)
    BJ.onArena("TimeUp", onTimeUp)
    BJ.onArena("Ended", onEnded)
    MP.RegisterEvent("BJCTF_Tick", "BJCTF_onTick")
    MP.CreateEventTimer("BJCTF_Tick", 1000)
end

-- for tests
return { rounds = rounds, onStarted = onStarted, onReached = onReached, onContact = onContact, onReset = onReset,
    onPlayerLeft = onPlayerLeft, onTimeUp = onTimeUp, onEnded = onEnded }
