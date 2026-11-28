import QtQuick 2.6
import Sailfish.Silica 1.0

// One statistics row: rank, team logo, name + detail line, big value.
ListItem {
    id: item

    property var store
    property int rank
    property var teamId
    property string abbr
    property string name
    property string detail
    property string value

    contentHeight: Theme.itemSizeMedium
    enabled: false

    Row {
        x: Theme.horizontalPageMargin
        width: parent.width - 2 * Theme.horizontalPageMargin
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.paddingMedium

        Label {
            width: Theme.fontSizeMedium * 1.3
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: item.rank
            color: Theme.secondaryHighlightColor
        }
        TeamLogo {
            anchors.verticalCenter: parent.verticalCenter
            store: item.store
            teamId: item.teamId
            abbr: item.abbr
        }
        Column {
            width: parent.width - Theme.fontSizeMedium * 1.3 - Theme.iconSizeMedium - valueLabel.width - 3 * parent.spacing
            anchors.verticalCenter: parent.verticalCenter
            Label {
                width: parent.width
                text: item.name
                truncationMode: TruncationMode.Fade
            }
            Label {
                width: parent.width
                text: item.detail
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
                truncationMode: TruncationMode.Fade
            }
        }
        Label {
            id: valueLabel
            width: Theme.fontSizeLarge * 2.4
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: item.value
            font.pixelSize: Theme.fontSizeLarge
            font.bold: true
            color: Theme.highlightColor
        }
    }
}
