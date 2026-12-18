#!/usr/bin/env python3
"""Builds SimplicityChallenge/Resources/tasks.json from the Task Calendar sheet.

1. In the Task Calendar sheet, download the "365 Calendar" tab as CSV and save it
   over content/calendar-365.csv (columns A to S, header row first).
2. Run: python3 tools/build_tasks.py
3. Run: python3 tools/validate_tasks.py

Columns are read by position (A = date ... S = upgrade image), so renaming a
header in the sheet is fine; moving a column is not.

The challenge packs are separate from the 365 days (Emily, Dec 8): they live in
content/challenge-packs.csv (same columns, label "Spring Cleaning · Day N" and so
on; the date columns are ignored). Packs start anytime from the Challenges tab and
never show on Today. Their colors, blurbs and order live in CHALLENGES below.
"""
import csv
import json
import re
from pathlib import Path

from past_tense import past

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "content" / "calendar-365.csv"
PACKS = ROOT / "content" / "challenge-packs.csv"
# "Upgrade Backups" tab as CSV (A product, B other colorway, C same-job product,
# D line for C, E color-free line for B). Row "HOUSE DEFAULT" = the last-resort pick.
BACKUPS = ROOT / "content" / "upgrade-backups.csv"
# Product titles -> url and photo (from the Simplified Shopify catalog).
CATALOG = ROOT / "content" / "shop-catalog.json"
OUT = ROOT / "SimplicityChallenge" / "Resources" / "tasks.json"
LEAD = "give yourself permission "
# Task upgrades are always physical products (Emily, Dec 9): never these Shopify types,
# and never a link that says printable or digital. The app applies the same rule.
EXCLUDED_TYPES = {"printables", "digital planners", "gift cards", "frame tv art", "tumblers"}
EXCLUDED_WORDS = ("printable", "prinable", "digital", "frame-tv", "tv-art", "tumbler")  # "prinable" is a real shop link; all tumblers are Printful
# Printful (print-on-demand) items never show either (Emily, Dec 9). shop-catalog.json marks
# them "fulfilledBy": "printful", from the Shopify tag "printful". The app also checks the tag live.

# Pack colors (approved Dec 9): Spring Chartreuse, Summer Carolina, BTS Azure, Holiday Medium Pink.
# Pack colors = the deepened day colors (Emily, Dec 9 pm).
# Dec 15: their own colors, outside our palette, to feel fresh: Spring lilac, Summer
# tangerine, Back to School chalkboard green, Holiday berry.
# Then from emilyley.com prints: Holiday = Evergreen, Back to School = Berry Stripe berry,
# Spring a warm, pinker lilac, Summer a brighter tangerine (Cabana / Blush Oranges), Sprint watermelon.
# Final picks (Emily, Dec 15 color page): Sprint cornflower, Car lagoon, Spring soft orchid,
# Summer tangerine, Back to School raspberry berry, Holiday evergreen. White text always.
# Then Sherbet Stripe (Emily, Dec 15): each stripe deepened for white text, in page order:
# blue, mint, lime, peach, bubblegum, and a warm sherbet crimson for Holiday (not purple).
# Then (Emily, Dec 15): Holiday a pretty emerald, Summer a deep tangerine leaning pink.
# Order here is the order of the year. "start" = its season (for ordering and the
# "best in" hint); packs can be started any day.
CHALLENGES = [
    # Anytime: no season, ten 6-minute tasks to get your day back (Emily, Dec 15).
    {"id": "sprint", "name": "1-Hour Sprint", "blurb": "get your day back", "anytime": True,
     "color": "6B94D4", "tint": "F0F4FB", "ink": "6B94D4", "start": [1, 1]},
    {"id": "car", "name": "Car Reset", "blurb": "trash out, crumbs gone, tank full", "anytime": True,
     "color": "14466C", "tint": "E8EDF2", "ink": "14466C", "start": [1, 1]},
    # Six anytime rounds from Brady's reviewer session (Emily, Dec 18).
    {"id": "room", "name": "Your Room", "blurb": "a calmer place to rest", "anytime": True,
     "color": "E91E76", "tint": "FDEDF4", "ink": "E91E76", "start": [1, 1]},
    {"id": "desk", "name": "Your Desk", "blurb": "clear space to think", "anytime": True,
     "color": "009CA7", "tint": "EBF7F8", "ink": "009CA7", "start": [1, 1]},
    {"id": "bag", "name": "Your Bag", "blurb": "carry only what you need", "anytime": True,
     "color": "2BB673", "tint": "EEF9F4", "ink": "2BB673", "start": [1, 1]},
    {"id": "phone", "name": "Your Phone", "blurb": "less noise, more calm", "anytime": True,
     "color": "1280BC", "tint": "ECF5FA", "ink": "1280BC", "start": [1, 1]},
    {"id": "closet", "name": "Your Closet", "blurb": "wear what you love", "anytime": True,
     "color": "DDA21F", "tint": "FCF8ED", "ink": "DDA21F", "start": [1, 1]},
    {"id": "pantry", "name": "Your Pantry", "blurb": "see what you have", "anytime": True,
     "color": "3FB8B8", "tint": "F0F9F9", "ink": "3FB8B8", "start": [1, 1]},
    {"id": "spring", "name": "Spring Cleaning", "blurb": "closets and fresh air",
     "color": "7FA14A", "tint": "F2F6ED", "ink": "7FA14A", "start": [3, 1]},
    {"id": "summer", "name": "Summer Prep", "blurb": "beach bags to the fridge",
     "color": "E2683C", "tint": "FCF0EC", "ink": "E2683C", "start": [6, 1]},
    {"id": "school", "name": "Back to School", "blurb": "start the season organized",
     "color": "D9619F", "tint": "FBEFF5", "ink": "D9619F", "start": [8, 1]},
    {"id": "holiday", "name": "Holiday Prep", "blurb": "simplify the season",
     "color": "1B7F5B", "tint": "E8F2EF", "ink": "1B7F5B", "start": [12, 1]},
]

