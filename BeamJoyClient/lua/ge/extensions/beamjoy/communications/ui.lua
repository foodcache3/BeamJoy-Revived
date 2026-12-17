local M = {
    preloadedDependencies = { "ui_apps", "ui_appLayouts", "core_gamestate" },
    dependencies = {},
    APP_SIZES = {
        {
            name = "beamjoy-main",
            -- must be kept in sync with ui/modules/apps/BeamJoy-Main/app.json's own css.top:
            -- that file's own css block is NOT what actually drives the rendered default position,
            -- this table is (sendWindowsSizesAndPositions below reads app.defaultTop, never
            -- app.json at all). A previous round changed app.json alone, which was a complete
            -- no-op for the real position because this duplicate never got updated to match.
            defaultTop = "60vh",
            defaultLeft = ".5vw",
            defaultWidth = "21vw",
            defaultHeight = "30vh",
        },
        {
            name = "beamjoy-hud",
            defaultTop = "10vh",
            defaultLeft = "22vw",
            defaultWidth = "56vw",
            defaultHeight = "15vh",
        },
        {
            name = "beamjoy-config",
            defaultTop = "15vh",
            defaultLeft = "65vw",
            defaultWidth = "34.5vw",
            defaultHeight = "60vh",
        },
    },

    windowStates = {
        main = false,
        config = false,
    },

    -- true from the moment the UI is ready until the server said whether this player is a guest
    -- (only guests get the nickname prompt) ; see onUIReady/onIdentityGuest below
    loginChecking = false,
    -- true from the moment a guest's prompt is up until the player has either logged in with a
    -- nickname or explicitly skipped ; see onIdentityGuest/proceedAfterLogin/onLoginRequestState
    loginPending = false,

    -- Real, confirmed bug: onBJClientReady's own `reloadUI()` (1s after every connect - see its own
    -- doc comment for why it has to stay) does a full CEF UI reload, which re-executes beamjoy-
    -- store.js's one-time "BJReady" bootstrap from scratch, re-running proceedAfterLogin below a
    -- second time - including its "BJJoinIntroPanel" welcome-screen scheduling. Unlike the JS side
    -- (torn down and rebuilt by the reload), this GE-Lua module keeps running the whole time, so a
    -- flag here survives across it : guards the welcome screen specifically to actually fire once
    -- per real server connection, not once per "BJReady" call. Reset on server leave so the NEXT
    -- real connection still gets its own welcome screen.
    introPanelShown = false,
    -- bumped on every server leave : a start-up job from an earlier session stops instead of
    -- running against the new (or no) session's data
    session = 0,
    -- true once this session's start-up has set the windows up (initWindows) : from then on a
    -- window mounting asks for its state (BJRequestWindowSettings) instead of relying on that
    -- one push, which can come before it exists (2725, direct report : the sidebar only showed
    -- after spawning a car, the caches now landing before BeamJoy's windows mount)
    windowsReady = false,

    EVENT = "BJEvent",
    handlers = Table(),
}
AddPreloadedDependencies(M)

--- Also used for the version-mismatch check (windows/versionCheck): that component requests
--- this itself on mount rather than relying solely on the one-time push below, since a component
--- mounted after this push already fired (a real, observed race, see its own file comment) would
--- otherwise miss it entirely and never detect a real mismatch.
local function sendVersion()
    M.send("BJVersion", { version = beamjoy_main.VERSION, build = beamjoy_main.BUILD })
end

