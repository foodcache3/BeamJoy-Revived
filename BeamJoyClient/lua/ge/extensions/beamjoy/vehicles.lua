local M = {
    -- "gameplay_walk" used to be in this list too, removed : nothing in this file (or anywhere
    -- else in the BJS codebase, confirmed by search) ever actually calls it, and force-preloading
    -- it this early (as part of this extension's own dependency chain, well before a server
    -- connection even exists) is the likely cause of a real reported bug: the unicycle/walking
    -- character spawns (BeamMP registers it fine) but its mesh (BeamMP's own "beamling" content,
    -- vehicles/unicycle/beammp_default.pc) fails to load, ONLY when this mod is loaded ; the exact
    -- same server+map worked with BJS unloaded. BeamMP's own client mod most plausibly configures
    -- gameplay_walk for its custom walking character on ITS OWN first load (e.g. a one-time
    -- onExtensionLoaded-style hook). Preloading it here, ahead of BeamMP's own init, would mean
    -- that hook fires (or is registered) too late to ever see it, leaving gameplay_walk in a
    -- vanilla, unpatched state when the player actually tries to walk. No other preloaded
    -- dependency here is referenced by BeamMP's own multiplayer character system, so this is the
    -- one specifically worth removing rather than the whole preload mechanism.
    preloadedDependencies = { "core_vehicles", "core_vehicle_partmgmt", "core_vehicleBridge" },
    dependencies = {},

    TYPES = {
        CAR = "Car",
        TRUCK = "Truck",
        TRAILER = "Trailer",
        PROP = "Prop",
        TRAFFIC = "Traffic",
    },
    WALKING = "unicycle",

    ---@type tablelib<integer, BJVehicle> index vid
    vehicles = Table(),

    modelTypeCache = {},
    ---@type table<string, boolean> model -> its jbeam loads (isModelLoadable), mods only
    loadableModels = {},

    --- edge case, real report: a ghost-state broadcast ("updateVehicleGhost") for someone else's
    --- vehicle can arrive on this client BEFORE that vehicle has finished syncing in locally (its
    --- own registerVehicle job is still polling MPVehicleGE.getVehicles() for it). The handler used
    --- to just silently drop the update when M.vehicles had no matching remoteVID yet, permanently
    --- ; nothing ever re-applied it once the vehicle actually showed up a moment later, leaving it
    --- visibly un-ghosted (and collidable) on this client while every other client had it correctly
    --- ghosted. Keyed by remoteVID (the same cross-client-stable ID the broadcast itself uses),
    --- latest-wins : registerVehicle consumes and clears its own entry the instant that vehicle
    --- finishes registering, same one-shot handoff pattern as a normal queued task.
    ---@type table<integer, boolean>
    pendingGhostStates = {},

    -- isAi(model) below only recognizes a model as AI-controlled traffic by its name containing
    -- "traffic" (e.g. simple_traffic, agent_traffic_eu2). Real bug: a traffic vehGroup can name a
    -- perfectly legitimate AI vehicle off a model that doesn't follow that convention at all (e.g.
    -- SimpleNG's SNG_120a, SNG_510, ...), which isAi() then misses entirely. registerVehicle then
    -- treats that spawn exactly like the local player spawning their own car: it doesn't set
    -- playerUsable=false, it force-exits free cam, unfreezes the player, and applies respawn
    -- protection to a car nobody is driving, and separately traffic.lua never sees mpVeh.isAi to
    -- add it to M.vehs, so its own spawn loop's "wait until this vid is tracked" check spins
    -- forever, leaking spawnLock=true and permanently wedging every future traffic setting change
    -- (reported symptoms: an orphaned traffic vehicle shows an orange "You" nametag, the loading
    -- overlay from that spawn never clears, and no traffic settings apply again afterward).
    -- Per-vid override for exactly this case: a spawner that knows a given vid IS meant to be AI
    -- traffic, regardless of what its model is named, calls M.markVehicleAsAi(vid) right after
    -- spawning it (before registerVehicle's own async job gets to classify it). Consumed (cleared)
    -- the moment registerVehicle reads it, since vids get reused across a session and a stale
    -- leftover entry would wrongly mark some unrelated future vehicle as AI.
    ---@type table<integer, boolean>
    forcedAiVids = {},
}
AddPreloadedDependencies(M)

---@param model string
---@return boolean
local function isAi(model)
    return type(model) == "string" and model:lower():find("traffic") ~= nil
end

---@param vid integer
local function markVehicleAsAi(vid)
    M.forcedAiVids[vid] = true
end

local function onInit()
    InitPreloadedDependencies(M)
    -- Settings > Vehicle > "Always take the driver's seat" : see ensureOwnVehicleDriver. The whole
    -- vehicle section is sent back to the settings page by beamjoy_particles.sendToUI, which has to
    -- send it whole because the page merges with a shallow Object.assign
    M.forceDriverSeat = localStorage.get(localStorage.GLOBAL_VALUES.FORCE_DRIVER_SEAT) == true
    beamjoy_communications_ui.addHandler("BJUserSettings", function(newSettings)
        local force = type(newSettings) == "table" and type(newSettings.vehicle) == "table" and
            newSettings.vehicle.forceDriverSeat
        if type(force) ~= "boolean" or force == M.forceDriverSeat then return end
        M.forceDriverSeat = force
        localStorage.set(localStorage.GLOBAL_VALUES.FORCE_DRIVER_SEAT, force)
    end)
    beamjoy_communications.addHandler("deleteVehicle", M.delete)
    beamjoy_communications.addHandler("explodeVehicle", M.explode)
    beamjoy_communications.addHandler("launchVehicle", M.launch)
    beamjoy_communications.addHandler("updateVehicleGhost", function(remoteVID, state)
        -- remoteVID is the SENDER's own vid, which is only meaningful as a lookup key in the
        -- sender's own local M.vehicles (each client assigns its own engine-local numeric vid per
        -- vehicle ; a vid reported by another client has no relation to this client's numbering
        -- for that same real vehicle). Matching on remoteVID instead: the cross-client-stable ID
        -- BeamMP itself assigns, mirrored into every client's own copy of that vehicle's record,
        -- is the same resolution pattern spectateAnotherRacer already uses for exactly this reason.
        -- Indexing M.vehicles[remoteVID] directly here (as if it were a local vid) was the actual
        -- root cause of "ghosted on my screen but not on theirs" : it almost always missed
        -- entirely (nil, mpVeh not found, remote copy never actually ghosted) or, worse, hit
        -- whatever unrelated vehicle happened to own that number locally.
        local mpVeh = M.vehicles:find(function(v) return v.remoteVID == remoteVID end)
        if mpVeh then
            M.setGhost(mpVeh.veh, state == true, true)
        else
            -- not synced on this client yet ; registerVehicle picks this back up and applies it
            -- the moment that vehicle actually finishes registering (see M.pendingGhostStates)
            M.pendingGhostStates[remoteVID] = state == true
        end
    end)
end

--- the game's own startup extensions (lua/ge/main.lua startupExtensions) : loaded once for the
--- whole game, in "manual" unload mode from the start
local NATIVE_STARTUP = { core_vehicles = true }

--- `InitPreloadedDependencies` puts these natives in "manual" unload mode, so they survive
--- in-session map changes. On our own teardown the ones the game loads per level go back to its
--- default ("auto"), and the game's normal level lifecycle takes over again.
---
--- Real bug: this used to UNLOAD them all. core_vehicles is one of the game's startup extensions,
--- never meant to be unloaded : once BeamJoy unloaded on "Exit level" (no Lua reload there),
--- everything depending on it went with it (the vehicle selector, the pause menu's providers,
--- ui_gridSelector...), freeroam_vehicleSwitchNotification errored on the missing global, and the
--- main menu logged unresolved dependencies on every extension load until a restart. The unload
--- was a guess at the "core/vehicle/manager.lua:360 'spawn' nil" console flood, whose real cause
--- was beamjoy_inputs leaving its wrappers in place (restoreResetInputs)
local function onExtensionUnloaded()
    table.forEach(M.preloadedDependencies, function(dep)
        if not NATIVE_STARTUP[dep] then
            setExtensionUnloadMode(dep, "auto")
        end
    end)
end