# Column positions (A = 0).
MONTH, DAY, LABEL, TASK, MINUTES, COST, PERM, WHY = 1, 2, 3, 4, 5, 6, 7, 8
STEPS = range(9, 15)            # J..O
UP_COPY, UP_NAME, UP_URL, UP_IMG = 15, 16, 17, 18   # P..S
DONE_LINE = 24                  # Y: "Edited my holiday decor" for the story card (X is not read)


def cell(row, i):
    # No hard line breaks anywhere, e.g. inside the old permission line (Emily, Dec 9).
    s = " ".join((row[i] if i < len(row) else "").split())
    return s or None


def punctuated(s):
    """Every title and done line ends with . ! or ? (Emily, Dec 9). Quotes may follow."""
    if not s:
        return s
    if s.rstrip('"\u201d\u2019)')[-1:] in (".", "!", "?"):
        return s
    return s + "."


def task(row):
    # The note under the bullets (Emily, Dec 9 pm): col H, one sentence, shown word for
    # word in Georgia italic after a hairline. Steps J-O are only the bullets.
    perm = cell(row, PERM)
    steps = [s for s in (cell(row, i) for i in STEPS) if s]
    t = {
        "mo": int(float(row[MONTH])),
        "d": int(float(row[DAY])),
        "label": cell(row, LABEL) or "Simplicity Challenge",
        "t": punctuated(cell(row, TASK)),
        "m": int(float(cell(row, MINUTES) or 15)),
        "s": steps,
    }
    # Cost shows on the card ("15 min · $0"). Only stored when it isn't $0: a few bonus-round
    # tasks cost a little, like a car wash (Emily, Dec 15).
    cost = cell(row, COST)
    if cost and cost != "$0":
        t["c"] = cost
    if perm:
        t["p"] = perm
    if cell(row, WHY):
        t["why"] = cell(row, WHY)
    # Story card: the team's done line (col Y), else the title in past tense.
    done_line = punctuated(cell(row, DONE_LINE) or past(t["t"] or ""))
    if done_line:
        t["dn"] = done_line
    if cell(row, UP_COPY) and cell(row, UP_URL):
        t["up"] = {"copy": cell(row, UP_COPY), "name": cell(row, UP_NAME),
                   "url": cell(row, UP_URL), "img": cell(row, UP_IMG)}
    return t


