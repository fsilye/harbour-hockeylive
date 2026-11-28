import QtQuick 2.15
Item {
    id: sl
    property real minimumValue: 0
    property real maximumValue: 1
    property real stepSize: 0
    property real value: 0
    property string label
    property string valueText
    property bool down: false
    width: parent ? parent.width : 0
    height: Theme.itemSizeExtraLarge
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        text: sl.valueText
        color: Theme.highlightColor
        font.pixelSize: Theme.fontSizeLarge
    }
    Rectangle {
        id: track
        x: Theme.horizontalPageMargin * 2
        width: parent.width - 4 * Theme.horizontalPageMargin
        y: parent.height * 0.55
        height: Theme.px(4)
        color: Theme.rgba(Theme.primaryColor, 0.3)
        Rectangle {
            width: parent.width * (sl.value - sl.minimumValue) / (sl.maximumValue - sl.minimumValue)
            height: parent.height
            color: Theme.highlightColor
        }
        Rectangle {
            x: parent.width * (sl.value - sl.minimumValue) / (sl.maximumValue - sl.minimumValue) - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.px(30); height: width; radius: width / 2
            color: Theme.highlightColor
        }
    }
    Label {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        text: sl.label
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.secondaryColor
    }
}
