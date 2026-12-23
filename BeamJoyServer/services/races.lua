---@alias BJRaceMode "grid"|"passive"
---@alias BJRaceRespawnStrategy "all"|"norespawn"|"lastcheckpoint"|"inplace"|"flipupright"|"lastroad"
---@alias BJRacePlacementMode "deterministic"|"random"|"manual"

---@class BJRaceGate
---@field pos {x: number, y: number, z: number}
---@field dir {x: number, y: number, z: number}
---@field width number
---@field height number
---@field sector true? marks this gate as a sector boundary when the owning race's own
---`manualSectors` is enabled; ignored entirely otherwise (see BJRace.manualSectors below)
---@field step integer read-only/derived: never trust a client-submitted value for this field.
---The gate's ordinal position in the route, 1-based ; several gates may share the same step
---(parallel branch alternates: only one is ever actually crossed on a given run). While
---`branchingEnabled` is on, this is DERIVED from the `parents` graph (see deriveStepsFromParents :
---`1 + the highest step among this gate's own real parents`, or 1 if its only parent is "start").
---Not independently client-authored, specifically because a branch alternate created later than
---its siblings has no way to guess the right step on its own, and requiring an author to manually
---keep it in sync with `parents` by hand is exactly the class of bug a real live report hit ("when
---I went through 3, it said 6": gate 3 was simply the 6th gate ever created, never manually
---re-numbered once wired up as gate 2's alternate). `sanitizeRace` force-normalizes this to the
---gate's own array position whenever `branchingEnabled` is off, so a non-branching race's `step` is
---always identical to its array index and every existing step/index-based system (leaderboard
---tie-break, gateTimes indexing, live delta, backmarker progress) keeps working completely
---unmodified. Mirrors BeamJoy Free's own `steps[][]` shape (parallel waypoint options per ordinal
---step) rather than a free-form graph, chosen specifically so this stays compatible with a future
---BJI race importer, and so branch alternates stay directly comparable by a plain progress number
---instead of needing a fallback metric
---@field parents integer[]? only meaningful/editable while `branchingEnabled` is on ; which
---gate(s) this one may be validly crossed AFTER: an entry of `0` means "reachable directly from
---the start/grid" (never a real gate index, so it can't collide with one). `sanitizeRace`
---force-normalizes this to `{index - 1}` (i.e. "only reachable from the previous gate") whenever
---`branchingEnabled` is off, exactly reproducing the old implicit linear-only behavior
---@field isFinish true? only meaningful/editable while `branchingEnabled` is on, and only for a
---non-loopable race (a loopable race's finish is always "re-crossing the step-1 gate", regardless
---of this flag; see raceGrid.lua's own lapComplete check) ; marks this gate as a valid finish
---line. `sanitizeRace` force-sets this to true on the race's own last gate whenever `branchingEnabled`
---is off (reproducing "the last gate is the finish" exactly), and also force-flags the last gate
---when branching IS on but no gate was actually flagged, so a race can never end up with no real
---finish at all

---@class BJRaceDefaults host-configurable at race-start time, see the plan's
---"Host-configurable race-start options" section: these are just the per-race baseline,
---overridable per start by whoever starts the race (grid/joinable/admin-forced alike)
---@field laps integer?
---@field respawnStrategy BJRaceRespawnStrategy
---@field placementMode BJRacePlacementMode? how grid slots are assigned at countdown time (see
---M.PLACEMENT_MODES / raceGrid.lua's beginCountdown) ; default "random"
---@field joinable boolean default state of the "let others join" flag for the `grid` mode
---@field gridTimeout integer seconds
---@field gridReadyTimeout integer seconds
---@field countdown integer seconds
---@field dnfEnabled boolean? stall-based DNF under "norespawn" ; default true
---@field dnfTimeout integer? seconds of no progress before a DNF triggers
---@field rejoinGraceMinutes integer? minutes a racer who disconnects mid-race has to come back
---before being retired (0 = at once). Default 10
---@field resetPenaltyEnabled boolean? matching Hunter's own crash-reset penalty: freezes a
---participant's vehicle for resetPenaltySeconds each time they reset/recover during an active
---attempt. Default false, unlike dnfEnabled, since this is a new opt-in deterrent, not a
---previously-hardcoded-on behavior being formalized. Purely client-enforced (raceRunner.lua).
---Moot under "norespawn" (resets already fully blocked there).
---@field resetPenaltySeconds integer? seconds per reset when resetPenaltyEnabled is on. Default 5.
---@field resetPenaltyMode ("hold"|"time")? what a reset costs : "hold" freezes the car for
---resetPenaltySeconds (the original behaviour, the default), "time" adds them to the racer's race
---time instead (raceGrid.lua's raceResetPenalty)
---@field autoSpectateOnFinish boolean? auto-switch a finisher to spectating another still-active
---participant (matches the always-on DNF behavior) rather than leaving them free to keep driving
---their own car after their own attempt is over ; default true
---@field disableNodegrabber boolean? blocks BeamNG's node-grabber tool for active participants ;
---default true
---@field disableCameras boolean? "Disable Free Cam": blocks the Free, Cinematic, and Steadycam
---global cameras for the duration of a participant's attempt, in addition to the always-blocked
---Big Map. Covers both leaving the vehicle behind entirely via Free Cam, and the loophole where
---node-grabbing (or any other way onto those cameras) could otherwise strand a player on Cinematic/
---Steadycam with no way back to the vehicle ring ; default true
---@field disableGravityChange boolean? re-asserts the expected gravity (server-synced value if
---set, else real-world) every frame for an active participant during COUNTDOWN/RACE. Gravity has
---no native BeamNG keybind to block outright (unlike every other anticheat option here), so this
---actively corrects a console/script-driven change instead of preventing the input itself ; default
---true
---@field ghostOnCountdown boolean? ghosts every participant's vehicle for the COUNTDOWN grid phase
---so simultaneous grid spawns/teleports can't land vehicles on top of each other, independent of
---the server-wide Freeroam.CollisionsMode setting. For a MULTIPLAYER attempt the ghost lifts the
---moment RACE actually begins, so racers collide with each other normally ; for a SOLO attempt
---(client-side decided, by participant count) it deliberately stays on for the whole race instead
---BeamNG's ghosting has no concept of "collide with these vehicles but not those", so a solo
---run either ghosts against everything (traffic/bystanders included, nobody else is actually
---racing to preserve collision with) or nothing at all ; matches BJI's own precedent of only ever
---permanently ghosting a solo scenario, never a multiplayer one ; default true
---@field disableCollisions boolean? opt-in, unlike ghostOnCountdown above : ghosts every
---participant for the WHOLE race (COUNTDOWN through the entire RACE, not just the grid phase),
---regardless of solo/multiplayer participant count, for a host who wants a genuinely
---collision-free multiplayer race throughout, not just a pileup-safe start. Independent reason
---from ghostOnCountdown's own "race" ghost reason (see vehicles.lua's M.ghostReasons), so it never
---interferes with ghostOnCountdown's own solo-only full-race behavior or its multiplayer
---RACE-transition un-ghost ; default false
---@field flyingStart boolean? a point-to-point track only : each racer's time starts as they cross
---its first checkpoint, not when they're released (a flying start) ; default false (a standing start)
---@field outLap boolean? a circuit only : the lap from the grid is an out lap, not timed ; each racer's
---time starts as they cross the line at its end ; default false
---@field ghostBackmarkers boolean? opt-in : once the race leader has gained a full lap of real
---gate-progress on a given participant (genuinely lapped them, not just a raw lap-NUMBER
---difference; see raceGrid.lua's buildSettings for why that distinction matters), that
---participant's own client ghosts their vehicle for as long as they stay lapped. Same BeamNG
---limitation as every other ghost option here : there's no selective "ghost against the leader
---only": a ghosted backmarker is ghosted against everyone, including other backmarkers ; default
---false
---@field startLights boolean? the start sequence is a light gantry rather than a counted
---countdown : five lights come on one a second, hold for a moment nobody can predict (the server
---picks it, 0.2-3 s), then go out together - that's the green. The cars are released from their
---freeze as the first light comes on, so a jump start is possible and is penalised
---(jumpStartPenaltyS) ; default false
---@field jumpStartPenaltyS number? seconds on the race time of a racer who moves off their slot
---before the lights go out (startLights only). 0 : jump starts aren't penalised at all ; default 5
---@field start BJRacePhaseStart? the start kind for a race run without phases of its own :
---"groups" releases the grid in waves (see groupSize). Anything else is the grid together
---@field groupSize integer? "groups" : how many cars are released together
---@field intervalS integer? "groups" : seconds between two waves
---@field hideOthers boolean? opt-in : every OTHER racer's car is hidden outright on this
---client (not translucent : not drawn at all), and this racer's own car is ghosted so it can't
---collide with a car nobody can see. A qualifying or practice phase run on an empty track, the
---way a real session's out laps are judged ; typically set as one phase's rule rather than for a
---whole event. Hides their nametags with them. Non-racers nearby are left alone ; default false
---@field showGateNametags boolean? whether the floating "Gate N (Start/Finish)" text label renders
---above each gate while actually racing (COUNTDOWN/RACE; the lobby/GRID phase always shows every
---label regardless of this setting). The gate quad/arrow themselves are unaffected, this only
---toggles the text. The race editor's own authoring view always shows labels regardless of this
---setting too, since they're needed while building the track ; default false
---@field limitVisibleGates boolean? when true, only the next `visibleGateCount` upcoming gates
---(relative to each participant's own next gate) render at all once COUNTDOWN/RACE begins: every
---other gate, past or further-future, is hidden entirely. Purely a rendering declutter for long/
---dense tracks ; the lobby/GRID phase always shows every gate regardless, so players can still see
---the whole layout before committing to start ; default true
---@field visibleGateCount integer? how many upcoming gates stay visible when limitVisibleGates is
---on, [1,5] ; default 2
---@field showGates boolean? the gates themselves (their frame, arrow and label) once COUNTDOWN/RACE
---begins ; off, a race is driven from the waypoint beams and the minimap alone. The lobby/GRID
---phase still shows every gate, so players can see the layout ; default true
---@field waypointBeams boolean? the game's GPS-style beam (a tall white column, gone within 50 m)
---over the gate(s) to drive through next, once COUNTDOWN/RACE begins ; default true
---@field allowTuning boolean? only meaningful while a vehicle restriction is actually active
---("single"/"pool"/"raceDefined" resolving to either; meaningless for "free", which has nothing
---to restrict tuning against in the first place). When true (default), a participant may freely
---adjust their tuning variables (tire pressure, gearing, ARB, diff, ...) after being placed into
---the required/pool vehicle: vehicleMatchesRestriction only ever compares the parts tree, never
---vars, so this is the current always-on behavior. When false, the captured/pool entry's own vars
---snapshot is ALSO compared, same treatment as parts: a genuine "spec car, spec tune" mode. Paint
---is never gated by this (still always freely changeable regardless) ; see the plan's own TODO for
---eventually splitting paint out as its own toggle too if that's ever wanted.
---@field randomizeVehiclePool boolean? only meaningful while the resolved vehicle restriction is
---"pool": when true, each participant is automatically force-spawned a random entry from the pool
---the moment they join the lobby, instead of being steered to the native vehicle selector to pick
---one themselves ; default false
---@field pitStart boolean? and the other `pit*` keys, and `startFuelPct` : the pits' (M.PIT_SETTINGS),
---only used on a race whose pits are usable (M.pitsUsable)

---@class BJRacePitLine a pit lane's PIT IN or PIT OUT line, shaped like a gate
---@field pos {x: number, y: number, z: number}
---@field dir {x: number, y: number, z: number}
---@field width number
---@field height number

---@class BJRacePit a circuit's pit lane (PIT_SYSTEM_PLAN.md). Racers in it are `inPit` (raceGrid.lua's
---racePit) : the steps it skips are credited to them, and the start/finish line counts across it
---@field entry BJRacePitLine "PIT IN"
---@field exit BJRacePitLine "PIT OUT"
---@field fromStep integer the last route step before PIT IN : it counts only right after it
---@field toStep integer the first route step after PIT OUT
---@field speedLimitKmh integer the lane's limiter, [20, 150]

---@class BJRace
---@field id integer
---@field name string
---@field author string
---@field mode BJRaceMode
---@field distance number meters, derived client-side at authoring time
---@field loopable boolean
---@field env table? per-race environment preset, optional
---@field gates BJRaceGate[] flat array: array position doubles as gate identity everywhere else
---in this system (world-click hit-test, gizmo attachment, `parents` references), but ordinal race
---PROGRESS is tracked via each gate's own `step` field instead (see BJRaceGate.step) once
---`branchingEnabled` is on, so several gates can share one step as parallel alternates
---@field branchingEnabled boolean? per-race, author-level toggle (default off): while off, every
---gate's `step`/`parents`/`isFinish` fields are force-normalized back to the plain implicit linear
---shape by `sanitizeRace` regardless of what's stored, so a race can be safely toggled back to
---linear at any time with zero risk of stale branching data leaking through. While on, the editor
---exposes per-gate parent/child links and an explicit finish flag ; `sectorCount`/`manualSectors`
---are ignored (forced off) for a branching race, since index/distance-based sector splitting is
---still ambiguous once a route can genuinely fork. `limitVisibleGates` used to be forced off here
---too (a sliding "next N gates" window has no meaning for a plain linear index once a route can
---fork), but raceMarkers.lua's own visibleGateSetBranching now walks the real `parents` graph
---instead, so it's meaningful (and left as configured) for a branching race as well
---@field oneWayGates boolean? per-race, author-level toggle (default off): while off, a gate
---registers as crossed the moment a participant passes through its plane in EITHER direction (so
---backing through a missed gate and driving forward through it again is no longer required : just
---reversing back through it once is enough to count). While on, only a forward crossing (matching
---the gate's own authored `dir`) registers, exactly reproducing the previous hardcoded-only
---behavior. Purely about which crossings register as valid progress at all; no penalty of any kind
---is attached to a "wrong-way" crossing in either state, since a wrong-way crossing while this is
---on simply never registers as anything, same as before this option existed.
---@field startPositions {pos: {x: number, y: number, z: number}, dir: {x: number, y: number, z: number}, pit: {pos: table, dir: table, width: number?, length: number?}?}[]
---each slot's own pit box (`pit`) : a racer's box is their first slot's, for the whole event
---@field pit BJRacePit? a circuit's pit lane
---@field freeroam boolean? also run from freeroam : driving through its start gate starts a
---one-lap run against the clock, no lobby (services/raceFreeroam.lua). Its times go on their own
---board, `freeroamLeaderboard` (a rolling start isn't comparable with a grid's standing one)
---@field freeroamLeaderboard table<string, {time: integer, model: string, date: integer}>? as
---`leaderboard`, for the freeroam runs
---@field props table[]? placed props, spawned by each client for the race's participants and
---spectators from its grid until it ends : `{kind = "static", shape, pos, dir, up, scale}` or a line,
---`{kind = "line", shape, a, b, count, yaw, scale, followGround, heights}` (see the client's
---beamjoy_props). Up to services_props.MAX, a line counting each of its props
---grid-slot placements for `grid` mode with multiple participants; index 1 is also used as the
---single spawn point for a solo/passive attempt. `dir` (not a quaternion) matches
---`BJRaceGate.dir`'s convention: simpler to write/read/round-trip than a quat, and consistent
---with how gates already store facing
---@field defaults BJRaceDefaults
---@field leaderboard table<string, {time: integer, model: string, date: integer, fromRank: integer?}>? playerName ->
---that player's own personal-best completed lap for this race ; the source of truth for both PBs
---and the overall record (whoever has the lowest `time` here). Deliberately excluded from the
---general race-cache broadcast (`onBJRequestCache` sends a trimmed clone) since every player's
---data living inside every race object would otherwise get pushed to every connected client on
---every unrelated cache sync ; fetched on demand instead via `raceLeaderboardRequest`.
---@field sectorCount integer? how many sectors the timing/results panel splits each lap into,
---for gate-crossing splits comparable to sim-racing sector times ; the gate sequence is divided
---into this many roughly-even (by track distance) contiguous groups (creator-set, not fixed at 3
---(some races here have 60+ gates, where "always 3" would be too coarse to be useful) ; default
---3, clamped to [1, min(#gates, 12)] since more sectors than gates is meaningless and the results
---panel gets unreadable well before 12 anyway. Ignored (superseded by the gate-flagged boundaries
---below) whenever `manualSectors` is on.
---@field manualSectors boolean? when true, sector boundaries come from whichever gates have their
---own `sector = true` flag set (see BJRaceGate.sector) instead of `sectorCount`'s automatic
---even-by-distance split: for a creator who wants sectors to line up with something specific about
---the track (a technical section, a jump, a village) rather than wherever the math happens to land.
---The final gate always implicitly closes the last sector even if not flagged ; if no gate is
---flagged at all, raceGrid.lua falls back to the automatic `sectorCount` split so a race is never
---left with zero real sectors ; default false
---@field vehicleRestrictionMode ("free"|"single"|"pool")? "free" (default) : any vehicle/config
---may participate. "single" : every participant is force-spawned into exactly one captured
---vehicle+parts the moment they join the lobby (see vehicleRestrictionModel/Parts/Vars/Paints
---below): no picking involved, so this is the only mode that can require a fully custom (never
---saved) setup, since nothing needs to present it as a choice. "pool" : the host picks a shared
---BJVehiclePreset (vehicleRestrictionPoolPresetId below, see services/vehiclePresets.lua) and a
---joining participant picks any one of its vehicles via the native vehicle selector, pre-filtered
---down to just the pool. Checked/enforced
---client-side (join-time force-spawn or selector-filtering, plus the spawn-authorization hook).
---The server has never tracked vehicle parts, so none of this is new anti-cheat, just a UX/design
---feature matching the race's own intent (e.g. a spec-car challenge or a class race). A race-level
---property, not a per-start override: unlike the anticheat toggles, this is part of the race's
---own design, not a per-attempt convenience.
---@field vehicleRestrictionModel string? jbeam model key (e.g. "pickup"), only meaningful when
---vehicleRestrictionMode == "single" ; captured from the editor's own currently-equipped vehicle,
---never typed by hand
---@field vehicleRestrictionParts table<string, string>? "single" mode only : the captured
---vehicle's full parts tree (slot -> chosen part name, see vehicles.lua's getFullConfig): the
---actual thing every joining participant gets force-spawned into and compared against, works
---identically whether the source was a saved .pc or a fully custom (never saved) setup
---@field vehicleRestrictionVars table<string, number>? "single" mode only : captured tuning
---variables, applied on force-spawn for a faithful reproduction; never itself compared, matching
---the same "parts define the requirement, tuning/paint don't" reasoning a pool preset's own
---model+config exact-match doesn't need this level of nuance for at all
---@field vehicleRestrictionPaints table? "single" mode only : captured paint slots, applied on
---force-spawn for a faithful reproduction; never itself compared, same reasoning as Vars above
---@field vehicleRestrictionLabel string? "single" mode only : human-readable "Model - Config" (or
---"Model (custom)") display label, captured alongside the fields above purely for display
---@field vehicleRestrictionPoolPresetId integer? "pool" mode only : id of a shared
---BJVehiclePreset (see services/vehiclePresets.lua): the race stores only a reference, not its own
---copy of the entries, so editing a preset (adding/removing vehicles) updates every race that
---points at it without needing to re-save each one. Resolved to the preset's actual entries at
---session-build time (raceGrid.lua's buildSettings), same "snapshot at session start, not read live
---mid-session" treatment "single" mode's own captured parts already get

local M = {
    -- services_hunter : only for its own already-verified quatToFlatDir helper, reused by this
    -- file's own legacy race importer (see convertLegacyStartPositions and convertLegacyRaceGates
    -- below) rather than re-deriving the same fragile quaternion math a second time
    dependencies = { "dao_activity", "dao_bundled", "services_core", "services_config",
        "services_vehiclePresets", "services_hunter", "services_identity" },

    ACTIVITY_TYPE = "races",

    RESPAWN_STRATEGIES = {
        ALL = "all",
        NORESPAWN = "norespawn",
        LASTCHECKPOINT = "lastcheckpoint",
        -- every reset or recover becomes the game's own reset where the car stands (direct
        -- request) : rebuilt and repaired on the spot, facing the way it was, so no ground is
        -- gained and no checkpoint is gone back to. Unlike FLIPUPRIGHT, which keeps the damage
        INPLACE = "inplace",
        -- every reset or recover becomes the game's flip upright (where the car is) or its recover
        -- to last road, whatever was pressed (raceRunner.lua's onBJRequestCurrentVehicleReset)
        FLIPUPRIGHT = "flipupright",
        LASTROAD = "lastroad",
        -- every reset starts the racer's own attempt over (direct request) : back on their start
        -- position, 3-2-1, their laps and clock from zero, the others carrying on
        -- (services/raceGrid.lua's raceRestart)
        RAPID = "rapid",
    },
    -- how grid slots map to participants at countdown (see raceGrid.lua's beginCountdown):
    -- "deterministic" = lobby join order (starter first), "random" = shuffled, "manual" = the
    -- host assigns each participant's slot in the lobby. Random is the default: the old implicit
    -- behavior was pairs() iteration order over playerIDs, i.e. arbitrary anyway, never a real
    -- ordering anyone could have been relying on
    PLACEMENT_MODES = {
        DETERMINISTIC = "deterministic",
        RANDOM = "random",
        MANUAL = "manual",
    },
    MODES = {
        GRID = "grid",
        PASSIVE = "passive",
    },

    --- the pits' settings : race defaults, start options and phase rules alike (racePhases.lua's
    --- RULE_KEYS takes them too). `int` ones are clamped to [min, max]
    PIT_SETTINGS = {
        pitStart = { kind = "boolean", default = false },
        pitGhost = { kind = "boolean", default = true },
        pitStops = { kind = "int", min = 0, max = 20, default = 0 },
        pitMissingPenaltyS = { kind = "int", min = 0, max = 600, default = 30 },
        pitRefuel = { kind = "boolean", default = true },
        pitRepair = { kind = "boolean", default = true },
        pitFuelRatePct = { kind = "int", min = 1, max = 100, default = 5 },
        pitRepairMaxS = { kind = "int", min = 0, max = 600, default = 60 },
        -- tyre changes, apart from repairs : only while the server's RacePits.ExperimentalTyres is on
        -- (services/config.lua). The time is the set's, a plugin's tyre option can have its own
        pitTyres = { kind = "boolean", default = true },
        pitTyreChangeS = { kind = "int", min = 0, max = 120, default = 10 },
        startFuelPct = { kind = "int", min = 5, max = 100, default = 100 },
        pitTow = { kind = "boolean", default = true },
        -- km/h a tow to the pits is held at, for the route back (raceGrid.lua's racePit "tow")
        pitTowSpeed = { kind = "int", min = 10, max = 200, default = 50 },
        pitReturn = { kind = "boolean", default = false },
    },
    PIT_SPEED_MIN = 20,
    PIT_SPEED_MAX = 150,
    PIT_SPEED_DEFAULT = 60,

    -- the reset speed limit's own bounds, km/h (resetSpeedLimitEnabled/resetSpeedLimitKmh): the
    -- slider's hard range, and what an unset/garbage value falls back to
    RESET_SPEED_MIN = 1,
    RESET_SPEED_MAX = 300,
    RESET_SPEED_DEFAULT = 20,

    ---@type BJRace[] races for the current map
    data = {},
}

--- Real, confirmed bug fixed by existing at all: `step` used to be a client-authored field, just
--- like `parents`. But a branch alternate created LATER than the gates around it (the normal way
--- to build "gate 1 splits into 2 and 3, both rejoining at 4": place 1, 2, 4 first, then go back
--- and add 3 as 2's alternate) defaults its OWN `step` to "how many gates existed at the moment IT
--- was created", which has no relationship to where it ends up sitting in the route once its
--- `parents` are pointed at gate 1. A real live report confirmed exactly this: "when I went
--- through 3, it said 6" (3 was simply the 6th gate ever created, its `step` never manually
--- re-synced to match 2's own step once wired up as a second alternate). `step` is no longer
--- trusted from the client at all: it's derived here from the `parents` graph itself, the same
--- source of truth the crossing-validation logic already reads, so it structurally can't drift
--- out of sync with what the author actually linked, regardless of creation order.
---@param race BJRace
local function deriveStepsFromParents(race)
    local resolved = {}
    -- Real, confirmed bug fixed here (live report: adding a second, real parent alongside "Start"
    -- silently stripped a gate's own step-1/Start-Finish status, even with "Start" still sitting
    -- right there in its own parents list. And removing "Start" entirely in favor of a real link
    -- back from the route's own last gate(s) (the natural way to author a visible closing segment)
    -- left NOTHING at step 1 at all, so a lap could never be detected as complete: "an infinitely
    -- looping race where laps didn't count"). This used to require a gate's parents to be
    -- EXCLUSIVELY the "start" sentinel (0) to grant step 1 at all. Fixed to grant step 1 any time 0
    -- is present among a gate's parents, regardless of whatever real gates are also listed
    -- alongside it: a gate can now genuinely be "reachable from the start grid OR from the route's
    -- own last gate(s)" and still correctly be treated as the loop's own anchor either way.
    for i, g in ipairs(race.gates) do
        if table.includes(g.parents, 0) then
            resolved[i] = 1
        end
    end
    -- Iterative fixed-point resolution: a gate becomes resolvable once every one of its own real
    -- parents has itself already been resolved, same as a topological sort but without needing to
    -- build an explicit sorted order first. Bounded at #gates passes: a well-formed route can
    -- never need more (each pass resolves at least one more gate, or the graph has a real cycle
    -- and no further pass would help anyway)
    local changed, iterations = true, 0
    while changed and iterations < #race.gates do
        changed, iterations = false, iterations + 1
        for i, g in ipairs(race.gates) do
            if not resolved[i] then
                local ready, maxParentStep = true, 0
                for _, p in ipairs(g.parents) do
                    if p ~= 0 then
                        if resolved[p] then
                            maxParentStep = math.max(maxParentStep, resolved[p])
                        else
                            ready = false
                        end
                    end
                end
                if ready then
                    resolved[i] = maxParentStep + 1
                    changed = true
                end
            end
        end
    end
    -- Anything still unresolved here means a genuine cycle among real gates (not the intentional
    -- step-1 loop-closing exception, which never routes through this graph at all): a malformed
    -- setup that can't produce a meaningful progress number regardless, so this just falls back to
    -- SOME number rather than leaving `step` nil and crashing whatever reads it downstream. Real,
    -- confirmed bug fixed here: that fallback used to be the gate's own array position, which for
    -- a gate that happens to sit at position 1 (or, on a branching race, any gate whose `parents`
    -- loop back on itself through a shared multi-parent node, e.g. two step-1 alternates both
    -- feeding into the same next gate) collides with a REAL step-1 value, silently mislabeling an
    -- unrelated gate as the loop's own Start/Finish and handing it the unconditional step-1
    -- loop-closing bypass it was never meant to have. Falling back to `#race.gates + i` instead
    -- guarantees this can never coincide with a genuine step (every real step is <= #race.gates),
    -- so a cyclic/malformed graph still fails loudly and visibly (every affected gate reads some
    -- implausibly large step) rather than quietly pretending to be a valid start/finish line.
    for i, g in ipairs(race.gates) do
        g.step = resolved[i] or (#race.gates + i)
    end
end

--- Shared by sanitizeRace (runs at save time) AND loadData (runs at boot/map-change, for races
--- saved before this feature existed and never re-saved since). Extracted specifically because a
--- gate's `step` is read UNCONDITIONALLY server-side once a race is actually running
--- (raceGrid.lua's raceGateCrossed indexes gateTimes by it regardless of branchingEnabled), so a
--- legacy race whose gates have never had this field backfilled would hit a hard "table index is
--- nil" Lua error the first time anyone actually raced it, not just a display glitch. Running this
--- at load time too closes that gap without requiring every race author to individually re-open
--- and re-save their race first.
---@param race BJRace
local function normalizeGateSteps(race)
    race.branchingEnabled = race.branchingEnabled == true
    if race.branchingEnabled then
        for i, g in ipairs(race.gates) do
            if not table.isArray(g.parents) then g.parents = { i - 1 } end
            g.parents = table.filter(g.parents, function(p)
                p = tonumber(p)
                return p ~= nil and p ~= i and p >= 0 and p <= #race.gates
            end)
            -- De-duplicated defensively (confirmed real, not theoretical): the editor's own
            -- `table.assign`-based partial-gate update used to recursively MERGE a shorter new
            -- `parents` array into the old, longer one instead of replacing it wholesale, leaving a
            -- stale trailing entry from the old array in place and silently duplicating whatever
            -- value already sat there (removing one of two parents could echo back with the
            -- REMAINING one duplicated). That editor-side bug is fixed at its own source
            -- (ui/raceEditor.lua's onSetGate), but a duplicate that was already saved before that
            -- fix shipped would otherwise persist forever without getting cleaned up on its own.
            -- This catches that case (and any other future source of a duplicate) for free,
            -- at both save and load time, same as the rest of this function's own safety net.
            local seen, deduped = {}, {}
            for _, p in ipairs(g.parents) do
                if not seen[p] then
                    seen[p] = true
                    table.insert(deduped, p)
                end
            end
            g.parents = deduped
            if #g.parents == 0 then g.parents = { 0 } end
            g.isFinish = g.isFinish == true or nil
        end
        deriveStepsFromParents(race)
        if not race.loopable and not table.any(race.gates, function(g) return g.isFinish end) then
            race.gates[#race.gates].isFinish = true
        end
    else
        for i, g in ipairs(race.gates) do
            g.step = i
            g.parents = { i - 1 }
            g.isFinish = (i == #race.gates) or nil
        end
    end
end

-- a race's props : services/props.lua (shared with the arenas'), its limit (services_props.MAX)
-- and its checks

--- the plugin API (services/api.lua) : a map's races changed (added, edited, deleted, imported),
--- for a plugin keeping a copy of them to fetch them again
---@param mapName string
local function notifyRacesChanged(mapName)
    if services_api then services_api.racesChanged(mapName) end
end

---@param v any
---@return {x: number, y: number, z: number}?
local function sanePoint(v) return services_props.sanePoint(v) end

---@param props any
---@return table[]? props, string? err
local function sanitizeProps(props) return services_props.sanitize(props, "A race") end

--- one pit setting's value, checked (nil : not a valid one)
---@param key string a M.PIT_SETTINGS key
---@param v any
---@return boolean|integer|nil
function M.pitSettingValue(key, v)
    local spec = M.PIT_SETTINGS[key]
    if not spec or v == nil then return nil end
    if spec.kind == "boolean" then
        if type(v) == "boolean" then return v end
        return nil
    end
    v = tonumber(v)
    if not v or v ~= v then return nil end
    return math.clamp(math.floor(v), spec.min, spec.max)
end

---@param v any
---@return BJRacePitLine?
local function sanitizePitLine(v)
    if type(v) ~= "table" then return nil end
    local pos, dir = sanePoint(v.pos), sanePoint(v.dir)
    local width, height = tonumber(v.width), tonumber(v.height)
    if not pos or not dir or not width or not height then return nil end
    return { pos = pos, dir = dir, width = math.clamp(width, 1, 100), height = math.clamp(height, 1, 50) }
end

--- a race's pit lane, checked : nil when it isn't one (no lines yet is no pit lane)
---@param pit any
---@param gateCount integer
---@return BJRacePit?
local function sanitizePit(pit, gateCount)
    if type(pit) ~= "table" then return nil end
    local entry, exit = sanitizePitLine(pit.entry), sanitizePitLine(pit.exit)
    if not entry and not exit then return nil end
    local function step(v)
        v = tonumber(v)
        if not v or v ~= v then return nil end
        return math.clamp(math.floor(v), 1, gateCount)
    end
    return {
        entry = entry,
        exit = exit,
        fromStep = step(pit.fromStep),
        toStep = step(pit.toStep),
        speedLimitKmh = math.clamp(math.floor(tonumber(pit.speedLimitKmh) or M.PIT_SPEED_DEFAULT),
            M.PIT_SPEED_MIN, M.PIT_SPEED_MAX),
    }
end

---@param v any
---@return {pos: table, dir: table, width: number?, length: number?}?
local function sanitizePitBox(v)
    if type(v) ~= "table" then return nil end
    local pos, dir = sanePoint(v.pos), sanePoint(v.dir)
    if not pos or not dir then return nil end
    local width, length = tonumber(v.width), tonumber(v.length)
    return { pos = pos, dir = dir, width = width and math.clamp(width, 1.5, 10) or nil,
        length = length and math.clamp(length, 3, 30) or nil }
end

--- the pits can be used : a circuit (not a branching one) with both lines, the steps they join,
--- and a box for every start slot. Otherwise a race runs without them, as before
---@param race BJRace?
---@return boolean
function M.pitsUsable(race)
    local pit = race and race.pit
    if not pit or not race.loopable or race.branchingEnabled then return false end
    if not pit.entry or not pit.exit or not pit.fromStep or not pit.toStep then return false end
    if pit.fromStep > #race.gates or pit.toStep > #race.gates or pit.fromStep == pit.toStep then return false end
    if not table.isArray(race.startPositions) or #race.startPositions == 0 then return false end
    for _, sp in ipairs(race.startPositions) do
        if type(sp.pit) ~= "table" then return false end
    end
    return true
end

---@param race BJRace
---@param existingRaces BJRace[]? defaults to M.data (the current map's own races): only ever
---passed explicitly by the legacy race importer below, which may be preparing a race for a
---DIFFERENT map than the one currently loaded (it scans every legacy file found, not just the
---current map's) and needs the duplicate-name check to compare against THAT map's own races, not
---whatever happens to be loaded in memory right now
---@return string? error
local function sanitizeRace(race, existingRaces)
    existingRaces = existingRaces or M.data
    -- 40, not the old 150: matches the editor's own new maxlength (see the plan file's note on
    -- also applying a character limit to every other player-enterable name field eventually).
    -- Tightened here too so a race created via a path that bypasses the editor's own input limit
    -- (chat/console/a future API) can't still slip in an oversized name
    if type(race.name) ~= "string" or #race.name:trim() < 3 or #race.name:trim() > 40 then
        return "Invalid name"
    elseif not table.includes(M.MODES, race.mode) then
        return "Invalid mode"
    elseif not table.isArray(race.gates) or #race.gates < 2 then
        return "A race needs at least 2 gates"
    elseif table.any(race.gates, function(g)
            return type(g.pos) ~= "table" or type(g.dir) ~= "table" or
                type(g.width) ~= "number" or type(g.height) ~= "number"
        end) then
        return "Invalid gate data"
    elseif not table.isArray(race.startPositions) or #race.startPositions < 1 then
        return "A race needs at least 1 start position"
    elseif table.any(race.startPositions, function(s)
            return type(s.pos) ~= "table" or type(s.dir) ~= "table"
        end) then
        return "Invalid start position data"
    end

    local props, propsErr = sanitizeProps(race.props)
    if not props then return propsErr end
    race.props = props

    -- the pit lane, and each slot's box (the slot's other fields as they were)
    race.pit = sanitizePit(race.pit, #race.gates)
    for _, sp in ipairs(race.startPositions) do
        sp.pit = sanitizePitBox(sp.pit)
    end

    race.sectorCount = math.max(1, math.min(math.floor(tonumber(race.sectorCount) or 3), #race.gates, 12))
    race.manualSectors = race.manualSectors == true
    race.oneWayGates = race.oneWayGates == true
    race.freeroam = race.freeroam == true
    table.forEach(race.gates, function(g)
        g.sector = g.sector == true or nil
        -- mandatory-stop was removed outright (never actually implemented, see raceRunner.lua/
        -- raceGrid.lua's own former "NOT YET IMPLEMENTED" notes) ; scrubbed here too so a gate
        -- saved back through the editor sheds any stray `stand` flag left over from before
        g.stand = nil
    end)

    -- branching paths : see BJRace.branchingEnabled's own doc comment above, and
    -- normalizeGateSteps's own comment for why this same normalization also runs at load time
    normalizeGateSteps(race)

    -- "single"/"pool" only actually mean anything with a real capture already present (see
    -- vehicles.lua's getFullConfig/getCurrentConfigIdentity, client-side) ; silently falls back to
    -- "free" rather than rejecting the save outright, since this could be either a genuinely
    -- missing capture (editor never used to set one up yet) or a stray/malformed submission
    -- bypassing it, and "no restriction yet" is itself a perfectly valid state while a host is
    -- still setting one up
    if race.vehicleRestrictionMode == "single" and
        type(race.vehicleRestrictionModel) == "string" and #race.vehicleRestrictionModel > 0 and
        type(race.vehicleRestrictionParts) == "table" and table.length(race.vehicleRestrictionParts) > 0 then
        race.vehicleRestrictionMode = "single"
        race.vehicleRestrictionVars = type(race.vehicleRestrictionVars) == "table" and race.vehicleRestrictionVars or {}
        race.vehicleRestrictionPaints = type(race.vehicleRestrictionPaints) == "table" and race.vehicleRestrictionPaints or {}
    elseif race.vehicleRestrictionMode == "pool" and tonumber(race.vehicleRestrictionPoolPresetId) and
        services_vehiclePresets.getById(tonumber(race.vehicleRestrictionPoolPresetId)) then
        race.vehicleRestrictionMode = "pool"
        race.vehicleRestrictionPoolPresetId = tonumber(race.vehicleRestrictionPoolPresetId)
    else
        race.vehicleRestrictionMode = "free"
    end

    race.defaults = race.defaults or {}
    if not table.includes(M.RESPAWN_STRATEGIES, race.defaults.respawnStrategy) then
        race.defaults.respawnStrategy = M.RESPAWN_STRATEGIES.LASTCHECKPOINT
    end
    if not table.includes(M.PLACEMENT_MODES, race.defaults.placementMode) then
        race.defaults.placementMode = M.PLACEMENT_MODES.RANDOM
    end
    -- a race with only one grid slot can never actually be joined by anyone else (raceJoin caps
    -- participants at #startPositions), so normalize the saved default here too, not just at
    -- raceStart time: the editor's own state can't drift out of sync with what the toggle
    -- would even mean once a race is edited down to a single start position
    race.defaults.joinable = race.defaults.joinable == true and #race.startPositions > 1
    race.defaults.gridTimeout = tonumber(race.defaults.gridTimeout) or 180
    race.defaults.gridReadyTimeout = tonumber(race.defaults.gridReadyTimeout) or 10
    race.defaults.countdown = tonumber(race.defaults.countdown) or 10
    race.defaults.dnfEnabled = race.defaults.dnfEnabled ~= false
    race.defaults.dnfTimeout = math.max(3, tonumber(race.defaults.dnfTimeout) or 30)
    race.defaults.rejoinGraceMinutes = math.clamp(math.floor(tonumber(race.defaults.rejoinGraceMinutes) or 10), 0, 120)
    race.defaults.resetPenaltyEnabled = race.defaults.resetPenaltyEnabled == true
    race.defaults.resetPenaltySeconds = math.max(1, tonumber(race.defaults.resetPenaltySeconds) or 5)
    race.defaults.resetPenaltyMode = race.defaults.resetPenaltyMode == "time" and "time" or "hold"
    -- the reset speed limit (a tickbox and a limit, per direct request) : a reset or recover is
    -- refused outright while the car is moving faster than this, so one can't be used as an
    -- airbrake - press it mid-crash and you keep the crash. Off by default, and moot under
    -- "norespawn" (every reset type is already blocked outright there), which is why both fields
    -- are hidden in the UI whenever that strategy is the one picked
    race.defaults.resetSpeedLimitEnabled = race.defaults.resetSpeedLimitEnabled == true
    race.defaults.resetSpeedLimitKmh = math.clamp(
        math.floor(tonumber(race.defaults.resetSpeedLimitKmh) or M.RESET_SPEED_DEFAULT),
        M.RESET_SPEED_MIN, M.RESET_SPEED_MAX)
    race.defaults.autoSpectateOnFinish = race.defaults.autoSpectateOnFinish ~= false
    race.defaults.disableNodegrabber = race.defaults.disableNodegrabber ~= false
    race.defaults.disableCameras = race.defaults.disableCameras ~= false
    race.defaults.disableGravityChange = race.defaults.disableGravityChange ~= false
    race.defaults.ghostOnCountdown = race.defaults.ghostOnCountdown ~= false
    race.defaults.disableCollisions = race.defaults.disableCollisions == true
    race.defaults.ghostBackmarkers = race.defaults.ghostBackmarkers == true
    race.defaults.hideOthers = race.defaults.hideOthers == true
    race.defaults.startLights = race.defaults.startLights == true
    race.defaults.jumpStartPenaltyS = math.clamp(tonumber(race.defaults.jumpStartPenaltyS) or 5, 0, 60)
    -- a start kind of the race's own (a race run without phases) : checked by racePhases.sanitize
    -- when the session's built, so only the shape is kept here
    race.defaults.start = type(race.defaults.start) == "string" and race.defaults.start or nil
    race.defaults.groupSize = race.defaults.groupSize and
        math.clamp(math.floor(tonumber(race.defaults.groupSize) or 2), 2, 64) or nil
    race.defaults.intervalS = race.defaults.intervalS and
        math.clamp(math.floor(tonumber(race.defaults.intervalS) or 10), 3, 600) or nil
    race.defaults.flyingStart = race.defaults.flyingStart == true
    race.defaults.outLap = race.defaults.outLap == true
    race.defaults.showGateNametags = race.defaults.showGateNametags == true
    race.defaults.limitVisibleGates = race.defaults.limitVisibleGates ~= false
    race.defaults.visibleGateCount = math.max(1, math.min(math.floor(tonumber(race.defaults.visibleGateCount) or 2), 5))
    race.defaults.showGates = race.defaults.showGates ~= false
    race.defaults.waypointBeams = race.defaults.waypointBeams ~= false
    race.defaults.allowTuning = race.defaults.allowTuning ~= false
    race.defaults.randomizeVehiclePool = race.defaults.randomizeVehiclePool == true
    for key, spec in pairs(M.PIT_SETTINGS) do
        local v = M.pitSettingValue(key, race.defaults[key])
        if v == nil then v = spec.default end
        race.defaults[key] = v
    end
    if race.defaults.laps ~= nil then
        race.defaults.laps = math.max(1, math.floor(tonumber(race.defaults.laps) or 1))
    end
    -- a timed race's length, and an event in phases (services/racePhases.lua) : the start menu's
    -- starting point for this race
    local minutes = tonumber(race.defaults.timeLimitMin)
    race.defaults.timeLimitMin = minutes and minutes > 0 and math.clamp(minutes, 0.1, 1440) or nil
    race.defaults.afterTime = ({ leader = true, own = true, stop = true })[race.defaults.afterTime] and
        race.defaults.afterTime or nil
    if race.defaults.phases ~= nil then
        race.defaults.phases = services_racePhases and services_racePhases.sanitize(race.defaults.phases, race) or nil
    end
    race.defaults.result = race.defaults.phases and services_racePhases.sanitizeResult(race.defaults.result) or nil
    -- server plugins' own race options (services/pluginUi.lua), checked against the plugins running
    if services_pluginUi then
        race.defaults.plugins = services_pluginUi.raceDefaults(race.defaults.plugins)
    elseif type(race.defaults.plugins) ~= "table" then
        race.defaults.plugins = nil
    end

    local duplicate = table.find(existingRaces, function(r)
        return r.id ~= race.id and r.name:lower() == race.name:trim():lower()
    end)
    if duplicate then return "A race with this name already exists" end
end

--- Legacy BeamJoy Free (BJI) race importer. BJI stores races in one `<mapName>_races.json` file
--- per map under `<dbPath>/scenarii/` (a plain JSON array of race objects), same folder convention
--- already established by the Hunter arena importer above. Per direct request, this is
--- NON-DESTRUCTIVE: every convertible race is ADDED as a brand-new race (a fresh id, never
--- touching/overwriting anything already in the list); a name collision with an existing race is
--- skipped and reported, never silently renamed or overwritten. Like the Hunter importer, this
--- operates on EVERY map found at once, not just the currently-loaded one: an admin migrating a
--- whole server's worth of old data shouldn't have to switch maps repeatedly to import each one.
local LEGACY_DIR = "scenarii"

---@param ax number
---@param ay number
---@param bx number
---@param by number
---@return number dx, number dy normalized direction from (ax,ay) to (bx,by), or 0,0 if the two
---points are (near-)identical
local function deltaNormalized(ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 1e-3 then return 0, 0 end
    return dx / len, dy / len
end

--- Real, confirmed bug fixed here (live report with actual source data attached, "gates
--- sometimes rotated at strange angles", reproduced even on a genuinely non-branching race):
--- this used to always IGNORE BJI's own waypoint `rot` for gates outright, reasoning it was "a
--- raw captured vehicle-rotation quaternion with no more meaning for a pure radius-trigger
--- checkpoint than the one already flagged for Hunter's spawn import", and derived a direction
--- from the route's own topology instead (point toward this gate's own children). Checked against
--- the reported race's real exported data: BJI's waypoints are frequently 60-300m apart on a
--- circuit that curves between them, so a straight chord to the next waypoint routinely points
--- nowhere near the actual LOCAL road heading at the gate itself, exactly the "rotated at a
--- strange angle" symptom, reproducing even with zero branching involved, since the chord method
--- never depended on branching to begin with. `rot` (via quatToFlatDir, same helper this file's
--- own convertLegacyStartPositions and Hunter's own spawn import already trust for the identical
--- purpose) turned out to diverge from the chord direction by anywhere from ~0 to ~90 degrees
--- across that same real race, exactly the signature of it capturing genuine local heading the
--- chord approximation can't. `rot` is now used directly whenever present ; the topology-derived
--- heuristic below is kept only as a fallback for the rare gate missing usable rot data (an older
--- export, or a hand-edited file), not the default path anymore.
---@param gates BJRaceGate[] already positioned, with `parents` already resolved to real indices
---@param children table<integer, integer[]> gate index -> array of its own children's indices
---@param onlyIndices table<integer, true> only these gate indices get a derived direction (every
---other gate already has a real rot-derived one, see convertLegacyRaceGates)
local function deriveLegacyGateDirections(gates, children, onlyIndices)
    for i, g in ipairs(gates) do
        if onlyIndices[i] then
            local dx, dy = 0, 0
            local kids = children[i]
            if kids then
                for _, childIdx in ipairs(kids) do
                    local cx, cy = deltaNormalized(g.pos.x, g.pos.y, gates[childIdx].pos.x, gates[childIdx].pos.y)
                    dx, dy = dx + cx, dy + cy
                end
            end
            local len = math.sqrt(dx * dx + dy * dy)
            if len < 1e-3 then
                local realParent
                for _, p in ipairs(g.parents) do
                    if p > 0 then
                        realParent = p
                        break
                    end
                end
                if realParent then
                    dx, dy = deltaNormalized(gates[realParent].pos.x, gates[realParent].pos.y, g.pos.x, g.pos.y)
                    len = math.sqrt(dx * dx + dy * dy)
                end
            end
            if len < 1e-3 then
                dx, dy = 1, 0
            else
                dx, dy = dx / len, dy / len
            end
            g.dir = { x = dx, y = dy, z = 0 }
        end
    end
end

--- Flattens BJI's `steps[][]` (parallel waypoint alternates per ordinal step) into this fork's own
--- flat gate array + `parents` (by index, not name: BJI references waypoints by their own unique
--- `name` string, or the literal "start" sentinel). `step`/`isFinish` for a genuinely branching
--- result are left for deriveStepsFromParents/the finish-flagging below to fill in; nothing here
--- needs to preserve BJI's own step GROUPING once the graph edges themselves are captured.
---@param steps {name:string, pos:table, rot:table, radius:number, parents:string[]?}[][]
---@param loopable boolean
---@return BJRaceGate[]? gates, boolean branching
local function convertLegacyRaceGates(steps, loopable)
    if not table.isArray(steps) or #steps == 0 then return nil end

    local gates, nameToIndex = {}, {}
    local branching = table.any(steps, function(step) return table.isArray(step) and #step > 1 end)
    for _, step in ipairs(steps) do
        if not table.isArray(step) then return nil end
        for _, wp in ipairs(step) do
            if type(wp) ~= "table" or type(wp.pos) ~= "table" or type(wp.name) ~= "string" or #wp.name == 0 then
                return nil
            end
            local hasRot = type(wp.rot) == "table"
            table.insert(gates, {
                pos = { x = tonumber(wp.pos.x) or 0, y = tonumber(wp.pos.y) or 0, z = tonumber(wp.pos.z) or 0 },
                dir = hasRot and services_hunter.quatToFlatDir(wp.rot) or { x = 1, y = 0, z = 0 }, -- placeholder
                -- if !hasRot, replaced below by deriveLegacyGateDirections once every gate exists
                width = math.max(2, (tonumber(wp.radius) or 3) * 2),
                height = math.max(2, (tonumber(wp.radius) or 3) * 2),
                parents = {}, -- filled in below, once every name is known
                -- transient, stripped before this function returns: survives the loopable
                -- rewrite's own array reordering below since it travels on the gate object itself,
                -- unlike a plain index-based set built at this creation-time indexing would
                needsDerivedDir = not hasRot or nil,
            })
            nameToIndex[wp.name] = #gates
        end
    end

    local gateIndex = 0
    for _, step in ipairs(steps) do
        for _, wp in ipairs(step) do
            gateIndex = gateIndex + 1
            local parents = {}
            if type(wp.parents) == "table" then
                for _, p in ipairs(wp.parents) do
                    if p == "start" then
                        table.insert(parents, 0)
                    elseif nameToIndex[p] then
                        table.insert(parents, nameToIndex[p])
                    end
                end
            end
            if #parents == 0 then parents = { 0 } end
            if #parents > 1 then branching = true end
            gates[gateIndex].parents = parents
        end
    end

    -- Real, confirmed bug fixed here (live report against two actual imported BJI races, "Sawmill
    -- Long"/"Gas Station Loop": the start/finish line ends up on the wrong gate, and the loop
    -- doesn't visibly close back to it). BJI's own steps[][] format always chains a genesis
    -- gate(s) parented straight to its literal "start" sentinel through to a terminal gate(s)
    -- nothing else parents ("finish", or an alternate ending like "pit"); BJI's own lap-restart is
    -- purely procedural (replay the same steps sequence again), never an explicit graph edge back
    -- from the terminal to the genesis. Checking the real, live-measured positions of both
    -- reported races against their own recorded grid start confirmed the terminal gate(s), not the
    -- genesis gate(s), are the ones actually sitting back at the real start/finish line (e.g. Gas
    -- Station Loop's "finish"/"pit" sit ~12-21m from the grid, its "wp2" genesis sits ~175m away),
    -- exactly matching real-world track design (the pits/start line are the same physical spot).
    -- This fork's own loop-closing mechanic needs the step-1 gate itself to BE that physically-
    -- adjacent-to-grid spot (raceGrid.lua's raceGateCrossed treats *re*-crossing step 1 as closing
    -- every lap, unconditionally, regardless of `parents`), so for a loopable race the genesis/
    -- terminal roles are swapped here: the (possibly several, parallel) terminal gate(s) become
    -- the new genesis (parented straight to the sentinel), and the old genesis gate(s) get rewired
    -- to be reached FROM the terminal(s) instead.
    if loopable then
        local isParentOf = {}
        for _, g in ipairs(gates) do
            for _, p in ipairs(g.parents) do
                if p > 0 then isParentOf[p] = true end
            end
        end
        local terminals = {}
        for i in ipairs(gates) do
            if not isParentOf[i] then table.insert(terminals, i) end
        end
        local genesis = {}
        for i, g in ipairs(gates) do
            if table.includes(g.parents, 0) then table.insert(genesis, i) end
        end
        local terminalSet = {}
        for _, t in ipairs(terminals) do terminalSet[t] = true end
        local needsRotation = #terminals > 0 and #genesis > 0 and
            table.any(genesis, function(g) return not terminalSet[g] end)
        if needsRotation then
            -- Real, confirmed bug fixed here (live report: imported gates "sometimes rotated at
            -- strange angles", against a race with multiple parallel start/finish lanes). The
            -- rewiring below used to connect EVERY genesis gate to EVERY terminal (a full
            -- bipartite cross-product) whenever more than one of either existed, e.g. two lanes
            -- each ending at their own physically-separate finish checkpoint, instead of only its
            -- own lane's actual terminal. deriveLegacyGateDirections then averaged each terminal's
            -- direction across ALL genesis gates as children, including ones never actually
            -- reachable from it, pulling a lane's own start/finish gate diagonally toward a
            -- completely unrelated lane's next checkpoint instead of pointing straight down its
            -- own lane. Fixed by only connecting a genesis gate to the terminal(s) actually
            -- reachable FROM it, computed via a plain forward BFS over the ORIGINAL (pre-rewire)
            -- parent chain, before any of the parents below get mutated.
            local preRewireChildren = {}
            for i, g in ipairs(gates) do
                for _, p in ipairs(g.parents) do
                    if p > 0 then
                        preRewireChildren[p] = preRewireChildren[p] or {}
                        table.insert(preRewireChildren[p], i)
                    end
                end
            end
            ---@param fromIdx integer
            ---@return table<integer, true> every terminal gate index reachable from fromIdx by
            ---walking preRewireChildren forward (the original, pre-rewire DAG: strictly genesis ->
            ---... -> terminal, so no cycle risk here)
            local function reachableTerminals(fromIdx)
                local seen, found, frontier = { [fromIdx] = true }, {}, { fromIdx }
                while #frontier > 0 do
                    local nextFrontier = {}
                    for _, idx in ipairs(frontier) do
                        if terminalSet[idx] then found[idx] = true end
                        for _, child in ipairs(preRewireChildren[idx] or {}) do
                            if not seen[child] then
                                seen[child] = true
                                table.insert(nextFrontier, child)
                            end
                        end
                    end
                    frontier = nextFrontier
                end
                return found
            end

            -- 1. Rewire the graph: the (possibly several, parallel) terminal gate(s) become the
            -- new genesis (parented straight to the sentinel), the old genesis gate(s) get rewired
            -- to be reached FROM their own lane's terminal(s) instead. deriveStepsFromParents
            -- (already required for any branching race, see normalizeGateSteps) recomputes every
            -- gate's `step` correctly from this regardless of the gates array's own physical
            -- order, so only force branchingEnabled on when a real fork actually exists (start,
            -- finish, or both): a genuinely simple single-path loop stays non-branching, keeping
            -- its sector timing / visible-gate-limit support instead of losing both purely as a
            -- side effect of this fix
            for _, g in ipairs(genesis) do
                local gate = gates[g]
                local newParents = {}
                for _, p in ipairs(gate.parents) do
                    if p ~= 0 then table.insert(newParents, p) end
                end
                local ownTerminals = reachableTerminals(g)
                if next(ownTerminals) then
                    for t in pairs(ownTerminals) do table.insert(newParents, t) end
                else
                    -- defensive fallback, shouldn't happen for a well-formed chain (every genesis
                    -- eventually reaches SOME terminal): better a loop that closes onto the wrong
                    -- lane than one that can never close at all
                    for _, t in ipairs(terminals) do table.insert(newParents, t) end
                end
                gate.parents = newParents
            end
            for _, t in ipairs(terminals) do
                gates[t].parents = { 0 }
            end
            if #genesis > 1 or #terminals > 1 then branching = true end

            -- 2. Physically move every terminal gate to the FRONT of the array (in original
            -- relative order), so array position (not just the derived `step`) matches this
            -- fork's own "gate 1 is the start/finish line" editor convention, exactly like a
            -- natively-authored race already gets by construction. Everything else follows in its
            -- original relative order after them. `.parents` references are index-based, so every
            -- gate's own list has to be remapped through the old->new index table too.
            local oldToNew, newGates = {}, {}
            for _, t in ipairs(terminals) do
                table.insert(newGates, gates[t])
                oldToNew[t] = #newGates
            end
            for i, g in ipairs(gates) do
                if not terminalSet[i] then
                    table.insert(newGates, g)
                    oldToNew[i] = #newGates
                end
            end
            for _, g in ipairs(newGates) do
                local remapped = {}
                for _, p in ipairs(g.parents) do
                    table.insert(remapped, p == 0 and 0 or oldToNew[p])
                end
                g.parents = remapped
            end
            gates = newGates
        end
    end

    local children = {}
    local needsDerivedDir = {}
    for i, g in ipairs(gates) do
        for _, p in ipairs(g.parents) do
            if p > 0 then
                children[p] = children[p] or {}
                table.insert(children[p], i)
            end
        end
        if g.needsDerivedDir then
            needsDerivedDir[i] = true
            g.needsDerivedDir = nil -- transient, never part of the real BJRaceGate shape
        end
    end
    deriveLegacyGateDirections(gates, children, needsDerivedDir)

    -- finish flagging : only meaningful for a branching, non-loopable race (a loopable race's own
    -- finish is always "re-crossing the step-1 gate" regardless of this flag, and a non-branching
    -- race gets its own last-gate-is-finish default from sanitizeRace/normalizeGateSteps instead)
    if branching and not loopable then
        for _, wp in ipairs(steps[#steps]) do
            local idx = nameToIndex[wp.name]
            if idx then gates[idx].isFinish = true end
        end
    end

    return gates, branching
end

---@param entries {pos: table, rot: table}[]?
---@return {pos: {x:number,y:number,z:number}, dir: {x:number,y:number,z:number}}[]
local function convertLegacyStartPositions(entries)
    local result = {}
    if type(entries) == "table" then
        for _, e in ipairs(entries) do
            if type(e) == "table" and type(e.pos) == "table" then
                table.insert(result, {
                    pos = { x = tonumber(e.pos.x) or 0, y = tonumber(e.pos.y) or 0, z = tonumber(e.pos.z) or 0 },
                    -- unlike gate direction above, a start position's own captured rotation IS a
                    -- genuine, meaningful facing (which way to point at the grid), using the same
                    -- reasoning and same already-verified math as Hunter's own spawn import
                    dir = type(e.rot) == "table" and services_hunter.quatToFlatDir(e.rot) or { x = 1, y = 0, z = 0 },
                })
            end
        end
    end
    return result
end

---@param oldData table raw parsed BJI race object
---@return BJRace? unsaved (no id yet) ; nil if fundamentally unconvertible (missing/invalid
---steps or start positions)
local function convertLegacyRace(oldData)
    if type(oldData) ~= "table" then return nil end
    local loopable = oldData.loopable == true
    local gates, branching = convertLegacyRaceGates(oldData.steps, loopable)
    if not gates or #gates < 2 then return nil end
    local startPositions = convertLegacyStartPositions(oldData.startPositions)
    if #startPositions == 0 then return nil end

    -- sanitizeRace enforces a 40-char max (added after this importer was first built, see its own
    -- "not the old 150" comment) ; a real legacy race name routinely exceeds that (BJRally/BJI
    -- allowed much longer descriptive names), and this importer would otherwise unconditionally
    -- fail sanitation for every one of those instead of importing a truncated name
    local importedName = type(oldData.name) == "string" and oldData.name:trim() or ""
    if #importedName < 3 then
        importedName = "Imported Race"
    elseif #importedName > 40 then
        importedName = importedName:sub(1, 40):trim()
    end

    return {
        name = importedName,
        -- Credits the ORIGINAL BJI author, not whoever ran the import: raceSave's own new-race
        -- path (the only other place `author` gets stamped) would otherwise leave every imported
        -- race attributed to nobody but the admin who happened to click Import, silently erasing
        -- whoever actually built the route. This importer bypasses raceSave entirely (writes
        -- straight to disk via dao_activity.save), so nothing else was ever setting this field
        author = type(oldData.author) == "string" and oldData.author or "console",
        mode = M.MODES.GRID,
        loopable = loopable,
        distance = 0,
        gates = gates,
        startPositions = startPositions,
        branchingEnabled = branching,
        sectorCount = 3,
        manualSectors = false,
        vehicleRestrictionMode = "free",
        defaults = {
            respawnStrategy = M.RESPAWN_STRATEGIES.LASTCHECKPOINT,
            joinable = false,
            gridTimeout = 180,
            gridReadyTimeout = 10,
            countdown = 10,
            laps = 3,
        },
    }
end

---@return {key: string, map: string, name: string, author: string, gateCount: integer, startCount: integer, loopable: boolean, branching: boolean, conflict: boolean, invalid: boolean}[]
local function scanLegacyRaces()
    local results = {}
    local dir = dao_main.dbPath .. "/" .. LEGACY_DIR
    if not FS.Exists(dir) then return results end
    for _, filename in pairs(FS.ListFiles(dir)) do
        local mapName = filename:match("^(.+)_races%.json$")
        if mapName then
            local raw = dao_main.get(LEGACY_DIR .. "/" .. filename)
            if table.isArray(raw) then
                local isCurrentMap = mapName == services_core.getCurrentMap()
                local existing = isCurrentMap and M.data or (dao_activity.get(mapName, M.ACTIVITY_TYPE) or {})
                for index, oldRace in ipairs(raw) do
                    local converted = convertLegacyRace(oldRace)
                    if converted then
                        local err = sanitizeRace(converted, existing)
                        table.insert(results, {
                            key = mapName .. "#" .. index,
                            map = mapName,
                            name = converted.name,
                            author = converted.author,
                            gateCount = #converted.gates,
                            startCount = #converted.startPositions,
                            loopable = converted.loopable == true,
                            branching = converted.branchingEnabled == true,
                            conflict = err == "A race with this name already exists",
                            invalid = err ~= nil and err ~= "A race with this name already exists",
                        })
                    end
                end
            end
        end
    end
    return results
end

---@param ctxt BJSContext
local function raceLegacyImportPreview(ctxt)
    if ctxt.sender and not services_permissions.hasAllPermissions(ctxt.senderID,
            BJ_PERMISSIONS.EditRaces) then
        return communications_tx.sendToPlayer(ctxt.senderID, "toast", "error",
            services_lang.get("error.insufficientPermissions", ctxt.sender.lang))
    end
    if ctxt.sender then
        communications_tx.sendToPlayer(ctxt.senderID, "raceLegacyImportPreviewResult", scanLegacyRaces())
    end
end

---@param ctxt BJSContext
---@param selection string[]? the ticked rows' keys (see scanLegacyRaces) ; nil = all
local function raceLegacyImportConfirm(ctxt, selection)
    local picked = ImportSelection(selection)
    if ctxt.sender and not services_permissions.hasAllPermissions(ctxt.senderID,
            BJ_PERMISSIONS.EditRaces) then
        return communications_tx.sendToPlayer(ctxt.senderID, "toast", "error",
            services_lang.get("error.insufficientPermissions", ctxt.sender.lang))
    end

    local dir = dao_main.dbPath .. "/" .. LEGACY_DIR
    local imported, skipped, failed = 0, 0, 0
    if FS.Exists(dir) then
        for _, filename in pairs(FS.ListFiles(dir)) do
            local mapName = filename:match("^(.+)_races%.json$")
            if mapName then
                local raw = dao_main.get(LEGACY_DIR .. "/" .. filename)
                if table.isArray(raw) then
                    local isCurrentMap = mapName == services_core.getCurrentMap()
                    -- the CURRENT map's own targetList IS M.data itself (same table reference, not
                    -- a copy) so every insert below mutates it in place, same as any other save ;
                    -- any OTHER map's targetList is a fresh fetch, written back explicitly afterward
                    local targetList = isCurrentMap and M.data or (dao_activity.get(mapName, M.ACTIVITY_TYPE) or {})
                    local changedThisMap = false
                    for index, oldRace in ipairs(raw) do
                        local converted = (not picked or picked[mapName .. "#" .. index]) and
                            convertLegacyRace(oldRace)
                        if converted then
                            local err = sanitizeRace(converted, targetList)
                            if err then
                                if err == "A race with this name already exists" then
                                    skipped = skipped + 1
                                else
                                    LogError(string.format(
                                        "raceLegacyImportConfirm: %s / %s failed sanitation: %s",
                                        mapName, tostring(oldRace.name), err))
                                    failed = failed + 1
                                end
                            else
                                local id = 1
                                while table.any(targetList, function(r) return r.id == id end) do
                                    id = id + 1
                                end
                                converted.id = id
                                converted.leaderboard = {}
                                table.insert(targetList, converted)
                                imported = imported + 1
                                changedThisMap = true
                            end
                        end
                    end
                    if changedThisMap then
                        if isCurrentMap then
                            -- Inlined rather than calling saveData(): that's a LOCAL function
                            -- declared further down in this file, and Lua's local scoping means a
                            -- bare reference to it from code defined earlier (like this importer)
                            -- would resolve to an undeclared global instead of the real one.
                            -- Equivalent to what saveData() itself does either way
                            dao_activity.save(services_core.getCurrentMap(), M.ACTIVITY_TYPE, M.data)
                            services_players.players:forEach(function(p)
                                local caches = {}
                                M.onBJRequestCache(caches, p.playerID)
                                communications_tx.sendToPlayer(p.playerID, "sendCache", caches)
                            end)
                        else
                            dao_activity.save(mapName, M.ACTIVITY_TYPE, targetList)
                        end
                        notifyRacesChanged(mapName)
                    end
                end
            end
        end
    end

    if ctxt.sender then
        communications_tx.sendToPlayer(ctxt.senderID, "raceLegacyImportDone", imported, skipped, failed)
    end
end

--- load races for the current map, called on boot and on map change
local function loadData()
    M.data = dao_activity.get(services_core.getCurrentMap(), M.ACTIVITY_TYPE) or {}
    -- Real, confirmed bug: a race saved before the vehicle-restriction feature existed (or simply
    -- never re-opened/re-saved since) has vehicleRestrictionMode == nil on disk. sanitizeRace only
    -- ever runs at actual save time (see raceSave below), never on load, so that nil flowed
    -- straight through to every client as JS `undefined`. The start panel's own anticheat-warning
    -- check (`race.vehicleRestrictionMode !== "free"`) then misread "no data at all" as "this race
    -- has a restriction", triggering a spurious "one or more anticheat options are disabled" popup
    -- on every start of an untouched race, regardless of the actual anticheat toggles' state.
    -- Backfilled here, once, at load time: cheaper and safer than requiring every race author to
    -- individually re-open and re-save their race for this to self-correct.
    table.forEach(M.data, function(r)
        -- see normalizeGateSteps's own comment : a race saved before branching paths existed has
        -- no gate.step at all, and that field is read unconditionally once anyone actually races
        -- it (raceGrid.lua's raceGateCrossed), so this can't wait for sanitizeRace's own
        -- save-time-only normalization the way vehicleRestrictionMode's backfill below can
        if table.isArray(r.gates) then
            normalizeGateSteps(r)
        end
        if r.vehicleRestrictionMode == nil then
            r.vehicleRestrictionMode = "free"
        elseif r.vehicleRestrictionMode == "pool" and
            (not tonumber(r.vehicleRestrictionPoolPresetId) or
                not services_vehiclePresets.getById(tonumber(r.vehicleRestrictionPoolPresetId))) then
            -- Same class of legacy-shape backfill as the nil case above: "pool" used to store its
            -- own inline vehicleRestrictionPool array before presets existed as a shared concept.
            -- A race saved under that old shape (or one whose referenced preset was since deleted)
            -- has no valid presetId, which sanitizeRace would only ever catch on next SAVE, not on
            -- load; falls back to "free" here so it doesn't spuriously trip the client's
            -- "has-a-restriction" anticheat warning for a restriction that can't actually resolve
            r.vehicleRestrictionMode = "free"
        end
    end)
    services_players.players:forEach(function(p)
        local caches = {}
        M.onBJRequestCache(caches, p.playerID)
        communications_tx.sendToPlayer(p.playerID, "sendCache", caches)
    end)
end

---@param timesOnly boolean? only a leaderboard time changed (the plugin API tells plugins about
---those itself, see submitTime)
local function saveData(timesOnly)
    dao_activity.save(services_core.getCurrentMap(), M.ACTIVITY_TYPE, M.data)
    if not timesOnly then notifyRacesChanged(services_core.getCurrentMap()) end
end

--- auto-imports any of this mod's own bundled default races that haven't been seeded into a
--- given map's live data yet, per direct request (see dao/bundled.lua's own doc for the whole
--- mechanism). Runs once, at boot, for every map dao_bundled has content for, not just whichever
--- one happens to be currently loaded, so it's already there and ready the moment an admin
--- switches maps later without needing a restart. Deliberately NOT re-run on every onMapChanged
--- (loadData already is, right after this in onInit): a bundled race is only ever considered once
--- per (map, name), tracked persistently by dao_bundled's own ledger, so this can never re-add
--- something an admin has since deleted on purpose, and never touches an already-seeded map again
--- just because the server restarted
--- One-time sync of every bundled race (direct request, 2.0.0) : overwrites, once per server, each
--- bundled race that server still has with the race as BeamJoy ships it now (course, props,
--- default settings, vehicle rule, author). Its id and name stay. Its times stay when the course is
--- the same, and are cleared when it changed (times on the old course don't compare). A race
--- deleted on a server stays deleted. Tracked per race in dao_bundled's ledger, under
--- "<name>#sync@<revision>".
--- Since 2477 it only runs on a server updating from before 2.0 (direct request) : one whose ledger
--- has bundled races but none synced. A server that ran 2.0.0 already had its sync, and a new
--- server seeds the races as they ship now. That's decided once, before this boot seeds anything,
--- and kept in the ledger under the map "*" ("pending" until every race synced, then "done").
local BUNDLED_SYNC_REVISION = 1
local SYNC_LEDGER_MAP = "*"

---@param name string
---@return string
local function syncKey(name)
    return string.format("%s#sync@%d", name, BUNDLED_SYNC_REVISION)
end

---@return boolean
local function bundledSyncNeeded()
    if dao_bundled.isSeeded(SYNC_LEDGER_MAP, M.ACTIVITY_TYPE, syncKey("done")) then return false end
    if dao_bundled.isSeeded(SYNC_LEDGER_MAP, M.ACTIVITY_TYPE, syncKey("pending")) then return true end
    local hadRaces = dao_bundled.anySeeded(M.ACTIVITY_TYPE, function(mapName)
        return mapName ~= SYNC_LEDGER_MAP
    end)
    local synced = dao_bundled.anySeeded(M.ACTIVITY_TYPE, function(mapName, itemName)
        return mapName ~= SYNC_LEDGER_MAP and itemName:find("#sync@", 1, true) ~= nil
    end)
    local needed = hadRaces and not synced
    dao_bundled.markSeeded(SYNC_LEDGER_MAP, M.ACTIVITY_TYPE, syncKey(needed and "pending" or "done"))
    if needed then LogInfo("bundled race sync: updating from before 2.0, every bundled race is synced once") end
    return needed
end

--- Every bundled pass below reads its map's races through this, not dao_bundled.get directly.
--- dao_bundled.get reads and parses the file every single call, in pure Lua (utils/jsonOld, since
--- BeamMP issue #348 rules out Util.JsonDecode), and the three passes that run on every boot -
--- renameBundledRaces, seedBundledRaces, mergeBundledProps - each walked every map again : the same
--- ~14 MB of race JSON parsed three times over, west_coast_usa's 3.3 MB among it. Measured with the
--- real parser over the 14 maps shipped here, that was 4.4 s of a 6 s onInit, and BeamMP waits 5 s
--- for a plugin's onInit before logging "'onInit' in 'BeamJoyServer' failed to execute in time and
--- was not waited for" and carrying on without it - which is exactly what it was doing.
--- Held only while those passes run : onInit opens it and drops it again. All 14 maps
--- parsed at once measured 18.7 MB against 3.9 MB for the largest single map, and nothing outside
--- that window has any use for it. `false` marks a map whose file isn't there, so a miss isn't
--- looked up again either.
---@type table<string, table|false>?
local bundledCache

---@param mapName string
---@return table? this map's bundled races, parsed at most once a boot
local function bundledRaces(mapName)
    if not bundledCache then
        return dao_bundled.get(mapName, M.ACTIVITY_TYPE)
    end
    local hit = bundledCache[mapName]
    if hit == nil then
        hit = dao_bundled.get(mapName, M.ACTIVITY_TYPE) or false
        bundledCache[mapName] = hit
    end
    return hit or nil
end

local function seedBundledRaces()
    for _, mapName in ipairs(dao_bundled.listMapsForType(M.ACTIVITY_TYPE)) do
        local bundled = bundledRaces(mapName)
        if table.isArray(bundled) then
            local targetList = dao_activity.get(mapName, M.ACTIVITY_TYPE) or {}
            local changed = false
            for _, race in ipairs(bundled) do
                local name = type(race.name) == "string" and race.name or ""
                if not dao_bundled.isSeeded(mapName, M.ACTIVITY_TYPE, name) then
                    -- work on a copy: sanitizeRace mutates its argument (defaults backfill etc.),
                    -- and re-mutating the same shared bundled table across every map it happens to
                    -- also ship for would be a real bug otherwise
                    local candidate = table.deepcopy(race)
                    candidate.formerNames = nil
                    -- Real, confirmed bug (direct report: "a race with that name already exists"
                    -- when saving one, with every bundled race listed twice). The bundled file
                    -- ships its races with their own ids, 1..n, and a server seeded from empty
                    -- gives its live races those same ids. sanitizeRace's duplicate-name check
                    -- deliberately skips the race whose id matches the candidate's own (that is
                    -- how an edit saves over itself), so a candidate still carrying its bundled id
                    -- made that check skip the very race it was about to duplicate. The id a
                    -- seeded race actually gets is assigned from targetList below, so the one it
                    -- arrives with is never meaningful here.
                    candidate.id = nil
                    local err = sanitizeRace(candidate, targetList)
                    if err then
                        if err == "A race with this name already exists" then
                            -- someone (an admin, or a previous boot) already has a race by this
                            -- name on this map ; treat it as handled rather than retrying forever
                            LogInfo(string.format(
                                "seedBundledRaces: skipped %s / %s, a race with this name already exists",
                                mapName, name))
                            dao_bundled.markSeeded(mapName, M.ACTIVITY_TYPE, name)
                        else
                            LogError(string.format(
                                "seedBundledRaces: %s / %s failed sanitation: %s", mapName, name, err))
                        end
                    else
                        local id = 1
                        while table.any(targetList, function(r) return r.id == id end) do
                            id = id + 1
                        end
                        candidate.id = id
                        candidate.leaderboard = {}
                        table.insert(targetList, candidate)
                        dao_bundled.markSeeded(mapName, M.ACTIVITY_TYPE, name)
                        dao_bundled.markSeeded(mapName, M.ACTIVITY_TYPE, syncKey(name))
                        changed = true
                        LogInfo(string.format("seedBundledRaces: seeded %s / %s", mapName, name))
                    end
                end
            end
            if changed then
                dao_activity.save(mapName, M.ACTIVITY_TYPE, targetList)
            end
        end
    end
end

---@param caches table

--- Course fixes to races BeamJoy already shipped. Seeding (above) only ever adds a bundled race
--- once, so a later fix to its course never reached servers that already had it. Each entry here
--- replaces one race's course, once per server (dao_bundled's ledger, under "<name>@<revision>"),
--- and only when that server's copy is still the course BeamJoy shipped before the fix, told by
--- its gate count and saved distance (servers that old never recalculated distances) : an admin
--- who edited the race themselves keeps their version. A copy that's already the fixed course is
--- told by its gate positions, since its distance may since have been recalculated.
--- Only the course changes. The race's id, name, leaderboard, default settings and vehicle rule
--- stay as they are on that server.
--- An entry with `force` (direct request) is a one-time overwrite instead : the whole race as
--- BeamJoy ships it (course, default settings, vehicle rule, author), whether or not it was edited
--- on that server ; only its id and name stay. Its leaderboard is cleared (direct request : times
--- set on the old course don't compare), as editing a race does. A race deleted on a server stays
--- deleted.
--- An entry with `keepTimes` as well (direct request) keeps that server's recorded times instead of
--- clearing them, for an update that leaves every lap as comparable as it was : props tidied up, or
--- a grid moved without the gates being touched. Both boards are then carried over, the race one
--- and the freeroam one.
local BUNDLED_COURSE_UPDATES = {
    -- one gate removed
    { map = "west_coast_usa", name = "Street Course 2", revision = 2, previous = { gates = 19, distance = 2472 } },
    -- one-time overwrite of both directions
    { map = "west_coast_usa", name = "Street Course 2", revision = 3, force = true },
    { map = "west_coast_usa", name = "Street Course 2 Reverse", revision = 1, force = true },
    -- East Coast USA, props tidied up on six of these and the grid fixed on two (direct request) :
    -- the times stay, since no lap on any of them is run differently than before. "Street Stage"
    -- has its grid moved back onto the road, which is why its measured distance moves with it, and
    -- "Street Course (reverse)" gets gate 7 put back where it belongs and the 7 grid slots it was
    -- missing ; both still leave a lap timed between the same gates.
    { map = "east_coast_usa", name = "Asphalt Stage 1", revision = 1, force = true, keepTimes = true },
    { map = "east_coast_usa", name = "Asphalt Stage 1 (reverse)", revision = 1, force = true, keepTimes = true },
    { map = "east_coast_usa", name = "Asphalt Stage 2", revision = 1, force = true, keepTimes = true },
    { map = "east_coast_usa", name = "Asphalt Stage 2 (reverse)", revision = 1, force = true, keepTimes = true },
    { map = "east_coast_usa", name = "Street Stage", revision = 1, force = true, keepTimes = true },
    { map = "east_coast_usa", name = "Street Stage (reverse)", revision = 1, force = true, keepTimes = true },
    { map = "east_coast_usa", name = "Street Course", revision = 1, force = true, keepTimes = true },
    { map = "east_coast_usa", name = "Street Course (reverse)", revision = 1, force = true, keepTimes = true },
}
local COURSE_FIELDS = { "mode", "gates", "startPositions", "distance", "loopable", "branchingEnabled",
    "oneWayGates", "sectorCount", "manualSectors", "pit" }

---@param race table
---@param shape {gates: integer, distance: number}
---@return boolean
local function courseMatches(race, shape)
    return table.isArray(race.gates) and #race.gates == shape.gates and
        math.abs((tonumber(race.distance) or -1) - shape.distance) < 1
end

--- same gates, in the same places (to half a metre)
---@param a table race
---@param b table race
---@return boolean
local function sameGates(a, b)
    if not table.isArray(a.gates) or not table.isArray(b.gates) or #a.gates ~= #b.gates then return false end
    for i, ga in ipairs(a.gates) do
        local pa, pb = ga.pos or {}, b.gates[i].pos or {}
        local dx, dy, dz = (pa.x or 0) - (pb.x or 0), (pa.y or 0) - (pb.y or 0), (pa.z or 0) - (pb.z or 0)
        if dx * dx + dy * dy + dz * dz > .25 then return false end
    end
    return true
end

--- a race anyone has set a time on, in a race or in freeroam
---@param race table
---@return boolean
local function hasRecordedTimes(race)
    return (type(race.leaderboard) == "table" and next(race.leaderboard) ~= nil) or
        (type(race.freeroamLeaderboard) == "table" and next(race.freeroamLeaderboard) ~= nil)
end

--- One-time cleanup, once per server, of the extra copies seeding used to leave behind (see
--- seedBundledRaces' own note on the bundled id it used to hand sanitizeRace). On a server that
--- hit it, every bundled race that map ships came back a second time under a fresh id, and then
--- neither copy could be saved from the editor at all : each one is the other's duplicate name.
--- Only an exact extra copy goes : same name, same gates, and no recorded times. The first copy
--- in the list stays - the one every raceNamed lookup, and so every ledger props/sync key, already
--- resolves to - with its id, times, settings and props untouched. Two races an admin named the
--- same on purpose, a copy since edited onto another course, and a copy with times on it are all
--- left exactly as they are.
local DEDUPE_KEY = "dedupe@1"

local function dedupeBundledRaces()
    if dao_bundled.isSeeded(SYNC_LEDGER_MAP, M.ACTIVITY_TYPE, DEDUPE_KEY) then return end
    for _, mapName in ipairs(dao_bundled.listMapsForType(M.ACTIVITY_TYPE)) do
        local list = dao_activity.get(mapName, M.ACTIVITY_TYPE)
        if table.isArray(list) then
            local firstByName = {}
            for _, r in ipairs(list) do
                local key = type(r) == "table" and type(r.name) == "string" and r.name:trim():lower() or nil
                if key and firstByName[key] == nil then firstByName[key] = r end
            end
            local removed = 0
            -- backwards : removing as we go
            for i = #list, 1, -1 do
                local r = list[i]
                local key = type(r) == "table" and type(r.name) == "string" and r.name:trim():lower() or nil
                local first = key and firstByName[key] or nil
                if first and first ~= r and not hasRecordedTimes(r) and sameGates(first, r) then
                    table.remove(list, i)
                    removed = removed + 1
                    LogInfo(string.format(
                        "bundled race de-duplicated: %s / %s (id %s), an extra copy of id %s",
                        mapName, tostring(r.name), tostring(r.id), tostring(first.id)))
                end
            end
            if removed > 0 then
                dao_activity.save(mapName, M.ACTIVITY_TYPE, list)
                LogInfo(string.format("bundled race de-duplication: %s, %d extra %s removed",
                    mapName, removed, removed == 1 and "copy" or "copies"))
            end
        end
    end
    dao_bundled.markSeeded(SYNC_LEDGER_MAP, M.ACTIVITY_TYPE, DEDUPE_KEY)
end

---@return boolean done false when a race failed, retried on the next boot
local function syncBundledRaces()
    local done = true
    for _, mapName in ipairs(dao_bundled.listMapsForType(M.ACTIVITY_TYPE)) do
        local bundled = bundledRaces(mapName)
        local list, changed
        for _, race in ipairs(table.isArray(bundled) and bundled or {}) do
            local name = type(race.name) == "string" and race.name or ""
            if name ~= "" and not dao_bundled.isSeeded(mapName, M.ACTIVITY_TYPE, syncKey(name)) then
                list = list or dao_activity.get(mapName, M.ACTIVITY_TYPE) or {}
                local live = table.find(list, function(r)
                    return type(r.name) == "string" and r.name:trim():lower() == name:trim():lower()
                end)
                local failed = false
                if live then
                    local candidate = table.deepcopy(race)
                    candidate.id, candidate.name, candidate.formerNames = live.id, live.name, nil
                    local keepTimes = sameGates(live, race)
                    candidate.leaderboard = keepTimes and live.leaderboard or {}
                    candidate.freeroamLeaderboard = keepTimes and live.freeroamLeaderboard or {}
                    local err = sanitizeRace(candidate, list)
                    if err then
                        failed, done = true, false
                        LogError(string.format("bundled race sync %s / %s failed: %s", mapName, name, err))
                    else
                        for i, r in ipairs(list) do
                            if r == live then list[i] = candidate end
                        end
                        changed = true
                        LogInfo(string.format("bundled race synced: %s / %s%s", mapName, name,
                            keepTimes and "" or ", course changed, times cleared"))
                    end
                end
                -- no race of this name here : deleted on purpose, nothing to sync
                if not failed then dao_bundled.markSeeded(mapName, M.ACTIVITY_TYPE, syncKey(name)) end
            end
        end
        if changed then dao_activity.save(mapName, M.ACTIVITY_TYPE, list) end
    end
    return done
end

local function applyBundledCourseUpdates()
    local lists = {}
    for _, update in ipairs(BUNDLED_COURSE_UPDATES) do
        local key = string.format("%s@%d", update.name, update.revision)
        if not dao_bundled.isSeeded(update.map, M.ACTIVITY_TYPE, key) then
            -- a failed update is retried on the next boot
            local failed = false
            local bundled = table.find(bundledRaces(update.map) or {},
                function(r) return r.name == update.name end)
            if bundled then
                lists[update.map] = lists[update.map] or dao_activity.get(update.map, M.ACTIVITY_TYPE) or {}
                local list = lists[update.map]
                local live = table.find(list, function(r)
                    return type(r.name) == "string" and r.name:lower() == update.name:lower()
                end)
                local candidate
                if not live then
                    -- deleted on purpose, or never seeded here : nothing to fix
                elseif update.force then
                    candidate = table.deepcopy(bundled)
                    candidate.id, candidate.name = live.id, live.name
                    candidate.formerNames = nil
                    -- both boards explicitly, not just the race one : `bundled` carries its own
                    -- empty pair, so an unset field here would silently wipe that board whichever
                    -- way the entry goes
                    candidate.leaderboard = update.keepTimes and live.leaderboard or {}
                    candidate.freeroamLeaderboard = update.keepTimes and live.freeroamLeaderboard or {}
                elseif sameGates(live, bundled) then
                    -- already the fixed course (a fresh install seeds it directly)
                elseif courseMatches(live, update.previous) then
                    candidate = table.deepcopy(live)
                    for _, field in ipairs(COURSE_FIELDS) do
                        -- table.deepcopy turns a non-table into an empty table
                        local v = bundled[field]
                        candidate[field] = type(v) == "table" and table.deepcopy(v) or v
                    end
                else
                    LogInfo(string.format(
                        "bundled course update: %s / %s left alone, it was edited on this server",
                        update.map, update.name))
                end
                if candidate then
                    local err = sanitizeRace(candidate, list)
                    if err then
                        failed = true
                        LogError(string.format("bundled course update %s / %s failed: %s",
                            update.map, update.name, err))
                    else
                        for i, r in ipairs(list) do
                            if r == live then list[i] = candidate end
                        end
                        dao_activity.save(update.map, M.ACTIVITY_TYPE, list)
                        LogInfo(string.format("bundled course update: %s / %s %s to revision %d",
                            update.map, update.name, update.force and "overwritten" or "updated",
                            update.revision))
                    end
                end
            end
            if not failed then dao_bundled.markSeeded(update.map, M.ACTIVITY_TYPE, key) end
        end
    end
end

--- a race's props, by their list : which revision they are. A save or an import gives a race a new
--- list, so a new revision ; the boot's time in front, a client never keeping one from before a
--- restart. Weak : a list replaced goes
---@type table<table, string>
local propsRevs = setmetatable({}, { __mode = "k" })
local propsRevBoot, propsRevNext = tostring(os.time()), 0

---@param props table[]?
---@return string? nil when there are none
local function propsRev(props)
    if type(props) ~= "table" or #props == 0 then return nil end
    if not propsRevs[props] then
        propsRevNext = propsRevNext + 1
        propsRevs[props] = propsRevBoot .. "-" .. propsRevNext
    end
    return propsRevs[props]
end

local function onBJRequestCache(caches)
    -- Visible to every player, not staff-gated: races are meant to be played, not just administered.
    -- Leaderboard is deliberately stripped here (see BJRace.leaderboard's own doc comment): it's
    -- fetched on demand per-race instead, not synced as part of every player's routine race cache
    caches.races = table.map(M.data, function(r)
        local trimmed = table.clone(r)
        -- leaderboardCount (a plain integer, not the actual per-player data) lets the editor warn
        -- before a save wipes it (see raceSave below) without syncing everyone's real times to
        -- every client just to know that count. Both boards : a save wipes both
        trimmed.leaderboardCount = table.length(r.leaderboard or {}) + table.length(r.freeroamLeaderboard or {})
        trimmed.leaderboard = nil
        trimmed.freeroamLeaderboard = nil
        -- the props neither (direct report : the join took 7-10 s, West Coast's props 80% of its
        -- races) : asked for when a race is run, watched or edited (raceProps). Their weight for
        -- the race list, and their revision, telling a client whether the ones it has are current
        trimmed.props = nil
        trimmed.propTotal = services_props.total(r.props)
        trimmed.propsRev = propsRev(r.props)
        return trimmed
    end)
end

--- one race's props, to the client that asks (beamjoy_races.getProps) : its id, their revision (nil
--- for none) and the list. An unknown race (deleted meanwhile, another map's) : no list
---@param ctxt BJSContext
---@param raceId integer
local function onRacePropsRequest(ctxt, raceId)
    if not ctxt.senderID then return end
    local race = table.find(M.data, function(r) return r.id == raceId end)
    if not race then
        return communications_tx.sendToPlayer(ctxt.senderID, "raceProps", raceId)
    end
    local props = table.isArray(race.props) and race.props or {}
    communications_tx.sendToPlayer(ctxt.senderID, "raceProps", raceId, propsRev(props) or "", props)
end

---@param ctxt BJSContext
---@param race BJRace
---@param ctxt BJSContext
---@param race table BJRace
---@param keepTimes boolean? keep the recorded times this race already has instead of clearing
---them (see the wipe below) : the editor asks whenever there is anything to lose
local function raceSave(ctxt, race, keepTimes)
    if ctxt.sender and not services_permissions.hasAllPermissions(ctxt.senderID,
            BJ_PERMISSIONS.EditRaces) then
        return communications_tx.sendToPlayer(ctxt.senderID, "toast", "error",
            services_lang.get("error.insufficientPermissions", ctxt.sender.lang))
    end

    local err = sanitizeRace(race)
    if err then
        -- always log server-side, not just when console-invoked : a player-triggered failure
        -- previously only ever reached the client as a toast, leaving nothing in the server
        -- console to actually diagnose what was wrong with the submitted data
        -- the race's shape, not the race itself (direct request) : this used to dump(race)
        -- unconditionally, and a real race is hundreds of gate/start/prop lines, so one rejected
        -- save buried the console and the log file under it. The counts are what actually
        -- diagnoses a sanitation failure ; the data itself is already on the client that sent it.
        LogError(string.format("raceSave rejected%s: %s (name %s, mode %s, %d gates, %d starts, %d props)",
            ctxt.sender and (" from " .. ctxt.sender.playerName) or "", err,
            type(race) == "table" and string.format("%q", tostring(race.name)) or "?",
            type(race) == "table" and tostring(race.mode) or "?",
            type(race) == "table" and table.isArray(race.gates) and #race.gates or 0,
            type(race) == "table" and table.isArray(race.startPositions) and #race.startPositions or 0,
            type(race) == "table" and table.isArray(race.props) and #race.props or 0))
        if ctxt.sender then
            return communications_tx.sendToPlayer(ctxt.senderID, "toast", "error", err)
        end
        return
    end

    local existingIndex
    if race.id == nil then
        local id = 1
        while table.any(M.data, function(r) return r.id == id end) do
            id = id + 1
        end
        race.id = id
    else
        local _, idx = table.find(M.data, function(r) return r.id == race.id end)
        existingIndex = idx
    end

    -- host-configurable, default OFF (services_config.data.RaceAuthorshipRestriction) : when on,
    -- non-staff editors may only touch races they authored themselves, staff bypasses this (same
    -- "staff reaches everything, others need their own specific grant" convention already used for
    -- the config window itself) ; when off (the default), anyone with EditRaces can manage any
    -- race, same as before this restriction ever existed. `author` is never trusted from the
    -- submitted payload regardless of this setting: preserved from the existing race on edit
    -- (unlike `leaderboard` right below, which is deliberately WIPED on every edit instead),
    -- stamped from the actual sender on creation, so a
    -- non-staff client can't just claim authorship of someone else's race by resubmitting it with a
    -- different `author` string even while the restriction itself is off. A pre-existing race saved
    -- before this field existed (author left nil) is staff-only to edit while the restriction is on,
    -- same as any other race whose real author isn't this sender: no legacy special-case.
    if existingIndex then
        local existing = M.data[existingIndex]
        if ctxt.sender and services_config.data.RaceAuthorshipRestriction and
            not services_permissions.isStaff(ctxt.sender.playerName) and
            existing.author ~= ctxt.sender.playerName then
            return communications_tx.sendToPlayer(ctxt.senderID, "toast", "error",
                services_lang.get("error.notRaceAuthor", ctxt.sender.lang))
        end
        race.author = existing.author
        -- Editing a saved race clears its recorded times, on both boards, unless the save asks to
        -- keep them : gates and layout can change under a saved race, and a time set on a course
        -- that no longer exists isn't comparable with one set on this one. It used to be
        -- unconditional (an earlier direct request) ; `keepTimes` makes it the editor's choice at
        -- save time instead (a later one), offered whenever there is actually something to lose -
        -- the editor knows that from the leaderboardCount onBJRequestCache computes for exactly
        -- that purpose, since the times themselves are never synced client-side at all. Same flag
        -- name and meaning as the bundled course update's own, which has always had to make this
        -- same call. Taken from the EXISTING race, never from the submitted one : a client's
        -- payload has no business carrying other players' times, and sanitizeRace doesn't vet them
        if keepTimes == true then
            race.leaderboard = existing.leaderboard or {}
            race.freeroamLeaderboard = existing.freeroamLeaderboard or {}
        else
            race.leaderboard = {}
            race.freeroamLeaderboard = {}
        end
        race.leaderboardCount = nil -- derived/display-only, never actually persisted
        M.data[existingIndex] = race
    else
        race.author = ctxt.sender and ctxt.sender.playerName or "console"
        race.leaderboard = {}
        race.freeroamLeaderboard = {}
        race.leaderboardCount = nil
        table.insert(M.data, race)
    end
    saveData()

    if ctxt.sender then
        -- explicit ack, mirroring activityConfig.lua's safeZonesSave pattern : the RX dispatcher
        -- discards a handler's return value, nothing relays it to the client on its own
        communications_tx.sendToPlayer(ctxt.senderID, "raceSaved", true, race.id)
    end

    services_players.players:forEach(function(p)
        local caches = {}
        M.onBJRequestCache(caches, p.playerID)
        communications_tx.sendToPlayer(p.playerID, "sendCache", caches)
    end)

    return race.id
end

--- the most races one map import may add
local MAX_MAP_IMPORT = 100

--- Races a map comes with (its quickraces and time trials), read and converted by the client
--- (beamjoy/mapRaces.lua : the server doesn't have the map's files). Same rules as the legacy
--- importer : every race is ADDED, nothing is overwritten, and one whose name is already used is
--- skipped. Only the fields an imported race has are kept ; the rest is sanitizeRace's defaults
---@param ctxt BJSContext
---@param races table[]
local function raceMapImport(ctxt, races)
    if ctxt.sender and not services_permissions.hasAllPermissions(ctxt.senderID,
            BJ_PERMISSIONS.EditRaces) then
        return communications_tx.sendToPlayer(ctxt.senderID, "toast", "error",
            services_lang.get("error.insufficientPermissions", ctxt.sender.lang))
    end
    if not table.isArray(races) then return end

    local imported, skipped, failed = 0, 0, 0
    for i, raw in ipairs(races) do
        if i > MAX_MAP_IMPORT then break end
        local race
        if type(raw) == "table" and table.isArray(raw.gates) and table.isArray(raw.startPositions) then
            local branching = raw.branchingEnabled == true
            race = {
                name = type(raw.name) == "string" and raw.name:trim() or nil,
                mode = M.MODES.GRID,
                loopable = raw.loopable == true,
                branchingEnabled = branching,
                distance = math.max(0, math.floor(tonumber(raw.distance) or 0)),
                sectorCount = tonumber(raw.sectorCount) or 3,
                gates = {},
                startPositions = {},
                -- the map's own barriers and cones, read by the client (sanitizeProps checks them)
                props = table.isArray(raw.props) and raw.props or {},
                defaults = {
                    laps = type(raw.defaults) == "table" and tonumber(raw.defaults.laps) or nil,
                    joinable = type(raw.defaults) == "table" and raw.defaults.joinable == true,
                },
            }
            for _, g in ipairs(raw.gates) do
                local pos, dir = type(g) == "table" and sanePoint(g.pos), type(g) == "table" and sanePoint(g.dir)
                if not pos or not dir then
                    race = nil
                    break
                end
                table.insert(race.gates, {
                    pos = pos,
                    dir = dir,
                    width = math.clamp(tonumber(g.width) or 6, 1, 60),
                    height = math.clamp(tonumber(g.height) or 4, 1, 60),
                    parents = branching and table.isArray(g.parents) and table.map(g.parents, function(p)
                        return math.floor(tonumber(p) or 0)
                    end) or nil,
                    isFinish = branching and g.isFinish == true or nil,
                })
            end
            if race then
                for _, s in ipairs(raw.startPositions) do
                    local pos, dir = type(s) == "table" and sanePoint(s.pos), type(s) == "table" and sanePoint(s.dir)
                    if pos and dir then table.insert(race.startPositions, { pos = pos, dir = dir }) end
                end
            end
        end

        -- not `race and sanitizeRace(race) or "..."` : sanitizeRace returns nil for a good race,
        -- which that turned into "Invalid race data" (every race failed, direct report)
        local err
        if race then
            err = sanitizeRace(race)
        else
            err = "Invalid race data"
        end
        if err == "A race with this name already exists" then
            skipped = skipped + 1
        elseif err then
            LogError(string.format("raceMapImport: %s failed sanitation: %s",
                tostring(type(raw) == "table" and raw.name or "?"), err))
            failed = failed + 1
        else
            local id = 1
            while table.any(M.data, function(r) return r.id == id end) do
                id = id + 1
            end
            race.id = id
            race.author = ctxt.sender and ctxt.sender.playerName or "console"
            race.leaderboard = {}
            race.freeroamLeaderboard = {}
            table.insert(M.data, race)
            imported = imported + 1
        end
    end

    if imported > 0 then
        saveData()
        services_players.players:forEach(function(p)
            local caches = {}
            M.onBJRequestCache(caches, p.playerID)
            communications_tx.sendToPlayer(p.playerID, "sendCache", caches)
        end)
    end
    if ctxt.sender then
        communications_tx.sendToPlayer(ctxt.senderID, "raceMapImportDone", imported, skipped, failed)
    end
end

--- a prop as raceMapImportProps compares them : the same mesh at the same place is the same prop
---@param p table
---@return string
local function propKey(p)
    local function at(pt)
        if type(pt) ~= "table" then return "-" end
        return string.format("%.1f|%.1f|%.1f", tonumber(pt.x) or 0, tonumber(pt.y) or 0, tonumber(pt.z) or 0)
    end
    local shape = type(p.shape) == "string" and p.shape:lower() or ""
    if p.kind == "line" then return shape .. "|line|" .. at(p.a) .. "|" .. at(p.b) end
    return shape .. "|" .. at(p.pos)
end

---@param p table
---@return integer
local function propCount(p)
    -- each prop and every part of it (a prefab)
    local each = 1 + (type(p.parts) == "table" and #p.parts or 0)
    if p.kind == "line" then return math.max(0, math.floor(tonumber(p.count) or 0)) * each end
    return each
end

--- The props of a map's races (Import map races, "props only" : direct request), added to the races
--- of the same name this server already has (e.g. imported before props came along). Gates, grid,
--- options and times are left as they are ; a prop the race already has isn't added twice, and a
--- race only takes them up to services_props.MAX. Same authorship rule as raceSave.
---@param ctxt BJSContext
---@param list {name: string, props: table[]}[]
local function raceMapImportProps(ctxt, list)
    if ctxt.sender and not services_permissions.hasAllPermissions(ctxt.senderID,
            BJ_PERMISSIONS.EditRaces) then
        return communications_tx.sendToPlayer(ctxt.senderID, "toast", "error",
            services_lang.get("error.insufficientPermissions", ctxt.sender.lang))
    end
    if not table.isArray(list) then return end

    local updated, added, skipped, failed = 0, 0, 0, 0
    for i, raw in ipairs(list) do
        if i > MAX_MAP_IMPORT then break end
        local name = type(raw) == "table" and type(raw.name) == "string" and raw.name:trim():lower()
        local race = name and table.find(M.data, function(r)
            return type(r.name) == "string" and r.name:trim():lower() == name
        end)
        if not race or ctxt.sender and services_config.data.RaceAuthorshipRestriction and
            not services_permissions.isStaff(ctxt.sender.playerName) and
            race.author ~= ctxt.sender.playerName then
            skipped = skipped + 1
        elseif not table.isArray(raw.props) then
            failed = failed + 1
        else
            local merged, seen, total = {}, {}, 0
            for _, p in ipairs(race.props or {}) do
                merged[#merged + 1] = p
                seen[propKey(p)] = true
                total = total + propCount(p)
            end
            local before = #merged
            for _, p in ipairs(raw.props) do
                if type(p) == "table" and not seen[propKey(p)] and total + propCount(p) <= services_props.MAX then
                    seen[propKey(p)] = true
                    merged[#merged + 1] = p
                    total = total + propCount(p)
                end
            end
            local props, err = sanitizeProps(merged)
            if not props then
                LogError(string.format("raceMapImportProps: %s : %s", tostring(race.name), tostring(err)))
                failed = failed + 1
            elseif #props > before then
                race.props = props
                updated = updated + 1
                added = added + #props - before
            end
        end
    end

    if updated > 0 then
        saveData()
        services_players.players:forEach(function(p)
            local caches = {}
            M.onBJRequestCache(caches, p.playerID)
            communications_tx.sendToPlayer(p.playerID, "sendCache", caches)
        end)
    end
    if ctxt.sender then
        communications_tx.sendToPlayer(ctxt.senderID, "raceMapImportPropsDone", updated, added, skipped, failed)
    end
end

--- Bundled races renamed, or given props, after servers already have them (direct request).
--- Seeding adds a bundled race once per name, so on its own a renamed race would come back as a
--- second race and new props would only ever reach fresh installs. Two things a bundled race can
--- carry for that, both handled at boot :
---   `formerNames` (optional, the names it shipped under before) : a server that has the race
---   under one of them has it renamed in place, its id, times and settings kept ; a server that
---   deleted it keeps it deleted ; a server that already has a race of the new name keeps both as
---   they are. Runs before seeding, so the new name is never seeded next to the old one.
---   its `props` : whenever they change (the ledger keeps "<name>#props@<fingerprint>"), each
---   server adds the ones its copy doesn't have yet, once, up to services_props.MAX, as "Props only" does ;
---   the race's own props, course and times stay. Only on the same track (its first and last
---   gates within 30 m of the shipped ones) : an admin's own race that happens to have the name
---   isn't given props for another course. Runs after seeding (a race seeded just now already
---   has them all).

---@param list table[] a map's races
---@param name string
---@return table?
local function raceNamed(list, name)
    local key = name:trim():lower()
    return table.find(list, function(r) return type(r.name) == "string" and r.name:trim():lower() == key end)
end

--- a fingerprint of a race's props (the props themselves, in any order) : changes when they do
---@param props table[]
---@return string
local function propsFingerprint(props)
    local keys = {}
    for _, p in ipairs(props) do
        if type(p) == "table" then keys[#keys + 1] = propKey(p) .. "|" .. tostring(propCount(p)) end
    end
    table.sort(keys)
    local text = table.concat(keys, ";")
    local h = 5381
    for i = 1, #text do h = (h * 33 + text:byte(i)) % 4294967296 end
    return string.format("%d-%08x", #keys, math.floor(h))
end

--- the same track, give or take moved gates : starts and finishes within 30 m of each other's
---@param a table race
---@param b table race
---@return boolean
local function sameTrack(a, b)
    if not table.isArray(a.gates) or not table.isArray(b.gates) or #a.gates == 0 or #b.gates == 0 then
        return false
    end
    local function near(ga, gb)
        local pa, pb = type(ga) == "table" and ga.pos or {}, type(gb) == "table" and gb.pos or {}
        local dx, dy, dz = (tonumber(pa.x) or 0) - (tonumber(pb.x) or 0), (tonumber(pa.y) or 0) - (tonumber(pb.y) or 0),
            (tonumber(pa.z) or 0) - (tonumber(pb.z) or 0)
        return dx * dx + dy * dy + dz * dz < 30 * 30
    end
    return near(a.gates[1], b.gates[1]) and near(a.gates[#a.gates], b.gates[#b.gates])
end

local function renameBundledRaces()
    for _, mapName in ipairs(dao_bundled.listMapsForType(M.ACTIVITY_TYPE)) do
        local bundled = bundledRaces(mapName)
        local list, changed
        for _, race in ipairs(table.isArray(bundled) and bundled or {}) do
            local name = type(race.name) == "string" and race.name or ""
            if name ~= "" and table.isArray(race.formerNames) and
                not dao_bundled.isSeeded(mapName, M.ACTIVITY_TYPE, name) then
                list = list or dao_activity.get(mapName, M.ACTIVITY_TYPE) or {}
                if not raceNamed(list, name) then
                    local renamed, deleted = false, false
                    for _, old in ipairs(race.formerNames) do
                        if type(old) == "string" and old:trim() ~= "" then
                            local live = raceNamed(list, old)
                            if live then
                                live.name = name
                                renamed, changed = true, true
                                LogInfo(string.format("bundled race renamed: %s / %s -> %s", mapName, old, name))
                                break
                            elseif dao_bundled.isSeeded(mapName, M.ACTIVITY_TYPE, old) then
                                deleted = true
                            end
                        end
                    end
                    if renamed or deleted then
                        -- seeding leaves it be : renamed in place, or deleted on purpose under its old name
                        dao_bundled.markSeeded(mapName, M.ACTIVITY_TYPE, name)
                        if deleted and not renamed then
                            LogInfo(string.format("bundled race %s / %s not seeded, it was deleted under an older name",
                                mapName, name))
                        end
                    end
                end
                -- else : a race of the new name is already here, seeding skips it as it always has
            end
        end
        if changed then dao_activity.save(mapName, M.ACTIVITY_TYPE, list) end
    end
end

local function mergeBundledProps()
    for _, mapName in ipairs(dao_bundled.listMapsForType(M.ACTIVITY_TYPE)) do
        local bundled = bundledRaces(mapName)
        local list, changed
        for _, race in ipairs(table.isArray(bundled) and bundled or {}) do
            local name = type(race.name) == "string" and race.name or ""
            if name ~= "" and table.isArray(race.props) and #race.props > 0 then
                local key = string.format("%s#props@%s", name, propsFingerprint(race.props))
                if not dao_bundled.isSeeded(mapName, M.ACTIVITY_TYPE, key) then
                    list = list or dao_activity.get(mapName, M.ACTIVITY_TYPE) or {}
                    local live = raceNamed(list, name)
                    local done = true
                    if live and not sameTrack(live, race) then
                        LogInfo(string.format("bundled props %s / %s left alone : this server's race of that name is another track",
                            mapName, name))
                    elseif live then
                        local merged, seen, total = {}, {}, 0
                        for _, p in ipairs(table.isArray(live.props) and live.props or {}) do
                            merged[#merged + 1] = p
                            seen[propKey(p)] = true
                            total = total + propCount(p)
                        end
                        local before = #merged
                        for _, p in ipairs(race.props) do
                            if type(p) == "table" and not seen[propKey(p)] and total + propCount(p) <= services_props.MAX then
                                seen[propKey(p)] = true
                                merged[#merged + 1] = table.deepcopy(p)
                                total = total + propCount(p)
                            end
                        end
                        local props, err = sanitizeProps(merged)
                        if not props then
                            -- the shipped props are at fault : said on every boot until they're fixed
                            done = false
                            LogError(string.format("bundled props %s / %s : %s", mapName, name, tostring(err)))
                        elseif #props > before then
                            live.props = props
                            changed = true
                            LogInfo(string.format("bundled props: %s / %s, %d added", mapName, name, #props - before))
                        end
                    end
                    -- no race of this name here (deleted on purpose) : nothing to add to
                    if done then dao_bundled.markSeeded(mapName, M.ACTIVITY_TYPE, key) end
                end
            end
        end
        if changed then dao_activity.save(mapName, M.ACTIVITY_TYPE, list) end
    end
end

---@param ctxt BJSContext
---@param raceId integer
local function raceDelete(ctxt, raceId)
    if ctxt.sender and not services_permissions.hasAllPermissions(ctxt.senderID,
            BJ_PERMISSIONS.EditRaces) then
        return communications_tx.sendToPlayer(ctxt.senderID, "toast", "error",
            services_lang.get("error.insufficientPermissions", ctxt.sender.lang))
    end

    local race, index = table.find(M.data, function(r) return r.id == raceId end)
    if not index then return end

    if ctxt.sender and services_config.data.RaceAuthorshipRestriction and
        not services_permissions.isStaff(ctxt.sender.playerName) and
        race.author ~= ctxt.sender.playerName then
        return communications_tx.sendToPlayer(ctxt.senderID, "toast", "error",
            services_lang.get("error.notRaceAuthor", ctxt.sender.lang))
    end

    table.remove(M.data, index)
    saveData()

    services_players.players:forEach(function(p)
        local caches = {}
        M.onBJRequestCache(caches, p.playerID)
        communications_tx.sendToPlayer(p.playerID, "sendCache", caches)
    end)
end

---@param raceId integer
---@return BJRace?
local function getById(raceId)
    return table.find(M.data, function(r) return r.id == raceId end)
end

--- a race's two boards : "grid" (its grid races, `leaderboard`) and "freeroam" (its freeroam runs,
--- `freeroamLeaderboard`)
---@param board string?
---@return "grid"|"freeroam" board, string field
local function boardField(board)
    if board == "freeroam" then return "freeroam", "freeroamLeaderboard" end
    return "grid", "leaderboard"
end

--- System-triggered time submission (race finish), not the player-editing path: no permission
--- check, not routed through raceSave/sanitizeRace. Updates `playerName`'s own personal best for
--- this race if `time` beats it (or they have none yet) ; the overall "record" is just whoever
--- currently holds the lowest time across every player's own entry, not a separately-tracked value.
---@param raceId integer
---@param playerName string
---@param model string
---@param time integer best lap time (ms)
---@param board string? "grid" (default) or "freeroam"
---@param identity string? what `playerName` is : "nickname", "guest" or "beammp"
---(services_identity.getIdentityKind), kept with the entry for the plugin API (a website showing
---only nicknamed players, direct request). Entries saved before it have none
---@param fields table? plugin -> key -> field (services/pluginUi.lua) : the run's labels, kept
---with the entry
---@return boolean isNewPB, boolean isNewRecord
local function submitTime(raceId, playerName, model, time, board, identity, fields)
    local race = M.getById(raceId)
    if not race then return false, false end
    local boardName, field = boardField(board)
    race[field] = race[field] or {}
    local entries = race[field]

    local previousBest = math.huge
    for _, entry in pairs(entries) do
        if entry.time < previousBest then previousBest = entry.time end
    end

    local existing = entries[playerName]
    local isNewPB = not existing or time < existing.time
    if not isNewPB then return false, false end

    -- the place the old best held, so the leaderboard can say "up N places" right after the race
    local fromRank
    if existing then
        fromRank = 1
        for otherName, entry in pairs(entries) do
            if otherName ~= playerName and entry.time < existing.time then fromRank = fromRank + 1 end
        end
    end
    entries[playerName] = { time = time, model = model, date = GetCurrentTime(), fromRank = fromRank,
        identity = identity, fields = fields }
    saveData(true)
    if services_api then services_api.leaderboardChanged(raceId, boardName, "pb", playerName) end
    return true, time < previousBest
end

--- undoes a submitTime that set a new PB (a racer disqualified after finishing) : the entry it
--- replaced goes back, or the player's entry goes when there was none before
---@param raceId integer
---@param playerName string the leaderboard key submitTime was given
---@param previous table? the entry submitTime replaced
local function restoreEntry(raceId, playerName, previous)
    local race = M.getById(raceId)
    if not race or not race.leaderboard then return end
    race.leaderboard[playerName] = previous
    saveData(true)
    if services_api then services_api.leaderboardChanged(raceId, "grid", "restored", playerName) end
end

--- a plugin's labels on one leaderboard entry (the plugin API's leaderboard.setFields, or a
--- racer's fields set after the time they came with went on the board) : its own replace what it
--- had there, or are merged in
---@param raceId integer
---@param board string? "grid" (default) or "freeroam"
---@param playerName string the entry's name
---@param plugin string
---@param fields table key -> field, or false to remove (services_pluginUi.fieldsOf)
---@param replace boolean?
---@return boolean found
local function setEntryFields(raceId, board, playerName, plugin, fields, replace)
    local race = M.getById(raceId)
    local boardName, field = boardField(board)
    local entry = race and race[field] and race[field][playerName]
    if not entry then return false end
    -- HUD-only labels are the race's live information, never the run's
    entry.fields = services_pluginUi.applyFields(entry.fields, plugin, services_pluginUi.keptFields(fields), replace)
    saveData(true)
    if services_api then services_api.leaderboardChanged(raceId, boardName, "fields", playerName) end
    return true
end

--- every entry, fastest first, ranked
---@param race table
---@param board string? "grid" (default) or "freeroam"
---@return {playerName: string, time: integer, model: string, date: integer, rank: integer, fromRank: integer?, identity: string?, fields: table[]?}[]
local function sortedEntries(race, board)
    local _, field = boardField(board)
    local list = {}
    for playerName, entry in pairs(race[field] or {}) do
        table.insert(list, {
            playerName = playerName,
            time = entry.time,
            model = entry.model,
            date = entry.date,
            fromRank = entry.fromRank,
            identity = entry.identity,
            -- plugins' labels, as a list in the order they're shown (nil : none)
            fields = entry.fields and services_pluginUi and services_pluginUi.fieldList(entry.fields) or nil,
        })
    end
    table.sort(list, function(a, b)
        if a.time ~= b.time then return a.time < b.time end
        return a.playerName:lower() < b.playerName:lower()
    end)
    for i, entry in ipairs(list) do
        entry.rank = i
    end
    return list
end

---@param raceId integer
---@param limit integer? default 100
---@param board string? "grid" (default) or "freeroam"
---@return {playerName: string, time: integer, model: string, date: integer, rank: integer}[]
local function getLeaderboard(raceId, limit, board)
    local race = M.getById(raceId)
    if not race then return {} end
    limit = limit or 100

    local list = sortedEntries(race, board)
    while #list > limit do
        table.remove(list)
    end
    return list
end

---@param ctxt BJSContext
---@param raceId integer
---@param board string? "grid" (default) or "freeroam"
local function onRaceLeaderboardRequest(ctxt, raceId, board)
    if not ctxt.sender then return end
    raceId = tonumber(raceId) or raceId
    local race = M.getById(raceId)
    if not race then return end
    board = boardField(board)

    -- login workaround (services/identity.lua's own doc comment): entries got written under the
    -- sender's chosen nickname if they were logged in with one at submit time, so matching against
    -- that same key here (falling back to their raw playerName otherwise) is what actually finds
    -- their own PB - matching ctxt.sender.playerName alone would silently miss it for anyone
    -- logged in.
    local selfKey = services_identity.getIdentityKey(ctxt.senderID) or ctxt.sender.playerName
    local all = sortedEntries(race, board)
    -- own PB, with its real rank even outside the top 100
    local selfEntry = table.find(all, function(e) return e.playerName == selfKey end)
    -- five places either side of it (the "Around you" view), from the full list
    local around = {}
    if selfEntry then
        for i = math.max(1, selfEntry.rank - 5), math.min(#all, selfEntry.rank + 5) do
            around[#around + 1] = all[i]
        end
    end
    local entries = {}
    for i = 1, math.min(#all, 100) do entries[i] = all[i] end
    -- false, not nil : a nil here would end the argument list before `around`. The board, and
    -- whether the race has freeroam runs at all (the board switch only shows then)
    communications_tx.sendToPlayer(ctxt.senderID, "raceLeaderboard", raceId, entries, selfEntry or false, around, #all,
        board, race.freeroam == true)
end

--- every race's record and the sender's own place, for the big screen's race list
---@param ctxt BJSContext
local function onRaceLeaderboardSummaryRequest(ctxt)
    if not ctxt.sender then return end
    local selfKey = services_identity.getIdentityKey(ctxt.senderID) or ctxt.sender.playerName
    local list = {}
    for _, race in ipairs(M.data) do
        local all = sortedEntries(race)
        local mine = table.find(all, function(e) return e.playerName == selfKey end)
        list[#list + 1] = {
            raceId = race.id,
            players = #all,
            recordTime = all[1] and all[1].time or nil,
            recordName = all[1] and all[1].playerName or nil,
            myRank = mine and mine.rank or nil,
        }
    end
    communications_tx.sendToPlayer(ctxt.senderID, "raceLeaderboardSummary", list)
end

local function onInit()
    communications_rx.addHandler("raceSave", M.raceSave)
    communications_rx.addHandler("raceDelete", M.raceDelete)
    communications_rx.addHandler("raceLeaderboardRequest", M.onRaceLeaderboardRequest)
    communications_rx.addHandler("raceLeaderboardSummaryRequest", M.onRaceLeaderboardSummaryRequest)
    communications_rx.addHandler("raceLegacyImportPreview", M.raceLegacyImportPreview)
    communications_rx.addHandler("raceLegacyImportConfirm", M.raceLegacyImportConfirm)
    communications_rx.addHandler("raceMapImport", M.raceMapImport)
    communications_rx.addHandler("raceMapImportProps", M.raceMapImportProps)
    communications_rx.addHandler("raceProps", M.onRacePropsRequest)

    -- before seeding : seeded races are marked synced, a pre-2.0 server would then look like 2.0
    local syncFromPre20 = bundledSyncNeeded()
    -- before renaming and seeding : both resolve a bundled race by name, and that only means
    -- anything once there's one race per name again
    dedupeBundledRaces()
    -- every pass from here reads the bundled files through bundledRaces : parsed once each, then
    -- dropped (see its own note). dedupeBundledRaces works off live data alone and reads none
    bundledCache = {}
    renameBundledRaces()
    seedBundledRaces()
    applyBundledCourseUpdates()
    if syncFromPre20 and syncBundledRaces() then
        dao_bundled.markSeeded(SYNC_LEDGER_MAP, M.ACTIVITY_TYPE, syncKey("done"))
    end
    mergeBundledProps()
    bundledCache = nil
    loadData()
end

M.onInit = onInit
M.onBJRequestCache = onBJRequestCache
M.onRacePropsRequest = onRacePropsRequest
M.onMapChanged = loadData

M.getById = getById
M.sortedEntries = sortedEntries
M.submitTime = submitTime
M.restoreEntry = restoreEntry
M.setEntryFields = setEntryFields
M.getLeaderboard = getLeaderboard
M.onRaceLeaderboardRequest = onRaceLeaderboardRequest
M.onRaceLeaderboardSummaryRequest = onRaceLeaderboardSummaryRequest
M.raceSave = raceSave
M.raceDelete = raceDelete
M.raceLegacyImportPreview = raceLegacyImportPreview
M.raceLegacyImportConfirm = raceLegacyImportConfirm
M.raceMapImport = raceMapImport
M.raceMapImportProps = raceMapImportProps

return M
