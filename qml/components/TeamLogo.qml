import QtQuick 2.6
import Sailfish.Silica 1.0

// Team logo from the data source, or the team abbreviation in a circle
// when no logo is available (yet).
// Example: TeamLogo { store: page.store; teamId: m.homeId; abbr: m.homeAbbr }
Item {
    id: root

    property var store
    property var teamId
    property string abbr: ""
    property real size: Theme.iconSizeMedium

    width: size
    height: size

    readonly property string source: store && teamId !== undefined ? store.logo(teamId) : ""

    Image {
        id: img
        anchors.fill: parent
        source: root.source
        sourceSize.width: root.size * 2
        sourceSize.height: root.size * 2
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        visible: status === Image.Ready
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        visible: img.status !== Image.Ready
        color: Theme.rgba(Theme.highlightBackgroundColor, 0.25)
        border.color: Theme.rgba(Theme.highlightColor, 0.5)
        border.width: 1

        Label {
            anchors.centerIn: parent
            text: root.abbr
            font.pixelSize: root.size * 0.32
            font.bold: true
            color: Theme.highlightColor
        }
    }
}
