.pragma library
.import "api.js" as Api
.import "liiga.js" as Liiga

// Data source for the Swedish top league (SHL): the public JSON API behind
// https://www.shl.se (www.shl.se/api). Pure helpers only - no I/O. The
// normalize* functions return the same shapes as api.js (EHL).
//
// ES5 only (Qt 5.6 on Sailfish OS).

var API_BASE = "https://www.shl.se/api/";

// ---------------------------------------------------------------------------
// URLs
// ---------------------------------------------------------------------------

// seasons, series and game types (regular season / playoff) + the default
// season/series/game-type selection of the site
function filterUrl() {
    return API_BASE + "sports-v2/season-series-game-types-filter";
}

function scheduleUrl(seasonUuid, seriesUuid, gameTypeUuid) {
    return API_BASE + "sports-v2/game-schedule?seasonUuid=" + seasonUuid +
           "&seriesUuid=" + seriesUuid + "&gameTypeUuid=" + gameTypeUuid +
           "&gamePlace=all&played=all";
}

// ssgt = season + series + game type
function standingsUrl(ssgtUuid) {
    return API_BASE + "statistics-v2/league-standings?ssgtUuid=" + ssgtUuid;
}

function playersUrl(ssgtUuid) {
    return API_BASE + "statistics-v2/stats-info/players_summary?ssgtUuid=" + ssgtUuid + "&count=1000";
}

function goaliesUrl(ssgtUuid) {
    return API_BASE + "statistics-v2/stats-info/goalkeepers_summary?ssgtUuid=" + ssgtUuid + "&count=200";
}

function gameInfoUrl(gameUuid) {
    return API_BASE + "sports-v2/game-info/" + gameUuid;
}

function playByPlayUrl(gameUuid) {
    return API_BASE + "gameday/play-by-play/" + gameUuid;
}

// ---------------------------------------------------------------------------
// Season selection
// ---------------------------------------------------------------------------

// season-series-game-types-filter -> { seasonUuid, seriesUuid, regularUuid,
// playoffUuid, seasonName } for the SHL season the site shows by default.
function pickSeason(data) {
    if (!data) {
        return null;
    }
    var def = data.defaultSsgtFilter || {};
    var seriesUuid = def.series || "";
    var i;
    var series = data.series || [];
    for (i = 0; i < series.length; i++) {
        if (series[i].code === "SHL") {
            seriesUuid = series[i].uuid;
        }
    }
    var regular = def.gameType || "";
    var playoff = "";
    var types = data.gameType || [];
    for (i = 0; i < types.length; i++) {
        if (types[i].code === "regular") {
            regular = regular || types[i].uuid;
        } else if (types[i].code === "playoff") {
            playoff = types[i].uuid;
        }
    }
    var seasonUuid = def.season || "";
    var seasonName = "";
    var seasons = data.season || [];
    for (i = 0; i < seasons.length; i++) {
        if (seasons[i].uuid === seasonUuid) {
            seasonName = translation(seasons[i].names, "sv");
        }
    }
    if (!seasonUuid || !seriesUuid || !regular) {
        return null;
    }
    return {
        seasonUuid: seasonUuid,
        seriesUuid: seriesUuid,
        regularUuid: regular,
        playoffUuid: playoff,
        seasonName: Api.seasonLabel(seasonName)
    };
}

function translation(names, lang) {
    var list = names || [];
    for (var i = 0; i < list.length; i++) {
        if (list[i].language === lang) {
            return list[i].translation;
        }
    }
    return list.length > 0 ? list[0].translation : "";
}

// ---------------------------------------------------------------------------
// Teams and logos
// ---------------------------------------------------------------------------

// The CDN only serves SVG logos (rendered by Qt's SVG image plugin,
// qt5-qtsvg-plugin-imageformat-svg, a dependency of the package).
function logoUrl(url) {
    return String(url || "");
}

function trim(s) {
    return String(s || "").replace(/^\s+|\s+$/g, "");
}

