import QtQuick 2.6
import Sailfish.Silica 1.0
import "pages"
import "cover"

ApplicationWindow {
    id: window

    property alias store: store

    initialPage: Component { ScoreboardPage { store: window.store } }
    cover: Component { CoverPage { store: window.store } }
    allowedOrientations: defaultAllowedOrientations

    Store {
        id: store
    }

    // Live polling: re-evaluates match states every tick and only touches
    // the network while EHL matches are running today.
    Timer {
        interval: Math.max(15, window.store.liveInterval) * 1000
        repeat: true
        running: window.applicationActive
        onTriggered: window.store.tick()
    }

    onApplicationActiveChanged: {
        if (applicationActive) {
            store.tick()
        }
    }

    Component.onCompleted: {
        store.init()
        store.refreshAll()
    }
}
