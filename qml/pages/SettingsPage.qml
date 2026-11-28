import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    id: page

    property var store

    readonly property var languages: ["auto", "nb", "en"]

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingMedium

            PageHeader { title: page.store.tr("settings") }

            ComboBox {
                width: parent.width
                label: page.store.tr("language")
                currentIndex: Math.max(0, page.languages.indexOf(page.store.languageSetting))
                menu: ContextMenu {
                    MenuItem { text: page.store.tr("langAuto") }
                    MenuItem { text: page.store.tr("langNb") }
                    MenuItem { text: page.store.tr("langEn") }
                }
                onCurrentIndexChanged: {
                    var v = page.languages[currentIndex]
                    if (v !== page.store.languageSetting) {
                        page.store.languageSetting = v
                        page.store.saveSettings()
                    }
                }
            }

            ComboBox {
                id: tournamentBox
                width: parent.width
                label: page.store.tr("tournament")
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
                text: page.store.tr("liveUpdates")
                description: page.store.tr("liveUpdatesDesc")
                checked: page.store.liveUpdates
                onCheckedChanged: {
                    if (checked !== page.store.liveUpdates) {
                        page.store.liveUpdates = checked
                        page.store.saveSettings()
                    }
                }
            }

            Slider {
                width: parent.width
                enabled: page.store.liveUpdates
                minimumValue: 15
                maximumValue: 120
                stepSize: 15
                value: page.store.liveInterval
                label: page.store.tr("interval")
                valueText: page.store.tr("seconds", value)
                onDownChanged: {
                    if (!down && value !== page.store.liveInterval) {
                        page.store.liveInterval = value
                        page.store.saveSettings()
                    }
                }
            }

            SectionHeader { text: page.store.tr("about") }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryColor
                text: page.store.tr("dataSource") + "\n\n" + page.store.tr("logosNote") + "\n\n" +
                      page.store.tr("season") + ": " + page.store.seasonName + "  ·  " +
                      page.store.tr("tournament") + ": " + page.store.tournamentName + "\n" +
                      page.store.tr("updated", page.store.lastUpdated || page.store.tr("never"))
            }
        }

        VerticalScrollDecorator { }
    }
}
