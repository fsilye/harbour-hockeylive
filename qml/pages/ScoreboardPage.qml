import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

// Scoreboard (initial page): the matches of one match day with live
// scores. Arrows step between match days; pulley leads to other views.
Page {
    id: page

    property var store
    property var settings
    property string day: ""

    // the leagues offered in the pull-down menu
    readonly property var otherLeagues: settings ? settings.leagues.filter(function (l) { return l !== settings.league }) : []

    readonly property var days: store.days
    readonly property int dayIndex: days.indexOf(day)
    readonly property var dayMatches: store.matches.filter(function (m) { return m.day === page.day })

    function pickDefaultDay() {
        if (days.length === 0) {
            return
        }
        if (day === "" || days.indexOf(day) === -1) {
            var today = Qt.formatDate(new Date(), "yyyy-MM-dd")
            var chosen = days[days.length - 1]
            for (var i = 0; i < days.length; i++) {
                if (days[i] >= today) {
                    chosen = days[i]
                    break
                }
            }
            day = chosen
        }
    }

    onDaysChanged: pickDefaultDay()
    // switched league: start again from today
    onStoreChanged: {
        day = ""
        pickDefaultDay()
    }
    Component.onCompleted: pickDefaultDay()

    SilicaListView {
        id: list

        anchors.fill: parent
        model: page.dayMatches

        PullDownMenu {
            busy: page.store.busy
            MenuItem {
                text: page.store.tr("settings")
                onClicked: pageStack.push(Qt.resolvedUrl("SettingsPage.qml"), { settings: page.settings })
            }
            MenuItem {
                text: page.store.tr("favorites")
                onClicked: pageStack.push(Qt.resolvedUrl("FavoritesPage.qml"), { settings: page.settings })
            }
            Repeater {
                model: page.otherLeagues
                MenuItem {
                    text: page.store.tr("switchLeague", page.settings.leagueName(modelData))
                    onClicked: page.settings.setLeague(modelData)
                }
            }
            MenuItem {
                text: page.store.tr("statistics")
                onClicked: pageStack.push(Qt.resolvedUrl("StatsPage.qml"), { store: page.store })
            }
            MenuItem {
                text: page.store.tr("schedule")
                onClicked: pageStack.push(Qt.resolvedUrl("SchedulePage.qml"), { store: page.store })
            }
            MenuItem {
                text: page.store.tr("standings")
                onClicked: pageStack.push(Qt.resolvedUrl("StandingsPage.qml"), { store: page.store })
            }
            MenuItem {
                text: page.store.tr("refresh")
                onClicked: page.store.refreshAll()
            }
        }

        header: Column {
            width: list.width

            PageHeader {
                title: page.store.tr("scoreboard")
                description: page.store.tournamentName + " " + page.store.seasonName
            }

            Item {
                width: parent.width
                height: Theme.itemSizeSmall

                IconButton {
                    id: prevButton
                    anchors {
                        left: parent.left
                        leftMargin: Theme.horizontalPageMargin - Theme.paddingMedium
                        verticalCenter: parent.verticalCenter
                    }
                    icon.source: "image://theme/icon-m-left"
                    enabled: page.dayIndex > 0
                    onClicked: page.day = page.days[page.dayIndex - 1]
                }
                Label {
                    anchors {
                        left: prevButton.right
                        right: nextButton.left
                        verticalCenter: parent.verticalCenter
                    }
                    horizontalAlignment: Text.AlignHCenter
                    text: page.day !== "" ? page.store.dayLabel(page.day) : ""
                    color: Theme.highlightColor
                    font.pixelSize: Theme.fontSizeMedium
                    truncationMode: TruncationMode.Fade
                }
                IconButton {
                    id: nextButton
                    anchors {
                        right: parent.right
                        rightMargin: Theme.horizontalPageMargin - Theme.paddingMedium
                        verticalCenter: parent.verticalCenter
                    }
                    icon.source: "image://theme/icon-m-right"
                    enabled: page.dayIndex >= 0 && page.dayIndex < page.days.length - 1
                    onClicked: page.day = page.days[page.dayIndex + 1]
                }
            }
        }

        delegate: MatchItem {
            store: page.store
            match: modelData
            showRound: true
            onClicked: pageStack.push(Qt.resolvedUrl("MatchPage.qml"), { store: page.store, matchId: modelData.matchId })
        }

        footer: Item {
            width: list.width
            height: footerLabel.height + 2 * Theme.paddingLarge

            Label {
                id: footerLabel
                y: Theme.paddingLarge
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
                text: page.store.busy ? page.store.tr("updating")
                                      : page.store.tr("updated", page.store.lastUpdated || page.store.tr("never")) +
                                        (page.store.liveMatchIds().length > 0 && page.store.liveUpdates
                                         ? "  ·  " + page.store.tr("liveAuto") : "")
            }
        }

        ViewPlaceholder {
            enabled: page.dayMatches.length === 0 && !page.store.busy
            text: page.store.lastError !== "" ? page.store.lastError
                                              : (page.days.length === 0 ? page.store.tr("noData") : page.store.tr("noMatchesDay"))
            hintText: page.store.tr("pullToRefresh")
        }

        BusyIndicator {
            anchors.centerIn: parent
            size: BusyIndicatorSize.Large
            running: page.store.busy && page.store.matches.length === 0
        }

        VerticalScrollDecorator { }
    }
}
