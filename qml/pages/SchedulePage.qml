import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

// Full schedule grouped by day (optionally for one team). Opens at the
// next upcoming match.
Page {
    id: page

    property var store
    property var teamId: undefined

    readonly property var rows: teamId === undefined
                                ? store.matches
                                : store.matches.filter(function (m) { return m.homeId === page.teamId || m.awayId === page.teamId })

    function nextIndex() {
        var today = Qt.formatDate(new Date(), "yyyy-MM-dd")
        for (var i = 0; i < rows.length; i++) {
            if (rows[i].day >= today && rows[i].state !== "finished") {
                return i
            }
        }
        return Math.max(0, rows.length - 1)
    }

    readonly property var emptyMatch: ({ matchId: 0, day: "", time: "", round: "", home: "", away: "",
                                         homeAbbr: "", awayAbbr: "", state: "scheduled" })

    // Sections need real model roles, so mirror the rows into a ListModel.
    ListModel { id: rowModel }

    function rebuild() {
        rowModel.clear()
        for (var i = 0; i < rows.length; i++) {
            rowModel.append({ matchId: rows[i].matchId, day: rows[i].day })
        }
    }

    onRowsChanged: rebuild()
    Component.onCompleted: rebuild()

    function jumpToNext() {
        if (rows.length > 0) {
            list.positionViewAtIndex(nextIndex(), ListView.Beginning)
        }
    }

    // Wait until the page is on screen so the list has its final geometry.
    property bool jumped: false
    onStatusChanged: {
        if (status === PageStatus.Active && !jumped) {
            jumped = true
            jumpToNext()
        }
    }

    SilicaListView {
        id: list

        anchors.fill: parent
        model: rowModel
        cacheBuffer: height

        PullDownMenu {
            busy: page.store.busy
            MenuItem {
                text: page.store.tr("jumpToNext")
                onClicked: page.jumpToNext()
            }
            MenuItem {
                text: page.store.tr("refresh")
                onClicked: page.store.refreshAll()
            }
        }

        header: PageHeader {
            title: page.teamId === undefined ? page.store.tr("schedule") : page.store.teamName(page.teamId)
            description: page.teamId === undefined ? page.store.tournamentName + " " + page.store.seasonName
                                                   : page.store.tr("schedule")
        }

        section.property: "day"
        section.delegate: SectionHeader {
            text: page.store.dayLabel(section)
        }

        delegate: MatchItem {
            store: page.store
            match: page.rows[index] || page.emptyMatch
            showRound: true
            onClicked: pageStack.push(Qt.resolvedUrl("MatchPage.qml"), { store: page.store, matchId: model.matchId })
        }

        ViewPlaceholder {
            enabled: page.rows.length === 0 && !page.store.busy
            text: page.store.lastError !== "" ? page.store.lastError : page.store.tr("noData")
            hintText: page.store.tr("pullToRefresh")
        }

        VerticalScrollDecorator { }
    }
}
