local M = {
    ---@type BJCConfig
    data = {}, --- @diagnostic disable-line
    core = nil,
}

local function onInit()
    beamjoy_communications.addHandler("sendCache", M.retrieveCache)

    beamjoy_communications_ui.addHandler("BJRequestConfigData", M.sendConfigToUI)
    beamjoy_communications_ui.addHandler("BJRequestModelsBlacklist", M.sendModelBlacklistToUI)
    beamjoy_communications_ui.addHandler("BJRequestWhitelistData", M.sendWhitelistToUI)
    beamjoy_communications_ui.addHandler("BJRequestCoreData", M.sendCoreToUI)
    beamjoy_communications_ui.addHandler("BJRequestBroadcastsData", M.sendBroadcastToUI)
    beamjoy_communications_ui.addHandler("BJRequestGuestNicknames", M.sendGuestNicknamesToUI)
end

---@param req RequestAuthorization
---@param model string
---@param config string?
--- whether this player bypasses the model blacklist, answered at most once a frame : the vehicle
--- selector calls this hook once per grid tile (see beamjoy_vehicles' own
--- onBJRequestCanSpawnVehicle for the measurements), and both reads answer the same for every tile
--- and cannot change within a frame. A rank change still reaches the selector on its next rebuild.
local bypassCacheMs, cachedBypass = -1, false
local function onBJRequestCanSpawnVehicle(req, model, config)
    local nowMs = GetCurrentTimeMillis()
    if nowMs ~= bypassCacheMs then
        bypassCacheMs = nowMs
        cachedBypass = beamjoy_permissions.isStaff() or
            beamjoy_permissions.hasAllPermissions(nil, BJ_PERMISSIONS.BypassModelBlacklist)
    end
    if cachedBypass then
        return
    end
    if table.includes(M.data.ModelBlacklist, model) then
        req.state = false
    end
end

---@param caches table
local function retrieveCache(caches)
    if caches.config then
        M.data = caches.config
        M.sendConfigToUI()
        M.sendModelBlacklistToUI()
        M.sendWhitelistToUI()
        M.sendBroadcastToUI()
        M.sendGuestNicknamesToUI()
        -- proactive, not request-gated like sendConfigToUI (BJRequestConfigData/BJSendConfigData,
        -- only ever fetched by the admin-only General config tab) : the race browse list filter and
        -- canManage/canEdit checks need these values on every client, not just whoever happens to
        -- have that tab open, so they're pushed straight through on every cache update instead
        beamjoy_communications_ui.send("BJRaceSettings", {
            authorshipRestriction = M.data.RaceAuthorshipRestriction == true,
            editorShowOnlyEditable = M.data.RaceEditorShowOnlyEditable == true,
            -- the start menu, the race editor and the phases show the tyre settings only then
            experimentalTyres = type(M.data.RacePits) == "table" and M.data.RacePits.ExperimentalTyres == true,
        })
    end
    if caches.core then
        M.core = caches.core
        M.sendCoreToUI()
    end
end

--- the main window's "Change nickname" button : pushed on every cache update, and asked for
--- when the window mounts (it can mount after the push)
local function sendGuestNicknamesToUI()
    beamjoy_communications_ui.send("BJGuestNicknames", M.data.GuestNicknames ~= false)
end

local function sendConfigToUI()
    beamjoy_communications_ui.send("BJSendConfigData", {
        AllowClientMods = M.data.AllowClientMods,
        RaceAuthorshipRestriction = M.data.RaceAuthorshipRestriction,
        RaceEditorShowOnlyEditable = M.data.RaceEditorShowOnlyEditable,
        ForceHud = M.data.ForceHud,
        GuestNicknames = M.data.GuestNicknames ~= false,
        -- real root cause of "toggling Freeroam/Voting settings visually reverts itself": both
        -- accordions' own $on("BJSendConfigData", ...) handlers fall back to `data.Freeroam || {}`
        -- / `data.Voting || {}` whenever their own key is missing from this payload, silently
        -- resetting every field back to its own hardcoded UI default (not the real saved value).
        -- This broadcast fires after ANY successful setConfig call anywhere on the server (M.set's
        -- success path pushes a full sendCache to every player unconditionally), not just a
        -- Freeroam/Voting one, so the reset could be triggered by something completely unrelated.
        -- Neither key was ever actually included here despite both accordions expecting to read
        -- them from this exact broadcast.
        Freeroam = M.data.Freeroam,
        Voting = M.data.Voting,
        Deliveries = M.data.Deliveries,
        RacePits = M.data.RacePits,
        -- SetConfig holders only (the server leaves it out of everyone else's cache)
        Discord = M.data.Discord,
    })
end

local function sendModelBlacklistToUI()
    extensions.core_jobsystem.create(function(job)
        -- Real, confirmed hitch (BJSpikeProfiler: this job at 26 ms / 37 MB allocated in one frame,
        -- every time the config window opened, followed by a GC pause of up to 112 ms): this used
        -- getAllVehicleConfigs, whose cached path deep-clones the WHOLE config table (every model
        -- with every config) - twice, once per car/truck filter - just to read each model's label.
        -- getAllVehicleLabels returns the same key -> label pairs from small prebuilt maps.
        local labels = beamjoy_vehicles.getAllVehicleLabels(job, { trailers = true, props = true })
        local models = {}
        for key, label in pairs(labels) do
            models[#models + 1] = { key = key, label = label }
        end
        table.sort(models, function(a, b) return a.label < b.label end)
        beamjoy_communications_ui.send("BJModelsBlacklist", {
            list = M.data.ModelBlacklist,
            models = models,
        })
    end)
end

local function sendWhitelistToUI()
    beamjoy_communications_ui.send("BJSendWhitelistData", {
        state = M.data.Whitelist ~= nil and M.data.Whitelist.Enabled,
        list = M.data.Whitelist and M.data.Whitelist.PlayerNames or {},
    })
end

local function sendCoreToUI()
    beamjoy_communications_ui.send("BJSendCoreData", M.core)
end

local function sendBroadcastToUI()
    beamjoy_communications_ui.send("BJSendBroadcastsData", { data = M.data.Broadcasts, langs = beamjoy_lang.langs })
end


M.onInit = onInit
M.onBJRequestCanSpawnVehicle = onBJRequestCanSpawnVehicle

M.retrieveCache = retrieveCache
M.sendConfigToUI = sendConfigToUI
M.sendModelBlacklistToUI = sendModelBlacklistToUI
M.sendWhitelistToUI = sendWhitelistToUI
M.sendCoreToUI = sendCoreToUI
M.sendBroadcastToUI = sendBroadcastToUI
M.sendGuestNicknamesToUI = sendGuestNicknamesToUI

return M
