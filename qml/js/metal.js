.pragma library
.import "api.js" as Api

// Data source for the Danish top league, Metal Ligaen (metalligaen.dk).
// The site's widgets (icestats.at) read static JSON files from
// den.hokejovyzapis.cz on S3; player statistics come from
// statistik.metalligaen.dk. Pure helpers only - no I/O. The normalize*
// functions return the same shapes as api.js (EHL).
//
// ES5 only (Qt 5.6 on Sailfish OS).

var DATA_BASE = "https://s3.dualstack.eu-west-1.amazonaws.com/den.hokejovyzapis.cz/";
var LOGO_BASE = "https://den.hokejovyzapis.cz/img/logos/";
var STATS_BASE = "https://statistik.metalligaen.dk/metal-liga-stats-theme/stats/get";
var LEAGUE_ID = 1; // Metal Ligaen (2 = pre-season, 3 = test games)

// ---------------------------------------------------------------------------
// URLs
// ---------------------------------------------------------------------------

// Regular season and playoffs of a season (named by its first year).
function matchesUrl(year) {
    return DATA_BASE + "league-matches/" + year + "/" + LEAGUE_ID + ".json";
}

function tableUrl(year) {
    return DATA_BASE + "table/" + year + "/" + LEAGUE_ID + ".json";
}

function matchUrl(matchId) {
    return DATA_BASE + "widget/esports/match/" + matchId + ".json";
}

function logoUrl(teamId) {
    return LOGO_BASE + teamId + ".png";
}

// The statistics site answers only requests with an Accept header (the
// store sends "application/json"). endgame=1 would be the playoffs.
function playersUrl() {
    return STATS_BASE + "?goalies=0&endgame=0&sorter=points&page=1&size=1000";
}

function goaliesUrl() {
    return STATS_BASE + "?goalies=1&endgame=0&sorter=points&page=1&size=200";
}

// ---------------------------------------------------------------------------
// Season
// ---------------------------------------------------------------------------

// The season starts in August/September; 2026/27 = 2026.
function seasonFor(now) {
    return now.getMonth() >= 7 ? now.getFullYear() : now.getFullYear() - 1;
}

function seasonLabel(year) {
    return year + "/" + String(year + 1).substring(2);
}

// "2026-11-29 14:30:00" (Danish local time = the phone's time in Norway,
// Sweden and Denmark) -> Date
function parseLocal(s) {
    var m = /^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})/.exec(String(s || ""));
    return m ? new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5]) : null;
}

// ---------------------------------------------------------------------------
// Teams
// ---------------------------------------------------------------------------

function trim(s) {
    return String(s || "").replace(/^\s+|\s+$/g, "");
}

// "Rødovre Mighty Bulls" -> "Rødovre"; "Sønderjyske Ishockey" -> "Sønderjyske"
function shortName(name) {
    var n = trim(name).replace(/\s+Ishockey$/i, "");
    var words = n.split(/\s+/);
    return words.length > 1 ? words[0] : n;
}

