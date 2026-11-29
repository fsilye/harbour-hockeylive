import QtQuick 2.6
import Sailfish.Silica 1.0
import "../js/api.js" as Api
import "../js/favorites.js" as Fav

// Cover, starting at Settings > Default cover view; the arrow steps through
// the leagues and the favorites:
// - a league: today's matches with (live) scores, the top of the table
//   when there are none
// - favorite teams: their running and next matches across all leagues
// A puck flying towards the viewer is the translucent background.
CoverBackground {
    id: cover

    property var store
    property var settings

    readonly property bool favoritesMode: !!settings && settings.coverFavorites

    readonly property string today: Api.dayKey(store.now)
    readonly property var todays: favoritesMode ? []
                                                : store.matches.filter(function (m) { return m.day === cover.today })

    // Reads the match lists of all leagues explicitly so that the binding
    // follows every league store.
    readonly property var favoriteRows: {
        if (!favoritesMode) {
            return []
        }
        var deps = [settings.favorites, store.now]
        for (var i = 0; i < settings.leagues.length; i++) {
            var s = settings.storeFor(settings.leagues[i])
            if (s) {
                deps.push(s.matches, s.liveScores)
            }
        }
        return Fav.coverRows(settings.favorites, function (l) { return settings.storeFor(l) }, new Date(), 5)
    }

    function tr(key) {
        return settings ? settings.tr(key) : store.tr(key)
    }

    // right-hand text of a favorite row: live score, time today, else the
    // date ("2.12.") - the cover is narrow
    function favoriteValue(row) {
        var m = row.match
        if (m.state === "live" || m.day === today) {
            return row.store.scoreText(m)
        }
        var p = String(m.day).split("-")
        return p.length === 3 ? parseInt(p[2], 10) + "." + parseInt(p[1], 10) + "." : ""
    }

    Image {
        id: puck
        anchors.fill: parent
        source: "../images/cover-puck.png"
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: width
        sourceSize.height: height
        opacity: 0.45
        smooth: true
    }

    Column {
        anchors {
            top: parent.top
            topMargin: Theme.paddingLarge
            left: parent.left
            right: parent.right
            leftMargin: Theme.paddingLarge
            rightMargin: Theme.paddingLarge
        }
        spacing: Theme.paddingSmall

        Label {
            width: parent.width
            text: cover.favoritesMode
                  ? "★ " + cover.tr("favorites")
                  : cover.store.leagueShortName + " · " +
                    (cover.todays.length > 0 ? cover.tr("today") : cover.tr("standings"))
            color: Theme.highlightColor
            font.pixelSize: Theme.fontSizeSmall
            truncationMode: TruncationMode.Fade
        }

        // --- favorite teams ------------------------------------------------
        Repeater {
            model: cover.favoriteRows
            delegate: Item {
                width: parent.width
                height: Theme.fontSizeExtraSmall * 1.7
                Label {
                    anchors.left: parent.left
                    width: parent.width - favValue.width - Theme.paddingSmall
                    text: modelData.match.homeAbbr + "–" + modelData.match.awayAbbr
                    font.pixelSize: Theme.fontSizeExtraSmall
                    truncationMode: TruncationMode.Fade
                }
                Label {
                    id: favValue
                    anchors.right: parent.right
                    text: cover.favoriteValue(modelData)
                    font.pixelSize: Theme.fontSizeExtraSmall
                    font.bold: modelData.match.state === "live"
                    color: modelData.match.state === "live" ? Theme.highlightColor : Theme.primaryColor
                }
            }
        }

        Label {
            width: parent.width
            visible: cover.favoritesMode && cover.favoriteRows.length === 0
            text: cover.settings && cover.settings.favorites.length === 0 ? cover.tr("noFavorites") : cover.tr("noUpcoming")
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Theme.secondaryColor
            wrapMode: Text.Wrap
        }

        // --- today's matches of the league --------------------------------
        Repeater {
            model: cover.todays.length > 0 ? cover.todays.slice(0, 5) : []
            delegate: Item {
                width: parent.width
                height: Theme.fontSizeExtraSmall * 1.7
                Label {
                    anchors.left: parent.left
                    width: parent.width - scoreLabel.width - Theme.paddingSmall
                    text: modelData.homeAbbr + "–" + modelData.awayAbbr
                    font.pixelSize: Theme.fontSizeExtraSmall
                    truncationMode: TruncationMode.Fade
                }
                Label {
                    id: scoreLabel
                    anchors.right: parent.right
                    text: cover.store.scoreText(modelData)
                    font.pixelSize: Theme.fontSizeExtraSmall
                    font.bold: modelData.state !== "scheduled"
                    color: modelData.state === "live" ? Theme.highlightColor : Theme.primaryColor
                }
            }
        }

        // --- top of the table -------------------------------------------
        Repeater {
            model: !cover.favoritesMode && cover.todays.length === 0 ? cover.store.standings.slice(0, 5) : []
            delegate: Item {
                width: parent.width
                height: Theme.fontSizeSmall * 1.6
                Label {
                    anchors.left: parent.left
                    width: parent.width - pointsLabel.width - Theme.paddingSmall
                    text: modelData.position + ". " + modelData.name
                    font.pixelSize: Theme.fontSizeSmall
                    truncationMode: TruncationMode.Fade
                }
                Label {
                    id: pointsLabel
                    anchors.right: parent.right
                    text: modelData.points
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: true
                }
            }
        }
    }

    // Sailfish OS shows at most two cover actions: refresh, and forward
    // through the leagues and the favorites. A new view fetches fresh data,
    // and live scores keep updating on their own while the cover is visible.
    function refreshView() {
        if (favoritesMode) {
            var stores = settings.favoriteStores()
            for (var i = 0; i < stores.length; i++) {
                stores[i].refreshAll()
            }
        } else {
            store.refreshAll()
        }
    }

    function step(dir) {
        settings.stepCoverView(dir)
        refreshView()
    }

    CoverActionList {
        CoverAction {
            iconSource: "image://theme/icon-cover-refresh"
            onTriggered: cover.refreshView()
        }
        CoverAction {
            iconSource: "image://theme/icon-cover-next"
            onTriggered: cover.step(1)
        }
    }
}
