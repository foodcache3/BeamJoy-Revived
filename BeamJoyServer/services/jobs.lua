--- Background shell jobs for the server, and the file swaps that follow them.
---
--- BeamMP's plugin Lua has no HTTP client and no process API, so anything that downloads, unpacks
--- or packs runs as a small script written to disk and started detached : the server thread never
--- waits on it. The script's last act writes a status word to `job.done` in its work directory,
--- and that file is read once a second (onSlowUpdate). One job runs at a time, for everyone :
--- `busy()` is how a caller finds out.
---
--- Also here, because both the updater and the plugin installer need them : platform quoting, the
--- tool probes (a missing tool is looked for again next time, in case it was installed since), the
--- extraction commands, the wait for BeamMP's plugin hot reload to go quiet, and `swapIn`, which
--- puts downloaded copies in place with a backup and rolls everything back if a step fails.
---
--- This module deliberately knows nothing about BeamJoy versions, plugins or players : it uses no
--- other BJ module, only the globals BeamMP gives us.

local M = {
    --- seconds a background job may take, for callers that want the usual values
    SHORT_TIMEOUT = 60,
    LONG_TIMEOUT = 600,
    --- after an install, BeamMP's plugin hot reload works through every changed file under
    --- Resources/Server (a few hundred) and logs them : the wait ends once the server log has had
    --- no such line for HOT_RELOAD_QUIET seconds (at least HOT_RELOAD_SETTLE in all, at most
    --- HOT_RELOAD_MAX). Real bug : a fixed 8 s wait said "installed, restart" while it was still going
    HOT_RELOAD_SETTLE = 8,
    HOT_RELOAD_QUIET = 6,
    HOT_RELOAD_MAX = 180,
    --- the same, when the server log can't be read : a longer fixed wait
    HOT_RELOAD_NO_LOG = 45,

    ---@type {startedAt: integer?, timeout: integer?, settle: table?, onDone: fun(status: string)}? the running background job (or the wait for the hot reload)
    job = nil,
    --- tools found (a missing one is looked for again next time, in case it was installed since)
    ---@type table<string, true>
    tools = {},
}

-- PATHS, TOOLS ---------------------------------------------------------------------------------------

---@return boolean
local function isWindows()
    return package.config:sub(1, 1) == "\\"
end
M.isWindows = isWindows

---@param path string
---@return string
local function parent(path)
    return path:match("^(.*)/[^/]+$") or path
end
M.parent = parent

--- Resources/Server, the folder holding every plugin
---@return string
local function resourcesServer()
    return parent(BJSPluginPath)
end
M.resourcesServer = resourcesServer

--- Resources/Client, the folder holding the mods players download
---@return string
local function resourcesClient()
    return parent(resourcesServer()) .. "/Client"
end
M.resourcesClient = resourcesClient

--- the BeamMP server's own folder, the one holding Resources/ (and ServerConfig.toml)
---@return string
function M.serverRoot()
    return parent(parent(resourcesServer()))
end

--- a job's work directory, created if it isn't there : BeamJoyData/<name>
---@param name string
---@return string
local function workDir(name)
    local data = resourcesServer() .. "/BeamJoyData"
    if not FS.Exists(data) then FS.CreateDirectory(data) end
    local dir = data .. "/" .. name
    if not FS.Exists(dir) then FS.CreateDirectory(dir) end
    return dir
end
M.workDir = workDir

--- an argument quoted for the script's shell
---@param s string
---@return string
local function q(s)
    if M.isWindows() then return '"' .. s .. '"' end
    return "'" .. s:gsub("'", "'\\''") .. "'"
end
M.q = q

--- a path quoted for the script's shell (Windows' own separators there)
---@param s string
---@return string
local function qp(s)
    if M.isWindows() then return q((s:gsub("/", "\\"))) end
    return q(s)
end
M.qp = qp

local TOOL_PROBES = {
    curl = function() return "curl --version" end,
    powershell = function() return "powershell -NoProfile -NonInteractive -Command exit" end,
    unzip = function() return "unzip -v" end,
    zip = function() return "zip -v" end,
}

--- PowerShell (Windows) : .NET's own zip support, the way the mod analyzer does it (FS.ExtractTo)
local PS_PREFIX = 'powershell -NoProfile -NonInteractive -Command "try { ' ..
    'Add-Type -AssemblyName System.IO.Compression.FileSystem; '
local PS_SUFFIX = ' } catch { exit 1 }"'
--- pkg.zip -> extract/
M.UNZIP_WINDOWS = PS_PREFIX ..
    "[IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $PWD 'pkg.zip'), (Join-Path $PWD 'extract'))" ..
    PS_SUFFIX
