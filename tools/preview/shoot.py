#!/usr/bin/env python3
"""Render desktop previews / screenshots of Hockey Live without a device.

Uses the QmlLive runtime that ships with the Sailfish SDK (Qt 5.15) and a
small Silica stand-in (tools/preview/mock). The real Silica library is not
available off-device, so the result approximates the on-device look; data
is fetched live from the real backend.

Usage:
    python3 tools/preview/shoot.py OUTDIR [--sdk ~/SailfishOS] [--only NAME]

Shots are defined in SHOTS below (page, language, setup code).
"""
import argparse
import os
import socket
import struct
import subprocess
import sys
import tempfile
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MOCK = os.path.join(ROOT, "tools", "preview", "mock")

# name, language, league, page to push ("" = initial scoreboard), extra JS
# run on the pushed page before grabbing
SHOTS = [
    ("1-resultattavle", "nb", "ehl", "", ""),
    ("2-tabell", "nb", "ehl", "StandingsPage.qml", ""),
    ("3-statistics-en", "en", "ehl", "StatsPage.qml", ""),
    ("4-terminliste", "nb", "ehl", "SchedulePage.qml", ""),
    ("5-match", "nb", "ehl", "MATCH", ""),
    ("6-innstillinger", "nb", "ehl", "SettingsPage.qml", ""),
    ("7-cover", "nb", "ehl", "COVER", ""),
    ("8-liiga-tulostaulu", "fi", "liiga", "", ""),
    ("9-liiga-sarjataulukko", "fi", "liiga", "StandingsPage.qml", ""),
    ("10-liiga-ottelu", "fi", "liiga", "MATCH", ""),
    ("11-liiga-tilastot", "fi", "liiga", "StatsPage.qml", ""),
    ("12-liiga-asetukset", "fi", "liiga", "SettingsPage.qml", ""),
    ("13-liiga-cover", "fi", "liiga", "COVER", ""),
    ("14-shl-resultattavla", "sv", "shl", "", ""),
    ("15-shl-tabell", "sv", "shl", "StandingsPage.qml", ""),
    ("16-shl-match", "sv", "shl", "MATCH", ""),
    ("17-shl-statistik", "sv", "shl", "StatsPage.qml", ""),
    ("18-shl-installningar", "sv", "shl", "SettingsPage.qml", ""),
    ("19-shl-cover", "sv", "shl", "COVER", ""),
    ("20-metal-resultattavle", "da", "metal", "", ""),
    ("21-metal-stilling", "da", "metal", "StandingsPage.qml", ""),
    ("22-metal-kamp", "da", "metal", "MATCH", ""),
    ("23-metal-statistik", "da", "metal", "StatsPage.qml", ""),
    ("24-metal-indstillinger", "da", "metal", "SettingsPage.qml", ""),
    ("25-metal-cover", "da", "metal", "COVER", ""),
    ("26-favoritter", "nb", "ehl", "FAVORITES", ""),
    ("27-cover-favoritter", "nb", "ehl", "COVERFAV", ""),
    # matches decided in a shootout (tall shots: the shootout is below the goals)
    ("28-liiga-voittolaukaukset", "fi", "liiga", "MATCH:2701280", "root.height = 4400"),
    ("29-shl-straffar", "sv", "shl", "MATCH:mcz9uhgh1f", "root.height = 4000"),
    ("30-metal-straffeslag", "da", "metal", "MATCH:561", "root.height = 4400"),
    # finished matches: the statistics tab
    ("31-liiga-tilastot-ottelu", "fi", "liiga", "MATCH:2701274", "app.item.pageStack.currentPage.tab = 1"),
    ("32-shl-matchstatistik", "sv", "shl", "MATCH:mcz9uhgh1f", "app.item.pageStack.currentPage.tab = 1"),
    ("33-metal-kampstatistik", "da", "metal", "MATCH:626", "app.item.pageStack.currentPage.tab = 1"),
    # cover arrow forward: from Liiga (same as the app) to SHL
    ("34-cover-pil-fram", "nb", "liiga", "COVER", "root.coverItem.step(1); root.coverItem.store = app.item.coverStore"),
    # opened from the cover: SHL standings / the favorites page
    ("35-fra-cover-tabell", "nb", "liiga", "", "settings.stepCoverView(1); app.item.coverActive = true; app.item.applicationActive = false; app.item.applicationActive = true"),
    ("36-fra-cover-favoritter", "nb", "liiga", "", "settings.coverLeague = 'favorites'; app.item.coverActive = true; app.item.applicationActive = false; app.item.applicationActive = true"),
]

