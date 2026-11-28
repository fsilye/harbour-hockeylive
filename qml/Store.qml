import QtQuick 2.6
import QtQuick.LocalStorage 2.0
import "js/api.js" as Api
import "js/i18n.js" as I18n

// Central data store: settings, cache, network access and translations.
// Pages get the store as a property and only read it / call its methods.
QtObject {
    id: store

    // --- settings (persisted) ---
    property string languageSetting: "auto"   // "auto" | "nb" | "en"
    property bool liveUpdates: true
    property int liveInterval: 30             // seconds
    property int tournamentOverride: 0        // 0 = automatic (main EHL series)

    // --- derived ---
    readonly property string lang: I18n.resolve(languageSetting, Qt.locale().name)

    // --- session state ---
    property int seasonId: 0
    property string seasonName: ""
    property int tournamentId: 0
    property string tournamentName: "EHL"
    property var tournaments: []              // EHL tournaments in the season
    property bool busy: false
    property string lastError: ""
    property string lastUpdated: ""
    property var now: new Date()              // ticks every 30 s for live states

    // --- data ---
    property var teams: ({})                  // teamId -> { name, shortName, abbr }
    property var logos: ({})                  // teamId -> data: URI
    property var standings: []
    property var matches: []
    property var days: []
    property var liveScores: ({})             // matchId -> { home, away }
    property var players: []
    property var goalies: []

    signal updated

    property var db: null
    property bool initialized: false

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

    // ------------------------------------------------------------------
    // persistence
    // ------------------------------------------------------------------

    function init() {
        if (initialized) {
            return
        }
        initialized = true
        try {
            db = LocalStorage.openDatabaseSync("HockeyLive", "1.0", "Hockey Live cache", 20000000)
            db.transaction(function (tx) {
                tx.executeSql("CREATE TABLE IF NOT EXISTS kv (key TEXT PRIMARY KEY, value TEXT)")
            })
        } catch (e) {
            db = null
            console.log("HockeyLive: no local database: " + e)
        }
        languageSetting = readKv("languageSetting") || "auto"
        liveUpdates = readKv("liveUpdates") !== "false"
        liveInterval = parseInt(readKv("liveInterval"), 10) || 30
        tournamentOverride = parseInt(readKv("tournamentOverride"), 10) || 0
        loadCache()
    }

    function readKv(key) {
        var out = ""
        if (!db) {
            return out
        }
        try {
            db.readTransaction(function (tx) {
                var r = tx.executeSql("SELECT value FROM kv WHERE key=?", [key])
                if (r.rows.length > 0) {
                    out = r.rows.item(0).value
                }
            })
        } catch (e) {
            console.log("HockeyLive: read " + key + ": " + e)
        }
        return out
    }

    function writeKv(key, value) {
        if (!db) {
            return
        }
        try {
            db.transaction(function (tx) {
                tx.executeSql("INSERT OR REPLACE INTO kv (key, value) VALUES (?, ?)", [key, value])
            })
        } catch (e) {
            console.log("HockeyLive: write " + key + ": " + e)
        }
    }

    function readJson(key, fallback) {
        var raw = readKv(key)
        if (!raw) {
            return fallback
        }
        try {
            return JSON.parse(raw)
        } catch (e) {
            return fallback
        }
    }

    function saveSettings() {
        writeKv("languageSetting", languageSetting)
        writeKv("liveUpdates", liveUpdates ? "true" : "false")
        writeKv("liveInterval", String(liveInterval))
        writeKv("tournamentOverride", String(tournamentOverride))
    }

    function saveCache() {
        writeKv("cache", JSON.stringify({
            seasonId: seasonId, seasonName: seasonName,
            tournamentId: tournamentId, tournamentName: tournamentName,
            tournaments: tournaments, teams: teams, standings: standings,
            matches: matches, players: players, goalies: goalies,
            lastUpdated: lastUpdated
        }))
    }

    function loadCache() {
        var c = readJson("cache", null)
        if (c) {
            seasonId = c.seasonId || 0
            seasonName = c.seasonName || ""
            tournamentId = c.tournamentId || 0
            tournamentName = c.tournamentName || "EHL"
            tournaments = c.tournaments || []
            teams = c.teams || {}
            standings = c.standings || []
            setMatches(c.matches || [])
            players = c.players || []
            goalies = c.goalies || []
            lastUpdated = c.lastUpdated || ""
        }
        logos = readJson("logos", {})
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

    function setMatches(list) {
        matches = list
        days = Api.matchDays(list)
    }

    function finish(err, cb) {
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

    // Logos for all teams in one request; cached locally, re-fetched only
    // for teams that do not have one yet. Some teams have no logo of their
    // own, so the club (parent organisation) logo is used as fallback.
    function fetchLogos() {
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
            writeKv("logos", JSON.stringify(merged))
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
    // EHL matches are scheduled or running today.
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

    function refreshLiveScores() {
        var ids = liveMatchIds()
        if (ids.length === 0) {
            liveScores = {}
            return
        }
        getAll(ids.map(function (id) { return Api.goalsUrl(id) }), function (err, r) {
            var scores = {}
            for (var i = 0; i < ids.length; i++) {
                if (r[i]) {
                    scores[ids[i]] = Api.scoreFromGoals(r[i])
                }
            }
            liveScores = scores
        })
    }

    // Score text for a match row: final result, live score or start time.
    function scoreText(m) {
        if (m.state === "finished") {
            return m.homeGoals + " – " + m.awayGoals
        }
        if (m.state === "live") {
            var s = liveScores[m.matchId]
            return s ? s.home + " – " + s.away : "0 – 0"
        }
        return m.time
    }

    // ------------------------------------------------------------------
    // match detail
    // ------------------------------------------------------------------

    function fetchMatchDetail(matchId, cb) {
        getAll([Api.goalsUrl(matchId), Api.penaltiesUrl(matchId)], function (err, r) {
            var goals = Api.normalizeGoals(r[0] || [])
            cb(err, {
                goals: goals,
                penalties: Api.normalizePenalties(r[1] || []),
                periods: Api.periodScores(goals)
            })
        })
    }

    function selectTournament(id) {
        tournamentOverride = id
        saveSettings()
        refreshAll()
    }

    Component.onCompleted: init()
}
