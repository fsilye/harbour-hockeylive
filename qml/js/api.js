.pragma library

// Data source: the public JSON backend used by https://live.hockey.no
// ("HockeyLive", Norges Ishockeyforbund). Pure helpers only - no I/O - so
// this file can be unit tested off-device.
//
// NOTE: Qt 5.6 (Sailfish OS) only supports ES5 in QML JavaScript:
// no let/const, arrow functions, template literals or Promise.

var API_BASE = "https://sf34-terminlister-prod-app.azurewebsites.net/";
var SPORT_ID = 152;      // ice hockey
var ORG_NIF_HOCKEY = 373; // Norges Ishockeyforbund (season owner)

// ---------------------------------------------------------------------------
// URLs
// ---------------------------------------------------------------------------

function seasonsUrl(year) {
    return API_BASE + "ta/Seasons/?sportId=" + SPORT_ID + "&year=" + year;
}

function tournamentsInSeasonUrl(seasonId) {
    return API_BASE + "ta/Tournament/Season/" + seasonId;
}

function standingsUrl(tournamentId) {
    return API_BASE + "ta/TournamentStandings/?tournamentId=" + tournamentId;
}

function matchesUrl(tournamentId) {
    return API_BASE + "ta/TournamentMatches/?tournamentId=" + tournamentId;
}

function teamsUrl(tournamentId) {
    return API_BASE + "ta/TournamentTeams/?tournamentId=" + tournamentId;
}

function playersUrl(tournamentId) {
    return API_BASE + "icehockey/TournamentPlayers/" + tournamentId + "?";
}

function goaliesUrl(tournamentId) {
    return API_BASE + "icehockey/tournamentGoalieLeaders/" + tournamentId + "?";
}

function matchUrl(matchId) {
    return API_BASE + "ta/Match?matchId=" + matchId;
}

function goalsUrl(matchId) {
    return API_BASE + "icehockey/Match/Goals/" + matchId;
}

function penaltiesUrl(matchId) {
    return API_BASE + "icehockey/Match/Penalties/" + matchId;
}

function logosUrl(orgIds) {
    return API_BASE + "org/Organisation?orgIds=" + orgIds.join("&orgIds=");
}

// ---------------------------------------------------------------------------
// Date / time helpers
// ---------------------------------------------------------------------------

function pad2(n) {
    return (n < 10 ? "0" : "") + n;
}

// "2026-09-17T00:00:00" -> local Date at 00:00
function parseIsoDay(s) {
    var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(String(s || ""));
    return m ? new Date(+m[1], +m[2] - 1, +m[3]) : null;
}

// "05/01/2026 00:00:00" (MM/DD/YYYY) -> Date
function parseUsDate(s) {
    var m = /^(\d{2})\/(\d{2})\/(\d{4})/.exec(String(s || ""));
    return m ? new Date(+m[3], +m[1] - 1, +m[2]) : null;
}

function dayKey(d) {
    return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate());
}

function dayFromKey(k) {
    return parseIsoDay(k);
}

// 1830 -> "18:30"
function hhmm(t) {
    if (t === null || t === undefined || t === "") {
        return "";
    }
    var n = parseInt(t, 10);
    if (isNaN(n)) {
        return String(t);
    }
    return pad2(Math.floor(n / 100)) + ":" + pad2(n % 100);
}

// periodTime "110" -> "01:10", "1931" -> "19:31" (MMSS without separator)
function clock(t) {
    var s = String(t === null || t === undefined ? "" : t);
    if (s === "" || s.indexOf(":") !== -1) {
        return s;
    }
    while (s.length < 3) {
        s = "0" + s;
    }
    var mm = s.substring(0, s.length - 2);
    return pad2(parseInt(mm, 10) || 0) + ":" + s.substring(s.length - 2);
}

function nowHHMM(now) {
    return now.getHours() * 100 + now.getMinutes();
}

// ---------------------------------------------------------------------------
// Season / tournament selection
// ---------------------------------------------------------------------------

// Seasons owned by NIF hockey that have started, newest first.
function pickSeasons(data, now) {
    var list = (data && data.seasons) || [];
    var out = [];
    for (var i = 0; i < list.length; i++) {
        var s = list[i];
        var from = parseUsDate(s.seasonDateFrom);
        if (String(s.orgIdOwner) === String(ORG_NIF_HOCKEY) && from && from <= now) {
            out.push({ seasonId: s.seasonId, seasonName: s.seasonName, from: from.getTime() });
        }
    }
    out.sort(function (a, b) { return b.from - a.from; });
    return out;
}

// "ISHOCKEYSESONGEN 2026/2027" -> "2026/27"
function seasonLabel(name) {
    var m = /(\d{4})\s*\/\s*(\d{2,4})/.exec(String(name || ""));
    if (!m) {
        return String(name || "");
    }
    return m[1] + "/" + m[2].substring(m[2].length - 2);
}

