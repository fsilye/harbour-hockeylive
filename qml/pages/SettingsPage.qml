import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    id: page

    property var settings
    // follows the league chosen below
    readonly property var store: settings.store

    readonly property var languages: ["auto", "nb", "en", "fi", "sv", "da"]
    readonly property var leagues: ["ehl", "liiga", "shl", "metal"]
    readonly property var coverLeagues: ["app", "ehl", "liiga", "shl", "metal", "favorites"]

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingMedium

            PageHeader { title: page.settings.tr("settings") }

            ComboBox {
                width: parent.width
                label: page.settings.tr("league")
                currentIndex: Math.max(0, page.leagues.indexOf(page.settings.league))
                menu: ContextMenu {
                    MenuItem { text: page.settings.tr("leagueEhl") }
                    MenuItem { text: page.settings.tr("leagueLiiga") }
                    MenuItem { text: page.settings.tr("leagueShl") }
                    MenuItem { text: page.settings.tr("leagueMetal") }
                }
                onCurrentIndexChanged: page.settings.setLeague(page.leagues[currentIndex])
            }

            ComboBox {
                width: parent.width
                label: page.settings.tr("coverLeague")
                description: page.settings.tr("coverDesc")
                currentIndex: Math.max(0, page.coverLeagues.indexOf(page.settings.coverLeague))
                menu: ContextMenu {
                    MenuItem { text: page.settings.tr("coverSame") }
                    MenuItem { text: page.settings.tr("leagueEhl") }
                    MenuItem { text: page.settings.tr("leagueLiiga") }
                    MenuItem { text: page.settings.tr("leagueShl") }
                    MenuItem { text: page.settings.tr("leagueMetal") }
                    MenuItem { text: page.settings.tr("coverFavorites") }
                }
                onCurrentIndexChanged: {
                    var v = page.coverLeagues[currentIndex]
                    if (v !== page.settings.coverLeague) {
                        page.settings.coverLeague = v
                        page.settings.save()
                    }
                }
            }

            ComboBox {
                width: parent.width
                label: page.settings.tr("language")
                currentIndex: Math.max(0, page.languages.indexOf(page.settings.languageSetting))
                menu: ContextMenu {
                    MenuItem { text: page.settings.tr("langAuto") }
                    MenuItem { text: page.settings.tr("langNb") }
                    MenuItem { text: page.settings.tr("langEn") }
                    MenuItem { text: page.settings.tr("langFi") }
                    MenuItem { text: page.settings.tr("langSv") }
                    MenuItem { text: page.settings.tr("langDa") }
                }
                onCurrentIndexChanged: {
                    var v = page.languages[currentIndex]
                    if (v !== page.settings.languageSetting) {
                        page.settings.languageSetting = v
                        page.settings.save()
                    }
                }
            }

            ComboBox {
                id: tournamentBox
                width: parent.width
                label: page.settings.tr("tournament")
                visible: page.store.tournaments.length > 1
                currentIndex: {
                    var list = page.store.tournaments
                    for (var i = 0; i < list.length; i++) {
                        if (list[i].tournamentId === page.store.tournamentId) {
                            return i
                        }
                    }
                    return 0
                }
                menu: ContextMenu {
                    Repeater {
                        model: page.store.tournaments
                        MenuItem { text: modelData.name }
                    }
                    onActivated: {
                        var t = page.store.tournaments[index]
                        if (t && t.tournamentId !== page.store.tournamentId) {
                            page.store.selectTournament(t.tournamentId)
                        }
                    }
                }
            }

            TextSwitch {
                width: parent.width
                text: page.settings.tr("liveUpdates")
                description: page.settings.tr("liveUpdatesDesc")
                checked: page.settings.liveUpdates
                onCheckedChanged: {
                    if (checked !== page.settings.liveUpdates) {
                        page.settings.liveUpdates = checked
                        page.settings.save()
                    }
                }
            }

            Slider {
                width: parent.width
                enabled: page.settings.liveUpdates
                minimumValue: 15
                maximumValue: 120
                stepSize: 15
                value: page.settings.liveInterval
                label: page.settings.tr("interval")
                valueText: page.settings.tr("seconds", value)
                onDownChanged: {
                    if (!down && value !== page.settings.liveInterval) {
                        page.settings.liveInterval = value
                        page.settings.save()
                    }
                }
            }

            SectionHeader { text: page.settings.tr("about") }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryColor
                text: page.settings.tr("dataSource") + "\n" + page.settings.tr("dataSourceLiiga") + "\n" +
                      page.settings.tr("dataSourceShl") + "\n" +
                      page.settings.tr("dataSourceMetal") + "\n\n" +
                      page.settings.tr("logosNote") + "\n\n" +
                      page.store.tournamentName + " " + page.store.seasonName + "  ·  " +
                      page.settings.tr("updated", page.store.lastUpdated || page.settings.tr("never"))
            }
        }

        VerticalScrollDecorator { }
    }
}
