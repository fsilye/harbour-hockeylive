import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../js/api.js" as Api

// Player leaders (points, goals, assists, penalty minutes) and goalies
// (EHL) or plus/minus (Liiga) - see Store.statCategories.
Page {
    id: page

    property var store
    property int category: 0   // index into `categories`

    readonly property var categories: store.statCategories
    readonly property string key: categories[Math.min(category, categories.length - 1)]
    readonly property var rows: key === "goalies" ? Api.sortGoalies(store.goalies).slice(0, 50)
                                                  : Api.sortPlayers(store.players, key).slice(0, 50)

    function valueOf(r) {
        if (key === "goalies") {
            return Api.formatPct(r.svPct)
        }
        if (key === "plusMinus") {
            return (r.plusMinus > 0 ? "+" : "") + r.plusMinus
        }
        return String(r[key])
    }

    function categoryLabel(k) {
        return k === "goalies" ? store.tr("goalies") + " (" + store.tr("savePct") + ")" : store.tr(k)
    }

    function detailOf(r) {
        if (key === "goalies") {
            return r.team + "  ·  " + store.tr("goalieLine", r.games, r.gaa.toFixed(2), r.saves)
        }
        return r.team + (r.position ? " " + r.position : "") + "  ·  " + store.tr("gamesShort", r.games) +
               "  ·  " + store.tr("goalsAssists", r.goals, r.assists)
    }

    // Header and category selector stay fixed above the list.
    Column {
        id: top
        width: parent.width

        PageHeader {
            title: page.store.tr("statistics")
            description: page.store.tournamentName + " " + page.store.seasonName
        }
        ComboBox {
            width: parent.width
            label: page.store.tr("category")
            currentIndex: page.category
            menu: ContextMenu {
                Repeater {
                    model: page.categories
                    MenuItem { text: page.categoryLabel(modelData) }
                }
            }
            onCurrentIndexChanged: {
                if (page.category !== currentIndex) {
                    page.category = currentIndex
                }
            }
        }
    }

    SilicaListView {
        id: list

        anchors {
            top: top.bottom
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        clip: true
        model: page.rows

        PullDownMenu {
            busy: page.store.busy
            MenuItem {
                text: page.store.tr("refresh")
                onClicked: page.store.refreshAll()
            }
        }

        delegate: StatItem {
            store: page.store
            rank: index + 1
            teamId: modelData.teamId
            abbr: modelData.team
            name: modelData.name
            detail: page.detailOf(modelData)
            value: page.valueOf(modelData)
        }

        ViewPlaceholder {
            enabled: page.rows.length === 0 && !page.store.busy
            text: page.store.lastError !== "" ? page.store.lastError : page.store.tr("noData")
            hintText: page.store.tr("pullToRefresh")
        }

        VerticalScrollDecorator { }
    }
}
