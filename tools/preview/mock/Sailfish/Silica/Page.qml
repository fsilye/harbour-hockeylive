import QtQuick 2.15
Item {
    id: page
    property int status: 0
    property int allowedOrientations
    readonly property var pageStack: PreviewStack.window ? PreviewStack.window.pageStack : null
    anchors.fill: parent
}