HARNESS = r"""
import QtQuick 2.15
import "%(pages)s"

Item {
    id: root

    // Pre-compiled so the pages resolve the Silica stand-in like the
    // initial page does.
    property var pageComponents: ({
        "StandingsPage.qml": standingsC, "StatsPage.qml": statsC,
        "SchedulePage.qml": scheduleC, "MatchPage.qml": matchC,
        "SettingsPage.qml": settingsC, "FavoritesPage.qml": favoritesC })
    Component { id: standingsC; StandingsPage {} }
    Component { id: statsC; StatsPage {} }
    Component { id: scheduleC; SchedulePage {} }
    Component { id: matchC; MatchPage {} }
    Component { id: settingsC; SettingsPage {} }
    Component { id: favoritesC; FavoritesPage {} }
    width: 1080
    height: 2400

    Loader {
        id: app
        anchors.fill: parent
        source: "%(app)s"
    }

    property int phase: 0
    property var coverItem: null
    property int waited: 0

    Timer {
        interval: 500
        repeat: true
        running: app.status === Loader.Ready
        onTriggered: {
            var settings = app.item.settings
            var store = app.item.store
            root.waited += interval
            if (root.phase === 0) {
                settings.languageSetting = "%(lang)s"
                settings.league = "%(league)s"
                settings.coverLeague = "app"
                if ("%(page)s" === "FAVORITES" || "%(page)s" === "COVERFAV") {
                    // one favorite team per league; the favorites cover
                    // mode loads (and polls) all their leagues
                    settings.favorites = [
                        { league: "ehl", teamId: 708311, name: "Storhamar", abbr: "STO" },
                        { league: "liiga", teamId: "951626834:ilves", name: "Ilves", abbr: "ILV" },
                        { league: "shl", teamId: "752c-752c12zB7Z", name: "Färjestad", abbr: "FBK" },
                        { league: "metal", teamId: 6, name: "Herning", abbr: "HER" }
                    ]
                    settings.coverLeague = "favorites"
                }
                root.phase = 1
                return
            }
            if (root.phase === 1) {
                var ready = !store.busy && store.matches.length > 0 &&
                            Object.keys(store.logos).length > 0
                if (ready || root.waited > 45000) {
                    var page = "%(page)s"
                    if (page.indexOf("MATCH:") === 0) {
                        app.item.pageStack.push(matchC, { store: store, matchId: (function () {
                            var want = page.substring(6)
                            for (var k = 0; k < store.matches.length; k++) {
                                if (String(store.matches[k].matchId) === want) {
                                    return store.matches[k].matchId
                                }
                            }
                            return want
                        })() })
                    } else if (page === "MATCH") {
                        var m = null
                        for (var i = store.matches.length - 1; i >= 0; i--) {
                            if (store.matches[i].state === "finished") { m = store.matches[i]; break }
                        }
                        app.item.pageStack.push(matchC,
                                                { store: store, matchId: m.matchId })
                    } else if (page === "FAVORITES") {
                        app.item.pageStack.push(favoritesC, { settings: settings })
                    } else if (page === "COVER" || page === "COVERFAV") {
                        var cov = app.item.cover.createObject(root, { store: app.item.coverStore, settings: settings })
                        cov.x = 0; cov.y = 0; cov.z = 100
                        root.coverItem = cov
                    } else if (page === "SettingsPage.qml") {
                        app.item.pageStack.push(root.pageComponents[page], { settings: settings })
                    } else if (page !== "") {
                        app.item.pageStack.push(root.pageComponents[page], { store: store })
                    }
                    root.phase = 2
                    root.waited = 0;
                    %(extra)s;
                }
                return
            }
            var settle = ("%(page)s" === "FAVORITES" || "%(page)s" === "COVERFAV") ? 15000 : 4000
            if (root.phase === 2 && root.waited >= settle) {
                root.phase = 3;
                (root.coverItem || app.item).grabToImage(function (result) {
                    result.saveToFile("%(out)s")
                    console.log("SHOT_DONE %(out)s")
                })
            }
        }
    }
}
"""


