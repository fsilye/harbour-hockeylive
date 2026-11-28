#!/usr/bin/env python3
"""Build the aarch64 RPM for harbour-hockeylive (QML only)
without rpmbuild or the Sailfish SDK (pure Python 3 standard library).

Usage:  python3 rpm/build-rpm-py.py [outdir]

Produces a classic RPM v4 package (gzip-compressed newc cpio payload,
SHA256 file digests, SHA1/SHA256/MD5 signature digests) that rpm 4.x on
Sailfish OS installs with `pkcon install-local` / `rpm -i`.

Package metadata (Version, Release, Summary, License, URL, Requires,
%description, %changelog) is read from rpm/harbour-elitehockeyligaen.spec;
the file list mirrors the spec's %install / %files sections.
"""
import calendar
import gzip
import hashlib
import os
import re
import struct
import sys
import time

NAME = "harbour-hockeylive"
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SPEC = os.path.join(ROOT, "rpm", NAME + ".spec")

# ---------------------------------------------------------------------------
# spec parsing (only what this package needs)
# ---------------------------------------------------------------------------


def parse_spec(path):
    text = open(path, encoding="utf-8").read()
    meta = {}
    for key in ("Name", "Summary", "Version", "Release", "License", "URL"):
        m = re.search(r"^%s:\s*(.+)$" % key, text, re.M)
        meta[key] = m.group(1).strip()
    reqs = []
    for m in re.finditer(r"^Requires:\s*(.+)$", text, re.M):
        parts = m.group(1).split()
        if len(parts) == 3:
            reqs.append((parts[0], parts[1], parts[2]))
        else:
            reqs.append((parts[0], None, ""))
    meta["Requires"] = reqs
    m = re.search(r"^%description\n(.*?)\n%prep", text, re.M | re.S)
    meta["description"] = m.group(1).strip()
    changelog = []
    m = re.search(r"^%changelog\n(.*)$", text, re.M | re.S)
    for entry in re.split(r"\n(?=\* )", m.group(1).strip()):
        lines = entry.split("\n")
        head = lines[0][2:]
        hm = re.match(r"(\w{3} \w{3} +\d+ \d{4}) (.*)$", head)
        ts = calendar.timegm(time.strptime(hm.group(1), "%a %b %d %Y")) + 12 * 3600
        changelog.append((ts, hm.group(2), "\n".join(lines[1:]).strip()))
    meta["changelog"] = changelog
    return meta


# ---------------------------------------------------------------------------
# file list (mirrors %install / %files)
# ---------------------------------------------------------------------------


def collect_files():
    """Return list of (installed_path, source_path_or_None, mode)."""
    files = [
        ("/usr/share/applications/%s.desktop" % NAME,
         os.path.join(ROOT, NAME + ".desktop"), 0o100644),
    ]
    for size in ("86x86", "108x108", "128x128", "172x172"):
        files.append(("/usr/share/icons/hicolor/%s/apps/%s.png" % (size, NAME),
                      os.path.join(ROOT, "icons", size, NAME + ".png"), 0o100644))
    qml_src = os.path.join(ROOT, "qml")
    qml_dst = "/usr/share/%s/qml" % NAME
    files.append((qml_dst, None, 0o040755))
    for dirpath, dirnames, filenames in os.walk(qml_src):
        dirnames.sort()
        rel = os.path.relpath(dirpath, qml_src)
        dst_dir = qml_dst if rel == "." else qml_dst + "/" + rel.replace(os.sep, "/")
        for d in dirnames:
            files.append((dst_dir + "/" + d, None, 0o040755))
        for f in sorted(filenames):
            files.append((dst_dir + "/" + f, os.path.join(dirpath, f), 0o100644))
    files.sort(key=lambda x: x[0].encode())
    return files


# ---------------------------------------------------------------------------
# rpm header encoding
# ---------------------------------------------------------------------------

T_INT16, T_INT32, T_STRING, T_BIN, T_STRING_ARRAY, T_I18N = 3, 4, 6, 7, 8, 9
ALIGN = {T_INT16: 2, T_INT32: 4}


