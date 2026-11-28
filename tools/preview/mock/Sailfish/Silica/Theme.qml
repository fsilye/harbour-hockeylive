pragma Singleton
import QtQuick 2.15

// Approximation of Sailfish Silica's Theme for desktop previews only.
// Sizes: Silica base values x pixelRatio (1080 px wide phone).
QtObject {
    readonly property real pixelRatio: 1.75
    function px(v) { return Math.round(v * pixelRatio) }

    readonly property color primaryColor: "#ffffff"
    readonly property color secondaryColor: Qt.rgba(1, 1, 1, 0.62)
    readonly property color highlightColor: "#6fd3ff"
    readonly property color secondaryHighlightColor: "#4aa8d8"
    readonly property color highlightBackgroundColor: "#1f8fd6"
    readonly property color highlightDimmerColor: "#0b2a40"
    readonly property color errorColor: "#ff4d4d"
    readonly property color overlayBackgroundColor: "#101820"

    readonly property int fontSizeTiny: px(20)
    readonly property int fontSizeExtraSmall: px(24)
    readonly property int fontSizeSmall: px(28)
    readonly property int fontSizeMedium: px(32)
    readonly property int fontSizeLarge: px(40)
    readonly property int fontSizeExtraLarge: px(50)
    readonly property int fontSizeHuge: px(64)
    readonly property string fontFamily: "Sans Serif"

    readonly property int itemSizeExtraSmall: px(70)
    readonly property int itemSizeSmall: px(80)
    readonly property int itemSizeMedium: px(100)
    readonly property int itemSizeLarge: px(110)
    readonly property int itemSizeExtraLarge: px(135)

    readonly property int iconSizeExtraSmall: px(24)
    readonly property int iconSizeSmall: px(32)
    readonly property int iconSizeSmallPlus: px(48)
    readonly property int iconSizeMedium: px(64)
    readonly property int iconSizeLarge: px(96)
    readonly property int iconSizeExtraLarge: px(128)

    readonly property int paddingSmall: px(6)
    readonly property int paddingMedium: px(12)
    readonly property int paddingLarge: px(24)
    readonly property int horizontalPageMargin: px(24)

    function rgba(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
}
