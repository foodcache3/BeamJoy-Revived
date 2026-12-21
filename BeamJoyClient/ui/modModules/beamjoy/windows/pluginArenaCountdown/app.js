// the plugin arena round's countdown, GO and the end banner (beamjoy/pluginArenaRunner.lua)
angular.module("beamjoy").component("bjPluginArenaCountdown", {
    templateUrl: "/ui/modModules/beamjoy/windows/pluginArenaCountdown/app.html",
    controller: function ($rootScope, $scope, $filter, beamjoyStore) {
        const translate = $filter("translate");
        this.active = false;
        this.seconds = null;
        this.finished = false;
        this.banner = "";
        this.won = false;

        // who won, as a line : the winning teams' names, or the winning players'
        const bannerOf = (data) => {
            const w = data.winners || {};
            const teams = Array.isArray(data.teams) ? data.teams : [];
            const teamNames = (Array.isArray(w.teams) ? w.teams : [])
                .map((id) => (teams.find((t) => t.id === id) || { label: id }).label);
            if (teamNames.length) return translate("beamjoy.window.pluginArenaHud.teamWins").replace("{team}", teamNames.join(", "));
            return translate(data.won ? "beamjoy.window.pluginArenaHud.youWon" : "beamjoy.window.pluginArenaHud.roundOver");
        };
        $scope.$on("$destroy", $rootScope.$on("BJPluginArenaCountdown", (_, data) => {
            data = data || {};
            this.active = !!data.active;
            if (!this.active) {
                this.finished = false;
                return;
            }
            this.finished = !!data.finished;
            if (this.finished) {
                this.won = data.won === true;
                this.banner = bannerOf(data);
                return;
            }
            this.seconds = data.seconds;
        }));
        this.$onInit = () => beamjoyStore.send("BJPluginArenaCountdownRequest");
    },
});
