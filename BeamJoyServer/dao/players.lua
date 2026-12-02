local M = {
    dependencies = { "dao_main" },
    path = "players",
}

local function onInit()
    -- getDbPath, not dbPath : dao_main may not be set up yet when this runs (onInit order is a hash's)
    local dir = dao_main.getDbPath() .. "/" .. M.path
    if not FS.Exists(dir) then FS.CreateDirectory(dir) end
end

--- Hardening : a player name becomes a file name here, and staff actions pass names straight from
--- the client. Anything that could leave the players folder is refused : a path separator, a drive
--- colon, or a name that is "." or ".." itself (".." inside a name, as in "John..Doe", can't leave
--- the folder without a separator, so it's allowed)
---@param playerName any
---@return boolean
local function isSafeName(playerName)
    return type(playerName) == "string" and #playerName > 0 and #playerName <= 64 and
        not playerName:find("[/\\:%c]") and playerName ~= "." and playerName ~= ".."
end

---@param playerName string
---@return BJSPlayerSaved?
local function get(playerName)
    if not isSafeName(playerName) then return nil end
    return dao_main.get(M.path .. "/" .. playerName .. ".json")
end

--- whether an account has this name, in any case (only accounts are saved, guests never are).
--- A guest's nickname mustn't be one : leaderboards are kept by name, so a guest called "Bob" put
--- times on the account Bob's entry (security review, the plugin API's website sync)
---@param playerName any
---@return boolean
local function nameExists(playerName)
    if type(playerName) ~= "string" then return false end
    local wanted = playerName:lower() .. ".json"
    for _, fileName in pairs(FS.ListFiles(dao_main.getDbPath() .. "/" .. M.path) or {}) do
        if type(fileName) == "string" and fileName:lower() == wanted then return true end
    end
    return false
end

--- the saved names `str` could mean, read the way services_players.getConnectedByName reads a name
--- for a connected player : the name typed exactly, else the one that is it in another case, else
--- every name holding it. Plain text, never a Lua pattern -- the same trap that lookup already fell
--- into once : a name with "-", "(", "[" or "%" in it is never found by a pattern match.
--- Only the folder's file names are read, never a record itself : this runs over every player the
--- server has ever saved, and a group lookup has no use for what is inside them.
---@param str any the name, or an insensitive part of one
---@return string[] names 1 : the player meant ; 0 or 2+ : nothing certain, and what to show
local function findNames(str)
    if type(str) ~= "string" or #str == 0 then return {} end
    local all = {}
    for _, fileName in pairs(FS.ListFiles(dao_main.getDbPath() .. "/" .. M.path) or {}) do
        if type(fileName) == "string" and fileName:lower():endswith(".json") then
            table.insert(all, fileName:sub(1, #fileName - 5))
        end
    end
    ---@param text string
    ---@return string[]
    local function lookup(text)
        local wanted, sameButCase, holding = text:lower(), {}, {}
        for _, name in ipairs(all) do
            if name == text then return { name } end
            local lower = name:lower()
            if lower == wanted then
                table.insert(sameButCase, name)
            elseif lower:find(wanted, 1, true) then
                table.insert(holding, name)
            end
        end
        return #sameButCase > 0 and sameButCase or holding
    end
    local names = lookup(str)
    -- "<name>" typed with its brackets, the way the usage lines write it
    local unwrapped = str:match("^<(.+)>$")
    if #names == 0 and unwrapped then names = lookup(unwrapped) end
    return names
end

---@return table<string, BJSPlayerSaved>
local function getAll()
    local res = {}
    for _, fileName in pairs(FS.ListFiles(dao_main.getDbPath() .. "/" .. M.path)) do
        if fileName:endswith(".json") then
            local playerName = fileName:gsub(".json$", "")
            res[playerName] = get(playerName)
        end
    end
    return res
end

---@param playerName string
---@param data BJSPlayerSaved
local function save(playerName, data)
    if not isSafeName(playerName) then
        return LogError(string.format("dao_players.save : refused the name %s", tostring(playerName)))
    end
    return dao_main.save(M.path .. "/" .. playerName .. ".json", data)
end

M.onInit = onInit

M.get = get
M.nameExists = nameExists
M.findNames = findNames
M.getAll = getAll
M.save = save

return M