--- Everything onUIReady used to do unconditionally, now deferred until after the nickname login
--- prompt (windows/login) is resolved (login succeeded, or the player skipped it). Unchanged from
--- before this gating existed, aside from no longer calling beamjoy_lang.initLang() itself (that
--- still has to happen up front, in onUIReady, so the login prompt's own text is translated).
local function proceedAfterLogin()
    beamjoy_communications.send("clientConnection", beamjoy_lang.lang)
    local session = M.session
    core_jobsystem.create(function(job)
        -- no fixed head start (it used to sleep 2 s here first, a flat delay between the nickname
        -- prompt and the UI on every join) : the server's caches landing is the real signal, and
        -- beamjoy_cache.loaded is reset on leave so it can't be a stale session's
        while true do
            -- the connection dropped (the launcher closing, a rejoin) : this session's start-up
            -- is over, the next one runs its own. Leaving also unloads beamjoy_cache, and this
            -- loop read it after that ("attempt to index global 'beamjoy_cache'", seen in a log)
            if M.session ~= session or not beamjoy_cache then return end
            if beamjoy_cache.loaded then break end
            job.sleep(.01)
        end
        if M.session ~= session then return end
        M.initWindows()
        M.sendWindowsSizesAndPositions()
        -- one-time push for the Settings tab's About section (version/build display + GitHub link)
        sendVersion()
        extensions.core_gamestate.requestExitLoadingScreen("serverConnection")
        uiHelpers.hideGameMenu()

        local intro = beamjoy_config.data and beamjoy_config.data.IntroPanel
        if intro and intro.enabled and not M.introPanelShown then
            M.introPanelShown = true
            async.delayTask(function()
                local self
                while not self do
                    self = beamjoy_players.getSelf()
                    job.sleep(.2)
                end
                if not intro.onlyFirstConnection or
                    self.firstConnection then
                    M.openIntroPanel()
                end
            end, 500, "BJJoinIntroPanel")
        end
    end)
end

-- Safety net for the login gate below: this couldn't be live-tested ahead of time against every
-- possible rendering surprise (an unmounted component, a z-index fight with something else), and
-- a player who just never interacts with it shouldn't be stuck on the loading screen forever
-- either. Proceeds exactly as if "continue as guest" was pressed if nothing resolved it in time.
local LOGIN_TIMEOUT_MS = 45000
-- no answer to the guest check this soon (an older server) : shown like before, to everyone
local IDENTITY_CHECK_TIMEOUT_MS = 5000

--- the prompt itself, once this player is known to be a guest
local function showLoginPrompt()
    M.loginChecking = false
    M.loginPending = true
    M.send("BJLoginShow")
end

--- Nickname for guests (see services/identity.lua's own doc comment for the full, server-side
--- story) : shown before any of the above proceeds, so a chosen nickname is already known before
--- onPlayerReady/the welcome message/other players ever see this connection. Purely a display
--- convenience, not a requirement - windows/login has its own "continue as guest" skip. A player
--- logged in to a BeamMP account keeps their account name and never sees it : the server is asked
--- first (identityCheck), since this player's own record only arrives with the caches, after.
local function onUIReady()
    beamjoy_lang.initLang()
    M.loginPending = false
    M.loginChecking = true
    beamjoy_communications.send("identityCheck")
    async.delayTask(function()
        if M.loginChecking then showLoginPrompt() end
    end, IDENTITY_CHECK_TIMEOUT_MS, "BJIdentityCheckTimeout")
    async.delayTask(function()
        if M.loginChecking or M.loginPending then
            M.loginChecking = false
            M.loginPending = false
            proceedAfterLogin()
        end
    end, LOGIN_TIMEOUT_MS, "BJLoginTimeout")
end

--- the server's answer to identityCheck
---@param guest boolean
local function onIdentityGuest(guest)
    if not M.loginChecking then return end
    async.removeTask("BJIdentityCheckTimeout")
    if guest then return showLoginPrompt() end
    M.loginChecking = false
    async.removeTask("BJLoginTimeout")
    proceedAfterLogin()
end

--- windows/login's own $onInit calls this on mount rather than relying solely on the one-time
--- "BJLoginShow" push below, since that component can easily mount AFTER onUIReady already ran
--- (beamjoy.js's own 1000ms child-mount delay vs. beamjoyStore's 500ms "BJReady" timer) - same
--- race, and the same fix, as windows/versionCheck's own BJVersionRequest.
local function onLoginRequestState()
    if M.loginPending then
        M.send("BJLoginShow")
    end
end

---@param nickname string
local function onLoginSubmit(nickname)
    beamjoy_communications.send("identityLogin", nickname)
end

local function onLoginSkip()
    -- only the first prompt gates the rest of the UI ; the full window's "Change nickname" reuses
    -- the same prompt mid-session, and must not run the connection setup a second time
    if not M.loginPending then return end
    M.loginPending = false
    async.removeTask("BJLoginTimeout")
    proceedAfterLogin()
end

---@param success boolean
---@param reason string nickname on success, an error key on failure
local function onLoginResult(success, reason)
    M.send("BJLoginResult", { success = success, reason = not success and reason or nil,
        nickname = success and reason or nil })
    if success and M.loginPending then
        M.loginPending = false
        async.removeTask("BJLoginTimeout")
        proceedAfterLogin()
    end
end

local function onInit()
    InitPreloadedDependencies(M)
    M.addHandler("BJRequestWindowsSizesAndPositions", M.sendWindowsSizesAndPositions)
    M.addHandler("BJRequestWindowSettings", M.requestWindowSettings)
    M.addHandler("BJCloseWindow", M.closeWindow)
    M.addHandler("BJRequestOpenWindow", M.requestOpenWindow)
    M.addHandler("BJReady", onUIReady)
    M.addHandler("BJVersionRequest", sendVersion)

    M.addHandler("BJLoginRequestState", onLoginRequestState)
    M.addHandler("BJLoginSubmit", onLoginSubmit)
    M.addHandler("BJLoginSkip", onLoginSkip)
    beamjoy_communications.addHandler("identityLoginResult", onLoginResult)
    beamjoy_communications.addHandler("identityGuest", onIdentityGuest)

    M.addHandler("BJRequestIntroPanelData", M.getIntroPanelData)
    M.addHandler("BJSaveIntroPanelData", M.saveIntroPanelData)
    M.addHandler("BJOpenIntroPanel", M.openIntroPanel)
    M.addHandler("BJResetIntroPanelData", M.saveIntroPanelData)
    M.addHandler("BJRequestIntroPanelImagesInFolder", M.listIntroPanelImagesInFolder)
    beamjoy_communications.addHandler("sendCache", function(caches)
        if caches.config then
            async.delayTask(M.getIntroPanelData, 0)
        end
    end)
    beamjoy_communications.addHandler("UISend", function(event, payload)
        M.send(event, payload)
    end)
    beamjoy_communications.addHandler("uiBroadcast", M.uiBroadcast)
end

-- REVERTED (direct report: "broke the whole beamjoy ui and now the overlay doesn't show at all -
-- config menu, main hud, login screen, and welcome screen don't show" ; confirmed only a manual UI
-- reload recovered it). A previous change removed the `reloadUI()` call below on the theory that it
-- was dead weight left over from the unrelated stale-UI-cache investigation (CHANGELOG 1.8.22) -
-- that reasoning was wrong. Whatever the original reason this was added, it is evidently load-
-- bearing for the mod's OWN UI actually mounting at all on a fresh connect (plausibly: BeamMP's own
-- resource sync delivering this mod's `ui/modModules/...` files into the CEF context AFTER the page
-- already started loading, so nothing here ever executes without a reload to pick them up) - proven
-- by live testing, not merely theorized this time. Restored unconditionally.
--
-- The real "welcome screen shows twice" bug is still real (this reload doing a full Angular
-- re-bootstrap, replaying beamjoy-store.js's one-time "BJReady" sequence, is still the mechanism -
-- see the log evidence in CHANGELOG's own entry for this), but the fix has to be "make the one-time
-- effects actually one-time," not "remove the reload" - see M.introPanelShown below.
local function onBJClientReady()
    core_jobsystem.create(function(job)
        extensions.core_gamestate.requestExitLoadingScreen("serverConnection")
        uiHelpers.hideGameMenu()
        job.sleep(1)
        reloadUI()
    end)
end

local function onServerLeave()
    M.session = M.session + 1
    M.windowsReady = false
    M.send("BJUnload")
    M.introPanelShown = false
    -- the UI is about to be torn down : nothing left to report the popup closing, so don't leave
    -- the pad's menu maps held open
    M.setIntroPanelPad(false)
end

---@param key string
---@param payload any
local function send(key, payload)
    guihooks.trigger(M.EVENT, { event = key, payload = payload })
end

---@param key string
---@param callback fun(...)
---@return string
local function addHandler(key, callback)
    local id = UUID()
    M.handlers[id] = { key = key, callback = callback }
    return id
end

--- Entry point for UI calls
---@param key string
---@param payload any
local function dispatch(key, payload)
    local result
    M.handlers:filter(function(h)
        return h.key == key
    end):forEach(function(h)
        result = h.callback(table.unpack(payload or {}, 1, 20)) or result
    end)
    return result
end

local function sendWindowsSizesAndPositions()
    local layout = table.filter((extensions.ui_appLayouts and extensions.ui_appLayouts.getAvailableLayouts and extensions.ui_appLayouts.getAvailableLayouts()) or {}, function(l)
        return l.type == extensions.core_gamestate.state.appLayout
    end)[1]
    local res = {}
    for _, app in ipairs(M.APP_SIZES) do
        local existing = table.find(layout and layout.apps or {}, function(el)
            return el.appName == app.name
        end)
        if not existing then
            res[app.name] = {
                top = app.defaultTop,
                left = app.defaultLeft,
                width = app.defaultWidth,
                height = app.defaultHeight
            }
        else
            res[app.name] = {}
            if existing.placement.top == 0 and
                existing.placement.bottom == 0 then
                res[app.name].top = string.format("calc(50vh - (%s / 2))", existing.placement.height)
            elseif type(existing.placement.top) == "string" and
                #existing.placement.top > 0 then
                res[app.name].top = existing.placement.top
            else
                res[app.name].top = string.format("calc(100vh - %s - %s)",
                    existing.placement.bottom, existing.placement.height)
            end

            if existing.placement.left == 0 and
                existing.placement.right == 0 then
                res[app.name].left = string.format("calc(50vw - (%s / 2))", existing.placement.width)
            elseif type(existing.placement.left) == "string" and
                #existing.placement.left > 0 then
                res[app.name].left = existing.placement.left
            else
                res[app.name].left = string.format("calc(100vw - %s - %s)",
                    existing.placement.right, existing.placement.width)
            end
            res[app.name].width = existing.placement.width
            res[app.name].height = existing.placement.height
        end
    end
    M.send("BJSendAppsSizesAndPositions", res)
    return res
end

--- true whenever the main window should be forced open and non-closable for the CURRENT player:
--- staff always have this (regardless of config), or every player does when the host has
--- turned on ForceHud (services_config.data.ForceHud, default on). One place for this so
--- onBJUpdateSelf/initWindows/toggleWindow can't drift out of sync with each other the way the
--- COUNTDOWN/RACE restriction checks did earlier.
---@return boolean
local function isMainForced()
    return beamjoy_permissions.isStaff() or beamjoy_config.data.ForceHud == true
end

local function sendWindowSettings()
    local forced = isMainForced()
    -- config window visibility is gated on canOpenConfig() (isStaff OR any config-tab permission,
    -- see permissions.lua), NOT isStaff alone. Gating on isStaff alone used to force-close/hide the
    -- config window for anyone not ranked "staff" even if they'd been individually granted e.g.
    -- EditRaces (the real bug behind "non-staff players with EditRaces can't open the config
    -- menu"; imgui/menu.lua's menu item had the identical bug and is fixed the same way).
    -- "main" stays forced-specific on purpose: every player gets that window regardless of
    -- permissions when isMainForced() is true, staff/ForceHud just can't close theirs.
    local canOpenConfig = beamjoy_permissions.canOpenConfig()
    if not canOpenConfig then
        M.windowStates.config = false
    end
    M.send("BJUpdateWindowSettings", {
        ["beamjoy-main"] = {
            visible = forced or M.windowStates.main,
            closable = not forced,
        },
        ["beamjoy-config"] = {
            visible = canOpenConfig and M.windowStates.config,
            closable = true,
        },
    })
end

local function initWindows()
    M.windowsReady = true
    local forced = isMainForced()
    -- forced (staff, or the host's ForceHud, default on) : open from the start. The separate "Show
    -- HUD at start" setting was removed
    if forced then
        M.windowStates.main = true
    end
    M.send("BJUpdateWindowSettings", {
        ["beamjoy-main"] = {
            visible = forced or M.windowStates.main,
            closable = not forced,
        },
        ["beamjoy-config"] = {
            visible = false,
            closable = true,
        },
    })
end

local function toggleWindow(windowName)
    -- closing "config" specifically (not opening it) has to go through Angular's own guarded
    -- close flow (the same one the in-window X button already uses) instead of being forced
    -- shut directly from here, since the race editor may have unsaved changes, which is purely
    -- Angular-side state this module has no visibility into. This ImGui menu item was the one
    -- remaining way to close the window that bypassed the discard-changes confirm entirely (the
    -- in-window X button and BJCloseWindow already round-trip through it correctly).
    if windowName == "config" and M.windowStates.config then
        M.send("BJRequestCloseWindow", "config")
        return
    end
    M.windowStates[windowName] = not M.windowStates[windowName]
    local visible, closable
    if windowName == "main" then
        if isMainForced() then
            M.windowStates[windowName] = true
            visible = true
            closable = false
        else
            visible = M.windowStates[windowName]
            closable = true
        end
    elseif windowName == "config" then
        closable = true
        -- see onBJUpdateSelf's own comment above: canOpenConfig(), not isStaff alone
        visible = beamjoy_permissions.canOpenConfig() and M.windowStates[windowName] or false
    else
        return -- invalid window
    end
    M.send("BJUpdateWindowSettings", {
        ["beamjoy-" .. windowName] = {
            visible = visible,
            closable = closable,
        }
    })
    if visible then -- refresh on first drawn
        M.sendWindowsSizesAndPositions()
    end
end

--- Angular-initiated "make sure this window is open" (e.g. an in-window shortcut button), as
--- opposed to toggleWindow's blind flip (fine for the ImGui menu item, which already knows the
--- window's current state from its own checkbox). Idempotent: does nothing if already open,
--- rather than closing it. Permission gating for "config" specifically still goes through
--- toggleWindow's own canOpenConfig() check either way, this is just the open/no-op decision.
---@param windowName string
local function requestOpenWindow(windowName)
    if M.windowStates[windowName] == false then
        M.toggleWindow(windowName)
    end
end

local function closeWindow(windowName)
    if M.windowStates[windowName] ~= nil then
        M.windowStates[windowName] = false
        guihooks.trigger("BJUpdateWindowSettings", {
            ["beamjoy-" .. windowName] = {
                visible = false,
                closable = false,
            }
        })
    end
end

local function getIntroPanelData()
    local payload = {
        settings = beamjoy_config.data.IntroPanel,
        images = table.map(uiHelpers.PANEL_IMAGES, function(v, k)
            return {
                value = v,
                label = tostring(k):gsub("_", " "):capitalizeWords(),
            }
        end):values():sort(function(a, b) return a.label < b.label end),
    }
    payload.settings.image = payload.settings.image or uiHelpers.PANEL_IMAGES.WELCOME
    M.send("BJSendIntroPanelData", payload)
    return payload
end

---@param data table
local function saveIntroPanelData(data)
    if beamjoy_permissions.isStaff() then
        beamjoy_communications.send("setConfig", "IntroPanel", data)
    end
end

local INTRO_PANEL_IMAGE_EXTENSIONS = { "jpg", "jpeg", "png", "gif", "webp", "bmp" }

--- Lists image files sitting in a folder within the game's own merged virtual filesystem -- this
--- includes files delivered by any currently-active mod (including a BeamMP server's own
--- Resources/Client/ resource, the same mechanism that already delivers BJ.zip itself), so an
--- admin can point this at a folder from their own custom-image resource zip and pick a file from
--- a list instead of typing its exact path by hand. Non-recursive (folderPath's own direct
--- contents only, matching FS:findFiles' 3-arg call convention already used by lang.lua elsewhere
--- in this codebase) -- a subfolder isn't walked into, keeping the returned list flat and simple.
---@param folderPath string a root-relative folder path, e.g. "/myWelcomeStuff"
local function listIntroPanelImagesInFolder(folderPath)
    local images = {}
    if type(folderPath) == "string" and folderPath ~= "" then
        if folderPath:sub(1, 1) ~= "/" then
            folderPath = "/" .. folderPath
        end
        for _, ext in ipairs(INTRO_PANEL_IMAGE_EXTENSIONS) do
            local found = FS:findFiles(folderPath, "*." .. ext, 0) or {}
            for _, f in ipairs(found) do
                table.insert(images, f)
            end
        end
        table.sort(images)
    end
    M.send("BJSendIntroPanelImagesInFolder", { folderPath = folderPath, images = images })
end

---@param title string?
---@param content string?
---@param image string?
--- The welcome screen is BeamNG's OWN popup (uiHelpers.openPanel triggers `introPopupTutorial`,
--- handled by ui/modules/introPopup/intro.js), not a BJS window, so it can't be given the pad the
--- way windows/mapVote or the run HUDs are. Native's "tutorial" preset does already try to make
--- itself controller-usable (its own beforeShow calls `uiNavService.activate()` -- the comment
--- there literally says it's a fix for "not being able to get out of intro popups with the
--- controller"), but that only covers the Vue side's own tracker. The physical pad buttons only
--- reach the UI at all while the MenuIndependent action maps are enabled (see beamjoy/uiNav.lua),
--- and nothing here was enabling them for a popup BJS itself raised mid-freeroam.
---
--- So: hold those maps open for as long as the popup is up, and let native's own popup handle the
--- presses. The game reports the popup closing (onIntroPopupCareerClosed, below). The cap is a
--- safety net : a popup closed without that report (replaced by another, a UI reload) hands the
--- pad's menu maps back anyway rather than keeping them stolen from driving.
local INTRO_PAD_MAX_MS = 120000
---@param open boolean
local function setIntroPanelPad(open)
    if not beamjoy_uiNav then return end
    if open == true then
        beamjoy_uiNav.acquire("introPanel")
        async.delayTask(function() M.setIntroPanelPad(false) end, INTRO_PAD_MAX_MS, "BJIntroPanelPad")
    else
        async.removeTask("BJIntroPanelPad")
        beamjoy_uiNav.release("introPanel")
    end
end

--- the game's tutorial popup was closed (0.40, ui-vue's TutorialPopupDialog, with the popup's id)
---@param id string?
local function onIntroPopupCareerClosed(id)
    if id == uiHelpers.INTRO_POPUP_ID then M.setIntroPanelPad(false) end
end

---@param title string?
---@param content string?
local function onBJUpdateSelf()
    sendWindowSettings()
end

--- a window just mounted (windows/main, config, hud) : its visibility, sizes and positions,
--- once this session's start-up has set them (initWindows pushes them itself then)
local function requestWindowSettings()
    if not M.windowsReady then return end
    sendWindowSettings()
    M.sendWindowsSizesAndPositions()
end

---@param image string?
local function openIntroPanel(title, content, image)
    uiHelpers.openPanel(title or beamjoy_config.data.IntroPanel.title,
        content or beamjoy_config.data.IntroPanel.content,
        image or beamjoy_config.data.IntroPanel.image)
    M.setIntroPanelPad(true)
end

---@param message string label or key
---@param messageParams table?
---@param color string? cssColor default white
---@param durationSecs number? default infinite
local function broadcast(message, messageParams, color, durationSecs)
    local finalMsg = string.var(beamjoy_lang.translate(message, message),
        table.map(messageParams or {}, function(v)
            return beamjoy_lang.translate(v, v)
        end))
    M.send("BJHUDText", {
        message = finalMsg,
        color = color,
        duration = durationSecs and durationSecs * 1000 or nil,
    })
end

M.onInit = onInit
M.onBJClientReady = onBJClientReady
M.onServerLeave = onServerLeave
M.onLayoutsChanged = sendWindowsSizesAndPositions
M.onBJUpdateSelf = onBJUpdateSelf

M.send = send
M.addHandler = addHandler
M.dispatch = dispatch
M.sendWindowsSizesAndPositions = sendWindowsSizesAndPositions
M.initWindows = initWindows
M.requestWindowSettings = requestWindowSettings
M.toggleWindow = toggleWindow
M.isMainForced = isMainForced
M.closeWindow = closeWindow
M.requestOpenWindow = requestOpenWindow
M.getIntroPanelData = getIntroPanelData
M.saveIntroPanelData = saveIntroPanelData
M.listIntroPanelImagesInFolder = listIntroPanelImagesInFolder
M.openIntroPanel = openIntroPanel
M.setIntroPanelPad = setIntroPanelPad
M.onIntroPopupCareerClosed = onIntroPopupCareerClosed
M.uiBroadcast = broadcast

return M

-- if stuck in loading screen
-- core_gamestate.requestExitLoadingScreen("serverConnection")
-- if stuck in infinite load
-- guihooks.trigger("app:waiting", false)
