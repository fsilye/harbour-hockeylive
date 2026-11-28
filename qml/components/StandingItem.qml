import QtQuick 2.6
import Sailfish.Silica 1.0

// One standings row. `header: true` renders the column titles instead.
// Example: StandingItem { store: page.store; row: modelData }
ListItem {
    id: item

    property var store
    property var row: ({})
    property bool header: false

    readonly property real numWidth: Theme.fontSizeExtraSmall * 1.35
    readonly property color numColor: header ? Theme.secondaryColor
                                             : (highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor)
    readonly property int numSize: header ? Theme.fontSizeTiny : Theme.fontSizeExtraSmall

    contentHeight: header ? Theme.itemSizeExtraSmall * 0.7 : Theme.itemSizeSmall
    enabled: !header

    function col(key) {
        return header ? store.tr(key) : ""
    }

    Row {
        x: Theme.horizontalPageMargin
        width: parent.width - 2 * Theme.horizontalPageMargin
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.paddingSmall * 0.8

        Label {
            width: item.numWidth
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: item.header ? "#" : item.row.position
            font.pixelSize: item.header ? Theme.fontSizeTiny : Theme.fontSizeExtraSmall
            color: item.header ? Theme.secondaryColor : Theme.highlightColor
        }
        Item {
            width: Theme.iconSizeSmallPlus
            height: Theme.iconSizeSmallPlus
            anchors.verticalCenter: parent.verticalCenter

            TeamLogo {
                visible: !item.header
                store: item.store
                teamId: item.row.teamId
                abbr: item.row.abbr || ""
                size: Theme.iconSizeSmallPlus
            }
        }
        Label {
            id: nameLabel
            // # (1) + five counters (5) + diff (1.5) + points (1.5) = 9 widths
            width: parent.width - 9 * item.numWidth - Theme.iconSizeSmallPlus - 9 * parent.spacing
            anchors.verticalCenter: parent.verticalCenter
            text: item.header ? item.store.tr("team") : item.row.name
            font.pixelSize: item.header ? Theme.fontSizeTiny : Theme.fontSizeExtraSmall
            color: item.header ? Theme.secondaryColor
                               : (item.highlighted ? Theme.highlightColor : Theme.primaryColor)
            truncationMode: TruncationMode.Fade
        }
        Repeater {
            model: [
                { key: "colPlayed", field: "played" },
                { key: "colWins", field: "wins" },
                { key: "colOtWins", field: "otWins" },
                { key: "colOtLosses", field: "otLosses" },
                { key: "colLosses", field: "losses" }
            ]
            delegate: Label {
                width: item.numWidth
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: item.header ? item.store.tr(modelData.key) : item.row[modelData.field]
                font.pixelSize: item.numSize
                color: item.numColor
            }
        }
        Label {
            width: item.numWidth * 1.5
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: item.header ? item.store.tr("colDiff")
                              : (item.row.diff > 0 ? "+" + item.row.diff : String(item.row.diff))
            font.pixelSize: item.numSize
            color: item.numColor
        }
        Label {
            width: item.numWidth * 1.5
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: item.header ? item.store.tr("colPoints") : item.row.points
            font.pixelSize: item.header ? Theme.fontSizeTiny : Theme.fontSizeSmall
            font.bold: !item.header
            color: item.header ? Theme.secondaryColor
                               : (item.highlighted ? Theme.highlightColor : Theme.primaryColor)
        }
    }
}
