import QtQuick 2.15
MouseArea {
    id: li
    property real contentHeight: Theme.itemSizeSmall
    property bool highlighted: pressed
    property bool down: pressed
    property var menu
    width: ListView.view ? ListView.view.width : (parent ? parent.width : 0)
    height: contentHeight
    Rectangle {
        anchors.fill: parent
        visible: li.highlighted
        color: Theme.rgba(Theme.highlightBackgroundColor, 0.3)
    }
}
