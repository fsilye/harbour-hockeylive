import QtQuick 2.6
import Sailfish.Silica 1.0
import "pages"
import "cover"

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

    initialPage: Component { ScoreboardPage { store: window.store; settings: window.settings } }
    cover: Component {
        CoverPage {
            store: window.coverStore
            settings: window.settings
            onStatusChanged: window.coverActive = (status === Cover.Active)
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
            tickAll()
        }
    }

    Component.onCompleted: {
        settings.init()
        started = true
        ensureActiveLoaded()
    }
}