// Key that matches a team between the data files and the statistics site
// ("Rødovre Mighty Bulls" / "Rodovre", "Herning (HER)"): first word,
// lower case, Danish letters folded to ASCII.
function teamKey(name) {
    var w = trim(name).split(/[\s(]+/)[0].toLowerCase();
    return w.replace(/ø/g, "o").replace(/æ/g, "ae").replace(/å/g, "a")
            .replace(/[^a-z]/g, "");
}

// table + matches -> { teamId: { teamId, name, shortName, abbr, logo, key } }
function teamMap(table, matches) {
    var map = {};
    function add(id, name, abbr) {
        if (id === undefined || id === null || map[id]) {
            return;
        }
        map[id] = {
            teamId: id,
            name: trim(name),
            shortName: shortName(name),
            abbr: trim(abbr) || shortName(name).substring(0, 3).toUpperCase(),
            logo: logoUrl(id),
            key: teamKey(name)
        };
    }
    var groups = table || [];
    for (var g = 0; g < groups.length; g++) {
        var clubs = groups[g].clubs || [];
        for (var i = 0; i < clubs.length; i++) {
            add(clubs[i].id, clubs[i].name, clubs[i].shortcut);
        }
    }
    var list = (matches && matches.matches) || [];
    for (var j = 0; j < list.length; j++) {
        if (list[j].home) {
            add(list[j].home.id, list[j].home.name, list[j].home.shortcut);
        }
        if (list[j].guest) {
            add(list[j].guest.id, list[j].guest.name, list[j].guest.shortcut);
        }
    }
    return map;
}

function logoMap(teams) {
    var out = {};
    for (var id in teams) {
        if (teams.hasOwnProperty(id)) {
            out[id] = teams[id].logo;
        }
    }
    return out;
}

// ---------------------------------------------------------------------------
// Standings
// ---------------------------------------------------------------------------

// 3 points for a regulation win, 2 for an overtime/shootout win, 1 for an
// overtime/shootout loss. "wins" counts regulation wins only (Herning
// 2026/27: 18 + 2 OT wins + 2 OT losses + 1 loss = 23 games, 60 points).
function normalizeStandings(table, teams) {
    var clubs = (table && table.length) ? (table[0].clubs || []) : [];
    var out = [];
    for (var i = 0; i < clubs.length; i++) {
        var c = clubs[i];
        var t = teams[c.id] || {};
        var otWins = c.winsOt || 0;
        var gf = c.score1 || 0;
        var ga = c.score2 || 0;
        out.push({
            position: c.position || i + 1,
            teamId: c.id,
            name: t.shortName || shortName(c.name),
            abbr: t.abbr || c.shortcut || "",
            played: c.games || 0,
            wins: c.wins || 0,
            otWins: otWins,
            otLosses: c.lostsOt || 0,
            losses: c.losts || 0,
            goalsFor: gf,
            goalsAgainst: ga,
            diff: gf - ga,
            points: c.points || 0,
            pim: 0
        });
    }
    out.sort(function (a, b) { return a.position - b.position; });
    return out;
}

// ---------------------------------------------------------------------------
// Matches
// ---------------------------------------------------------------------------

function stateOf(status) {
    if (status === "AFTER_MATCH") {
        return "finished";
    }
    if (status === "LIVE") {
        return "live";
    }
    return "scheduled";
}

function extraOf(results) {
    if (results && results.shooting) {
        return "SO";
    }
    return results && results.extra_time ? "OT" : "";
}

function toHHMM(minutes) {
    var m = Math.min(minutes, 23 * 60 + 59);
    return Math.floor(m / 60) * 100 + m % 60;
}

function normalizeMatch(m, teams) {
    var home = m.home || {};
    var away = m.guest || {};
    var ht = teams[home.id] || {};
    var at = teams[away.id] || {};
    var d = parseLocal(m.start_date);
    var startMin = d ? d.getHours() * 60 + d.getMinutes() : 0;
    var state = stateOf(m.status);
    var score = (m.results && m.results.score && m.results.score.final) || null;
    var hasScore = state !== "scheduled" && !!score;
    return {
        matchId: m.id,
        round: "",
        phase: /playoff/i.test(m.league_part_name || "") ? "playoffs" : "regularSeason",
        day: d ? Api.dayKey(d) : "",
        time: d ? Api.pad2(d.getHours()) + ":" + Api.pad2(d.getMinutes()) : "",
        start: toHHMM(startMin),
        end: toHHMM(startMin + 150),
        homeId: home.id,
        awayId: away.id,
        home: ht.shortName || shortName(home.name),
        away: at.shortName || shortName(away.name),
        homeAbbr: ht.abbr || home.shortcut || "",
        awayAbbr: at.abbr || away.shortcut || "",
        homeGoals: hasScore ? (score.score_home || 0) : (state === "live" ? 0 : null),
        awayGoals: hasScore ? (score.score_guest || 0) : (state === "live" ? 0 : null),
        state: state,
        extra: state === "finished" ? extraOf(m.results) : "",
        livePeriod: state === "live" ? periodFromTimeName(m.actual_time_name) : 0,
        arena: trim(m.arena),
        spectators: 0
    };
}

function normalizeMatches(data, teams) {
    var list = (data && data.matches) || [];
    var out = [];
    for (var i = 0; i < list.length; i++) {
        var m = list[i];
        if (!m || !m.id || !m.home || !m.guest || !m.home.id || !m.guest.id) {
            continue;
        }
        out.push(normalizeMatch(m, teams));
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
// Match detail (widget/esports/match/<id>.json)
// ---------------------------------------------------------------------------

function playerName(p) {
    if (!p) {
        return "";
    }
    return trim(trim(p.playerFirstname) + " " + trim(p.playerLastname));
}

function periodName(period, label) {
    if (period <= 3) {
        return label("periodN", period);
    }
    return period === 4 ? label("overtime") : label("shootout");
}

function clock(seconds) {
    var s = Math.max(0, seconds || 0);
    return Api.pad2(Math.floor(s / 60)) + ":" + Api.pad2(s % 60);
}

// time within the period (gameTime counts from the start of the game)
function periodClock(gameTime, period) {
    if (period >= 5) {
        return "";
    }
    return clock((gameTime || 0) - (period - 1) * 1200);
}

// "1:1" -> "1-1"
function scoreText(s) {
    return String(s || "").replace(":", "-");
}

// -> { goals, penalties, periods, update }
// match: { homeId, awayId, homeAbbr, awayAbbr }
function normalizeDetail(data, match, label) {
    var d = (data && data.data) || {};
    var gd = d.gameData || {};
    var sides = [
        { goals: d.homeGoals || [], pens: d.homePenalties || [], home: true },
        { goals: d.awayGoals || [], pens: d.awayPenalties || [], home: false }
    ];
    var ev = [];
    var pv = [];
    for (var s = 0; s < 2; s++) {
        for (var i = 0; i < sides[s].goals.length; i++) {
            ev.push({ e: sides[s].goals[i], home: sides[s].home });
        }
        for (var j = 0; j < sides[s].pens.length; j++) {
            pv.push({ e: sides[s].pens[j], home: sides[s].home });
        }
    }
    function byTime(a, b) {
        return (a.e.gameTime || 0) - (b.e.gameTime || 0);
    }
    ev.sort(byTime);
    pv.sort(byTime);

    var goals = [];
    for (var k = 0; k < ev.length; k++) {
        var g = ev[k].e;
        var home = ev[k].home;
        var assists = [];
        if (g.assistBy) {
            assists.push(playerName(g.assistBy));
        }
        if (g.assist2By) {
            assists.push(playerName(g.assist2By));
        }
        var strength = String(g.gameStrength || "");
        var type = "";
        if (strength.indexOf("PP") === 0) {
            type = label("ppGoal");
        } else if (strength.indexOf("SH") === 0) {
            type = label("shGoal");
        }
        var period = g.gameTimePeriod || 1;
        goals.push({
            periodNo: period,
            period: periodName(period, label),
            time: periodClock(g.gameTime, period),
            home: home,
            teamId: home ? match.homeId : match.awayId,
            team: home ? match.homeAbbr : match.awayAbbr,
            scorer: playerName(g.scoredBy),
            shirtNo: String((g.scoredBy && g.scoredBy.playerJerseyNr) || ""),
            assists: assists,
            type: type,
            emptyNet: !!g.isEmptyNet,
            penaltyShot: !!g.isPenaltyShot,
            gwg: !!g.isGameWinningGoal,
            score: scoreText(g.newScore)
        });
    }

    var penalties = [];
    for (var n = 0; n < pv.length; n++) {
        var p = pv[n].e;
        var pperiod = p.startTimePeriod || p.gameTimePeriod || 1;
        var who = p.offender || p.servedBy;
        penalties.push({
            period: periodName(pperiod, label),
            time: periodClock(p.startTime !== undefined ? p.startTime : p.gameTime, pperiod),
            teamId: pv[n].home ? match.homeId : match.awayId,
            team: pv[n].home ? match.homeAbbr : match.awayAbbr,
            player: who ? playerName(who) : "",
            shirtNo: String((who && who.playerJerseyNr) || ""),
            severity: label("minutes", Math.round((p.penaltyLength || 0) / 60)),
            infraction: p.offence || ""
        });
    }

    // periodStats: "1", "2", "3", "OT", "SO" - extra periods only if played
    // shootout: the data source lists only the deciding shot (as a goal in
    // period 5); the other attempts are not published
    var shootout = [];
    for (var z = 0; z < goals.length; z++) {
        if (goals[z].periodNo >= 5) {
            shootout.push({
                round: 0,
                home: goals[z].home,
                teamId: goals[z].teamId,
                team: goals[z].team,
                player: goals[z].scorer,
                shirtNo: goals[z].shirtNo,
                scored: true,
                winner: true
            });
        }
    }
    goals = goals.filter(function (x) { return x.periodNo < 5; });
    Api.shootoutRounds(shootout);
    for (var y = 0; y < shootout.length; y++) {
        shootout[y].round = 0;            // round unknown
    }

    var periods = [];
    var ps = gd.periodStats || [];
    for (var q = 0; q < ps.length; q++) {
        var name = String(ps[q].period);
        var idx = name === "OT" ? 4 : (name === "SO" ? 5 : parseInt(name, 10));
        if (isNaN(idx)) {
            continue;
        }
        // isOvertime / isShootOut are not always set: overtime was also
        // played when the game went to a shootout
        if (idx === 4 && !gd.isOvertime && !gd.isShootOut && shootout.length === 0 &&
                !ps[q].homeScore && !ps[q].awayScore) {
            continue;
        }
        if (idx >= 5) {
            continue;                     // the shootout has its own section
        }
        periods.push({ period: periodName(idx, label), home: ps[q].homeScore || 0, away: ps[q].awayScore || 0 });
    }

    return {
        goals: goals,
        penalties: penalties,
        periods: periods,
        shootout: shootout,
        phase: match.state === "live" ? (gd.liveTimePeriod || 0) : 0,
        spectators: gd.attendance || 0
    };
}

// "3rd period", "overtime", "shootout" (match list, live) -> 1..5, 0 unknown
function periodFromTimeName(name) {
    var s = String(name || "").toLowerCase();
    if (s.indexOf("shoot") !== -1) {
        return 5;
    }
    if (s.indexOf("overtime") !== -1) {
        return 4;
    }
    var m = /(\d)/.exec(s);
    return m && s.indexOf("period") !== -1 ? parseInt(m[1], 10) : 0;
}

// ---------------------------------------------------------------------------
// Statistics (statistik.metalligaen.dk)
// ---------------------------------------------------------------------------

function teamByKey(teams) {
    var out = {};
    for (var id in teams) {
        if (teams.hasOwnProperty(id)) {
            out[teams[id].key] = teams[id];
        }
    }
    return out;
}

function rowsOf(data) {
    return (data && data.data) || [];
}

function normalizePlayers(data, teams) {
    var byKey = teamByKey(teams);
    var rows = rowsOf(data);
    var out = [];
    for (var i = 0; i < rows.length; i++) {
        var r = rows[i];
        if (!r.games_played) {
            continue;
        }
        var t = byKey[teamKey(r.team || r.short_team)] || {};
        out.push({
            personId: r.metal_liga_stats_theme_player_id || r.global_id,
            name: trim(r.name),
            teamId: t.teamId,
            team: t.abbr || trim(String(r.short_team || "").replace(/\s*\(.*\)$/, "")),
            position: r.pos || "",
            games: r.games_played || 0,
            goals: r.goals || 0,
            assists: r.assists || 0,
            points: r.points || 0,
            pim: r.penalty_minutes || 0,
            plusMinus: r.plus_minus || 0,
            ppGoals: r.power_play || 0,
            gwg: 0,
            shots: r.shots || 0
        });
    }
    return out;
}

function normalizeGoalies(data, teams) {
    var byKey = teamByKey(teams);
    var rows = rowsOf(data);
    var out = [];
    for (var i = 0; i < rows.length; i++) {
        var r = rows[i];
        if (!r.games_played) {
            continue;
        }
        var t = byKey[teamKey(r.team || r.short_team)] || {};
        out.push({
            personId: r.metal_liga_stats_theme_player_id || r.global_id,
            name: trim(r.name),
            teamId: t.teamId,
            team: t.abbr || trim(String(r.short_team || "").replace(/\s*\(.*\)$/, "")),
            games: r.games_played || 0,
            wins: 0,
            losses: 0,
            shutouts: 0,
            gaa: r.gaa || 0,
            saves: r.saved_balls || 0,
            svPct: (r.save_procent || 0) / 100
        });
    }
    return out;
}

// ---------------------------------------------------------------------------
// Match statistics
// ---------------------------------------------------------------------------

// match detail (homeTeamStats / awayTeamStats) -> Api match statistics.
// Shots and faceoffs are not recorded (always 0); penalty kill is derived
// from the other team's power play, as penaltykillSuccesses is unreliable.
function matchStats(data) {
    var out = { home: Api.statSide(), away: Api.statSide() };
    var d = (data && data.data) || {};
    var h = d.homeTeamStats;
    var a = d.awayTeamStats;
    if (!h || !a) {
        return out;
    }
    var pairs = [[out.home, h, a], [out.away, a, h]];
    for (var k = 0; k < 2; k++) {
        var side = pairs[k][0];
        var t = pairs[k][1];
        var o = pairs[k][2];
        if (t.shotsOnGoal > 0 || o.shotsOnGoal > 0) {
            side.shots = t.shotsOnGoal || 0;
        }
        if (t.faceoffsTotal > 0) {
            side.faceoffsWon = t.faceoffsWon || 0;
            side.faceoffs = t.faceoffsTotal;
        }
        side.ppGoals = t.powerplayGoals || 0;
        side.ppOpportunities = t.powerplayOpportunities || 0;
        side.pkGoalsAgainst = o.powerplayGoals || 0;
        side.pkSituations = o.powerplayOpportunities || 0;
    }
    return out;
}
