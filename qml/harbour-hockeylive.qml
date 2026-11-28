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
    cover: Component { CoverPage { store: window.coverStore; settings: window.settings } }
    allowedOrientations: defaultAllowedOrientations

    Settings {
        id: settings
        ehlStore: ehlStore
        liigaStore: liigaStore
        shlStore: shlStore
        metalStore: metalStore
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

    function activeStores() {
        return store === coverStore ? [store] : [store, coverStore]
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
        running: window.applicationActive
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
        var list = activeStores()
        for (var i = 0; i < list.length; i++) {
            ensureLoaded(list[i])
        }
    }
}