def encode_header(entries, region_tag):
    """entries: dict tag -> (type, value). Returns header blob (with magic)."""
    tags = sorted(entries)
    n = len(tags) + 1  # + region tag
    data = bytearray()
    index = []
    for tag in tags:
        typ, val = entries[tag]
        pad = ALIGN.get(typ, 1)
        while len(data) % pad:
            data.append(0)
        off = len(data)
        if typ == T_INT16:
            data += struct.pack(">%dH" % len(val), *val)
            cnt = len(val)
        elif typ == T_INT32:
            data += struct.pack(">%dI" % len(val), *val)
            cnt = len(val)
        elif typ == T_STRING:
            data += val.encode("utf-8") + b"\0"
            cnt = 1
        elif typ == T_BIN:
            data += val
            cnt = len(val)
        elif typ in (T_STRING_ARRAY, T_I18N):
            for s in val:
                data += s.encode("utf-8") + b"\0"
            cnt = len(val)
        else:
            raise ValueError(typ)
        index.append(struct.pack(">IIiI", tag, typ, off, cnt))
    # region trailer at the very end of the data store
    while len(data) % 4:
        data.append(0)
    trailer_off = len(data)
    data += struct.pack(">IIiI", region_tag, T_BIN, -n * 16, 16)
    index.insert(0, struct.pack(">IIiI", region_tag, T_BIN, trailer_off, 16))
    blob = b"\x8e\xad\xe8\x01\0\0\0\0" + struct.pack(">II", n, len(data))
    return blob + b"".join(index) + bytes(data)


# ---------------------------------------------------------------------------
# cpio (newc) payload
# ---------------------------------------------------------------------------


