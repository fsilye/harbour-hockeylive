import QtQuick 2.15
Item {
    signal activated(int index)
    default property alias items: col.data
    visible: false
    Column { id: col }
    // MenuItems only (skips Repeaters inside the menu)
    readonly property var menuItems: Array.prototype.filter.call(col.children, function (c) { return c.text !== undefined })
}