--- extract/<the branch's folder>/BeamJoyClient -> BJ.zip (its contents at the zip's root). Each file
--- is added by hand with a "/" path : Windows PowerShell's ZipFile.CreateFromDirectory writes "\"
--- ones (real bug : the game found no mod script in such a BJ.zip, so BeamJoy never loaded)
M.BUILD_CLIENT_WINDOWS = PS_PREFIX ..
    "Add-Type -AssemblyName System.IO.Compression; " ..
    "$root = Get-ChildItem extract -Directory | Select-Object -First 1; " ..
    "$src = (Join-Path $root.FullName 'BeamJoyClient'); " ..
    "if (Test-Path BJ.zip) { Remove-Item BJ.zip }; " ..
    "$zip = [IO.Compression.ZipFile]::Open((Join-Path $PWD 'BJ.zip'), 'Create'); " ..
    "try { Get-ChildItem -LiteralPath $src -Recurse -File | ForEach-Object { " ..
    "$name = $_.FullName.Substring($src.Length + 1).Replace('\\', '/'); " ..
    "[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $_.FullName, $name) } } " ..
    "finally { $zip.Dispose() }" ..
    PS_SUFFIX

---@param name string
---@return boolean
local function hasTool(name)
    if M.tools[name] then return true end
    local probe = TOOL_PROBES[name]
    if not probe then return false end
    probe = probe() .. (M.isWindows() and " >NUL 2>&1" or " >/dev/null 2>&1")
    local ok, r = pcall(os.execute, probe)
    if ok and (r == true or r == 0) then
        M.tools[name] = true
        return true
    end
    return false
end
M.hasTool = hasTool

--- which of these tools aren't there (the caller builds the list : what's needed depends on the
--- platform and on what the job does)
---@param names string[]
---@return string[] missing tools
local function missingTools(names)
    local missing = {}
    for _, name in ipairs(names) do
        if not hasTool(name) then missing[#missing + 1] = name end
    end
    return missing
end
M.missingTools = missingTools

-- BACKGROUND JOBS -----------------------------------------------------------------------------------

---@return boolean a job (or a wait for the hot reload) is running
local function busy()
    return M.job ~= nil
end
M.busy = busy

--- runs a shell script in the background ; its last act writes a status word to job.done
---@param params {dir: string, windows: string[], sh: string[], timeout: integer, onDone: fun(status: string)}
--- `dir` is a work directory's name, not a path. `onDone` gets "ok", a failed step's name, or "timeout"
local function run(params)
    local dir = workDir(params.dir)
    -- emptied rather than deleted : BeamMP's plugin hot reload watches every file under
    -- Resources/Server and logs a warning for each one that disappears
    local done = io.open(dir .. "/job.done", "w")
    if done then done:close() end
    local scriptPath = dir .. (isWindows() and "/job.bat" or "/job.sh")
    local file = io.open(scriptPath, "w")
    if not file then
        return params.onDone("script")
    end
    local lines = isWindows() and params.windows or params.sh
    local header = isWindows() and { "@echo off", "cd /d " .. qp(dir) } or { "cd " .. qp(dir) .. " || exit 1" }
    file:write(table.concat(header, "\n") .. "\n" .. table.concat(lines, "\n") .. "\n")
    file:close()
    M.job = { startedAt = GetCurrentTime(), timeout = params.timeout, onDone = params.onDone, dir = dir }
    if isWindows() then
        os.execute('start "" /b cmd /c ' .. qp(scriptPath) .. " >NUL 2>&1")
    else
        os.execute("sh " .. qp(scriptPath) .. " >/dev/null 2>&1 &")
    end
end
M.run = run

--- BeamMP's own log (Server.log, in the server's folder : the one holding Resources)
---@return string[]
local function serverLogCandidates()
    return { parent(parent(parent(BJSPluginPath))) .. "/Server.log", "Server.log" }
end

