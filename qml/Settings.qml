import QtQuick 2.6
import QtQuick.LocalStorage 2.0
import "js/i18n.js" as I18n

// App-wide settings shared by both league stores, plus the local database
// (key/value table) the stores use for their caches.
QtObject {
    id: settings

    property string languageSetting: "auto"   // "auto" | "nb" | "en" | "fi" | "sv" | "da"
    property bool liveUpdates: true
    property int liveInterval: 30             // seconds
    property string league: "ehl"             // league shown in the app: "ehl" | "liiga" | "shl" | "metal"
    property string coverLeague: "app"        // "app" (same as app) | "ehl" | "liiga" | "shl" | "metal"

    readonly property var leagues: ["ehl", "liiga", "shl", "metal"]

    readonly property string lang: I18n.resolve(languageSetting, Qt.locale().name)
    readonly property string effectiveCoverLeague: coverLeague === "app" ? league : coverLeague

    // set by the main window
    property QtObject ehlStore: null
    property QtObject liigaStore: null
    property QtObject shlStore: null
    property QtObject metalStore: null
    readonly property QtObject store: storeFor(league)
    readonly property QtObject coverStore: storeFor(effectiveCoverLeague)

    function storeFor(l) {
        if (l === "liiga") {
            return liigaStore
        }
        if (l === "shl") {
            return shlStore
        }
        return l === "metal" ? metalStore : ehlStore
    }

    property var db: null
    property bool initialized: false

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
        var l = readKv("league")
        league = leagues.indexOf(l) !== -1 ? l : "ehl"
        var c = readKv("coverLeague")
        coverLeague = leagues.indexOf(c) !== -1 ? c : "app"
    }

    function save() {
        writeKv("languageSetting", languageSetting)
        writeKv("liveUpdates", liveUpdates ? "true" : "false")
        writeKv("liveInterval", String(liveInterval))
        writeKv("league", league)
        writeKv("coverLeague", coverLeague)
    }

    function setLeague(l) {
        if (l !== league) {
            league = l
            save()
        }
    }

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

    function leagueName(l) {
        var keys = { liiga: "leagueLiiga", shl: "leagueShl", metal: "leagueMetal" }
        return tr(keys[l] || "leagueEhl")
    }

    // ------------------------------------------------------------------
    // key/value storage
    // ------------------------------------------------------------------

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

    Component.onCompleted: init()
}