---@param vid integer
---@param callback fun(mpVeh: BJVehicle)?
local function registerVehicle(vid, callback)
    callback = callback or function() end
    local veh = be:getObjectByID(vid)
    if not veh then
        M.vehicles[vid] = nil
        return
    end
    core_jobsystem.create(function(job)
        local mpVeh
        repeat
            mpVeh = Table(MPVehicleGE.getVehicles())
                :find(function(v) return v.gameVehicleID == vid end)
            job.sleep(.01)
        until mpVeh and mpVeh.jbeam == veh.jbeam
        mpVeh = mpVeh or {} -- fail safe

        local owner
        while not owner do
            owner = beamjoy_players.players
                :find(function(p) return p.playerID == mpVeh.ownerID end)
            if not owner then job.sleep(.25) end
        end
        local vtype = M.getType(veh.jbeam)
        local aiVeh = isAi(veh.jbeam) or M.forcedAiVids[vid] == true
        M.forcedAiVids[vid] = nil -- consumed; see M.forcedAiVids' own doc for why this must not linger
        if aiVeh then
            veh.playerUsable = false
            veh.uiState = 0
        elseif not mpVeh.isLocal and veh.jbeam == M.WALKING then
            veh.playerUsable = false
        end
        -- another player's car : no seat figures. The game only seats this game's own players, and
        -- BeamMP doesn't pass seats on, so a figure in it was this player's own, seated by looking at
        -- it (focusVehicle / BeamMP's switching is be:enterVehicle) ; reported : "when leaving a car
        -- to enter walk mode, on other players screen, your unicycle appears but the occupant still
        -- remains in the vehicle"
        if not mpVeh.isLocal and gameplay_seatOccupants and gameplay_seatOccupants.setVehicleOccupantsEnabledOverride then
            pcall(gameplay_seatOccupants.setVehicleOccupantsEnabledOverride, vid, false)
        end
        M.vehicles[vid] = {
            vid = vid,
            serverVID = mpVeh.serverVehicleID,
            remoteVID = mpVeh.remoteVehID ~= -1 and mpVeh.remoteVehID or vid,
            ownerID = owner.playerID,
            ownerName = owner.playerName,
            tanks = {},
            veh = veh,
            jbeam = veh.jbeam,
            height = veh:getInitialHeight(),
            type = vtype,
            isVehicle = veh.jbeam ~= M.WALKING and
                not table.includes({ M.TYPES.TRAILER, M.TYPES.PROP }, vtype),
            isAi = aiVeh,
            spectators = Table(),
            isDeleted = mpVeh.isDeleted,
            isLocal = mpVeh.isLocal,
            isSpawned = mpVeh.isSpawned,
            protected = mpVeh.protected == "1",
        }

        -- a vehicle spawning WHILE a solo race's visual reversal is active (see
        -- M.soloGhostVisualReversed) needs to show translucent immediately too, same as every
        -- other already-tracked vehicle got when the reversal first turned on. Its own ghost
        -- flag never changes just because it spawned, so nothing else would ever apply this
        if M.soloGhostVisualReversed then
            M.applyDisplayAlpha(veh)
        end

        -- consume any ghost broadcast that arrived for this vehicle before it finished syncing in
        -- (see M.pendingGhostStates' own doc) ; not local's own vehicle, only ever tracked/sent for
        -- a REMOTE one, but checking unconditionally here is harmless (a local vid's remoteVID never
        -- has a pending entry, since setGhost only ever sends updateVehicleGhost for its own copy)
        local pendingGhostState = M.pendingGhostStates[M.vehicles[vid].remoteVID]
        if pendingGhostState ~= nil then
            M.pendingGhostStates[M.vehicles[vid].remoteVID] = nil
            M.setGhost(veh, pendingGhostState, true)
        end

        callback(M.vehicles[vid])
        extensions.hook("onBJVehicleInstantiated", vid)

        if owner and replay.replayPlayers[owner.playerName] then
            veh:disableCollision()
        end
    end)
end

local function onVehicleSpawned(vid)
    registerVehicle(vid, function(mpVeh)
        if mpVeh.isLocal then
            -- exempts the walking-mode "vehicle" (the unicycle) : the collada mesh-load error
            -- chased earlier turned out to be a red herring (confirmed present even in a working,
            -- BJS-absent test where the beamling was visible). The real, reported symptom is
            -- "I don't see my beamling in free cam," and this is the one piece of code in the
            -- whole mod that unconditionally forces the player OUT of free cam the instant ANY
            -- local vehicle spawns, including their own unicycle. Toggling walking mode while
            -- already in (or switching into) free cam specifically to look at yourself is a
            -- normal, expected thing to want to do, unlike spawning an actual car, where forcing
            -- the camera back onto it makes sense, forcing it away from a just-spawned walking
            -- character defeats the one thing free cam is useful for here.
            if mpVeh.jbeam ~= M.WALKING and camera.getCamera() == camera.CAMERAS.FREE then
                camera.toggleFreeCam()
            end
            local self = beamjoy_players.getSelf()
            if not mpVeh.isAi and self and self.froze then
                M.setFreeze(vid, false)
            end
            if not mpVeh.isAi and mpVeh.jbeam ~= M.WALKING then
                M.applyRespawnProtection(vid)
            end
        end
    end)
end

local function onVehicleSwitched(previousVID, newVID)
    if previousVID ~= -1 and M.vehicles[previousVID] then
        local v = M.vehicles[previousVID]
        if v.isLocal then
            if v.jbeam == M.WALKING then
                -- previously scheduled its own delayed deletion of the just-left unicycle here.
                -- Removed. Confirmed via a real captured crash (getting back in a car threw a
                -- FATAL LUA ERROR : "Attempted to call a function on an object that no longer
                -- exists", inside gameplay/walk.lua's getInVehicle -> setWalkingMode ->
                -- originalToggleWalkingMode, itself called from beammp/multiplayer.lua's own
                -- wrapped toggleWalkingMode) that BeamMP's OWN toggleWalkingMode flow already
                -- manages the previous unicycle's lifecycle (including deleting it) as part of
                -- switching back into a vehicle. This block's own independent, differently-timed
                -- deletion was racing that native cleanup, sometimes acting on (or leaving
                -- BeamMP's own code to act on) a unicycle object the other side had already torn
                -- down, which also lines up with a separately reported "unicycle mesh fails to
                -- load" symptom (a corrupted/leftover vehicle-ID state from a botched double
                -- deletion of a previous unicycle plausibly affecting a later one). The 50ms delay
                -- (its own comment already called out "to allow toggleWalk process to complete")
                -- was a workaround for this exact race, not a fix for it. Removing this
                -- redundant deletion outright, rather than tuning the delay further, so there's
                -- only ever one thing (the game's own flow) deleting a unicycle at all.
            else
                -- reset inputs except parking brake
                v.veh:queueLuaCommand([[
                    local parkingbrake = input.state.parkingbrake.val
                    input.init()
                    input.state.parkingbrake.val = parkingbrake
                ]])
            end
        end
        -- re-assert ghost translucency across the switch (BeamNG's own vehicle-focus handling can
        -- reset mesh alpha when a vehicle stops/starts being the active one). Unconditionally
        -- recomputed on BOTH sides of the switch now, not just when v.veh.ghost == "1" : under
        -- M.soloGhostVisualReversed, a non-ghosted OTHER vehicle also needs to show translucent,
        -- so "is this vehicle itself ghosted" alone isn't enough to decide anymore either
        M.applyDisplayAlpha(v.veh)
    end
    -- and the car being switched TO, which the previous side alone never covered. Under
    -- M.soloGhostVisualReversed the solid one is whichever car this client is actually driving
    -- (computeDisplayAlpha reads be:getPlayerVehicle(0) live), so a swap at the grid, a rejoin in
    -- another car or spectating someone mid-race left the new one translucent and the whole field
    -- translucent with it - exactly the "it's still me who looks ghosted" a collisions-off race
    -- was reported to show. Its own ghost flag doesn't change just because the camera moved, so
    -- nothing else was ever going to re-apply it
    local newVeh = newVID ~= -1 and M.vehicles[newVID] or nil
    if newVeh and newVeh.veh then M.applyDisplayAlpha(newVeh.veh) end
    -- and once more a moment later, for the whole field at once : this hook comes from the engine,
    -- and whether be:getPlayerVehicle(0) already answers the NEW car by the time it runs isn't
    -- ours to rely on. Only under the reversal, where that answer is what decides the look
    if M.soloGhostVisualReversed then
        async.delayTask(function() M.reapplyDisplayAlpha() end, 50, "bjGhostVisualAfterSwitch")
    end
    if newVID ~= -1 then
        local timeout = GetCurrentTimeMillis() + 2000
        async.task(function(job, ctxt)
            if ctxt.now >= timeout then return true end
            local v = M.getVehicle(newVID, true)
            if not v then return false end
            return v.remoteVID ~= nil
        end, function(job, ctxt)
            local v = M.getVehicle(newVID, true)
            if v and replay.replayPlayers[v.ownerName] then
                M.switchToNextVehicle()
                return
            end
            if v and (v.isLocal or v.remoteVID) then
                beamjoy_communications.send("updateCurrentVehicle",
                    v.remoteVID)
            else
                local currentVeh = M.getCurrent()
                if currentVeh and currentVeh.remoteVID ~= beamjoy_players.getSelf().currentVehicle then
                    beamjoy_communications.send("updateCurrentVehicle", currentVeh.remoteVID)
                elseif not currentVeh and beamjoy_players.getSelf().currentVehicle then
                    beamjoy_communications.send("updateCurrentVehicle")
                end
            end
            -- same re-assert as the previousVID side above
            if v then
                M.applyDisplayAlpha(v.veh)
            end
            -- the game claims a seat for this player in the hook above ; by now that claim (and
            -- the permission mode it fell back to) is in place to be checked
            M.ensureOwnVehicleDriver()
        end)
    else
        beamjoy_communications.send("updateCurrentVehicle")
    end
end

-- PreserveFuelOnReset (Freeroam) support ------------------------------------------------------
-- From old BeamJoy. Native vehicle reset (Ctrl+R) always refills every energy storage back to
-- spawn state - confirmed by reading the installed game's own `lua/vehicle/main.lua`:
-- `onVehicleReset(retainDebug)` ("called when the user pressed I") is a genuine engine-invoked
-- callback fired uniformly for every reset type, and it calls `energyStorage.reset()` (among many
-- others) unconditionally, with no vanilla way to opt it out.
--
-- Earlier version tried to work around that from the outside: keep a rolling snapshot (polled
-- every onSlowUpdate) and reapply it via `setEnergyStorageEnergy` the moment `onVehicleResetted`
-- fired. Real, confirmed bugs with that approach (direct reports): (1) resetting fast enough could
-- race past the restore and win, since there was always a window between the native refill and the
-- catch-up call ; (2) changing the vehicle's fuel via BeamNG's own tuning/config menu, then
-- resetting, silently reverted it back to the stale cached snapshot.
--
-- SECOND attempt tried skipping `energyStorage.reset()` entirely (stubbing it to `nop` around the
-- real reset call) instead of fighting it after the fact. **Two more real, confirmed bugs from
-- direct reports**: (1) setting the vehicle on fire (to deliberately burn fuel) kept draining fuel
-- forever after a reset, even once the fire itself was out - because `energyStorage.reset()`
-- ALSO does `damageTracker.setDamage("energyStorage", name, false)` per tank (confirmed by reading
-- the installed game's own source), clearing the "this tank is damaged/leaking" flag ; skipping
-- the whole function skipped that too, so the tank stayed marked as damaged/leaking indefinitely.
-- (2) tuning a smaller starting fuel amount, then resetting, left the vehicle acting as if it had
-- NO fuel despite the tank showing some - `energyStorage.reset()`'s second half re-registers every
-- powertrain device with its own energy storage (`device:registerStorage(storage.name)`), which
-- runs AFTER `powertrain.reset()` (unskipped, so it still ran and presumably cleared that
-- registration) in the real function's own order ; skipping `energyStorage.reset()` meant that
-- re-registration step never happened, silently severing the engine's own connection to its tank.
--
-- Fixed a third time, correctly this time: let the REAL, unmodified reset run in full (so damage
-- flags clear and powertrain devices re-register exactly like vanilla), and only overwrite the
-- resulting fuel AMOUNT afterward - synchronously, in the same Lua call, directly on each
-- storage's own `storedEnergy` field (the exact one-line assignment `setEnergyStorageEnergy`'s own
-- action handler uses, confirmed by reading `interactEnergyStorage.lua`, just done directly here
-- instead of through that action's own round-trip). Snapshotting immediately before calling the
-- real reset and restoring immediately after, both within the same synchronous call, leaves no
-- window for a second reset to race into and nothing ever goes stale, since the snapshot is always
-- taken fresh at the moment of THIS reset, not on a polling cadence.
--
-- The flag driving this is sent fresh every onSlowUpdate tick (cheap - one boolean, no vehicle
-- round-trip needed), along with the (idempotent) install itself - not just once at spawn. A reset
-- type that reconstructs the vehicle's own VE Lua environment from scratch (plausible for
-- `RELOAD`/`RELOAD_ALL` specifically) would silently wipe a one-time install with no way for this
-- GE side to know it needs re-sending ; re-sending it every tick self-heals from that instead.
local function pushResetPreserveFlags(v)
    local fr = beamjoy_config.data.Freeroam or {}
    -- a race with pits keeps it too, whatever the server's setting : the tanks are the pits' to fill
    -- (beamjoy_racePits.keepsFuel)
    local keep = fr.PreserveFuelOnReset == true or
        (beamjoy_racePits ~= nil and beamjoy_racePits.keepsFuel() == true)
    v.veh:queueLuaCommand(string.var([[
if not _bjResetPreserveInstalled then
    _bjResetPreserveInstalled = true
    _bjPreserveFuelOnReset = false
    local _bjOrigOnVehicleReset = onVehicleReset
    onVehicleReset = function(retainDebug)
        local fuelSnap
        if _bjPreserveFuelOnReset then
            fuelSnap = {}
            for name, storage in pairs(energyStorage.getStorages()) do
                fuelSnap[name] = storage.storedEnergy
            end
        end
        _bjOrigOnVehicleReset(retainDebug)
        if fuelSnap then
            for name, energy in pairs(fuelSnap) do
                local storage = energyStorage.getStorage(name)
                if storage then storage.storedEnergy = energy end
            end
        end
    end
end
_bjPreserveFuelOnReset={1}
]], { tostring(keep) }))
end

--- the reset-preserve flags sent now, not at the next tick (a race's countdown, before its first reset)
local function refreshResetPreserveFlags()
    M.vehicles:filter(function(v)
        return v.isLocal and not v.isAi and v.isVehicle
    end):forEach(pushResetPreserveFlags)
end

local function onVehicleDestroyed(vid)
    -- (the stale position mailbox a reused vehicle id inherited, which desynced remote unicycles,
    -- is cleared by BeamMP itself now : BeamMP/BeamMP#974)
    M.vehicles[vid] = nil
    M.ghostReasons[vid] = nil
    M.ghostRecoverForce[vid] = nil
    M.occupantMeshAlphas[vid] = nil
end

--- forward declaration : the queue's drain is defined far below (with the rest of the
--- snapshot resolver), but the end of onSlowUpdate below is what calls it. Without this the
--- call compiles as a global read, which is nil at runtime, and the error unwinds out of the
--- whole onSlowUpdate hook - BeamNG calls extension hooks unprotected, so everything after
--- it, in this module and in every module hooked after it, is skipped.
local drainSnapshotQueue

--- so a pre-warm that fails is one line in the log, not four a second for the session
local snapshotDrainFailed = false

local lastShut = {}
local function onSlowUpdate()
    -- speed and damage update process
    M.vehicles:filter(function(v) return v.isVehicle end)
        :forEach(function(v)
            v.veh:queueLuaCommand(string.var([[
                local sp = tostring(obj:getAirflowSpeed());
                obj:queueGameEngineLua("beamjoy_vehicles.updateVehAttribute('speed', {1}, "..sp..")");

                local dmg = serialize(beamstate.damage);
                obj:queueGameEngineLua("beamjoy_vehicles.updateVehAttribute('damages', {1}, "..dmg..")");
            ]], { v.vid }))
        end)

    -- keep each local, non-AI vehicle's own VE-side reset-preserve flags fresh (see
    -- INSTALL_RESET_PRESERVE_CMD's own doc comment above) - only the local player's own vehicles
    -- can ever be reset by this client, so only those need it
    M.vehicles:filter(function(v)
        return v.isLocal and not v.isAi and v.isVehicle
    end):forEach(pushResetPreserveFlags)

    -- shut vehicles engine process
    M.vehicles:filter(function(v)
        return v.isLocal and not v.isAi and v.isVehicle
    end):forEach(function(v)
        if v.veh.shut == "1" then
            M.setEngine(v.vid, false)
            if not lastShut[v.vid] then
                lastShut[v.vid] = true
            end
        elseif lastShut[v.vid] then
            M.setEngine(v.vid, true)
            lastShut[v.vid] = nil
        end
    end)

    -- a passenger presence in this player's own car takes their controls away with no way back
    -- (see ensureOwnVehicleDriver) : checked here so it can never outlast a second, whichever of
    -- the game's fallbacks produced it
    M.ensureOwnVehicleDriver()

    -- and the seat figures of that same car, against whatever outside this mod last wrote their
    -- mesh alphas (see verifyOccupantMeshes)
    M.verifyOccupantMeshes()

    -- LAST, and protected, deliberately : a couple of queued snapshot resolves
    -- (queueSnapshotResolve), so the frame that actually needs one has it cached already. Nothing
    -- above depends on this having run - it only pre-fills a cache - and it is the one piece of
    -- this tick with no deadline, so it goes after the work that has one.
    --
    -- It used to be the first statement here, unprotected, and when the call turned out to be nil
    -- the whole tick died with it four times a second : speed and damage polling, the
    -- reset-preserve flags, the engine-shut pass, and - because BeamNG runs extension hooks
    -- without a protected call of its own - the slow update of every module hooked after this one
    -- too, which is nearly all of them. Being last saves this module's own tick ; the xpcall is
    -- what keeps the throw from leaving `extensions.hook` and taking the others with it. The worst
    -- this can now cost is the resolve it meant to do early being paid at a start gate instead.
    --
    -- Logged once, not swallowed, and not repeated : a throw out of here is a fault in the code
    -- (the resolve's own failures are caught and warned about inside resolveParts), so it would
    -- otherwise say the same thing every 250 ms for the rest of the session - which is exactly how
    -- the nil call read in the log that reported it.
    local ok, err = xpcall(drainSnapshotQueue, debug.traceback)
    if not ok and not snapshotDrainFailed then
        snapshotDrainFailed = true
        LogError(string.format(
            "beamjoy_vehicles: the snapshot pre-warm failed, so a restricted race's own check pays "
            .. "for its resolve. Reported once : %s", tostring(err)))
    end
end

local lastCollisionsMode = nil

--- in a race, Hunter, Infected or Derby, as a player (lobby to end), not watching one
---@return boolean
local function inGame()
    for _, runner in ipairs({ beamjoy_raceRunner, beamjoy_hunterRunner, beamjoy_infectedRunner,
        beamjoy_derbyRunner, beamjoy_pluginArenaRunner }) do
        if runner and runner.session then return true end
    end
    return false
end

--- true while Freeroam.GhostNonRacers ghosts this player's cars (not in a game) : every car then
--- looks solid here, as with CollisionsMode "disabled" (a ghost hits nothing, so the see-through
--- look tells this player nothing). A player in a game still sees the ghosts see-through
M.ghostedOutsideGame = false

---@param ctxt TickContext
local function onServerTick(ctxt)
    if not ctxt.self then return LogWarn("Vehicle server tick => self not initialized") end
    -- "forced" is a hard admin override of everything CollisionsMode itself controls (zones,
    -- permanent-ghost, respawn protection). It does NOT touch the "race" reason below, which is
    -- driven independently by each race's own ghostOnCountdown setting, same as BJI's own
    -- solo-race permaGhost being separate from its global collision mode
    local collisionsMode = (beamjoy_config.data.Freeroam and beamjoy_config.data.Freeroam.CollisionsMode)
        or "ghosts"

    -- computeDisplayAlpha's own CollisionsMode == "disabled" special case can change WITHOUT any
    -- individual vehicle's own ghost boolean actually flipping (a vehicle already ghosted for
    -- "zone"/"respawn" stays ghosted either way when the mode changes). setGhost's early-return
    -- (`if (veh.ghost == "1") == state then return end`) would otherwise never re-touch that
    -- vehicle's alpha, leaving it stuck translucent (or opaque) until some unrelated ghost-state
    -- change happened to pass through. Detected here and force-reapplied to every currently-
    -- tracked vehicle at once, immediately. Same pattern setSoloGhostVisualReversed already uses
    -- for the identical class of problem.
    if collisionsMode ~= lastCollisionsMode then
        local wasDisabled = lastCollisionsMode == "disabled"
        local isDisabled = collisionsMode == "disabled"
        lastCollisionsMode = collisionsMode
        if wasDisabled ~= isDisabled then
            M.vehicles:forEach(function(mpVeh)
                M.applyDisplayAlpha(mpVeh.veh)
            end)
        end
    end
    -- Freeroam.GhostNonRacers (direct report : "non-racers are able to interfere with racers") :
    -- a car ghosted in BeamNG hits no car at all, so ghosting everyone outside a game is what keeps
    -- them off the players in one. Its own reason, beside CollisionsMode : "forced" doesn't clear it
    local ghostOutside = beamjoy_config.data.Freeroam and beamjoy_config.data.Freeroam.GhostNonRacers == true
        and not inGame() or false
    if ghostOutside ~= M.ghostedOutsideGame then
        M.ghostedOutsideGame = ghostOutside
        M.reapplyDisplayAlpha()
    end
    ctxt.self.vehicles:map(function(v)
        return M.vehicles[v.vid]
    end):filter(function(v) ---@param v BJVehicle
        return not v.isAi and v.jbeam ~= M.WALKING
    end):forEach(function(v) ---@param v BJVehicle
        M.setGhostReason(v.vid, "nonRacer", ghostOutside)
        if collisionsMode == "forced" then
            -- the comment above already claimed this clears respawn protection too, but the code
            -- never actually did. A vehicle mid-way through its post-spawn/reset "ghosts" timer
            -- when an admin switched to "forced" stayed ghosted until that timer separately
            -- expired on its own, despite "forced" meaning collisions should be on immediately
            M.setGhostReason(v.vid, "zone", false)
            M.setGhostReason(v.vid, "collisionsDisabled", false)
            M.setGhostReason(v.vid, "respawn", false)
            return
        end

        local inZone = false
        if #beamjoy_activity_manager.data.safeZones > 0 then
            local vPos = M.getVehiclePositionRotation(v.veh) + vec3(0, 0, v.veh:getInitialHeight() / 2)
            ---@param zone GizmoObject
            inZone = table.any(beamjoy_activity_manager.data.safeZones, function(zone)
                local right = zone.dir:cross(zone.up)
                local d = vPos - zone.pos
                local lx = d:dot(right)
                local ly = d:dot(zone.dir)
                local lz = d:dot(zone.up)
                return math.abs(lx) <= zone.scales.x * .5 and
                    math.abs(ly) <= zone.scales.y * .5 and
                    math.abs(lz) <= zone.scales.z * .5
            end)
        end
        M.setGhostReason(v.vid, "zone", inZone)
        M.setGhostReason(v.vid, "collisionsDisabled", collisionsMode == "disabled")
    end)
end

local function onVehicleResetted(vid)
    local mpVeh = M.vehicles[vid]
    if not mpVeh then return end
    -- a reset hands the car's meshes back at full alpha. Under the reversal (see
    -- M.soloGhostVisualReversed) ANOTHER player's car has to go see-through again, and its own
    -- ghost flag didn't change across the reset, so setGhost's early-return means nothing else
    -- would ever re-apply it : the others would quietly turn solid one by one as they respawned
    if M.soloGhostVisualReversed and mpVeh.veh then M.applyDisplayAlpha(mpVeh.veh) end
    if not mpVeh.isLocal or mpVeh.isAi then return end
    if mpVeh.veh.froze then
        M.setFreeze(vid, false)
    end
    if mpVeh.jbeam ~= M.WALKING then
        -- During an active race, raceRunner.lua's own reset-ghost handling (applied identically,
        -- local or remote, to every participant) already covers this reset with race-appropriate
        -- scope and a short, bounded duration. Skipping the general mechanism here specifically
        -- avoids stacking a SECOND, much longer (host-configurable, ~10s by default) ghost reason
        -- on top of it -- this general "respawn" reason has no race-awareness at all, and letting
        -- it run in parallel would still let a mid-race resetter phase through real racing
        -- opponents for however long RespawnGhostTimeout is configured, defeating the entire point
        -- of scoping the race-specific fix tightly in the first place.
        -- the whole session, grid and countdown included (direct report : the grid teleport is a
        -- reset too, and this ghosted racers through the start with the race's own "ghost on
        -- countdown" off) : the race's own ghost options decide there
        local session = beamjoy_raceRunner and beamjoy_raceRunner.session
        local racing = session and (session.state == "GRID" or session.state == "COUNTDOWN" or
            session.state == "RACE")
        if not racing then
            M.applyRespawnProtection(vid)
        end
    end
end

---@param req RequestAuthorization
---@param model string
---@param config string?
--- the two spawn permissions this hook asks about, answered at most once a frame.
---
--- The vehicle selector calls the hook once per GRID TILE (ui_vehicleSelector_general.passesFilters,
--- wrapped in beamjoy/../vehicleSelector.lua) : 1572 tiles on a stock install, so one grid build or
--- one keystroke in its search box used to run 3144 permission evaluations, and hasAllPermissions
--- is not a lookup - each call reads the nickname, resolves the player's group, allocates a
--- varargs Table plus a closure for :every(), and linear-scans that group's permission list. The
--- profiler measured 23.6 ms of hook time in the single frame that builds the grid.
---
--- Both answers are the same for every tile, and neither can change within a frame, so they are
--- read once and reused. The cache is keyed on the millisecond clock rather than held
--- indefinitely, so a rank change still reaches the selector on its next rebuild ; the server
--- enforces spawn permissions independently on the actual spawn either way.
local permsCacheMs, cachedCanSpawnTrailers, cachedCanSpawnProps = -1, false, false
local function onBJRequestCanSpawnVehicle(req, model, config)
    local nowMs = GetCurrentTimeMillis()
    if nowMs ~= permsCacheMs then
        permsCacheMs = nowMs
        cachedCanSpawnTrailers = beamjoy_permissions.hasAllPermissions(nil, BJ_PERMISSIONS.SpawnTrailers)
        cachedCanSpawnProps = beamjoy_permissions.hasAllPermissions(nil, BJ_PERMISSIONS.SpawnProps)
    end
    local canSpawnTrailers, canSpawnProps = cachedCanSpawnTrailers, cachedCanSpawnProps
    if not M.allVehicleConfigs then
        M.getAllVehicleConfigs()
    end
    if not canSpawnTrailers and M.allTrailerConfigs[model] then
        req.state = false
    elseif not canSpawnProps and M.allPropConfigs[model] then
        req.state = false
    elseif not M.allVehicleConfigs[model] and
        not M.allTrailerConfigs[model] and
        not M.allPropConfigs[model] and
        model ~= M.WALKING then
        -- was `not model == M.WALKING`, which Lua parses as `(not model) == M.WALKING` (unary
        -- `not` binds tighter than `==`). `model` is always a non-nil string here, so `not model`
        -- is always `false`, and `false == "unicycle"` is always false regardless of what `model`
        -- actually is. That silently made this entire branch dead code : req.state = false could
        -- never fire here for ANY model, not just the walking exemption it was trying to carve
        -- out, so a genuinely unknown/unlisted model was never actually being rejected by this
        -- check at all. Coincidentally harmless for `model == M.WALKING` specifically (both the
        -- broken and correct forms evaluate to false there, which is why this wasn't what was
        -- blocking unicycle spawning), but a real hole for everything else.
        req.state = false
    end
end

local function onBJVehicleModChanged()
    local allModels = beamjoy_vehicles.getAllVehicleConfigs(nil,
        { cars = true, trucks = true, trailers = true, props = true, forced = true })
    beamjoy_vehicles.vehicles:filter(function(v) ---@param v BJVehicle
        -- Find owned and invalid vehicles
        return v.isLocal and not v.isAi and
            v.jbeam ~= beamjoy_vehicles.WALKING and
            not allModels[v.jbeam]
    end):forEach(function(v) ---@param v BJVehicle
        beamjoy_vehicles.delete(v.vid)
    end)
end

---@param jbeam string
---@return string
local function getType(jbeam)
    if M.modelTypeCache[jbeam] then
        return M.modelTypeCache[jbeam]
    end

    if not M.allVehicleConfigs then
        M.getAllVehicleConfigs()
    end

    local finalType
    if M.allVehicleConfigs[jbeam] then
        finalType = M.allVehicleConfigs[jbeam].Type
    elseif M.allTrailerConfigs[jbeam] then
        finalType = M.allTrailerConfigs[jbeam].Type
    elseif M.allPropConfigs[jbeam] then
        finalType = M.allPropConfigs[jbeam].Type
    end
    M.modelTypeCache[jbeam] = finalType
    return finalType
end

---@param vid integer
---@param light boolean?
---@return BJVehicle?
local function getVehicle(vid, light)
    local v = M.vehicles[vid]
    if v and not light then
        -- position and rotation stay fresh vectors on purpose : callers keep hold of them
        -- (derbyRunner's own stuck check holds a position from tick to tick as its anchor), so
        -- writing them in place would quietly turn a snapshot into a live reference
        v.position = M.writeVehiclePosition(v.veh, vec3())
        v.rotation = v.veh:getDirectionVector()
        -- the spectator set rebuilt inside the table this vehicle already carries. Filtering and
        -- mapping the player list into two new ones instead (each with a metatable of its own,
        -- each player run through a pcall'd closure twice) was the biggest per-frame allocator
        -- left in the mod : nametags.lua asks for this, refreshed, for every car it draws
        local specs = v.spectators
        if type(specs) ~= "table" then
            specs = Table()
            v.spectators = specs
        end
        table.clear(specs)
        local players = beamjoy_context.get().players
        if type(players) == "table" then
            for playerName, p in pairs(players) do
                if p.currentVehicle == v.remoteVID then specs[playerName] = true end
            end
        end
    end
    return v
end

---@param remoteVID integer
---@param withPosition boolean?
---@return BJVehicle?
local function getVehicleByRemoteID(remoteVID, withPosition)
    local mpVeh = Table(MPVehicleGE.getVehicles())
        :find(function(v) return v.remoteVehID == remoteVID end)
    if mpVeh then
        return getVehicle(mpVeh.gameVehID, not withPosition)
    end
end

--- getVehiclePositionRotation's position alone, written into a vector the caller already has
--- instead of returning fresh ones. For a caller that asks every rendered frame and keeps no
--- reference to the answer (raceRunner.lua's own gate-crossing test), where the five vectors the
--- expression below builds were pure per-frame garbage.
---@param veh NGVehicle
---@param out vec3 written in place
---@param up vec3? the vehicle's up vector, when the caller already has it
---@return vec3 out
local function writeVehiclePosition(veh, out, up)
    local ux, uy, uz
    if up then
        ux, uy, uz = up.x, up.y, up.z
    else
        -- three numbers, not a vector : a caller that asks every frame shouldn't be handed one
        -- more throwaway vec3 just to read its three fields and drop it again
        ux, uy, uz = veh:getDirectionVectorUpXYZ()
    end
    local half = veh:getInitialHeight() / 2
    local x, y, z = be:getObjectOOBBCenterXYZ(veh:getID())
    out:set(x - ux * half, y - uy * half, z - uz * half)
    return out
end

---@param veh NGVehicle
---@return vec3 pos, vec3 dir, vec3 up
local function getVehiclePositionRotation(veh)
    -- one piece of math for both (see writeVehiclePosition), same vectors out as always
    local up = veh:getDirectionVectorUp()
    return writeVehiclePosition(veh, vec3(), up), veh:getDirectionVector(), up
end

---@param veh NGVehicle
---@param pos vec3
---@param dir vec3?
---@param up vec3?
---@param options {cling: false?, autoEnterVehicle: true?, safe: false?, noReset: true?}?
local function setVehiclePositionRotation(veh, pos, dir, up, options)
    options = options or {}
    options.cling = options.cling ~= false -- default true
    options.autoEnterVehicle = options.autoEnterVehicle == true
    options.safe = options.safe ~= false   -- default true
    options.noReset = options.noReset == true

    if options.cling then
        pos.z = be:getSurfaceHeightBelow(pos + vec3(0, 0, 10))
    end
    if not dir then
        local _
        _, dir, up = M.getVehiclePositionRotation(veh)
    end

    local rot = quatFromDir(dir * -1, up)
    if options.noReset then
        local vehRot = quat(veh:getClusterRotationSlow(veh:getRefNodeId()))
        local diffRot = vehRot:inversed() * rot
        veh:setClusterPosRelRot(veh:getRefNodeId(), pos.x, pos.y, pos.z,
            diffRot.x, diffRot.y, diffRot.z, diffRot.w)
        veh:applyClusterVelocityScaleAdd(veh:getRefNodeId(), 0, 0, 0, 0)
    else
        veh:setPosRot(pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, rot.w)
        local center = rot * veh.initialNodePosBB:getCenter()
        local refnode = rot * veh:getInitialNodePosition(veh:getRefNodeId())
        local centerToRefnode = refnode - center
        pos = pos + centerToRefnode
        if options.safe then
            rot = rot * quat(0, 0, 1, 0)
            spawn.safeTeleport(veh, pos, rot, false)
        else
            veh:setPosRot(pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, rot.w)
            veh:resetBrokenFlexMesh()
        end
    end
end

---@class NGVehicleConfig
---@field label string
---@field custom boolean
---@field value integer?

---@class NGVehicleModel
---@field label string
---@field type string
---@field custom boolean
---@field paints table<string, NGPaint>
---@field configs table<string, NGVehicleConfig> index config_key
---@field preview string

--- whether a model's jbeam actually loads (a broken vehicle mod has no main part) ; only mods are
--- checked, the answer is kept. For the places that pick vehicles at random (traffic, the delivery
--- pool) : checking every installed mod up front, on every join, is what made joining slow.
--- The check parses the model's own folder plus /vehicles/common, so it costs a frame the first
--- time for each model ; call it from a job for many models.
---@param model string
---@return boolean
local function isModelLoadable(model)
    if type(model) ~= "string" then return false end
    local cached = M.loadableModels[model]
    if cached ~= nil then return cached end
    local ok = true
    local list = extensions.core_vehicles.getModel and extensions.core_vehicles.getModel(model)
    local md = list and list.model
    if md and md.aggregates and md.aggregates.Source and md.aggregates.Source.Mod then
        local jbeamIO = require('jbeam/io')
        ok = pcall(function()
            if not jbeamIO.getMainPartName(jbeamIO.startLoading({
                    string.var("/vehicles/{1}/", { model }),
                    "/vehicles/common/"
                })) then
                error()
            end
        end)
    end
    M.loadableModels[model] = ok
    return ok
end

---@param job NGJob?
---@param data {cars: boolean?, trucks: boolean?, trailers: boolean?, props: boolean?, traffic: boolean?, forced: boolean?}?
---@return table<string, NGVehicleModel> allConfigs index model_key
local function getAllVehicleConfigs(job, data)
    data = data or {}
    data.cars = data.cars ~= false
    data.trucks = data.trucks ~= false

    if not data.forced and M.allVehicleConfigs then
        -- cached data. Real, confirmed hitch (BJSpikeProfiler: 26 ms / 37 MB allocated in one frame
        -- opening the config window, then GC pauses up to 112 ms): this used to DEEP-clone the whole
        -- cached database (table.clone is a full deepcopy: every model with every config) on every
        -- call - twice for cars + trucks, cloning everything before filtering - even for callers that
        -- only look up one model (getConfigLabel, getAllPaints) or check `configs[model] ~= nil`.
        -- Now a new top-level map pointing at the SHARED cached model tables: callers must treat the
        -- model entries as read-only (every current caller does - lookups, or map/filter into new
        -- tables of their own). Written directly, not through table.assign, which is itself a
        -- recursive deep merge and would copy everything all over again.
        local configs = Table()
        local function addOfType(src, wantedType)
            for key, model in pairs(src or {}) do
                if wantedType == nil or model.Type == wantedType then configs[key] = model end
            end
        end
        if data.cars then addOfType(M.allVehicleConfigs, M.TYPES.CAR) end
        if data.trucks then addOfType(M.allVehicleConfigs, M.TYPES.TRUCK) end
        if data.trailers then addOfType(M.allTrailerConfigs) end
        if data.props then addOfType(M.allPropConfigs) end
        if data.traffic then addOfType(M.allTrafficConfigs) end
        return configs
    end

    local time = GetCurrentTimeMillis()
    local frameSkip = function()
        if job and GetCurrentTimeMillis() > time + 1 then
            job.sleep(.01)
            time = GetCurrentTimeMillis()
        end
    end

    -- data gathering
    local vehicles = {}
    local trailers = {}
    local props = {}
    local traffic = {}
    M.loadableModels = {}
    local vehs = extensions.core_vehicles.getVehicleList().vehicles
    for _, veh in ipairs(vehs) do
        if veh.model then
            local isVeh = true -- Truck | Car
            local isTraffic = veh.model.Type == M.TYPES.TRAFFIC and veh.model.key:lower():find("traffic")
            M.modelTypeCache[veh.model.key] = veh.model.Type
            if table.includes({ M.TYPES.TRAILER, M.TYPES.PROP }, M.modelTypeCache[veh.model.key]) or
                M.modelTypeCache[veh.model.key] == M.TYPES.TRAFFIC then
                isVeh = false
            end

            if table.includes({
                    M.WALKING,
                    "roof_crush_tester"
                }, veh.model.key) then
                -- do not use
                goto skipVeh
            end

            -- Mod vehicles are no longer test-loaded here (see isModelLoadable) : parsing every
            -- mod's jbeam files, each call rebuilding the game's part index from everything parsed
            -- so far, was the minute of lag after joining a server with many vehicle mods.

            local target
            if isVeh then
                target = vehicles
            elseif isTraffic then
                target = traffic
            elseif veh.model.Type == M.TYPES.TRAILER then
                target = trailers
            elseif veh.model.Type == M.TYPES.PROP then
                target = props
            end
            local brandPrefix = ""
            if veh.model.Brand then
                brandPrefix = veh.model.Brand .. " "
            end
            local yearsSuffix = ""
            if veh.model.Years and veh.model.Years.min then
                yearsSuffix = string.format(" (%s)", tostring(veh.model.Years.min))
            end

            target[veh.model.key] = table.clone(veh.model)
            table.assign(target[veh.model.key], {
                label = string.format("%s%s%s", brandPrefix, veh.model.Name, yearsSuffix),
                type = veh.model.Type,
                custom = veh.model.aggregates.Source.Mod,
                paints = target[veh.model.key].paints or {},
                configs = {},
                preview = veh.model.preview,
            })

            local configs = target[veh.model.key].configs
            for key, config in pairs(veh.configs) do
                if config.key then
                    local label = (config.Configuration or config.key):gsub("_", " ")
                    if not config.key:lower():endswith("_parked") then
                        configs[key] = table.clone(config)
                        table.assign(configs[key], {
                            label = label,
                            custom = not target[veh.model.key].custom and
                                config.Source ~= "BeamNG - Official",
                            value = config.aggregates and config.aggregates.Value or nil
                        })
                    end
                end
            end
            frameSkip()
        end
        ::skipVeh::
    end
    M.allVehicleConfigs = vehicles
    M.allTrailerConfigs = trailers
    M.allPropConfigs = props
    M.allTrafficConfigs = traffic

    -- LABELS

    M.allVehicleLabels = {}
    for model, d in pairs(vehicles) do
        M.allVehicleLabels[model] = d.label or model
    end
    frameSkip()
    M.allTrailerLabels = {}
    for model, d in pairs(trailers) do
        M.allTrailerLabels[model] = d.label or model
    end
    frameSkip()
    M.allPropLabels = {}
    for model, d in pairs(props) do
        M.allPropLabels[model] = d.label or model
    end
    frameSkip()
    M.allTrafficLabels = {}
    for model, d in pairs(traffic) do
        M.allTrafficLabels[model] = d.label or model
    end

    extensions.hook("onBJVehiclesCacheUpdate")

    data.forced = nil
    -- return cached data
    return M.getAllVehicleConfigs(job, data)
end

---@param job NGJob?
---@param data {cars: boolean?, trucks: boolean?, trailers: boolean?, props: boolean?, traffic: boolean?, forced: boolean?}?
---@return table<string, string>
local function getAllVehicleLabels(job, data)
    data = data or {}
    if data.forced or not M.allVehicleConfigs then
        M.getAllVehicleConfigs(job, { forced = true })
    end
    local labels = table.clone(M.allVehicleLabels)
    if job then job.sleep(.01) end
    if data.trailers then
        for k, v in pairs(M.allTrailerLabels) do
            labels[k] = v
        end
        if job then job.sleep(.01) end
    end
    if data.props then
        for k, v in pairs(M.allPropLabels) do
            labels[k] = v
        end
        if job then job.sleep(.01) end
    end
    if data.traffic then
        for k, v in pairs(M.allTrafficLabels) do
            labels[k] = v
        end
        if job then job.sleep(.01) end
    end
    return labels
end

---@param model? string
---@param withTechName? boolean
---@return string
local function getModelLabel(model, withTechName)
    model = model or M.getCurrentModel()
    if type(model) ~= "string" then
        return "?"
    end

    if not M.allVehicleConfigs then
        M.getAllVehicleConfigs()
    end

    local label
    if M.allVehicleLabels[model] then
        label = M.allVehicleLabels[model]
    elseif M.allTrailerLabels[model] then
        label = M.allTrailerLabels[model]
    elseif M.allPropLabels[model] then
        label = M.allPropLabels[model]
    elseif M.allTrafficLabels[model] then
        label = M.allTrafficLabels[model]
    end
    if label == model then
        return model
    elseif not withTechName then
        return label or "?"
    else
        return string.var("{1} - {2}", { model, label or "?" })
    end
end

---@param model string
---@param configKey string
---@return string
local function getConfigLabel(model, configKey)
    if type(model) ~= "string" or type(configKey) ~= "string" then
        return "?"
    end

    local modelData = M.getAllVehicleConfigs(nil,
        { trailers = true, props = true, traffic = true })[model] or {}
    return (modelData.configs and modelData.configs[configKey]) and
        modelData.configs[configKey].label or "?"
end

---@return BJVehicle?
local function getCurrent()
    local current = be:getPlayerVehicle(0)
    if current then
        return M.getVehicle(current:getID(), true)
    end
end

---@return BJVehicle?
local function getCurrentOwn()
    local current = getCurrent()
    return (current and current.isLocal) and current or nil
end

-- return the current vehicle model key
---@return string?
local function getCurrentModel()
    local current = getCurrent()
    return current and current.jbeam or nil
end

---@param vid integer
local function delete(vid)
    local veh = be:getObjectByID(vid)
    if veh then veh:delete() end
end

--- the vehicle selector's own "remove" on a car that isn't this player's (vehicleSelector.lua's
--- removeCurrent, behind its confirm) : asked of the server, the way the player list's own Delete
--- action asks, and NOT deleted here.
---
--- BeamMP only tells the server about a vehicle its client destroys when that vehicle is the local
--- player's own : MPVehicleGE's onVehicleDestroyed sends the 'Od' packet inside `if
--- vehicle.isLocal`, and for anyone else's car it just marks its own record isDeleted and returns.
--- So a local delete of another player's car takes it off THIS screen and nowhere else -- it goes
--- on living on the server, in its owner's game and on every other client, and nothing ever sends
--- it here again. Reported from a race as "a car that isn't on the client's screen but is on
--- everyone else's", and the car this is aimed at is exactly the one a spectator is looking at.
---
--- Through the server instead, the owner's own game does the deleting, so BeamMP tells everyone.
local function deleteCurrentOthersVehicle()
    ---@type NGVehicle?
    local current = be:getPlayerVehicle(0)
    local v = current and M.vehicles[current:getID()]
    if not v or v.isLocal or not v.ownerName or not v.remoteVID then return end
    beamjoy_communications.send("deleteVehicle", v.ownerName, v.remoteVID)
end

local function deleteCurrentOwnVehicle()
    ---@type NGVehicle?
    local current = be:getPlayerVehicle(0)
    if current and M.vehicles[current:getID()] and
        M.vehicles[current:getID()].isLocal then
        M.delete(current:getID())
    end
end

local function deleteOtherOwnVehicles()
    local own = M.vehicles:filter(function(v)
        return v.isLocal and not v.isAi
    end):keys()
    ---@type NGVehicle?
    local current = be:getPlayerVehicle(0)
    if current then
        own = own:filter(function(v) return v ~= current:getID() end)
    end
    own:forEach(M.delete)
end

---@param vid integer
---@param state boolean?
local function setFreeze(vid, state)
    local v = M.getVehicle(vid, true)
    if v and v.isLocal then
        if state == nil then
            state = v.veh.froze ~= "1"
        end
        local finalState = state and 1 or 0
        v.veh:queueLuaCommand(string.format("controller.setFreeze(%d)", finalState))
        v.veh:setDynDataFieldbyName("froze", 0, tostring(finalState))
    end
end

---@param vid integer
---@param state boolean
local function setEngine(vid, state)
    local v = M.getVehicle(vid, true)
    if v and v.isLocal then
        if state == nil then
            state = v.veh.shut == "1"
        end
        if state then
            v.veh:queueLuaCommand('controller.mainController.setStarter(true)')
        end
        v.veh:queueLuaCommand(string.format(
            "if controller.mainController.setEngineIgnition then controller.mainController.setEngineIgnition(%s) end",
            tostring(state)
        ))
        local wasForceShut = v.veh.shut == "1"
        v.veh:setDynDataFieldbyName("shut", 0, state and "0" or "1")
        if state and wasForceShut then
            core_jobsystem.create(function(job)
                job.sleep(1)
                v.veh:queueLuaCommand('controller.mainController.setStarter(true)')
            end)
        end
    end
end

---@param vid integer
---@param state boolean
---@param allLights boolean?
local function setLights(vid, state, allLights)
    local v = M.getVehicle(vid, true)
    if v and v.isLocal then
        local finalState = state == true and 1 or 0

        if finalState == 1 then
            v.veh:queueLuaCommand("electrics.setLightsState(1)")
            v.veh:queueLuaCommand("electrics.setLightsState(2)")
        else
            v.veh:queueLuaCommand("electrics.setLightsState(0)")
            if allLights then
                v.veh:queueLuaCommand(string.var("electrics.set_warn_signal({1})", { finalState }))
                v.veh:queueLuaCommand(string.var("electrics.set_lightbar_signal({1})", { finalState }))
                v.veh:queueLuaCommand(string.var("electrics.set_fog_lights({1})", { finalState }))
            end
        end
    end
end

local function focusVehicle(vid)
    local mpVeh = M.vehicles[vid]
    if mpVeh then
        be:enterVehicle(0, mpVeh.veh)
        if camera.getCamera() == camera.CAMERAS.FREE then
            camera.toggleFreeCam()
        end
    end
end

--- 0.40's seat occupants : what a player may do in the car they're in comes from their "presence"
--- (the game's own gameplay/seatOccupants.lua) -- a seat claim plus a permission mode of "driver",
--- "passenger" or "unrestricted". A passenger's driving inputs are masked out of the game's action
--- maps altogether (syncDrivingForPlayer -> applyDrivingActionMapMask), their driver camera is
--- hidden (syncPresenceCameras) and their figure sits in whichever seat was claimed.
---
--- Three of the game's own fallbacks land on "passenger", and all three were reported here ("I
--- can't steer or anything using my wheel or keyboard controls", "my occupant was in the passenger
--- seat for some reason", "not being able to switch to your own driver cam") :
---   * an UNSEATED presence -- the car's seat data isn't readable yet (every activity here spawns a
---     car and be:enterVehicle's it in the same tick), or the car has no occupant slots at all --
---     takes vehiclePresencePolicy.defaultUnseatedMode, which is "unrestricted" ONLY in gamestate
---     "freeroam". BeamMP sets the gamestate to "multiplayer" (MPCoreNetwork :
---     core_gamestate.setGameState('multiplayer', 'beammp', 'multiplayer')), so in a BeamMP session
---     every unseated presence is a PASSENGER instead.
---   * a seat claim whose slot can't be read back (getSeatPermissionMode's own fallback) is a
---     passenger too, even when the seat it claimed IS the driver's : the figure and the cameras
---     look right and the controls are simply dead.
---   * the driver's seat held by someone else -- a dummy occupant from the vehicle config's own
---     Occupants page, a claim left over -- hands the player a passenger seat instead
---     (selectAvailableSeat).
--- None of them has a way back : the game only recomputes a presence when it changes, and
--- re-entering the same car is a no-op (occupyPlayerVehicle returns early), so the car stays
--- undrivable until it's replaced.
---
--- Nobody else can drive this player's car here : BeamMP never hands another player the controls
--- and nothing in this mod seats an AI driver. A passenger mode in a car of this player's OWN is
--- therefore only ever one of the fallbacks above, so it's put back to "unrestricted", and a
--- passenger seat with the driver's seat free (or held by a dummy) is swapped for the driver's.
--- Another player's car is never touched : riding along in one as a passenger is exactly right.
---
--- Two more things this got wrong, both in the same live report ("right hand drive cars spawn
--- occupant + driver camera in back left seat") :
---   * requestEnterSeat refuses every seat SWITCH while the player can't leave their seat, and
---     canPlayerLeaveSeat is gameplay_walk.canSetWalkingMode -- false whenever "toggleWalkingMode"
---     is blocked in the action filter, which every game mode here does for its whole duration
---     (raceRunner, derbyRunner, hunterRunner, infectedRunner, busRun, delivery, playerPursuit).
---     In a race -- the one place that spawns a car and seats the player in the same tick -- the
---     swap could therefore never happen at all, and the player sat wherever the game's own claim
---     had landed. setOccupied is the primitive underneath requestEnterSeat, with no walking check
---     : it clears the player's other seats in that car, sets the presence (permissionOverride and
---     all), re-applies the meshes, re-syncs the driving action maps and moves the camera, which is
---     the whole job here.
---   * the mode was then put to "unrestricted" whether or not the seat had actually moved, and the
---     next run bailed on `permissionMode ~= "passenger"`. One failed attempt and the wrong seat
---     was permanent. The seat is now checked on its own, whatever the mode says, and only a mode
---     that's really wrong is written.
---
--- the seat the game itself calls this car's driver's, read the way gameplay/seatOccupants.lua's
--- own getDriverSeatId reads it : the slot that declares the mode, else the side the driver camera
--- sits on (which is what makes a right-hand-drive car's "FR" its driver's seat). Straight from the
--- vehicle's data rather than through getSeats, which rebuilds the whole parts tree and copies
--- every seat's action maps : this is asked once a second, in a car that's almost always fine.
--- nil when the car has no seat system at all, or when the camera's side names a seat this car
--- doesn't have : nothing to put right either way
---@param vid integer
---@return string?
local function ownDriverSeat(vid)
    local data = core_vehicle_manager and core_vehicle_manager.getVehicleData(vid)
    local slots = data and data.vdata and data.vdata.occupantSlotsById
    if type(slots) ~= "table" or not next(slots) then return end
    for seatId, slot in pairs(slots) do
        if type(slot) == "table" and slot.defaultPermissionMode == "driver" then return seatId end
    end
    local okCam, _, rightHandDrive = pcall(core_camera.getDriverDataById, vid)
    local side = (okCam and rightHandDrive) and "FR" or "FL"
    return slots[side] and side or nil
end

--- the last state logged below, so a correction that can't be made doesn't say so every second
local lastDriverFix
--- Settings > Vehicle > "Always take the driver's seat", off by default (FORCE_DRIVER_SEAT).
---
--- 0.40's occupant system lets a player sit anywhere, and walking up to a particular door and
--- pressing enter seats them at THAT door on purpose. Running this every slow update overrode that
--- choice a quarter of a second later, in their own car, whether or not they meant it -- so it is
--- now something a player opts into rather than something done to them.
---
--- Off, a passenger claim in your own car is still awkward inside a game mode : a passenger
--- presence takes the driving action maps away, and seat switching is refused for as long as
--- `toggleWalkingMode` is blocked in the action filter, which every mode here does for its whole
--- duration. That is a trap of our own making and wants fixing on its own terms (let the player
--- change seats inside their car while still being unable to walk away from it) rather than by
--- overriding every claim ; this toggle is the stopgap until then.
local function ensureOwnVehicleDriver()
    if not M.forceDriverSeat then return end
    local seats = gameplay_seatOccupants
    if not seats or not seats.getPlayerPresence or not seats.setPlayerPermissionMode then return end
    local own = M.getCurrentOwn()
    if not own or own.isAi or own.jbeam == M.WALKING then return end
    local ok, presence = pcall(seats.getPlayerPresence, 0)
    if not ok or type(presence) ~= "table" or presence.vehicleId ~= own.vid then return end

    local driverSeatId = ownDriverSeat(own.vid)
    -- seated, but not where this player's own car has to seat them. Checked whatever the permission
    -- mode says : a claim that landed on another seat with a mode that still drives (the rear-seat
    -- report above) was invisible here before. An unseated presence has no seat to be wrong
    local wrongSeat = driverSeatId ~= nil and presence.seatId ~= nil and presence.seatId ~= driverSeatId
    local wrongMode = presence.permissionMode == "passenger"
    if not wrongSeat and not wrongMode then
        lastDriverFix = nil
        return
    end

    -- only now, and only for the one seat : who holds it decides whether it can be taken at all
    local heldByDummy, heldByOther = false, false
    if wrongSeat and seats.getSeats then
        local okSeats, list = pcall(seats.getSeats, own.vid)
        for _, seat in ipairs(okSeats and type(list) == "table" and list or {}) do
            if seat.seatId == driverSeatId then
                heldByDummy = seat.occupied and seat.occupantType == "dummy" or false
                heldByOther = seat.occupied and not heldByDummy and seat.player ~= nil and
                    seat.player ~= 0 or false
                break
            end
        end
    end
    if heldByOther then wrongSeat = false end -- another local player's (split screen) : left as it is

    local moved = false
    if wrongSeat then
        if heldByDummy and seats.clearOccupied then
            pcall(seats.clearOccupied, own.vid, driverSeatId)
        end
        if seats.setOccupied then
            local okSet, done = pcall(seats.setOccupied, own.vid, driverSeatId, 0, nil, "unrestricted")
            moved = okSet and done == true
        end
        if not moved and seats.requestEnterSeat then
            -- the game's own path, for whatever setOccupied refuses (a seat claimed between the
            -- read above and here) : it works wherever the player may leave their seat
            local okReq, done = pcall(seats.requestEnterSeat, own.vid, driverSeatId, 0)
            moved = okReq and done == true
        end
    end
    -- after the seat, not before : taking a seat sets the mode from that seat's own slot, which is
    -- the fallback this is here to undo. permissionOverride sticks with it, so a later claim in
    -- this same car can't quietly go back to being a passenger either. A seat that moved carried
    -- the override with it, so this is only for a mode that's wrong on its own
    if wrongMode and not moved then
        pcall(seats.setPlayerPermissionMode, 0, "unrestricted")
    end

    local state = string.format("%d/%s/%s/%s", own.vid, tostring(presence.seatId),
        tostring(presence.permissionMode), tostring(moved))
    if lastDriverFix ~= state then
        lastDriverFix = state
        LogDebug(string.format(
            "beamjoy_vehicles : own vehicle %d, seat %s, mode %s : %s",
            own.vid, tostring(presence.seatId), tostring(presence.permissionMode),
            wrongSeat and (moved and ("moved to the driver's seat " .. tostring(driverSeatId)) or
                ("could NOT take the driver's seat " .. tostring(driverSeatId)))
            or "driving restored"))
    end
end

---@param jbeam string
---@return string
local function getLabelByModel(jbeam)
    if not M.allVehicleLabels then
        -- TODO optimization
        return jbeam
    end

    return M.allVehicleLabels[jbeam] or
        M.allTrailerLabels[jbeam] or
        M.allPropLabels[jbeam] or
        jbeam
end

---@param callback fun(mpVeh: BJVehicle)
local function waitForSpawn(callback)
    core_jobsystem.create(function(job)
        job.sleep(.2)
        local timeout = GetCurrentTimeMillis() + 20000

        local mpVeh = M.getCurrent()
        while ui_imgui.GetIO().Framerate < 5 or not mpVeh or
            not mpVeh.veh.damages or tonumber(mpVeh.veh.damages) > 100 do
            job.sleep(.01)
            mpVeh = mpVeh or M.getCurrent()
            if GetCurrentTimeMillis() >= timeout then
                LogError("waitForSpawn timed out")
                return
            end
        end

        callback(mpVeh)
    end)
end

---@param key string
---@param vid integer
---@param value any
local function updateVehAttribute(key, vid, value)
    if M.vehicles[vid] then
        M.vehicles[vid].veh:setDynDataFieldbyName(key, 0, tostring(value))
    end
end

---@param remoteVID integer
local function explode(remoteVID)
    local mpVeh = M.vehicles:find(function(v) return v.remoteVID == remoteVID end)
    if mpVeh then
        if mpVeh.isLocal then
            -- the game's own "Boom" (core/funstuff.lua explodeVehicle) : a strongly repelling
            -- point just under the car for a fifth of a second, then fire and every breakgroup
            -- broken, so the parts fly apart. The game puts that point on every object ; here only
            -- the exploded car gets it, so nobody else's car nearby is thrown about
            local veh = mpVeh.veh
            local halfExtents = veh:getSpawnWorldOOBB():getHalfExtents()
            local rot = quatFromDir(veh:getDirectionVector(), veh:getDirectionVectorUp())
            local localPoint = vec3(math.random() * .25 - .125, math.random() * .25 - .125, -halfExtents.z - .8)
            local worldPoint = rot * localPoint + veh:getPosition()
            local sizeFactor = math.max(halfExtents.x, halfExtents.y, halfExtents.z) / 3
            veh:queueLuaCommand(string.format("obj:setPlanets({%f, %f, %f, %d, %f})",
                worldPoint.x, worldPoint.y, worldPoint.z, 5, -30000000000000 * sizeFactor))
            veh:queueLuaCommand("fire.explodeVehicle()")
            veh:queueLuaCommand("beamstate.breakAllBreakgroups()")
            core_jobsystem.create(function(job, dtTable)
                local remaining = .2
                while remaining >= 0 do
                    remaining = remaining - ((dtTable and dtTable.dtSim) or .016)
                    job.sleep(0)
                end
                if M.vehicles[mpVeh.vid] then
                    veh:queueLuaCommand("obj:setPlanets({})")
                end
            end)
        else
            -- other players' copies : the fire only (the owner's game throws the parts, and the
            -- result syncs from there)
            mpVeh.veh:queueLuaCommand("fire.explodeVehicle()")
        end
    end
end

---@param remoteVID integer
local function launch(remoteVID)
    local mpVeh = M.vehicles:find(function(v) return v.remoteVID == remoteVID end)
    if mpVeh and mpVeh.isLocal then
        local angle = math.random() * 2 * math.pi
        local horizontalForce = 15
        local upwardForce = 40
        mpVeh.veh:applyClusterVelocityScaleAdd(mpVeh.veh:getRefNodeId(), 1,
            math.cos(angle) * horizontalForce, math.sin(angle) * horizontalForce, upwardForce)
    end
end

local function switchToNextVehicle()
    be:enterNextVehicle(0, 1)
end

--- several independent subsystems (safe zones, the server-wide CollisionsMode setting, race-grid
--- COUNTDOWN, spawn/reset protection) can each want a given vehicle ghosted at the same time.
--- routing every one of them through this single reason registry instead of each calling setGhost
--- directly means one subsystem clearing its own reason can never accidentally un-ghost a vehicle
--- another subsystem still legitimately wants hidden (the vehicle stays ghosted as long as ANY
--- reason is still active).
---@type table<integer, table<string, true>> vid -> set of active ghost reasons
M.ghostReasons = {}
--- vid -> true while a pending ghostRecover retry for that vehicle was scheduled with
--- `force`. setGhost is re-entered from onServerTick several times a second (its own
--- "nonRacer"/"zone"/"collisionsDisabled" reasons), always with force=nil, and each of
--- those used to REPLACE the pending retry task with a non-forced one -- so
--- applyRespawnProtection's timeout+3s force fallback was wiped within a tick of arming
--- itself and the vehicle went back to waiting on the full RespawnGhostDistance buffer
--- forever. Sticky per vehicle instead, cleared once it actually un-ghosts
M.ghostRecoverForce = {}

--- true while this client should render its OWN vehicle normally and every OTHER vehicle
--- translucent instead, reversed specifically for a solo race's full-duration ghost (see
--- raceRunner.lua's own COUNTDOWN/RACE-transition comments for why solo alone stays ghosted the
--- whole race), per direct request : a solo racer doesn't want to stare at their own half-
--- invisible car for an entire race, and every OTHER vehicle nearby genuinely can't stop them
--- (that's the whole point of the ghost), so flagging THOSE as the visually-odd ones reads better.
--- Same for a race with collisions off, whatever its size (see setGhostReason's "noCollisionRace").
--- Purely a local rendering choice. The real ghost/collision flag and its cross-client sync are
--- completely unaffected ; every OTHER client still sees this player's own vehicle as the
--- (correctly, per the real synced ghost flag) translucent one, exactly as before.
M.soloGhostVisualReversed = false

--- the car whose build photo is being taken, shown solid meanwhile (see setPhotoSubject)
---@type integer?
M.photoVID = nil

--- cars a game mode hides from this client outright : not drawn at all, rather than the ghost's
--- translucency (raceRunner.lua's hideOthers, a qualifying phase on an empty track). A rule, not
--- a look, so it beats every visual exemption in computeDisplayAlpha below, Settings > Visual's
--- "disable ghost transparency" included. Nothing here touches collisions : the mode that hides a
--- car is responsible for ghosting whoever can't see it
---@type table<integer, true>
M.hiddenVids = {}

---@param vid integer
---@param isGhosted boolean the vehicle's own real ghost/collision state, as already known by the
---caller (M.ghostReasons only ever tracks reasons for locally-owned vehicles, never a remote
---vehicle's ghost state, so this can't just be re-derived from it in general)
---@return number
local function computeDisplayAlpha(vid, isGhosted)
    -- hidden by a game mode (M.hiddenVids) : first, and with no exemption of its own. Every case
    -- below is about how a ghost should LOOK ; this one is the mode saying the car isn't there
    if M.hiddenVids[vid] then return 0 end
    -- Settings > Visual > Disable ghost transparency : everything solid, only the look changes
    if beamjoy_markerSettings and beamjoy_markerSettings.opaqueGhosts then return 1 end
    -- a car having its build photo taken : solid for the shot (see setPhotoSubject)
    if M.photoVID ~= nil and vid == M.photoVID then return 1 end
    -- CollisionsMode == "disabled" ghosts literally every vehicle, permanently, for as long as
    -- it's set. The translucency visual exists to flag a TEMPORARY, situational ghost (respawn
    -- protection, a safe zone, a race countdown), which stops meaning anything once it's just the
    -- server's permanent baseline state instead ; every vehicle staying translucent forever reads
    -- as a rendering bug, not useful information. Per direct request.
    local freeroam = beamjoy_config.data.Freeroam
    if freeroam and freeroam.CollisionsMode == "disabled" then return 1 end
    if M.ghostedOutsideGame then return 1 end
    if M.soloGhostVisualReversed then
        -- real bug, found from a live report ("ghosting doesn't seem to apply to traffic") : this
        -- used to check mpVeh.isLocal, which is BeamMP's own "not owned by a remote player" flag,
        -- true for every vehicle that exists on THIS client, not just the one actually being
        -- driven. Local AI traffic (each client spawns its own, never synced from another player)
        -- satisfies isLocal just as much as the racer's own car does, so every traffic vehicle was
        -- silently exempted from the translucent treatment right alongside it. Fixed by checking
        -- against the actual currently-controlled vehicle (be:getPlayerVehicle(0)) instead. The
        -- real "is this the racer's own car" question, which traffic can never satisfy.
        local current = be:getPlayerVehicle(0)
        return (current and current:getID() == vid) and 1 or 0.5
    end
    return isGhosted and 0.5 or 1
end

-- the game's seat occupant figures (gameplay/seatOccupants.lua's setOccupantMeshes)
local OCCUPANT_MESHES = { character_torso = true, character_head = true }

--- vid -> occupant mesh name -> the alpha applyDisplayAlpha last gave it : what the figures in a
--- car are SUPPOSED to look like, so a write by anything else can be noticed. Pruned by
--- onVehicleDestroyed, which is why it lives on M (see verifyOccupantMeshes)
---@type table<integer, table<string, number>>
M.occupantMeshAlphas = {}

--- sets a vehicle's transparency (computeDisplayAlpha), its seat occupants kept as the game has
--- them. Real bug (reported : "vehicle presets sometimes fill every slot with occupants") :
--- setMeshAlpha(alpha, "") reaches every mesh of the car, and the game hides an empty seat's
--- occupant figure by its alpha (0), so every ghost change or vehicle switch showed a figure in
--- every seat. The empty seats' figures are hidden again, the occupied ones follow the car's alpha ;
--- a car without the game's seats (no seat data, or not loaded yet) has every figure hidden, and
--- another player's car never shows one (registerVehicle : the game only seats this game's players)
---@param veh NGVehicle
---@param isGhosted boolean? the vehicle's ghost state, its "ghost" field when omitted
local function applyDisplayAlpha(veh, isGhosted)
    if isGhosted == nil then isGhosted = veh.ghost == "1" end
    local vid = veh:getID()
    local alpha = computeDisplayAlpha(vid, isGhosted)
    veh:setMeshAlpha(alpha, "")
    -- the figures can't be managed at all, or this car's part data isn't readable yet : whatever
    -- was expected of them is dropped rather than left to read as a drift forever
    if not gameplay_seatOccupants or not core_vehicle_manager then
        M.occupantMeshAlphas[vid] = nil
        return
    end
    local vehData = core_vehicle_manager.getVehicleData(vid)
    local vdata = vehData and vehData.vdata
    if not vdata then
        M.occupantMeshAlphas[vid] = nil
        return
    end
    local mpVeh = M.vehicles[vid]
    local figuresShown = settings.getValue("enableSeatOccupants", true) and not (mpVeh and mpVeh.isLocal == false)
    -- occupant part path -> whether its figure shows ; any other occupant figure : hidden
    local shown = {}
    for _, seat in ipairs(gameplay_seatOccupants.getSeats(vid) or {}) do
        if seat.partPath then shown[seat.partPath] = figuresShown and seat.occupied == true end
    end
    local written
    local function apply(meshData)
        if meshData.mesh and OCCUPANT_MESHES[meshData.originalMesh or meshData.mesh] then
            local meshAlpha = shown[meshData.partPath] and alpha or 0
            veh:setMeshAlpha(meshAlpha, meshData.mesh)
            written = written or {}
            written[meshData.mesh] = meshAlpha
        end
    end
    for _, flexbody in pairs(vdata.flexbodies or {}) do apply(flexbody) end
    for _, prop in pairs(vdata.props or {}) do apply(prop) end
    M.occupantMeshAlphas[vid] = written
end

--- the figures in this player's own car, put back when something outside this mod has moved them.
---
--- Real bug, reported twice over ("vehicle presets sometimes fill every slot with occupants", then
--- "when I spawn traffic, my vehicle fills with occupants") : an empty seat's figure is hidden by
--- nothing but its mesh alpha (setOccupantMeshes), and the game has several places that write a
--- blanket alpha over every mesh a car has, none of which puts the figures back afterwards - the
--- game's own occupant pass (applyVehicle) only ever runs on a spawn, a reset, a switch or a seat
--- change. Each of those writes therefore seats a person in every seat at once, and takes a
--- ghost's transparency with it :
---   * the traffic table, on both sides (gameplay/traffic/vehicle.lua's C:init, "force vehicle to
---     be visible", and traffic.lua's removeTraffic). This player's own car is taken in : traffic's
---     startup walks the scene for the player-driven cars (checkPlayer, "the player vehicle should
---     ideally be included in the traffic table at all times"), and does it again on every switch
---     and reset while traffic runs. Caught the instant it happens by the hooks below as well.
---   * the in-place vehicle editor (core/vehicle/inplaceEdit.lua), which the game's own parts and
---     preset UI drives : it hides every mesh to highlight a part, and leaving the mode ends on a
---     flat setMeshAlpha(1, ''). No hook, and no way to know a player went in there.
---   * the parts selector's x-ray fade (core/vehicle/partmgmt.lua's clearXrayState), and the
---     police and vehicle-pooling fades, which do the same to any car they reach.
---
--- Rather than chase each one (the list isn't ours, and can grow with any game update), the figures
--- are compared against what this mod last gave them and put back when they don't match. Only this
--- player's own car : every writer above either reaches nothing else, or fires a hook that already
--- covers it. One native read per occupant mesh of that one car per second, against the game's own
--- alphas, so a drift can never outlast a second whatever caused it.
local function verifyOccupantMeshes()
    local own = be:getPlayerVehicle(0)
    local expected = own and M.occupantMeshAlphas[own:getID()]
    if not expected then return end
    for mesh, meshAlpha in pairs(expected) do
        local ok, actual = pcall(own.getMeshAlpha, own, mesh)
        if ok and type(actual) == "number" and math.abs(actual - meshAlpha) > .01 then
            applyDisplayAlpha(own)
            return
        end
    end
end

--- the look of a car the game's traffic system just took into, or let go of, its traffic table :
--- both sides of it write a blanket mesh alpha over the car, which is one of the writers
--- verifyOccupantMeshes exists for (see its own doc for what that does to the seat figures and to
--- a ghost). Unlike the others this one has a hook, and it fires straight AFTER the write, so the
--- look is simply re-applied on the spot instead of waiting for the next check a second later.
---
--- Any car, not only this player's own : beamjoy_playerPursuit hands the traffic table other
--- players' cars too. It may not be tracked yet (registerVehicle waits on BeamMP's own list, and a
--- freshly spawned traffic car reaches the traffic table first), so the scene object is used when
--- it isn't ; applyDisplayAlpha reads that car's ghost state off the object either way.
---@param vid integer
local function onTrafficVehicleAdded(vid)
    local mpVeh = M.vehicles[vid]
    local veh = mpVeh and mpVeh.veh or be:getObjectByID(vid)
    if veh then applyDisplayAlpha(veh) end
end

---@param state boolean
local function setSoloGhostVisualReversed(state)
    if M.soloGhostVisualReversed == state then return end
    M.soloGhostVisualReversed = state
    -- re-applies to every currently-tracked vehicle at once, immediately, rather than waiting for
    -- each one's own ghost flag to happen to change next. A bystander's car that was never
    -- ghosted at all still needs to flip to translucent (or back) the instant reversal toggles
    M.reapplyDisplayAlpha()
end

--- every tracked vehicle's transparency, recomputed now (the solo race reversal, or Settings >
--- Visual's ghost transparency toggle)
local function reapplyDisplayAlpha()
    M.vehicles:forEach(function(mpVeh)
        if mpVeh.veh then
            applyDisplayAlpha(mpVeh.veh)
        end
    end)
end

--- hides a car from this client entirely, or shows it again (M.hiddenVids). Idempotent : the
--- mode setting it can call this every tick without churning mesh alphas
---@param vid integer
---@param hidden boolean
local function setHidden(vid, hidden)
    hidden = hidden == true
    if (M.hiddenVids[vid] == true) == hidden then return end
    M.hiddenVids[vid] = hidden or nil
    local mpVeh = M.vehicles[vid]
    if mpVeh and mpVeh.veh then applyDisplayAlpha(mpVeh.veh) end
end

--- shows every car this client was hiding (a race ending, a leave). Safe to call when none are
local function clearHidden()
    if not next(M.hiddenVids) then return end
    local vids = {}
    for vid in pairs(M.hiddenVids) do table.insert(vids, vid) end
    M.hiddenVids = {}
    for _, vid in ipairs(vids) do
        local mpVeh = M.vehicles[vid]
        if mpVeh and mpVeh.veh then applyDisplayAlpha(mpVeh.veh) end
    end
end

--- the car whose build photo is being taken (vehicleBuilds.takePhoto) : shown solid while it is,
--- so a ghosted car's photo isn't see-through ; nil when it's done, its real look back. Only the
--- look : its ghost (collisions) state isn't touched
---@param vid integer?
local function setPhotoSubject(vid)
    local previous = M.photoVID
    M.photoVID = vid
    local function apply(id)
        local veh = id and be:getObjectByID(id)
        if veh then
            applyDisplayAlpha(veh)
        end
    end
    if previous ~= vid then apply(previous) end
    apply(vid)
end

---@param vid integer
---@param reason string
---@param active boolean
---@param force boolean? bypasses setGhost's own distance-safety retry entirely when this reason
---being cleared is what actually brings the vehicle to fully un-ghosted (no-op if some OTHER
---reason is still keeping it ghosted, or if `active` is true). See applyRespawnProtection's own
---bounded-timeout fallback for why this exists
local function setGhostReason(vid, reason, active, force)
    local mpVeh = M.vehicles[vid]
    if not mpVeh then return end
    M.ghostReasons[vid] = M.ghostReasons[vid] or {}
    M.ghostReasons[vid][reason] = active or nil
    M.setGhost(mpVeh.veh, next(M.ghostReasons[vid]) ~= nil, force)

    -- scoped to reason == "race" specifically (not respawn/zone/disabled ghosting, which can
    -- affect multiple unrelated vehicles at once and has no single "the racer" to treat
    -- specially) and to a real solo session (participants <= 1). Multiplayer's own shared
    -- COUNTDOWN grid-ghost is unaffected. Every "race"-reason call already always targets the
    -- local player's own vehicle (raceRunner.lua never calls this for anyone else's), but checked
    -- explicitly anyway rather than assumed.
    -- A race with collisions off ("noCollisionRace") too, per direct request ("everyone else should
    -- have the ghost effect applied rather than you on your own screen") : nothing on track can
    -- touch you for the whole race, so it's the others that look ghosted, your own car solid
    if (reason == "race" or reason == "noCollisionRace") and mpVeh.isLocal then
        local reasons = M.ghostReasons[vid]
        local session = beamjoy_raceRunner and beamjoy_raceRunner.session
        M.setSoloGhostVisualReversed(reasons.noCollisionRace == true or
            (reasons.race == true and session ~= nil and #session.participants <= 1))
    end
end

---@param vid integer
local function applyRespawnProtection(vid)
    local freeroam = beamjoy_config.data.Freeroam or {}
    local collisionsMode = freeroam.CollisionsMode or "ghosts"
    if collisionsMode ~= "ghosts" then return end
    M.setGhostReason(vid, "respawn", true)
    local taskName = "ghostRespawnProtect-" .. vid
    local forceTaskName = "ghostRespawnProtectForce-" .. vid
    async.removeTask(taskName)
    async.removeTask(forceTaskName)
    -- explicit enable flag now (Freeroam.RespawnGhostTimeoutEnabled), not a magic "slide the
    -- timer to its max value" sentinel. That convention turned out fragile in practice (a value
    -- of exactly the slider's own max had no real server-side meaning and could trip config-save
    -- validation).
    --
    -- Off is documented (and intended) as "wait indefinitely for RespawnGhostDistance to clear
    -- instead of a fixed duration", NOT "never even try to clear at all." Real, confirmed bug :
    -- this used to just `return` here, which never once called setGhostReason(false) at all when
    -- the timer was off, so setGhost's own distance/contact check (the thing that's actually
    -- supposed to decide when it's safe to un-ghost) never got invoked, leaving a vehicle ghosted
    -- forever even standing completely alone with nothing nearby. Fixed by attempting the clear
    -- immediately instead of skipping it : setGhostReason(false) hands off to setGhost's own
    -- distance-safety retry (every 200ms, no bound, no force fallback in this branch), which
    -- un-ghosts right away if already clear or keeps retrying until it genuinely is, exactly the
    -- "wait indefinitely for distance" behavior this was always meant to have.
    if freeroam.RespawnGhostTimeoutEnabled == false then
        M.setGhostReason(vid, "respawn", false)
        return
    end
    local timeoutSec = freeroam.RespawnGhostTimeout
    if timeoutSec == nil then timeoutSec = 10 end
    async.delayTask(function() M.setGhostReason(vid, "respawn", false) end, timeoutSec * 1000, taskName)
    -- setGhost's own RespawnGhostDistance safety check (below) retries un-ghosting every 200ms
    -- with NO bound of its own until genuinely clear of every other vehicle. Appropriate when the
    -- timer above is disabled (documented as "wait indefinitely"), but with a real timer enabled
    -- this could otherwise strand a vehicle ghosted far longer than the configured duration just by
    -- being parked somewhere crowded, defeating the point of a bounded timeout. A short grace
    -- period past the timer's own deadline gives the distance check a fair chance to resolve
    -- cleanly on its own first (the common case, nobody's actually still there) ; past that,
    -- force through regardless of what's still nearby. Per direct request.
    async.delayTask(function()
        M.setGhostReason(vid, "respawn", false, true)
    end, timeoutSec * 1000 + 3000, forceTaskName)
end

--- whether this vehicle is coupled to any other one, in EITHER direction.
---
--- Real, confirmed bug : setGhost's trailer exemption below used to ask
--- getAttachedTrailers(vid) > 0, which is one-directional. The game's own
--- generateAttachedVehiclesTree only ever descends through a node that carries a `couplerTag`,
--- and that is the ACTIVE half of a hitch -- the truck's ball/fifth wheel. Every bundled
--- trailer's own tongue node is the passive half, tagged `tag = "tow_hitch"` with no couplerTag
--- at all (checked in boxutility, caravan, cargotrailer and tsfb). So the walk finds the trailer
--- from the truck and finds NOTHING from the trailer : the towing vehicle was exempt from the
--- un-ghost distance check and the thing it was towing never was.
---
--- Which is the reported symptom exactly ("own trailer is getting ghosted after respawning and
--- does not become unghosted when attached") : a reset re-arms respawn protection on the trailer
--- too, and when its timer tries to clear, the truck it is hitched to sits well inside
--- r1 + r2 of it, so the 200ms retry below never once succeeds and the trailer stays see-through
--- and non-colliding for good.
---
--- core_vehicles.vehsCouplings is the symmetric form of the same fact -- the game's own
--- `[vid] = {[otherVid] = true}` adjacency, written from both sides in onCouplerAttached and
--- cleared from both in onCouplerDetached, with no couplerTag reading involved. Direct
--- neighbours only, which is all this needs: every vehicle in a coupled chain has at least one.
---@param vid integer
---@return boolean
local function isCoupled(vid)
    local all = core_vehicles and core_vehicles.vehsCouplings
    local couplings = all and all[vid]
    if couplings then return next(couplings) ~= nil end
    -- no entry for this vehicle (core_vehicles reloaded after it spawned, so its onPreVehicleSpawned
    -- never ran) : fall back to the directional walk, which at least still covers the towing side
    return #M.getAttachedTrailers(vid) > 0
end

--- Do two cars actually intersect, or do they just have close centres ? Their own spawn
--- bounding boxes, oriented, tested against each other with the engine's own OBB overlap (the
--- same pair the game uses to decide a crash happened, see the installed game's
--- freeroam/crashCamMode.lua and core/cameraModes/crash.lua).
---
--- setGhost below used to answer this with half-length circles alone, which is far too coarse
--- to be the only gate : half a car length each puts two cars in NEIGHBOURING starting slots,
--- or two side by side down a straight, inside one another as far as that test is concerned.
--- It stays as the cheap first pass, and this decides the ones it flags.
---@param v1 NGVehicle
---@param v2 NGVehicle
---@return boolean
local function bodiesOverlap(v1, v2)
    -- no boxes to ask about : keep the circle's own answer, which is what this used to be
    if not v1.getSpawnWorldOOBB or not v2.getSpawnWorldOOBB or not overlapsOBB_OBB then
        return true
    end
    local b1, b2 = v1:getSpawnWorldOOBB(), v2:getSpawnWorldOOBB()
    if not b1 or not b2 then return true end
    local c1, x1, y1, z1 = b1:getCenterHalfExtentAxes()
    local c2, x2, y2, z2 = b2:getCenterHalfExtentAxes()
    return overlapsOBB_OBB(c1, x1, y1, z1, c2, x2, y2, z2) == true
end

---@param veh NGVehicle
---@param state boolean
---@param force boolean? real, confirmed bug fixed here (live report : ghosting could disable
---while two vehicles were still physically inside each other, at both a race's countdown->RACE
---transition and generally). `force` used to skip this WHOLE safety check, including literal
---bounding-radius contact, not just the extra configurable buffer on top of it. That's a
---reasonable trade for the wider ghosting system's own force-fallback (`applyRespawnProtection`'s
---timeout+3s) : a single freshly-spawned vehicle is rarely placed in genuine, literal contact with
---another one in the first place, so forcing through in the rare case it IS still crowded nearby
---is a minor, harmless bump at worst. It's NOT a reasonable trade for a race's own grid-start
---un-ghost fallback (raceRunner.lua's RACE transition, 2s after the green light) : a starting grid
---is DELIBERATELY packed tight by design, so genuine bounding-radius overlap at the exact moment
---every participant un-ghosts together is a real, likely case, not a rare edge case. Forcing
---straight through it launches two solid bodies that are still literally superimposed, which is a
---collision explosion, not a minor bump. Same underlying mechanism, very different odds of actually
---triggering it, which is why this only ever showed up as a race problem in practice. Fixed once,
---for both : `force` now only ever skips the extra CONFIGURABLE buffer above the two vehicles'
---own bodies. A real body overlap (bodiesOverlap above) still blocks un-ghosting unconditionally,
---so this can never launch two vehicles that are still genuinely inside each other, only skip past
---an overly generous EXTRA safety margin once the caller's own timeout says it's waited long enough.
--- The overlap check below counts a bystander that is itself ghosted, which it used to skip on
--- the grounds that a ghost-ghost overlap cannot collide. It cannot, but both sides are usually
--- trying to un-ghost at the same moment, so skipping each other is how two cars inside each
--- other BOTH go solid. A race start is the plain case : the whole grid lifts together, each
--- client's flag for a fellow racer can be milliseconds stale, and two stacked starting slots
--- made it happen every time (direct report, twice). It was a per-call opt-out before, which
--- every activity's own lift passed, and that was not enough : the reason is deleted from
--- ghostReasons before setGhost runs, so the very next ordinary pass over the vehicle (the
--- "nonRacer"/"zone"/"collisionsDisabled" reasons re-applied in onSlowUpdate above, four times
--- a second) recomputed the same false and performed the un-ghost itself, with the leniency
--- back on. That is what dropped the grid ghost under a second after the green light. So it is
--- not optional any more : no path can un-ghost a car that is inside another one.
local function setGhost(veh, state, force)
    if (veh.ghost == "1") == state then return end
    local mpVeh = M.vehicles[veh:getID()]
    local processName = "ghostRecover-" .. tostring(veh:getID())
    -- per direct request : a vehicle hitched to another one skips this whole distance/contact
    -- safety check entirely, un-ghosting immediately regardless of what's nearby (not even a
    -- literal-contact exemption, the full check is bypassed). A trailer's own separate bounding
    -- length routinely overlaps whatever it's hitched to and anything else nearby in a busy
    -- spawn/pits area, which could otherwise strand it (or the thing towing it) ghosted
    -- indefinitely, the exact same "retries forever" failure mode the timer-fallback fix above
    -- exists to guard against, just triggered by trailer geometry instead of a crowded area.
    -- Both ends of the hitch, not just the towing one : see isCoupled above for why asking for
    -- "attached trailers" alone left every trailer itself permanently ghosted.
    local coupled = mpVeh and mpVeh.isLocal and isCoupled(veh:getID())
    if not state then
        force = force or M.ghostRecoverForce[veh:getID()] or nil
    end
    if mpVeh and mpVeh.isLocal and not state and not coupled then
        local p1 = M.getVehiclePositionRotation(veh)
        local r1 = veh:getInitialLength() / 2
        -- configurable buffer on top of the two vehicles' own bounding radii (Freeroam.
        -- RespawnGhostDistance, default 0 = only literal contact blocks un-ghosting, matching the
        -- original behavior). Same role as BJI's own CollisionsManager.ghostsRadius. `force`
        -- zeroes this OUT specifically, never the base r1+r2 radii themselves. See this
        -- function's own `force` doc comment above for why.
        local distanceBuffer = force and 0 or
            ((beamjoy_config.data.Freeroam and beamjoy_config.data.Freeroam.RespawnGhostDistance) or 0)
        if M.vehicles:any(function(v)
                if v.vid == veh:getID() then return false end
                local p2 = M.getVehiclePositionRotation(v.veh)
                local r2 = v.veh:getInitialLength() / 2
                -- cheap first pass : centres too far apart for any part of either car to reach
                if p1:distance(p2) >= r1 + r2 + distanceBuffer then return false end
                -- a configured margin blocks on the circles alone, which is what it is for
                if distanceBuffer > 0 then return true end
                -- otherwise only a real overlap blocks, never mere proximity
                return bodiesOverlap(veh, v.veh)
            end) then
            async.removeTask(processName)
            M.ghostRecoverForce[veh:getID()] = force or nil
            async.delayTask(function() setGhost(veh, false, force) end, 200, processName)
            return
        end
    end
    async.removeTask(processName)
    M.ghostRecoverForce[veh:getID()] = nil
    veh:queueLuaCommand("obj:setGhostEnabled(" .. tostring(state) .. ")")
    veh:setDynDataFieldbyName("ghost", 0, state and "1" or "0")
    -- translucency on the vehicle itself, always, including the one currently being driven,
    -- matching BJI's own ghost visual intent (its setAlpha), just via veh:setMeshAlpha instead of
    -- core_vehicle_partmgmt.setHighlightedPartsVisiblity (what this fork AND BJI both originally
    -- used here) : that function only ever affects whichever parts are in the vehicle's own
    -- "highlighted parts" set. Real state belonging to the parts-tuning UI, not something this
    -- vehicle's own alpha visually not changing at all when nothing had ever populated/selected
    -- it (a real, confirmed-by-testing no-op, not a "current vehicle" special case like round 1's
    -- HUD-icon guess). setMeshAlpha (confirmed via the installed game's own gameplay/walk.lua and
    -- gameplay/traffic/vehicle.lua, both already using it for exactly this kind of fade) sets a
    -- vehicle's actual mesh transparency directly, unconditionally, regardless of any parts-
    -- selection state. The reliable primitive this should have used from the start.
    M.applyDisplayAlpha(veh, state)
    if mpVeh and mpVeh.isLocal then
        -- remoteVID, not vid. See the "updateVehicleGhost" handler's own comment above (onInit)
        -- for why vid alone doesn't identify this vehicle correctly on any OTHER client
        beamjoy_communications.send("updateVehicleGhost", mpVeh.remoteVID, state)
    end
end

---@param vid integer
---@return integer[] VIDs
local function getAttachedTrailers(vid)
    local mpVeh = M.vehicles[vid]
    if not mpVeh then return {} end
    local res = {}
    local function _processAttached(vehData, level)
        level = level or 1
        if level > 10 then return end
        if vehData.vehId ~= vid and
            not table.includes(res, vehData.vehId) then
            table.insert(res, vehData.vehId)
        end
        if vehData.children and #vehData.children > 0 then
            for _, c in ipairs(vehData.children) do
                _processAttached(c, level + 1)
            end
        end
    end
    _processAttached(core_vehicles.generateAttachedVehiclesTree(vid))
    return res
end

-- config is optionnal
---@param veh NGVehicle
---@return boolean
local function isConfigCustom(veh)
    return not veh.partConfig:endswith(".pc")
end

---@param tree table
---@return table<string, string>
local function convertPartsTree(tree)
    local parts = {}
    local function recursParts(data)
        if not data then return end
        for k, v in pairs(data) do
            if v.chosenPartName then
                parts[k] = v.chosenPartName
            end
            if v.children then
                recursParts(v.children)
            end
        end
    end
    recursParts(tree.children)
    return parts
end

--- return the full config raw data
---@param veh NGVehicle
---@return ClientVehicleConfig?
local function getFullConfig(veh)
    local rawConfig = extensions.core_vehicle_manager.getVehicleData(veh:getID())
    if not rawConfig or not rawConfig.config or not rawConfig.config.partsTree then return end

    local model = rawConfig.config.model
    local isCustom = isConfigCustom(veh)
    local key = not isCustom and tostring(rawConfig.config.partConfigFilename)
        :gsub("^vehicles/.*/", ""):gsub("%.pc$", "") or nil

    local modelLabel = M.getModelLabel(model)
    local label = (not isCustom and key) and
        string.var("{1} {2}", { modelLabel, M.getConfigLabel(model, key) }) or modelLabel
    return {
        model = model,
        label = label,
        key = key,
        parts = convertPartsTree(rawConfig.config.partsTree),
        -- both legitimately nil for a vehicle with no runtime tuning/paint overrides (the common
        -- case, not an edge case). Defaulted to empty tables here, at the source, rather than
        -- trusting every caller to handle a nil vars/paints itself ; a real, confirmed bug
        -- (raceRunner.lua's restoreSavedVehicle passing a bare nil straight into
        -- core_vehicles.spawnNewVehicle's config crashed the native spawn code entirely) traced
        -- back to exactly this
        vars = rawConfig.config.vars or {},
        paints = rawConfig.config.paints or {},
    }
end

--- parts table (a stored snapshot's OWN table) -> the mainPartName it was resolved with -> what
--- this game builds from it, or false when it can't build it at all. Weak keys : a preset entry
--- the server replaces on its next push is collected along with it, so nothing in here ever
--- outlives the data it describes, and no key has to be built (hashing a 600-part map on every
--- comparison would cost more than the comparison).
---@type table<table, table<string, table<string, string>|false>>
local resolvedSnapshots = setmetatable({}, { __mode = "k" })

--- snapshots waiting to be resolved away from a hot path : {model, parts, mainPartName}
local snapshotQueue = {}
local SNAPSHOT_QUEUE_MAX = 64
--- per slow update : warming must never cost a frame itself
local SNAPSHOTS_PER_TICK = 2

--- What this game actually BUILDS from a stored parts snapshot, which is not always the snapshot
--- itself. Real, reported break (a vehicle preset refusing the very car it had just handed out,
--- every time) : while loading a configuration the game silently resets any chosen part that no
--- longer fits its slot, drops a slot that no longer exists, and fills a slot the snapshot never
--- had with that slot's own default. BeamNG 0.40 did all three to the racing seats alone -- one
--- shared `seat_race_gray` per colour replaced `race_seat_FL`, its `skin_race_seat_FL` colour slot
--- is gone (baked into the part), and the new seat brings a `seat_occupant` child slot defaulting
--- to `occupant_generic` -- and it narrowed the marker-bulb slots to the 5W part. The game says so
--- itself, three lines before the mod used to refuse the car :
---     E|GELua.slotSystem| Chosen part has wrong slot type. Required is nil provided by part
---     race_seat_FL is "race_seat_FL". Resetting to default
--- So a snapshot taken on an older game can never equal the tree that game builds from it, and
--- comparing the two directly broke every preset captured before the update.
---
--- Resolving the snapshot through the game's own loader is the comparison that survives this and
--- every future version of it, with no list of renamed parts to maintain : loadJbeamOnlyConfig is
--- the game's own "same as loadJbeam, but only returns the vehicle config", and it calls the very
--- same jbeam/slotSystem.findParts, with the very same {model directory, /vehicles/common/} pair,
--- that a real spawn uses (jbeam/loader.lua's own loadJbeam, and its vehicleDirectories). Its
--- partsTree IS what spawning this snapshot produces.
---
--- Mods are included exactly as they are at spawn time, for the same reason : /vehicles/<model>/ is
--- a virtual path, so a packed mod, an unpacked one and BeamMP's own mods/multiplayer all project
--- into it. A model this game doesn't have resolves to nil (no main part) and simply never matches,
--- which is correct -- you can't be sitting in a car you don't have. A mod PART this client is
--- missing resolves to its slot's default on both sides at once, so the player's own car still
--- matches, which is the point.
---@param model string
---@param parts table<string, string> the snapshot's own table, never modified
---@param mainPartName string? the snapshot's own main part, when it stored one (a shared build
---does ; a plain preset entry doesn't, and the model's own main part is then right)
---@return table<string, string>? nil when this game can't build it
local function resolveParts(model, parts, mainPartName)
    if type(model) ~= "string" or model == "" or type(parts) ~= "table" then return nil end
    local mainKey = type(mainPartName) == "string" and mainPartName or ""
    local byMain = resolvedSnapshots[parts]
    if byMain and byMain[mainKey] ~= nil then
        local hit = byMain[mainKey]
        return hit ~= false and hit or nil
    end

    local resolved = false
    -- a FRESH wrapper table every time : loadJbeamOnlyConfig writes model/mainPartName/partsTree
    -- into the config it is handed and clears its `parts`. The snapshot's own parts table is only
    -- ever READ from there (slotSystem.lua's fillSlots_rec reads vehicleConfig.parts[slot] and
    -- nothing writes it), so the preset's data is never touched -- checked, because corrupting a
    -- server-owned preset here would be far worse than the bug this fixes
    local ok, out = pcall(function()
        return require("jbeam/loader").loadJbeamOnlyConfig({
            string.var("/vehicles/{1}/", { model }), "/vehicles/common/",
        }, { parts = parts, mainPartName = mainPartName })
    end)
    if ok and type(out) == "table" and type(out.partsTree) == "table" then
        -- flattened with the mod's OWN convertPartsTree, the one getFullConfig uses on the live
        -- tree : the game's partsTreeToPartsMap keys a slot-id collision by full path instead, and
        -- two sides flattened by different rules would never compare equal however right they are
        resolved = convertPartsTree(out.partsTree)
    elseif not ok then
        LogWarn(string.format("could not resolve a %s snapshot : %s", tostring(model), tostring(out)))
    end

    byMain = byMain or {}
    byMain[mainKey] = resolved
    resolvedSnapshots[parts] = byMain
    return resolved ~= false and resolved or nil
end

--- Does the live configuration match a stored model+parts snapshot, allowing for the parts the
--- game itself had to substitute while building it (resolveParts above) ?
---
--- Tries the snapshot as stored FIRST : anything captured on this game version matches there, and
--- nothing is ever resolved, so a preset that isn't stale costs exactly what it cost before.
---@param full ClientVehicleConfig? the live configuration (getFullConfig)
---@param model string? the snapshot's model
---@param parts table<string, string>? the snapshot's parts. nil never matches : an entry captured
---before parts were stored at all falls through as "not this one", as it always has, rather than
---erroring or matching everything
---@param mainPartName string?
---@return boolean
local function configMatchesSnapshot(full, model, parts, mainPartName)
    if type(full) ~= "table" or type(model) ~= "string" or type(parts) ~= "table" then return false end
    if full.model ~= model then return false end
    local live = full.parts or {}
    if table.deepcompare(live, parts) then return true end
    local resolved = resolveParts(model, parts, mainPartName)
    return resolved ~= nil and table.deepcompare(live, resolved)
end

--- Resolve this snapshot soon, on a slow update, instead of on the frame that needs the answer.
--- Nothing depends on it having happened : it only ever pre-fills the cache configMatchesSnapshot
--- reads, so a queue that never drains costs a comparison its resolve, not its correctness.
---@param model string?
---@param parts table<string, string>?
---@param mainPartName string?
local function queueSnapshotResolve(model, parts, mainPartName)
    if type(model) ~= "string" or type(parts) ~= "table" then return end
    local mainKey = type(mainPartName) == "string" and mainPartName or ""
    local byMain = resolvedSnapshots[parts]
    if byMain and byMain[mainKey] ~= nil then return end
    if #snapshotQueue >= SNAPSHOT_QUEUE_MAX then return end
    for _, q in ipairs(snapshotQueue) do
        if q.parts == parts and (q.mainPartName or "") == mainKey then return end
    end
    table.insert(snapshotQueue, { model = model, parts = parts, mainPartName = mainPartName })
end

--- drains a few of the queue per slow update (onSlowUpdate above)
---
--- An empty queue is the whole "is there anything to warm for" test, and it needs no reference to
--- the races at all : raceFreeroam's warmRestrictions is the only thing that ever fills this, it
--- only runs when the set of nearby freeroam start gates CHANGES, and that set is empty unless
--- this player takes part in passive races and is free to start one (its own onSlowUpdate's
--- `car and enabled() and (M.run or free())`). So with passive races off, or simply none nearby,
--- nothing is ever queued and this returns on the first line - rather than asking another module
--- about its state and duplicating a condition the producer already enforces.
function drainSnapshotQueue()
    if #snapshotQueue == 0 then return end
    for _ = 1, SNAPSHOTS_PER_TICK do
        local q = table.remove(snapshotQueue, 1)
        if not q then return end
        resolveParts(q.model, q.parts, q.mainPartName)
    end
end

--- A mod mounting or unmounting changes what this game can build, and the game drops its own jbeam
--- directory cache at exactly this moment (jbeam/io.lua's own onFileChanged), so every resolved
--- snapshot is stale. Fires once per changed file, so this only ever replaces two tables and never
--- iterates anything.
local function onFileChanged()
    resolvedSnapshots = setmetatable({}, { __mode = "k" })
    snapshotQueue = {}
end

--- human-readable "Model - Config" (or "Model (custom)" once the live setup no longer matches any
--- saved .pc config, BeamNG's own isConfigCustom check, same one getFullConfig already uses)
--- label for whatever's actually currently equipped. Used for the race leaderboard's vehicle
--- column, per direct request ("read what config the user has chosen, and if it doesn't fit a
--- config, say (custom)"). Not stored/localized server-side, this whole formatted string is
--- computed once here and sent as-is, matching how vehicle/config names are never localized
--- anywhere else in this codebase either.
---@param veh NGVehicle
---@return string
local function getCurrentConfigDisplayLabel(veh)
    local rawConfig = extensions.core_vehicle_manager.getVehicleData(veh:getID())
    local model = rawConfig and rawConfig.config and rawConfig.config.model
    if not model then return "?" end
    local modelLabel = M.getModelLabel(model)
    if isConfigCustom(veh) then
        return string.format("%s (custom)", modelLabel)
    end
    local key = tostring(rawConfig.config.partConfigFilename)
        :gsub("^vehicles/.*/", ""):gsub("%.pc$", "")
    return string.format("%s - %s", modelLabel, M.getConfigLabel(model, key))
end

--- model + normalized config key + display label for whatever's currently equipped, or nil if
--- it's a custom (unsaved .pc) setup. Used by the race editor's "vehicle restriction" feature
--- (pool mode) to capture a saved-config vehicle from whatever the host currently happens to be
--- sitting in, referenced by model+config key rather than a full parts snapshot ("single" mode,
--- below via getFullConfig, captures the whole parts tree instead. The two modes have different
--- needs, see their own doc comments). Deliberately refuses a custom config entirely (returns nil,
--- same as "no vehicle") rather than capturing something : a pool entry has to be something the
--- native vehicle selector can actually present as a real, clickable tile, and a custom setup has
--- no saved file to be one. Shares its model/key derivation with getCurrentConfigDisplayLabel
--- above.
---@param veh NGVehicle
---@return {model: string, config: string, label: string}?
local function getCurrentConfigIdentity(veh)
    local rawConfig = extensions.core_vehicle_manager.getVehicleData(veh:getID())
    local model = rawConfig and rawConfig.config and rawConfig.config.model
    if not model or isConfigCustom(veh) then return nil end
    local key = tostring(rawConfig.config.partConfigFilename)
        :gsub("^vehicles/.*/", ""):gsub("%.pc$", "")
    return {
        model = model,
        config = key,
        label = string.format("%s - %s", M.getModelLabel(model), M.getConfigLabel(model, key)),
    }
end

--- a config being non-custom (isConfigCustom above) only means it was loaded from a real .pc file
--- ON THIS COMPUTER. It says nothing about whether anyone ELSE has that exact file. A player's own
--- "Save Configuration" preset (from the tuning UI) is just as real a .pc as a factory config,
--- purely local to their own profile, never bundled or distributed anywhere. The pool mode
--- vehicle restriction (a joining participant PICKS a config from the native selector, so it has
--- to actually exist for them) needs to tell these apart, or a host could add a personal preset
--- that's silently invisible to everyone else. Where the .pc really lives tells them apart : the
--- game's own folder, or a mod this server sends (BeamMP keeps those in mods/multiplayer). Real
--- bug, seen live : this used to go by the config having an info_<name>.json, but the game's own
--- "Save" writes one next to a personal .pc too, so a personal save was added to a preset as a
--- plain entry nobody else had, instead of a shared build.
---@param model string
---@param configKey string
---@return boolean true if this config ships with the base game or a mod this server sends
---(present for everyone here) ; false for a personal save or a mod only this player has
local function isConfigShareable(model, configKey)
    local modelData = core_vehicles.getModel(model)
    local config = modelData and modelData.configs and modelData.configs[configKey]
    if not config or type(config.pcFilename) ~= "string" then return false end
    local ok, real = pcall(function() return FS:getFileRealPath(config.pcFilename) end)
    if not ok or type(real) ~= "string" or real == "" then return false end
    real = real:gsub("\\", "/"):lower()
    local game = tostring(FS:getGamePath() or ""):gsub("\\", "/"):lower()
    if #game > 0 and real:sub(1, #game) == game then return true end
    return real:find("/mods/multiplayer/", 1, true) ~= nil
end

--- BeamMP's full id for a vehicle, "<ownerID>-<vehicleID>", the same on every player's game.
--- Neither remoteVID (the car's id in its owner's game : two games loading the same map hand out
--- nearly the same ids, so another player's car often shares its number with one of yours) nor
--- serverVID (only the vehicle part, each player numbers their own cars from 0) says which car it is
--- on its own.
---@param mpVeh BJVehicle?
---@return string?
local function serverKey(mpVeh)
    if not mpVeh or mpVeh.ownerID == nil or mpVeh.serverVID == nil then return nil end
    local vid = tostring(mpVeh.serverVID)
    if vid:find("-", 1, true) then return vid end
    return string.format("%s-%s", tostring(mpVeh.ownerID), vid)
end

--- the vehicle a player is driving : the one whose remoteVID they reported AND which is actually
--- theirs.
---
--- Real bug, found while working out why a staff teleport sometimes did nothing. remoteVID alone
--- isn't an identity - it's the car's id in its OWNER's game, and two games loading the same map
--- hand out nearly the same ids, so another player's car often shares its number with one of yours
--- (serverKey's own note just above says exactly this). Every caller used to match on it alone and
--- take the first hit out of a pairs() walk, so the answer could be an unrelated car - one of your
--- own among them. A teleport then moved you to where you already were, which from the button is
--- indistinguishable from it being ignored, and a spectate focused your own car instead of theirs.
--- Pinning the owner as well can't do that : serverVID + ownerID is what serverKey itself is built
--- out of
---@param player table? an entry of beamjoy_players.players
---@return BJVehicle?
local function getPlayerCurrent(player)
    if not player or player.currentVehicle == nil or player.playerID == nil then return nil end
    return M.vehicles:find(function(v)
        return v.remoteVID == player.currentVehicle and v.ownerID == player.playerID
    end)
end

---@param key string?
---@return BJVehicle?
local function getByServerKey(key)
    if key == nil then return nil end
    key = tostring(key)
    for _, v in pairs(M.vehicles) do
        if serverKey(v) == key then return v end
    end
end

---@param mpVeh BJVehicle
---@return boolean
local function isPolice(mpVeh)
    local policeMarkers = Table({ "police", "polizei", "polizia", "gendarmerie" })
    local conf = M.getFullConfig(mpVeh.veh)
    if not conf then return false end
    return policeMarkers:any(function(str) return conf.model:lower():find(str) ~= nil end) or
        Table(conf.parts):any(function(v, k)
            return policeMarkers:any(function(str)
                return (tostring(k):lower():find(str) ~= nil and #v > 0) or
                    tostring(v):lower():find(str) ~= nil
            end)
        end)
end

---@param veh NGVehicle
---@return NGPaint[]
local function getAllPaints(veh)
    local model = M.getAllVehicleConfigs(nil,
        {
            cars = true,
            trucks = true,
            trailers = true,
            props = true,
            traffic = true
        })[veh.jbeam]
    return model and model.paints or {}
end

---@param veh NGVehicle
---@param paintData NGPaint[] max 3 indices
local function paint(veh, paintData)
    for i = 1, 3 do
        if paintData[i] then
            extensions.core_vehicle_manager.liveUpdateVehicleColors(
                veh:getID(), veh, i, paintData[i])
        end
    end
end

M.onInit = onInit
M.onExtensionUnloaded = onExtensionUnloaded
M.onVehicleSpawned = onVehicleSpawned
M.onVehicleSwitched = onVehicleSwitched
M.onVehicleDestroyed = onVehicleDestroyed
M.onSlowUpdate = onSlowUpdate
M.onServerTick = onServerTick
M.onVehicleResetted = onVehicleResetted
M.onBJRequestCanSpawnVehicle = onBJRequestCanSpawnVehicle
M.onBJVehicleModChanged = onBJVehicleModChanged
M.onTrafficVehicleAdded = onTrafficVehicleAdded
-- removeTraffic's own setMeshAlpha(1, '') : the same wipe, on the way back out
M.onTrafficVehicleRemoved = onTrafficVehicleAdded

M.getVehicle = getVehicle
M.getType = getType
M.markVehicleAsAi = markVehicleAsAi
M.getVehicleByRemoteID = getVehicleByRemoteID
M.getVehiclePositionRotation = getVehiclePositionRotation
M.writeVehiclePosition = writeVehiclePosition
M.setVehiclePositionRotation = setVehiclePositionRotation
M.getAllVehicleConfigs = getAllVehicleConfigs
M.getAllVehicleLabels = getAllVehicleLabels
M.isModelLoadable = isModelLoadable
M.getModelLabel = getModelLabel
M.getConfigLabel = getConfigLabel
M.getCurrentConfigDisplayLabel = getCurrentConfigDisplayLabel
M.getCurrentConfigIdentity = getCurrentConfigIdentity
M.isConfigShareable = isConfigShareable
M.getCurrent = getCurrent
M.getPlayerCurrent = getPlayerCurrent
M.getCurrentOwn = getCurrentOwn
M.getCurrentModel = getCurrentModel
M.delete = delete
M.deleteCurrentOthersVehicle = deleteCurrentOthersVehicle
M.deleteCurrentOwnVehicle = deleteCurrentOwnVehicle
M.deleteOtherOwnVehicles = deleteOtherOwnVehicles
M.setFreeze = setFreeze
M.setEngine = setEngine
M.setLights = setLights
M.focusVehicle = focusVehicle
M.ensureOwnVehicleDriver = ensureOwnVehicleDriver
M.getLabelByModel = getLabelByModel
M.waitForSpawn = waitForSpawn
M.updateVehAttribute = updateVehAttribute
M.explode = explode
M.launch = launch
M.switchToNextVehicle = switchToNextVehicle
M.setGhost = setGhost
M.setGhostReason = setGhostReason
M.refreshResetPreserveFlags = refreshResetPreserveFlags
M.applyRespawnProtection = applyRespawnProtection
M.computeDisplayAlpha = computeDisplayAlpha
M.applyDisplayAlpha = applyDisplayAlpha
M.verifyOccupantMeshes = verifyOccupantMeshes
M.setHidden = setHidden
M.clearHidden = clearHidden
M.setSoloGhostVisualReversed = setSoloGhostVisualReversed
M.reapplyDisplayAlpha = reapplyDisplayAlpha
M.setPhotoSubject = setPhotoSubject
M.getAttachedTrailers = getAttachedTrailers
M.getFullConfig = getFullConfig
M.resolveParts = resolveParts
M.configMatchesSnapshot = configMatchesSnapshot
M.queueSnapshotResolve = queueSnapshotResolve
M.onFileChanged = onFileChanged
M.isPolice = isPolice
M.serverKey = serverKey
M.getByServerKey = getByServerKey
M.getAllPaints = getAllPaints
M.paint = paint

return M
