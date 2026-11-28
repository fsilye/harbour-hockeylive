import QtQuick 2.15
Item {
    property alias text: lbl.text
    width: parent ? parent.width : (ListView.view ? ListView.view.width : 0)
    height: Theme.itemSizeExtraSmall
    Label {
        id: lbl
        anchors {
            right: parent.right
            rightMargin: Theme.horizontalPageMargin
            left: parent.left
            leftMargin: Theme.horizontalPageMargin
            verticalCenter: parent.verticalCenter
        }
        horizontalAlignment: Text.AlignRight
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.highlightColor
        elide: Text.ElideRight
    }
}
