import QtQuick 2.6
import Sailfish.Silica 1.0

// One match: home logo + name, score / start time, away name + logo.
// Example: MatchItem { store: page.store; match: modelData }
ListItem {
    id: item

    property var store
    property var match
    property bool showRound: false
    // text under the start time of a coming match (default: the round when
    // showRound is set), e.g. the day on the favorites page
    property string subtitle: ""

    readonly property bool live: match.state === "live"
    readonly property bool finished: match.state === "finished"

    contentHeight: Theme.itemSizeExtraLarge * 1.35

    Rectangle {
        anchors.fill: parent
        visible: item.live
        color: Theme.rgba(Theme.highlightBackgroundColor, 0.12)
    }

    // home | score | away, each team as logo above its name
    Item {
        id: row
        x: Theme.horizontalPageMargin
        width: parent.width - 2 * Theme.horizontalPageMargin
        height: parent.height

        readonly property real sideWidth: (width - scoreBox.width) / 2

        Column {
            width: row.sideWidth
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.paddingSmall

            TeamLogo {
                anchors.horizontalCenter: parent.horizontalCenter
                store: item.store
                teamId: item.match.homeId
                abbr: item.match.homeAbbr
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: item.match.home
                truncationMode: TruncationMode.Fade
                font.pixelSize: Theme.fontSizeExtraSmall
                color: item.highlighted ? Theme.highlightColor : Theme.primaryColor
            }
        }

        Column {
            id: scoreBox
            x: row.sideWidth
            width: Theme.itemSizeMedium * 1.5
            anchors.verticalCenter: parent.verticalCenter

            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: item.store.scoreText(item.match)
                font.pixelSize: item.match.state === "scheduled" ? Theme.fontSizeLarge : Theme.fontSizeExtraLarge
                font.bold: item.match.state !== "scheduled"
                color: item.live ? Theme.highlightColor : Theme.primaryColor
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: Theme.fontSizeTiny
                font.bold: item.live
                color: item.live ? Theme.highlightColor : Theme.secondaryColor
                truncationMode: TruncationMode.Fade
                text: item.live ? item.store.liveText(item.match)
                                : item.finished ? item.store.finalText(item.match)
                                                : (item.subtitle !== "" ? item.subtitle
                                                   : (item.showRound ? item.store.roundText(item.match) : ""))
            }
        }

        Column {
            x: row.sideWidth + scoreBox.width
            width: row.sideWidth
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.paddingSmall

            TeamLogo {
                anchors.horizontalCenter: parent.horizontalCenter
                store: item.store
                teamId: item.match.awayId
                abbr: item.match.awayAbbr
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: item.match.away
                truncationMode: TruncationMode.Fade
                font.pixelSize: Theme.fontSizeExtraSmall
                color: item.highlighted ? Theme.highlightColor : Theme.primaryColor
            }
        }
    }
}
