import QtQuick 2.6
import Sailfish.Silica 1.0

// Star that marks a team as favorite (filled) or not (outline).
// Example: FavoriteButton { store: page.store; teamId: m.homeId; name: m.home; abbr: m.homeAbbr }
IconButton {
    id: button

    property var store
    property var teamId
    property string name: ""
    property string abbr: ""

    readonly property var settings: store ? store.settings : null
    readonly property bool favorite: !!settings && settings.isFavorite(store.league, teamId)

    visible: !!settings && teamId !== undefined && teamId !== null
    icon.source: favorite ? "image://theme/icon-m-favorite-selected" : "image://theme/icon-m-favorite"
    highlighted: favorite || down
    onClicked: settings.toggleFavorite(store.league, { teamId: teamId, name: name, abbr: abbr })
}
