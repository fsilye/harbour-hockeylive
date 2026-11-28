import QtQuick 2.6
import "js/api.js" as Api
import "js/liiga.js" as Liiga
import "js/shl.js" as Shl
import "js/metal.js" as Metal
import "js/i18n.js" as I18n

// Data store for one league: cache, network access and live polling.
// There is one instance per league (EHL, Liiga, SHL, Metal Ligaen); settings and the local
// database are shared through `settings`. Pages get a store as a property
// and only read it / call its methods.
QtObject {
    id: store

    property QtObject settings: null
    property string league: "ehl"             // "ehl" | "liiga" | "shl" | "metal"

    // --- derived from the shared settings ---
    readonly property string lang: settings ? settings.lang : "en"
    readonly property bool liveUpdates: settings ? settings.liveUpdates : true
    readonly property int liveInterval: settings ? settings.liveInterval : 30
    readonly property bool isLiiga: league === "liiga"
    readonly property bool isShl: league === "shl"
    readonly property bool isMetal: league === "metal"
    readonly property string leagueName: isLiiga ? "Liiga" : (isShl ? "SHL" : (isMetal ? "Metal Ligaen" : "EHL"))
    // fits the cover header
    readonly property string leagueShortName: isMetal ? "Metal" : leagueName
    // statistics categories offered by the league's data source
    readonly property var statCategories: isLiiga ? ["points", "goals", "assists", "pim", "plusMinus"]
                                                  : ["points", "goals", "assists", "pim", "goalies"]

    // --- persisted per league ---
    property int tournamentOverride: 0        // EHL: 0 = automatic (main series)

    // --- session state ---
    property int seasonId: 0                  // EHL season id / Liiga season year
    property string ssgtUuid: ""              // SHL: season + series + regular season
    property string seasonName: ""
    property int tournamentId: 0
    property string tournamentName: leagueName
    property var tournaments: []              // EHL tournaments in the season
    property bool busy: false
    property string lastError: ""
    property string lastUpdated: ""
    property var now: new Date()              // ticks for live states

    // --- data ---
    property var teams: ({})                  // teamId -> { name, shortName, abbr }
    property var logos: ({})                  // teamId -> image URL / data: URI
    property var standings: []
    property var matches: []
    property var days: []
    property var liveScores: ({})             // matchId -> { home, away }
    // EHL: PubNub live events per match: matchId -> { events, end }
    property var liveFeeds: ({})
    readonly property string liveUuid: "hockeylive-" + Math.floor(Math.random() * 1e9)
    property var players: []
    property var goalies: []

    signal updated

    property bool initialized: false
    property bool loadedOnce: false           // refreshed at least once this session

    // EHL keeps the keys of version 1.0
    readonly property string cacheKey: league === "ehl" ? "cache" : "cache_" + league
    // SHL: "_2" since 1.2.1 - logos cached by 1.2.0 were cleaned without the
    // Qt 5.6 CSS fix (see Shl.cleanSvg) and must be fetched again
    readonly property string logosKey: league === "ehl" ? "logos"
                                       : (league === "shl" ? "logos_shl_2" : "logos_" + league)

    // ------------------------------------------------------------------
    // translations
    // ------------------------------------------------------------------

    // Reads `lang`, so bindings using tr() re-evaluate on language change.
    function tr(key, a1, a2, a3) {
        if (a3 !== undefined) {
            return I18n.t(lang, key, a1, a2, a3)
        }
        if (a2 !== undefined) {
            return I18n.t(lang, key, a1, a2)
        }
        if (a1 !== undefined) {
            return I18n.t(lang, key, a1)
        }
        return I18n.t(lang, key)
    }

    function dayLabel(key) {
        return I18n.dayLabel(lang, key, now)
    }

    // "Today", "Tomorrow", "Sun 29.11."
    function shortDay(key) {
        return I18n.shortDay(lang, key, now)
    }

    // Round / series label of a match row.
    function roundText(m) {
        if (!m) {
            return ""
        }
        return m.round ? m.round : (m.phase ? tr(m.phase) : "")
    }

    // "Final", "Final · OT", "Päättynyt · vl."
    function finalText(m) {
        if (m && m.extra === "OT") {
            return tr("final") + " · " + tr("otShort")
        }
        if (m && m.extra === "SO") {
            return tr("final") + " · " + tr("soShort")
        }
        return tr("final")
    }

    // ------------------------------------------------------------------
    // persistence
    // ------------------------------------------------------------------

    function init() {
        if (initialized || !settings) {
            return
        }
        settings.init()
        initialized = true
        if (!isLiiga) {
            tournamentOverride = parseInt(settings.readKv("tournamentOverride"), 10) || 0
        }
        loadCache()
    }

    function saveCache() {
        if (!settings) {
            return
        }
        settings.writeKv(cacheKey, JSON.stringify({
            seasonId: seasonId, seasonName: seasonName, ssgtUuid: ssgtUuid,
            tournamentId: tournamentId, tournamentName: tournamentName,
            tournaments: tournaments, teams: teams, standings: standings,
            matches: matches, players: players, goalies: goalies,
            lastUpdated: lastUpdated
        }))
    }

    function loadCache() {
        var c = settings.readJson(cacheKey, null)
        if (c) {
            seasonId = c.seasonId || 0
            seasonName = c.seasonName || ""
            ssgtUuid = c.ssgtUuid || ""
            tournamentId = c.tournamentId || 0
            tournamentName = c.tournamentName || leagueName
            tournaments = c.tournaments || []
            teams = c.teams || {}
            standings = c.standings || []
            setMatches(c.matches || [])
            players = c.players || []
            goalies = c.goalies || []
            lastUpdated = c.lastUpdated || ""
        }
        logos = settings.readJson(logosKey, {})
    }

    function hasData() {
        return matches.length > 0 || standings.length > 0
    }

    // ------------------------------------------------------------------
    // network
    // ------------------------------------------------------------------

    function getJson(url, cb) {
        var xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== 4) {
                return
            }
            if (xhr.status === 0) {
                cb(tr("networkError"), null)
                return
            }
            if (xhr.status !== 200) {
                cb(tr("httpError", xhr.status), null)
                return
            }
            if (xhr.responseText === "") {
                cb(null, null)
                return
            }
            try {
                cb(null, JSON.parse(xhr.responseText))
            } catch (e) {
                cb(tr("networkError") + ": " + e, null)
            }
        }
        xhr.open("GET", url, true)
        xhr.setRequestHeader("Accept", "application/json")
        xhr.send()
    }

    // GET returning the raw response text: cb(error, text)
    function getText(url, cb) {
        var xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== 4) {
                return
            }
            if (xhr.status !== 200) {
                cb(xhr.status === 0 ? tr("networkError") : tr("httpError", xhr.status), "")
                return
            }
            cb(null, xhr.responseText)
        }
        xhr.open("GET", url, true)
        xhr.send()
    }

    // EHL live events of one match from PubNub; reads only what is new since
    // the last poll (pages of 100). cb(score or null)
    function fetchLiveFeed(matchId, cb) {
        var feed = liveFeeds[matchId] || { events: {}, end: "" }
        var pages = 0
        function page() {
            getText(Api.liveHistoryUrl(matchId, feed.end, liveUuid), function (err, text) {
                var h = err ? { entries: [], end: "" } : Api.parseLiveHistory(text)
                Api.mergeLiveEvents(feed.events, h.entries)
                if (h.end) {
                    feed.end = h.end
                }
                pages++
                if (!err && h.entries.length >= Api.PUBNUB_PAGE && h.end && pages < 20) {
                    page()
                    return
                }
                liveFeeds[matchId] = feed
                // no events at all: the feed is not (yet) available
                var score = null
                if (Api.countKeys(feed.events) > 0) {
                    score = Api.scoreFromLiveEvents(feed.events)
                    score.period = Api.livePhase(feed.events)
                }
                cb(score)
            })
        }
        page()
    }

    // Run several GETs in parallel; cb(firstError, results[]) when all done.
    function getAll(urls, cb) {
        var left = urls.length
        var results = []
        var firstErr = null
        if (left === 0) {
            cb(null, results)
            return
        }
        urls.forEach(function (url, i) {
            getJson(url, function (err, data) {
                results[i] = data
                if (err && !firstErr) {
                    firstErr = err
                }
                if (--left === 0) {
                    cb(firstErr, results)
                }
            })
        })
    }

    // ------------------------------------------------------------------
    // refresh
    // ------------------------------------------------------------------

    function refreshAll(cb) {
        init()
        if (busy) {
            if (cb) {
                cb(null)
            }
            return
        }
        busy = true
        now = new Date()
        if (isLiiga) {
            refreshLiiga(0, function (err) {
                finish(err, cb)
            })
            return
        }
        if (isShl) {
            refreshShl(function (err) {
                finish(err, cb)
            })
            return
        }
        if (isMetal) {
            refreshMetal(0, function (err) {
                finish(err, cb)
            })
            return
        }
        resolveSeason(0, function (err) {
            if (err) {
                finish(err, cb)
                return
            }
            resolveTournament(function (err2) {
                if (err2) {
                    finish(err2, cb)
                    return
                }
                fetchTournament(function (err3) {
                    finish(err3, cb)
                })
            })
        })
    }

    // --- EHL (live.hockey.no) ------------------------------------------

    // Newest started season owned by NIF hockey (tries this year and the
    // previous one, like live.hockey.no does).
    function resolveSeason(attempt, cb) {
        var year = now.getFullYear() - attempt
        getJson(Api.seasonsUrl(year), function (err, data) {
            if (err) {
                cb(err)
                return
            }
            var list = Api.pickSeasons(data, now)
            if (list.length === 0) {
                if (attempt < 1) {
                    resolveSeason(attempt + 1, cb)
                } else {
                    cb(tr("noSeason"))
                }
                return
            }
            seasonId = list[0].seasonId
            seasonName = Api.seasonLabel(list[0].seasonName)
            cb(null)
        })
    }

    function resolveTournament(cb) {
        getJson(Api.tournamentsInSeasonUrl(seasonId), function (err, data) {
            if (err) {
                cb(err)
                return
            }
            var list = Api.ehlTournaments(data)
            tournaments = list
            var chosen = null
            for (var i = 0; i < list.length; i++) {
                if (list[i].tournamentId === tournamentOverride) {
                    chosen = list[i]
                }
            }
            chosen = chosen || Api.defaultTournament(list)
            if (!chosen) {
                cb(tr("noTournament", seasonName))
                return
            }
            tournamentId = chosen.tournamentId
            tournamentName = chosen.name
            cb(null)
        })
    }

    function fetchTournament(cb) {
        var tid = tournamentId
        getAll([Api.teamsUrl(tid), Api.standingsUrl(tid), Api.matchesUrl(tid),
                Api.playersUrl(tid), Api.goaliesUrl(tid)], function (err, r) {
            if (tid !== tournamentId) {
                cb(null) // tournament changed meanwhile
                return
            }
            var t = Api.teamMap(r[0])
            var rawPlayers = r[3] || []
            Api.applyAbbreviations(t, rawPlayers)
            teams = t
            if (r[1]) {
                standings = Api.normalizeStandings(r[1], t)
            }
            if (r[2]) {
                setMatches(Api.normalizeMatches(r[2], t, now))
            }
            players = Api.normalizePlayers(rawPlayers)
            goalies = Api.normalizeGoalies(r[4] || [])
            fetchLogos()
            refreshLiveScores()
            cb(err)
        })
    }

    // --- Liiga (liiga.fi/api/v2) ---------------------------------------

    // Regular season + playoffs games, standings and player statistics of
    // the current season; falls back to the previous season when the new
    // one has no schedule yet.
    function refreshLiiga(attempt, cb) {
        var season = Liiga.seasonFor(now) - attempt
        getAll([Liiga.gamesUrl(season, "runkosarja"), Liiga.gamesUrl(season, "playoffs"),
                Liiga.standingsUrl(season), Liiga.playersUrl(season)], function (err, r) {
            var regular = r[0] || []
            if (regular.length === 0 && attempt < 1 && !err) {
                refreshLiiga(attempt + 1, cb)
                return
            }
            if (regular.length === 0 && (r[1] || []).length === 0) {
                cb(err || tr("noSeason"))
                return
            }
            var t = Liiga.teamMap(r[2], r[3] || [])
            Liiga.addTeamsFromGames(t, regular)
            seasonId = season
            seasonName = Liiga.seasonLabel(season)
            tournamentId = season
            tournamentName = "Liiga"
            tournaments = []
            teams = t
            logos = Liiga.logoMap(t)
            settings.writeKv(logosKey, JSON.stringify(logos))
            if (r[2]) {
                standings = Liiga.normalizeStandings(r[2], t)
            }
            setMatches(Liiga.normalizeGames([regular, r[1] || []], t))
            Api.refreshStates(matches, now)
            if (r[3]) {
                players = Liiga.normalizePlayers(r[3], t)
            }
            goalies = []
            refreshLiveScores()
            cb(err)
        })
    }

    // --- SHL (www.shl.se/api) ------------------------------------------

    // The site's default season, then regular season + playoff schedule,
    // standings and player / goalie statistics.
    function refreshShl(cb) {
        getJson(Shl.filterUrl(), function (err, filter) {
            var sel = Shl.pickSeason(filter)
            if (!sel) {
                cb(err || tr("noSeason"))
                return
            }
            var urls = [Shl.scheduleUrl(sel.seasonUuid, sel.seriesUuid, sel.regularUuid)]
            if (sel.playoffUuid) {
                urls.push(Shl.scheduleUrl(sel.seasonUuid, sel.seriesUuid, sel.playoffUuid))
            }
            getAll(urls, function (err2, sched) {
                var regular = sched[0]
                if (!regular || !regular.gameInfo) {
                    cb(err2 || tr("noSeason"))
                    return
                }
                var ssgt = regular.ssgtUuid || (filter && filter.ssgtUuid) || ""
                getAll([Shl.standingsUrl(ssgt), Shl.playersUrl(ssgt), Shl.goaliesUrl(ssgt)], function (err3, r) {
                    var t = Shl.teamMap(r[0], regular)
                    seasonId = parseInt(sel.seasonName, 10) || 1
                    seasonName = sel.seasonName
                    ssgtUuid = ssgt
                    tournamentId = seasonId
                    tournamentName = "SHL"
                    tournaments = []
                    teams = t
                    fetchShlLogos(Shl.logoMap(t))
                    if (r[0]) {
                        standings = Shl.normalizeStandings(r[0], t)
                    }
                    setMatches(Shl.mergeKnown(Shl.normalizeGames([{ data: regular, phase: "regularSeason" },
                                                                  { data: sched[1], phase: "playoffs" }], t),
                                              matches))
                    Api.refreshStates(matches, now)
                    if (r[1]) {
                        players = Shl.normalizePlayers(r[1], t)
                    }
                    if (r[2]) {
                        goalies = Shl.normalizeGoalies(r[2], t)
                    }
                    refreshLiveScores()
                    cb(err2 || err3)
                })
            })
        })
    }

    // --- Metal Ligaen (metalligaen.dk) ---------------------------------

    // Matches (regular season + playoffs) and table of the season, player
    // and goalie statistics; falls back to the previous season when the new
    // one has no schedule yet.
    function refreshMetal(attempt, cb) {
        var year = Metal.seasonFor(now) - attempt
        getAll([Metal.matchesUrl(year), Metal.tableUrl(year), Metal.playersUrl(), Metal.goaliesUrl()],
               function (err, r) {
            var list = (r[0] && r[0].matches) || []
            if (list.length === 0 && attempt < 1) {
                refreshMetal(attempt + 1, cb)
                return
            }
            if (list.length === 0) {
                cb(err || tr("noSeason"))
                return
            }
            var t = Metal.teamMap(r[1], r[0])
            seasonId = year
            seasonName = Metal.seasonLabel(year)
            tournamentId = year
            tournamentName = "Metal Ligaen"
            tournaments = []
            teams = t
            logos = Metal.logoMap(t)
            settings.writeKv(logosKey, JSON.stringify(logos))
            if (r[1]) {
                standings = Metal.normalizeStandings(r[1], t)
            }
            setMatches(Metal.normalizeMatches(r[0], t))
            Api.refreshStates(matches, now)
            if (r[2]) {
                players = Metal.normalizePlayers(r[2], t)
            }
            if (r[3]) {
                goalies = Metal.normalizeGoalies(r[3], t)
            }
            liveScores = {}
            // the statistics site is a separate server: its failure must not
            // hide the matches and the table
            cb(r[0] && r[1] ? null : err)
        })
    }

    // SHL logos: SVG fetched as text, cleaned and stored as data: URIs
    // (see Shl.svgDataUri); only teams without a cached logo are fetched.
    function fetchShlLogos(urls) {
        var ids = []
        for (var id in urls) {
            if (urls.hasOwnProperty(id) && String(logos[id] || "").indexOf("data:") !== 0) {
                ids.push(id)
            }
        }
        if (ids.length === 0) {
            return
        }
        var left = ids.length
        var found = {}
        ids.forEach(function (tid) {
            var xhr = new XMLHttpRequest()
            xhr.onreadystatechange = function () {
                if (xhr.readyState !== 4) {
                    return
                }
                if (xhr.status === 200) {
                    var uri = Shl.svgDataUri(xhr.responseText, Qt.btoa)
                    if (uri) {
                        found[tid] = uri
                    }
                }
                if (--left === 0) {
                    var merged = {}
                    var k
                    for (k in logos) {
                        if (logos.hasOwnProperty(k)) {
                            merged[k] = logos[k]
                        }
                    }
                    for (k in found) {
                        if (found.hasOwnProperty(k)) {
                            merged[k] = found[k]
                        }
                    }
                    logos = merged
                    settings.writeKv(logosKey, JSON.stringify(merged))
                }
            }
            xhr.open("GET", urls[tid], true)
            xhr.send()
        })
    }

    // label function for Liiga/Shl.normalizeDetail
    function liigaLabel(key, n) {
        return n !== undefined ? tr(key, n) : tr(key)
    }

    // Apply a live game's state/score (Liiga detail / SHL game-info) to the match list.
    function applyUpdate(matchId, u) {
        var changed = false
        for (var i = 0; i < matches.length; i++) {
            var m = matches[i]
            if (m.matchId !== matchId) {
                continue
            }
            if (u.state === "finished" || u.state === "live") {
                if (m.state !== u.state || m.homeGoals !== u.homeGoals || m.awayGoals !== u.awayGoals) {
                    changed = true
                }
                m.state = u.state
                m.homeGoals = u.homeGoals
                m.awayGoals = u.awayGoals
                m.extra = u.extra
                m.spectators = u.spectators || m.spectators
            }
        }
        return changed
    }

    // ------------------------------------------------------------------

    function setMatches(list) {
        matches = list
        days = Api.matchDays(list)
    }

    function finish(err, cb) {
        loadedOnce = true
        lastError = err || ""
        if (!err) {
            lastUpdated = Qt.formatTime(new Date(), "hh:mm")
            saveCache()
        }
        busy = false
        updated()
        if (cb) {
            cb(err)
        }
    }

    // EHL logos for all teams in one request; cached locally, re-fetched
    // only for teams that do not have one yet. Some teams have no logo of
    // their own, so the club (parent organisation) logo is used as fallback.
    // (Liiga and SHL logos are image URLs that come with the standings.)
    function fetchLogos() {
        if (league !== "ehl") {
            return
        }
        var missing = []
        var orgIds = []
        for (var id in teams) {
            if (teams.hasOwnProperty(id) && !logos[id]) {
                missing.push(id)
                orgIds.push(id)
                if (teams[id].clubOrgId) {
                    orgIds.push(teams[id].clubOrgId)
                }
            }
        }
        if (missing.length === 0) {
            return
        }
        getJson(Api.logosUrl(orgIds), function (err, data) {
            if (err || !data) {
                return
            }
            var found = Api.logoMap(data)
            var merged = {}
            for (var k in logos) {
                if (logos.hasOwnProperty(k)) {
                    merged[k] = logos[k]
                }
            }
            for (var i = 0; i < missing.length; i++) {
                var t = teams[missing[i]]
                var uri = found[missing[i]] || (t && t.clubOrgId ? found[t.clubOrgId] : "")
                if (uri) {
                    merged[missing[i]] = uri
                }
            }
            logos = merged
            settings.writeKv(logosKey, JSON.stringify(merged))
        })
    }

    function logo(teamId) {
        return logos[teamId] || ""
    }

    function teamName(teamId) {
        var t = teams[teamId]
        return t ? t.shortName : ""
    }

    // ------------------------------------------------------------------
    // live polling
    // ------------------------------------------------------------------

    // Called by the timer in the main window. Only does network work when
    // matches are scheduled or running today.
    function tick() {
        now = new Date()
        if (matches.length === 0) {
            return
        }
        var wasLive = liveMatchIds()
        Api.refreshStates(matches, now)
        matches = matches.slice() // notify bindings
        if (!liveUpdates || busy || tournamentId === 0) {
            return
        }
        if (liveMatchIds().length > 0 || wasLive.length > 0) {
            refreshMatchesOnly()
        }
    }

    function liveMatchIds() {
        var ids = []
        for (var i = 0; i < matches.length; i++) {
            if (matches[i].state === "live") {
                ids.push(matches[i].matchId)
            }
        }
        return ids
    }

    function refreshMatchesOnly() {
        var tid = tournamentId
        if (isLiiga) {
            // the season's game list is large: follow live games through
            // their detail instead and reload the standings only
            getJson(Liiga.standingsUrl(seasonId), function (err, data) {
                if (data) {
                    standings = Liiga.normalizeStandings(data, teams)
                }
                refreshLiveScores(function () {
                    if (!err) {
                        lastUpdated = Qt.formatTime(new Date(), "hh:mm")
                        saveCache()
                    }
                    updated()
                })
            })
            return
        }
        if (isMetal) {
            // the match list carries live scores and states
            getAll([Metal.matchesUrl(seasonId), Metal.tableUrl(seasonId)], function (err, r) {
                if (r[0] && r[0].matches) {
                    setMatches(Metal.normalizeMatches(r[0], teams))
                    Api.refreshStates(matches, new Date())
                }
                if (r[1]) {
                    standings = Metal.normalizeStandings(r[1], teams)
                }
                if (!err) {
                    lastUpdated = Qt.formatTime(new Date(), "hh:mm")
                    saveCache()
                }
                updated()
            })
            return
        }
        if (isShl) {
            getJson(Shl.standingsUrl(ssgtUuid), function (err, data) {
                if (data) {
                    standings = Shl.normalizeStandings(data, teams)
                }
                refreshLiveScores(function () {
                    if (!err) {
                        lastUpdated = Qt.formatTime(new Date(), "hh:mm")
                        saveCache()
                    }
                    updated()
                })
            })
            return
        }
        getAll([Api.matchesUrl(tid), Api.standingsUrl(tid)], function (err, r) {
            if (tid !== tournamentId) {
                return
            }
            if (r[0]) {
                setMatches(Api.normalizeMatches(r[0], teams, new Date()))
            }
            if (r[1]) {
                standings = Api.normalizeStandings(r[1], teams)
            }
            refreshLiveScores()
            if (!err) {
                lastUpdated = Qt.formatTime(new Date(), "hh:mm")
                saveCache()
            }
            updated()
        })
    }

    function refreshLiveScores(done) {
        var ids = liveMatchIds()
        if (ids.length === 0 || isMetal) {
            liveScores = {}
            if (done) {
                done()
            }
            return
        }
        if (isShl) {
            // play-by-play is the only live source (see Shl.liveUpdate);
            // game-info confirms the final result
            var urls = []
            ids.forEach(function (id) {
                urls.push(Shl.playByPlayUrl(id))
                urls.push(Shl.gameInfoUrl(id))
            })
            getAll(urls, function (err, r) {
                var scores = {}
                var changed = false
                for (var i = 0; i < ids.length; i++) {
                    var events = r[2 * i]
                    var info = r[2 * i + 1]
                    if (events || info) {
                        var u = Shl.liveUpdate(events, info)
                        changed = applyUpdate(ids[i], u) || changed
                        if (u.state !== "scheduled") {
                            scores[ids[i]] = { home: u.homeGoals, away: u.awayGoals, period: u.period || 0 }
                        }
                    }
                }
                liveScores = scores
                if (changed) {
                    matches = matches.slice()
                }
                if (done) {
                    done()
                }
            })
            return
        }
        if (isLiiga) {
            var season = seasonId
            getAll(ids.map(function (id) { return Liiga.gameUrl(season, id) }), function (err, r) {
                var scores = {}
                var changed = false
                for (var i = 0; i < ids.length; i++) {
                    if (r[i] && r[i].game) {
                        var d = Liiga.normalizeDetail(r[i], teams, liigaLabel)
                        changed = applyUpdate(ids[i], d.update) || changed
                        if (d.update.state !== "scheduled") {
                            scores[ids[i]] = { home: d.update.homeGoals, away: d.update.awayGoals,
                                               period: d.update.period || 0 }
                        }
                    }
                }
                liveScores = scores
                if (changed) {
                    matches = matches.slice()
                }
                if (done) {
                    done()
                }
            })
            return
        }
        getAll(ids.map(function (id) { return Api.goalsUrl(id) }), function (err, r) {
            var scores = {}
            var missing = []
            for (var i = 0; i < ids.length; i++) {
                // live.hockey.no fills the goal list only after the match;
                // while it is empty the score comes from the live events
                // (PubNub, like on its site) - never an invented 0-0
                if (r[i] && r[i].length > 0) {
                    scores[ids[i]] = Api.scoreFromGoals(r[i])
                } else {
                    missing.push(ids[i])
                }
            }
            if (missing.length === 0) {
                liveScores = scores
                if (done) {
                    done()
                }
                return
            }
            var left = missing.length
            missing.forEach(function (id) {
                fetchLiveFeed(id, function (score) {
                    if (score) {
                        scores[id] = score
                    }
                    if (--left === 0) {
                        liveScores = scores
                        if (done) {
                            done()
                        }
                    }
                })
            })
        })
    }

    // Score text for a match row: final result, live score or start time.
    // Period being played (1-3, 4 = overtime, 5 = shootout), 0 = unknown
    function livePeriod(m) {
        if (!m || m.state !== "live") {
            return 0
        }
        var s = liveScores[m.matchId]
        return (s && s.period) || m.livePeriod || 0
    }

    // "Overtime" / "Shootout" while those are played, else ""
    function phaseText(period) {
        if (period === 4) {
            return tr("otLive")
        }
        return period === 5 ? tr("soLive") : ""
    }

    // "LIVE", "LIVE · Overtime", "LIVE · Shootout"
    function liveText(m, period) {
        var p = phaseText(period !== undefined && period > 0 ? period : livePeriod(m))
        return p !== "" ? tr("live") + " · " + p : tr("live")
    }

    function scoreText(m) {
        if (m.state === "finished") {
            return m.homeGoals + " – " + m.awayGoals
        }
        if (m.state === "live") {
            var s = liveScores[m.matchId]
            if (s) {
                return s.home + " – " + s.away
            }
            if (m.homeGoals !== null && m.homeGoals !== undefined) {
                return m.homeGoals + " – " + m.awayGoals
            }
            // running, but no score from the data source (yet): never show
            // an invented 0-0
            return "- – -"
        }
        return m.time
    }

    // ------------------------------------------------------------------
    // match detail
    // ------------------------------------------------------------------

    function findMatch(matchId) {
        for (var i = 0; i < matches.length; i++) {
            if (matches[i].matchId === matchId) {
                return matches[i]
            }
        }
        return null
    }

    function fetchMatchDetail(matchId, cb) {
        if (isMetal) {
            getJson(Metal.matchUrl(matchId), function (err, data) {
                var m = findMatch(matchId) || {}
                var d = Metal.normalizeDetail(data, m, liigaLabel)
                if (d.spectators && m.matchId !== undefined && m.spectators !== d.spectators) {
                    m.spectators = d.spectators
                    matches = matches.slice()
                }
                cb(err, d)
            })
            return
        }
        if (isShl) {
            getAll([Shl.playByPlayUrl(matchId), Shl.gameInfoUrl(matchId)], function (err, r) {
                var m = findMatch(matchId) || {}
                if (r[0] || (r[1] && r[1].gameInfo)) {
                    var u = Shl.liveUpdate(r[0], r[1])
                    if (applyUpdate(matchId, u)) {
                        matches = matches.slice()
                    }
                    if (u.state === "live") {
                        var s = {}
                        for (var k in liveScores) {
                            if (liveScores.hasOwnProperty(k)) {
                                s[k] = liveScores[k]
                            }
                        }
                        s[matchId] = { home: u.homeGoals, away: u.awayGoals, period: u.period || 0 }
                        liveScores = s
                    }
                }
                cb(err, Shl.normalizeDetail(r[0] || [], m, liigaLabel))
            })
            return
        }
        if (isLiiga) {
            var m = findMatch(matchId)
            var season = m && m.season ? m.season : seasonId
            getJson(Liiga.gameUrl(season, matchId), function (err, data) {
                if (!data || !data.game) {
                    cb(err, { goals: [], penalties: [], periods: [] })
                    return
                }
                var d = Liiga.normalizeDetail(data, teams, liigaLabel)
                if (applyUpdate(matchId, d.update)) {
                    if (d.update.state === "live") {
                        var s = {}
                        for (var k in liveScores) {
                            if (liveScores.hasOwnProperty(k)) {
                                s[k] = liveScores[k]
                            }
                        }
                        s[matchId] = { home: d.update.homeGoals, away: d.update.awayGoals,
                                       period: d.update.period || 0 }
                        liveScores = s
                    }
                    matches = matches.slice()
                }
                cb(err, d)
            })
            return
        }
        getAll([Api.goalsUrl(matchId), Api.penaltiesUrl(matchId)], function (err, r) {
            var goals = Api.normalizeGoals(r[0] || [])
            var m = findMatch(matchId)
            var shootout = Api.shootoutFromGoals(r[0] || [])
            var played = 0
            if (m && m.state === "finished") {
                played = (shootout.length > 0 || m.extra) ? 4 : 3
            } else if (m && m.state === "live") {
                played = Math.min(4, livePeriod(m))
            }
            var periods = Api.ehlPeriods(r[0] || [], played, liigaLabel)
            for (var gi = 0; gi < goals.length; gi++) {
                goals[gi].period = Api.localPeriod(goals[gi].period, liigaLabel)
            }
            var penalties = Api.normalizePenalties(r[1] || [])
            for (var qi = 0; qi < penalties.length; qi++) {
                penalties[qi].period = Api.localPeriod(penalties[qi].period, liigaLabel)
            }
            var detail = {
                goals: goals,
                penalties: penalties,
                periods: periods,
                shootout: shootout,
                phase: 0
            }
            // live.hockey.no fills goals and penalties during or after the
            // match, but overtime / shootout and the period being played
            // only reach its site through the live events (PubNub): those
            // are used as long as the match has no official result
            if (!m || m.state === "scheduled" ||
                    (m.state === "finished" && (goals.length > 0 || penalties.length > 0))) {
                cb(err, detail)
                return
            }
            fetchLiveFeed(matchId, function (score) {
                var feed = liveFeeds[matchId]
                if (!feed || Api.countKeys(feed.events) === 0) {
                    cb(err, detail)        // no live events: the API's data
                    return
                }
                if (score && m.state === "live") {
                    var s = {}
                    for (var k in liveScores) {
                        if (liveScores.hasOwnProperty(k)) {
                            s[k] = liveScores[k]
                        }
                    }
                    s[matchId] = score
                    liveScores = s
                }
                // names: the live MatchData, else the match's team members
                if (feed.roster) {
                    cb(null, Api.liveDetail(feed.events, m, liigaLabel, feed.roster))
                    return
                }
                getJson(Api.teamMembersUrl(matchId), function (err2, members) {
                    if (members && members.length) {
                        feed.roster = Api.rosterMap(members)
                    }
                    cb(null, Api.liveDetail(feed.events, m, liigaLabel, feed.roster || {}))
                })
            })
        })
    }

    // Team statistics of a match (shots, faceoffs, power play, penalty
    // kill): cb(err, { home, away }) - see Api.statSide
    function fetchMatchStats(matchId, cb) {
        var m = findMatch(matchId) || {}
        if (isLiiga) {
            var season = m.season || seasonId
            getAll([Liiga.statsUrl(season, matchId), Liiga.gameUrl(season, matchId)], function (err, r) {
                cb(err, Liiga.matchStats(r[0], r[1]))
            })
            return
        }
        if (isShl) {
            getJson(Shl.teamStatsUrl(matchId), function (err, data) {
                cb(err, Shl.matchStats(data))
            })
            return
        }
        if (isMetal) {
            getJson(Metal.matchUrl(matchId), function (err, data) {
                cb(err, Metal.matchStats(data))
            })
            return
        }
        getAll([Api.matchPlayersStatsUrl(tournamentId, matchId), Api.matchGoaliesStatsUrl(tournamentId, matchId),
                Api.goalsUrl(matchId), Api.penaltiesUrl(matchId)], function (err, r) {
            cb(err, Api.ehlMatchStats(r[0], r[1], r[2], r[3], m.homeId, m.awayId))
        })
    }

    function selectTournament(id) {
        tournamentOverride = id
        if (settings) {
            settings.writeKv("tournamentOverride", String(id))
        }
        refreshAll()
    }
}
