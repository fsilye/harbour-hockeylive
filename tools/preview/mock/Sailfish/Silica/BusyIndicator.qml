import QtQuick 2.15
Item {
    property bool running: false
    property int size: 0
    visible: running
    width: Theme.iconSizeLarge
    height: width
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.color: Theme.highlightColor
        border.width: Theme.px(6)
        opacity: 0.6
    }
}
