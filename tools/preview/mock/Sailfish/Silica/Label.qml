import QtQuick 2.15
Text {
    property int truncationMode: 0
    color: highlighted ? Theme.highlightColor : Theme.primaryColor
    property bool highlighted: false
    font.pixelSize: Theme.fontSizeMedium
    font.family: Theme.fontFamily
    elide: truncationMode !== 0 && wrapMode === Text.NoWrap ? Text.ElideRight : Text.ElideNone
    textFormat: Text.AutoText
    linkColor: Theme.highlightColor
}
