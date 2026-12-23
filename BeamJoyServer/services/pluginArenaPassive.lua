--- Always-on arenas (direct request : "passive arenas") : a plugin's arena type that says it can be
--- passive has no lobby, countdown or round on the arenas staff switch to always-on. Every player
--- driving around takes part, and the plugin hears of their cars at the arena's spots
--- (services/pluginArenaWatch.lua : ArenaReached, ArenaMeasured).
---
--- Each one is a session of its own for the plugin (state "PASSIVE", ArenaPassive when it comes on
--- or changes, ArenaEnded when it goes), kept apart from the rounds. A player in another activity is
--- left out : their own game (beamjoy/pluginArenaMeasure.lua, which builds the same ids) says when they're free (it knows every activity).

local M = {
    dependencies = { "services_pluginArenas", "services_pluginArenaGrid", "communications_rx" },

    ---@type tablelib<string, table> sessionId -> session
    sessions = Table(),
    ---@type table<integer, true> the players taking part
    free = {},
}

---@param key string the type
---@param arenaId integer
---@return table?
local function find(key, arenaId)
    return M.sessions:find(function(s) return s.key == key and s.arenaId == arenaId end)
end

---@param session table
local function drop(session)
    M.sessions[session.id] = nil
    services_pluginArenaGrid.emit("ArenaEnded", session, { reason = "off" })
end

--- brings the sessions in line with the types and arenas there are now (either changed). A plugin
--- registering its type again hears of its arenas again
local function sync()
    local seen = {}
    for key, t in pairs(services_pluginArenas.types) do
        for _, arena in ipairs(services_pluginArenas.arenasOf(key)) do
            if services_pluginArenas.isPassive(t, arena) then
                local session = find(key, arena.id)
                if not session then
                    session = { id = string.format("passive:%s:%d", key, arena.id), passive = true, state = "PASSIVE", participants = Table() }
                    M.sessions[session.id] = session
                end
                seen[session.id] = true
                if session.typeRef ~= t or session.arenaRef ~= arena then
                    session.typeRef, session.arenaRef = t, arena
                    session.key, session.plugin, session.typeName = t.key, t.plugin, t.name
                    session.places, session.arena = t.places, arena
                    session.arenaId, session.arenaName = arena.id, arena.name
                    session.options = services_pluginArenas.optionValues(t, arena)
                    services_pluginArenaGrid.emit("ArenaPassive", session, { options = session.options,
                        places = services_pluginArenaGrid.placesOut(session) })
                end
            end
        end
    end
    for _, session in ipairs(M.sessions:values()) do
        if not seen[session.id] then drop(session) end
    end
end

--- the players taking part now
---@return integer[]
local function audience()
    local list = {}
    for id in pairs(M.free) do list[#list + 1] = id end
    table.sort(list)
    return list
end

---@param ctxt table
---@param free any
local function onFree(ctxt, free)
    if ctxt.senderID then M.free[ctxt.senderID] = free == true or nil end
end

local function onPlayerDisconnect(playerID)
    M.free[playerID] = nil
end

local function onInit()
    communications_rx.addHandler("pluginArenaPassiveFree", onFree)
end

M.onInit = onInit
M.onPlayerDisconnect = onPlayerDisconnect
M.sync = sync
M.audience = audience

return M