// standings + schedule -> { teamUuid: { teamId, name, shortName, abbr, logo } }
function teamMap(standings, schedule) {
    var map = {};
    var rows = (standings && standings.leagueStandings) || [];
    for (var i = 0; i < rows.length; i++) {
        var ti = (rows[i].info && rows[i].info.teamInfo) || {};
        var n = ti.teamNames || {};
        if (!ti.teamUuid) {
            continue;
        }
        map[ti.teamUuid] = {
            teamId: ti.teamUuid,
            name: trim(n.long || n.short),
            shortName: trim(n.short || n.long),
            abbr: trim(n.code || ti.teamId),
            logo: logoUrl(ti.teamMedia)
        };
    }
    var games = (schedule && schedule.gameInfo) || [];
    for (var j = 0; j < games.length; j++) {
        var sides = [games[j].homeTeamInfo, games[j].awayTeamInfo];
        for (var k = 0; k < 2; k++) {
            var t = sides[k];
            if (t && t.uuid && !map[t.uuid]) {
                var nm = t.names || {};
                map[t.uuid] = {
                    teamId: t.uuid,
                    name: trim(nm.long || nm.short),
                    shortName: trim(nm.short || nm.long),
                    abbr: trim(nm.code || t.code),
                    logo: logoUrl(t.icon)
                };
            }
        }
    }
    return map;
}

// Simple class rules of all <style> blocks: { "cls-1": "fill:#fff;..." }.
// Grouped selectors (".a,.b{...}") are split; anything that is not a plain
// class selector is ignored.
function cssClassRules(text) {
    var rules = {};
    var blocks = /<style[^>]*>([\s\S]*?)<\/style>/g;
    var b;
    while ((b = blocks.exec(text)) !== null) {
        var css = b[1].replace(/\/\*[\s\S]*?\*\//g, "").replace(/<!\[CDATA\[|\]\]>/g, "");
        var ruleRe = /([^{}]+)\{([^}]*)\}/g;
        var r;
        while ((r = ruleRe.exec(css)) !== null) {
            var decl = trim(r[2]);
            if (decl === "") {
                continue;
            }
            if (decl.charAt(decl.length - 1) !== ";") {
                decl += ";";
            }
            var sels = r[1].split(",");
            for (var i = 0; i < sels.length; i++) {
                var m = /^\.([A-Za-z0-9_-]+)$/.exec(trim(sels[i]));
                if (m) {
                    rules[m[1]] = (rules[m[1]] || "") + decl;
                }
            }
        }
    }
    return rules;
}

// Writes the class rules into a style attribute on every element that uses
// them, so the logo renders even where the <style> block is ignored.
function inlineClasses(text) {
    var rules = cssClassRules(text);
    var any = false;
    for (var k in rules) {
        if (rules.hasOwnProperty(k)) {
            any = true;
        }
    }
    if (!any) {
        return text;
    }
    return text.replace(/<([A-Za-z][\w:-]*)(\s[^>]*?)?(\/?)>/g, function (all, tag, attrs, close) {
        attrs = attrs || "";
        var cm = /\sclass\s*=\s*"([^"]*)"/.exec(attrs);
        if (!cm || /\sstyle\s*=/.test(attrs)) {
            return all;
        }
        var classes = trim(cm[1]).split(/\s+/);
        var style = "";
        for (var i = 0; i < classes.length; i++) {
            style += rules[classes[i]] || "";
        }
        if (style === "") {
            return all;
        }
        return "<" + tag + attrs + " style=\"" + style.replace(/"/g, "'") + "\"" + close + ">";
    });
}

// Makes an SHL logo render with the SVG support of the phone's Qt 5.6 and
// embeds it as a data: URI (which also caches it offline). btoa: Qt.btoa.
// - ids with non-ASCII characters (Örebro: url(#Namnlös_övertoning_2))
//   cannot be resolved and are painted black -> text made ASCII-only
// - <style> without type="text/css" is ignored by Qt < 5.10 (Frölunda,
//   Björklöven, Linköping, Malmö, Örebro) -> rules inlined, type added
function cleanSvg(svg) {
    var text = String(svg || "").replace(/[^\x00-\x7F]/g, "_");
    text = text.replace(/<style(?![^>]*\btype=)([^>]*)>/g, "<style type=\"text/css\"$1>");
    return inlineClasses(text);
}

function svgDataUri(svg, btoa) {
    var text = String(svg || "");
    if (text.indexOf("<svg") === -1) {
        return "";
    }
    return "data:image/svg+xml;base64," + btoa(cleanSvg(text));
}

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

