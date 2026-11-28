# Hockey Live

**The app is a tribute to my two hockey playing and loving boys!** I hope they will play this wonderful sport for many years.

This is a Sailfish OS Hockey app currently showing information for **EHL** (the Norwegian Elitehockeyligaen), **Liiga** (the top Finnish league) and **SHL** (Svenska Hockeyligan, the top Swedish league). We cheer for **Vålerenga** and **Färjestad**!

The app is coded with **Claude Code**. 

Focus is getting the native feeling when it comes to presenting the data. To achieve that, I have been using the following skill set: ilpianista/sailfishos-skills. The app has been written as a Pure QML (Silica) app, launched with `sailfish-qml`, and it has been built with focus of it being installed and used on the new Jolla Phone 2026 (Sailfish OS 5.x, aarch64).

I'll add language support as I add more national leagues. Current version comes with Norwegian bokmål, Finnish, Swedish and English language support.

## Some Screenshots

| Resultattavle | Tabell | Statistics (English) |
|---|---|---|
| ![Scoreboard](screenshots/1-resultattavle.png) | ![Standings](screenshots/2-tabell.png) | ![Statistics](screenshots/3-statistics-en.png) |

| Terminliste | Kamp | Innstillinger |
|---|---|---|
| ![Schedule](screenshots/4-terminliste.png) | ![Match](screenshots/5-match.png) | ![Settings](screenshots/6-innstillinger.png) |

| Liiga: Tulostaulu | Sarjataulukko | Ottelu |
|---|---|---|
| ![Liiga scoreboard](screenshots/8-liiga-tulostaulu.png) | ![Liiga standings](screenshots/9-liiga-sarjataulukko.png) | ![Liiga game](screenshots/10-liiga-ottelu.png) |

| Tilastot | Asetukset | Cover |
|---|---|---|
| ![Liiga statistics](screenshots/11-liiga-tilastot.png) | ![Settings in Finnish](screenshots/12-liiga-asetukset.png) | ![Liiga cover](screenshots/13-liiga-cover.png) |

| SHL: Resultattavla | Tabell | Match |
|---|---|---|
| ![SHL scoreboard](screenshots/14-shl-resultattavla.png) | ![SHL standings](screenshots/15-shl-tabell.png) | ![SHL game](screenshots/16-shl-match.png) |

| Statistik | Inställningar | Omslag |
|---|---|---|
| ![SHL statistics](screenshots/17-shl-statistik.png) | ![Settings in Swedish](screenshots/18-shl-installningar.png) | ![SHL cover](screenshots/19-shl-cover.png) |

> The screenshots are rendered on a desktop with a Silica look-alike (see
> [Preview](#desktop-preview-and-screenshots)) using live data; on the phone
> the app uses the real Silica components and your ambience.

## Features

Everything below is available for all three leagues. Choose the league
under **Settings > League** (or with "Show …" for the other two leagues in
the pull-down menu of the scoreboard), and separately which league the
**cover** shows (**Settings > League on cover**: same as the app, EHL,
Liiga or SHL).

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
  goalies (save percentage) for EHL and SHL; points, goals, assists,
  penalty minutes and plus/minus for Liiga
- **Team logos** for all teams (fetched from the data source, cached)
- **Norsk bokmål, English, Suomi (Finnish) and Svenska (Swedish)** –
  follows the system language, or choose in Settings
- **Live updates** while the app is open and matches are being played
  (every 30 s by default); pull down to refresh manually; the cover shows
  today's matches or the top of the table of the chosen league

## Data sources

### EHL

All EHL data comes from **[live.hockey.no](https://live.hockey.no)**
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

### Liiga

Liiga data comes from the JSON API behind **[liiga.fi](https://liiga.fi)**,
`https://liiga.fi/api/v2/` (no key needed):

| Data | Endpoint |
|---|---|
| Games (regular season, playoffs) | `games?tournament=runkosarja\|playoffs&season=<year>` |
| Game detail (goals, penalties, periods, players) | `games/<season>/<gameId>` |
| Standings + team logos | `standings/?season=<year>` |
| Player statistics | `players/stats/summed/<year>/<year>/runkosarja/true?dataType=basicStats` |

A season is named by the year it ends in (2026/27 = `2027`). The full game
list is large (~2 MB), so during live games only the standings and the
details of the running games are polled. Liiga's public API has no goalie
statistics without authentication, so the Liiga statistics show plus/minus
instead. Start times are shown in the phone's time zone.

### SHL

SHL data comes from the JSON API behind **[shl.se](https://www.shl.se)**,
`https://www.shl.se/api/` (no key needed):

| Data | Endpoint |
|---|---|
| Season / series / game types | `sports-v2/season-series-game-types-filter` (the site's default season) |
| Games (regular season, playoff) | `sports-v2/game-schedule?seasonUuid=…&seriesUuid=…&gameTypeUuid=…` |
| Standings + team logos | `statistics-v2/league-standings?ssgtUuid=…` |
| Player / goalie statistics | `statistics-v2/stats-info/players_summary`, `…/goalkeepers_summary` |
| Live state and score | `gameday/play-by-play/<gameUuid>` (the schedule and `sports-v2/game-info/<gameUuid>` still say "pre-game" while a game is running; game-info confirms the final result) |
| Goals, assists, penalties | `gameday/play-by-play/<gameUuid>` |

The logos are only available as SVG, and several of them do not render
with the phone's Qt 5.6 as published: some use non-ASCII ids, and some
define their colours as CSS classes in a `<style>` block without
`type="text/css"`, which Qt before 5.10 ignores. The app therefore
downloads the SVG text, makes it ASCII-only, writes the CSS class rules
onto the shapes as `style` attributes and stores the result as a `data:`
URI (cached offline); the package depends on
`qt5-qtsvg-plugin-imageformat-svg`. Playoff games whose
teams are not decided yet are not shown.

This is an unofficial app, not affiliated with NIHF, Liiga or SHL. The backend is not a
documented public API and may change. Team logos belong to the clubs; they
are not part of this repository and are loaded at runtime.

## Install on Jolla Phone (Sailfish OS 5.x, aarch64)

Download `harbour-hockeylive-<version>-1.aarch64.rpm` from
[Releases](https://github.com/frankps/harbour-hockeylive/releases) and:

```sh
pkcon install-local harbour-hockeylive-1.2.2-1.aarch64.rpm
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
│   ├── Settings.qml               # shared settings + LocalStorage
│   ├── Store.qml                  # one per league: cache, network, live
│   ├── js/api.js                  # EHL endpoints + parsing (pure functions)
│   ├── js/liiga.js                # Liiga endpoints + parsing (same shapes)
│   ├── js/shl.js                  # SHL endpoints + parsing (same shapes)
│   ├── js/i18n.js                 # Norwegian Bokmål / English / Finnish / Swedish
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
