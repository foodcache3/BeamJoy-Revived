// a plugin arena round's results (beamjoy/pluginArenaRunner.lua's pushResults), in the shared info
// panel : the plugin's order, with each player's team, status, score and label
angular.module("beamjoy").component("bjPluginArenaResults", {
    templateUrl: "/ui/modModules/beamjoy/windows/pluginArenaInfo/results/app.html",
    controller: function ($rootScope, $scope, beamjoyStore) {
        this.active = false;
        this.rows = [];
        this.winnerLine = "";
        this.teamScores = [];
        $scope.$on("$destroy", $rootScope.$on("BJPluginArenaResults", (_, data) => {
            data = data || {};
            this.active = !!data.active;
            if (!this.active) return;
            const teams = Array.isArray(data.teams) ? data.teams : [];
            const teamOf = (id) => teams.find((t) => t.id === id) || null;
            const scores = data.scores || {};
            const playerScores = scores.players || {};
            const teamScores = scores.teams || {};
            const winners = data.winners || {};
            const winTeams = Array.isArray(winners.teams) ? winners.teams : [];
            const winPlayers = (Array.isArray(winners.players) ? winners.players : []).map(String);
            this.rows = (Array.isArray(data.result) ? data.result : []).map((r, i) => {
                const team = teamOf(r.team);
                return {
                    place: r.place || i + 1,
                    name: r.name,
                    team: team ? team.label : "",
                    color: team ? team.color : null,
                    status: r.status,
                    label: r.label || "",
                    score: playerScores[String(r.playerId)] ?? playerScores[r.playerId],
                    winner: winPlayers.includes(String(r.playerId)) || (r.team && winTeams.includes(r.team)),
                };
            });
            this.hasScores = this.rows.some((r) => r.score != null);
            this.teamScores = teams.map((t) => ({ label: t.label, color: t.color, score: teamScores[t.id], winner: winTeams.includes(t.id) }));
            this.typeName = data.typeName;
            this.arenaName = data.arenaName;
            this.reason = data.reason;
        }));
        this.$onInit = () => beamjoyStore.send("BJPluginArenaResultsRequest");
    },
});