function normalizeStandings(data, teams) {
    var list = (data && data.leagueStandings) || [];
    var out = [];
    for (var i = 0; i < list.length; i++) {
        var s = list[i];
        var ti = (s.info && s.info.teamInfo) || {};
        var t = teams[ti.teamUuid] || {};
        out.push({
            position: s.Rank || i + 1,
            teamId: ti.teamUuid,
            name: t.shortName || trim(s.info && s.info.code),
            abbr: t.abbr || ti.teamId || "",
            played: s.GP || 0,
            wins: s.W || 0,
            otWins: s.OTW || 0,
            otLosses: s.OTL || 0,
            losses: s.L || 0,
            goalsFor: s.G || 0,
            goalsAgainst: s.GA || 0,
            diff: s.Diff || 0,
            points: s.Points || 0,
            pim: 0
        });
    }
    out.sort(function (a, b) { return a.position - b.position; });
    return out;
}

// ---------------------------------------------------------------------------
// Games
// ---------------------------------------------------------------------------

// "pre-game" / "post-game" (schedule), "pre_game" / "post_game" (game-info);
// anything else means the game is running.
function stateOf(s) {
    var v = String(s || "").replace("_", "-");
    if (v === "post-game") {
        return "finished";
    }
    if (v === "pre-game" || v === "") {
        return "scheduled";
    }
    return "live";
}

function extraOf(overtime, shootout) {
    if (shootout) {
        return "SO";
    }
    return overtime ? "OT" : "";
}

function toHHMM(minutes) {
    var m = Math.min(minutes, 23 * 60 + 59);
    return Math.floor(m / 60) * 100 + m % 60;
}

function score(v) {
    var n = parseInt(v, 10);
    return isNaN(n) ? 0 : n;
}

function normalizeGame(g, teams, phase) {
    var home = g.homeTeamInfo || {};
    var away = g.awayTeamInfo || {};
    var ht = teams[home.uuid] || {};
    var at = teams[away.uuid] || {};
    var hn = home.names || {};
    var an = away.names || {};
    var d = Liiga.parseUtc(g.rawStartDateTime);
    var startMin = d ? d.getHours() * 60 + d.getMinutes() : 0;
    var state = stateOf(g.state);
    var hasScore = state !== "scheduled";
    return {
        matchId: g.uuid,
        round: "",
        phase: phase,
        day: d ? Api.dayKey(d) : "",
        time: d ? Api.pad2(d.getHours()) + ":" + Api.pad2(d.getMinutes()) : "",
        start: toHHMM(startMin),
        end: toHHMM(startMin + 150),
        homeId: home.uuid,
        awayId: away.uuid,
        home: ht.shortName || trim(hn.short || hn.long),
        away: at.shortName || trim(an.short || an.long),
        homeAbbr: ht.abbr || trim(hn.code || home.code),
        awayAbbr: at.abbr || trim(an.code || away.code),
        homeGoals: hasScore ? score(home.score) : null,
        awayGoals: hasScore ? score(away.score) : null,
        state: state,
        extra: state === "finished" ? extraOf(g.overtime, g.shootout) : "",
        arena: (g.venueInfo && g.venueInfo.name) || "",
        spectators: 0
    };
}

// [{ data: schedule response, phase: "regularSeason" | "playoffs" }, ...]
// Playoff games whose teams are not decided yet are left out.
function normalizeGames(parts, teams) {
    var out = [];
    for (var p = 0; p < parts.length; p++) {
        var list = (parts[p].data && parts[p].data.gameInfo) || [];
        for (var i = 0; i < list.length; i++) {
            var g = list[i];
            if (!g || !g.uuid || !g.homeTeamInfo || !g.homeTeamInfo.uuid ||
                    !g.awayTeamInfo || !g.awayTeamInfo.uuid) {
                continue;
            }
            out.push(normalizeGame(g, teams, parts[p].phase));
        }
    }
    out.sort(function (a, b) {
        if (a.day !== b.day) {
            return a.day < b.day ? -1 : 1;
        }
        if (a.start !== b.start) {
            return a.start - b.start;
        }
        return a.home < b.home ? -1 : 1;
    });
    return out;
}

// game-info -> state/score update for a match row
function gameUpdate(info) {
    var gi = (info && info.gameInfo) || {};
    var state = stateOf(gi.state);
    return {
        state: state,
        homeGoals: state !== "scheduled" ? score(info.homeTeam && info.homeTeam.score) : null,
        awayGoals: state !== "scheduled" ? score(info.awayTeam && info.awayTeam.score) : null,
        extra: state === "finished" ? extraOf(gi.overtime, gi.shootout) : "",
        spectators: 0
    };
}

