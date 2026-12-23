--[[
BJStuntSpots : an example plugin for BeamJoy's plugin API, always-on speed traps and jumps. Meant to
be read, then copied and changed.

- Staff place speed traps and jumps in BeamJoy's editor (Config > Arenas > Plugins), with props if
  they like (a ramp), and enable the arena. There is no lobby and no round : anyone driving
  through takes part, unless they're in a race or another activity.
- Through a speed trap : your top speed inside it. Over a jump : how far you flew. Each is shown on
  your own HUD, with the best of the day at that spot ; a new best is told to everyone driving around.
- A ring marks every spot (markers.set).

What it shows : BJ.arena with passive = "only", places with measure = true, the Passive, Measured
and Ended events, hud.message to one player or to an always-on arena's players, and markers.set
that players joining later see too.

Install : copy this folder to Resources/Server, then restart the server.
]]

-- this file's own path : Resources/Server/BJStuntSpots/main.lua
local here = debug.getinfo(1).source:gsub("^@", ""):gsub("\\", "/")
local folder = here:match("^(.*)/[^/]*$") or "."
local BJ = dofile((folder:match("^(.*)/[^/]+$") or "..") .. "/BeamJoyServer/api/BeamJoyAPI.lua")

local NAME = "BJStuntSpots"
--- a jump shorter than this (metres) isn't one
local MIN_JUMP_M = 3

local KINDS = {
    traps = { color = "#ffb300", value = function(d) return d.kmh end, text = "%.0f km/h" },
    jumps = { color = "#29b6f6", value = function(d)
        local m = d.air and d.air.distance
        return m and m >= MIN_JUMP_M and m or nil
    end, text = "%.1f m" },
}

---@type table<string, table<string, {value: number, name: string}>> arena session -> "place#index" -> its best
local best = {}

local function call(method, params)
    BJ.call(method, params, function(ok, err)
        if not ok then print("[" .. NAME .. "] " .. method .. " failed : " .. tostring(err and err.message)) end
    end)
end

--- an arena came on, or was edited : its rings, and a clean slate (the spots may have moved)
local function onPassive(d)
    best[d.sessionId] = {}
    call("markers.clear", { sessionId = d.sessionId })
    for place, list in pairs(d.places or {}) do
        local kind = KINDS[place]
        for i, p in ipairs(kind and list or {}) do
            call("markers.set", { id = string.format("%s-%d-%d", place, d.arena.id, i), sessionId = d.sessionId,
                pos = p.pos, ring = { radius = p.radius, color = kind.color } })
        end
    end
end

local function onMeasured(d)
    local kind = KINDS[d.place]
    local value = kind and kind.value(d)
    if not value then return end
    best[d.sessionId] = best[d.sessionId] or {}
    local spot = d.place .. "#" .. d.index
    local was = best[d.sessionId][spot]
    local text = kind.text:format(value)
    if not was or value > was.value then
        local name = MP.GetPlayerName(d.playerId) or "?"
        best[d.sessionId][spot] = { value = value, name = name }
        call("hud.message", { sessionId = d.sessionId, color = kind.color,
            text = string.format("%s : %s, the best at %s", name, text, d.arena.name) })
    else
        call("hud.message", { playerId = d.playerId,
            text = string.format("%s (best : %s by %s)", text, kind.text:format(was.value), was.name) })
    end
end

local function onEnded(d)
    best[d.sessionId] = nil
end

function onInit()
    BJ.init(NAME)
    BJ.onArena("Passive", onPassive)
    BJ.onArena("Measured", onMeasured)
    BJ.onArena("Ended", onEnded)
    BJ.arena({
        id = "stunts",
        name = "Stunt spots",
        description = "Speed traps and jumps around the map : just drive through them.",
        passive = "only",
        places = {
            { id = "traps", label = "Speed traps", kind = "spots", measure = true, radius = 10 },
            { id = "jumps", label = "Jumps", kind = "spots", measure = true, radius = 10 },
        },
    })
end

-- for tests
return { onPassive = onPassive, onMeasured = onMeasured, onEnded = onEnded, best = best }
