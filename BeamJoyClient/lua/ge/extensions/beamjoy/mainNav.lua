--- Controller support for the redesigned main window (windows/main : the edge rail, its panels and
--- the full window).
---
--- BJS's "Focus notification" control (core/input/actions/beamjoy.json bjFocusNotification ; RB + X,
--- Shift + J by default) walks a short focus order, notifications first :
---   * nothing focused       -> a notification if there is one (the convoy invite, then the
---                              notification stack : lobby invites and new lobbies), otherwise
---                              the main window
---   * notification focused  -> the main window
---   * main window focused   -> a notification that turned up meanwhile, otherwise let go
--- While the main window is focused it borrows the pad's menu buttons (beamjoy/uiNav.lua, plus
--- LB / RB for the full window's tabs) and the Angular side (windows/main/app.js) moves through
--- the rail and panels. It lands on Happening now, or on your convoy (Activities > Jobs) while
--- you're in one. B on the rail, or the control again, lets go, which closes the panel (and the
--- rail too if it was hidden before).
--- Waiting in a race / hunter / infected / derby lobby, the control goes to that lobby first,
--- before notifications, with the cursor on I'm ready : readying up is the control, then A.
---
--- Other features bring the main window up themselves : a depot prompt's "All depots" (focusOn),
--- and arriving at your convoy's depot (autoFocus, which lets go again when you drive off, and
--- doesn't grab again after you let go yourself until you've left and come back).

local M = {
    dependencies = { "beamjoy_uiNav", "beamjoy_communications_ui" },
    OWNER = "mainWindow",
    focused = false,
    -- the rail was hidden and got opened for the pad
    openedRail = false,
    --- autoFocus keys currently holding the pad, and those the player let go of
    ---@type table<string, true>
    autoHeld = {},
    ---@type table<string, true>
    autoDismissed = {},
    --- which run HUD currently borrows the pad for its own action buttons (a HUDS key), or nil
    ---@type string?
    hudFocused = nil,
}

---@return boolean racing (or watching a race) : the Focus control goes to the race HUD
local function racing()
    local r = beamjoy_raceRunner
    local s = r and (r.session or r.spectatingSession)
    return s ~= nil and s.state == "RACE"
end