// Whether event a happened after event b in game time (period, then the
// "mm:ss" clock within the period). eventId only breaks ties: it is given
// when an event is recorded or corrected, so a shot entered late can have a
// higher id than later goals (Malmö-Djurgården 28.11.2026: shot at 2nd
// period 08:33 with id 110 and score 1-0, goals at 18:25 and 18:58 with ids
// 101 and 104).
function laterInGame(a, b) {
    var pa = a.period || 0;
    var pb = b.period || 0;
    if (pa !== pb) {
        return pa > pb;
    }
    var ta = clockSeconds(a.time);
    var tb = clockSeconds(b.time);
    if (ta !== tb) {
        return ta > tb;
    }
    return (a.eventId || 0) > (b.eventId || 0);
}

// "18:58" -> 1138
function clockSeconds(t) {
    var p = String(t || "").split(":");
    return p.length === 2 ? (parseInt(p[0], 10) || 0) * 60 + (parseInt(p[1], 10) || 0) : 0;
}

// play-by-play (+ optional game-info) -> state/score update for a match row.
// While a game is running the schedule and game-info still report
// "pre-game" without a score; only the play-by-play events are live: each
// event carries gameState ("Ongoing", "GameEnded", ...) and the current
// score in homeTeam.score / awayTeam.score.
// SHL numbers the periods 1-3 and 4 (overtime), but names the shootout:
// period "shootout". -> 1-5 everywhere, so they can be compared.
function periodNum(p) {
    if (typeof p === "number") {
        return p;
    }
    var s = String(p || "").toLowerCase();
    if (s.indexOf("shoot") !== -1) {
        return 5;
    }
    if (s.indexOf("over") !== -1) {
        return 4;
    }
    return parseInt(s, 10) || 0;
}

// play-by-play with numeric periods (copies; the input is not changed)
function numbered(events) {
    var out = [];
    for (var i = 0; i < (events || []).length; i++) {
        var e = events[i];
        var c = {};
        for (var k in e) {
            if (e.hasOwnProperty(k)) {
                c[k] = e[k];
            }
        }
        c.period = periodNum(e.period);
        out.push(c);
    }
    return out;
}

function liveUpdate(events, info) {
    var fromInfo = info && info.gameInfo ? gameUpdate(info) : null;
    if (fromInfo && fromInfo.state === "finished") {
        return fromInfo;
    }
    var list = numbered(events);
    var latest = null;
    var ended = false;
    var maxPeriod = 0;
    var h = 0;
    var a = 0;
    for (var i = 0; i < list.length; i++) {
        var e = list[i];
        if (e.gameState === "GameEnded") {
            ended = true;
        }
        if (e.type === "period" ? e.started : e.period) {
            maxPeriod = Math.max(maxPeriod, e.period || 0);
        }
        if (e.type === "goal") {
            h = Math.max(h, e.homeGoals || 0);
            a = Math.max(a, e.awayGoals || 0);
        }
        if (e.homeTeam && e.awayTeam && typeof e.homeTeam.score === "number" &&
                (!latest || laterInGame(e, latest))) {
            latest = e;
        }
    }
    if (!latest && maxPeriod === 0 && !ended) {
        // no events yet: not started (or no data) - trust game-info
        return fromInfo || { state: "scheduled", homeGoals: null, awayGoals: null, extra: "", spectators: 0 };
    }
    if (latest) {
        // the event latest in game time has the current score (a
        // disallowed goal can lower it again)
        h = latest.homeTeam.score;
        a = latest.awayTeam.score;
    }
    return {
        state: ended ? "finished" : "live",
        homeGoals: h,
        awayGoals: a,
        extra: ended ? (maxPeriod >= 5 ? "SO" : (maxPeriod === 4 ? "OT" : "")) : "",
        spectators: (list.length > 0 && list[0].attendance) || 0,
        period: ended ? 0 : maxPeriod
    };
}

// Keeps results the app already knows when the schedule lags behind (it
// can report a finished game as "pre-game" for a while).
function mergeKnown(fresh, previous) {
    var known = {};
    for (var i = 0; i < (previous || []).length; i++) {
        if (previous[i].state === "finished") {
            known[previous[i].matchId] = previous[i];
        }
    }
    for (var j = 0; j < fresh.length; j++) {
        var old = known[fresh[j].matchId];
        if (old && fresh[j].state !== "finished") {
            fresh[j].state = "finished";
            fresh[j].homeGoals = old.homeGoals;
            fresh[j].awayGoals = old.awayGoals;
            fresh[j].extra = old.extra;
        }
    }
    return fresh;
}

// ---------------------------------------------------------------------------
// Game detail (play-by-play)
// ---------------------------------------------------------------------------

