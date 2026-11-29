Name: harbour-hockeylive
Summary: Hockey Live - EHL, Liiga, SHL og Metal Ligaen: resultattavle, tabell, terminliste og statistikk
Version: 1.8.1
Release: 1
License: MIT
URL: https://github.com/frankps/harbour-hockeylive
Source0: %{name}-%{version}.tar.gz
Requires: sailfishsilica-qt5 >= 0.10.9
Requires: libsailfishapp-launcher
# SHL team logos are SVG images
Requires: qt5-qtsvg-plugin-imageformat-svg

# pure QML app - no debuginfo, gzip payload for maximum rpm compatibility
%define debug_package %{nil}
%define _binary_payload w9.gzdio

%description
Hockey Live shows the Norwegian (EHL), Finnish (Liiga), Swedish (SHL) and
Danish (Metal Ligaen) top ice hockey leagues: live scoreboard, standings,
schedule, match details (goals, assists, penalties) and player statistics,
with team logos. Norwegian Bokmål, English, Finnish, Swedish and Danish.
Data comes from live.hockey.no (Norges Ishockeyforbund), liiga.fi, shl.se
and metalligaen.dk. Unofficial app.

%prep
%setup -q

%build
# nothing to compile - QML only app

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}/usr/share/applications
mkdir -p %{buildroot}/usr/share/%{name}
install -m 644 %{name}.desktop %{buildroot}/usr/share/applications/%{name}.desktop
for s in 86x86 108x108 128x128 172x172; do
    install -D -m 644 icons/$s/%{name}.png %{buildroot}/usr/share/icons/hicolor/$s/apps/%{name}.png
done
cp -r qml %{buildroot}/usr/share/%{name}/
find %{buildroot}/usr/share/%{name} -type d -exec chmod 755 {} +
find %{buildroot}/usr/share/%{name} -type f -exec chmod 644 {} +

%files
%defattr(-,root,root,-)
/usr/share/applications/%{name}.desktop
/usr/share/icons/hicolor/*/apps/%{name}.png
/usr/share/%{name}

%changelog
* Sun Nov 29 2026 Frank PS <frankps@github> - 1.8.1
- Fix opening the app from the cover: the scoreboard page is referenced
  by id (not "this", undefined in Qt 5.6 handlers), any visible cover
  counts regardless of the order of the cover and window activation
  events, and the page is opened once the page stack is idle
- Log lines "HockeyLive: cover status ..." and "HockeyLive: opened from
  cover ..." for troubleshooting
* Sun Nov 29 2026 Frank PS <frankps@github> - 1.8.0
- Opening the app from the cover shows what the cover showed: the
  favorites page, the standings of the cover's league, or the scoreboard
  of that league at today's matches (the app switches to that league)
* Sun Nov 29 2026 Frank PS <frankps@github> - 1.7.1
- Cover: the refresh button is back, next to a forward arrow that steps
  through the leagues and the favorite teams (the back arrow is gone)
* Sun Nov 29 2026 Frank PS <frankps@github> - 1.7.0
- Cover: back and forward arrows step through the leagues (EHL, Liiga,
  SHL, Metal Ligaen) and the favorite teams; the new view is refreshed
  right away. Sailfish OS shows at most two cover actions, so the arrows
  replace the refresh button - live scores still update on their own
- Settings: "League on cover" is now "Default cover view", the view the
  cover starts at
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.6.0
- Match facts: a finished match has two tabs under the arena and
  spectators - the game events (periods, goals, shootout, penalties) and
  the statistics: home team | statistic | away team with goals, shots,
  faceoff %, power play % and penalty kill % (with the counts), the better
  value highlighted
- Sources: EHL from the match's player and goalie statistics, goals and
  penalties (power plays counted from the penalties); Liiga games/stats;
  SHL gameday/team-stats; Metal Ligaen team stats (shots and faceoffs are
  not recorded there)
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.5.1
- EHL match page: periods without goals (0-0) are shown - the period list
  was built from the goals only; overtime is listed when the match went to
  overtime or a shootout
- EHL: a match stays live until live.hockey.no publishes the official
  result (it can come long after the final whistle) instead of falling
  back to its start time; until then overtime, shootout and the score come
  from the live events
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.5.0
- Overtime and shootout in all leagues: "LIVE · Overtime" / "LIVE ·
  Shootout" on the scoreboard and the match page, overtime in the period
  list
- Match page: shootout section with one row per round - every attempt
  with the shooter and a green puck for a goal or a grey one for a miss
  (EHL live, Liiga and SHL publish every attempt; EHL after the match and
  Metal Ligaen only the deciding shot)
- SHL: shootout period ("shootout") handled as period 5
- Metal Ligaen: overtime shown also when the game went to a shootout
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.4.5
- EHL live match page: show the names of scorers, assists and penalised
  players - the live roster event (MatchData) has no ClientId and was
  dropped; the match's team members (ta/MatchTeamMembers) are used when a
  player is still missing
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.4.4
- EHL match page: goals (time, scorer, assists, power play / short-handed,
  penalty shots), penalties and period scores from the live events while
  live.hockey.no has not filled in goals and penalties yet (during and
  shortly after the match)
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.4.3
- New app icon in Sailfish OS style: a goalie mask on a round tile with a
  soft gradient
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.4.2
- Fix EHL live scores shown as 0-0: live.hockey.no fills the goal list
  only after the match; live scores now come from the same real-time
  event feed (PubNub) its site uses
- A running match without a known score shows "- – -" instead of 0-0
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.4.1
- Fix wrong SHL live scores (e.g. Malmö-Djurgården shown as 1-0 instead of
  1-2): the current score is now taken from the play-by-play event latest
  in game time, not the one with the highest id - events recorded late
  (here a shot) can have higher ids and carry an older score
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.4.0
- Favorite teams: star under each team on the match page
- New Favorites page (scoreboard pull-down menu): the favorite teams of
  all leagues with their running and next matches
- League on cover: new option "My favorite teams"
- Cover: a puck flying towards the viewer as translucent background
- Live scores also keep updating while the cover is visible
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.3.0
- Metal Ligaen (Denmark): scoreboard, standings, schedule, game details and
  player/goalie statistics from metalligaen.dk, with team logos
- Metal Ligaen can also be chosen for the cover
- Danish user interface
- Match page: no stray separator when the arena is unknown
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.2.2
- Fix SHL live scores showing 0-0: while a game is running, shl.se only
  updates the play-by-play feed (schedule and game-info still say
  pre-game), so live state and score now come from play-by-play
- SHL: a finished game no longer falls back to "not started" while the
  schedule lags behind
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.2.1
- Fix missing SHL logos (Frölunda, Björklöven, Linköping, Malmö, Örebro)
  on the phone: their colours are CSS classes in a <style> block that
  Qt 5.6 ignores; the rules are now written onto the shapes themselves
- SHL logos cached by 1.2.0 are fetched again
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.2.0
- SHL (Sweden): scoreboard, standings, schedule, game details and
  player/goalie statistics from shl.se, with team logos
- League on cover can also be SHL; the scoreboard pull-down menu offers
  the two other leagues
- Swedish user interface
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.1.0
- Liiga (Finland): scoreboard, standings, schedule, game details and player
  statistics from liiga.fi/api/v2, with team logos
- Choose the league in Settings or from the scoreboard pull-down menu
- Choose the league shown on the cover (same as app, EHL or Liiga)
- Finnish user interface
- Standings: column titles stay visible while scrolling
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.0.0
- First release: live scoreboard, standings, schedule, match details and
  player/goalie statistics for EHL with team logos
- Norwegian Bokmål and English user interface
