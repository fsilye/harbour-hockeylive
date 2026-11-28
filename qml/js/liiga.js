.pragma library
.import "api.js" as Api

// Data source for the Finnish top league: the public JSON API used by
// https://liiga.fi (liiga.fi/api/v2). Pure helpers only - no I/O. The
// normalize* functions return the same shapes as api.js (EHL), so all
// pages work unchanged for both leagues.
//
// ES5 only (Qt 5.6 on Sailfish OS).

var API_BASE = "https://liiga.fi/api/v2/";
var LOGO_PARAMS = "format=png&width=128";

// ---------------------------------------------------------------------------
// URLs
// ---------------------------------------------------------------------------

// tournament: "runkosarja" (regular season) | "playoffs"
function gamesUrl(season, tournament) {
    return API_BASE + "games?tournament=" + tournament + "&season=" + season;
}

function standingsUrl(season) {
    return API_BASE + "standings/?season=" + season;
}

function playersUrl(season) {
    return API_BASE + "players/stats/summed/" + season + "/" + season +
           "/runkosarja/true?dataType=basicStats";
}

function gameUrl(season, gameId) {
    return API_BASE + "games/" + season + "/" + gameId;
}

// ---------------------------------------------------------------------------
// Season
// ---------------------------------------------------------------------------

// Liiga names a season by the year it ends in: 2026/27 = 2027. The new
// season's schedule is published in summer, so switch in July.
function seasonFor(now) {
    return now.getMonth() >= 6 ? now.getFullYear() + 1 : now.getFullYear();
}

// 2027 -> "2026/27"
function seasonLabel(season) {
    return (season - 1) + "/" + String(season).substring(2);
}

// "2026-09-01T15:30:00Z" (UTC) -> Date
function parseUtc(s) {
    var m = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})/.exec(String(s || ""));
    if (!m) {
        return null;
    }
    return new Date(Date.UTC(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +m[6]));
}

// ---------------------------------------------------------------------------
// Teams and logos
// ---------------------------------------------------------------------------

// "624554857:lukko" -> "624554857"
function internalId(teamId) {
    return String(teamId || "").split(":")[0];
}

function withLogoParams(url) {
    if (!url) {
        return "";
    }
    return url + (url.indexOf("?") === -1 ? "?" : "&") + LOGO_PARAMS;
}

// standings + player stats -> { teamId: { teamId, name, shortName, abbr, logo } }
function teamMap(standings, players) {
    var map = {};
    var rows = (standings && standings.season) || [];
    for (var i = 0; i < rows.length; i++) {
        var s = rows[i];
        var logos = s.teamLogos || {};
        map[s.teamId] = {
            teamId: s.teamId,
            name: s.teamName || "",
            shortName: s.teamName || "",
            abbr: String(s.teamName || "").substring(0, 3).toUpperCase(),
            logo: withLogoParams(logos.darkBg || logos.lightBg || "")
        };
    }
    // official 3-letter codes ("KÄR", "IFK") from the player statistics
    var byInternal = {};
    for (var id in map) {
        if (map.hasOwnProperty(id)) {
            byInternal[internalId(id)] = map[id];
        }
    }
    for (var j = 0; j < (players || []).length; j++) {
        var p = players[j];
        var t = byInternal[String(p.teamId)];
        if (t && p.teamShortName) {
            t.abbr = p.teamShortName;
        }
    }
    return map;
}

// Teams that appear in games but not in the standings (e.g. before the
// standings are published).
function addTeamsFromGames(teams, games) {
    for (var i = 0; i < (games || []).length; i++) {
        var sides = [games[i].homeTeam, games[i].awayTeam];
        for (var k = 0; k < 2; k++) {
            var t = sides[k];
            if (t && t.teamId && !teams[t.teamId]) {
                var logos = t.logos || {};
                teams[t.teamId] = {
                    teamId: t.teamId,
                    name: t.teamName || "",
                    shortName: t.teamName || "",
                    abbr: String(t.teamName || "").substring(0, 3).toUpperCase(),
                    logo: withLogoParams(logos.darkBg || logos.lightBg || "")
                };
            }
        }
    }
    return teams;
}

// { teamId: logo URL }
function logoMap(teams) {
    var out = {};
    for (var id in teams) {
        if (teams.hasOwnProperty(id) && teams[id].logo) {
            out[id] = teams[id].logo;
        }
    }
    return out;
}

// ---------------------------------------------------------------------------
// Standings
// ---------------------------------------------------------------------------

