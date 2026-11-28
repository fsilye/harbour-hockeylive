import QtQuick 2.15
Item {
    id: cb
    property string label
    property int currentIndex: 0
    property var menu
    property string description
    readonly property string value: menu && menu.menuItems && menu.menuItems[currentIndex] ? menu.menuItems[currentIndex].text : ""
    width: parent ? parent.width : 0
    height: Theme.itemSizeSmall
    Row {
        x: Theme.horizontalPageMargin
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.paddingMedium
        Label { text: cb.label; font.pixelSize: Theme.fontSizeMedium }
        Label { text: cb.value; color: Theme.highlightColor; font.pixelSize: Theme.fontSizeMedium }
    }
}
