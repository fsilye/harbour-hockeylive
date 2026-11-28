import QtQuick 2.15

// Source artwork for the app icon (rendered to PNG by render-icons.py).
// Hockey puck with crossed sticks and a red "live" dot.
Item {
    id: art
    property real s: 172
    width: s
    height: s

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#2aa7ec" }
            GradientStop { position: 1.0; color: "#0b4f86" }
        }
    }

    // crossed sticks
    Repeater {
        model: [-32, 32]
        delegate: Item {
            width: art.s
            height: art.s
            rotation: modelData
            Rectangle {
                x: art.s * 0.47
                y: art.s * 0.14
                width: art.s * 0.06
                height: art.s * 0.56
                radius: width / 2
                color: "#f2f6fa"
            }
            Rectangle {
                x: modelData < 0 ? art.s * 0.47 : art.s * 0.37
                y: art.s * 0.66
                width: art.s * 0.16
                height: art.s * 0.07
                radius: height / 2
                color: "#f2f6fa"
            }
        }
    }

    // puck
    Rectangle {
        x: art.s * 0.30
        y: art.s * 0.70
        width: art.s * 0.40
        height: art.s * 0.16
        radius: height / 2
        color: "#10161c"
        border.color: "#3a4a58"
        border.width: Math.max(1, art.s * 0.012)
    }
    Rectangle {
        x: art.s * 0.30
        y: art.s * 0.66
        width: art.s * 0.40
        height: art.s * 0.13
        radius: height / 2
        color: "#232f3a"
        border.color: "#4c6070"
        border.width: Math.max(1, art.s * 0.012)
    }

    // live dot
    Rectangle {
        x: art.s * 0.68
        y: art.s * 0.10
        width: art.s * 0.2
        height: width
        radius: width / 2
        color: "#ff3b3b"
        border.color: "#ffffff"
        border.width: art.s * 0.025
    }
}
