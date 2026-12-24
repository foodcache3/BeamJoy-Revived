// the owners' Plugins tab : what beamjoy.net/plugins/ lists, installed, updated and uninstalled from
// here. The UI can't reach a website, so the server fetches the list and the pictures and sends them
// (services/pluginStore.lua) ; it also checks the owner rank for every button
angular.module("beamjoy").component("bjConfigPluginStore", {
    templateUrl: "/ui/modModules/beamjoy/windows/config/pluginStore/app.html",
    controller: function ($rootScope, $scope, $filter, beamjoyStore, beamjoyConfirm) {
        const translate = $filter("translate");
        const PREFIX = "beamjoy.window.config.tabs.pluginStore.";
        // function replacers : a "$&" in a plugin's name stays as it is
        this.T = (key, vars) =>
            Object.entries(vars || {}).reduce(
                (text, [k, v]) => text.replace(`{${k}}`, () => v),
                translate(PREFIX + key)
            );
        const list = (v) => (Array.isArray(v) ? v : []); // an empty Lua table comes as {}

        this.init = false;
        this.plugins = [];
        this.thumbs = {};
        this.busy = false;
        this.refreshing = false;
        this.failed = false;
        this.task = null;
        // a button was pressed, the server hasn't answered yet
        this.waiting = false;

        $scope.$on("$destroy", $rootScope.$on("BJPluginStore", (_, data) => {
            if (!data) return;
            $scope.$applyAsync(() => {
                this.init = true;
                this.waiting = false;
                this.plugins = list(data.plugins);
                this.busy = data.busy === true;
                this.refreshing = data.refreshing === true;
                this.failed = data.failed === true;
                this.task = data.task ? { ...data.task, messages: list(data.task.messages) } : null;
            });
        }));
        $scope.$on("$destroy", $rootScope.$on("BJPluginStoreThumb", (_, thumb) => {
            if (!thumb || !/^[A-Za-z0-9+/=]+$/.test(thumb.data || "")) return;
            $scope.$applyAsync(() => {
                this.thumbs[thumb.id] = "data:image/webp;base64," + thumb.data;
            });
        }));
        this.$onInit = () => beamjoyStore.send("BJPluginStoreRequest", [false]);

        this.refresh = () => {
            if (this.locked()) return;
            this.waiting = true;
            beamjoyStore.send("BJPluginStoreRequest", [true]);
        };
        this.locked = () => this.busy || this.waiting;
        this.working = (p) => !!(this.task && this.task.running && this.task.id === p.id);
        this.messagesOf = (p) => (this.task && this.task.id === p.id ? this.task.messages : []);
        this.initials = (p) =>
            p.name.split(/[\s_-]+/).filter(Boolean).slice(0, 2).map((w) => w[0]).join("").toUpperCase();
        this.act = (action, p) => {
            if (this.locked()) return;
            beamjoyConfirm.ask(this.T(`confirm.${action}`, { name: p.name, author: p.author || "?" }), () => {
                $scope.$applyAsync(() => {
                    if (this.locked()) return;
                    this.waiting = true;
                    beamjoyStore.send("BJPluginStoreAction", [action, p.id]);
                });
            });
        };
        this.openGithub = (p) => beamjoyStore.send("BJPluginStoreGithub", [p.repo]);
    },
});