// All published tournaments in the season whose name mentions EHL.
function ehlTournaments(data) {
    var list = (data && data.tournamentsInSeason) || [];
    var out = [];
    for (var i = 0; i < list.length; i++) {
        var t = list[i];
        if (t.areMatchesPublished === false || t.isDeleted) {
            continue;
        }
        if (/\bEHL\b/i.test(t.tournamentName || "")) {
            out.push({ tournamentId: t.tournamentId, name: String(t.tournamentName).trim() });
        }
    }
    return out;
}

// Default: the main series ("EHL"), never pre-season ("treningskamper").
function defaultTournament(list) {
    var i;
    for (i = 0; i < list.length; i++) {
        if (list[i].name.toUpperCase() === "EHL") {
            return list[i];
        }
    }
    for (i = 0; i < list.length; i++) {
        if (!/trening/i.test(list[i].name)) {
            return list[i];
        }
    }
    return list.length > 0 ? list[0] : null;
}

// ---------------------------------------------------------------------------
// Teams
// ---------------------------------------------------------------------------

// "Storhamar Elite     " -> "Storhamar"; "Stavanger Oilers" stays.
function shortTeamName(name) {
    return String(name || "")
        .replace(/\s*-\s*MEN.*$/i, "")
        .replace(/\s+Elite\s*$/i, "")
        .replace(/\s+(Ishockeyklubb|Ishockey|IHK|IK)$/i, "")
        .trim();
}

function abbreviation(name) {
    var s = shortTeamName(name).replace(/[^A-Za-zÆØÅæøå ]/g, "");
    var words = s.split(/\s+/);
    if (words.length >= 2 && words[1].length > 2) {
        return (words[0].charAt(0) + words[1].substring(0, 2)).toUpperCase();
    }
    return s.substring(0, 3).toUpperCase();
}

// TournamentTeams -> { teamId: { name, shortName, abbr } }
function teamMap(data) {
    var list = (data && data.teams) || [];
    var map = {};
    for (var i = 0; i < list.length; i++) {
        var t = list[i];
        var name = String(t.overriddenName || t.team || "").trim();
        map[t.teamId] = { teamId: t.teamId, clubOrgId: t.clubOrgId || 0, name: name,
                          shortName: shortTeamName(name), abbr: abbreviation(name) };
    }
    return map;
}

// Use the official 3-letter codes from player stats where available.
function applyAbbreviations(teams, players) {
    for (var i = 0; i < (players || []).length; i++) {
        var p = players[i];
        if (teams[p.orgId] && p.teamShortName) {
            teams[p.orgId].abbr = p.teamShortName;
        }
    }
    return teams;
}

// org/Organisation -> { orgId: "data:image/...;base64,..." }
function logoMap(data) {
    var out = {};
    var list = data || [];
    for (var i = 0; i < list.length; i++) {
        var b = list[i].orgLogoBase64 || "";
        if (b !== "") {
            out[list[i].orgId] = "data:" + imageMime(b) + ";base64," + b;
        }
    }
    return out;
}

function imageMime(b64) {
    if (b64.indexOf("iVBOR") === 0) {
        return "image/png";
    }
    if (b64.indexOf("/9j/") === 0) {
        return "image/jpeg";
    }
    if (b64.indexOf("R0lG") === 0) {
        return "image/gif";
    }
    if (b64.indexOf("PHN2") === 0 || b64.indexOf("PD94") === 0) {
        return "image/svg+xml";
    }
    return "image/png";
}

// ---------------------------------------------------------------------------
// Standings
// ---------------------------------------------------------------------------

function normalizeStandings(data, teams) {
    var list = data || [];
    var out = [];
    for (var i = 0; i < list.length; i++) {
        var s = list[i];
        var t = teams[s.orgId] || {};
        out.push({
            position: s.position || i + 1,
            teamId: s.orgId,
            name: t.shortName || shortTeamName(s.orgName),
            abbr: t.abbr || abbreviation(s.orgName),
            played: s.totalMatches || s.matches || 0,
            wins: s.victoriesFulltimeTotal || 0,
            otWins: (s.victoriesOvertimeTotal || 0) + (s.victoriesPenaltiesTotal || 0),
            otLosses: (s.lossesOvertimeTotal || 0) + (s.lossesPenaltiesTotal || 0),
            losses: s.lossesFulltimeTotal || 0,
            goalsFor: s.goalsScored || 0,
            goalsAgainst: s.goalsConceeded || 0,
            diff: s.goalDifference || 0,
            points: s.totalPoints || 0,
            pim: s.penaltyMinutes || 0
        });
    }
    out.sort(function (a, b) { return a.position - b.position; });
    return out;
}

