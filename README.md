# Hockey Live
<img src="https://github.com/fsilye/harbour-hockeylive/blob/main/icons/172x172/harbour-hockeylive.png" alt="Hockey Live-app ikon" align="right" width="172" />

The app is **a tribute to my Danish wife and our two hockey playing and loving boys!** I hope the boys will play this wonderful sport for many years.

This is a **Sailfish OS Hockey app** currently showing information for: 
- **[EHL](https://www.ehl.no/)** (the Norwegian Elitehockeyligaen),
- **[Liiga](https://liiga.fi/)** (the top Finnish league),
- **[SHL](https://www.shl.se/)** (Svenska Hockeyligan, the top Swedish league), and
- **[Metal Ligaen](https://metalligaen.dk/)** (the top Danish league). 

The Hockey app is ment for the **Nordic countries** and I have added language support for Norwegian bokmål, Finnish, Swedish, Danish and English.

The app is coded with **Claude Code**. The focus has been on getting the **native feeling** when it comes to presenting the data. To achieve that, I have been using the following skill set: *ilpianista/sailfishos-skill*s. The app has been written as a **Pure QML (Silica) app**, launched with `sailfish-qml`, and it has been built with focus of it being installed and used on the new **Jolla Phone 2026 (Sailfish OS 5.x, aarch64)**.

## Features

Everything below is available for all four leagues. Choose the league
under **Settings > League** (or with "Show …" for the other leagues in the
pull-down menu of the scoreboard), and separately what the **cover**
shows first (**Settings > Default cover view**: same as the app, EHL,
Liiga, SHL, Metal Ligaen or your favorite teams). The arrow on the cover
steps forward through the leagues and the favorites, next to the refresh
button.

- **Scoreboard** – the matches of a match day with live
  scores (today by default, arrows step between match days)
- **Standings** – position, games, regulation wins, overtime /
  shootout wins and losses, regulation losses, goal difference, points;
  tap a team for its schedule
- **Schedule** – the whole season grouped by day, opens at the
  next match; also per team
- **Match** – score, period scores, goals with assists, penalties,
  arena and spectators; **overtime and shootout** live ("LIVE · Overtime" /
  "LIVE · Shootout") and a shootout section with one row per round: every
  attempt with the shooter and a green puck for a goal or a grey one for a
  miss (Metal Ligaen and finished EHL matches publish only the deciding
  shot); when the match is finished, a **Statistics** tab shows
  home team | statistic | away team: goals, shots, faceoff %, power play %
  and penalty kill %
- **Statistics** – points, goals, assists, penalty minutes and
  goalies (save percentage) for EHL, SHL and Metal Ligaen; points, goals, assists,
  penalty minutes and plus/minus for Liiga
- **Favorite teams** – tap the star under a team on a match page; the
  **Favorites** page (pull-down menu of the scoreboard) shows
  every favorite team, of any league, with its running and next matches
- **Team logos** for all teams (fetched from the data source, cached)
- **Norsk bokmål, English, Suomi (Finnish), Svenska (Swedish) and Dansk
  (Danish)** –
  follows the system language, or choose in Settings
- **Live updates** while the app is open and matches are being played
  (every 30 s by default, also while the cover is visible); pull down to
  refresh manually
- **Cover** with a puck flying towards you as translucent background:
  today's matches or the top of the table of the chosen league, or - with
  **My favorite teams** - the running and next matches of your favorite
  teams across all leagues; the arrow next to the refresh button switches
  between the leagues and the favorites, starting at
  **Settings > Default cover view**. Tapping the cover opens the app on the same
  view: the favorites page, the league's standings or today's matches

  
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

| Metal Ligaen: Resultattavle | Stilling | Kamp |
|---|---|---|
| ![Metal Ligaen scoreboard](screenshots/20-metal-resultattavle.png) | ![Metal Ligaen standings](screenshots/21-metal-stilling.png) | ![Metal Ligaen game](screenshots/22-metal-kamp.png) |

| Statistik | Indstillinger | Cover |
|---|---|---|
| ![Metal Ligaen statistics](screenshots/23-metal-statistik.png) | ![Settings in Danish](screenshots/24-metal-indstillinger.png) | ![Metal Ligaen cover](screenshots/25-metal-cover.png) |

| Favorittlag | Cover: favoritter | Cover: liga |
|---|---|---|
| ![Favorite teams](screenshots/26-favoritter.png) | ![Favorites cover](screenshots/27-cover-favoritter.png) | ![League cover](screenshots/7-cover.png) |

> The screenshots are rendered on a desktop with a Silica look-alike (see
> [Preview](#desktop-preview-and-screenshots)) using live data; on the phone
> the app uses the real Silica components and your ambience.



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

**Live scores:** the goal list is only filled after the match. While a
match is running, live.hockey.no gets its events from PubNub (channel
`match:<matchId>:all`, with the subscribe key of the site); Hockey Live
reads the same events through PubNub's REST history API
(`https://ps.pndsn.com/v2/history/sub-key/…/channel/match:<matchId>:all`),
polling only what is new, and counts the goals like the site. The match
page builds goals (scorer, assists, power play / short-handed), penalties
and period scores from the same events until the API has them; player
names come from the live roster event, else from `ta/MatchTeamMembers/<matchId>`. This is not a
documented public API and may change; without events the app shows
`- – -` instead of a score.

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

### Metal Ligaen

The widgets on **[metalligaen.dk](https://metalligaen.dk)** (icestats.at)
read static JSON files from `https://s3.dualstack.eu-west-1.amazonaws.com/den.hokejovyzapis.cz/`;
the player statistics come from **[statistik.metalligaen.dk](https://statistik.metalligaen.dk)**:

| Data | Endpoint |
|---|---|
| Matches (regular season + playoffs, with live scores) | `league-matches/<year>/1.json` |
| Standings | `table/<year>/1.json` |
| Match detail (goals, penalties, periods, attendance) | `widget/esports/match/<matchId>.json` |
| Team logos | `https://den.hokejovyzapis.cz/img/logos/<teamId>.png` |
| Player / goalie statistics | `statistik.metalligaen.dk/metal-liga-stats-theme/stats/get?goalies=0\|1&endgame=0&…` |

A season is named by its first year (2026/27 = `2026`). The statistics
site only answers requests with an `Accept` header, and it has no team ids:
players are matched to teams by name ("Rodovre" = Rødovre Mighty Bulls).
Start times are Danish local time, the same as in Norway and Sweden.
During live games the match list (which carries the live scores) and the
table are polled.

This is an unofficial app, not affiliated with NIHF, Liiga, SHL or Metal
Ligaen. The backend is not a
documented public API and may change. Team logos belong to the clubs; they
are not part of this repository and are loaded at runtime.

## Install on Jolla Phone (Sailfish OS 5.x, aarch64)

Download `harbour-hockeylive-<version>-1.aarch64.rpm` from
[Releases](https://github.com/frankps/harbour-hockeylive/releases) and:

```sh
pkcon install-local harbour-hockeylive-1.8.1-1.aarch64.rpm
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
python3 tools/preview/render-icons.py               # app icon (goalie mask, Pillow)
python3 tools/preview/render-puck.py                # cover background (Pillow)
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
│   ├── Settings.qml               # shared settings, favorite teams, LocalStorage
│   ├── Store.qml                  # one per league: cache, network, live
│   ├── js/api.js                  # EHL endpoints + parsing (pure functions)
│   ├── js/liiga.js                # Liiga endpoints + parsing (same shapes)
│   ├── js/shl.js                  # SHL endpoints + parsing (same shapes)
│   ├── js/metal.js                # Metal Ligaen endpoints + parsing (same shapes)
│   ├── js/favorites.js            # running / next matches of favorite teams
│   ├── js/i18n.js                 # Norwegian Bokmål / English / Finnish / Swedish / Danish
│   ├── components/                # TeamLogo, MatchItem, StandingItem, StatItem,
│   │                              # FavoriteButton
│   ├── cover/CoverPage.qml
│   ├── images/cover-puck.png      # cover background (tools/preview/render-puck.py)
│   └── pages/                     # Scoreboard, Standings, Schedule, Match,
│                                  # Stats, Favorites, Settings
├── rpm/                           # .spec + pure-Python RPM builder
├── screenshots/
└── tools/preview/                 # desktop preview + screenshot tooling
```

## License

MIT, see [LICENSE](LICENSE).
