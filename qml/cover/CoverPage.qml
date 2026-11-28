import QtQuick 2.6
import Sailfish.Silica 1.0
import "../js/api.js" as Api

// Today's matches with (live) scores; the top of the table otherwise.
// Shows the league chosen under Settings > League on cover.
CoverBackground {
    id: cover

    property var store
    property var settings

    readonly property string today: Api.dayKey(store.now)
    readonly property var todays: store.matches.filter(function (m) { return m.day === cover.today })

    Column {
        anchors {
            top: parent.top
            topMargin: Theme.paddingLarge
            left: parent.left
            right: parent.right
            leftMargin: Theme.paddingLarge
            rightMargin: Theme.paddingLarge
        }
        spacing: Theme.paddingSmall

        Label {
            width: parent.width
            text: cover.store.leagueShortName + " · " +
                  (cover.todays.length > 0 ? cover.store.tr("today") : cover.store.tr("standings"))
            color: Theme.highlightColor
            font.pixelSize: Theme.fontSizeSmall
            truncationMode: TruncationMode.Fade
        }

        Repeater {
            model: cover.todays.length > 0 ? cover.todays.slice(0, 5) : []
            delegate: Item {
                width: parent.width
                height: Theme.fontSizeExtraSmall * 1.7
                Label {
                    anchors.left: parent.left
                    width: parent.width - scoreLabel.width - Theme.paddingSmall
                    text: modelData.homeAbbr + "–" + modelData.awayAbbr
                    font.pixelSize: Theme.fontSizeExtraSmall
                    truncationMode: TruncationMode.Fade
                }
                Label {
                    id: scoreLabel
                    anchors.right: parent.right
                    text: cover.store.scoreText(modelData)
                    font.pixelSize: Theme.fontSizeExtraSmall
                    font.bold: modelData.state !== "scheduled"
                    color: modelData.state === "live" ? Theme.highlightColor : Theme.primaryColor
                }
            }
        }

        Repeater {
            model: cover.todays.length === 0 ? cover.store.standings.slice(0, 5) : []
            delegate: Item {
                width: parent.width
                height: Theme.fontSizeSmall * 1.6
                Label {
                    anchors.left: parent.left
                    width: parent.width * 0.75
                    text: modelData.position + ". " + modelData.name
                    font.pixelSize: Theme.fontSizeSmall
                    truncationMode: TruncationMode.Fade
                }
                Label {
                    anchors.right: parent.right
                    text: modelData.points
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: true
                }
            }
        }
    }

    CoverActionList {
        CoverAction {
            iconSource: "image://theme/icon-cover-refresh"
            onTriggered: cover.store.refreshAll()
        }
    }
}
