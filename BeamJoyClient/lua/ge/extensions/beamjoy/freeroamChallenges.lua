--- The game's own freeroam challenges on the server's leaderboards (direct request) : drift spots
--- and drag strips. The game runs both on this game only ; this reports each finished one to the
--- server (services/freeroamChallenges.lua), which keeps everyone's best per spot / strip, and
--- feeds the Leaderboards window's Drift and Drag sections (the spots and strips of this map, from
--- the game's own data, plus the server's boards).
---
--- Drift : the game says a spot started (only its line, "<spot id> - lineOne") and, later, that it
--- was completed with a score ; the spot is remembered in between.
--- Drag : when this game's own car crosses the end of a strip (dragRaceEndLineReached) every timer
--- of the run is set ; the strip's main timer (the 1/4 mile, unless the strip times something
--- else) is what the board ranks by, lowest first. Disqualified runs (a jump start, leaving the
--- lane...) don't count.
---
--- Both are off in the game outside career unless its "Drift in freeroam" / "Drag racing in
--- freeroam" settings are on : the window offers to turn them on.
---
--- Their UI (direct report : the game's drift spots showed nothing any more) : since BeamNG 0.40
--- the game draws drift and drag scores, tasks and flash messages inside two container apps of the
--- UI layout (topLeftApps, topCenterApps). The game's freeroam layout has them, BeamMP's multiplayer
--- layout doesn't, so the UI had nowhere to show. When the game shows one of its gameplay apps and
--- the current layout lacks the containers, they're added to it once (where the freeroam layout has
--- them) ; they mount with the apps already showing.

local M = {
    dependencies = {},

    KINDS = { "drift", "drag" },
    --- the game's drag strips are off for now (setDragOff)
    dragBlocked = false,
    SETTINGS = { drift = "enableDriftInFreeroam", drag = "enableDragRaceInFreeroam" },

    --- the drift spot being driven, from onDriftSpotStarted until it ends
    ---@type string?
    driftSpot = nil,
    --- spot / strip id -> its name, for the result toasts
    ---@type table<string, string>
    names = {},
}

---@param key string?
---@param fallback string?
---@return string
local function gameText(key, fallback)
    if type(key) ~= "string" or key == "" then return fallback or "?" end
    -- a plain name ("Alder Main Strip") is shown as it is ; only a translation key
    -- ("levels.west_coast_usa.driftSpots.garage.name") goes through the game's translations, the
    -- fallback standing in when it has none
    if key:find("%s") or not key:find("^[%w_]+%.[%w_.]+$") then return key end
    if type(_tr) == "function" then
        local ok, res = pcall(_tr, key)
        if ok and type(res) == "string" and res ~= "" and res ~= key then return res end
    end
    return fallback or key
end

local function enabled(kind)
    return settings.getValue(M.SETTINGS[kind]) == true
end

-- THIS MAP'S SPOTS AND STRIPS -------------------------------------------------------------------