function name(p) {
    return p ? Api.fullName(p.firstName, p.familyName) : "";
}

// "mm:ss" counts up within the period
function periodName(period, label) {
    if (period <= 3) {
        return label("periodN", period);
    }
    return period === 4 ? label("overtime") : label("shootout");
}

function sortEvents(list) {
    return list.sort(function (a, b) {
        if (a.period !== b.period) {
            return a.period - b.period;
        }
        var ta = clockSeconds(a.time);
        var tb = clockSeconds(b.time);
        if (ta !== tb) {
            return ta - tb;
        }
        return (a.eventId || 0) - (b.eventId || 0);
    });
}

// play-by-play + the match row -> { goals, penalties, periods, shootout, phase }
// match: { homeId, awayId, homeAbbr, awayAbbr }
function normalizeDetail(events, match, label) {
    var list = numbered(events);
    var goalsRaw = [];
    var pensRaw = [];
    var shotsRaw = [];
    var maxPeriod = 0;
    for (var i = 0; i < list.length; i++) {
        var e = list[i];
        if (e.type === "goal") {
            goalsRaw.push(e);
        } else if (e.type === "penalty") {
            pensRaw.push(e);
        } else if (e.type === "shootout-penalty-shot") {
            shotsRaw.push(e);
        } else if (e.type === "period" && e.started) {
            maxPeriod = Math.max(maxPeriod, e.period || 0);
        }
    }
    sortEvents(goalsRaw);
    sortEvents(pensRaw);

    var goals = [];
    for (var g = 0; g < goalsRaw.length; g++) {
        var ev = goalsRaw[g];
        var home = ev.eventTeam && ev.eventTeam.place === "home";
        var assists = [];
        if (ev.assists && ev.assists.first) {
            assists.push(name(ev.assists.first));
        }
        if (ev.assists && ev.assists.second) {
            assists.push(name(ev.assists.second));
        }
        var status = String(ev.goalStatus || "");
        var type = "";
        if (status.indexOf("PP") === 0) {
            type = label("ppGoal");
        } else if (status.indexOf("SH") === 0) {
            type = label("shGoal");
        }
        goals.push({
            period: periodName(ev.period, label),
            periodNo: ev.period,
            time: ev.period >= 5 ? "" : String(ev.time || ""),
            home: home,
            teamId: home ? match.homeId : match.awayId,
            team: home ? match.homeAbbr : match.awayAbbr,
            scorer: name(ev.player),
            shirtNo: String((ev.player && ev.player.jerseyToday) || ""),
            assists: assists,
            type: type,
            emptyNet: !!ev.isEmptyNetGoal,
            penaltyShot: !!ev.isPenaltyShot,
            gwg: false,
            score: (ev.homeGoals || 0) + "-" + (ev.awayGoals || 0)
        });
        maxPeriod = Math.max(maxPeriod, ev.period || 0);
    }

    var penalties = [];
    for (var p = 0; p < pensRaw.length; p++) {
        var pv = pensRaw[p];
        var ph = pv.eventTeam && pv.eventTeam.place === "home";
        var v = pv.variant || {};
        penalties.push({
            period: periodName(pv.period, label),
            time: String(pv.time || ""),
            teamId: ph ? match.homeId : match.awayId,
            team: ph ? match.homeAbbr : match.awayAbbr,
            player: name(pv.player),
            shirtNo: String((pv.player && pv.player.jerseyToday) || ""),
            severity: v.description || "",
            infraction: pv.offence || ""
        });
        maxPeriod = Math.max(maxPeriod, pv.period || 0);
    }

    // shootout: every attempt (isGoal, shootoutIndex = shooting order)
    shotsRaw.sort(function (x, y) { return (x.shootoutIndex || 0) - (y.shootoutIndex || 0); });
    var shootout = [];
    for (var t = 0; t < shotsRaw.length; t++) {
        var so = shotsRaw[t];
        var sh = so.eventTeam && so.eventTeam.place === "home";
        shootout.push({
            round: 0,
            home: sh,
            teamId: sh ? match.homeId : match.awayId,
            team: sh ? match.homeAbbr : match.awayAbbr,
            player: name(so.player),
            shirtNo: String((so.player && so.player.jerseyToday) || ""),
            scored: !!so.isGoal,
            winner: !!so.isGameWinningGoal
        });
    }
    Api.shootoutRounds(shootout);
    if (shootout.length > 0) {
        maxPeriod = Math.max(maxPeriod, 5);
        // the deciding shot is also listed as a goal: shown in the shootout
        goals = goals.filter(function (x) { return x.periodNo !== 5; });
    }

    // goals per period; regulation periods are listed even without goals
    // (the shootout has its own section)
    var periods = [];
    var last = Math.min(4, Math.max(maxPeriod, match.state === "finished" ? 3 : 0));
    for (var n = 1; n <= last; n++) {
        var h = 0;
        var a = 0;
        for (var k = 0; k < goals.length; k++) {
            if (goals[k].periodNo === n) {
                if (goals[k].home) {
                    h++;
                } else {
                    a++;
                }
            }
        }
        periods.push({ period: periodName(n, label), home: h, away: a });
    }

    return { goals: goals, penalties: penalties, periods: periods, shootout: shootout,
             phase: match.state === "live" ? maxPeriod : 0 };
}

