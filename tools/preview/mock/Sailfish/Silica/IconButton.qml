import QtQuick 2.15
// Preview: theme icons are not available off-device; draw a chevron or a
// star (icon-m-favorite / icon-m-favorite-selected).
MouseArea {
    id: btn
    property IconSpec icon: IconSpec {}
    property bool highlighted: false
    readonly property bool down: pressed
    readonly property bool star: btn.icon.source.indexOf("favorite") !== -1
    width: Theme.itemSizeSmall
    height: Theme.itemSizeSmall
    Label {
        anchors.centerIn: parent
        text: btn.star ? (btn.icon.source.indexOf("selected") !== -1 ? "★" : "☆")
                       : (btn.icon.source.indexOf("left") !== -1 ? "‹" : "›")
        font.pixelSize: btn.star ? Theme.fontSizeExtraLarge : Theme.fontSizeExtraLarge * 1.2
        color: !btn.enabled ? Theme.rgba(Theme.primaryColor, 0.3)
             : (btn.highlighted ? Theme.highlightColor : Theme.primaryColor)
    }
}