--- Every overlay the Focus control can hand the pad to, in priority order. Two kinds:
---   * the vote overlays (windows/mapVote, windows/kickVote) - always visible, but their Vote /
---     Cancel buttons were mouse-only until now. First in the order because a vote runs on a
---     timer : it's the thing you most likely want to answer right now, even mid-race.
---   * the run HUDs, whose action buttons stay HIDDEN until focused. The race HUD always worked
---     that way ; per direct request the bus and delivery HUDs now match it instead of showing
---     theirs permanently.
--- `key` doubles as the beamjoy_uiNav owner name and the Angular side's event prefix.
local HUDS = {
    {
        key = "mapVote",
        event = "BJMapVoteFocus",
        active = function()
            return beamjoy_mapVote ~= nil and beamjoy_mapVote.data ~= nil
                and beamjoy_mapVote.data.active == true
        end,
    },
    {
        key = "kickVote",
        event = "BJKickVoteFocus",
        active = function()
            return beamjoy_kickVote ~= nil and beamjoy_kickVote.data ~= nil
                and beamjoy_kickVote.data.active == true
        end,
    },
    -- the d-pad only (held right picks, held left closes) : the face buttons stay the car's
    { key = "raceHud", event = "BJRaceHudFocus", active = racing, dpadOnly = true },
    {
        key = "busHud",
        event = "BJBusHudFocus",
        active = function() return beamjoy_busRun ~= nil and beamjoy_busRun.run ~= nil end,
    },
    {
        key = "deliveryHud",
        event = "BJDeliveryHudFocus",
        active = function() return beamjoy_delivery ~= nil and beamjoy_delivery.job ~= nil end,
    },
    -- the drag strip overlay once a run is over : its Open timeslip button (direct report : the
    -- Focus control couldn't reach it). Not while the timeslip is open, it has the pad then
    {
        key = "dragHud",
        event = "BJDragHudFocus",
        active = function()
            local d = beamjoy_dragRun
            return d ~= nil and d.run ~= nil and d.run.finished == true and not d.run.dq
                and d.slip ~= nil and not d.timeslipOpen
        end,
    },
}

---@return table? the HUD the Focus control should hand the pad to right now
local function activeHud()
    for _, hud in ipairs(HUDS) do
        if hud.active() then return hud end
    end
    return nil
end

---@param key string?
---@return table?
local function hudByKey(key)
    if not key then return nil end
    for _, hud in ipairs(HUDS) do
        if hud.key == key then return hud end
    end
    return nil
end

--- @param hud table? one of HUDS, or nil to let go of whichever holds the pad
local function setHudFocus(hud)
    local key = hud and hud.key or nil
    if key == M.hudFocused then return end
    local previous = hudByKey(M.hudFocused)
    if previous then
        beamjoy_uiNav.release(previous.key)
        beamjoy_communications_ui.send(previous.event, { active = false })
    end
    M.hudFocused = key
    if hud then
        beamjoy_uiNav.acquire(hud.key, nil, hud.dpadOnly and beamjoy_uiNav.DPAD_ACTIONS or nil)
        beamjoy_communications_ui.send(hud.event, { active = true })
    end
end

--- the lobby you're waiting in (a race grid, a hunter / infected / derby lobby) : its Activities
--- section, or nil. Readying up is the one thing to do there, so the Focus control goes straight
--- to it, the cursor on I'm ready (direct request : it took scrolling down to the button)
---@return string? section
local function lobbySection()
    local function inState(runner, state)
        return runner ~= nil and runner.session ~= nil and runner.session.state == state
    end
    if inState(beamjoy_raceRunner, "GRID") then return "races" end
    -- a race joined while it was already under way (a phase's lateJoin) : its lobby is where their
    -- "ready up to start" is, so focusing lands there just as it does on a GRID lobby
    if beamjoy_raceRunner and beamjoy_raceRunner.session then
        local own = beamjoy_raceRunner.getSelfParticipant()
        if own and own.lateJoining then return "races" end
    end
    if inState(beamjoy_hunterRunner, "LOBBY") then return "hunter" end
    if inState(beamjoy_infectedRunner, "LOBBY") then return "infected" end
    if inState(beamjoy_derbyRunner, "LOBBY") then return "derby" end
    if inState(beamjoy_pluginArenaRunner, "LOBBY") then return "arenas" end
    return nil
end

--- where focusing lands when nothing asked for a place
---@return string panel, string? section
local function defaultTarget()
    if beamjoy_delivery and (beamjoy_delivery.lobby or beamjoy_delivery.job) then return "play", "jobs" end
    return "now", nil
end

---@param focused boolean
---@param panel string? rail panel to open (default : see defaultTarget)
---@param section string? Activities section, with panel "play"
---@param cursor "rail"|nil where the pad's cursor starts : the rail's button for that panel, or
---(default) inside the panel
local function setFocused(focused, panel, section, cursor)
    focused = focused == true
    if focused == M.focused then
        -- already focused : just go where asked
        if focused and panel then
            beamjoy_communications_ui.send("BJMainPad", { active = true, panel = panel, section = section, cursor = cursor })
        end
        return
    end
    M.focused = focused
    if focused then
        -- a hidden rail opens so there's something to drive, and hides again on letting go
        M.openedRail = beamjoy_communications_ui.windowStates.main == false
        beamjoy_communications_ui.requestOpenWindow("main")
        beamjoy_uiNav.acquire(M.OWNER, beamjoy_uiNav.TAB_ACTIONS)
        if not panel then
            local lobby = lobbySection()
            if lobby then
                -- your lobby, the cursor inside it (on I'm ready, windows/main/app.js)
                panel, section, cursor = "play", lobby, nil
            else
                -- the Focus control : the panel opens, the cursor sits on its rail button
                panel, section = defaultTarget()
                cursor = "rail"
            end
        end
    else
        beamjoy_uiNav.release(M.OWNER)
        if M.openedRail and not beamjoy_communications_ui.isMainForced() then
            beamjoy_communications_ui.closeWindow("main")
        end
        M.openedRail = false
        -- letting go while something auto-focused : don't grab again until it's re-armed
        for key in pairs(M.autoHeld) do M.autoDismissed[key] = true end
        M.autoHeld = {}
    end
    beamjoy_communications_ui.send("BJMainPad", { active = focused, panel = panel, section = section, cursor = cursor })
end

--- focus the main window on a given panel (a depot prompt's "All depots")
---@param panel string
---@param section string?
local function focusOn(panel, section)
    setFocused(true, panel, section)
end

--- a feature wanting the pad for as long as `want` holds (called every tick is fine)
---@param key string
---@param want boolean
---@param panel string?
---@param section string?
local function autoFocus(key, want, panel, section)
    if want then
        if M.autoHeld[key] or M.autoDismissed[key] then return end
        M.autoHeld[key] = true
        setFocused(true, panel, section)
    else
        -- re-armed for next time
        M.autoDismissed[key] = nil
        if not M.autoHeld[key] then return end
        M.autoHeld[key] = nil
        -- nothing else holds it : let go (not a dismissal, autoHeld is already clear)
        if M.focused and not next(M.autoHeld) then setFocused(false) end
    end
end

--- notification sources, in focus order : the convoy invite, then the notification stack
local function sources()
    return { beamjoy_delivery, beamjoy_notices }
end

---@return boolean
local function notificationFocusable()
    for _, src in ipairs(sources()) do
        if src and src.notificationFocusable() then return true end
    end
    return false
end

---@return boolean
local function notificationFocused()
    for _, src in ipairs(sources()) do
        if src and src.notificationFocused() then return true end
    end
    return false
end

--- focus the first notification, or let go of whichever is focused
---@param focused boolean
local function setNotificationFocus(focused)
    for _, src in ipairs(sources()) do
        if src then
            if focused and src.notificationFocusable() then
                return src.setNotificationFocus(true)
            elseif not focused and src.notificationFocused() then
                src.setNotificationFocus(false)
            end
        end
    end
end

local function onBJFocusNotification()
    -- a run HUD (race / bus line / delivery) : the control toggles it first, while one is running
    if M.hudFocused then return setHudFocus(nil) end
    local hud = activeHud()
    if hud and not M.focused and not notificationFocused() then return setHudFocus(hud) end
    if M.focused then
        setFocused(false)
        if notificationFocusable() and not notificationFocused() then
            setNotificationFocus(true)
        end
    elseif notificationFocused() then
        setNotificationFocus(false)
        setFocused(true)
    elseif lobbySection() then
        -- waiting in a lobby : the lobby before any notification (the next press goes on to it,
        -- like any notification that turns up while the main window has the pad)
        setFocused(true)
    elseif notificationFocusable() then
        setNotificationFocus(true)
    else
        setFocused(true)
    end
end

-- BINDING HINT ----------------------------------------------------------------------------------
-- The UI's "RB + X" hints follow the player's own binding of the Focus notification control.

local PAD_NAMES = {
    btn_a = "A", btn_b = "B", btn_x = "X", btn_y = "Y", btn_l = "LB", btn_r = "RB",
    btn_lt = "LT", btn_rt = "RT", btn_back = "View", btn_start = "Menu",
    btn_thumbl = "LS", btn_thumbr = "RS", modifier1 = "RB", modifier2 = "LB",
    dpov = "D-pad",
}

---@param control string e.g. "modifier1 btn_x", "shift j"
---@param pad boolean
---@return string
local function formatControl(control, pad)
    local parts = {}
    for word in tostring(control):gmatch("%S+") do
        if pad then
            parts[#parts + 1] = PAD_NAMES[word] or (word:gsub("^btn_", "")):upper()
        else
            parts[#parts + 1] = #word == 1 and word:upper() or (word:sub(1, 1):upper() .. word:sub(2))
        end
    end
    return table.concat(parts, " + ")
end

local function pushBinding()
    local pad, key
    local bindings = extensions.core_input_bindings and extensions.core_input_bindings.bindings or {}
    for _, device in ipairs(bindings) do
        local devname = tostring(device.devname or "")
        for _, b in ipairs(device.contents and device.contents.bindings or {}) do
            if b.action == "bjFocusNotification" and b.control then
                if not pad and devname:find("^xinput") then pad = formatControl(b.control, true) end
                if not key and devname:find("^keyboard") then key = formatControl(b.control, false) end
            end
        end
    end
    beamjoy_communications_ui.send("BJFocusBinding", { pad = pad, key = key })
end

local function onInit()
    -- the UI lets go itself (B on the rail, hiding the rail) and re-asks after a reload
    beamjoy_communications_ui.addHandler("BJMainPadRelease", function() setFocused(false) end)
    -- a mouse click on the rail : the pad follows, from that button, until the panel closes
    beamjoy_communications_ui.addHandler("BJMainPadFocus", function(panel)
        setFocused(true, panel, nil, "rail")
    end)
    beamjoy_communications_ui.addHandler("BJFocusBindingRequest", pushBinding)
    -- B on a focused run HUD : each one sends its own release
    beamjoy_communications_ui.addHandler("BJRaceHudRelease", function() setHudFocus(nil) end)
    beamjoy_communications_ui.addHandler("BJBusHudRelease", function() setHudFocus(nil) end)
    beamjoy_communications_ui.addHandler("BJDeliveryHudRelease", function() setHudFocus(nil) end)
    beamjoy_communications_ui.addHandler("BJDragHudRelease", function() setHudFocus(nil) end)
    beamjoy_communications_ui.addHandler("BJMapVoteRelease", function() setHudFocus(nil) end)
    beamjoy_communications_ui.addHandler("BJKickVoteRelease", function() setHudFocus(nil) end)
    -- the info overlay (race info, leaderboards) : driven by the pad while it's open
    beamjoy_communications_ui.addHandler("BJInfoPanelPad", function(open)
        if open == true then
            beamjoy_uiNav.acquire("infoPanel", beamjoy_uiNav.TAB_ACTIONS)
        else
            beamjoy_uiNav.release("infoPanel")
        end
    end)
    beamjoy_communications_ui.addHandler("BJMainPadRequest", function()
        if M.focused then beamjoy_communications_ui.send("BJMainPad", { active = true }) end
    end)
end

--- the game's pause menu opened : the pad is the menu's now, so the main window and any focused
--- notification let go of it
---@param show boolean
local function onMenuToggled(show)
    if show ~= true then return end
    if M.focused then setFocused(false) end
    setHudFocus(nil)
    if notificationFocused() then setNotificationFocus(false) end
end

--- the race ended (or was left) : the HUD lets go of the pad
local function onBJScenarioChanged()
    local hud = hudByKey(M.hudFocused)
    if hud and not hud.active() then setHudFocus(nil) end
end

--- A bus run or delivery job ending has no equivalent of onBJScenarioChanged, so the HUD holding
--- the pad would keep it (and its buttons) after the thing it belongs to was already over. Cheap:
--- one predicate, and only while a HUD actually has the pad.
local function onSlowUpdate()
    local hud = hudByKey(M.hudFocused)
    if M.hudFocused and (not hud or not hud.active()) then setHudFocus(nil) end
end

local function onServerLeave()
    setHudFocus(nil)
    M.focused = false
    M.openedRail = false
    M.autoHeld = {}
    M.autoDismissed = {}
    beamjoy_uiNav.release(M.OWNER)
end

M.onInit = onInit
M.onInputBindingsChanged = pushBinding
M.onBJFocusNotification = onBJFocusNotification
M.onServerLeave = onServerLeave
M.onMenuToggled = onMenuToggled
M.onBJScenarioChanged = onBJScenarioChanged
M.onSlowUpdate = onSlowUpdate
M.onExtensionUnloaded = onServerLeave
M.setFocused = setFocused
M.focusOn = focusOn
M.autoFocus = autoFocus

return M
