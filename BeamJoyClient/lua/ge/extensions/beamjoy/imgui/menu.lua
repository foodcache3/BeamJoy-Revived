local M = {
    _windowName = "BJMenu",

    show = false,

    menuHeight = 20,
    ---@type BJWindow?
    windowConfig = nil,

    GITHUB_URL = "https://github.com/foodcache3/BeamJoy-Revived",
    -- the game only lets openWebBrowser through to beamng.com addresses (CEF's URL domain
    -- filter) : its forum's link proxy forwards to anywhere else, the way other servers' mods
    -- open their own pages
    BNG_PROXY = "https://www.beamng.com/proxy.php?link=",
}
-- gc prevention
local size, position

-- opens a link in the player's own browser, or copies it when the game can't (only ever called with
-- the constants above or a checked github.com repository, pluginUi.lua's openRepo)
---@param url string
local function openLink(url)
    if type(openWebBrowser) == "function" and pcall(openWebBrowser, M.BNG_PROXY .. url) then
        toast.info(beamjoy_lang.translate("beamjoy.menu.about.opened"), nil, 3)
    else
        ui_imgui.SetClipboardText(url)
        toast.info(beamjoy_lang.translate("beamjoy.menu.about.copyGithub.toast"), nil, 3)
    end
end

---@param ctxt TickContext
local function render(ctxt)
    BeginMenuBar()

    -- hidden whenever the main window can't actually be toggled off anyway (staff, or the host's
    -- ForceHud setting). Matches isMainForced()'s own "closable" flag communications/ui.lua sends
    -- alongside this, no point offering a toggle for something that snaps back open regardless
    if not beamjoy_communications_ui.isMainForced() and
        MenuItem(beamjoy_lang.translate("beamjoy.menu.toggleMain"), nil,
            beamjoy_communications_ui.windowStates["main"]) then
        beamjoy_communications_ui.toggleWindow("main")
        M.toggle()
    end

    -- previously gated on isStaff alone : a player granted one of the config-tab permissions
    -- individually (e.g. EditRaces) without being ranked "staff" had no way to ever open the
    -- config window at all. The window's own tabs (windows/config/app.js's tabsData) already
    -- filter correctly per permission, so this menu item just needs to stop being the bottleneck
    -- that kept non-staff-but-permitted players out before that per-tab filtering ever got a
    -- chance to apply. See beamjoy_permissions.canOpenConfig's own doc comment. The same check is
    -- also used by communications/ui.lua, which had the identical isStaff-only bug for the actual
    -- window visibility, not just this menu item.
    if beamjoy_permissions.canOpenConfig() and
        MenuItem(beamjoy_lang.translate("beamjoy.menu.toggleConfig"), nil,
            beamjoy_communications_ui.windowStates["config"]) then
        beamjoy_communications_ui.toggleWindow("config")
        M.toggle()
    end

    if beamjoy_permissions.hasAllPermissions(nil, BJ_PERMISSIONS.SwitchMap) then
        local currentMap = getCurrentLevelIdentifier()
        local countAvail = 0
        local maps = table.filter(beamjoy_maps.data, function(map, name)
            if not map.ignore and map.enabled and
                currentMap ~= tostring(name):lower() then
                countAvail = countAvail + 1
            end
            return not map.ignore and map.enabled
        end)
        if maps:length() > 0 and countAvail > 0 then
            RenderMenuDropdown(beamjoy_lang.translate("beamjoy.menu.switchMap"),
                maps:map(function(map, name)
                    local isCurrent = currentMap == tostring(name):lower()
                    return {
                        type = "item",
                        label = map.label,
                        active = isCurrent,
                        checked = isCurrent,
                        disabled = isCurrent,
                        onClick = function()
                            beamjoy_communications.send("switchMap", name)
                            M.toggle()
                        end,
                    }
                end):values():sort(function(a, b)
                    return a.label < b.label
                end) or {})
        end
    end

    if beamjoy_config.data.IntroPanel and beamjoy_config.data.IntroPanel.enabled and
        MenuItem(beamjoy_lang.translate("beamjoy.menu.showIntroPanel")) then
        beamjoy_communications_ui.openIntroPanel()
        M.toggle()
    end

    -- Real, confirmed bug: the Settings tab's own "About" section (an actual `<a href>` link)
    -- didn't open a browser, and its version display didn't work either - CEF's `local://` UI
    -- scheme has nothing a plain anchor navigation can hand off to an external browser with. Moved
    -- here instead, per direct request, as a "copy link" action in this same About menu - clipboard
    -- access works fine from this ImGui overlay (`ui_imgui.SetClipboardText`, the same call the
    -- installed game's own asset browser "Copy path" actions use), so the player can paste it
    -- wherever they actually want it. Opening it was added back (direct request) through the
    -- game's own openWebBrowser and beamng.com's link proxy (openLink), and the copy item taken out
    -- (direct request) : openLink still copies the link when the game can't open a browser.
    RenderMenuDropdown(beamjoy_lang.translate("beamjoy.menu.about"), {
        { type = "item", label = string.var(beamjoy_lang.translate("beamjoy.menu.about.label"), { version = beamjoy_main.VERSION, buildversion = beamjoy_main.BUILD }) },
        { type = "item", label = beamjoy_lang.translate("beamjoy.menu.about.createdBy") },
        { type = "item", label = beamjoy_lang.translate("beamjoy.menu.about.continuedBy") },
        { type = "item", label = string.var(beamjoy_lang.translate("beamjoy.menu.about.computerTime"), { time = math.floor(ctxt.now / 1000) }) },
        { type = "separator" },
        {
            type = "item",
            label = beamjoy_lang.translate("beamjoy.menu.about.openGithub"),
            onClick = function()
                openLink(M.GITHUB_URL)
            end,
        },
    })

    EndMenuBar()
end

local function onInit()
    size = ImVec2(GetMainViewport().Size.x, M.menuHeight)
    beamjoy_imgui_manager.GUI.registerWindow(M._windowName, size)

    M.windowConfig = {
        name = M._windowName,
        flags = {
            ui_imgui.WindowFlags_MenuBar,
            ui_imgui.WindowFlags_NoResize,
            ui_imgui.WindowFlags_NoMove,
            ui_imgui.WindowFlags_NoCollapse,
            ui_imgui.WindowFlags_NoScrollbar,
            ui_imgui.WindowFlags_NoScrollWithMouse,
            ui_imgui.WindowFlags_NoTitleBar,
            ui_imgui.WindowFlags_NoBackground,
            ui_imgui.WindowFlags_NoDocking,
        },
        alpha = 1,
        render = render,
    }
end

local function onUpdate()
    if M.show and M.windowConfig and beamjoy_context then
        size = ImVec2(GetMainViewport().Size.x, M.menuHeight)
        position = ImVec2(GetMainViewport().Pos.x, GetMainViewport().Pos.y)
        RenderWindow(beamjoy_context.get(), M.windowConfig.name,
            table.assign(M.windowConfig, { size = size, position = position }))
    end
end

local function toggle()
    M.show = not M.show
end

M.onInit = onInit
M.onUpdate = onUpdate

M.toggle = toggle
M.openLink = openLink

return M
