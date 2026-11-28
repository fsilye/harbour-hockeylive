#!/usr/bin/env python3
"""Render icons/<size>/harbour-hockeylive.png from IconArt.qml using the
QmlLive bench from the Sailfish SDK (see shoot.py)."""
import os
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
SIZES = [86, 108, 128, 172]

HARNESS = r"""
import QtQuick 2.15
import "%(here)s"
Item {
    width: 200; height: 200
    property var sizes: %(sizes)s
    property int idx: 0
    Loader { id: l; sourceComponent: IconArt { s: sizes[idx] } }
    Timer {
        interval: 400; repeat: true; running: true
        onTriggered: {
            if (idx >= sizes.length) return
            var size = sizes[idx]
            var item = l.item
            stop()
            item.grabToImage(function (r) {
                r.saveToFile("%(out)s/" + size + "x" + size + "/harbour-hockeylive.png")
                console.log("ICON " + size)
                idx++
                if (idx >= sizes.length) console.log("ICONS_DONE")
                else start()
            })
        }
    }
}
"""


def main():
    sdk = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else "~/SailfishOS")
    out = os.path.join(ROOT, "icons")
    for s in SIZES:
        os.makedirs(os.path.join(out, "%dx%d" % (s, s)), exist_ok=True)
    d = tempfile.mkdtemp(prefix="hl-icon-")
    with open(os.path.join(d, "Icons.qml"), "w") as f:
        f.write(HARNESS % {"here": "file://" + HERE, "sizes": SIZES, "out": out})
    env = {"HOME": os.environ["HOME"], "PATH": "/usr/bin:/bin", "QT_QPA_PLATFORM": "offscreen",
           "QT_QUICK_BACKEND": "software", "XDG_RUNTIME_DIR": tempfile.mkdtemp()}
    p = subprocess.Popen([os.path.join(sdk, "bin", "qmllivebench"), "--noremote", d,
                          os.path.join(d, "Icons.qml")], env=env, stdout=subprocess.PIPE,
                         stderr=subprocess.STDOUT, text=True)
    try:
        deadline = time.time() + 60
        for line in p.stdout:
            if "ICON" in line or "rror" in line:
                print(line.rstrip())
            if "ICONS_DONE" in line or time.time() > deadline:
                break
    finally:
        p.kill()


if __name__ == "__main__":
    main()
