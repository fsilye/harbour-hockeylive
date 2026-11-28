.pragma library
.import "api.js" as Api

// Favorite teams: picks their running and coming matches from the league
// stores. Pure helpers only - no I/O. ES5 only (Qt 5.6 on Sailfish OS).

function sameTeam(a, b) {
    return a !== undefined && a !== null && String(a) === String(b);
}

// Running matches first, then the coming ones (today's not yet finished
// and later days), in playing order; at most `limit`.
function upcoming(matches, teamId, now, limit) {
    var today = Api.dayKey(now);
    var live = [];
    var next = [];
    for (var i = 0; i < (matches || []).length; i++) {
        var m = matches[i];
        if (!sameTeam(m.homeId, teamId) && !sameTeam(m.awayId, teamId)) {
            continue;
        }
        if (m.state === "live") {
            live.push(m);
        } else if (m.state === "scheduled" && m.day >= today) {
            next.push(m);
        }
    }
    var out = live.concat(next); // the store keeps matches in playing order
    return limit ? out.slice(0, limit) : out;
}

// Rows for the cover: the running and next matches of all favorite teams
// across leagues, without duplicates (two favorites playing each other),
// live first, then by date and time.
// storeFor(league) -> store; returns [{ league, store, match }]
function coverRows(favorites, storeFor, now, limit) {
    var seen = {};
    var rows = [];
    for (var i = 0; i < (favorites || []).length; i++) {
        var f = favorites[i];
        var store = storeFor(f.league);
        if (!store) {
            continue;
        }
        var list = upcoming(store.matches, f.teamId, now, 3);
        for (var j = 0; j < list.length; j++) {
            var key = f.league + ":" + list[j].matchId;
            if (!seen[key]) {
                seen[key] = true;
                rows.push({ league: f.league, store: store, match: list[j] });
            }
        }
    }
    rows.sort(function (a, b) {
        var la = a.match.state === "live" ? 0 : 1;
        var lb = b.match.state === "live" ? 0 : 1;
        if (la !== lb) {
            return la - lb;
        }
        if (a.match.day !== b.match.day) {
            return a.match.day < b.match.day ? -1 : 1;
        }
        return a.match.start - b.match.start;
    });
    return limit ? rows.slice(0, limit) : rows;
}
