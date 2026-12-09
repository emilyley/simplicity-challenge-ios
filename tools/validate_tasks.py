#!/usr/bin/env python3
"""Checks SimplicityChallenge/Resources/tasks.json before you rebuild the app.

Usage: python3 tools/validate_tasks.py [path/to/tasks.json]
"""
import datetime
import json
import sys
from pathlib import Path

DEFAULT = Path(__file__).resolve().parent.parent / "SimplicityChallenge" / "Resources" / "tasks.json"
MAX_STEPS = 6
MAX_CHARS = 420  # title + steps + permission; longer cards push the buttons off a regular iPhone


def check(where, t, problems, warnings):
    if not str(t.get("t") or "").strip():
        problems.append(f"{where}: no title")
    m = t.get("m")
    if not isinstance(m, int) or not 1 <= m <= 15:
        problems.append(f"{where}: minutes should be 1 to 15 (is {m!r})")
    steps = t.get("s") or []
    if not steps:
        problems.append(f"{where}: no steps")
    if len(steps) > MAX_STEPS:
        problems.append(f"{where}: {len(steps)} steps, at most {MAX_STEPS}")
    for text in [t.get("t") or "", t.get("p") or "", *steps]:
        if "\n" in text or "\r" in text:
            problems.append(f"{where}: line break inside {text[:40]!r} (keep it one paragraph)")
    # Every title ends with a period (or ! or ?), quotes allowed after it (Emily, Dec 9).
    title = str(t.get("t") or "").rstrip().rstrip('"”’)')
    if title and title[-1] not in ".!?":
        problems.append(f"{where}: title has no ending punctuation: {t.get('t')!r}")
    dn = str(t.get("dn") or "").rstrip().rstrip('"”’)')
    if dn and dn[-1] not in ".!?":
        problems.append(f"{where}: done line has no ending punctuation: {t.get('dn')!r}")
    if not t.get("up"):
        warnings.append(f"{where}: no optional upgrade")
    size = len(t.get("t") or "") + sum(len(s) for s in steps) + len(t.get("p") or "")
    if size > MAX_CHARS:
        warnings.append(f"{where}: long ({size} characters), may not fit on one screen")
    up = t.get("up")
    if up and not str(up.get("url") or "").startswith("https://"):
        problems.append(f"{where}: upgrade link should start with https://")
    physical_only(where, up, problems)


CATALOG = Path(__file__).resolve().parent.parent / "content" / "shop-catalog.json"
PRINTFUL = {p["url"].rstrip("/").rsplit("/", 1)[-1] for p in json.loads(CATALOG.read_text(encoding="utf-8"))
            if p.get("fulfilledBy") == "printful"} if CATALOG.exists() else set()


def physical_only(where, up, problems):
    """Upgrades are physical products only (Emily, Dec 9): no printables, digital, Frame TV art
    or Printful items."""
    for u in ([up] + (up.get("alts") or [])) if up else []:
        handle = str(u.get("url") or "").split("?")[0].rstrip("/").rsplit("/", 1)[-1].lower()
        if handle in PRINTFUL or any(w in handle for w in ("printable", "prinable", "digital", "frame-tv", "tv-art", "tumbler")):
            problems.append(f"{where}: not a physical product ({u.get('name')})")


def main() -> int:
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT
    data = json.loads(path.read_text(encoding="utf-8"))
    problems, warnings = [], []
    calendar = data.get("calendar") or []

    # Every date of a leap year, exactly once (Feb 29 is only shown in leap years).
    want = []
    d = datetime.date(2028, 1, 1)
    while d.year == 2028:
        want.append((d.month, d.day))
        d += datetime.timedelta(days=1)
    have = [(t.get("mo"), t.get("d")) for t in calendar]
    for md in want:
        if have.count(md) != 1:
            problems.append(f"{md[0]}/{md[1]}: appears {have.count(md)} times, needs 1")
    for md in set(have) - set(want):
        problems.append(f"{md}: not a real date")

    pack_names = [c.get("name") for c in data.get("challenges") or []]
    for t in calendar:
        where = f"{t.get('mo')}/{t.get('d')}"
        if not (t.get("label") or "").strip():
            problems.append(f"{where}: no label")
        if any((t.get("label") or "").startswith(f"{n} ·") for n in pack_names):
            problems.append(f"{where}: challenge-pack day on the 365 calendar ({t.get('label')})")
        check(where, t, problems, warnings)
    for c in data.get("challenges") or []:
        if len(c.get("days") or []) != 10:
            problems.append(f"{c.get('name')}: {len(c.get('days') or [])} days, needs 10")
        if not c.get("start"):
            problems.append(f"{c.get('name')}: no start date")
        for i, t in enumerate(c.get("days") or [], 1):
            physical_only(f"{c.get('name')} {i}", t.get("up"), problems)
    physical_only("house default", data.get("fallbackUpgrade"), problems)
    for w in warnings:
        print("note:", w)
    for p in problems:
        print("PROBLEM:", p)
    print("OK" if not problems else f"{len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
