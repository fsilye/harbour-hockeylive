import QtQuick 2.15
// Preview: theme icons are not available off-device; draw a chevron.
MouseArea {
    id: btn
    property IconSpec icon: IconSpec {}
    width: Theme.itemSizeSmall
    height: Theme.itemSizeSmall
    Label {
        anchors.centerIn: parent
        text: btn.icon.source.indexOf("left") !== -1 ? "‹" : "›"
        font.pixelSize: Theme.fontSizeExtraLarge * 1.2
        color: btn.enabled ? Theme.primaryColor : Theme.rgba(Theme.primaryColor, 0.3)
    }
}
