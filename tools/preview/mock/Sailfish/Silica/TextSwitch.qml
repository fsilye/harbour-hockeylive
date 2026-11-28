import QtQuick 2.15
Item {
    id: ts
    property string text
    property string description
    property bool checked: false
    width: parent ? parent.width : 0
    height: col.height + 2 * Theme.paddingMedium
    Rectangle {
        id: dot
        x: Theme.horizontalPageMargin
        y: Theme.paddingMedium + Theme.paddingSmall
        width: Theme.iconSizeSmall; height: width; radius: width / 2
        color: ts.checked ? Theme.highlightColor : "transparent"
        border.color: Theme.highlightColor; border.width: Theme.px(2)
    }
    Column {
        id: col
        y: Theme.paddingMedium
        anchors { left: dot.right; leftMargin: Theme.paddingLarge; right: parent.right; rightMargin: Theme.horizontalPageMargin }
        Label { width: parent.width; text: ts.text; wrapMode: Text.Wrap }
        Label { width: parent.width; text: ts.description; wrapMode: Text.Wrap; font.pixelSize: Theme.fontSizeExtraSmall; color: Theme.secondaryColor }
    }
}