// Liiga: 3 points for a win in regulation, 2 for an overtime/shootout win,
// 1 for an overtime/shootout loss - the same columns as EHL.
function normalizeStandings(data, teams) {
    var list = (data && data.season) || [];
    var out = [];
    for (var i = 0; i < list.length; i++) {
        var s = list[i];
        var t = teams[s.teamId] || {};
        var gf = s.goals || 0;
        var ga = s.goalsAgainst || 0;
        out.push({
            position: s.ranking || i + 1,
            teamId: s.teamId,
            name: t.shortName || s.teamName || "",
            abbr: t.abbr || String(s.teamName || "").substring(0, 3).toUpperCase(),
            played: s.games || 0,
            wins: s.wins || 0,
            otWins: s.overtimeWins || 0,
            otLosses: s.overtimeLosses || 0,
            losses: s.losses || 0,
            goalsFor: gf,
            goalsAgainst: ga,
            diff: gf - ga,
            points: s.points || 0,
            pim: s.penaltyMinutes || 0
        });
    }
    out.sort(function (a, b) { return a.position - b.position; });
    return out;
}

// ---------------------------------------------------------------------------
// Games
// ---------------------------------------------------------------------------

function phaseOf(serie) {
    var s = String(serie || "").toLowerCase();
    if (s === "playoffs") {
        return "playoffs";
    }
    if (s === "playout" || s === "qualifications") {
        return "qualification";
    }
    return "regularSeason";
}

function extraOf(finishedType) {
    if (finishedType === "ENDED_DURING_WINNING_SHOT_COMPETITION") {
        return "SO";
    }
    if (finishedType === "ENDED_DURING_EXTENDED_GAME_TIME") {
        return "OT";
    }
    return "";
}

function stateOf(g) {
    if (g.ended) {
        return "finished";
    }
    return g.started ? "live" : "scheduled";
}

// minutes since midnight -> HHMM number (capped at 23:59)
function toHHMM(minutes) {
    var m = Math.min(minutes, 23 * 60 + 59);
    return Math.floor(m / 60) * 100 + m % 60;
}

function normalizeGame(g, teams) {
    var home = g.homeTeam || {};
    var away = g.awayTeam || {};
    var ht = teams[home.teamId] || {};
    var at = teams[away.teamId] || {};
    var d = parseUtc(g.start);
    var startMin = d ? d.getHours() * 60 + d.getMinutes() : 0;
    var state = stateOf(g);
    var hasScore = state !== "scheduled";
    return {
        matchId: g.id,
        season: g.season,
        round: "",
        phase: phaseOf(g.serie),
        day: d ? Api.dayKey(d) : "",
        time: d ? Api.pad2(d.getHours()) + ":" + Api.pad2(d.getMinutes()) : "",
        start: toHHMM(startMin),
        // a game lasts ~2.5 h; refreshStates() adds one more hour of margin
        end: toHHMM(startMin + 150),
        homeId: home.teamId,
        awayId: away.teamId,
        home: ht.shortName || home.teamName || "",
        away: at.shortName || away.teamName || "",
        homeAbbr: ht.abbr || String(home.teamName || "").substring(0, 3).toUpperCase(),
        awayAbbr: at.abbr || String(away.teamName || "").substring(0, 3).toUpperCase(),
        homeGoals: hasScore ? (home.goals || 0) : null,
        awayGoals: hasScore ? (away.goals || 0) : null,
        state: state,
        extra: g.ended ? extraOf(g.finishedType) : "",
        arena: (g.iceRink && g.iceRink.name) || "",
        spectators: g.spectators || 0
    };
}

// lists: arrays of raw games (regular season, playoffs, ...)
function normalizeGames(lists, teams) {
    var out = [];
    for (var l = 0; l < lists.length; l++) {
        var list = lists[l] || [];
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].id) {
                out.push(normalizeGame(list[i], teams));
            }
        }
    }
    out.sort(function (a, b) {
        if (a.day !== b.day) {
            return a.day < b.day ? -1 : 1;
        }
        if (a.start !== b.start) {
            return a.start - b.start;
        }
        return a.matchId - b.matchId;
    });
    return out;
}

// ---------------------------------------------------------------------------
// Game detail
// ---------------------------------------------------------------------------

function clock(seconds) {
    var s = Math.max(0, seconds || 0);
    return Api.pad2(Math.floor(s / 60)) + ":" + Api.pad2(s % 60);
}

// Time within the period (gameTime counts from the start of the game).
function periodClock(gameTime, period) {
    if (period >= 5) {
        return "";
    }
    return clock((gameTime || 0) - (period - 1) * 1200);
}

function hasType(types, code) {
    return (types || []).indexOf(code) !== -1;
}

// Disallowed goals ("VT0") and missed penalty shots ("RL0") are listed as
// goal events but do not count.
function countsAsGoal(e) {
    var types = e.goalTypes || [];
    for (var i = 0; i < types.length; i++) {
        if (/0$/.test(types[i])) {
            return false;
        }
    }
    return true;
}

