--- In-world editor for the plugins' arena types (server : services/pluginArenas.lua). Same shape as
--- infectedEditor.lua, except the point lists come from the type : one list per place the plugin
--- declared, spawns with a facing and spots with a radius. A type and one of its arenas are edited
--- at a time ; the arena's options and round settings are edited alongside.

local pointListEditor = require("ge/extensions/beamjoy/ui/pointListEditor")

local TEAMLESS_SPAWN = BJColor(.33, 1, .33, .8)
local TEAMLESS_SPOT = BJColor(1, .8, .2, .6)

---@class BJActivityEditorPluginArena: BJActivityEditor
local M = {
    ---@type string? the arena type being edited
    typeKey = nil,
    ---@type integer? the arena being edited ; nil for a new one not saved yet
    arenaId = nil,
    name = "",
    enabled = false,
    --- always on, for a type that offers it
    passive = false,
    options = {},
    settings = {},
    --- the arena's props, edited by the props editor (ui/propEditor.lua) as in infectedEditor.lua
    ---@type table[]
    props = {},
    blank = false,
}
---@type BJActivityEditorCommon?
local parent

local listEditor = pointListEditor.new({
    lists = {},
    events = {
        listsUpdate = "BJEditorPluginArenaListsUpdate",
        activeUpdate = "BJEditorPluginArenaActiveUpdate",
        select = "BJEditorPluginArenaSelect",
        create = "BJEditorPluginArenaCreate",
        delete = "BJEditorPluginArenaDelete",
        setToVehicle = "BJEditorPluginArenaSetToVehicle",
        teleportTo = "BJEditorPluginArenaTeleportTo",
        setRadius = "BJEditorPluginArenaSetRadius",
        snapToGround = "BJEditorPluginArenaSnapToGround",
        snapMethod = "BJEditorPluginArenaSnapMethod",
        setSnapToGround = "BJEditorPluginArenaSetSnapToGround",
        setSnapMethod = "BJEditorPluginArenaSetSnapMethod",
        requestState = "BJEditorPluginArenaRequestState",
    },
    isActive = function() return parent ~= nil and parent.activeEditor == M end,
    props = function() return M.props end,
})

---@param hex string?
---@param alpha number
---@return table?
local function hexColor(hex, alpha)
    local h = type(hex) == "string" and hex:match("^#(%x%x%x%x%x%x)$")
    if not h then return nil end
    return BJColor(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255,
        tonumber(h:sub(5, 6), 16) / 255, alpha)
end

--- the type's places as point lists
---@param t table
---@return BJPointListSpec[]
local function listsOf(t)
    local lists = {}
    for _, place in ipairs(t.places or {}) do
        local team = place.team and table.find(t.teams or {}, function(x) return x.id == place.team end)
        local spawns = place.kind == "spawns"
        lists[#lists + 1] = {
            key = place.id,
            -- not a locale key : the plugin's own label, which translate() hands back as is
            labelKey = place.label or place.id,
            color = hexColor(team and team.color, spawns and .8 or .6) or (spawns and TEAMLESS_SPAWN or TEAMLESS_SPOT),
            hasDir = spawns or nil,
            hasRadius = not spawns or nil,
            defaultRadius = place.radius,
            min = place.min,
            max = place.max,
        }
    end
    return lists
end

local function pushMeta()
    local types = table.map(beamjoy_pluginArena.types or {}, function(t)
        return { key = t.key, name = t.name, plugin = t.plugin }
    end)
    local t = beamjoy_pluginArena.getType(M.typeKey)
    beamjoy_communications_ui.send("BJEditorPluginArenaMetaUpdate", {
        types = types,
        typeKey = M.typeKey,
        type = t and {
            key = t.key, name = t.name, plugin = t.plugin, teams = t.teams, places = t.places,
            options = t.options or {}, defaults = t.defaults or {}, passive = t.passive,
        } or nil,
        arenas = table.map(M.typeKey and beamjoy_pluginArena.arenas[M.typeKey] or {}, function(a)
            return { id = a.id, name = a.name, enabled = a.enabled == true }
        end),
        arenaId = M.arenaId,
        isNew = M.arenaId == nil,
        blank = M.blank,
        name = M.name,
        enabled = M.enabled,
        passive = M.passive,
        options = M.options,
        settings = M.settings,
    })
end

--- loads one arena (or a blank new one) of the current type, dropping unsaved edits
---@param arena table?
---@param keepSelection boolean?
local function load(arena, keepSelection)
    M.blank = arena == nil
    arena = arena or {}
    M.arenaId = arena.id
    M.name = arena.name or ""
    M.enabled = arena.enabled == true
    M.options = table.clone(arena.options or {})
    M.settings = table.clone(arena.settings or {})
    M.passive = arena.passive == true
    M.props = table.clone(arena.props or {})
    listEditor.open(arena.places or {}, keepSelection)
    pushMeta()
end

--- switches to a type : its lists, and its first arena (or a blank)
---@param key string?
local function selectType(key)
    local t = beamjoy_pluginArena.getType(key) or (beamjoy_pluginArena.types or {})[1]
    M.typeKey = t and t.key or nil
    listEditor.setLists(t and listsOf(t) or {})
    load(t and (beamjoy_pluginArena.arenas[t.key] or {})[1] or nil)