def qstring(s):
    b = s.encode("utf-16-be")
    return struct.pack(">I", len(b)) + b


def qbytearray(b):
    return struct.pack(">I", len(b)) + b


def ipc_send(sock, method, payload):
    body = qstring(method) + qbytearray(payload)
    sock.sendall(struct.pack(">Q", len(body)) + body)


def clean_env(sdk):
    env = {
        "HOME": os.environ["HOME"],
        "PATH": "/usr/bin:/bin",
        "QT_QPA_PLATFORM": "offscreen",
        "QT_QUICK_BACKEND": "software",
        "XDG_RUNTIME_DIR": tempfile.mkdtemp(prefix="qmllive-"),
        "LANG": "C.UTF-8",
    }
    return env


def shoot(sdk, outdir, name, lang, league, page, extra, port):
    out = os.path.join(outdir, name + ".png")
    harness_dir = tempfile.mkdtemp(prefix="hl-shot-")
    harness = os.path.join(harness_dir, "Shot.qml")
    with open(harness, "w", encoding="utf-8") as f:
        f.write(HARNESS % {
            "app": "file://" + os.path.join(ROOT, "qml", "harbour-hockeylive.qml"),
            "pages": "file://" + os.path.join(ROOT, "qml", "pages"),
            "lang": lang, "league": league, "page": page, "extra": extra, "out": out,
        })
    bench = os.path.join(sdk, "bin", "qmllivebench")
    proc = subprocess.Popen(
        [bench, "--noremote", "--importpath", MOCK, harness_dir, harness],
        env=clean_env(sdk), stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        text=True, bufsize=1)
    try:
        deadline = time.time() + 90
        log = []
        os.set_blocking(proc.stdout.fileno(), False)
        while time.time() < deadline:
            line = proc.stdout.readline()
            if not line:
                if proc.poll() is not None:
                    break
                time.sleep(0.1)
                continue
            line = line.rstrip()
            log.append(line)
            if "SHOT_DONE" in line:
                time.sleep(0.5)
                return out, log
        raise RuntimeError("timeout\n" + "\n".join(log[-60:]))
    finally:
        proc.kill()
        proc.wait()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("outdir")
    ap.add_argument("--sdk", default=os.path.expanduser("~/SailfishOS"))
    ap.add_argument("--only")
    ap.add_argument("--verbose", action="store_true")
    args = ap.parse_args()
    os.makedirs(args.outdir, exist_ok=True)
    port = 10300
    for name, lang, league, page, extra in SHOTS:
        if args.only and args.only not in name:
            continue
        port += 1
        out, log = shoot(args.sdk, os.path.abspath(args.outdir), name, lang, league, page, extra, port)
        noise = [l for l in log if "warning" in l.lower() or "error" in l.lower() or "qml" in l.lower()]
        if args.verbose:
            print("\n".join(log))
        elif noise:
            print("\n".join(noise[:40]))
        print("wrote " + out)


if __name__ == "__main__":
    sys.exit(main())
