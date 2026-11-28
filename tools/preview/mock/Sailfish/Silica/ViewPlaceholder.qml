import QtQuick 2.15
Column {
    property bool enabled: false
    property string text
    property string hintText
    visible: enabled
    anchors.centerIn: parent
    width: parent ? parent.width - 2 * Theme.horizontalPageMargin : 0
    spacing: Theme.paddingLarge
    Label {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: parent.text
        font.pixelSize: Theme.fontSizeExtraLarge
        color: Theme.rgba(Theme.highlightColor, 0.6)
    }
    Label {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: parent.hintText
        font.pixelSize: Theme.fontSizeLarge
        color: Theme.rgba(Theme.secondaryColor, 0.5)
    }
}
