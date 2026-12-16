--- Two independent, unrelated features:
---
--- 1) A nickname for GUESTS only (BeamMP accounts are back : a player logged in to one keeps
---    their account name, which is already stable). A guest's BeamMP name changes every time
---    their launcher restarts, so the nickname is what keeps their nametag and leaderboard
---    times under one name. (see communications/ui.lua's own onUIReady gating client-side,
---    windows/login on the Angular side) used as this player's DISPLAY identity everywhere this
---    mod's own UI shows a name (nametags.lua's own tag text, the player roster, race leaderboard
---    rows - see getIdentityKey for leaderboard, and players.lua's onBJRequestCache's own new
---    `displayName` field for nametags/roster) going forward. Deliberately NOT what anything
---    identity-critical still keys by: bans/mutes/permissions/vehicle ownership and BeamMP's own
---    native chat still use the raw connection playerName, completely unaffected by this. Also
---    explicitly NOT password-protected (a deliberate scope cut - see this feature's own request
---    thread): anyone can type anyone else's nickname and inherit their leaderboard history/tag,
---    same trust model as any LAN-party "just type a name" convention. Only prevents two people
---    CURRENTLY connected from colliding on the same nickname at once, and a nickname being an
---    account's name (a connected player's, or one saved : leaderboards are kept by name).
---
--- 2) A single `/login <password>` chat command covering both staff and owner, gated by two
---    independent shared passwords (one per tier) set from the server console (never in a chat
---    message or a config file a player could read). Tried against the owner password first,
---    then staff, so a password that happens to match both grants the higher tier. Grants the
---    real group, persisted exactly like any other group change (services_players.setGroup
---    already persists/broadcasts it) - there's deliberately no separate revocation command here;
---    use the existing `/bj group` or `/setgroup` to demote someone back down.

local M = {
    dependencies = { "dao_staffAuth", "dao_players", "services_players", "services_groups",
        "services_chatCommands", "services_consoleCommands", "services_chat", "services_lang",
        "services_config", "utils_sha", "communications_rx", "communications_tx" },

    NICKNAME_MIN = 2,
    NICKNAME_MAX = 24,

    --- /login : wrong passwords allowed before a lock, and how long the lock lasts (seconds)
    LOGIN_MAX_FAILS = 5,
    LOGIN_LOCK_SECONDS = 300,
    ---@type table<string, {fails: integer, lockedUntil: integer?}> index "name:<player>" and "ip:<address>"
    loginFails = {},
}

---@param nickname any
---@return string? cleaned nil if invalid
local function sanitizeNickname(nickname)
    if type(nickname) ~= "string" then return nil end
    nickname = nickname:trim()
    if #nickname < M.NICKNAME_MIN or #nickname > M.NICKNAME_MAX then return nil end
    -- reject control characters only ; otherwise deliberately permissive (this is just a display
    -- string used as a leaderboard key, not an identifier anything else parses)
    if nickname:find("%c") then return nil end
    -- no braces : shown in the game's toasts, which read "{{" as a template expression
    if nickname:find("[{}]") then return nil end
    return nickname
end

--- the host can turn guest nicknames off (Configuration > General). A nickname already taken
--- stays until its guest leaves, so nobody's name changes part way through a race
---@return boolean
local function nicknamesOn()
    return services_config.data.GuestNicknames ~= false
end