--- a hot reload line : BeamMP's own wording, or any line naming a file of ours under Resources/Server
--- (whatever BeamMP's wording is in the version running)
---@param text string
---@return boolean
local function isHotReloadText(text)
    local lower = text:lower()
    return lower:find("hot%s*%-?%s*reload") ~= nil or
        text:find("BeamJoyServer[/\\]") ~= nil or text:find("BeamJoyServerHooks[/\\]") ~= nil or
        text:find("BeamJoyData[/\\]") ~= nil
end

--- one look at the server log for the wait after an install
---@param settle {log: string?, pos: integer?, startedAt: integer, quietSince: integer}
---@return boolean done
local function hotReloadSettled(settle)
    local now = GetCurrentTime()
    local elapsed = now - settle.startedAt
    if elapsed >= M.HOT_RELOAD_MAX then return true end
    local file = settle.log and io.open(settle.log, "rb")
    if not file then
        return elapsed >= M.HOT_RELOAD_NO_LOG
    end
    local size = file:seek("end")
    if size < settle.pos then settle.pos = 0 end -- a new log file
    if size > settle.pos then
        file:seek("set", settle.pos)
        -- the log can be big : at most the last 1 MB since the last look
        if size - settle.pos > 1048576 then file:seek("set", size - 1048576) end
        local text = file:read("*a") or ""
        settle.pos = size
        if isHotReloadText(text) then settle.quietSince = now end
    end
    file:close()
    return elapsed >= M.HOT_RELOAD_SETTLE and now - settle.quietSince >= M.HOT_RELOAD_QUIET
end

local function pollJob()
    local job = M.job
    if not job then return end
    if job.settle then
        -- waiting for the hot reload, not a script (see afterHotReload)
        if hotReloadSettled(job.settle) then
            M.job = nil
            local ok, err = pcall(job.onDone, "ok")
            if not ok then LogError("BeamJoy background job failed : " .. tostring(err)) end
        end
        return
    end
    local file = io.open(job.dir .. "/job.done", "r")
    local status = file and file:read("*a"):match("%a+")
    if file then file:close() end
    if not status and GetCurrentTime() - job.startedAt > job.timeout then status = "timeout" end
    if status then
        M.job = nil
        local ok, err = pcall(job.onDone, status)
        if not ok then LogError("BeamJoy background job failed : " .. tostring(err)) end
    end
end

--- clears the named leftovers in the work directory, then waits for BeamMP's plugin hot reload to
--- be done with them before `onDone` : it watches every file under Resources/Server, unpacked ones
--- included, logs a warning for each one deleted (a few hundred after an update) and only looks
--- every few seconds, so a message sent right away was buried under them (direct report). Done
--- means its lines in the server log have stopped (hotReloadSettled) : a fixed wait was too short
---@param dir string a work directory's name
---@param clear {dirs: string[], files: string[]}
---@param onDone fun()
local function afterHotReload(dir, clear, onDone)
    local windows, sh = {}, {}
    for _, d in ipairs(clear.dirs or {}) do
        windows[#windows + 1] = "if exist " .. qp(d) .. " rmdir /s /q " .. qp(d)
        sh[#sh + 1] = "rm -rf " .. q(d)
    end
    for _, f in ipairs(clear.files or {}) do
        windows[#windows + 1] = "if exist " .. qp(f) .. " del /q " .. qp(f)
        sh[#sh + 1] = "rm -f " .. q(f)
    end
    windows[#windows + 1] = "echo ok> job.done"
    sh[#sh + 1] = "echo ok > job.done"
    run({ dir = dir, windows = windows, sh = sh, timeout = M.SHORT_TIMEOUT, onDone = function()
        -- even if the clearing failed : what's left is only cleared by the next job.
        -- From here, only what the log gets next counts
        local now = GetCurrentTime()
        local settle = { startedAt = now, quietSince = now, pos = 0 }
        for _, candidate in ipairs(serverLogCandidates()) do
            local file = io.open(candidate, "rb")
            if file then
                settle.log, settle.pos = candidate, file:seek("end")
                file:close()
                break
            end
        end
        M.job = { settle = settle, onDone = onDone }
    end })
end
M.afterHotReload = afterHotReload

-- FILES ---------------------------------------------------------------------------------------------

---@param path string
---@return boolean
local function isFile(path)
    local file = io.open(path, "r")
    if file then file:close() end
    return file ~= nil
end
M.isFile = isFile

--- moves `from` to `to` (a folder or a file), replacing nothing
---@param from string
---@param to string
---@return boolean
local function move(from, to)
    local ok, res = pcall(FS.Rename, from, to)
    return ok and res ~= false and FS.Exists(to) and not FS.Exists(from)
end
M.move = move

--- puts downloaded copies in place : each current copy goes to its `saved` path first, and if a
--- step fails, everything moved so far goes back. An `optional` step whose new copy isn't there is
--- skipped. The caller creates the folder the `saved` paths are in, and checks the new copies are
--- what it asked for before calling this
---@param steps {current: string, new: string, saved: string, optional: boolean?}[]
---@return boolean ok, string? why it failed, boolean? everything really did go back
--- The third value matters : when it is false the rollback itself failed, so the tree is part way
--- through and the caller must not tell anyone that nothing was changed
local function swapIn(steps)
    local done = {}
    local function rollBack()
        local clean = true
        for i = #done, 1, -1 do
            local s = done[i]
            if s.placed and not move(s.current, s.new) then clean = false end
            if s.moved and not move(s.saved, s.current) then clean = false end
        end
        return clean
    end
    for _, s in ipairs(steps) do
        if not (s.optional and not FS.Exists(s.new)) then
            local entry = { current = s.current, new = s.new, saved = s.saved }
            done[#done + 1] = entry
            if FS.Exists(s.current) then
                if not move(s.current, s.saved) then
                    return false, "couldn't move " .. s.current .. " (is a file open?)", rollBack()
                end
                entry.moved = true
            end
            if not move(s.new, s.current) then
                return false, "couldn't put the new " .. s.current .. " in place", rollBack()
            end
            entry.placed = true
        end
    end
    return true
end
M.swapIn = swapIn

M.onSlowUpdate = pollJob

return M