// ---------------------------------------------------------------------------
// Matches
// ---------------------------------------------------------------------------

// Mirrors live.hockey.no: no result + today + between start and end(+1h)
// = live; no result otherwise = scheduled; result = finished.
function matchState(m, now) {
    if (m.matchResult && m.matchResult.matchEndResult) {
        return "finished";
    }
    var d = parseIsoDay(m.matchDate);
    if (d && dayKey(d) === dayKey(now) && m.matchStartTime && m.matchEndTime) {
        var t = nowHHMM(now);
        if (t >= m.matchStartTime && t <= m.matchEndTime + 100) {
            return "live";
        }
    }
    return "scheduled";
}

function normalizeMatch(m, teams, now) {
    var home = teams[m.hometeamId] || {};
    var away = teams[m.awayteamId] || {};
    var r = m.matchResult || {};
    var d = parseIsoDay(m.matchDate);
    return {
        matchId: m.matchId,
        round: m.roundName || "",
        day: d ? dayKey(d) : "",
        time: hhmm(m.matchStartTime),
        start: m.matchStartTime || 0,
        end: m.matchEndTime || 0,
        homeId: m.hometeamId,
        awayId: m.awayteamId,
        home: home.shortName || shortTeamName(m.hometeam),
        away: away.shortName || shortTeamName(m.awayteam),
        homeAbbr: home.abbr || abbreviation(m.hometeam),
        awayAbbr: away.abbr || abbreviation(m.awayteam),
        homeGoals: r.homeGoals !== undefined && r.homeGoals !== null ? r.homeGoals : null,
        awayGoals: r.awayGoals !== undefined && r.awayGoals !== null ? r.awayGoals : null,
        state: matchState(m, now),
        arena: m.activityAreaName || "",
        spectators: m.spectators || 0
    };
}

function normalizeMatches(data, teams, now) {
    var list = (data && data.matches) || [];
    var out = [];
    for (var i = 0; i < list.length; i++) {
        var m = list[i];
        if (m.statusTypeId !== null && m.statusTypeId !== undefined && (m.statusTypeId < 1 || m.statusTypeId > 5)) {
            continue; // cancelled / deleted
        }
        out.push(normalizeMatch(m, teams, now));
    }
    out.sort(function (a, b) {
        if (a.day !== b.day) {
            return a.day < b.day ? -1 : 1;
        }
        return a.start - b.start;
    });
    return out;
}

// Re-evaluate live/scheduled without refetching (time passes).
function refreshStates(matches, now) {
    var today = dayKey(now);
    var t = nowHHMM(now);
    for (var i = 0; i < matches.length; i++) {
        var m = matches[i];
        if (m.state === "finished") {
            continue;
        }
        m.state = (m.day === today && m.start && m.end && t >= m.start && t <= m.end + 100) ? "live" : "scheduled";
    }
    return matches;
}

function matchDays(matches) {
    var days = [];
    for (var i = 0; i < matches.length; i++) {
        if (days.length === 0 || days[days.length - 1] !== matches[i].day) {
            days.push(matches[i].day);
        }
    }
    return days;
}

// Today if there are matches today, otherwise the next match day, otherwise
// the last one.
function defaultDay(days, now) {
    var today = dayKey(now);
    for (var i = 0; i < days.length; i++) {
        if (days[i] >= today) {
            return days[i];
        }
    }
    return days.length > 0 ? days[days.length - 1] : today;
}

function matchesOnDay(matches, day) {
    return matches.filter(function (m) { return m.day === day; });
}

function hasActiveToday(matches, now) {
    var today = dayKey(now);
    for (var i = 0; i < matches.length; i++) {
        if (matches[i].day === today && matches[i].state !== "finished") {
            return true;
        }
    }
    return false;
}

// Live score from the goal list (the match result is only set at full time).
function scoreFromGoals(goals) {
    var h = 0;
    var a = 0;
    for (var i = 0; i < (goals || []).length; i++) {
        if (goals[i].homeOrAwayTeam === "H") {
            h++;
        } else if (goals[i].homeOrAwayTeam === "B") {
            a++;
        }
    }
    return { home: h, away: a };
}

// ---------------------------------------------------------------------------
// Match detail
// ---------------------------------------------------------------------------

function fullName(first, last) {
    return (String(first || "") + " " + String(last || "")).trim();
}

