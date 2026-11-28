import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

Page {
    id: page

    property var store
    property var matchId

    readonly property var match: {
        var list = store.matches
        for (var i = 0; i < list.length; i++) {
            if (list[i].matchId === matchId) {
                return list[i]
            }
        }
        return null
    }
    readonly property bool live: !!match && match.state === "live"

    property var detail: ({ goals: [], penalties: [], periods: [], shootout: [], phase: 0 })

    readonly property var shootout: detail.shootout || []
    readonly property var shootoutScore: {
        var h = 0
        var a = 0
        for (var i = 0; i < shootout.length; i++) {
            if (shootout[i].scored) {
                if (shootout[i].home) {
                    h++
                } else {
                    a++
                }
            }
        }
        return { home: h, away: a }
    }
    // one row per round: { round, home: attempt|null, away: attempt|null };
    // attempts without a known round (Metal Ligaen) get a row each
    readonly property var shootoutRows: {
        var rows = []
        var byRound = {}
        for (var i = 0; i < shootout.length; i++) {
            var s = shootout[i]
            var row = s.round > 0 ? byRound[s.round] : null
            if (!row) {
                row = { round: s.round, home: null, away: null }
                rows.push(row)
                if (s.round > 0) {
                    byRound[s.round] = row
                }
            }
            if (s.home) {
                row.home = s
            } else {
                row.away = s
            }
        }
        return rows
    }
    property bool loading: false

    // finished match: tabs "Game events" | "Statistics"
    readonly property bool showTabs: !!match && match.state === "finished"
    property int tab: 0
    property var stats: null              // see Api.statSide
    property bool statsLoading: false
    property string statsError: ""

    function loadStats() {
        if (statsLoading) {
            return
        }
        statsLoading = true
        store.fetchMatchStats(matchId, function (err, s) {
            statsLoading = false
            statsError = err || ""
            stats = s
        })
    }

    onTabChanged: {
        if (tab === 1 && !stats) {
            loadStats()
        }
    }

    function pct(part, whole) {
        if (part === null || part === undefined || !whole) {
            return "–"
        }
        return Math.round(100 * part / whole) + " %"
    }

    // rows of the statistics tab: { label, home, away, h, a } (h/a: numbers
    // to compare, null when unknown)
    readonly property var statRows: {
        if (!stats || !match) {
            return []
        }
        var h = stats.home
        var a = stats.away
        function pp(s) {
            return s.ppOpportunities === null ? "–" : pct(s.ppGoals, s.ppOpportunities) +
                   (s.ppOpportunities > 0 ? " (" + s.ppGoals + "/" + s.ppOpportunities + ")" : "")
        }
        function pk(s) {
            if (s.pkSituations === null) {
                return "–"
            }
            var killed = s.pkSituations - s.pkGoalsAgainst
            return pct(killed, s.pkSituations) + (s.pkSituations > 0 ? " (" + killed + "/" + s.pkSituations + ")" : "")
        }
        function ratio(p, w) {
            return p === null || !w ? null : p / w
        }
        return [
            { label: store.tr("goals"), home: String(match.homeGoals), away: String(match.awayGoals),
              h: match.homeGoals, a: match.awayGoals },
            { label: store.tr("shots"), home: h.shots === null ? "–" : String(h.shots),
              away: a.shots === null ? "–" : String(a.shots), h: h.shots, a: a.shots },
            { label: store.tr("faceoffPct"), home: pct(h.faceoffsWon, h.faceoffs), away: pct(a.faceoffsWon, a.faceoffs),
              h: ratio(h.faceoffsWon, h.faceoffs), a: ratio(a.faceoffsWon, a.faceoffs) },
            { label: store.tr("ppPct"), home: pp(h), away: pp(a),
              h: ratio(h.ppGoals, h.ppOpportunities), a: ratio(a.ppGoals, a.ppOpportunities) },
            { label: store.tr("pkPct"), home: pk(h), away: pk(a),
              h: h.pkSituations ? (h.pkSituations - h.pkGoalsAgainst) / h.pkSituations : null,
              a: a.pkSituations ? (a.pkSituations - a.pkGoalsAgainst) / a.pkSituations : null }
        ]
    }
    property string error: ""

    function load() {
        loading = true
        store.fetchMatchDetail(matchId, function (err, d) {
            loading = false
            error = err || ""
            if (d) {
                d.shootout = d.shootout || []
                d.phase = d.phase || 0
            }
            detail = d || { goals: [], penalties: [], periods: [], shootout: [], phase: 0 }
        })
    }

    Component.onCompleted: load()

    Timer {
        interval: Math.max(15, page.store.liveInterval) * 1000
        repeat: true
        running: page.live && page.store.liveUpdates && page.status === PageStatus.Active
                 && Qt.application.state === Qt.ApplicationActive
        onTriggered: page.load()
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            busy: page.loading
            MenuItem {
                text: page.store.tr("refresh")
                onClicked: page.load()
            }
        }

        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingMedium

            PageHeader {
                title: page.match ? page.store.roundText(page.match) : ""
                description: page.match ? page.store.dayLabel(page.match.day) + " · " + page.match.time : ""
            }

            // --- score board -------------------------------------------
            Row {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                visible: !!page.match

                Column {
                    width: parent.width * 0.33
                    spacing: Theme.paddingSmall
                    TeamLogo {
                        anchors.horizontalCenter: parent.horizontalCenter
                        store: page.store
                        teamId: page.match ? page.match.homeId : undefined
                        abbr: page.match ? page.match.homeAbbr : ""
                        size: Theme.iconSizeExtraLarge
                    }
                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: page.match ? page.match.home : ""
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    FavoriteButton {
                        anchors.horizontalCenter: parent.horizontalCenter
                        store: page.store
                        teamId: page.match ? page.match.homeId : undefined
                        name: page.match ? page.match.home : ""
                        abbr: page.match ? page.match.homeAbbr : ""
                    }
                }
                Column {
                    width: parent.width * 0.34
                    anchors.verticalCenter: parent.verticalCenter
                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: page.match ? page.store.scoreText(page.match) : ""
                        font.pixelSize: page.match && page.match.state === "scheduled" ? Theme.fontSizeExtraLarge
                                                                                        : Theme.fontSizeHuge
                        font.bold: true
                        color: page.live ? Theme.highlightColor : Theme.primaryColor
                    }
                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: Theme.fontSizeExtraSmall
                        font.bold: page.live
                        color: page.live ? Theme.highlightColor : Theme.secondaryColor
                        text: !page.match ? ""
                              : page.live ? page.store.liveText(page.match, page.detail.phase)
                              : page.match.state === "finished" ? page.store.finalText(page.match)
                              : page.store.tr("startsAt", page.match.time)
                    }
                }
                Column {
                    width: parent.width * 0.33
                    spacing: Theme.paddingSmall
                    TeamLogo {
                        anchors.horizontalCenter: parent.horizontalCenter
                        store: page.store
                        teamId: page.match ? page.match.awayId : undefined
                        abbr: page.match ? page.match.awayAbbr : ""
                        size: Theme.iconSizeExtraLarge
                    }
                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: page.match ? page.match.away : ""
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    FavoriteButton {
                        anchors.horizontalCenter: parent.horizontalCenter
                        store: page.store
                        teamId: page.match ? page.match.awayId : undefined
                        name: page.match ? page.match.away : ""
                        abbr: page.match ? page.match.awayAbbr : ""
                    }
                }
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
                visible: text !== ""
                text: {
                    if (!page.match) {
                        return ""
                    }
                    var parts = []
                    if (page.match.arena) {
                        parts.push(page.match.arena)
                    }
                    if (page.match.spectators > 0) {
                        parts.push(page.store.tr("spectators", page.match.spectators))
                    }
                    return parts.join("  ·  ") +
                           (page.live && page.store.liveUpdates ? (parts.length > 0 ? "\n" : "") + page.store.tr("liveAuto") : "")
                }
            }

            // --- tabs (finished match) -----------------------------------
            Item {
                id: tabBar
                width: parent.width
                height: Theme.itemSizeSmall
                visible: page.showTabs

                Repeater {
                    model: [page.store.tr("tabEvents"), page.store.tr("statistics")]
                    delegate: BackgroundItem {
                        x: index * tabBar.width / 2
                        width: tabBar.width / 2
                        height: tabBar.height
                        onClicked: page.tab = index
                        Label {
                            anchors.centerIn: parent
                            text: modelData
                            font.pixelSize: Theme.fontSizeMedium
                            color: page.tab === index ? Theme.highlightColor : Theme.secondaryColor
                        }
                        Rectangle {
                            anchors.bottom: parent.bottom
                            x: Theme.paddingLarge
                            width: parent.width - 2 * Theme.paddingLarge
                            height: Math.max(2, Theme.paddingSmall / 2)
                            radius: height / 2
                            color: Theme.highlightColor
                            visible: page.tab === index
                        }
                    }
                }
            }

            // --- statistics tab: home | statistic | away ------------------
            Column {
                width: parent.width
                visible: page.showTabs && page.tab === 1
                spacing: Theme.paddingSmall

                // team header
                Item {
                    width: parent.width
                    height: Theme.itemSizeSmall
                    TeamLogo {
                        id: homeLogoSmall
                        x: Theme.horizontalPageMargin
                        anchors.verticalCenter: parent.verticalCenter
                        store: page.store
                        teamId: page.match ? page.match.homeId : undefined
                        abbr: page.match ? page.match.homeAbbr : ""
                        size: Theme.iconSizeSmallPlus
                    }
                    Label {
                        anchors {
                            left: homeLogoSmall.right
                            leftMargin: Theme.paddingSmall
                            verticalCenter: parent.verticalCenter
                        }
                        text: page.match ? page.match.homeAbbr : ""
                        font.bold: true
                        color: Theme.highlightColor
                    }
                    TeamLogo {
                        id: awayLogoSmall
                        anchors {
                            right: parent.right
                            rightMargin: Theme.horizontalPageMargin
                            verticalCenter: parent.verticalCenter
                        }
                        store: page.store
                        teamId: page.match ? page.match.awayId : undefined
                        abbr: page.match ? page.match.awayAbbr : ""
                        size: Theme.iconSizeSmallPlus
                    }
                    Label {
                        anchors {
                            right: awayLogoSmall.left
                            rightMargin: Theme.paddingSmall
                            verticalCenter: parent.verticalCenter
                        }
                        text: page.match ? page.match.awayAbbr : ""
                        font.bold: true
                        color: Theme.highlightColor
                    }
                }

                Repeater {
                    model: page.statRows
                    delegate: Item {
                        width: parent.width
                        height: Theme.itemSizeExtraSmall

                        readonly property bool homeBetter: modelData.h !== null && modelData.a !== null && modelData.h > modelData.a
                        readonly property bool awayBetter: modelData.h !== null && modelData.a !== null && modelData.a > modelData.h

                        Rectangle {
                            anchors.fill: parent
                            visible: index % 2 === 0
                            color: Theme.rgba(Theme.highlightBackgroundColor, 0.08)
                        }
                        Label {
                            x: Theme.horizontalPageMargin
                            width: parent.width * 0.3
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.home
                            font.pixelSize: Theme.fontSizeMedium
                            font.bold: homeBetter
                            color: homeBetter ? Theme.highlightColor : Theme.primaryColor
                            truncationMode: TruncationMode.Fade
                        }
                        Label {
                            anchors.centerIn: parent
                            width: parent.width * 0.36
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData.label
                            font.pixelSize: Theme.fontSizeExtraSmall
                            color: Theme.secondaryColor
                            truncationMode: TruncationMode.Fade
                        }
                        Label {
                            anchors {
                                right: parent.right
                                rightMargin: Theme.horizontalPageMargin
                                verticalCenter: parent.verticalCenter
                            }
                            width: parent.width * 0.3
                            horizontalAlignment: Text.AlignRight
                            text: modelData.away
                            font.pixelSize: Theme.fontSizeMedium
                            font.bold: awayBetter
                            color: awayBetter ? Theme.highlightColor : Theme.primaryColor
                            truncationMode: TruncationMode.Fade
                        }
                    }
                }

                Label {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * Theme.horizontalPageMargin
                    topPadding: Theme.paddingMedium
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeTiny
                    color: Theme.secondaryColor
                    visible: page.statRows.length > 0
                    text: page.store.tr("statsNote") + (page.store.league === "ehl" ? "\n" + page.store.tr("statsEhlNote") : "")
                }
                Label {
                    x: Theme.horizontalPageMargin
                    visible: !page.statsLoading && page.statRows.length === 0
                    text: page.statsError !== "" ? page.statsError : page.store.tr("noData")
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.secondaryColor
                }
                BusyIndicator {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: BusyIndicatorSize.Medium
                    running: page.statsLoading
                    visible: running
                }
            }

            // --- game events tab (always shown while the match runs) ------
            Column {
                id: events
                width: parent.width
                spacing: Theme.paddingMedium
                visible: !page.showTabs || page.tab === 0

            // --- periods ------------------------------------------------
            SectionHeader {
                text: page.store.tr("periods")
                visible: page.detail.periods.length > 0
            }
            Repeater {
                model: page.detail.periods
                delegate: Item {
                    width: column.width
                    height: Theme.itemSizeExtraSmall * 0.8
                    Label {
                        x: Theme.horizontalPageMargin
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.period
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.secondaryColor
                    }
                    Label {
                        anchors {
                            right: parent.right
                            rightMargin: Theme.horizontalPageMargin
                            verticalCenter: parent.verticalCenter
                        }
                        text: modelData.home + " – " + modelData.away
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }
            }

            // --- goals --------------------------------------------------
            SectionHeader { text: page.store.tr("goalsHeader") }
            Label {
                x: Theme.horizontalPageMargin
                visible: page.detail.goals.length === 0 && !page.loading
                text: page.error !== "" ? page.error : page.store.tr("noGoals")
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryColor
            }
            Repeater {
                model: page.detail.goals
                delegate: Item {
                    width: column.width
                    height: goalCol.height + Theme.paddingSmall

                    TeamLogo {
                        id: goalLogo
                        x: Theme.horizontalPageMargin
                        store: page.store
                        teamId: modelData.teamId
                        abbr: modelData.team
                        size: Theme.iconSizeSmallPlus
                    }
                    Column {
                        id: goalCol
                        anchors {
                            left: goalLogo.right
                            leftMargin: Theme.paddingMedium
                            right: scoreLabel.left
                            rightMargin: Theme.paddingMedium
                        }
                        Label {
                            width: parent.width
                            truncationMode: TruncationMode.Fade
                            font.pixelSize: Theme.fontSizeSmall
                            text: modelData.scorer + (modelData.shirtNo !== "" ? " #" + modelData.shirtNo : "")
                        }
                        Label {
                            width: parent.width
                            wrapMode: Text.Wrap
                            font.pixelSize: Theme.fontSizeExtraSmall
                            color: Theme.secondaryColor
                            text: modelData.period + " " + modelData.time + "  ·  " +
                                  (modelData.assists.length > 0 ? page.store.tr("assistBy", modelData.assists.join(", "))
                                                                : page.store.tr("unassisted")) +
                                  (modelData.type !== "" && modelData.type !== "Even strength" ? "  ·  " + modelData.type : "") +
                                  (modelData.emptyNet ? "  ·  " + page.store.tr("emptyNet") : "") +
                                  (modelData.penaltyShot ? "  ·  " + page.store.tr("penaltyShot") : "")
                        }
                    }
                    Label {
                        id: scoreLabel
                        anchors {
                            right: parent.right
                            rightMargin: Theme.horizontalPageMargin
                            top: parent.top
                        }
                        text: modelData.score
                        font.pixelSize: Theme.fontSizeMedium
                        font.bold: true
                        color: Theme.highlightColor
                    }
                }
            }

            // --- shootout ----------------------------------------------
            // one row per round: home shooter | round | away shooter, each
            // with a green puck (goal) or a grey one (miss)
            SectionHeader {
                text: page.store.tr("shootout") + "  " + page.shootoutScore.home + " – " + page.shootoutScore.away
                visible: page.shootout.length > 0
            }
            Repeater {
                model: page.shootoutRows
                delegate: Item {
                    id: soRow
                    width: column.width
                    height: Theme.itemSizeSmall

                    readonly property real half: (width - 2 * Theme.horizontalPageMargin - roundLabel.width) / 2

                    // home attempt: puck, then name and result
                    Item {
                        x: Theme.horizontalPageMargin
                        width: soRow.half
                        height: parent.height
                        visible: !!modelData.home
                        PuckMark {
                            id: homePuck
                            anchors.verticalCenter: parent.verticalCenter
                            scored: !!modelData.home && modelData.home.scored
                        }
                        Column {
                            anchors {
                                left: homePuck.right
                                leftMargin: Theme.paddingMedium
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                            }
                            Label {
                                width: parent.width
                                truncationMode: TruncationMode.Fade
                                font.pixelSize: Theme.fontSizeExtraSmall
                                text: !modelData.home ? "" : (modelData.home.player || modelData.home.team) +
                                      (modelData.home.shirtNo !== "" ? " #" + modelData.home.shirtNo : "")
                            }
                            Label {
                                width: parent.width
                                truncationMode: TruncationMode.Fade
                                font.pixelSize: Theme.fontSizeTiny
                                font.bold: !!modelData.home && modelData.home.scored
                                color: !!modelData.home && modelData.home.scored ? "#2fc964" : Theme.secondaryColor
                                text: !modelData.home ? "" : (modelData.home.scored ? page.store.tr("shotGoal") : page.store.tr("shotMiss")) +
                                      (modelData.home.winner ? " · " + page.store.tr("gwg") : "")
                            }
                        }
                    }

                    Label {
                        id: roundLabel
                        anchors.centerIn: parent
                        width: Theme.iconSizeMedium * 0.7
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.round > 0 ? String(modelData.round) : "–"
                        font.pixelSize: Theme.fontSizeSmall
                        font.bold: true
                        color: Theme.highlightColor
                    }

                    // away attempt: name and result, then the puck
                    Item {
                        x: parent.width - Theme.horizontalPageMargin - width
                        width: soRow.half
                        height: parent.height
                        visible: !!modelData.away
                        PuckMark {
                            id: awayPuck
                            anchors {
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                            }
                            scored: !!modelData.away && modelData.away.scored
                        }
                        Column {
                            anchors {
                                left: parent.left
                                right: awayPuck.left
                                rightMargin: Theme.paddingMedium
                                verticalCenter: parent.verticalCenter
                            }
                            Label {
                                width: parent.width
                                horizontalAlignment: Text.AlignRight
                                truncationMode: TruncationMode.Fade
                                font.pixelSize: Theme.fontSizeExtraSmall
                                text: !modelData.away ? "" : (modelData.away.player || modelData.away.team) +
                                      (modelData.away.shirtNo !== "" ? " #" + modelData.away.shirtNo : "")
                            }
                            Label {
                                width: parent.width
                                horizontalAlignment: Text.AlignRight
                                truncationMode: TruncationMode.Fade
                                font.pixelSize: Theme.fontSizeTiny
                                font.bold: !!modelData.away && modelData.away.scored
                                color: !!modelData.away && modelData.away.scored ? "#2fc964" : Theme.secondaryColor
                                text: !modelData.away ? "" : (modelData.away.winner ? page.store.tr("gwg") + " · " : "") +
                                      (modelData.away.scored ? page.store.tr("shotGoal") : page.store.tr("shotMiss"))
                            }
                        }
                    }
                }
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                visible: page.shootout.length > 0 && page.shootoutRows.every(function (r) { return r.round === 0 })
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeTiny
                color: Theme.secondaryColor
                text: page.store.tr("onlyDecidingShot")
            }

            // --- penalties ----------------------------------------------
            SectionHeader {
                text: page.store.tr("penalties")
                visible: page.detail.penalties.length > 0
            }
            Repeater {
                model: page.detail.penalties
                delegate: Item {
                    width: column.width
                    height: penCol.height + Theme.paddingSmall

                    TeamLogo {
                        id: penLogo
                        x: Theme.horizontalPageMargin
                        store: page.store
                        teamId: modelData.teamId
                        abbr: modelData.team
                        size: Theme.iconSizeSmall
                    }
                    Column {
                        id: penCol
                        anchors {
                            left: penLogo.right
                            leftMargin: Theme.paddingMedium
                            right: parent.right
                            rightMargin: Theme.horizontalPageMargin
                        }
                        Label {
                            width: parent.width
                            truncationMode: TruncationMode.Fade
                            font.pixelSize: Theme.fontSizeExtraSmall
                            text: modelData.player + (modelData.shirtNo !== "" ? " #" + modelData.shirtNo : "") +
                                  "  ·  " + modelData.infraction
                        }
                        Label {
                            width: parent.width
                            truncationMode: TruncationMode.Fade
                            font.pixelSize: Theme.fontSizeTiny
                            color: Theme.secondaryColor
                            text: modelData.period + " " + modelData.time + "  ·  " + modelData.severity
                        }
                    }
                }
            }
            }
        }

        VerticalScrollDecorator { }
    }

    BusyIndicator {
        anchors.centerIn: parent
        size: BusyIndicatorSize.Large
        running: page.loading && page.detail.goals.length === 0
    }
}
