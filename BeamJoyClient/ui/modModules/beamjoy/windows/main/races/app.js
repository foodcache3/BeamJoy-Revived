await import(`/ui/modModules/beamjoy/windows/main/races/paintPicker/app.js`);

angular.module("beamjoy").component("bjMainRaces", {
    templateUrl: "/ui/modModules/beamjoy/windows/main/races/app.html",
    controller: function (
        $rootScope,
        $filter,
        $timeout,
        beamjoyStore,
        beamjoyInfoPanel,
        beamjoyConfirm,
        $scope,
        beamjoyNow,
        beamjoyPluginUi,
        beamjoyRacePhases
    ) {
        const translate = $filter("translate");
        this.RESPAWN_STRATEGIES = ["all", "norespawn", "lastcheckpoint", "inplace", "flipupright", "lastroad", "rapid"];
        // what a reset costs : the car held for the penalty, or the penalty added to the race time
        this.RESET_PENALTY_MODES = ["hold", "time"];
        // mirrors races.lua's PLACEMENT_MODES: how grid slots get assigned at countdown time
        // ("deterministic" = lobby join order, "random" = shuffled, "manual" = host-assigned)
        this.PLACEMENT_MODES = ["deterministic", "random", "manual"];
        // a race's length : laps, a time limit, or both (whichever comes first)
        this.LENGTHS = ["laps", "time", "both"];
        this.AFTER_TIMES = ["leader", "own", "stop"];
        // an event's format (cmps/racePhases) : one race as always, or phases ; "custom" once edited
        // built in, then the plugins' own (formats.register) for this kind of track ; "custom" once edited
        const pluginFormat = (ref) => (beamjoyPluginUi.state.formats || []).find((f) => f.ref === ref);
        // this player's own saved formats (direct request) : "saved:<id>", kept by the game
        // (lua beamjoy/raceRunner.lua's saveFormat, in their settings folder)
        this.savedFormats = [];
        const savedFormat = (value) => {
            const m = /^saved:(\d+)$/.exec(value || "");
            return m ? this.savedFormats.find((f) => Number(f.id) === Number(m[1])) || null : null;
        };
        let formatRace = null;
        const buildFormatOptions = (race) => {
            formatRace = race;
            const fitting = (beamjoyPluginUi.state.formats || []).filter((f) =>
                f.track === "any" || !f.track || (f.track === "loop") === !!(race && race.loopable));
            this.formatOptions = beamjoyRacePhases.FORMATS.map((f) => ({ value: f.id, label: `beamjoy.racePhases.formats.${f.id}` }))
                .concat(fitting.map((f) => ({ value: f.ref, label: f.name })))
                .concat(this.savedFormats.map((f) => ({ value: `saved:${f.id}`, label: f.name })))
                .concat([{ value: "custom", label: "beamjoy.racePhases.formats.custom" }]);
        };
        buildFormatOptions(null);
        // a format just saved : picked once the list comes back with it
        let pendingSaveName = null;
        $scope.$on("$destroy", $rootScope.$on("BJRaceSavedFormats", (_, list) => {
            this.savedFormats = Array.isArray(list) ? list : [];
            buildFormatOptions(formatRace);
            const o = this.startOptions;
            const saved = pendingSaveName !== null && this.savedFormats.find((f) => f.name === pendingSaveName);
            pendingSaveName = null;
            if (o && saved && Array.isArray(o.phaseList)) {
                o.format = `saved:${saved.id}`;
                formatAsPicked = sent(o.phaseList);
            }
        }));
        beamjoyStore.send("BJRaceSavedFormatsRequest");
        // a plugin's format picked : what it says of itself, and what it locks
        this.formatInfo = () => {
            const f = this.startOptions && pluginFormat(this.startOptions.format);
            return f ? f.description || "" : "";
        };
        this.formatLocked = () => {
            const f = this.startOptions && pluginFormat(this.startOptions.format);
            return f ? f.locked || null : null;
        };
        // mirrors raceGrid.lua's own trySubmitTime gate exactly (all three must be enabled for a
        // time to count at all). Used here only to decide whether to warn before starting, not to
        // enforce anything; the server remains the real source of truth for that. Slow-mo/pause
        // isn't in this list: it's no longer a toggle at all, always forced off for every race, so
        // there's nothing to warn about for it.
        const ANTICHEAT_KEYS = [
            "disableNodegrabber", "disableCameras", "disableGravityChange",
        ];

        // shortcut for non-staff editors : previously the only way to reach the race editor was
        // digging through the Config window's own tab list by hand. hasAllPermissions is rank-
        // based (a group qualifies if its own rank sits at/above whatever rank EditRaces is
        // configured to require), so staff/owner naturally sees this too in any normal setup, not
        // just accounts explicitly granted EditRaces.
        this.canEditRaces = () =>
            beamjoyStore.permissions.hasAllPermissions(undefined, "EditRaces");
        this.openRaceEditor = (event) => {
            event.stopPropagation();
            // opens (idempotent, no-ops if already open) the Config window from here rather than
            // requiring the player to already have it open. The Races tab switch below works
            // regardless of the window's own visibility, so ordering between these two doesn't
            // matter
            beamjoyStore.send("BJRequestOpenWindow", ["config"]);
            $rootScope.$broadcast("BJOpenTab", "races");
        };

        // same shortcut, for vehicle pool presets shown alongside a race here (browse list summary,
        // start options' pool picker), per direct request: an edit button next to a preset for
        // whoever can actually manage them. Mirrors openRaceEditor exactly: lands on the Vehicle
        // Presets browse list (not a specific preset's own editor), same as clicking "Edit Races"
        // above doesn't drill into a specific race either. Keeps this a simple, low-risk shortcut
        // rather than needing to synchronize a specific-item-open request across two independently
        // mounted windows.
        this.canEditVehiclePresets = () =>
            beamjoyStore.permissions.hasAllPermissions(undefined, "EditVehiclePresets");
        this.openVehiclePresets = (event) => {
            event.stopPropagation();
            beamjoyStore.send("BJRequestOpenWindow", ["config"]);
            $rootScope.$broadcast("BJOpenTab", "vehiclePresets");
        };

        // passive races aren't listed here: there's no ambient/drive-up discovery built yet, so
        // there'd be nothing meaningful for a "Start" button on one to actually do
        this.races = [];
        // the list as shown : this.races put through the search box and the sort below. Kept as a
        // field rather than worked out in the template, so the repeat isn't rebuilding a list on
        // every digest of a window that's often open with a race running behind it
        this.shown = [];
        this.search = "";
        this.searchOpen = false;
        // "name" A to Z, "newest" / "oldest" by when the race was made. There's no authored date
        // on a race, but ids are hand-out-in-order (services/races.lua), so the id IS the order
        // they were created in
        this.SORTS = ["name", "newest", "oldest"];
        this.sort = "name";
        const applyList = () => {
            const needle = (this.search || "").trim().toLowerCase();
            const list = (this.races || []).filter(
                (r) => !needle || (r.name || "").toLowerCase().includes(needle)
            );
            list.sort((a, b) =>
                this.sort === "name"
                    ? (a.name || "").localeCompare(b.name || "", undefined, { sensitivity: "base" })
                    : this.sort === "oldest"
                        ? (a.id || 0) - (b.id || 0)
                        : (b.id || 0) - (a.id || 0)
            );
            this.shown = list;
        };
        this.refreshList = applyList;
        this.toggleSearch = (event) => {
            event.stopPropagation();
            this.searchOpen = !this.searchOpen;
            // closing it clears what it was filtering by : a hidden box still filtering the list
            // reads as races having gone missing
            if (!this.searchOpen && this.search) {
                this.search = "";
                applyList();
            }
        };
        this.cycleSort = (event) => {
            event.stopPropagation();
            this.sort = this.SORTS[(this.SORTS.indexOf(this.sort) + 1) % this.SORTS.length];
            applyList();
        };
        this.sortLabel = () => translate("beamjoy.window.main.tabs.races.sorts." + this.sort);
        // a race marker's "Open race" in the world (lua beamjoy/races.lua) : that race's start form
        const openPendingStart = () => {
            const pending = beamjoyStore.pendingActivityStart;
            if (!pending || pending.kind !== "race") return;
            const race = this.races.find((r) => r.id === pending.id);
            if (!race) return;
            beamjoyStore.pendingActivityStart = null;
            if (this.startingId !== race.id) this.openStart({ stopPropagation: () => {} }, race);
        };
        // Real bug: this listener was never removed, so every earlier copy of this component (the
        // section is rebuilt on each open, the side panel and the full window each have one) kept
        // receiving the list. The oldest leftover got it first and used up a marker's "Open race"
        // request, leaving the copy on screen with nothing : it worked the first time only
        $scope.$on("$destroy", $rootScope.$on("BJEditorRaceList", (_, races) => {
            this.races = (races || []).filter((r) => r.mode === "grid");
            applyList();
            openPendingStart();
        }));
        $scope.$on("$destroy", $rootScope.$on("BJOpenActivityStart", openPendingStart));
        // server plugins' own options in the start form (cmps/pluginOptions)
        this.pluginStartSections = beamjoyPluginUi.state.startSections;
        $scope.$on("$destroy", $rootScope.$on("BJPluginUiChanged", () => {
            this.pluginStartSections = beamjoyPluginUi.state.startSections;
            buildFormatOptions(this.races.find((r) => r.id === this.startingId));
        }));
        this.sessions = [];
        $rootScope.$on("BJRaceOpenSessions", (_, sessions) => {
            this.sessions = sessions || [];
        });
        // shared vehicle pool presets (see services/vehiclePresets.lua), resolved here purely for
        // display (the race's own "pool" summary line, and the start-time preset dropdown below);
        // actual enforcement never reads this list, it always goes through the session/race data.
        // Real root cause of "the preset doesn't show up in the dropdown", confirmed via console
        // diagnostics: this used a native <select>, whose dropdown popup doesn't render in
        // BeamNG's off-screen-rendered CEF UI (see the matching comment in the race editor's own
        // app.js for the full explanation). bj-select (cmps/select) needs a {value, label}[] shape.
        this.vehiclePresets = [];
        this.vehiclePresetOptions = [];
        const rebuildVehiclePresetOptions = () => {
            this.vehiclePresetOptions = [
                { value: null, label: "beamjoy.window.config.tabs.races.vehicleRestriction.pool.select" },
                ...this.vehiclePresets.map((p) => ({ value: p.id, label: p.name })),
            ];
        };
        $rootScope.$on("BJVehiclePresetList", (_, presets) => {
            // Real bug: Lua can't distinguish an empty table from an empty object, so an
            // emptied-out preset list can arrive as `{}` instead of `[]` - truthy, so `presets ||
            // []` kept it as-is, and `{}.map`/`{}.find` isn't a function. Same fix already
            // established elsewhere in this codebase (see cmps/pointListEditor/app.js's own
            // listsUpdate handler).
            this.vehiclePresets = Array.isArray(presets) ? presets : [];
            rebuildVehiclePresetOptions();
        });
        this.presetById = (id) => this.vehiclePresets.find((p) => p.id === id);
        this.status = null;
        this.showPlayers = false;
        // whether the "Starting in Ns" lobby badge (vs. the plain "Lobby closes in Ns" hint) is
        // the right thing to show: gridReadySecondsLeft only actually completes once everyone's
        // ready (see raceGrid.lua's tryStartFromGrid), so showing it as an imminent-start promise
        // before that's true would be misleading
        this.allReady = false;
        $rootScope.$on("BJRaceSessionStatus", (_, status) => {
            this.status = status || null;
            // an event of several phases : one chip each, the one under way marked (built once per
            // push : a fresh array per digest never settles)
            const phases = this.status && Array.isArray(this.status.phases) ? this.status.phases : [];
            this.phaseChips = phases.length > 1
                ? phases.map((p, i) => ({
                    key: i,
                    text: `${i + 1}. ${beamjoyRacePhases.phaseLabel(p, i)}`,
                    now: i + 1 === this.status.phaseIndex && this.status.state !== "GRID",
                    done: i + 1 < this.status.phaseIndex || (i + 1 === this.status.phaseIndex && this.status.state === "BREAK"),
                }))
                : [];
            if (!this.status) {
                this.showPlayers = false;
                this.showPaint = false;
            }
            this.allReady =
                !!this.status &&
                Array.isArray(this.status.participants) &&
                this.status.participants.length > 0 &&
                this.status.participants.every((p) => p.ready);
            // "manual" placement: the host's per-player slot dropdown, one option per grid slot.
            // bj-select needs a {value, label}[] shape (same CEF native-<select> limitation as
            // the vehicle preset dropdown above). The list itself is also kept sorted by slot so
            // it reads top-to-bottom as the actual grid order being built
            this.gridSlotOptions = [];
            if (this.status && this.status.placementMode === "manual") {
                for (let slot = 1; slot <= (this.status.maxParticipants || 0); slot++) {
                    this.gridSlotOptions.push({ value: slot, label: `${slot}` });
                }
                if (Array.isArray(this.status.participants)) {
                    // 9999 (not Infinity) as the "no slot" sink: Infinity - Infinity is NaN,
                    // which a sort comparator must never return
                    this.status.participants.sort(
                        (a, b) => (a.gridSlot || 9999) - (b.gridSlot || 9999)
                    );
                }
            }
        });
        // pure non-participant spectating, entirely separate from this.status above (a spectator
        // was never a participant); driven by its own push (raceRunner.lua's pushSpectateStatus)
        this.spectateStatus = null;
        $rootScope.$on("BJRaceSpectateStatus", (_, status) => {
            this.spectateStatus = status || null;
        });
        // ticking countdown number, shown inline in the status panel once the session moves from
        // GRID to COUNTDOWN: the same broadcast the big centered countdown overlay already reacts
        // to (raceRunner.lua's updateCountdown, re-sent every time the whole-second value changes),
        // reused here rather than adding a second, separate countdown channel. "mode" also covers
        // the finished/dnf big-popup reuse of this same event (see bjRaceCountdown's own comment);
        // only treat it as a countdown tick when it's actually one.
        this.countdownSeconds = null;
        $rootScope.$on("BJRaceCountdown", (_, data) => {
            if (data.active && (!data.mode || data.mode === "countdown")) {
                this.countdownSeconds = data.seconds;
            } else if (!data.active) {
                this.countdownSeconds = null;
            }
        });
        this.togglePlayers = (event) => {
            event.stopPropagation();
            this.showPlayers = !this.showPlayers;
        };
        // streamlined in-lobby paint picker, shown for any single-config/pool vehicle-restricted
        // attempt. Collapsed by default, same reasoning the player list already collapses by
        // default: this is a narrow sidebar panel, not worth showing every optional section at once.
        this.showPaint = false;
        this.togglePaint = (event) => {
            event.stopPropagation();
            this.showPaint = !this.showPaint;
        };
        // the reusable info-panel framework's first consumer: "Live" shows every current
        // participant's best lap/sector splits (fastest-of-race highlighted), "Results" shows
        // final classification + a selected player's lap-by-lap breakdown once the race is over.
        // Both tabs independently request/listen for BJRaceInfo themselves (bj-tabs only ever
        // compiles the active tab, so there's no shared parent state to hand down here); this
        // just has to build the tabs array and open the panel.
        this.openRaceInfoPanel = (raceName, startTabId) => {
            beamjoyInfoPanel.open(raceName || "", [
                {
                    id: "live",
                    title: "beamjoy.window.main.tabs.races.raceInfo.live",
                    template: "<bj-race-info-live></bj-race-info-live>",
                },
                {
                    id: "results",
                    title: "beamjoy.window.main.tabs.races.raceInfo.results",
                    template: "<bj-race-info-results></bj-race-info-results>",
                },
            ], startTabId);
        };
        // per-race PB/record leaderboard, independent of any live session: opens for any race in
        // the browse list at any time, not just while it's actually running. race.id is baked into
        // the template string directly (a JS template literal, not {{}} interpolation) since the
        // tab content is compiled fresh with no access to this component's own scope/race object.
        this.openLeaderboard = (event, race) => {
            event.stopPropagation();
            beamjoyInfoPanel.open(race.name || "", [
                {
                    id: "leaderboard",
                    title: "beamjoy.window.main.tabs.races.leaderboard.title",
                    template: `<bj-race-leaderboard race-id="${race.id}"></bj-race-leaderboard>`,
                },
            ], "leaderboard");
        };
        this.openRaceInfo = (event) => {
            event.stopPropagation();
            this.openRaceInfoPanel(this.status ? this.status.raceName : "", "live");
        };
        // fired once, server-side, the moment the whole race (every participant, not just this
        // one) actually finishes: auto-surfaces the results instead of requiring a manual click.
        // Delayed a few seconds per direct request, since popping the panel open the INSTANT the
        // race ends collides visually with the "Finished!"/"DNF" popup that's also on screen right then.
        let autoOpen = null;
        $rootScope.$on("BJRaceInfoAutoOpen", (_, data) => {
            autoOpen = $timeout(() => {
                this.openRaceInfoPanel(data && data.raceName, "results");
            }, 3000);
        });
        // the break's over before they showed (the leader started the next phase) : not at all
        $rootScope.$on("BJRaceInfoAutoClose", () => $timeout.cancel(autoOpen));
        // real, confirmed bug: this used to show a hardcoded "not implemented yet" line
        // regardless of the actual session, a leftover from before vehicle restrictions existed
        // as a feature at all. Now reflects the CURRENT session's own effective restriction
        // (raceRunner.lua's pushSessionStatus, itself sourced from activeVehicleRestriction()).
        this.statusInfoText = () => {
            if (!this.status) return "";
            let vehicleLine;
            if (this.status.vehicleRestrictionMode === "single") {
                vehicleLine = `${translate("beamjoy.window.main.tabs.races.vehicleRestriction.required")} ${this.status.vehicleRestrictionLabel}`;
            } else if (this.status.vehicleRestrictionMode === "pool") {
                vehicleLine = `${translate("beamjoy.window.main.tabs.races.vehicleRestriction.pool")} ${this.status.vehicleRestrictionPoolLabel} (${this.status.vehicleRestrictionPoolCount})`;
            } else {
                vehicleLine = translate("beamjoy.window.main.tabs.races.noVehicleRestrictions");
            }
            return [
                this.lengthChip(),
                `${translate("beamjoy.window.config.tabs.races.respawnStrategy")}: ${translate(
                    "beamjoy.window.config.tabs.races.respawnStrategies." +
                        this.status.respawnStrategy
                )}`,
                vehicleLine,
                // server plugins' own options for this race ("Class: GT3")
                ...beamjoyPluginUi.describe(this.status.pluginValues),
            ].join("\n");
        };

        this.$onInit = () => {
            beamjoyStore.send("BJEditorRaceListRequest");
            beamjoyStore.send("BJVehiclePresetListRequest");
            // bj-tabs destroys/recreates this component on every tab switch (see cmps/tabs/
            // app.html), and pushSessionStatus is only ever sent reactively on an actual session
            // update. With nobody else doing anything in the lobby meanwhile, a freshly remounted
            // tab had no way to learn it was still in a session, and looked like it had silently
            // left. Re-request the current status immediately, same pattern the race-info panel's
            // own BJRaceInfoRequest already uses.
            beamjoyStore.send("BJRaceSessionStatusRequest");
            // same remount gap, for the open/joinable sessions list : a session that started
            // while this tab was closed was otherwise invisible until some unrelated session
            // event (another join/leave) happened to trigger a fresh broadcast.
            beamjoyStore.send("BJRaceOpenSessionsRequest");
            beamjoyStore.send("BJRaceSpectateStatusRequest");
            // same remount gap, for the live countdown number : without this, a tab reopened
            // mid-countdown shows nothing until the next whole-second tick happens to fire
            beamjoyStore.send("BJRaceCountdownRequest");
        };

        // the start-options panel, open for at most one race at a time. Kept in beamjoyNow while
        // it's open, so switching between the side panel and the full window (each mounts its
        // own copy of this component) doesn't lose what you were setting up
        const draft = beamjoyNow.raceDraft;
        this.startingId = draft ? draft.startingId : null;
        this.startOptions = draft ? draft.startOptions : null;
        // the same form, opened from the lobby by its leader to change the settings
        this.editing = draft ? !!draft.editing : false;
        $scope.$watch(
            () => this.startingId,
            () => {
                if (!this.startingId) this.editing = false;
                beamjoyNow.raceDraft = this.startingId
                    ? { startingId: this.startingId, startOptions: this.startOptions, showAdvanced: this.showAdvanced, editing: this.editing }
                    : null;
            }
        );
        this.openStart = (event, race) => {
            event.stopPropagation();
            buildFormatOptions(race);
            this.startingId = race.id;
            this.editing = false;
            this.showAdvanced = false;
            // seed from the race's own saved defaults (host-configurable per the plan; these
            // are just the starting point, not fixed), not generic hardcoded values
            const d = race.defaults || {};
            const hasTime = typeof d.timeLimitMin === "number";
            const defaultPhases = Array.isArray(d.phases) && d.phases.length > 0;
            this.startOptions = {
                laps: d.laps || 3,
                // laps, time, or both : the race's own length to start from
                lengthMode: hasTime ? (typeof d.laps === "number" ? "both" : "time") : "laps",
                timeLimitMin: hasTime ? d.timeLimitMin : 10,
                afterTime: d.afterTime || "leader",
                // one race, or phases (the race's own, or a format picked here)
                format: defaultPhases ? "custom" : "race",
                // a point-to-point track : the time from the first checkpoint (a flying start)
                flyingStart: d.flyingStart === true,
                // a circuit : an untimed out lap first
                outLap: d.outLap === true,
                // open to join while under way (each phase's own, with phases : lateJoinSwitch)
                lateJoin: d.lateJoin === true,
                phaseList: defaultPhases ? beamjoyRacePhases.fromServer(d.phases) : null,
                result: d.result === "sum" ? "sum" : "last",
                respawnStrategy: d.respawnStrategy || "lastcheckpoint",
                placementMode: this.PLACEMENT_MODES.includes(d.placementMode)
                    ? d.placementMode
                    : "random",
                // a single-slot race can never actually be joined by anyone else (raceStart
                // already forces this server-side too ; matched here so the panel doesn't seed a
                // now-hidden toggle to a stale "true" default)
                joinable: d.joinable === true && race.startPositions > 1,
                autoSpectateOnFinish: d.autoSpectateOnFinish !== false,
                countdown: d.countdown ?? 10,
                gridReadyTimeout: d.gridReadyTimeout ?? 10,
                gridTimeout: d.gridTimeout ?? 180,
                dnfEnabled: d.dnfEnabled !== false,
                dnfTimeout: d.dnfTimeout || 30,
                rejoinGraceMinutes: d.rejoinGraceMinutes ?? 10,
                resetPenaltyEnabled: d.resetPenaltyEnabled === true,
                resetPenaltySeconds: d.resetPenaltySeconds || 5,
                resetPenaltyMode: d.resetPenaltyMode === "time" ? "time" : "hold",
                // the reset speed limit : the tickbox, and the km/h it allows a reset below
                resetSpeedLimitEnabled: d.resetSpeedLimitEnabled === true,
                resetSpeedLimitKmh: d.resetSpeedLimitKmh || 20,
                disableNodegrabber: d.disableNodegrabber !== false,
                disableCameras: d.disableCameras !== false,
                disableGravityChange: d.disableGravityChange !== false,
                // default to honoring the race's own authored restriction when it has one,
                // otherwise there's nothing to default to but "free". The starter can always
                // switch to "single" (a fresh start-time capture) or back to "free" themselves
                vehicleRestrictionMode: race.vehicleRestrictionMode !== "free" ? "raceDefined" : "free",
                // only meaningful once the starter actually picks "pool" as their own start-time
                // choice (not "raceDefined"): seeded to the race's own preset (if it has one) as a
                // convenience starting point, same reasoning "raceDefined" itself already defaults to
                vehicleRestrictionPoolPresetId: race.vehicleRestrictionPoolPresetId || null,
                ghostOnCountdown: d.ghostOnCountdown !== false,
                disableCollisions: d.disableCollisions === true,
                ghostBackmarkers: d.ghostBackmarkers === true,
                // qualifying on an empty track : every other racer's car hidden, own car ghosted
                hideOthers: d.hideOthers === true,
                // the start sequence : a counted countdown, or the five-light gantry (a jump
                // start then costs jumpStartPenaltyS seconds)
                startLights: d.startLights === true,
                jumpStartPenaltyS: d.jumpStartPenaltyS ?? 5,
                // released in waves, for a race run without phases of its own : 0 is everyone
                // together, as always. With phases, each phase's own start says this instead
                groupSize: d.groupSize ?? 0,
                groupIntervalS: d.intervalS ?? 10,
                showGateNametags: d.showGateNametags === true,
                limitVisibleGates: d.limitVisibleGates !== false,
                visibleGateCount: d.visibleGateCount || 2,
                showGates: d.showGates !== false,
                waypointBeams: d.waypointBeams !== false,
                // only meaningful while vehicleRestrictionMode above isn't "free"; see
                // BJRaceDefaults.allowTuning's own doc for what this actually gates
                allowTuning: d.allowTuning !== false,
                // server plugins' own options : the race's values to start from
                plugins: angular.copy(d.plugins && typeof d.plugins === "object" ? d.plugins : {}),
                // the pits (a race whose pits are usable : race.pits) : the race's, else the server's
                // defaults (services/races.lua PIT_SETTINGS)
                pitStart: d.pitStart === true,
                pitGhost: d.pitGhost !== false,
                pitStops: d.pitStops ?? 0,
                pitMissingPenaltyS: d.pitMissingPenaltyS ?? 30,
                pitRefuel: d.pitRefuel !== false,
                pitRepair: d.pitRepair !== false,
                pitFuelRatePct: d.pitFuelRatePct ?? 5,
                pitRepairMaxS: d.pitRepairMaxS ?? 60,
                pitTyres: d.pitTyres !== false,
                pitTyreChangeS: d.pitTyreChangeS ?? 10,
                startFuelPct: d.startFuelPct ?? 100,
                pitTow: d.pitTow !== false,
                pitTowSpeed: d.pitTowSpeed ?? 50,
                pitReturn: d.pitReturn === true,
            };
        };

        // the tyre settings show only while the server's experimental tyre changes are on
        this.experimentalTyres = () => beamjoyStore.raceSettings.experimentalTyres === true;

        // required stops belong to a phase (direct request) : with phases, each one sets its own and
        // the event asks for none (outgoing), so the penalty per missing stop -- which stays the
        // event's, set once -- shows as soon as any phase asks for a stop
        this.pitStopsRequired = () => {
            const o = this.startOptions;
            if (!o) return false;
            if (!Array.isArray(o.phaseList) || o.phaseList.length === 0) return Number(o.pitStops) > 0;
            return o.phaseList.some((p) => Number(p.rules && p.rules.pitStops) > 0);
        };

        // per direct request: hovering the pool count (browse list and start-options panel
        // alike) shows every allowed vehicle, not just the bare number. Resolved through the
        // shared preset list (races only store a presetId reference now, see
        // services/vehiclePresets.lua), not an inline pool on the race itself anymore
        this.poolTooltip = (presetId) => {
            const preset = this.presetById(presetId);
            return preset ? preset.entries.map((v) => v.label).join("\n") : "";
        };
        this.poolLabel = (presetId) => {
            const preset = this.presetById(presetId);
            return preset ? preset.name : "?";
        };
        this.poolCount = (presetId) => {
            const preset = this.presetById(presetId);
            return preset ? preset.entries.length : 0;
        };

        // joining while under way (direct request : it couldn't be found) : the race's own switch, or
        // with phases every phase's at once (each keeps its own in the phase editor). Read and set
        // through bj-toggle's two-way binding
        const lateJoinSwitch = {};
        Object.defineProperty(lateJoinSwitch, "on", {
            get: () => {
                const o = this.startOptions;
                if (!o) return false;
                if (Array.isArray(o.phaseList) && o.phaseList.length > 0) return o.phaseList.every((p) => p.lateJoin === true);
                return o.lateJoin === true;
            },
            set: (v) => {
                const o = this.startOptions;
                if (!o) return;
                o.lateJoin = v === true;
                (o.phaseList || []).forEach((p) => (p.lateJoin = v === true));
            },
        });
        this.lateJoinSwitch = lateJoinSwitch;

        // FORMAT : one race (laps / time as below), or a format's phases, edited freely
        this.setFormat = (race, id) => {
            const o = this.startOptions;
            o.format = id;
            const fromPlugin = pluginFormat(id);
            if (id === "race") o.phaseList = null;
            else if (fromPlugin) {
                // a plugin's : its phases as it describes them (the server keeps what it locks)
                o.phaseList = beamjoyRacePhases.fromServer(fromPlugin.phases);
                o.result = fromPlugin.result || "last";
                formatAsPicked = null;
            } else if (savedFormat(id)) {
                // one of this player's own
                const saved = savedFormat(id);
                o.phaseList = beamjoyRacePhases.fromServer(saved.phases);
                o.result = saved.result === "sum" ? "sum" : "last";
                formatAsPicked = sent(o.phaseList);
            } else if (id !== "custom") {
                o.phaseList = beamjoyRacePhases.formatPhases(id, race.loopable, o.laps);
                o.result = beamjoyRacePhases.formatResult(id);
                formatAsPicked = sent(o.phaseList);
            }
        };
        // "Phases" : today's single race as the first phase of a list to edit
        this.editPhases = (race) => {
            const o = this.startOptions;
            o.phaseList = [beamjoyRacePhases.newPhase({
                lengthMode: race.loopable ? o.lengthMode : "laps",
                // a point-to-point track (a sprint) : one run
                laps: race.loopable ? o.laps : 1,
                timeLimitMin: o.timeLimitMin,
                afterTime: o.afterTime,
                lateJoin: o.lateJoin === true,
            })];
            o.format = "custom";
        };
        // SAVE / DELETE a format of your own (direct request) : these phases under a name, picked
        // again from the list ; the same name replaces it (asked first)
        this.canSaveFormat = () => {
            const o = this.startOptions;
            return !!o && Array.isArray(o.phaseList) && o.phaseList.length > 0 && !pluginFormat(o.format);
        };
        this.isSavedFormat = () => !!this.startOptions && !!savedFormat(this.startOptions.format);
        this.saveFormat = (event) => {
            event.stopPropagation();
            if (!this.canSaveFormat()) return;
            const o = this.startOptions;
            const current = savedFormat(o.format);
            beamjoyConfirm.askForInput(
                translate("beamjoy.racePhases.saveFormat.prompt"),
                current ? current.name : "",
                translate("beamjoy.racePhases.saveFormat.placeholder"),
                (name) => {
                    const doSave = () => {
                        pendingSaveName = name;
                        beamjoyStore.send("BJRaceFormatSave", [name, beamjoyRacePhases.toServer(o.phaseList), o.result || "last"]);
                    };
                    const clash = this.savedFormats.find((f) => f.name === name);
                    if (clash && (!current || clash.id !== current.id)) {
                        beamjoyConfirm.ask(translate("beamjoy.racePhases.saveFormat.replace").replace("{name}", name), doSave);
                    } else doSave();
                },
                null,
                48
            );
        };
        this.deleteFormat = (event) => {
            event.stopPropagation();
            const saved = this.startOptions && savedFormat(this.startOptions.format);
            if (!saved) return;
            beamjoyConfirm.ask(translate("beamjoy.racePhases.deleteFormat.confirm").replace("{name}", saved.name), () => {
                beamjoyStore.send("BJRaceFormatDelete", [saved.id]);
                // its phases stay as they are, a format of no name
                if (this.startOptions && this.startOptions.format === `saved:${saved.id}`) this.startOptions.format = "custom";
            });
        };
        // the phases edited : a format no more (compared as sent, the editor's own fields aside)
        const sent = (list) => angular.toJson(beamjoyRacePhases.toServer(list || []));
        let formatAsPicked = null;
        $scope.$watch(
            () => this.startOptions && this.startOptions.phaseList && sent(this.startOptions.phaseList),
            (now) => {
                const o = this.startOptions;
                // a plugin's format stays one : the server applies what it locks by its name
                if (!o || !now || o.format === "custom" || o.format === "race" || pluginFormat(o.format)) return;
                if (formatAsPicked === null) formatAsPicked = now;
                else if (now !== formatAsPicked) o.format = "custom";
            }
        );
        // what's sent : the phases as the server takes them, or one race's length (what's switched
        // off left out). The form's own fields go too, so Change settings opens on them again
        const outgoing = (race) => {
            const o = angular.copy(this.startOptions);
            if (Array.isArray(o.phaseList) && o.phaseList.length > 0) {
                o.phases = beamjoyRacePhases.toServer(o.phaseList);
                // required stops are each phase's own rule (direct request) : the event asks for
                // none of its own, so a phase that doesn't set them ("as the event") requires none
                // -- practice and qualifying no longer inherit the race's own default
                o.pitStops = 0;
            } else {
                delete o.phases;
                if (!race.loopable || o.lengthMode === "laps") delete o.timeLimitMin;
                if (race.loopable && o.lengthMode === "time") delete o.laps;
                // released in waves : the start kind of the server's own implicit single phase
                // (services/racePhases.lua's fromStart). Everyone together (0) sends nothing of
                // the sort, so a plain race start is exactly what it always was
                if (Number(o.groupSize) >= 2) {
                    o.start = "groups";
                    o.intervalS = Number(o.groupIntervalS) || 10;
                } else {
                    delete o.start;
                    delete o.groupSize;
                }
            }
            return o;
        };

        this.formatDistance = (meters) => {
            if (typeof meters !== "number" || meters <= 0) return "-";
            return meters >= 1000
                ? `${(meters / 1000).toFixed(1)} km`
                : `${meters} m`;
        };
        this.cancelStart = (event) => {
            event.stopPropagation();
            this.startingId = null;
            this.startOptions = null;
        };

        // CHANGE SETTINGS : the leader reopens the start form on the open lobby, filled with what
        // it runs now. Saving sends everyone back to not ready (services/raceGrid.lua)
        this.canEditSettings = () =>
            !!this.status && this.status.isStarter && this.status.state === "GRID" && !!this.status.startOptions &&
            this.races.some((r) => r.id === this.status.raceId);
        this.openEdit = (event) => {
            const race = this.races.find((r) => this.status && r.id === this.status.raceId);
            if (!race) return;
            this.openStart(event, race);
            Object.assign(this.startOptions, this.status.startOptions);
            this.editing = true;
            if (beamjoyNow.raceDraft) beamjoyNow.raceDraft.editing = true;
        };
        this.saveEdit = (event, race) => {
            event.stopPropagation();
            if (this.startBlocked()) return;
            const options = this.startOptions;
            const doSave = () => {
                beamjoyStore.send("BJRaceUpdateSettings", [outgoing(race)]);
                this.startingId = null;
                this.startOptions = null;
            };
            const anticheatDisabled = ANTICHEAT_KEYS.some((k) => options[k] !== true) ||
                (!!race.vehicleRestrictionMode && race.vehicleRestrictionMode !== "free" &&
                    options.vehicleRestrictionMode !== "raceDefined");
            if (anticheatDisabled) {
                beamjoyConfirm.ask(translate("beamjoy.window.main.tabs.races.confirmStartAnticheatWarning"), doSave);
            } else {
                doSave();
            }
        };
        // the lobby started or closed while the leader was still editing : drop the form
        $scope.$watch(
            () => this.editing && (!this.status || this.status.state !== "GRID"),
            (gone) => {
                if (gone) {
                    this.startingId = null;
                    this.startOptions = null;
                }
            }
        );

        // redesigned start : laps / vehicles / respawns up front, everything else folded under
        // Advanced settings ; two ways to go instead of a "joinable" toggle, X starts alone and A
        // opens a lobby others can join (a one-slot race only has the solo start)
        this.showAdvanced = draft ? draft.showAdvanced : false;
        this.toggleAdvanced = () => {
            this.showAdvanced = !this.showAdvanced;
            if (beamjoyNow.raceDraft) beamjoyNow.raceDraft.showAdvanced = this.showAdvanced;
        };
        this.startSolo = (event, race) => {
            this.startOptions.joinable = false;
            this.startOptions.private = false;
            this.confirmStart(event, race);
        };
        this.startLobby = (event, race) => {
            if (race.startPositions <= 1) return this.startSolo(event, race);
            this.startOptions.joinable = true;
            this.startOptions.private = false;
            this.confirmStart(event, race);
        };
        // a private lobby : invite only, never listed or announced ; while nobody else is in it,
        // it starts like a solo run as soon as you're ready (services/raceGrid.lua)
        this.startPrivate = (event, race) => {
            if (race.startPositions <= 1) return this.startSolo(event, race);
            this.startOptions.joinable = true;
            this.startOptions.private = true;
            this.confirmStart(event, race);
        };
        this.startBlocked = () =>
            !!this.startOptions &&
            this.startOptions.vehicleRestrictionMode === "pool" &&
            !this.startOptions.vehicleRestrictionPoolPresetId;
        this.typeLabel = (loopable) => translate(`beamjoy.raceInfo.${loopable ? "circuit" : "pointToPoint"}`);
        this.raceMeta = (race) =>
            [
                this.typeLabel(race.loopable),
                `${race.startPositions} ${translate("beamjoy.window.main.tabs.races.slots")}`,
                this.formatDistance(race.distance),
                `${translate("beamjoy.window.config.tabs.races.author")} ${race.author || translate("beamjoy.window.config.tabs.races.unknownAuthor")}`,
            ].join(", ");

        // lobby panel helpers
        this.formatSeconds = (sec) => {
            sec = Math.max(0, Math.round(Number(sec) || 0));
            const m = Math.floor(sec / 60);
            const s = sec % 60;
            return `${m}:${s < 10 ? "0" : ""}${s}`;
        };
        // the one timer that matters right now : the start countdown, the all-ready countdown, or
        // how long the lobby stays open
        // the same object while nothing changed : ng-if watches it by reference, and a fresh object
        // every call never settles the digest (infdig, thousands of errors a second)
        let timerCache = null;
        const timer = (label, value) => {
            if (!timerCache || timerCache.label !== label || timerCache.value !== value) timerCache = { label, value };
            return timerCache;
        };
        this.lobbyTimer = () => {
            const s = this.status;
            if (!s) return null;
            // between two phases : the next one's countdown
            if (s.state === "BREAK" && s.breakSecondsLeft != null) {
                return timer("beamjoy.window.main.tabs.races.nextPhaseIn", this.formatSeconds(s.breakSecondsLeft));
            }
            if (s.state === "COUNTDOWN" && this.countdownSeconds !== null) {
                return timer("beamjoy.window.main.tabs.races.startingIn", `${this.countdownSeconds}`);
            }
            if (s.state === "GRID" && this.allReady && s.gridReadySecondsLeft != null) {
                return timer("beamjoy.window.main.tabs.races.startingIn", this.formatSeconds(s.gridReadySecondsLeft));
            }
            if (s.state === "GRID" && s.gridTimeoutSecondsLeft != null) {
                return timer("beamjoy.window.main.tabs.races.lobbyClosesIn", this.formatSeconds(s.gridTimeoutSecondsLeft));
            }
            return null;
        };
        // the race's length (the phase under way's) : "5 laps", "10 min", "10 min / 5 laps"
        this.lengthChip = () => {
            const s = this.status;
            if (!s) return "";
            const laps = `${translate("beamjoy.window.config.tabs.races.laps")}: ${s.laps || 1}`;
            if (typeof s.timeLimitMin !== "number") return laps;
            const time = translate("beamjoy.racePhases.minutesN").replace("{n}", s.timeLimitMin);
            return typeof s.laps === "number" ? `${time} / ${laps}` : time;
        };
        this.vehicleChip = () => {
            const s = this.status;
            if (!s) return "";
            if (s.vehicleRestrictionMode === "single") return s.vehicleRestrictionLabel || "";
            if (s.vehicleRestrictionMode === "pool") return `${s.vehicleRestrictionPoolLabel} (${s.vehicleRestrictionPoolCount})`;
            return translate("beamjoy.window.main.tabs.races.noVehicleRestrictions");
        };
        this.isLeader = (player) => !!this.status && String(player.playerID) === String(this.status.starterID);
        // your own row follows the status push's own ready flag (the participant list can lag
        // a push behind it)
        this.isReady = (player) => {
            const s = this.status;
            const self = beamjoyStore.players.self;
            // ids can arrive as numbers or strings depending on the push : compare loosely
            const isSelf =
                (self && String(player.playerID) === String(self.playerID)) ||
                (s && s.isStarter && String(player.playerID) === String(s.starterID));
            if (s && isSelf) return !!s.ready;
            return player.ready === true || player.ready === 1 || player.ready === "true";
        };
        this.inviting = false;
        this.setInviting = (open) => (this.inviting = open);
        this.startNow = (event) => {
            event.stopPropagation();
            if (this.status && this.status.isStarter) beamjoyStore.send("BJRaceStartNow");
        };
        // the grid as the lobby shows it : players by slot, then ONE row saying how many slots are
        // free (a row per free slot made big grids far too long). Built once per status push (a
        // fresh array per digest never settles)
        this.slots = [];
        const buildSlots = () => {
            const s = this.status;
            if (!s) return (this.slots = []);
            const rows = (s.participants || []).map((p, i) => ({ key: `p${p.playerID}`, num: p.gridSlot || i + 1, player: p, ready: this.isReady(p) }));
            const free = Math.max(0, (s.maxParticipants || 0) - rows.length);
            if (free > 0) {
                rows.push({
                    key: "open",
                    num: "+",
                    open: true,
                    text: translate(free === 1 ? "beamjoy.window.main.tabs.races.openSlotsOne" : "beamjoy.window.main.tabs.races.openSlots")
                        .replace("{n}", free),
                });
            }
            this.slots = rows;
        };
        $scope.$watch(() => this.status, buildSlots);
        $scope.$watch(() => this.status && this.status.ready, buildSlots);
        this.lobbyLine = () => {
            const s = this.status;
            if (!s) return "";
            if (!s.joinable) return translate("beamjoy.window.main.tabs.races.soloLine");
            if (s.private && s.isStarter) {
                return translate("beamjoy.window.main.tabs.races.privateLobby")
                    .replace("{count}", s.participantCount || 0)
                    .replace("{max}", s.maxParticipants || 0);
            }
            const leader = (s.participants || []).find((p) => p.playerID === s.starterID);
            return translate(s.isStarter ? "beamjoy.window.main.tabs.races.yourLobby" : "beamjoy.window.main.tabs.races.theirLobby")
                .replace("{name}", leader ? leader.displayName || leader.playerName : "?")
                .replace("{count}", s.participantCount || 0)
                .replace("{max}", s.maxParticipants || 0);
        };
        this.openStatusLeaderboard = (event) => {
            const race = this.races.find((r) => this.status && r.name === this.status.raceName);
            if (race) this.openLeaderboard(event, race);
        };
        this.confirmStart = (event, race) => {
            event.stopPropagation();
            const options = this.startOptions;
            const doStart = () => {
                beamjoyStore.send("BJRaceStart", [race.id, outgoing(race)]);
                this.startingId = null;
                this.startOptions = null;
            };
            // a cancelled confirm deliberately leaves the start panel open (startingId/startOptions
            // untouched) rather than closing it, so the player can just flip the option(s) back on
            // and try again without re-opening the panel from scratch. The vehicle restriction
            // start-mode choice only actually matters for a race that has an AUTHORED restriction
            // to begin with: picking anything other than "raceDefined" there means the race's own
            // design isn't being honored (raceGrid.lua's trySubmitTime gates on exactly this);
            // for a "free" race, no start-mode choice changes anything server-side, so it's not
            // worth warning about there either.
            // race.vehicleRestrictionMode truthy-checked, not just !== "free": defense in depth
            // against a race whose data predates this field entirely (undefined, not "free") being
            // misread as "has a restriction" and triggering this warning for every single start
            // regardless of the real anticheat toggle state. The actual bug is fixed at the
            // source (races.lua's loadData now backfills every race to a real "free" on load), but
            // this costs nothing and holds up even against stale client data mid-transition.
            const anticheatDisabled = ANTICHEAT_KEYS.some((k) => options[k] !== true) ||
                (!!race.vehicleRestrictionMode && race.vehicleRestrictionMode !== "free" &&
                    options.vehicleRestrictionMode !== "raceDefined");
            if (anticheatDisabled) {
                beamjoyConfirm.ask(
                    translate("beamjoy.window.main.tabs.races.confirmStartAnticheatWarning"),
                    doStart
                );
            } else {
                doStart();
            }
        };

        this.joinSession = (event, session) => {
            event.stopPropagation();
            beamjoyStore.send("BJRaceJoin", [session.id]);
        };
        this.spectateSession = (event, session) => {
            event.stopPropagation();
            beamjoyStore.send("BJRaceSpectate", [session.id]);
        };
        this.stopSpectating = (event) => {
            event.stopPropagation();
            beamjoyStore.send("BJRaceStopSpectate");
        };

        // race control, staff watching a race (services/raceGrid.lua's raceStaffAction)
        // the half second : a light touch, for a cut corner or a nudge
        this.PENALTY_STEPS = [0.5, 5, 10];
        const penText = (ms) => {
            const s = Math.round(ms / 100) / 10;
            return Number.isInteger(s) ? String(s) : s.toFixed(1);
        };
        const fillIn = (key, values) =>
            Object.entries(values).reduce((text, [k, v]) => text.replace(`{${k}}`, v), translate(key));
        this.penaltyTag = (seconds) => fillIn("beamjoy.race.penaltyTag", { seconds });
        this.penaltySeconds = (r) => penText(r.penaltyMs);
        this.penaltyText = (r) =>
            fillIn("beamjoy.window.main.tabs.races.raceControl.penalty", { seconds: penText(r.penaltyMs) });
        this.racerState = (r) =>
            translate(
                r.disqualified ? "beamjoy.window.main.tabs.races.raceControl.disqualified"
                    : r.dnf ? "beamjoy.window.main.tabs.races.raceControl.retired"
                    : r.disconnected ? "beamjoy.window.main.tabs.races.raceControl.disconnected"
                    : r.finished ? "beamjoy.window.main.tabs.races.raceControl.finished"
                    : "beamjoy.window.main.tabs.races.raceControl.racing"
            );
        // the phase under way : ends now (a red flag), 5 more minutes (a timed one), or one more lap
        // or run (one on laps)
        this.staffPhase = (event, action) => {
            event.stopPropagation();
            if (action === "endPhase") {
                beamjoyConfirm.ask(translate("beamjoy.window.main.tabs.races.raceControl.confirmEndPhase"),
                    () => beamjoyStore.send("BJRaceStaffPhase", [action]));
            } else beamjoyStore.send("BJRaceStaffPhase", [action]);
        };
        this.staffAction = (event, r, action, seconds) => {
            event.stopPropagation();
            beamjoyStore.send("BJRaceStaffAction", [r.playerID, action, seconds]);
        };
        this.disqualify = (event, r) => {
            event.stopPropagation();
            beamjoyConfirm.ask(
                fillIn("beamjoy.window.main.tabs.races.raceControl.confirmDisqualify", { name: r.name }),
                () => beamjoyStore.send("BJRaceStaffAction", [r.playerID, "disqualify"])
            );
        };

        this.setReady = (event, state) => {
            event.stopPropagation();
            beamjoyStore.send("BJRaceReady", [state]);
        };
        // "manual" placement: host assigns a participant's grid slot from the player list.
        // `slot` comes from bj-select's ng-change locals (the freshly picked value), NOT read
        // back off player.gridSlot: at ng-change time the two-way binding write-back hasn't run
        // yet, so player.gridSlot still holds the OLD slot. Reading it here sent the old value,
        // which the server correctly no-op'd (target already on that slot), and the next lobby
        // status tick then visually reverted the pick: the original "can't actually set manual
        // grid slots" bug. The authoritative state (including the swapped occupant's slot) comes
        // right back via the next session update push either way.
        this.setGridSlot = (player, slot) => {
            beamjoyStore.send("BJRaceSetGridSlot", [player.playerID, slot]);
        };
        this.leaveSession = (event) => {
            event.stopPropagation();
            beamjoyStore.send("BJRaceLeave");
        };
        // "retire and spectate": a voluntary DNF, distinct from Leave. Stays a tracked
        // participant (still sees the leaderboard/HUD) and auto-focuses another still-racing
        // player's vehicle, instead of exiting the session entirely like Leave does
        this.retire = (event) => {
            event.stopPropagation();
            beamjoyStore.send("BJRaceRetire");
        };
        this.cancelSession = (event) => {
            event.stopPropagation();
            beamjoyStore.send("BJRaceCancel");
        };
    },
});
