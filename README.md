# Hockey Live

Sailfish OS app for **EHL**, the top Norwegian ice hockey league
(Elitehockeyligaen). 

The app is coded with Claude Code. It is written as Pure QML (Silica) app, launched with `sailfish-qml`,
built for the Jolla Phone (Sailfish OS 5.x, aarch64).

| Resultattavle | Tabell | Statistics (English) |
|---|---|---|
| ![Scoreboard](screenshots/1-resultattavle.png) | ![Standings](screenshots/2-tabell.png) | ![Statistics](screenshots/3-statistics-en.png) |

| Terminliste | Kamp | Innstillinger |
|---|---|---|
| ![Schedule](screenshots/4-terminliste.png) | ![Match](screenshots/5-match.png) | ![Settings](screenshots/6-innstillinger.png) |

> The screenshots are rendered on a desktop with a Silica look-alike (see
> [Preview](#desktop-preview-and-screenshots)) using live data; on the phone
> the app uses the real Silica components and your ambience.

## Features

- **Resultattavle / Scoreboard** – the matches of a match day with live
  scores (today by default, arrows step between match days)
- **Tabell / Standings** – position, games, regulation wins, overtime /
  shootout wins and losses, regulation losses, goal difference, points;
  tap a team for its schedule
- **Terminliste / Schedule** – the whole season grouped by day, opens at the
  next match; also per team
- **Kamp / Match** – score, period scores, goals with assists, penalties,
  arena and spectators
- **Statistikk / Statistics** – points, goals, assists, penalty minutes and
  goalies (save percentage)
- **Team logos** for all teams (fetched from the data source, cached)
- **Norsk bokmål and English** – follows the system language, or choose in
  Settings
- **Live updates** while the app is open and EHL matches are being played
  (every 30 s by default); pull down to refresh manually; the cover shows
  today's matches or the top of the table

## Data source

All data comes from **[live.hockey.no](https://live.hockey.no)**
("HockeyLive", Norges Ishockeyforbund). That site is a JavaScript app that
loads its data as JSON from
`https://sf34-terminlister-prod-app.azurewebsites.net/`; Hockey Live reads
the same endpoints instead of scraping HTML:

| Data | Endpoint |
|---|---|
| Seasons | `ta/Seasons/?sportId=152&year=…` (owner org 373) |
| Tournaments (EHL) | `ta/Tournament/Season/<seasonId>` |
| Standings | `ta/TournamentStandings/?tournamentId=…` |
| Matches | `ta/TournamentMatches/?tournamentId=…` |
| Teams | `ta/TournamentTeams/?tournamentId=…` |
| Goals / penalties | `icehockey/Match/Goals/<matchId>`, `icehockey/Match/Penalties/<matchId>` |
| Player / goalie stats | `icehockey/TournamentPlayers/<id>`, `icehockey/tournamentGoalieLeaders/<id>` |
| Logos | `org/Organisation?orgIds=…` (team logo, club logo as fallback) |

The season and the EHL tournament are detected automatically (the main
"EHL" series; other EHL tournaments in the season can be chosen in
Settings). Live scores are counted from the goal list, as the result field
is only set at full time.

This is an unofficial app, not affiliated with NIHF. The backend is not a
documented public API and may change. Team logos belong to the clubs; they
are not part of this repository and are loaded at runtime.

## Install on Jolla Phone (Sailfish OS 5.x, aarch64)

Download `harbour-hockeylive-<version>-1.aarch64.rpm` from
[Releases](https://github.com/frankps/harbour-hockeylive/releases) and:

```sh
pkcon install-local harbour-hockeylive-1.0.0-1.aarch64.rpm
```

## Build

With the Sailfish SDK:

```sh
mb2 -t SailfishOS-5.1.0.11-aarch64 build-rpm
```

Without the SDK or `rpmbuild` (Python 3 only):

```sh
python3 rpm/build-rpm-py.py .   # reads version/changelog from the .spec
```

## Desktop preview and screenshots

Sailfish Silica is only available on the device, so `tools/preview/` contains
a small look-alike of the Silica components used by the app
(`tools/preview/mock/Sailfish/Silica`) and a driver that runs the app in the
QmlLive bench shipped with the Sailfish SDK (Qt 5.15, offscreen):

```sh
python3 tools/preview/shoot.py screenshots          # all views
python3 tools/preview/shoot.py /tmp/x --only 2-     # one view
python3 tools/preview/render-icons.py               # app icons from IconArt.qml
```

The app itself sticks to Qt 5.6 / ES5 (no `let`/`const`, arrow functions,
template literals) as required on the device.

## Project layout

```
harbour-hockeylive/
├── harbour-hockeylive.desktop     # sailfish-qml launcher, Sailjail: Internet
├── icons/<size>/harbour-hockeylive.png
├── qml/
│   ├── harbour-hockeylive.qml     # ApplicationWindow + live timer
│   ├── Store.qml                  # settings, cache (LocalStorage), network
│   ├── js/api.js                  # endpoints + parsing (pure functions)
│   ├── js/i18n.js                 # Norwegian Bokmål / English strings
│   ├── components/                # TeamLogo, MatchItem, StandingItem, StatItem
│   ├── cover/CoverPage.qml
│   └── pages/                     # Scoreboard, Standings, Schedule, Match,
│                                  # Stats, Settings
├── rpm/                           # .spec + pure-Python RPM builder
├── screenshots/
└── tools/preview/                 # desktop preview + screenshot tooling
```

## License

MIT, see [LICENSE](LICENSE).