--- sets the sender's nickname (the login prompt, the "Change nickname" button, /nickname)
---@param ctxt BJSContext
---@param nickname any
---@return boolean ok, string result the nickname, or why not : "disabled" / "notGuest" / "invalidNickname" / "nicknameTaken"
local function setNickname(ctxt, nickname)
    -- guests only : an account's own name is already stable (direct request, accounts are back)
    if not nicknamesOn() then return false, "disabled" end
    if not ctxt.sender.guest then return false, "notGuest" end
    local clean = sanitizeNickname(nickname)
    if not clean then return false, "invalidNickname" end
    -- nobody connected goes by it, nickname or account name, in any case ; and no account that
    -- ever joined has it (security review : a guest called "Bob" put times on the account Bob's
    -- leaderboard entries, and a website showing them couldn't tell)
    local lower = clean:lower()
    local collision = services_players.players:any(function(p)
        return p.playerID ~= ctxt.senderID and (
            (type(p.identityNickname) == "string" and p.identityNickname:lower() == lower) or
            (type(p.playerName) == "string" and p.playerName:lower() == lower))
    end) or dao_players.nameExists(clean)
    if collision then return false, "nicknameTaken" end
    ctxt.sender.identityNickname = clean
    -- Real bug: a few places (vehicles.lua's own onVehicleSpawn, services_players.savePlayer)
    -- broadcast the raw live player object directly via "updatePlayer" instead of going through
    -- onBJRequestCache's own enrichment - which is where displayName used to be computed. The
    -- client's updatePlayer handler REPLACES its whole cached copy of this player with whatever
    -- arrives, so any of those raw broadcasts (e.g. the very next vehicle spawn) clobbered the
    -- nickname right back to the raw connection name. Stamping displayName directly onto the live
    -- object itself here means every broadcast path carries it correctly, not just the ones that
    -- happen to go through onBJRequestCache.
    ctxt.sender.displayName = clean
    -- refreshes every connected client's view of THIS player (their nametag/roster entry now
    -- shows the chosen nickname instead of the raw connection name), not just the sender's own
    services_players.sendCacheUpdate()
    -- also when it came from chat : the client remembers it for the next login prompt, and a
    -- login prompt still up is answered
    communications_tx.sendToPlayer(ctxt.senderID, "identityLoginResult", true, clean)
    -- e.g. a guest back on a new guest name, recognised by their nickname (raceGrid.lua raceRejoin)
    extensions.hook("onBJIdentityChanged", ctxt)
    return true, clean
end

--- the client asks before showing the nickname prompt : only guests get it, and only while
--- the host has nicknames on (its caches, which
--- carry the same flag, only come after the prompt)
---@param ctxt BJSContext
local function identityCheck(ctxt)
    if not ctxt.sender then return end
    communications_tx.sendToPlayer(ctxt.senderID, "identityGuest", ctxt.sender.guest == true and nicknamesOn())
end

---@param ctxt BJSContext
---@param nickname string
local function login(ctxt, nickname)
    if not ctxt.sender then return end
    local ok, result = setNickname(ctxt, nickname)
    if not ok then
        communications_tx.sendToPlayer(ctxt.senderID, "identityLoginResult", false, result)
    end
end

--- The identity key everything leaderboard-related should key entries by instead of the raw,
--- possibly-volatile BeamMP display name: the player's own chosen nickname once logged in, same
--- raw connection playerName as before otherwise (nothing changes for a player who skips login).
---@param playerID integer
---@return string?
local function getIdentityKey(playerID)
    local player = services_players.players:find(function(p) return p.playerID == playerID end)
    if not player then return nil end
    return player.identityNickname or player.playerName
end

--- what kind of name getIdentityKey gives for this player, saved with their leaderboard times
--- (the plugin API passes it on : a website showing only nicknamed players, direct request)
---@param playerID integer
---@return "nickname"|"guest"|"beammp"|nil
local function getIdentityKind(playerID)
    local player = services_players.players:find(function(p) return p.playerID == playerID end)
    if not player then return nil end
    if player.identityNickname then return "nickname" end
    return player.guest and "guest" or "beammp"
end

---@param ctxt BJSContext
---@param command BJChatCommand
local function chatUsage(ctxt, command)
    services_chat.directSend(ctxt.senderID,
        string.format("%s : %s -> %s",
            services_lang.get("chat.command.usage", ctxt.sender.lang),
            services_lang.get(command.commandKey, ctxt.sender.lang),
            services_lang.get(command.descKey, ctxt.sender.lang)),
        services_chat.COLORS.ERROR)
end

--- first group with staff == true, in configured order (default bundled groups: "mod") ; resolved
--- by flag rather than a hardcoded group name so a host who renamed/reordered the default groups
--- still gets sensible behavior
---@return string?
local function getStaffGroupName()
    local group = table.find(services_groups.data, function(g) return g.staff == true end)
    return group and group.name or nil
end

--- the single highest-ranked configured group (default bundled groups: "owner") ; same
--- rename-tolerant reasoning as getStaffGroupName
---@return string?
local function getOwnerGroupName()
    local group = services_groups.data[#services_groups.data]
    return group and group.name or nil
end

-- Security fix : /login took any number of guesses, so a script could keep trying the owner
-- password through chat. Wrong passwords are now counted per player name and per IP address
-- (rejoining under another name doesn't reset it), and lock /login for a while.

---@param ctxt BJSContext
---@return string[]
local function loginKeys(ctxt)
    local keys = { "name:" .. ctxt.sender.playerName }
    if type(ctxt.sender.ip) == "string" and #ctxt.sender.ip > 0 then
        keys[#keys + 1] = "ip:" .. ctxt.sender.ip
    end
    return keys
end

---@param keys string[]
---@param now integer
---@return boolean
local function loginLocked(keys, now)
    for _, key in ipairs(keys) do
        local f = M.loginFails[key]
        if f and f.lockedUntil and f.lockedUntil > now then return true end
    end
    return false
end

---@param keys string[]
---@param now integer
local function loginFailed(keys, now)
    for _, key in ipairs(keys) do
        local f = M.loginFails[key]
        -- a lock that ran out starts a new count
        if not f or (f.lockedUntil and f.lockedUntil <= now) then f = { fails = 0 } end
        f.fails = f.fails + 1
        if f.fails >= M.LOGIN_MAX_FAILS then f.lockedUntil = now + M.LOGIN_LOCK_SECONDS end
        M.loginFails[key] = f
    end
end

---@param ctxt BJSContext
---@param args string[] "<password...>"
---@param command BJChatCommand
local function chatLogin(ctxt, args, command)
    if #args < 1 then return chatUsage(ctxt, command) end
    local now = GetCurrentTime()
    local keys = loginKeys(ctxt)
    if loginLocked(keys, now) then
        return services_chat.directSend(ctxt.senderID,
            services_lang.get("chat.command.login.tooManyAttempts", ctxt.sender.lang),
            services_chat.COLORS.ERROR)
    end
    local auth = dao_staffAuth.get() or {}
    if not auth.staffHash and not auth.ownerHash then
        return services_chat.directSend(ctxt.senderID,
            services_lang.get("chat.command.login.notConfigured", ctxt.sender.lang),
            services_chat.COLORS.ERROR)
    end
    local password = table.join(args, " ")
    local hash = utils_sha.sha256(password)
    -- owner checked first : a password that happens to match both tiers (e.g. left identical by
    -- mistake) grants the higher one, never the lower
    local groupName
    if auth.ownerHash and hash == auth.ownerHash then
        groupName = getOwnerGroupName()
    elseif auth.staffHash and hash == auth.staffHash then
        groupName = getStaffGroupName()
    end
    if not groupName then
        loginFailed(keys, now)
        LogWarn(string.format("/login : wrong password from %s", ctxt.sender.playerName))
        return services_chat.directSend(ctxt.senderID,
            services_lang.get("chat.command.login.wrongPassword", ctxt.sender.lang),
            services_chat.COLORS.ERROR)
    end
    for _, key in ipairs(keys) do M.loginFails[key] = nil end
    -- InitContext() with no senderID => origin "cmd" => setGroup's own permission gate (which
    -- would otherwise require the CALLER to already have SetGroup) never triggers, same trick
    -- services_players.consoleGroup already relies on for the identical reason
    services_players.setGroup(InitContext(), ctxt.sender.playerName, groupName)
    services_chat.directSend(ctxt.senderID,
        services_lang.get("chat.command.login.success", ctxt.sender.lang):var({ group = groupName }))
end

--- /nickname <name> (or /nick) : direct request, the same change as the window's "Change nickname"
---@param ctxt BJSContext
---@param args string[] "<nickname...>"
---@param command BJChatCommand
local function chatNickname(ctxt, args, command)
    if #args < 1 then return chatUsage(ctxt, command) end
    local ok, result = setNickname(ctxt, table.join(args, " "))
    if ok then
        -- string.var substitutes with gsub, where a "%" in the nickname would be read as a capture
        return services_chat.directSend(ctxt.senderID,
            services_lang.get("chat.command.nickname.success", ctxt.sender.lang)
            :var({ nickname = (result:gsub("%%", "%%%%")) }))
    end
    local key = ({ notGuest = "chat.command.nickname.notGuest",
        nicknameTaken = "chat.command.nickname.taken",
        disabled = "chat.command.nickname.disabled" })[result] or "chat.command.nickname.invalid"
    services_chat.directSend(ctxt.senderID,
        services_lang.get(key, ctxt.sender.lang)
        :var({ min = M.NICKNAME_MIN, max = M.NICKNAME_MAX }),
        services_chat.COLORS.ERROR)
end

---@param args string[]
---@param printUsage fun()
---@param hashField "staffHash"|"ownerHash"
---@param successKey string
local function consoleSetPassword(args, printUsage, hashField, successKey)
    if not args[1] then return printUsage() end
    local password = table.join(args, " ")
    local auth = dao_staffAuth.get() or {}
    auth[hashField] = utils_sha.sha256(password)
    dao_staffAuth.save(auth)
    -- never echoes the password itself back to the console, only confirms it was set
    print(GetConsoleColor(CONSOLE_COLORS.FOREGROUNDS.LIGHT_GREEN) ..
        "\n" .. services_lang.get(successKey, services_config.data.Console.Lang) ..
        GetConsoleColor(CONSOLE_COLORS.STYLES.RESET))
end

---@param args string[]
---@param printUsage fun()
local function consoleSetStaffPassword(args, printUsage)
    consoleSetPassword(args, printUsage, "staffHash", "commands.bjstaffpassword.success")
end

---@param args string[]
---@param printUsage fun()
local function consoleSetOwnerPassword(args, printUsage)
    consoleSetPassword(args, printUsage, "ownerHash", "commands.bjownerpassword.success")
end

local function onInit()
    communications_rx.addHandler("identityLogin", login)
    communications_rx.addHandler("identityCheck", identityCheck)

    services_consoleCommands.register("staffpassword", "commands.bjstaffpassword.args",
        "commands.bjstaffpassword.desc", M.consoleSetStaffPassword)
    services_consoleCommands.register("ownerpassword", "commands.bjownerpassword.args",
        "commands.bjownerpassword.desc", M.consoleSetOwnerPassword)

    -- deliberately no `permissions` field : the entire point is that a player with NO permissions
    -- yet can use this to gain some, same as /help and /pm which are the only other two chat
    -- commands registered with no permission gate
    services_chatCommands.addCommand("login", "chat.command.login.desc", M.chatLogin,
        { commandKey = "chat.command.login.command" })
    -- no permission : guests only, checked in setNickname (an account player gets told why)
    services_chatCommands.addCommand("nickname", "chat.command.nickname.desc", M.chatNickname,
        { commandKey = "chat.command.nickname.command" })
    services_chatCommands.addCommand("nick", "chat.command.nickname.desc", M.chatNickname,
        { commandKey = "chat.command.nickname.command", hidden = true })
end

M.onInit = onInit

M.login = login
M.setNickname = setNickname
M.chatNickname = chatNickname
M.getIdentityKey = getIdentityKey
M.getIdentityKind = getIdentityKind

M.chatLogin = chatLogin
M.consoleSetStaffPassword = consoleSetStaffPassword
M.consoleSetOwnerPassword = consoleSetOwnerPassword

return M
