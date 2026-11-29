import QtQuick 2.6
import Sailfish.Silica 1.0
import "pages"
import "cover"
import "js/api.js" as Api

ApplicationWindow {
    id: window

    property alias settings: settings
    property alias ehlStore: ehlStore
    property alias liigaStore: liigaStore
    property alias shlStore: shlStore
    property alias metalStore: metalStore
    // league shown in the app / on the cover (chosen in Settings)
    readonly property var store: settings.store
    readonly property var coverStore: settings.coverStore

    initialPage: Component {
        ScoreboardPage {
            id: scoreboard
            store: window.store
            settings: window.settings
            Component.onCompleted: window.rootPage = scoreboard
        }
    }
    cover: Component {
        CoverPage {
            store: window.coverStore
            settings: window.settings
            onStatusChanged: {
                window.coverActive = (status === Cover.Active)
                console.log("HockeyLive: cover status " + status + ", app active " + window.applicationActive)
                // the order of this and applicationActive going false is
                // not fixed: any visible cover counts
                if (window.coverActive) {
                    window.coverSeen = true
                }
            }
        }
    }
    allowedOrientations: defaultAllowedOrientations

    Settings {
        id: settings
        ehlStore: ehlStore
        liigaStore: liigaStore
        shlStore: shlStore
        metalStore: metalStore
        // load the leagues of the favorite teams when they are needed
        onFavoritesChanged: window.ensureActiveLoaded()
        onFavoritesVisibleChanged: window.ensureActiveLoaded()
        onCoverFavoritesChanged: window.ensureActiveLoaded()
    }

    Store {
        id: ehlStore
        settings: settings
        league: "ehl"
    }

    Store {
        id: liigaStore
        settings: settings
        league: "liiga"
    }

    Store {
        id: shlStore
        settings: settings
        league: "shl"
    }

    Store {
        id: metalStore
        settings: settings
        league: "metal"
    }

    property bool started: false
    // the cover is visible on the home screen (live scores keep updating)
    property bool coverActive: false

    // The stores that are shown and therefore loaded and polled: the app's
    // league, the cover's league, and the favorite teams' leagues while the
    // favorites page or the favorites cover is shown.
    function activeStores() {
        var list = [store]
        if (coverStore && list.indexOf(coverStore) === -1) {
            list.push(coverStore)
        }
        if (settings.coverFavorites || settings.favoritesVisible) {
            var fav = settings.favoriteStores()
            for (var i = 0; i < fav.length; i++) {
                if (list.indexOf(fav[i]) === -1) {
                    list.push(fav[i])
                }
            }
        }
        return list
    }

    function ensureActiveLoaded() {
        var list = activeStores()
        for (var i = 0; i < list.length; i++) {
            ensureLoaded(list[i])
        }
    }

    // First look at a league in this session: show the cache, then fetch.
    function ensureLoaded(s) {
        if (!started || !s) {
            return
        }
        s.init()
        if (!s.loadedOnce && !s.busy) {
            s.refreshAll()
        }
    }

    onStoreChanged: ensureLoaded(store)
    onCoverStoreChanged: ensureLoaded(coverStore)


    // Live polling: re-evaluates match states every tick and only touches
    // the network while matches are running today.
    Timer {
        interval: Math.max(15, window.settings.liveInterval) * 1000
        repeat: true
        running: window.applicationActive || window.coverActive
        onTriggered: window.tickAll()
    }

    function tickAll() {
        var list = activeStores()
        for (var i = 0; i < list.length; i++) {
            list[i].tick()
        }
    }

    onApplicationActiveChanged: {
        if (applicationActive) {
            if (coverSeen) {
                // after the window is shown again and the page stack is idle
                openFromCover.restart()
            }
            coverSeen = false
            tickAll()
        } else {
            // a cover that was already visible before the app went to the
            // background (status unchanged) counts too
            coverSeen = coverActive
        }
    }

    Timer {
        id: openFromCover
        interval: 50
        onTriggered: {
            if (window.pageStack.busy) {
                restart()
                return
            }
            try {
                window.openCoverView()
            } catch (e) {
                console.log("HockeyLive: opening from cover failed: " + e)
            }
        }
    }

    // the scoreboard (bottom of the page stack)
    property var rootPage: null
    // the cover was shown on the home screen while the app was in the
    // background: the app is opened from the cover (not e.g. by unlocking
    // the device with the app on top)
    property bool coverSeen: false

    // Opens the page with what the cover shows: the favorites page, the
    // standings of the cover's league, or the scoreboard of the cover's
    // league at today's matches.
    function openCoverView() {
        console.log("HockeyLive: opened from cover: " + settings.coverView)
        if (!rootPage) {
            console.log("HockeyLive: no scoreboard page")
            return
        }
        var favorites = settings.coverFavorites
        var target = settings.effectiveCoverLeague
        var s = settings.storeFor(target)
        var today = Api.dayKey(s.now)
        var hasToday = false
        for (var i = 0; i < s.matches.length; i++) {
            if (s.matches[i].day === today) {
                hasToday = true
                break
            }
        }
        if (pageStack.depth > 1) {
            pageStack.pop(rootPage, PageStackAction.Immediate)
        }
        if (favorites) {
            pageStack.push(Qt.resolvedUrl("pages/FavoritesPage.qml"), { settings: settings },
                           PageStackAction.Immediate)
            return
        }
        settings.setLeague(target)
        if (hasToday) {
            rootPage.day = ""
            rootPage.pickDefaultDay()
        } else {
            pageStack.push(Qt.resolvedUrl("pages/StandingsPage.qml"), { store: settings.store },
                           PageStackAction.Immediate)
        }
    }

    Component.onCompleted: {
        settings.init()
        started = true
        ensureActiveLoaded()
    }
}
