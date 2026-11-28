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
    // started today and no official result yet: running (live.hockey.no
    // can set the result long after the final whistle - until then the
    // score comes from the live events)
    if (d && dayKey(d) === dayKey(now) && m.matchStartTime) {
        if (nowHHMM(now) >= m.matchStartTime) {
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
        spectators: m.spectators || 0,
        // live until the official result arrives (see matchState)
        openEnd: true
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
        var running = m.openEnd ? (m.day === today && m.start && t >= m.start)
                                : (m.day === today && m.start && m.end && t >= m.start && t <= m.end + 100);
        m.state = running ? "live" : "scheduled";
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

// ---------------------------------------------------------------------------
// Overtime and shootout (shared by all leagues)
// ---------------------------------------------------------------------------
//
// Periods are numbered 1-3, 4 = overtime, 5 = shootout. Every league's
// match detail can carry
//   shootout: [{ round, order, home, teamId, team, player, shirtNo,
//                scored, winner }]   (in shooting order)
//   phase:    period being played (live), 0 = unknown

function isShootoutPeriod(name) {
    return /shoot|straffe|winning shot|voittolauk/i.test(String(name || ""));
}

function isOvertimePeriod(name) {
    return /overtime|overtid|ekstra|jatkoaika/i.test(String(name || ""));
}

// "Overtime" (live.hockey.no is English there) -> translated label
function localPeriod(name, label) {
    if (isOvertimePeriod(name)) {
        return label("overtime");
    }
    return isShootoutPeriod(name) ? label("shootout") : String(name || "");
}

// { home, away } goals of a shootout
function shootoutScore(list) {
    var h = 0;
    var a = 0;
    for (var i = 0; i < (list || []).length; i++) {
        if (list[i].scored) {
            if (list[i].home) {
                h++;
            } else {
                a++;
            }
        }
    }
    return { home: h, away: a };
}

// Assigns rounds to attempts in shooting order: one attempt per team and
// round (the team that shoots first starts every round).
function shootoutRounds(list) {
    var counts = { h: 0, a: 0 };
    for (var i = 0; i < list.length; i++) {
        var key = list[i].home ? "h" : "a";
        counts[key]++;
        if (!list[i].round) {
            list[i].round = counts[key];
        }
        list[i].order = i + 1;
    }
    return list;
}

// Period rows for EHL: goals per period from the goal list, with every
// period that was played - also those without goals (0-0).
// minPeriods: periods known to be played (3 for a finished match, 4 when
// it went to overtime/shootout, the live period while running).
function ehlPeriods(rawGoals, minPeriods, label) {
    var h = [0, 0, 0, 0, 0];
    var a = [0, 0, 0, 0, 0];
    var last = Math.min(4, minPeriods || 0);
    for (var i = 0; i < (rawGoals || []).length; i++) {
        var g = rawGoals[i];
        if (isShootoutPeriod(g.periodName)) {
            continue;
        }
        var n = livePeriodNo(g.periodName);
        if (n < 1 || n > 4) {
            continue;
        }
        if (g.homeOrAwayTeam === "H") {
            h[n]++;
        } else {
            a[n]++;
        }
        last = Math.max(last, n);
    }
    var out = [];
    for (var p = 1; p <= last; p++) {
        out.push({ period: livePeriodName(p, label), home: h[p], away: a[p] });
    }
    return out;
}

// Shootout goals from live.hockey.no's goal list (only the scored attempts
// are listed there).
function shootoutFromGoals(goals) {
    var out = [];
    var list = (goals || []).filter(function (g) { return isShootoutPeriod(g.periodName); });
    for (var i = 0; i < list.length; i++) {
        var g = list[i];
        out.push({
            round: 0,
            home: g.homeOrAwayTeam === "H",
            teamId: g.orgId,
            team: g.teamShortName || "",
            player: fullName(g.firstName, g.lastName),
            shirtNo: g.shirtNo ? String(g.shirtNo) : "",
            scored: true,
            winner: !!g.gameWinningGoal
        });
    }
    return shootoutRounds(out);
}

function normalizeGoals(goals) {
    var out = [];
    var h = 0;
    var a = 0;
    // shootout goals are shown in the shootout section (shootoutFromGoals)
    var list = (goals || []).filter(function (g) {
        return !isShootoutPeriod(g.periodName);
    }).sort(function (x, y) {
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

// ---------------------------------------------------------------------------
// Live events (PubNub)
// ---------------------------------------------------------------------------
//
// live.hockey.no does not fill the goal list while a match is running; its
// site gets live events from PubNub, channel "match:<matchId>:all", with
// the subscribe key of the site. The same history is read here through
// PubNub's REST API (polling instead of a subscription). Not a documented
// public API: may change without notice.

var PUBNUB_SUB_KEY = "sub-c-c2d2cfc6-f753-11e6-80ea-0619f8945a4f";
var PUBNUB_PAGE = 100;

// start: timetoken (string) after which to read; "" = from the beginning.
// Timetokens have 17 digits - more than a JS number holds exactly - so
// they are requested and handled as strings.
function liveHistoryUrl(matchId, start, uuid) {
    return "https://ps.pndsn.com/v2/history/sub-key/" + PUBNUB_SUB_KEY +
           "/channel/" + encodeURIComponent("match:" + matchId + ":all") +
           "?count=" + PUBNUB_PAGE + "&reverse=true&include_token=true&string_message_token=true" +
           "&uuid=" + encodeURIComponent(uuid) + (start ? "&start=" + start : "");
}

// REST history response text -> { entries: [message, ...], end: "timetoken" }
// The response is [[{ message, timetoken }, ...], start, end]; the end
// timetoken is read from the text so that no digits are lost.
function parseLiveHistory(text) {
    var out = { entries: [], end: "" };
    var data = null;
    try {
        data = JSON.parse(text);
    } catch (e) {
        return out;
    }
    var list = (data && data[0]) || [];
    for (var i = 0; i < list.length; i++) {
        var el = list[i];
        var msg = el && el.message !== undefined ? el.message : el;
        if (msg && typeof msg === "object") {
            if (el.timetoken !== undefined) {
                msg.TimeToken = String(el.timetoken);
            }
            out.entries.push(msg);
        }
    }
    var m = /,\s*"?(\d{10,})"?\s*\]\s*$/.exec(String(text || ""));
    out.end = m ? m[1] : "";
    return out;
}

// Merges new entries into events (an object ClientId -> event), like the
// site: an event sent again with the same ClientId replaces the earlier
// one, a "Delete" event removes the event it names. Events without a
// ClientId (the MatchData with the rosters) are kept too - the newest per
// event type, as the site does.
function mergeLiveEvents(events, entries) {
    for (var i = 0; i < entries.length; i++) {
        var e = entries[i];
        if (e.MatchEventType === "Delete") {
            if (e.DeletedEventClientId !== undefined) {
                delete events[e.DeletedEventClientId];
            }
        } else if (e.ClientId !== undefined && e.ClientId !== null && e.ClientId !== "") {
            events[e.ClientId] = e;
        } else if (e.MatchEventType) {
            events["__" + e.MatchEventType] = e;
        }
    }
    return events;
}

// Goals (and scored penalty shots) per team, as on live.hockey.no.
function scoreFromLiveEvents(events) {
    var h = 0;
    var a = 0;
    for (var id in events) {
        if (!events.hasOwnProperty(id)) {
            continue;
        }
        var e = events[id];
        var goal = e.MatchEventType === "Goal" ||
                   (e.MatchEventType === "PenaltyShot" && e.ResultText === "Goal");
        if (goal && e.Team === "H") {
            h++;
        } else if (goal && e.Team === "A") {
            a++;
        }
    }
    return { home: h, away: a };
}

function countKeys(o) {
    var n = 0;
    for (var k in o) {
        if (o.hasOwnProperty(k)) {
            n++;
        }
    }
    return n;
}

// --- match detail from the live events (as on live.hockey.no) ------------
//
// Goal:      Player, FirstAssist, SecondAssist (player ids), Team "H"/"A",
//            GoalType, TotalMatchTime "mm:ss", PeriodName
// Penalty:   Player, InfractionName, Minutes, Team, TotalMatchTime, PeriodName
// MatchData: HomePlayers / AwayPlayers / HomeGoalies / AwayGoalies
//            [{ Id, ShirtNo, FirstName, LastName }]

var GOALTYPE_PP = [200142, 200143];
var GOALTYPE_SH = [200144, 200145];
var GOALTYPE_PENALTY_SHOT = 200150;

// "1. periode" -> 1 ... "Overtime" -> 4, "Shootout" -> 5
function livePeriodNo(name) {
    var s = String(name || "");
    var m = /^(\d+)\./.exec(s);
    if (m) {
        return parseInt(m[1], 10);
    }
    if (/overtime|ekstra/i.test(s)) {
        return 4;
    }
    return /shootout/i.test(s) ? 5 : 0;
}

// "23:45" -> 1425
function clockSeconds(t) {
    var p = String(t || "").split(":");
    return p.length === 2 ? (parseInt(p[0], 10) || 0) * 60 + (parseInt(p[1], 10) || 0) : 0;
}

function liveMatchData(events) {
    var best = null;
    for (var id in events) {
        if (events.hasOwnProperty(id) && events[id].MatchEventType === "MatchData" &&
                (!best || String(events[id].TimeToken || "") > String(best.TimeToken || ""))) {
            best = events[id];
        }
    }
    return best || {};
}

// roster: { personId: { name, shirtNo } } from the match's team members
// (ta/MatchTeamMembers), used when the live MatchData lacks a player.
function livePlayer(md, team, playerId, roster) {
    if (playerId === undefined || playerId === null || playerId === "") {
        return null;
    }
    var lists = team === "H" ? [md.HomePlayers, md.HomeGoalies] : [md.AwayPlayers, md.AwayGoalies];
    for (var l = 0; l < 2; l++) {
        var list = lists[l] || [];
        for (var i = 0; i < list.length; i++) {
            if (String(list[i].Id) === String(playerId)) {
                return {
                    name: fullName(list[i].FirstName, list[i].LastName),
                    shirtNo: list[i].ShirtNo !== undefined && list[i].ShirtNo !== null ? String(list[i].ShirtNo) : ""
                };
            }
        }
    }
    return (roster && roster[String(playerId)]) || null;
}

function teamMembersUrl(matchId) {
    return API_BASE + "ta/MatchTeamMembers/" + matchId;
}

// ta/MatchTeamMembers -> { personId: { name, shirtNo } }
function rosterMap(members) {
    var out = {};
    for (var i = 0; i < (members || []).length; i++) {
        var p = members[i];
        if (p && p.personId !== undefined && p.personId !== null) {
            out[String(p.personId)] = {
                name: fullName(p.firstName, p.lastName),
                shirtNo: p.number !== undefined && p.number !== null ? String(p.number) : ""
            };
        }
    }
    return out;
}

function liveSorted(events, accept) {
    var out = [];
    for (var id in events) {
        if (events.hasOwnProperty(id) && accept(events[id])) {
            out.push(events[id]);
        }
    }
    out.sort(function (a, b) {
        var ta = clockSeconds(a.TotalMatchTime);
        var tb = clockSeconds(b.TotalMatchTime);
        if (ta !== tb) {
            return ta - tb;
        }
        return String(a.TimeToken || "") < String(b.TimeToken || "") ? -1 : 1;
    });
    return out;
}

function livePeriodName(no, label) {
    if (no >= 1 && no <= 3) {
        return label("periodN", no);
    }
    if (no === 4) {
        return label("overtime");
    }
    return no === 5 ? label("shootout") : "";
}

// time within the period from the total match time
function livePeriodClock(total, no) {
    if (no < 1 || no >= 5) {
        return "";
    }
    var s = Math.max(0, clockSeconds(total) - (no - 1) * 1200);
    return pad2(Math.floor(s / 60)) + ":" + pad2(s % 60);
}

// live events -> { goals, penalties, periods } in the shapes of
// normalizeGoals / normalizePenalties / periodScores.
// match: { homeId, awayId, homeAbbr, awayAbbr }; label(key, n) translates.
function liveDetail(events, match, label, roster) {
    var md = liveMatchData(events);
    var goals = [];
    var h = 0;
    var a = 0;
    var gl = liveSorted(events, function (e) {
        return e.MatchEventType === "Goal" ||
               (e.MatchEventType === "PenaltyShot" && e.ResultText === "Goal");
    });
    for (var i = 0; i < gl.length; i++) {
        var e = gl[i];
        var home = e.Team === "H";
        if (home) {
            h++;
        } else {
            a++;
        }
        var no = livePeriodNo(e.PeriodName);
        var scorer = livePlayer(md, e.Team, e.Player, roster);
        var assists = [];
        var a1 = livePlayer(md, e.Team, e.FirstAssist, roster);
        var a2 = livePlayer(md, e.Team, e.SecondAssist, roster);
        if (a1) {
            assists.push(a1.name);
        }
        if (a2) {
            assists.push(a2.name);
        }
        var gt = parseInt(e.GoalType, 10);
        goals.push({
            period: livePeriodName(no, label) || String(e.PeriodName || ""),
            periodNo: no,
            time: livePeriodClock(e.TotalMatchTime, no),
            home: home,
            teamId: home ? match.homeId : match.awayId,
            team: home ? match.homeAbbr : match.awayAbbr,
            scorer: scorer ? scorer.name : "",
            shirtNo: scorer ? scorer.shirtNo : "",
            assists: assists,
            type: GOALTYPE_PP.indexOf(gt) !== -1 ? label("ppGoal") : (GOALTYPE_SH.indexOf(gt) !== -1 ? label("shGoal") : ""),
            emptyNet: false,
            penaltyShot: e.MatchEventType === "PenaltyShot" || gt === GOALTYPE_PENALTY_SHOT,
            gwg: false,
            score: h + "-" + a
        });
    }

    // shootout attempts: Shootout events (ShooterId, Team, RoundNo,
    // ResultText "Goal" / miss), as on live.hockey.no
    var shootout = [];
    var so = liveSorted(events, function (e) { return e.MatchEventType === "Shootout"; });
    so.sort(function (x, y) {
        var rx = parseInt(x.RoundNo, 10) || 0;
        var ry = parseInt(y.RoundNo, 10) || 0;
        if (rx !== ry) {
            return rx - ry;
        }
        return String(x.TimeToken || "") < String(y.TimeToken || "") ? -1 : 1;
    });
    for (var r = 0; r < so.length; r++) {
        var sh = so[r];
        var shooter = livePlayer(md, sh.Team, sh.ShooterId !== undefined ? sh.ShooterId : sh.Player, roster);
        shootout.push({
            round: parseInt(sh.RoundNo, 10) || 0,
            home: sh.Team === "H",
            teamId: sh.Team === "H" ? match.homeId : match.awayId,
            team: sh.Team === "H" ? match.homeAbbr : match.awayAbbr,
            player: shooter ? shooter.name : "",
            shirtNo: shooter ? shooter.shirtNo : "",
            scored: sh.ResultText === "Goal",
            winner: false
        });
    }
    shootoutRounds(shootout);

    var penalties = [];
    var pl = liveSorted(events, function (e) { return e.MatchEventType === "Penalty"; });
    for (var j = 0; j < pl.length; j++) {
        var p = pl[j];
        var pno = livePeriodNo(p.PeriodName);
        var who = livePlayer(md, p.Team, p.Player, roster);
        penalties.push({
            period: livePeriodName(pno, label) || String(p.PeriodName || ""),
            time: livePeriodClock(p.TotalMatchTime, pno),
            teamId: p.Team === "H" ? match.homeId : match.awayId,
            team: p.Team === "H" ? match.homeAbbr : match.awayAbbr,
            player: who ? who.name : "",
            shirtNo: who ? who.shirtNo : "",
            severity: p.Minutes !== undefined && p.Minutes !== null ? label("minutes", p.Minutes) : "",
            infraction: p.InfractionName || ""
        });
    }

    // goals per period; played regulation periods are listed even without
    // goals
    var maxNo = 0;
    for (var k = 0; k < goals.length; k++) {
        maxNo = Math.max(maxNo, goals[k].periodNo);
    }
    for (var q = 0; q < penalties.length; q++) {
        maxNo = Math.max(maxNo, livePeriodNo(pl[q].PeriodName));
    }
    // every period that was played, also without goals: up to the live
    // phase; 3 for a finished match; overtime when it went to a shootout
    var played = Math.max(maxNo, livePhase(events), match.state === "finished" ? 3 : 0,
                          so.length > 0 ? 4 : 0);
    maxNo = Math.min(4, played);
    var periods = [];
    for (var n = 1; n <= maxNo; n++) {
        var ph = 0;
        var pa = 0;
        for (var g = 0; g < goals.length; g++) {
            if (goals[g].periodNo === n) {
                if (goals[g].home) {
                    ph++;
                } else {
                    pa++;
                }
            }
        }
        periods.push({ period: livePeriodName(n, label), home: ph, away: pa });
    }
    var phase = Math.max(maxNo, shootout.length > 0 ? 5 : 0, livePhase(events));
    // the shootout has its own section: no goal or period rows for it
    goals = goals.filter(function (x) { return x.periodNo !== 5; });
    periods = periods.filter(function (x, i) { return i < 4; });
    return { goals: goals, penalties: penalties, periods: periods, shootout: shootout, phase: phase };
}

// period being played according to the live events (timer / period
// events carry PeriodName), 0 = unknown
function livePhase(events) {
    var p = 0;
    for (var id in events) {
        if (events.hasOwnProperty(id)) {
            var e = events[id];
            if (e.MatchEventType === "Shootout") {
                p = Math.max(p, 5);
            } else if (e.PeriodName) {
                p = Math.max(p, livePeriodNo(e.PeriodName));
            }
        }
    }
    return p;
}

// ---------------------------------------------------------------------------
// Match statistics (shared shape for all leagues)
// ---------------------------------------------------------------------------
//
// { home: side, away: side }, side = { shots, faceoffsWon, faceoffs,
//   ppGoals, ppOpportunities, pkGoalsAgainst, pkSituations }; a value is
// null when the league does not record it.

function statSide() {
    return { shots: null, faceoffsWon: null, faceoffs: null, ppGoals: null,
             ppOpportunities: null, pkGoalsAgainst: null, pkSituations: null };
}

// Penalties that give the other team a power play (not misconducts or
// penalty shots).
function givesPowerPlay(severity) {
    return /^(minor|bench minor|double minor|major)/i.test(String(severity || ""));
}

// EHL: wise/.../players/statistics, wise/.../goalies/statistics,
// icehockey/Match/Goals and icehockey/Match/Penalties of a match.
// Shots on goal = shots faced by the other team's goalies; power plays =
// the other team's minor/major penalties (live.hockey.no has no power play
// count per match).
function ehlMatchStats(players, goalies, goals, penalties, homeId, awayId) {
    var out = { home: statSide(), away: statSide() };
    var sides = [[out.home, homeId, awayId], [out.away, awayId, homeId]];
    for (var s = 0; s < 2; s++) {
        var side = sides[s][0];
        var own = String(sides[s][1]);
        var opp = String(sides[s][2]);
        var shots = 0;
        var anyGoalie = false;
        for (var g = 0; g < (goalies || []).length; g++) {
            if (String(goalies[g].orgId) === opp) {
                shots += goalies[g].shots || 0;
                anyGoalie = true;
            }
        }
        side.shots = anyGoalie ? shots : null;
        var fo = 0;
        var won = 0;
        for (var p = 0; p < (players || []).length; p++) {
            if (String(players[p].orgId) === own) {
                fo += players[p].faceOffs || 0;
                won += (players[p].faceOffs || 0) * (players[p].faceoffs_WinPct || 0);
            }
        }
        if (fo > 0) {
            side.faceoffs = fo;
            side.faceoffsWon = Math.round(won);
        }
        var ppg = 0;
        var ppgA = 0;
        for (var k = 0; k < (goals || []).length; k++) {
            var gl = goals[k];
            var pp = gl.goalTypeId === 200142 || gl.goalTypeId === 200143 || /^PP/.test(String(gl.goalType || ""));
            if (pp && String(gl.orgId) === own) {
                ppg++;
            } else if (pp && String(gl.orgId) === opp) {
                ppgA++;
            }
        }
        var opps = 0;
        var sits = 0;
        for (var n = 0; n < (penalties || []).length; n++) {
            if (!givesPowerPlay(penalties[n].severityType)) {
                continue;
            }
            if (String(penalties[n].orgId) === opp) {
                opps++;
            } else if (String(penalties[n].orgId) === own) {
                sits++;
            }
        }
        side.ppGoals = ppg;
        side.ppOpportunities = opps;
        side.pkGoalsAgainst = ppgA;
        side.pkSituations = sits;
    }
    return out;
}

// "61 %" / "–"
function pctText(part, whole) {
    if (part === null || part === undefined || !whole) {
        return "–";
    }
    return Math.round(100 * part / whole) + " %";
}

function matchPlayersStatsUrl(tournamentId, matchId) {
    return API_BASE + "wise/tournaments/" + tournamentId + "/matches/" + matchId + "/players/statistics";
}

function matchGoaliesStatsUrl(tournamentId, matchId) {
    return API_BASE + "wise/tournaments/" + tournamentId + "/matches/" + matchId + "/goalies/statistics";
}
