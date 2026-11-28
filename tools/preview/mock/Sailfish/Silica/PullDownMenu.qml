import QtQuick 2.15
// Preview: only the top "pulley" edge indicator is drawn.
Item {
    id: menu
    property bool busy: false
    default property alias items: holder.data
    Item { id: holder; visible: false }
    width: parent ? parent.width : 0
    height: 0
}
