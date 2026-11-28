import QtQuick 2.6
import Sailfish.Silica 1.0

// A small puck seen from the side: green for a scored shootout attempt,
// a grey outline for a miss.
// Example: PuckMark { scored: modelData.scored }
Item {
    id: puck

    property bool scored: false
    property real size: Theme.iconSizeSmall * 0.8

    readonly property color fill: scored ? "#2fc964" : "transparent"
    readonly property color side: scored ? "#1c8a43" : "transparent"
    readonly property color edge: scored ? "#1c8a43" : Theme.rgba(Theme.secondaryColor, 0.8)

    width: size * 1.5
    height: size

    // side of the puck (lower half)
    Rectangle {
        x: 0
        y: puck.height * 0.34
        width: puck.width
        height: puck.height * 0.66
        radius: height / 2
        color: puck.side
        border.color: puck.edge
        border.width: Math.max(1, puck.size * 0.08)
    }
    // top face
    Rectangle {
        x: 0
        y: 0
        width: puck.width
        height: puck.height * 0.66
        radius: height / 2
        color: puck.fill
        border.color: puck.edge
        border.width: Math.max(1, puck.size * 0.08)
    }
    // the cross of a miss
    Label {
        anchors.centerIn: parent
        visible: !puck.scored
        text: "×"
        font.pixelSize: puck.size * 0.9
        font.bold: true
        color: Theme.secondaryColor
    }
}
