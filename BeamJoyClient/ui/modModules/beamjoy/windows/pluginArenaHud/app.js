// the plugin arena round's HUD (beamjoy/pluginArenaRunner.lua's pushHud) : clock, teams with their
// scores and players still in, your team and status, the plugin's line of text, and Unstuck
angular.module("beamjoy").component("bjPluginArenaHud", {
    templateUrl: "/ui/modModules/beamjoy/windows/pluginArenaHud/app.html",
    controller: function ($rootScope, $scope, $interval, beamjoyStore) {
        this.active = false;
        this.data = {};
        this.myTeam = null;

        $scope.$on("$destroy", $rootScope.$on("BJPluginArenaHud", (_, data) => {
            data = data || {};
            this.active = !!data.active;
            if (!this.active) {
                this.cancelUnstuckHold();
                return;
            }
            data.teams = Array.isArray(data.teams) ? data.teams : [];
            this.data = data;
            this.myTeam = data.teams.find((t) => t.id === data.team) || null;
        }));
        this.$onInit = () => beamjoyStore.send("BJPluginArenaHudRequest");

        this.formatTime = (ms) => {
            if (typeof ms !== "number" || ms < 0) return "-";
            const totalSec = Math.round(ms / 1000);
            const min = Math.floor(totalSec / 60);
            const sec = String(totalSec % 60).padStart(2, "0");
            return `${min}:${sec}`;
        };

        // hold to go back to your spawn point (same 5 s hold as infected's Unstuck)
        const HOLD_MS = 5000;
        const STEP_MS = 100;
        this.unstuckHoldMs = 0;
        this.unstuckHolding = false;
        let unstuckInterval = null;
        this.unstuckProgressPercent = () => Math.min(100, (this.unstuckHoldMs / HOLD_MS) * 100);
        this.startUnstuckHold = () => {
            if (this.unstuckHolding) return;
            this.unstuckHolding = true;
            this.unstuckHoldMs = 0;
            unstuckInterval = $interval(() => {
                this.unstuckHoldMs += STEP_MS;
                if (this.unstuckHoldMs >= HOLD_MS) {
                    this.cancelUnstuckHold();
                    beamjoyStore.send("BJPluginArenaUnstuck");
                }
            }, STEP_MS);
        };
        this.cancelUnstuckHold = () => {
            this.unstuckHolding = false;
            this.unstuckHoldMs = 0;
            if (unstuckInterval) {
                $interval.cancel(unstuckInterval);
                unstuckInterval = null;
            }
        };
        this.$onDestroy = () => this.cancelUnstuckHold();
    },
});