// ---------------------------------------------------------------------------
// Statistics
// ---------------------------------------------------------------------------

function statRows(data) {
    var first = (data && data.length) ? data[0] : data;
    return (first && first.stats) || [];
}

function teamOf(info, teams) {
    var t = (info && info.team) || {};
    var id = t.uuid || (info && info.teamId) || "";
    var known = teams[id] || {};
    return { id: id, abbr: known.abbr || t.code || "" };
}

function normalizePlayers(data, teams) {
    var rows = statRows(data);
    var out = [];
    for (var i = 0; i < rows.length; i++) {
        var r = rows[i];
        var info = r.info || {};
        if (!r.GP) {
            continue;
        }
        var t = teamOf(info, teams);
        out.push({
            personId: info.uuid,
            name: info.fullName || Api.fullName(info.firstName, info.lastName),
            teamId: t.id,
            team: t.abbr,
            position: info.position || "",
            games: r.GP || 0,
            goals: r.G || 0,
            assists: r.A || 0,
            points: r.TP || 0,
            pim: r.PIM || 0,
            plusMinus: r.PlusMinus || 0,
            ppGoals: r.PPG || 0,
            gwg: r.GWG || 0,
            shots: r.SOG || 0
        });
    }
    return out;
}

function normalizeGoalies(data, teams) {
    var rows = statRows(data);
    var out = [];
    for (var i = 0; i < rows.length; i++) {
        var r = rows[i];
        var info = r.info || {};
        if (!r.GPI) {
            continue;
        }
        var t = teamOf(info, teams);
        out.push({
            personId: info.uuid,
            name: info.fullName || Api.fullName(info.firstName, info.lastName),
            teamId: t.id,
            team: t.abbr,
            games: r.GPI || 0,
            wins: r.W || 0,
            losses: r.L || 0,
            shutouts: r.SO || 0,
            gaa: parseFloat(r.GAA) || 0,
            saves: r.SVS || 0,
            svPct: (parseFloat(r.SVSPerc) || 0) / 100
        });
    }
    return out;
}

// ---------------------------------------------------------------------------
// Match statistics
// ---------------------------------------------------------------------------

function teamStatsUrl(gameUuid) {
    return API_BASE + "gameday/team-stats/" + gameUuid;
}

// gameday/team-stats -> Api match statistics (totals = "period" 0)
function matchStats(data) {
    var out = { home: Api.statSide(), away: Api.statSide() };
    function totals(team) {
        var list = (team && team.statistics) || [];
        var t = {};
        for (var i = 0; i < list.length; i++) {
            if (list[i].period === 0) {
                var st = list[i].parsedTotalStatistics || [];
                for (var j = 0; j < st.length; j++) {
                    t[st[j].key] = st[j].value;
                }
            }
        }
        return t;
    }
    var h = totals(data && data.home);
    var a = totals(data && data.away);
    var fo = (h.FOW || 0) + (a.FOW || 0);
    var pairs = [[out.home, h], [out.away, a]];
    for (var k = 0; k < 2; k++) {
        var side = pairs[k][0];
        var t = pairs[k][1];
        if (t.SOG !== undefined) {
            side.shots = t.SOG;
        }
        if (fo > 0) {
            side.faceoffsWon = t.FOW || 0;
            side.faceoffs = fo;
        }
        if (t.NumPP !== undefined) {
            side.ppGoals = t.PPG || 0;
            side.ppOpportunities = t.NumPP || 0;
        }
        if (t.NumSH !== undefined) {
            side.pkGoalsAgainst = t.PPGA || 0;
            side.pkSituations = t.NumSH || 0;
        }
    }
    return out;
}