function normalizeGoals(goals) {
    var out = [];
    var h = 0;
    var a = 0;
    var list = (goals || []).slice().sort(function (x, y) {
        if (x.periodSorting !== y.periodSorting) {
            return (x.periodSorting || 0) - (y.periodSorting || 0);
        }
        return (parseInt(x.periodTime, 10) || 0) - (parseInt(y.periodTime, 10) || 0);
    });
    for (var i = 0; i < list.length; i++) {
        var g = list[i];
        var home = g.homeOrAwayTeam === "H";
        if (home) {
            h++;
        } else {
            a++;
        }
        var assists = [];
        if (g.firstAssistLastName) {
            assists.push(fullName(g.firstAssistFirstName, g.firstAssistLastName));
        }
        if (g.secondAssistLastName) {
            assists.push(fullName(g.secondAssistFirstName, g.secondAssistLastName));
        }
        out.push({
            period: g.periodName || "",
            time: clock(g.periodTime),
            home: home,
            teamId: g.orgId,
            team: g.teamShortName || "",
            scorer: fullName(g.firstName, g.lastName),
            shirtNo: g.shirtNo || "",
            assists: assists,
            type: g.goalType || "",
            emptyNet: !!g.emptyNet,
            penaltyShot: !!g.penaltyShot,
            gwg: !!g.gameWinningGoal,
            score: h + "-" + a
        });
    }
    return out;
}

function normalizePenalties(list) {
    var out = [];
    var src = (list || []).slice().sort(function (x, y) {
        if (x.periodSorting !== y.periodSorting) {
            return (x.periodSorting || 0) - (y.periodSorting || 0);
        }
        return (x.servingStartTime || 0) - (y.servingStartTime || 0);
    });
    for (var i = 0; i < src.length; i++) {
        var p = src[i];
        out.push({
            period: p.servingStartPeriodName || "",
            time: clock(p.servingStartTime),
            teamId: p.orgId,
            team: p.teamShortName || "",
            player: fullName(p.firstName, p.lastName),
            shirtNo: p.shirtNo || "",
            severity: p.severityType || "",
            infraction: p.infractionType || ""
        });
    }
    return out;
}

// Goals per period as [{ period, home, away }] in playing order.
function periodScores(goals, homeId) {
    var order = [];
    var map = {};
    for (var i = 0; i < goals.length; i++) {
        var g = goals[i];
        if (!map[g.period]) {
            map[g.period] = { period: g.period, home: 0, away: 0 };
            order.push(g.period);
        }
        if (g.home) {
            map[g.period].home++;
        } else {
            map[g.period].away++;
        }
    }
    return order.map(function (p) { return map[p]; });
}

// ---------------------------------------------------------------------------
// Statistics
// ---------------------------------------------------------------------------

function normalizePlayers(list) {
    var out = [];
    for (var i = 0; i < (list || []).length; i++) {
        var p = list[i];
        out.push({
            personId: p.personId,
            name: fullName(p.firstName, p.lastName),
            teamId: p.orgId,
            team: p.teamShortName || "",
            position: p.position || "",
            games: p.gamesPlayed || 0,
            goals: p.goalsScored || 0,
            assists: p.assists || 0,
            points: p.pts || 0,
            pim: p.pim || 0,
            ppGoals: p.powerPlayGoals || 0,
            gwg: p.gwg || 0,
            shots: p.shots || 0
        });
    }
    return out;
}

function normalizeGoalies(list) {
    var out = [];
    for (var i = 0; i < (list || []).length; i++) {
        var g = list[i];
        out.push({
            personId: g.personId,
            name: fullName(g.firstName, g.lastName),
            teamId: g.orgId,
            team: g.teamShortName || "",
            games: g.gamesPlayed || 0,
            wins: g.wins || 0,
            losses: g.losses || 0,
            shutouts: g.so || 0,
            gaa: g.gaa || 0,
            saves: g.sv || 0,
            svPct: g.svPct || 0
        });
    }
    return out;
}

// key: "points" | "goals" | "assists" | "pim"; ties broken by games
// (fewer is better), then name.
function sortPlayers(list, key) {
    return list.slice().sort(function (a, b) {
        if (b[key] !== a[key]) {
            return b[key] - a[key];
        }
        if (key === "points" && b.goals !== a.goals) {
            return b.goals - a.goals;
        }
        if (a.games !== b.games) {
            return a.games - b.games;
        }
        return a.name < b.name ? -1 : 1;
    });
}

// Goalies with a meaningful sample, by save percentage.
function sortGoalies(list) {
    var maxGames = 0;
    for (var i = 0; i < list.length; i++) {
        maxGames = Math.max(maxGames, list[i].games);
    }
    var min = Math.max(1, Math.floor(maxGames * 0.25));
    return list.filter(function (g) { return g.games >= min; }).sort(function (a, b) {
        if (b.svPct !== a.svPct) {
            return b.svPct - a.svPct;
        }
        return a.gaa - b.gaa;
    });
}

function formatPct(f) {
    var n = parseFloat(f);
    return isNaN(n) ? "-" : (n * 100).toFixed(1);
}
