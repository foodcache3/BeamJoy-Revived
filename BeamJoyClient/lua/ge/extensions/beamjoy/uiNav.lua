--- Controller navigation for BJS's own controller-driven windows (Phase 3's delivery windows and
--- the redesigned main window, see beamjoy/mainNav.lua).
---
--- The game's menu inputs (d-pad, A, B, X, Y on a pad) are "MenuIndependent" actions : each has its
--- own action map (`MenuIndependent_<action>ActionMap`) that, while enabled, takes that button away
--- from driving and fires `guihooks.trigger('UINavigation', <name>, value)` into the UI instead
--- (core/input/actions/menu.json). The Vue UI enables them per action while one of its menus needs
--- them (ui-vue services/uiNavTracker.js) ; a BJS window does the same while it's open, through
--- `acquire(owner)` / `release(owner)`, and its Angular side listens for `UINavigation`.
---
--- The Vue tracker turns off action maps it isn't tracking whenever its own menu state resyncs
--- (e.g. opening and closing the pause menu), so while anything is acquired this re-asserts the
--- maps on a short timer. Release only turns off the maps this module itself turned on.
---
--- While the game's own menu is up (the pause menu : ui/menuManager.lua's onMenuToggled) those
--- maps are the menu's : nothing is re-asserted, and
--- letting go never turns off a map the menu is using (that left the pause menu without its d-pad
--- and face buttons).

local M = {
    dependencies = { "beamjoy_communications_ui" },
    -- Settings > Vehicle > Controller menu navigation
    padEnabled = true,
    -- pad : up/down/left/right = d-pad (and left stick), select = A, back = B, cui_action_2 = X,
    -- cui_context = Y (settings/inputmaps/xidevice.json)
    ACTIONS = {
        "menu_item_up", "menu_item_down", "menu_item_left", "menu_item_right",
        "menu_item_select", "menu_item_back", "cui_action_2", "cui_context",
    },
    -- LB / RB, only for owners that ask for them (the main window's full view switches tabs) :
    -- LB is also the clutch, so it isn't taken by default
    TAB_ACTIONS = { "menu_tab_left", "menu_tab_right" },
    -- the d-pad alone, for menus used while driving (the pit menu, the race HUD's actions) : the
    -- face buttons stay the car's (direct request)
    DPAD_ACTIONS = { "menu_item_up", "menu_item_down", "menu_item_left", "menu_item_right" },
    REASSERT_MS = 300,

    --- owner -> the actions it needs
    ---@type table<string, string[]>
    owners = {},
    --- actions this module enabled (and so may disable again on release)
    ---@type table<string, true>
    enabledByUs = {},
    lastReassert = 0,
    -- the game's own menu is open
    gameMenu = false,
}

---@return boolean the game's own menu has the menu inputs
local function gameMenuActive()
    return M.gameMenu
end

---@param action string
---@return table? action map
local function actionMap(action)
    local prefix = extensions.core_input_actions and extensions.core_input_actions.menuIndependentPrefix
        or "MenuIndependent_"
    return scenetree[prefix .. action .. "ActionMap"]
end

---@param action string
---@param enabled boolean
local function setAction(action, enabled)
    local bindings = extensions.core_input_bindings
    if not bindings or not bindings.setMenuActionEnabled then return end
    pcall(bindings.setMenuActionEnabled, enabled, action)
end

--- every action some current owner needs
---@return table<string, true>
local function wanted()
    local res = {}
    for _, actions in pairs(M.owners) do
        for _, action in ipairs(actions) do res[action] = true end
    end
    return res
end

local function assertAll()
    if gameMenuActive() then return end
    for action in pairs(wanted()) do
        local am = actionMap(action)
        if am and not am.enabled then
            setAction(action, true)
            M.enabledByUs[action] = true
        end
    end
end

---@param owner string
---@param extraActions string[]? on top of the base ones (e.g. M.TAB_ACTIONS)
---@param baseActions string[]? instead of M.ACTIONS (e.g. M.DPAD_ACTIONS)
local function acquire(owner, extraActions, baseActions)
    if not M.padEnabled then return end
    local actions = {}
    for _, a in ipairs(baseActions or M.ACTIONS) do table.insert(actions, a) end
    for _, a in ipairs(extraActions or {}) do table.insert(actions, a) end
    M.owners[owner] = actions
    -- taking the pad happens while driving : the menu is closed, even if its close went unheard
    M.gameMenu = false
    assertAll()
end

---@param owner string
local function release(owner)
    if not M.owners[owner] then return end
    M.owners[owner] = nil
    -- give back what we turned on and nobody needs anymore
    local still = wanted()
    local menu = gameMenuActive()
    for action in pairs(M.enabledByUs) do
        if not still[action] then
            -- the game's menu is using it now : leave it on, it's the menu's to turn off
            if not menu then setAction(action, false) end
            M.enabledByUs[action] = nil
        end
    end
end

---@param owner string
---@return boolean
local function isAcquired(owner)
    return M.owners[owner] ~= nil
end

local function onUpdate()
    if not next(M.owners) then return end
    local now = GetCurrentTimeMillis()
    if now - M.lastReassert < M.REASSERT_MS then return end
    M.lastReassert = now
    assertAll()
end

local function onServerLeave()
    for owner in pairs(M.owners) do release(owner) end
end

--- the game's pause menu opened or closed (ui/menuManager.lua)
---@param show boolean
local function onMenuToggled(show)
    M.gameMenu = show == true
end

local function sendSettingsToUI()
    beamjoy_communications_ui.send("BJUserSettings", {
        controller = { menuNav = M.padEnabled },
    })
end

local function onInit()
    M.padEnabled = localStorage.get(localStorage.GLOBAL_VALUES.PAD_MENU_NAV) ~= false
    beamjoy_communications_ui.addHandler("BJRequestVehicleSettings", sendSettingsToUI)
    beamjoy_communications_ui.addHandler("BJUserSettings", function(newSettings)
        local c = type(newSettings) == "table" and newSettings.controller
        if type(c) ~= "table" or type(c.menuNav) ~= "boolean" or c.menuNav == M.padEnabled then
            return
        end
        M.padEnabled = c.menuNav
        localStorage.set(localStorage.GLOBAL_VALUES.PAD_MENU_NAV, M.padEnabled)
        -- hand back anything already held
        if not M.padEnabled then
            for owner in pairs(M.owners) do release(owner) end
        end
    end)
end

M.onInit = onInit
M.acquire = acquire
M.release = release
M.isAcquired = isAcquired
M.onUpdate = onUpdate
M.onMenuToggled = onMenuToggled
M.gameMenuActive = gameMenuActive
M.onServerLeave = onServerLeave
M.onExtensionUnloaded = onServerLeave

return M
