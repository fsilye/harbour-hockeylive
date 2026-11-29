import QtQuick 2.15

// Preview stand-in for Silica's ApplicationWindow: a phone-sized item with
// a simple page stack and ambience-like background.
Item {
    id: win

    property Component initialPage
    property Component cover
    property int allowedOrientations
    readonly property int defaultAllowedOrientations: 1
    property bool applicationActive: true
    property alias pageStack: stack

    width: 1080
    height: 2400

    Component.onCompleted: PreviewStack.window = win

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#14324a" }
            GradientStop { position: 0.55; color: "#0a1826" }
            GradientStop { position: 1.0; color: "#05090f" }
        }
    }

    Item {
        id: stack
        anchors.fill: parent
        property var pages: []
        readonly property var currentPage: pages.length > 0 ? pages[pages.length - 1] : null

        function push(page, props) {
            var c = (page && typeof page.createObject === "function") ? page : Qt.createComponent(page)
            if (c.status === Component.Error) {
                console.log("PreviewStack: " + c.errorString())
                return null
            }
            var p = c.createObject(stack, props || {})
            for (var i = 0; i < pages.length; i++) {
                pages[i].visible = false
                pages[i].status = 0
            }
            p.status = 2
            pages = pages.concat([p])
            return p
        }
        readonly property int depth: pages.length
        readonly property bool busy: false
        // pop(): the top page; pop(page): down to that page
        function pop(page) {
            do {
                if (pages.length < 2) return
                var p = pages[pages.length - 1]
                pages = pages.slice(0, pages.length - 1)
                p.destroy()
                pages[pages.length - 1].visible = true
                pages[pages.length - 1].status = 2
            } while (page && pages[pages.length - 1] !== page)
        }
    }

    Timer {
        interval: 0; running: true
        onTriggered: if (win.initialPage) stack.push(win.initialPage)
    }
}
