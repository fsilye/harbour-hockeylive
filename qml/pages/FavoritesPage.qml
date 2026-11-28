import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../js/favorites.js" as Fav

// The favorite teams of all leagues with their running and coming matches.
// Teams are marked with the star on a match page.
Page {
    id: page

    property var settings

    readonly property int perTeam: 3   // matches shown per team

    function refreshAll() {
        var stores = settings.favoriteStores()
        for (var i = 0; i < stores.length; i++) {
            stores[i].refreshAll()
        }
    }

    // While the page is shown, the favorites' leagues are loaded and polled
    // (see the main window).
    onStatusChanged: {
        if (status === PageStatus.Active) {
            settings.favoritesVisible = true
        } else if (status === PageStatus.Inactive) {
            settings.favoritesVisible = false
        }
    }
    Component.onDestruction: settings.favoritesVisible = false

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            busy: {
                var stores = page.settings.favoriteStores()
                for (var i = 0; i < stores.length; i++) {
                    if (stores[i].busy) {
                        return true
                    }
                }
                return false
            }
            MenuItem {
                text: page.settings.tr("refresh")
                onClicked: page.refreshAll()
            }
        }

        Column {
            id: column
            width: parent.width

            PageHeader { title: page.settings.tr("favoriteTeams") }

            Repeater {
                model: page.settings.favorites

                delegate: Column {
                    id: team

                    readonly property var fav: modelData
                    readonly property var store: page.settings.storeFor(fav.league)
                    readonly property var list: store ? Fav.upcoming(store.matches, fav.teamId, store.now, page.perTeam) : []

                    width: column.width

                    // team header: logo, name, league, star to remove
                    Item {
                        width: parent.width
                        height: Theme.itemSizeMedium

                        TeamLogo {
                            id: logo
                            x: Theme.horizontalPageMargin
                            anchors.verticalCenter: parent.verticalCenter
                            store: team.store
                            teamId: team.fav.teamId
                            abbr: team.fav.abbr
                        }
                        Column {
                            anchors {
                                left: logo.right
                                leftMargin: Theme.paddingMedium
                                right: star.left
                                verticalCenter: parent.verticalCenter
                            }
                            Label {
                                width: parent.width
                                text: (team.store && team.store.teamName(team.fav.teamId)) || team.fav.name
                                color: Theme.highlightColor
                                truncationMode: TruncationMode.Fade
                            }
                            Label {
                                width: parent.width
                                text: page.settings.leagueName(team.fav.league)
                                font.pixelSize: Theme.fontSizeExtraSmall
                                color: Theme.secondaryHighlightColor
                                truncationMode: TruncationMode.Fade
                            }
                        }
                        FavoriteButton {
                            id: star
                            anchors {
                                right: parent.right
                                rightMargin: Theme.horizontalPageMargin - Theme.paddingMedium
                                verticalCenter: parent.verticalCenter
                            }
                            store: team.store
                            teamId: team.fav.teamId
                            name: team.fav.name
                            abbr: team.fav.abbr
                        }
                    }

                    Repeater {
                        model: team.list
                        delegate: MatchItem {
                            store: team.store
                            match: modelData
                            subtitle: team.store.shortDay(modelData.day)
                            onClicked: pageStack.push(Qt.resolvedUrl("MatchPage.qml"),
                                                      { store: team.store, matchId: modelData.matchId })
                        }
                    }

                    Label {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * Theme.horizontalPageMargin
                        visible: team.list.length === 0
                        height: visible ? implicitHeight + Theme.paddingLarge : 0
                        text: team.store && team.store.busy ? page.settings.tr("updating") : page.settings.tr("noUpcoming")
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.secondaryColor
                    }
                }
            }
        }

        ViewPlaceholder {
            enabled: page.settings.favorites.length === 0
            text: page.settings.tr("noFavorites")
            hintText: page.settings.tr("noFavoritesHint")
        }

        VerticalScrollDecorator { }
    }
}
