import QtQuick 2.15
Item {
    property string title
    property string description
    width: parent ? parent.width : 0
    height: Math.max(Theme.itemSizeLarge, col.height + 2 * Theme.paddingLarge)
    Column {
        id: col
        anchors {
            right: parent.right
            rightMargin: Theme.horizontalPageMargin
            verticalCenter: parent.verticalCenter
        }
        width: parent.width - 2 * Theme.horizontalPageMargin
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignRight
            text: title
            color: Theme.highlightColor
            font.pixelSize: Theme.fontSizeLarge
            font.family: Theme.fontFamily
            elide: Text.ElideRight
        }
        Label {
            width: parent.width
            visible: text !== ""
            horizontalAlignment: Text.AlignRight
            text: description
            color: Theme.secondaryHighlightColor
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideRight
        }
    }
}