end

local function onOpen(key)
    if not parent then return end
    if parent.activeEditor and parent.activeEditor ~= M then
        parent.activeEditor.onClose()
    end
    parent.activeEditor = M
    beamjoy_communications_ui.send("BJEditorChangeTool", gizmo.tool)
    local wanted = type(key) == "string" and key or M.typeKey
    local keepArena = wanted == M.typeKey and M.arenaId
    selectType(wanted)
    if keepArena and beamjoy_pluginArena.getArena(M.typeKey, keepArena) then
        load(beamjoy_pluginArena.getArena(M.typeKey, keepArena))
    end
end

--- a fresh cache landed (beamjoy_pluginArena's hook) : same as infectedEditor's onArenaChanged
local function onArenasChanged()
    if not parent or parent.activeEditor ~= M then return end
    local t = beamjoy_pluginArena.getType(M.typeKey)
    if not t then return selectType(nil) end
    if listEditor.isDirty() then return pushMeta() end
    local arena = M.arenaId and beamjoy_pluginArena.getArena(M.typeKey, M.arenaId)
    listEditor.setLists(listsOf(t))
    if arena then
        load(arena)
    elseif M.arenaId then
        load((beamjoy_pluginArena.arenas[M.typeKey] or {})[1])
    else
        load(nil)
    end
end

local function active()
    return parent ~= nil and parent.activeEditor == M
end

local function onPickType(key)
    if active() then selectType(key) end
end

local function onPickArena(id)
    if active() then load(beamjoy_pluginArena.getArena(M.typeKey, tonumber(id))) end
end

local function onNewArena()
    if not active() or not M.typeKey then return end
    load({ name = beamjoy_lang.translate("beamjoy.window.config.tabs.pluginArena.newName") })
    listEditor.markDirty()
end

local function onRemoveArena()
    if not active() then return end
    if not M.arenaId then
        return load((beamjoy_pluginArena.arenas[M.typeKey] or {})[1])
    end
    local deleted = M.arenaId
    beamjoy_pluginArena.delete(M.typeKey, deleted)
    load(table.find(beamjoy_pluginArena.arenas[M.typeKey] or {}, function(a) return a.id ~= deleted end))
end

---@param meta {name: string?, enabled: boolean?, options: table?, settings: table?}
local function onSetMeta(meta)
    if not active() or type(meta) ~= "table" then return end
    if type(meta.name) == "string" then M.name = meta.name:sub(1, 40) end
    if meta.enabled ~= nil then M.enabled = meta.enabled == true end
    if meta.passive ~= nil then M.passive = meta.passive == true end
    if type(meta.options) == "table" then M.options = meta.options end
    if type(meta.settings) == "table" then M.settings = meta.settings end
    -- no pushMeta : the UI has these already, and an echo would undo what's typed meanwhile
    listEditor.markDirty()
end

local function onSave()
    if not parent or not M.typeKey then return end
    local key = M.typeKey
    local places = {}
    for listKey, list in pairs(listEditor.getLists()) do
        places[listKey] = table.map(list, function(p)
            local out = math.roundPosRotDirUp(p)
            if p.radius then out.radius = p.radius end
            return out
        end)
    end
    beamjoy_pluginArena.save(key, {
        id = M.arenaId, name = M.name, enabled = M.enabled, passive = M.passive, props = M.props,
        places = places, options = M.options, settings = M.settings,
    })
    beamjoy_communications.addOneUseHandler("pluginArenaSaved", function(ok, err, id)
        if M.typeKey ~= key then return end
        if ok then
            M.arenaId = tonumber(id) or M.arenaId
            listEditor.clearDirty()
            pushMeta()
        else
            if M.arenaId then load(beamjoy_pluginArena.getArena(key, M.arenaId)) end
            toast.error(err or "Failed to save data")
        end
    end, 5000)
end

---@param activityEditor BJActivityEditorCommon
local function onInit(activityEditor)
    parent = activityEditor
    listEditor.onInit()
    beamjoy_communications_ui.addHandler("BJEditorPluginArenaOpen", onOpen)
    beamjoy_communications_ui.addHandler("BJEditorPluginArenaClose", parent.onClose)
    beamjoy_communications_ui.addHandler("BJEditorPluginArenaPickType", onPickType)
    beamjoy_communications_ui.addHandler("BJEditorPluginArenaPick", onPickArena)
    beamjoy_communications_ui.addHandler("BJEditorPluginArenaNew", onNewArena)
    beamjoy_communications_ui.addHandler("BJEditorPluginArenaRemove", onRemoveArena)
    beamjoy_communications_ui.addHandler("BJEditorPluginArenaSetMeta", onSetMeta)
    beamjoy_communications_ui.addHandler("BJEditorPluginArenaSave", onSave)
    beamjoy_communications_ui.addHandler("BJEditorPluginArenaMetaRequest", function()
        if active() then pushMeta() end
    end)
end

local function onClose()
    if parent and parent.activeEditor == M then listEditor.close() end
end

M.onInit = onInit
M.onClose = onClose
M.onBJClick = listEditor.onBJClick
M.onUpdate = listEditor.onUpdate
M.onBJEditorDeleteKey = listEditor.onDeleteKey
M.onBJPluginArenasChanged = onArenasChanged

return M