function playerIndex(data) {
    var idx = {};
    var lists = [(data && data.homeTeamPlayers) || [], (data && data.awayTeamPlayers) || []];
    for (var l = 0; l < 2; l++) {
        for (var i = 0; i < lists[l].length; i++) {
            var p = lists[l][i];
            idx[p.id] = { name: Api.fullName(p.firstName, p.lastName), jersey: p.jersey || "" };
        }
    }
    return idx;
}

// label(key, n) translates: "periodN", "overtime", "shootout", "ppGoal",
// "shGoal", "minutes".
function periodName(period, label) {
    if (period <= 3) {
        return label("periodN", period);
    }
    return period === 4 ? label("overtime") : label("shootout");
}

// /games/<season>/<id> -> { goals, penalties, periods, update }
// `update` carries the current state/score so the match list can follow a
// live game without reloading the whole season.
function normalizeDetail(data, teams, label) {
    var g = (data && data.game) || {};
    var idx = playerIndex(data);
    var sides = [
        { team: g.homeTeam || {}, home: true },
        { team: g.awayTeam || {}, home: false }
    ];

    var events = [];
    var pens = [];
    for (var s = 0; s < 2; s++) {
        var side = sides[s];
        var t = teams[side.team.teamId] || {};
        var abbr = t.abbr || String(side.team.teamName || "").substring(0, 3).toUpperCase();
        var ge = side.team.goalEvents || [];
        for (var i = 0; i < ge.length; i++) {
            if (countsAsGoal(ge[i])) {
                events.push({ e: ge[i], home: side.home, teamId: side.team.teamId, abbr: abbr });
            }
        }
        var pe = side.team.penaltyEvents || [];
        for (var j = 0; j < pe.length; j++) {
            pens.push({ e: pe[j], teamId: side.team.teamId, abbr: abbr });
        }
    }
    events.sort(function (a, b) {
        if (a.e.gameTime !== b.e.gameTime) {
            return a.e.gameTime - b.e.gameTime;
        }
        return a.e.eventId - b.e.eventId;
    });
    pens.sort(function (a, b) {
        if (a.e.gameTime !== b.e.gameTime) {
            return a.e.gameTime - b.e.gameTime;
        }
        return a.e.eventId - b.e.eventId;
    });

    var goals = [];
    var h = 0;
    var a = 0;
    for (var k = 0; k < events.length; k++) {
        var ev = events[k];
        var e = ev.e;
        if (ev.home) {
            h++;
        } else {
            a++;
        }
        var scorer = e.scorerPlayer ? Api.fullName(e.scorerPlayer.firstName, e.scorerPlayer.lastName)
                                    : (idx[e.scorerPlayerId] || {}).name || "";
        var assists = (e.assistantPlayers || []).map(function (p) {
            return Api.fullName(p.firstName, p.lastName);
        });
        var types = e.goalTypes || [];
        var type = "";
        if (hasType(types, "YV") || hasType(types, "YV2")) {
            type = label("ppGoal");
        } else if (hasType(types, "AV")) {
            type = label("shGoal");
        }
        goals.push({
            period: periodName(e.period, label),
            time: periodClock(e.gameTime, e.period),
            home: ev.home,
            teamId: ev.teamId,
            team: ev.abbr,
            scorer: scorer,
            shirtNo: String((idx[e.scorerPlayerId] || {}).jersey || ""),
            assists: assists,
            type: type,
            emptyNet: hasType(types, "TM"),
            penaltyShot: hasType(types, "RL"),
            gwg: !!e.winningGoal,
            score: h + "-" + a
        });
    }

    var penalties = [];
    for (var n = 0; n < pens.length; n++) {
        var pv = pens[n].e;
        var pl = idx[pv.playerId] || idx[pv.suffererPlayerId] || {};
        penalties.push({
            period: periodName(pv.period, label),
            time: periodClock(pv.gameTime, pv.period),
            teamId: pens[n].teamId,
            team: pens[n].abbr,
            player: pl.name || "",
            shirtNo: String(pl.jersey || ""),
            severity: label("minutes", pv.penaltyMinutes || 0),
            infraction: pv.penaltyFaultName || pv.penaltyFaultType || ""
        });
    }

    var periods = [];
    var gp = (g.periods || []).slice().sort(function (x, y) { return x.index - y.index; });
    var extra = g.ended ? extraOf(g.finishedType) : "";
    for (var q = 0; q < gp.length; q++) {
        // the API lists overtime/shootout for every game: show them only
        // when they were played
        if (g.ended && ((gp[q].index === 4 && extra === "") || (gp[q].index >= 5 && extra !== "SO"))) {
            continue;
        }
        if (!g.ended && gp[q].index > Math.max(1, g.currentPeriod || 0)) {
            continue;
        }
        if (gp[q].index >= 5) {
            continue;                     // the shootout has its own section
        }
        periods.push({
            period: periodName(gp[q].index, label),
            home: gp[q].homeTeamGoals || 0,
            away: gp[q].awayTeamGoals || 0
        });
    }

    // shootout: every attempt in shooting order
    var shootout = [];
    var ws = (g.winningShotCompetitionEvents || []).slice().sort(function (x, y) {
        return (x.shotNumber || 0) - (y.shotNumber || 0);
    });
    var homeTeamId = (g.homeTeam && g.homeTeam.teamId) || "";
    for (var w = 0; w < ws.length; w++) {
        var shot = ws[w];
        var isHome = String(shot.shootingTeamId) === String(homeTeamId);
        var shooter = idx[shot.shootingPlayerId] || {};
        var st = teams[shot.shootingTeamId] || {};
        shootout.push({
            round: 0,
            home: isHome,
            teamId: shot.shootingTeamId,
            team: st.abbr || "",
            player: shooter.name || "",
            shirtNo: String(shooter.jersey || ""),
            scored: !!shot.goalScored,
            winner: !!shot.winningGoal
        });
    }
    Api.shootoutRounds(shootout);
    if (shootout.length > 0) {
        // the deciding shot is listed as a goal too: shown in the shootout
        goals = goals.filter(function (x) { return x.period !== periodName(5, label); });
    }

    var state = stateOf(g);
    return {
        goals: goals,
        penalties: penalties,
        periods: periods,
        shootout: shootout,
        phase: state === "live" ? Math.max(g.currentPeriod || 0, shootout.length > 0 ? 5 : 0) : 0,
        update: {
            state: state,
            homeGoals: state !== "scheduled" ? ((g.homeTeam && g.homeTeam.goals) || 0) : null,
            awayGoals: state !== "scheduled" ? ((g.awayTeam && g.awayTeam.goals) || 0) : null,
            extra: g.ended ? extraOf(g.finishedType) : "",
            spectators: g.spectators || 0,
            period: state === "live" ? Math.max(g.currentPeriod || 0, shootout.length > 0 ? 5 : 0) : 0
        }
    };
}