def main():
    def read(path):
        with open(path, newline="", encoding="utf-8") as f:
            return [task(r) for r in list(csv.reader(f))[1:] if len(r) > TASK and r[TASK].strip()]
    calendar = sorted(read(SRC), key=lambda t: (t["mo"], t["d"]))
    # Hand-picked line counts for the big caps title (Emily, Dec 15 card review):
    # "M-D": a line count, or the exact lines split at "|". Titles with "emergency contacts" always get 3.
    lines_path = ROOT / "content" / "title-lines.json"
    title_lines = json.loads(lines_path.read_text(encoding="utf-8")) if lines_path.exists() else {}
    for t in calendar:
        n = title_lines.get("%d-%d" % (t["mo"], t["d"]))
        if n is None and "emergency contacts" in (t["t"] or "").lower():
            n = 3
        if isinstance(n, str):
            # Exact lines, split at "|" (must spell the title word for word).
            if " ".join(n.replace("|", " ").split()) != t["t"]:
                raise SystemExit("title-lines.json %d-%d does not match the title" % (t["mo"], t["d"]))
            t["tb"] = n.split("|")
        elif n:
            t["tl"] = n
    pack_rows = read(PACKS)

    challenges = []
    for meta in CHALLENGES:
        pattern = re.compile(re.escape(meta["name"]) + r"\s*·\s*Day\s*(\d+)$")
        on_calendar = [t for t in calendar if pattern.match(t["label"])]
        if on_calendar:
            dates = ", ".join("%d/%d" % (t["mo"], t["d"]) for t in on_calendar)
            raise SystemExit(meta["name"] + " days are still on the 365 calendar (" + dates + "). "
                             "Packs belong in content/challenge-packs.csv only.")
        days = sorted(((int(m.group(1)), t) for t in pack_rows
                       if (m := pattern.match(t["label"]))), key=lambda x: x[0])
        if not days:
            continue
        # Hand-picked title lines for round days too: "<round id>-<day>" (Emily, Dec 15).
        for n_, t_ in days:
            pick = title_lines.get("%s-%d" % (meta["id"], n_))
            if isinstance(pick, str):
                if " ".join(pick.replace("|", " ").split()) != t_["t"]:
                    raise SystemExit("title-lines.json %s-%d does not match the title" % (meta["id"], n_))
                t_["tb"] = pick.split("|")
            elif pick:
                t_["tl"] = pick
        challenges.append({**meta,
                           "days": [{k: v for k, v in t.items() if k not in ("mo", "d", "label")}
                                    for _, t in days]})

    # Sold-out backups: the app tries the day's product, then B, then C, then the house default.
    catalog_list = json.loads(CATALOG.read_text(encoding="utf-8"))
    catalog = {p["title"]: p for p in catalog_list}
    by_handle = {p["url"].rstrip("/").rsplit("/", 1)[-1]: p for p in catalog_list}

    def physical(up):
        handle = up["url"].split("?")[0].rstrip("/").rsplit("/", 1)[-1].lower()
        known = by_handle.get(handle, {})
        if known.get("type", "").lower() in EXCLUDED_TYPES or known.get("fulfilledBy") == "printful":
            return False
        return not any(w in handle for w in EXCLUDED_WORDS)

    def product(title, line):
        p = catalog.get(title)
        if not p:
            raise SystemExit(f"Backup product not in catalog: {title}")
        return {"copy": line, "name": title, "url": p["url"], "img": p.get("image")}
    backups, fallback = {}, None
    with open(BACKUPS, newline="", encoding="utf-8") as f:
        for r in list(csv.reader(f))[1:]:
            r = (r + [""] * 5)[:5]
            a, b, c, d, e = (x.strip() for x in r)
            if a == "HOUSE DEFAULT":
                fallback = product(c, d)
            elif a:
                alts = []
                if b and e:
                    alts.append(product(b, e))
                if c and d:
                    alts.append(product(c, d))
                backups[a] = alts
    missing = set()
    for t in calendar:
        name = (t.get("up") or {}).get("name")
        if name in backups:
            t["up"]["alts"] = backups[name]
        elif name:
            missing.add(name)
    for c in challenges:
        for t in c["days"]:
            name = (t.get("up") or {}).get("name")
            if name in backups:
                t["up"]["alts"] = backups[name]
    if missing:
        print("note: no backups for", ", ".join(sorted(missing)))

    # Physical products only. A printable day falls to its first physical backup (with that
    # backup's own line); with none, the day has no upgrade until CONTENT swaps it.
    if fallback and not physical(fallback):
        raise SystemExit(f"House default must be a physical product, not {fallback['name']}")
    dropped = []
    def keep_physical(t, where):
        up = t.get("up")
        if not up:
            return
        chain = [u for u in [{k: v for k, v in up.items() if k != "alts"}] + up.get("alts", []) if physical(u)]
        if len(chain) < 1 + len(up.get("alts", [])):
            dropped.append(f"{where} ({up['name']})")
        if not chain:
            del t["up"]
            return
        t["up"] = {**chain[0], **({"alts": chain[1:]} if chain[1:] else {})}
    for t in calendar:
        keep_physical(t, "%d/%d" % (t["mo"], t["d"]))
    for c in challenges:
        for i, t in enumerate(c["days"], 1):
            keep_physical(t, f"{c['name']} {i}")
    if dropped:
        print(f"note: left out {len(dropped)} printable/digital/Printful upgrades:", "; ".join(dropped))

    data = {"calendar": calendar, "challenges": challenges, "fallbackUpgrade": fallback}
    OUT.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Wrote {OUT.relative_to(ROOT)}: {len(calendar)} days, "
          + ", ".join(f"{c['name']} {len(c['days'])} (from {c['start'][0]}/{c['start'][1]})" for c in challenges))


if __name__ == "__main__":
    main()
