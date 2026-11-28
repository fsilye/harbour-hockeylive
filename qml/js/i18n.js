.pragma library

// UI strings in Norwegian Bokmål (nb) and English (en).
// Plain JS tables instead of Qt .qm files: the app is QML-only (no
// compiled binary), and this allows switching language at runtime from
// Settings without restarting.

var STRINGS = {
    nb: {
        appName: "Hockey Live",
        scoreboard: "Resultattavle",
        standings: "Tabell",
        schedule: "Terminliste",
        statistics: "Statistikk",
        settings: "Innstillinger",
        about: "Om",
        refresh: "Oppdater",
        updating: "Oppdaterer…",
        updated: "Oppdatert %1",
        never: "aldri",
        today: "I dag",
        yesterday: "I går",
        tomorrow: "I morgen",
        live: "LIVE",
        final: "Slutt",
        noMatchesDay: "Ingen kamper denne dagen",
        noData: "Ingen data ennå",
        pullToRefresh: "Trekk ned for å oppdatere",
        networkError: "Nettverksfeil",
        httpError: "HTTP-feil %1",
        noSeason: "Fant ingen aktiv sesong",
        noTournament: "Fant ikke EHL i sesongen %1",
        team: "Lag",
        colPlayed: "K",
        colWins: "S",
        colOtWins: "SO",
        colOtLosses: "TO",
        colLosses: "T",
        colDiff: "+/-",
        colPoints: "P",
        legendStandings: "K kamper · S seier · SO seier etter overtid/straffer · TO tap etter overtid/straffer · T tap · P poeng",
        points: "Poeng",
        goals: "Mål",
        assists: "Assist",
        pim: "Utvisningsmin.",
        goalies: "Keepere",
        savePct: "Redn.%",
        gaa: "GAA",
        games: "Kamper",
        gamesShort: "%1 k",
        category: "Kategori",
        goalsAssists: "%1 M, %2 A",
        goalieLine: "%1 k · %2 GAA · %3 redn.",
        round: "Runde",
        arena: "Arena",
        spectators: "%1 tilskuere",
        periods: "Perioder",
        goalsHeader: "Mål",
        penalties: "Utvisninger",
        noGoals: "Ingen mål registrert",
        assistBy: "Assist: %1",
        unassisted: "Uten assist",
        emptyNet: "tomt mål",
        penaltyShot: "straffeslag",
        gwg: "avgjørende",
        liveAuto: "Oppdateres automatisk",
        startsAt: "Starter kl. %1",
        upcoming: "Kommende",
        results: "Resultater",
        allMatches: "Alle kamper",
        jumpToNext: "Gå til neste kamp",
        language: "Språk",
        langAuto: "Automatisk (systemspråk)",
        langNb: "Norsk bokmål",
        langEn: "English",
        liveUpdates: "Live-oppdatering",
        liveUpdatesDesc: "Henter nye resultater mens appen er åpen og det spilles kamper",
        interval: "Oppdateringsintervall",
        seconds: "%1 s",
        tournament: "Turnering",
        season: "Sesong",
        dataSource: "Data fra live.hockey.no (Norges Ishockeyforbund). Appen er uoffisiell og ikke tilknyttet NIHF.",
        logosNote: "Laglogoer hentes fra samme kilde og vises når de er tilgjengelige.",
        weekdays: ["søndag", "mandag", "tirsdag", "onsdag", "torsdag", "fredag", "lørdag"],
        months: ["jan.", "feb.", "mars", "april", "mai", "juni", "juli", "aug.", "sep.", "okt.", "nov.", "des."]
    },
    en: {
        appName: "Hockey Live",
        scoreboard: "Scoreboard",
        standings: "Standings",
        schedule: "Schedule",
        statistics: "Statistics",
        settings: "Settings",
        about: "About",
        refresh: "Refresh",
        updating: "Updating…",
        updated: "Updated %1",
        never: "never",
        today: "Today",
        yesterday: "Yesterday",
        tomorrow: "Tomorrow",
        live: "LIVE",
        final: "Final",
        noMatchesDay: "No matches on this day",
        noData: "No data yet",
        pullToRefresh: "Pull down to refresh",
        networkError: "Network error",
        httpError: "HTTP error %1",
        noSeason: "No active season found",
        noTournament: "EHL not found in season %1",
        team: "Team",
        colPlayed: "GP",
        colWins: "W",
        colOtWins: "OTW",
        colOtLosses: "OTL",
        colLosses: "L",
        colDiff: "+/-",
        colPoints: "P",
        legendStandings: "GP games · W wins · OTW overtime/shootout wins · OTL overtime/shootout losses · L losses · P points",
        points: "Points",
        goals: "Goals",
        assists: "Assists",
        pim: "Penalty min.",
        goalies: "Goalies",
        savePct: "SV%",
        gaa: "GAA",
        games: "Games",
        gamesShort: "%1 GP",
        category: "Category",
        goalsAssists: "%1 G, %2 A",
        goalieLine: "%1 GP · %2 GAA · %3 saves",
        round: "Round",
        arena: "Arena",
        spectators: "%1 spectators",
        periods: "Periods",
        goalsHeader: "Goals",
        penalties: "Penalties",
        noGoals: "No goals recorded",
        assistBy: "Assists: %1",
        unassisted: "Unassisted",
        emptyNet: "empty net",
        penaltyShot: "penalty shot",
        gwg: "game winner",
        liveAuto: "Updates automatically",
        startsAt: "Starts at %1",
        upcoming: "Upcoming",
        results: "Results",
        allMatches: "All matches",
        jumpToNext: "Go to next match",
        language: "Language",
        langAuto: "Automatic (system language)",
        langNb: "Norsk bokmål",
        langEn: "English",
        liveUpdates: "Live updates",
        liveUpdatesDesc: "Fetch new results while the app is open and matches are being played",
        interval: "Update interval",
        seconds: "%1 s",
        tournament: "Tournament",
        season: "Season",
        dataSource: "Data from live.hockey.no (Norwegian Ice Hockey Federation). This app is unofficial and not affiliated with NIHF.",
        logosNote: "Team logos are fetched from the same source and shown when available.",
        weekdays: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"],
        months: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    }
};