---@return table[] {id, name, preview, targets = {bronze, silver, gold}}
local function driftSpots()
    if not extensions.gameplay_drift_saveLoad then pcall(extensions.load, "gameplay_drift_saveLoad") end
    local saveLoad = extensions.gameplay_drift_saveLoad
    local ok, spots = pcall(function() return saveLoad.loadAndSanitizeDriftFreeroamSpotsCurrMap() end)
    local list = {}
    for _, spot in ipairs(ok and spots or {}) do
        if spot.id then
            local info = spot.info or {}
            local targets = {}
            for _, o in ipairs(info.objectives or {}) do
                if type(o.id) == "string" and tonumber(o.score) then targets[o.id] = tonumber(o.score) end
            end
            local name = gameText(info.name, tostring(spot.id):match("[^/]+$") or spot.id)
            M.names[spot.id] = name
            list[#list + 1] = { id = spot.id, name = name, preview = info.preview, targets = targets }
        end
    end
    -- BeamJoy's own drift zones (beamjoy/driftZones.lua)
    for _, z in ipairs(beamjoy_driftZones and beamjoy_driftZones.list() or {}) do
        M.names[z.id] = z.name
        list[#list + 1] = z
    end
    table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
    return list
end

--- the id a strip goes by : the same table (copied) is the drag run's data, so it matches
---@param d table
---@return string?
local function stripId(d)
    local id = d.id or d._fnWithoutExt or (d.strip and d.strip.id)
    return id ~= nil and tostring(id) or nil
end

---@param d table
---@return string
local function stripName(d, id)
    local name = (d.stripInfo and d.stripInfo.stripName) or (d.strip and d.strip.name) or d.name
    return gameText(name, id)
end

--- the strip's main timer and the speed trap at the same distance
---@param d table
---@return table? main, table? trap
local function stripTimers(d)
    local timers = d.timers or (gameplay_drag_saveSystem and gameplay_drag_saveSystem.DEFAULT_TIMERS) or {}
    local mainId = d.importantTimerId or "time_1_4"
    local main, trap
    for _, t in ipairs(timers) do
        if t.id == mainId then main = t end
    end
    if main then
        for _, t in ipairs(timers) do
            if t.type == "velocity" and t.distance == main.distance then trap = t end
        end
    end
    return main, trap
end

---@return table[] {id, name, lanes, timer}
local function dragStrips()
    local core = extensions.gameplay_drag_core
    local ok, all = pcall(function() return core.getDragDataForLevel(getCurrentLevelIdentifier()) end)
    local list, seen = {}, {}
    for _, d in pairs(ok and all or {}) do
        local id = type(d) == "table" and stripId(d)
        if id and not seen[id] then
            seen[id] = true
            local main = stripTimers(d)
            local name = stripName(d, id)
            M.names[id] = name
            list[#list + 1] = {
                id = id,
                name = name,
                lanes = d.strip and d.strip.lanes and #d.strip.lanes or nil,
                timer = main and (main.label or main.shortLabel) or nil,
            }
        end
    end
    -- BeamJoy's own strips (beamjoy/dragStrips.lua)
    for _, s in ipairs(beamjoy_dragStrips and beamjoy_dragStrips.list() or {}) do
        M.names[s.id] = s.name
        list[#list + 1] = s
    end
    table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
    return list
end

local function pushSpots(kind)
    if kind ~= "drift" and kind ~= "drag" then return end
    beamjoy_communications_ui.send("BJChallengeSpots", {
        kind = kind,
        enabled = enabled(kind),
        -- trap speeds in the game's own units
        imperial = settings.getValue("uiUnitLength") == "imperial",
        spots = kind == "drift" and driftSpots() or dragStrips(),
    })
    beamjoy_communications.send("challengeSummaryRequest", kind)
end

-- RESULTS ---------------------------------------------------------------------------------------

---@return string?
local function ownCarLabel()
    local own = beamjoy_vehicles.getCurrentOwn()
    return own and beamjoy_vehicles.getModelLabel(own.jbeam) or nil
end

---@param data {lineId: string?}
local function onDriftSpotStarted(data)
    local lineId = data and data.lineId
    M.driftSpot = type(lineId) == "string" and lineId:match("^(.-) %- line%w+$") or nil
end

---@param data {score: number?}
local function onDriftSpotCompleted(data)
    local spot = M.driftSpot
    M.driftSpot = nil
    local score = data and tonumber(data.score)
    if not spot or not score or score <= 0 then return end
    beamjoy_communications.send("challengeResult", "drift", spot,
        { score = math.floor(score), vehicle = ownCarLabel() })
end

local function onDriftSpotEnded()
    M.driftSpot = nil
end

--- a finished drag run to the server : the game's own strips (dragRaceEndLineReached below) and
--- BeamJoy's own (beamjoy/dragStrips.lua)
---@param data table the strip's drag data
---@param racer table
local function submitDrag(data, racer)
    if not racer or racer.isDisqualified or racer.isDesqualified then return end
    local id = stripId(data)
    local main, trap = stripTimers(data)
    local timers = racer.timers or {}
    local function value(timerId)
        local t = timerId and timers[timerId]
        return t and t.isSet and tonumber(t.value) or nil
    end
    local et = main and value(main.id)
    if not id or not et or et <= 0 then return end
    local reaction
    if racer.bjStrip then
        reaction = value("reactionTime")
    elseif gameplay_drag_times and gameplay_drag_times.getReactionTimerValue then
        local ok, rt = pcall(gameplay_drag_times.getReactionTimerValue, racer)
        reaction = ok and tonumber(rt) or nil
    end
    M.names[id] = M.names[id] or stripName(data, id)
    -- every mark set, for the next run's mark-by-mark comparison (beamjoy/dragRun.lua)
    local splits = {}
    for timerId, t in pairs(timers) do
        if type(t) == "table" and t.isSet and (t.type == "distanceTimer" or t.type == "velocity") then
            splits[timerId] = tonumber(t.value)
        end
    end
    beamjoy_communications.send("challengeResult", "drag", id, {
        et = et,
        reaction = reaction,
        sixty = value("time_60"),
        trap = trap and value(trap.id) or nil,
        timer = main.label or main.shortLabel,
        dial = timers.dial and tonumber(timers.dial.value) or nil,
        splits = splits,
        vehicle = ownCarLabel(),
    })
end

---@param vehId integer
local function dragRaceEndLineReached(vehId)
    local own = beamjoy_vehicles.getCurrentOwn()
    if not own or own.vid ~= vehId then return end
    local core = extensions.gameplay_drag_core
    local data = core and core.getData and core.getData()
    local racer = data and data.racers and data.racers[vehId]
    if racer then submitDrag(data, racer) end
end

--- the server kept (or didn't keep) a result : say so when it's worth saying
---@param r table
local function onResultSaved(r)
    if type(r) ~= "table" then return end
    local name = M.names[r.spot] or r.spot
    if r.saved == false then
        if r.reason == "guest" then
            toast.warn(beamjoy_lang.translate("beamjoy.challenges.toast.guest"), nil, 8)
        end
    elseif r.record then
        toast.success(string.var(beamjoy_lang.translate("beamjoy.challenges.toast.record"), { spot = name }), nil, 6)
    elseif r.best then
        toast.info(string.var(beamjoy_lang.translate("beamjoy.challenges.toast.best"),
            { spot = name, rank = r.rank or "?", players = r.players or "?" }), nil, 6)
    end
    beamjoy_communications_ui.send("BJChallengeChanged", { kind = r.kind, spot = r.spot })
    if beamjoy_dragRun and r.kind == "drag" then beamjoy_dragRun.onResultSaved(r) end
end

-- WIRING ----------------------------------------------------------------------------------------

-- the containers as the game's own freeroam layout places them (settings/ui_apps/originalLayouts)
local GAMEPLAY_CONTAINERS = {
    { appName = "topLeftApps", placement = { bottom = "", height = "600px", left = "0px", position = "absolute",
        right = "", top = "0px", width = "380px" } },
    { appName = "topCenterApps", placement = { bottom = "", height = "350px", left = 0, margin = "auto",
        position = "absolute", right = 0, top = "100px", width = "700px" } },
}
-- what the game shows in topLeft everywhere (its messages and tasks) : not a gameplay app
local TOP_LEFT_DEFAULTS = { messages = true, tasks = true }
local CONTAINER_CHECK_MS = 1000
local containerCheckAt = 0
-- the layouts already seen to (once each : addApp reads every layout from disk)
local containersTried = {}
-- the layout changed since the last look at it. The game's getCurrentLayout parses its original
-- layouts from disk on every call (all of them for BeamMP's layout, which has no original : 100 ms),
-- so it's only called again after a change, never every second
local layoutChanged = true
---@type table<string, table<string, function>>
local baseFunctions = {}

---@return boolean the game shows a gameplay app (drift, drag, a flash message...) in its containers
local function gameplayAppShown()
    local containers = extensions.ui_appContainers
    if not containers or not containers.getVisibleApps then return false end
    for _, app in ipairs(containers.getVisibleApps("topCenter") or {}) do
        if app then return true end
    end
    for _, app in ipairs(containers.getVisibleApps("topLeft") or {}) do
        if not TOP_LEFT_DEFAULTS[app] then return true end
    end
    return false
end

--- the current layout gets the game's gameplay containers it lacks
local function ensureGameplayContainers()
    -- before the lookup : one that gives nothing usable isn't tried again every second either
    layoutChanged = false
    local layouts = extensions.ui_appLayouts
    local layout = layouts and layouts.getCurrentLayout and layouts.getCurrentLayout()
    if type(layout) ~= "table" or type(layout.filename) ~= "string" or type(layout.apps) ~= "table" then return end
    if containersTried[layout.filename] then return end
    containersTried[layout.filename] = true
    local added = {}
    for _, c in ipairs(GAMEPLAY_CONTAINERS) do
        local has = false
        for _, app in ipairs(layout.apps) do
            if app.appName == c.appName then has = true end
        end
        if not has and layouts.addApp(layout.filename, c.appName, deepcopy(c.placement)) then
            added[#added + 1] = c.appName
            -- the layout table Lua holds too (addApp writes the file)
            table.insert(layout.apps, { appName = c.appName, placement = deepcopy(c.placement) })
        end
    end
    if #added > 0 then
        LogInfo(string.format("[BJ] the game's gameplay UI added to the %s layout : %s", tostring(layout.type),
            table.concat(added, ", ")))
        if extensions.ui_apps and extensions.ui_apps.notifyLayoutsChanged then extensions.ui_apps.notifyLayoutsChanged() end
    end
end

local function onUpdate()
    local now = GetCurrentTimeMillis()
    if now < containerCheckAt then return end
    containerCheckAt = now + CONTAINER_CHECK_MS
    if layoutChanged and gameplayAppShown() then ensureGameplayContainers() end
end

--- the game calls this one on every layout change (another layout, an edit, a file)
local function watchLayoutChanges()
    local apps = extensions.ui_apps
    local notify = apps and apps.notifyLayoutsChanged
    if not notify then return end
    baseFunctions.ui_apps = { notifyLayoutsChanged = notify }
    apps.notifyLayoutsChanged = function(...)
        layoutChanged = true
        return notify(...)
    end
end

-- THE GAME'S OWN SPOTS AND STRIPS, OFF WHILE BUSY ------------------------------------------------

local driftOff = false

--- drift : the game's own switch for its multiplayer modes, which also ends a run going on. One being
--- scored is left to finish first (its scoring job still reads it).
---@param off boolean
local function setDriftOff(off)
    if off == driftOff or not extensions.isExtensionLoaded("gameplay_drift_freeroam_driftSpots") then return end
    local spots = extensions.gameplay_drift_freeroam_driftSpots
    if off then
        if spots.getIsInTheConcludingPhase() then return end
        spots.onMultiplayerGamemodeStarted()
    else
        spots.onMultiplayerGamemodeStopped()
    end
    driftOff = off
end

--- drag : the strips' start triggers are left out of the game's markers (bigmap.lua's getRawPOIs
--- reads dragBlocked), and a car already in a lane is taken off the strip
---@param off boolean
local function setDragOff(off)
    if off ~= (M.dragBlocked == true) then
        M.dragBlocked = off
        if extensions.gameplay_rawPois then extensions.gameplay_rawPois.clear() end
    end
    local core = off and extensions.isExtensionLoaded("gameplay_drag_core") and extensions.gameplay_drag_core
    if core and core.getData() and core.getGameplayContext() == "freeroam" then
        -- as the game does when the car leaves the strip
        core.clear({ hooks = true, transitionLock = true, localRace = true, extensions = true, data = true,
            context = true, ui = true, treeLightStaging = true })
    end
end

local function onSlowUpdate()
    local busy = navigation.busyFor("game")
    setDriftOff(busy and settings.getValue(M.SETTINGS.drift) == true)
    setDragOff(busy and settings.getValue(M.SETTINGS.drag) == true)
end

local function onExtensionUnloaded()
    setDriftOff(false)
    setDragOff(false)
    RollBackNGFunctionsWrappers(baseFunctions)
    baseFunctions = {}
end

local function onInit()
    watchLayoutChanges()
    beamjoy_communications_ui.addHandler("BJChallengeSpotsRequest", pushSpots)
    beamjoy_communications_ui.addHandler("BJChallengeBoardRequest", function(kind, spot)
        beamjoy_communications.send("challengeBoardRequest", kind, spot)
    end)
    -- the window's "Turn on" : the game's own setting, the same one as in its options
    beamjoy_communications_ui.addHandler("BJChallengeEnable", function(kind)
        if not M.SETTINGS[kind] then return end
        settings.setValue(M.SETTINGS[kind], true)
        if extensions.gameplay_rawPois then extensions.gameplay_rawPois.clear() end -- their markers
        pushSpots(kind)
    end)
    beamjoy_communications.addHandler("challengeSummary", function(data)
        beamjoy_communications_ui.send("BJChallengeSummary", data or {})
    end)
    beamjoy_communications.addHandler("challengeBoard", function(data)
        beamjoy_communications_ui.send("BJChallengeBoard", data or {})
        if beamjoy_dragRun and data and data.kind == "drag" then beamjoy_dragRun.onBoard(data) end
    end)
    beamjoy_communications.addHandler("challengeResultSaved", onResultSaved)
end

M.onInit = onInit
M.onExtensionUnloaded = onExtensionUnloaded
M.onUpdate = onUpdate
M.onSlowUpdate = onSlowUpdate
M.onDriftSpotStarted = onDriftSpotStarted
M.onDriftSpotCompleted = onDriftSpotCompleted
M.onDriftSpotFailed = onDriftSpotEnded
M.onDriftSpotForcedEnd = onDriftSpotEnded
M.dragRaceEndLineReached = dragRaceEndLineReached
M.submitDrag = submitDrag
M.pushSpots = pushSpots
-- shared with beamjoy/dragRun.lua
M.gameText = gameText
M.stripId = stripId
M.stripName = stripName
M.stripTimers = stripTimers
M.ownCarLabel = ownCarLabel

return M
