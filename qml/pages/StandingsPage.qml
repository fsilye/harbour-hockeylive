import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

Page {
    id: page

    property var store

    // Page header and column titles stay fixed above the list.
    Column {
        id: top
        width: parent.width
        PageHeader {
            title: page.store.tr("standings")
            description: page.store.tournamentName + " " + page.store.seasonName
        }
        StandingItem {
            store: page.store
            header: true
        }
    }

    SilicaListView {
        id: list

        anchors {
            top: top.bottom
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        clip: true
        model: page.store.standings

        PullDownMenu {
            busy: page.store.busy
            MenuItem {
                text: page.store.tr("refresh")
                onClicked: page.store.refreshAll()
            }
        }

        delegate: StandingItem {
            store: page.store
            row: modelData
            onClicked: pageStack.push(Qt.resolvedUrl("SchedulePage.qml"),
                                      { store: page.store, teamId: modelData.teamId })
        }

        footer: Label {
            x: Theme.horizontalPageMargin
            width: list.width - 2 * Theme.horizontalPageMargin
            topPadding: Theme.paddingLarge
            bottomPadding: Theme.paddingLarge
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeTiny
            color: Theme.secondaryColor
            text: page.store.tr("legendStandings")
        }

        ViewPlaceholder {
            enabled: page.store.standings.length === 0 && !page.store.busy
            text: page.store.lastError !== "" ? page.store.lastError : page.store.tr("noData")
            hintText: page.store.tr("pullToRefresh")
        }

        VerticalScrollDecorator { }
    }
}