def cpio_entry(name, ino, mode, nlink, mtime, data):
    nb = name.encode() + b"\0"
    hdr = "070701" + "".join("%08x" % v for v in (
        ino, mode, 0, 0, nlink, mtime, len(data), 0, 0, 0, 0, len(nb), 0))
    out = hdr.encode() + nb
    out += b"\0" * ((4 - len(out) % 4) % 4)
    out += data
    out += b"\0" * ((4 - len(out) % 4) % 4)
    return out


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else ROOT
    meta = parse_spec(SPEC)
    version, release = meta["Version"], meta["Release"]
    evr = "%s-%s" % (version, release)
    mtime = int(os.environ.get("SOURCE_DATE_EPOCH", time.time()))

    files = collect_files()
    contents = []
    for path, src, mode in files:
        contents.append(open(src, "rb").read() if src else b"")

    # --- payload
    cpio = bytearray()
    for i, ((path, src, mode), data) in enumerate(zip(files, contents)):
        cpio += cpio_entry("." + path, i + 1, mode, 2 if src is None else 1, mtime, data)
    cpio += cpio_entry("TRAILER!!!", 0, 0, 1, 0, b"")
    payload = gzip.compress(bytes(cpio), compresslevel=9, mtime=0)

    # --- file metadata
    dirnames, dirindexes, basenames = [], [], []
    for path, _, _ in files:
        d, b = path.rsplit("/", 1)
        d += "/"
        if d not in dirnames:
            dirnames.append(d)
        dirindexes.append(dirnames.index(d))
        basenames.append(b)
    nf = len(files)
    sizes = [len(c) for c in contents]
    digests = [hashlib.sha256(c).hexdigest() if src else ""
               for (_, src, _), c in zip(files, contents)]

    # --- dependencies
    req = [
        ("rpmlib(CompressedFileNames)", 0x1000000 | 0x8 | 0x2, "3.0.4-1"),
        ("rpmlib(FileDigests)", 0x1000000 | 0x8 | 0x2, "4.6.0-1"),
        ("rpmlib(PayloadFilesHavePrefix)", 0x1000000 | 0x8 | 0x2, "4.0-1"),
    ]
    sense = {">=": 0xC, "<=": 0xA, "=": 0x8, ">": 0x4, "<": 0x2}
    for n, op, v in meta["Requires"]:
        req.append((n, sense[op] if op else 0, v))
    prov = [
        ("application()", 0, ""),
        ("application(%s.desktop)" % NAME, 0, ""),
        (NAME, 0x8, evr),
        (NAME + "(aarch-64)", 0x8, evr),
    ]

    cl = meta["changelog"]
    h = {
        100: (T_STRING_ARRAY, ["C"]),
        1000: (T_STRING, NAME),
        1001: (T_STRING, version),
        1002: (T_STRING, release),
        1004: (T_I18N, [meta["Summary"]]),
        1005: (T_I18N, [meta["description"]]),
        1006: (T_INT32, [mtime]),
        1007: (T_STRING, "localhost"),
        1009: (T_INT32, [sum(sizes)]),
        1014: (T_STRING, meta["License"]),
        1016: (T_I18N, ["Unspecified"]),
        1020: (T_STRING, meta["URL"]),
        1021: (T_STRING, "linux"),
        1022: (T_STRING, "aarch64"),
        1028: (T_INT32, sizes),
        1030: (T_INT16, [m for _, _, m in files]),
        1033: (T_INT16, [0] * nf),
        1034: (T_INT32, [mtime] * nf),
        1035: (T_STRING_ARRAY, digests),
        1036: (T_STRING_ARRAY, [""] * nf),
        1037: (T_INT32, [0] * nf),
        1039: (T_STRING_ARRAY, ["root"] * nf),
        1040: (T_STRING_ARRAY, ["root"] * nf),
        1044: (T_STRING, "%s-%s.src.rpm" % (NAME, evr)),
        1045: (T_INT32, [0xFFFFFFFF] * nf),
        1047: (T_STRING_ARRAY, [p[0] for p in prov]),
        1048: (T_INT32, [r[1] for r in req]),
        1049: (T_STRING_ARRAY, [r[0] for r in req]),
        1050: (T_STRING_ARRAY, [r[2] for r in req]),
        1064: (T_STRING, "4.16.1.3"),
        1080: (T_INT32, [c[0] for c in cl]),
        1081: (T_STRING_ARRAY, [c[1] for c in cl]),
        1082: (T_STRING_ARRAY, [c[2] for c in cl]),
        1095: (T_INT32, [1] * nf),
        1096: (T_INT32, list(range(1, nf + 1))),
        1097: (T_STRING_ARRAY, [""] * nf),
        1112: (T_INT32, [p[1] for p in prov]),
        1113: (T_STRING_ARRAY, [p[2] for p in prov]),
        1116: (T_INT32, dirindexes),
        1117: (T_STRING_ARRAY, basenames),
        1118: (T_STRING_ARRAY, dirnames),
        1122: (T_STRING, "-O2 -g"),
        1124: (T_STRING, "cpio"),
        1125: (T_STRING, "gzip"),
        1126: (T_STRING, "9"),
        1132: (T_STRING, "aarch64-meego-linux"),
        1140: (T_INT32, [0] * nf),
        5011: (T_INT32, [8]),  # file digest algo: SHA256
        5062: (T_STRING, "utf-8"),
        5092: (T_STRING_ARRAY, [hashlib.sha256(payload).hexdigest()]),
        5093: (T_INT32, [8]),
    }
    header = encode_header(h, 63)

    sig = encode_header({
        269: (T_STRING, hashlib.sha1(header).hexdigest()),
        273: (T_STRING, hashlib.sha256(header).hexdigest()),
        1000: (T_INT32, [len(header) + len(payload)]),
        1004: (T_BIN, hashlib.md5(header + payload).digest()),
        1007: (T_INT32, [len(cpio)]),
    }, 62)
    sig += b"\0" * ((8 - len(sig) % 8) % 8)

    lead_name = ("%s-%s" % (NAME, evr)).encode()[:65]
    lead = (b"\xed\xab\xee\xdb" + bytes([3, 0]) + struct.pack(">HH", 0, 19)
            + lead_name.ljust(66, b"\0") + struct.pack(">HH", 1, 5) + b"\0" * 16)
    assert len(lead) == 96

    out = os.path.join(outdir, "%s-%s.aarch64.rpm" % (NAME, evr))
    with open(out, "wb") as f:
        f.write(lead + sig + header + payload)
    print("Built: " + out)


if __name__ == "__main__":
    main()
