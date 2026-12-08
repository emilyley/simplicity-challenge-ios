#!/usr/bin/env python3
"""Builds SimplicityChallenge/Resources/tasks.json from the Task Calendar sheet.

1. In the Task Calendar sheet, download the "365 Calendar" tab as CSV and save it
   over content/calendar-365.csv (columns A to S, header row first).
2. Run: python3 tools/build_tasks.py
3. Run: python3 tools/validate_tasks.py

Columns are read by position (A = date ... S = upgrade image), so renaming a
header in the sheet is fine; moving a column is not.

The challenges are the dated runs on the calendar (label "Spring Cleaning · Day N"
and so on). Their colors, blurbs and order live in CHALLENGES below.
"""
import csv
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "content" / "calendar-365.csv"
OUT = ROOT / "SimplicityChallenge" / "Resources" / "tasks.json"
LEAD = "give yourself permission "

# Order here is the order of the year (all run the 1st to 10th: Mar, Jun, Aug, Dec).
CHALLENGES = [
    {"id": "spring", "name": "Spring Cleaning", "blurb": "closets and fresh air",
     "color": "14796B", "tint": "D0E6E3", "ink": "14796B"},
    {"id": "summer", "name": "Summer Prep", "blurb": "beach bags to the fridge",
     "color": "E0D470", "tint": "F6F2D3", "ink": "7A6F16"},
    {"id": "school", "name": "Back to School", "blurb": "get the family ready",
     "color": "022857", "tint": "E6EDF8", "ink": "022857"},
    {"id": "holiday", "name": "Holiday Prep", "blurb": "simplify the season",
     "color": "A33F63", "tint": "FAD8E6", "ink": "A33F63"},
]

# Column positions (A = 0).
MONTH, DAY, LABEL, TASK, MINUTES, PERM, WHY = 1, 2, 3, 4, 5, 7, 8
STEPS = range(9, 15)            # J..O
UP_COPY, UP_NAME, UP_URL, UP_IMG = 15, 16, 17, 18   # P..S


def cell(row, i):
    s = (row[i] if i < len(row) else "").strip()
    return s or None


def task(row):
    perm = cell(row, PERM)
    if perm and perm.lower().startswith(LEAD):
        perm = perm[len(LEAD):]
    t = {
        "mo": int(float(row[MONTH])),
        "d": int(float(row[DAY])),
        "label": cell(row, LABEL) or "Simplicity Challenge",
        "t": cell(row, TASK),
        "m": int(float(cell(row, MINUTES) or 15)),
        "s": [s for s in (cell(row, i) for i in STEPS) if s],
    }
    if perm:
        t["p"] = perm
    if cell(row, WHY):
        t["why"] = cell(row, WHY)
    if cell(row, UP_COPY) and cell(row, UP_URL):
        t["up"] = {"copy": cell(row, UP_COPY), "name": cell(row, UP_NAME),
                   "url": cell(row, UP_URL), "img": cell(row, UP_IMG)}
    return t


def main():
    with open(SRC, newline="", encoding="utf-8") as f:
        rows = [r for r in list(csv.reader(f))[1:] if len(r) > TASK and r[TASK].strip()]
    calendar = sorted((task(r) for r in rows), key=lambda t: (t["mo"], t["d"]))

    challenges = []
    for meta in CHALLENGES:
        pattern = re.compile(re.escape(meta["name"]) + r"\s*·\s*Day\s*(\d+)$")
        days = sorted(((int(m.group(1)), t) for t in calendar
                       if (m := pattern.match(t["label"]))), key=lambda x: x[0])
        if not days:
            continue
        first = days[0][1]
        challenges.append({**meta, "start": [first["mo"], first["d"]],
                           "days": [{k: v for k, v in t.items() if k not in ("mo", "d", "label")}
                                    for _, t in days]})

    data = {"calendar": calendar, "challenges": challenges}
    OUT.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Wrote {OUT.relative_to(ROOT)}: {len(calendar)} days, "
          + ", ".join(f"{c['name']} {len(c['days'])} (from {c['start'][0]}/{c['start'][1]})" for c in challenges))


if __name__ == "__main__":
    main()
