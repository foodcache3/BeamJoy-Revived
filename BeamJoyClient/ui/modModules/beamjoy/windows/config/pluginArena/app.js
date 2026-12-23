// Config > Arenas > Plugins : arenas for the game modes server plugins add (ui/pluginArenaEditor.lua).
// Same layout as the infected arena editor : a mode picker on top, then the arena picker, then
// Settings (the round's settings and the plugin's options) and one section of points per place
// list the plugin declared.
angular.module("beamjoy").component("bjConfigPluginArena", {
    templateUrl: "/ui/modModules/beamjoy/windows/config/pluginArena/app.html",
    controller: function ($rootScope, $scope, $timeout, $filter, beamjoyStore, beamjoyNavGuard, beamjoyConfirm, beamjoyPluginUi, beamjoyPropEditor) {
        const translate = $filter("translate");
        const asList = beamjoyPluginUi.asList;
        const on = (event, fn) => $scope.$on("$destroy", $rootScope.$on(event, fn));

        this.meta = { types: [], arenas: [], blank: true };
        this.typeOptions = [];
        this.arenaOptions = [];
        this.pickedType = null;
        this.pickedId = null;
        this.name = "";
        this.enabled = false;
        this.passive = false;
        this.alwaysOn = () => !!this.meta.type && (this.meta.type.passive === "only" || (this.meta.type.passive === true && this.passive));
        // the arena's props : the props editor's list and toolbar (cmps/propEditor), for the tab's count
        this.props = beamjoyPropEditor;
        this.settings = {};
        this.holder = { plugins: {} };
        this.sections = [];
        this.pointLists = [];
        this.activeSection = "settings";

        this.pickType = (value) => {
            this.pickedType = this.meta.typeKey ?? null;
            if (value === this.meta.typeKey) return;
            beamjoyNavGuard.check(() => beamjoyStore.send("BJEditorPluginArenaPickType", [value]));
        };
        this.pickArena = (value) => {
            this.pickedId = this.meta.arenaId ?? null;
            if (value === this.meta.arenaId) return;
            beamjoyNavGuard.check(() => beamjoyStore.send("BJEditorPluginArenaPick", [value]));
        };
        this.newArena = (event) => {
            event.stopPropagation();
            beamjoyNavGuard.check(() => beamjoyStore.send("BJEditorPluginArenaNew"));
        };
        this.deleteArena = (event) => {
            event.stopPropagation();
            const message = translate("beamjoy.window.config.tabs.pluginArena.confirmDelete").replace("{name}", this.name || "?");
            beamjoyConfirm.ask(message, () => beamjoyStore.send("BJEditorPluginArenaRemove"));
        };
        this.save = (event) => {
            event.stopPropagation();
            beamjoyStore.send("BJEditorPluginArenaSave");
        };
        this.changeSection = (event, section) => {
            event.stopPropagation();
            this.activeSection = section;
            // the Props section's snapping button : the list editor's state, told again
            if (section === "$props") beamjoyStore.send(this.pointListEvents.requestState);
        };
        this.SECTIONS = () => ["settings", ...this.pointLists.map((l) => l.key), "$props"]; // "$" : never a plugin's own list
        this.sectionLabel = (section) => {
            if (section === "settings") return translate("beamjoy.window.config.tabs.pluginArena.settings");
            if (section === "$props") {
                return `${translate("beamjoy.window.config.tabs.infectedArena.sections.props")} (${this.props.props.length})`;
            }
            const l = this.pointLists.find((x) => x.key === section);
            return l ? `${l.labelKey} (${l.count || 0})` : section;
        };
        // one list per section : the shared point list editor draws the ones it's given (kept, not
        // built per digest : a fresh array to a one-way binding never settles)
        this.listsByKey = {};

        this.pointListEvents = {
            listsUpdate: "BJEditorPluginArenaListsUpdate",
            activeUpdate: "BJEditorPluginArenaActiveUpdate",
            select: "BJEditorPluginArenaSelect",
            create: "BJEditorPluginArenaCreate",
            delete: "BJEditorPluginArenaDelete",
            setToVehicle: "BJEditorPluginArenaSetToVehicle",
            teleportTo: "BJEditorPluginArenaTeleportTo",
            setRadius: "BJEditorPluginArenaSetRadius",
            snapToGround: "BJEditorPluginArenaSnapToGround",
            snapMethod: "BJEditorPluginArenaSnapMethod",
            setSnapToGround: "BJEditorPluginArenaSetSnapToGround",
            setSnapMethod: "BJEditorPluginArenaSetSnapMethod",
            requestState: "BJEditorPluginArenaRequestState",
        };
        // the points' counts on the section tabs
        on("BJEditorPluginArenaListsUpdate", (_, lists) => {
            this.pointLists.forEach((l) => (l.count = asList((lists || {})[l.key]).length));
        });

        let previous = null;
        let typeKeyShown = null;
        on("BJEditorPluginArenaMetaUpdate", (_, meta) => {
            meta = meta || {};
            meta.types = asList(meta.types);
            meta.arenas = asList(meta.arenas);
            this.meta = meta;
            this.typeOptions = meta.types.map((t) => ({ value: t.key, label: `${t.name} (${t.plugin})` }));
            this.pickedType = meta.typeKey ?? null;
            this.pickedId = meta.arenaId ?? null;
            this.arenaOptions = meta.arenas.map((a) => ({
                value: a.id,
                label: a.enabled ? a.name : `${a.name} (${translate("beamjoy.window.config.tabs.pluginArena.disabled")})`,
            }));
            const t = meta.type;
            if (t && t.key !== typeKeyShown) {
                typeKeyShown = t.key;
                this.activeSection = "settings";
                this.pointLists = asList(t.places).map((p) => ({
                    key: p.id,
                    labelKey: p.label || p.id,
                    min: p.min,
                    max: p.max,
                    hasRadius: p.kind === "spots",
                    count: 0,
                }));
                this.listsByKey = {};
                this.pointLists.forEach((l) => (this.listsByKey[l.key] = [l]));
                this.sections = asList(t.options).length
                    ? [{
                        id: `arena-${t.key}`, key: `${t.plugin}/arena-${t.key}`, plugin: t.plugin, title: t.name,
                        options: asList(t.options).map((o) => {
                            const opt = Object.assign({}, o);
                            if (opt.type === "select") {
                                opt.choices = asList(opt.choices);
                                opt.seg = opt.choices.length <= 5;
                                opt.selectOptions = opt.choices.map((c) => ({ value: c.value, label: c.label }));
                            }
                            return opt;
                        }),
                    }]
                    : [];
            } else if (!t) {
                typeKeyShown = null;
                this.pointLists = [];
                this.listsByKey = {};
                this.sections = [];
            }
            this.name = meta.name || "";
            this.enabled = meta.enabled === true;
            this.passive = meta.passive === true;
            // the arena's own settings over the type's defaults, as shown
            this.settings = Object.assign({}, (t && t.defaults) || {}, meta.settings || {});
            this.holder = { plugins: t ? { [t.plugin]: Object.assign({}, meta.options || {}) } : {} };
            previous = angular.copy({ name: this.name, enabled: this.enabled, passive: this.passive, settings: this.settings, holder: this.holder });
        });

        this.dirty = false;
        on("BJEditorDirty", (_, state) => (this.dirty = state === true));

        let sendTimeout = null;
        $scope.$watch(
            () => ({ name: this.name, enabled: this.enabled, passive: this.passive, settings: this.settings, holder: this.holder }),
            (val) => {
                if (!previous || angular.equals(val, previous)) return;
                previous = angular.copy(val);
                const t = this.meta.type;
                if (sendTimeout) $timeout.cancel(sendTimeout);
                sendTimeout = $timeout(() => {
                    beamjoyStore.send("BJEditorPluginArenaSetMeta", [{
                        name: this.name,
                        enabled: this.enabled,
                        passive: this.passive,
                        settings: this.settings,
                        options: t ? (this.holder.plugins || {})[t.plugin] || {} : {},
                    }]);
                }, 150);
            },
            true
        );

        this.$onInit = () => {
            beamjoyStore.send("BJEditorPluginArenaOpen", [beamjoyStore.arenasPluginType || null]);
            beamjoyStore.arenasPluginType = null;
        };
        const dirtyCheck = () => this.dirty;
        beamjoyNavGuard.set(dirtyCheck, translate("beamjoy.window.config.tabs.pluginArena.confirmDiscard"));
        $scope.$on("$destroy", () => {
            beamjoyNavGuard.clear(dirtyCheck);
            if (sendTimeout) $timeout.cancel(sendTimeout);
            beamjoyStore.send("BJEditorPluginArenaClose");
        });
    },
});
