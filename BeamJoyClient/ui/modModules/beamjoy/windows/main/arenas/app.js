// Main window > Activities > Arenas : game modes server plugins add (beamjoy/pluginArena.lua,
// beamjoy/pluginArenaRunner.lua). Pick a mode and an arena, start a round, join one, and the lobby
// with its teams. The plugin's own options are drawn by cmps/pluginOptions.
angular.module("beamjoy").component("bjMainArenas", {
    templateUrl: "/ui/modModules/beamjoy/windows/main/arenas/app.html",
    controller: function ($rootScope, $scope, $timeout, $filter, beamjoyStore, beamjoyInfoPanel, beamjoyPluginUi) {
        const translate = $filter("translate");
        const asList = beamjoyPluginUi.asList;
        const on = (event, fn) => $scope.$on("$destroy", $rootScope.$on(event, fn));

        this.canEditArena = () => beamjoyStore.permissions.hasAllPermissions(undefined, "EditInfectedArenas");
        this.openArenaEditor = (event, type) => {
            event.stopPropagation();
            beamjoyStore.arenasPluginType = type ? type.key : null;
            beamjoyStore.send("BJRequestOpenWindow", ["config"]);
            $rootScope.$broadcast("BJOpenTab", "pluginArena");
        };

        // TYPES AND ARENAS ---------------------------------------------------------------------
        this.types = [];
        // a type's options as a pluginOptions section, the locked ones left out
        const sectionOf = (t) => {
            const locked = t.lockedOptions === true ? null : asList(t.lockedOptions);
            const options = asList(t.options)
                .filter((o) => locked && !locked.includes(o.id))
                .map((o) => {
                    const opt = Object.assign({}, o);
                    if (opt.type === "select") {
                        opt.choices = asList(opt.choices);
                        opt.seg = opt.choices.length <= 5;
                        opt.selectOptions = opt.choices.map((c) => ({ value: c.value, label: c.label }));
                    }
                    return opt;
                });
            return options.length ? [{ id: `arena-${t.key}`, key: `${t.plugin}/arena-${t.key}`, plugin: t.plugin, title: t.name, options }] : [];
        };
        on("BJPluginArenaInfo", (_, info) => {
            this.types = asList(info && info.types).map((t) => {
                const arenas = asList(t.arenas);
                const playable = arenas.filter((a) => a.enabled);
                return Object.assign({}, t, {
                    teams: asList(t.teams),
                    arenas,
                    playable,
                    alwaysOn: arenas.filter((a) => a.passive).map((a) => a.name).join(", "),
                    arenaOptions: playable.map((a) => ({ value: a.id, label: `${a.name} (${a.places})` })),
                    sections: sectionOf(t),
                });
            });
            this.typeOptions = this.types.map((t) => ({ value: t.key, label: t.name }));
            if (this.startOptions) {
                const t = this.typeOf(this.startOptions.key);
                if (!t || !t.playable.some((a) => a.id === this.startOptions.arenaId)) this.cancelStart();
            }
            rebuildOpenSessions();
            buildOptionRows();
        });
        this.typeOf = (key) => this.types.find((t) => t.key === key) || null;
        this.typeOptions = [];

        this.sessions = [];
        this.openSessions = [];
        const rebuildOpenSessions = () => {
            this.openSessions = this.sessions.filter((s) => {
                const t = this.typeOf(s.key);
                return t && t.playable.some((a) => a.id === s.arenaId);
            });
        };
        on("BJPluginArenaOpenSessions", (_, list) => {
            this.sessions = asList(list);
            rebuildOpenSessions();
        });

        // THE ROUND YOU'RE IN -------------------------------------------------------------------
        this.status = null;
        this.columns = [];
        this.allReady = false;
        on("BJPluginArenaSessionStatus", (_, status) => {
            this.status = status || null;
            const s = this.status;
            const participants = s ? asList(s.participants) : [];
            this.allReady = participants.length > 0 && participants.every((p) => p.ready);
            // a column per team, then whoever has none yet ; a single column without teams
            const teams = s ? asList(s.teams) : [];
            if (teams.length) {
                this.columns = teams.map((t) => ({
                    id: t.id, label: t.label, color: t.color,
                    players: participants.filter((p) => p.team === t.id),
                }));
                const none = participants.filter((p) => !p.team);
                if (none.length) this.columns.push({ id: null, label: translate("beamjoy.window.main.tabs.arenas.noTeam"), players: none });
            } else {
                this.columns = [{ id: null, label: "", players: participants }];
            }
            if (!s) this.showSettings = false;
            buildOptionRows();
        });
        this.isLeader = (p) => !!this.status && String(p.playerID) === String(this.status.starterID);
        this.canPickTeam = () => !!this.status && this.status.state === "LOBBY" && this.status.teamPick && asList(this.status.teams).length > 0;
        this.pickTeam = (event, team) => {
            event.stopPropagation();
            beamjoyStore.send("BJPluginArenaPickTeam", [team]);
        };
        const formatSeconds = (sec) => {
            sec = Math.max(0, Math.round(Number(sec) || 0));
            const m = Math.floor(sec / 60);
            const r = sec % 60;
            return `${m}:${r < 10 ? "0" : ""}${r}`;
        };
        let timerCache = null;
        const timer = (label, value) => {
            if (!timerCache || timerCache.label !== label || timerCache.value !== value) timerCache = { label, value };
            return timerCache;
        };
        this.countdownSeconds = null;
        on("BJPluginArenaCountdown", (_, data) => {
            this.countdownSeconds = data && data.active && !data.finished ? data.seconds : null;
        });
        this.lobbyTimer = () => {
            const s = this.status;
            if (!s) return null;
            if (s.state === "COUNTDOWN" && this.countdownSeconds !== null) {
                return timer("beamjoy.window.main.tabs.races.startingIn", `${this.countdownSeconds}`);
            }
            if (s.state === "LOBBY" && this.allReady && s.gridReadySecondsLeft != null) {
                return timer("beamjoy.window.main.tabs.races.startingIn", formatSeconds(s.gridReadySecondsLeft));
            }
            if (s.state === "LOBBY" && s.gridTimeoutSecondsLeft != null) {
                return timer("beamjoy.window.main.tabs.races.lobbyClosesIn", formatSeconds(s.gridTimeoutSecondsLeft));
            }
            return null;
        };
        this.lobbyLine = () => {
            const s = this.status;
            if (!s) return "";
            const leader = asList(s.participants).find((p) => String(p.playerID) === String(s.starterID));
            return translate(s.isStarter ? "beamjoy.window.main.tabs.arenas.yourLobby" : "beamjoy.window.main.tabs.arenas.theirLobby")
                .replace("{name}", leader ? leader.displayName || leader.playerName : "?")
                .replace("{count}", s.participantCount || 0)
                .replace("{max}", s.maxParticipants || 0);
        };
        this.showSettings = false;
        this.toggleSettings = (event) => {
            event.stopPropagation();
            this.showSettings = !this.showSettings;
        };
        // the round's option values as lines, kept (built once per push, not per digest)
        this.optionRows = [];
        const buildOptionRows = () => (this.optionRows = optionLines());
        const optionLines = () => {
            const s = this.status;
            const t = s && this.typeOf(s.key);
            if (!t) return [];
            const values = s.options || {};
            return asList(t.options).filter((o) => values[o.id] !== undefined && o.type !== "button").map((o) => {
                let v = values[o.id];
                if (o.type === "toggle") v = v ? "✓" : "✗";
                else if (o.type === "select") {
                    const c = asList(o.choices).find((x) => x.value === v);
                    v = c ? c.label : v;
                } else if (o.type === "number" && o.unit) v = `${v} ${o.unit}`;
                return { label: o.label, value: v };
            });
        };

        // RESULTS -------------------------------------------------------------------------------
        this.openResultsPanel = () => {
            beamjoyInfoPanel.open(translate("beamjoy.window.main.tabs.arenas.title"), [
                {
                    id: "results",
                    title: "beamjoy.window.main.tabs.arenas.results.title",
                    template: "<bj-plugin-arena-results></bj-plugin-arena-results>",
                },
            ], "results");
        };
        this.openResults = (event) => {
            event.stopPropagation();
            this.openResultsPanel();
        };
        on("BJPluginArenaResultsAutoOpen", () => $timeout(() => this.openResultsPanel(), 3000));

        // STARTING ------------------------------------------------------------------------------
        this.startOptions = null;
        this.optionsFor = (t, arena) => {
            const st = Object.assign({}, t.defaults || {}, (arena && arena.settings) || {});
            return {
                key: t.key,
                arenaId: arena ? arena.id : null,
                plugins: { [t.plugin]: Object.assign({}, (arena && arena.options) || {}) },
                roundDuration: st.roundDuration ?? 10,
                disableResets: st.disableResets === true,
                teamColors: st.teamColors !== false,
            };
        };
        this.openStart = (event, t) => {
            event.stopPropagation();
            if (!t.playable.length) return;
            this.startOptions = this.optionsFor(t, t.playable[0]);
        };
        this.startType = () => (this.startOptions ? this.typeOf(this.startOptions.key) : null);
        this.pickArena = (value) => {
            const t = this.startType();
            const arena = t && t.playable.find((a) => a.id === value);
            if (arena) this.startOptions = this.optionsFor(t, arena);
        };
        this.cancelStart = (event) => {
            if (event) event.stopPropagation();
            this.startOptions = null;
        };
        this.confirmStart = (event) => {
            event.stopPropagation();
            const o = this.startOptions;
            const t = this.startType();
            if (!o || !t) return;
            beamjoyStore.send("BJPluginArenaStart", [{
                key: o.key,
                arenaId: o.arenaId,
                options: (o.plugins || {})[t.plugin] || {},
                overrides: { roundDuration: o.roundDuration, disableResets: o.disableResets, teamColors: o.teamColors },
            }]);
            this.startOptions = null;
        };

        this.joinSession = (event, session) => {
            event.stopPropagation();
            beamjoyStore.send("BJPluginArenaJoin", [session.id]);
        };
        this.setReady = (event, state) => {
            event.stopPropagation();
            beamjoyStore.send("BJPluginArenaReady", [state]);
        };
        this.startNow = (event) => {
            event.stopPropagation();
            if (this.status && this.status.isStarter) beamjoyStore.send("BJPluginArenaStartNow");
        };
        this.leaveSession = (event) => {
            event.stopPropagation();
            beamjoyStore.send("BJPluginArenaLeave");
        };
        this.cancelSession = (event) => {
            event.stopPropagation();
            beamjoyStore.send("BJPluginArenaCancel");
        };

        this.$onInit = () => {
            beamjoyStore.send("BJPluginArenaInfoRequest");
            beamjoyStore.send("BJPluginArenaSessionStatusRequest");
            beamjoyStore.send("BJPluginArenaOpenSessionsRequest");
            beamjoyStore.send("BJPluginArenaCountdownRequest");
        };
    },
});
