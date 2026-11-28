import QtQuick 2.15
Item {
    signal activated(int index)
    default property alias items: col.data
    visible: false
    Column { id: col }
    readonly property var menuItems: col.children
}