// Norwegian (nb, nn, no) system locales get Bokmål, everything else English.
function resolve(setting, systemLocale) {
    if (setting === "nb" || setting === "en") {
        return setting;
    }
    var l = String(systemLocale || "").toLowerCase();
    return (l.indexOf("nb") === 0 || l.indexOf("nn") === 0 || l.indexOf("no") === 0) ? "nb" : "en";
}

// t("en", "updated", "18:02") -> "Updated 18:02"
function t(lang, key) {
    var table = STRINGS[lang] || STRINGS.en;
    var s = table[key];
    if (s === undefined) {
        s = STRINGS.en[key];
    }
    if (s === undefined) {
        return key;
    }
    if (typeof s !== "string") {
        return s;
    }
    for (var i = 2; i < arguments.length; i++) {
        s = s.split("%" + (i - 1)).join(String(arguments[i]));
    }
    return s;
}

// Day header for a "YYYY-MM-DD" key relative to today.
function dayLabel(lang, key, now) {
    var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(key || "");
    if (!m) {
        return "";
    }
    var d = new Date(+m[1], +m[2] - 1, +m[3]);
    var today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    var diff = Math.round((d.getTime() - today.getTime()) / 86400000);
    var date = longDate(lang, d);
    if (diff === 0) {
        return t(lang, "today") + " · " + date;
    }
    if (diff === -1) {
        return t(lang, "yesterday") + " · " + date;
    }
    if (diff === 1) {
        return t(lang, "tomorrow") + " · " + date;
    }
    var wd = t(lang, "weekdays")[d.getDay()];
    return wd.charAt(0).toUpperCase() + wd.substring(1) + " " + date;
}

function longDate(lang, d) {
    var months = t(lang, "months");
    if (lang === "nb") {
        return d.getDate() + ". " + months[d.getMonth()];
    }
    return months[d.getMonth()] + " " + d.getDate();
}