// ---------------------------------------------------------------------------
// Statistics
// ---------------------------------------------------------------------------

function normalizePlayers(list, teams) {
    var byInternal = {};
    for (var id in teams) {
        if (teams.hasOwnProperty(id)) {
            byInternal[internalId(id)] = id;
        }
    }
    var out = [];
    for (var i = 0; i < (list || []).length; i++) {
        var p = list[i];
        if (!p.games || p.goalkeeper) {
            continue;
        }
        out.push({
            personId: p.playerId,
            name: Api.fullName(p.firstName, p.lastName),
            teamId: byInternal[String(p.teamId)] || p.teamId,
            team: p.teamShortName || "",
            position: p.role || "",
            games: p.games || 0,
            goals: p.goals || 0,
            assists: p.assists || 0,
            points: p.points || 0,
            pim: p.penaltyMinutes || 0,
            plusMinus: p.plusMinus || 0,
            ppGoals: p.powerplayGoals || 0,
            gwg: p.winningGoals || 0,
            shots: p.shots || 0
        });
    }
    return out;
}

// ---------------------------------------------------------------------------
// Match statistics
// ---------------------------------------------------------------------------

function statsUrl(season, gameId) {
    return API_BASE + "games/stats/" + season + "/" + gameId;
}

// games/stats (per period: shots, faceOffWins) + the game detail (power
// play instances and goals per team) -> Api match statistics
function matchStats(stats, detail) {
    var out = { home: Api.statSide(), away: Api.statSide() };
    var g = (detail && detail.game) || {};
    var keys = [["homeTeam", out.home, "awayTeam"], ["awayTeam", out.away, "homeTeam"]];
    var fow = {};
    for (var k = 0; k < 2; k++) {
        var periods = (stats && stats[keys[k][0]]) || [];
        var shots = 0;
        var wins = 0;
        for (var i = 0; i < periods.length; i++) {
            shots += periods[i].shots || 0;
            wins += periods[i].faceOffWins || 0;
        }
        if (periods.length > 0) {
            keys[k][1].shots = shots;
        }
        fow[keys[k][0]] = periods.length > 0 ? wins : null;
    }
    var total = (fow.homeTeam || 0) + (fow.awayTeam || 0);
    for (var j = 0; j < 2; j++) {
        var side = keys[j][1];
        var t = g[keys[j][0]] || {};
        var o = g[keys[j][2]] || {};
        if (total > 0) {
            side.faceoffsWon = fow[keys[j][0]];
            side.faceoffs = total;
        }
        if (t.powerplayInstances !== undefined) {
            side.ppGoals = t.powerplayGoals || 0;
            side.ppOpportunities = t.powerplayInstances || 0;
            side.pkGoalsAgainst = o.powerplayGoals || 0;
            side.pkSituations = t.shortHandedInstances || 0;
        }
    }
    return out;
}
