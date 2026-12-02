#!/usr/bin/env python3
"""Builds SimplicityChallenge/Resources/tasks.json from the Task Calendar sheet.

1. In the Task Calendar sheet, download the "Everyday Tasks" and "Challenges"
   tabs as CSV, and save them over content/everyday-tasks.csv and content/challenges.csv.
2. Run: python3 tools/build_tasks.py
3. Run: python3 tools/validate_tasks.py

Challenge colors and blurbs live in CHALLENGES below.
"""
import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "SimplicityChallenge" / "Resources" / "tasks.json"
LEAD = "give yourself permission "

# Order here is the order on the Challenges tab in the app.
CHALLENGES = [
    {"id": "holiday", "name": "Holiday Prep", "blurb": "simplify the season",
     "color": "A33F63", "tint": "FAD8E6", "ink": "A33F63"},
    {"id": "spring", "name": "Spring Cleaning", "blurb": "closets and fresh air",
     "color": "14796B", "tint": "D0E6E3", "ink": "14796B"},
    {"id": "summer", "name": "Summer Prep", "blurb": "beach bags to the fridge",
     "color": "E0D470", "tint": "F6F2D3", "ink": "7A6F16"},
    {"id": "school", "name": "Back to School", "blurb": "get the family ready",
     "color": "022857", "tint": "E6EDF8", "ink": "022857"},
]


def clean(s):
    s = (s or "").strip()
    return s or None


def task(row):
    perm = clean(row.get("Give yourself permission"))
    if perm and perm.lower().startswith(LEAD):
        perm = perm[len(LEAD):]
    steps = [clean(row.get(f"Step {i}")) for i in range(1, 7)]
    t = {
        "t": clean(row["Task"]),
        "m": int(float(row.get("Minutes") or 15)),
        "s": [s for s in steps if s],
    }
    if perm:
        t["p"] = perm
    if clean(row.get("Why it helps")):
        t["why"] = clean(row["Why it helps"])
    if clean(row.get("Optional upgrade")) and clean(row.get("Upgrade URL")):
        t["up"] = {
            "copy": clean(row["Optional upgrade"]),
            "name": clean(row.get("Upgrade product")),
            "url": clean(row["Upgrade URL"]),
            "img": clean(row.get("Upgrade image")),
        }
    if clean(row.get("Area")):
        t["area"] = clean(row["Area"])
    return t


def read(name):
    with open(ROOT / "content" / name, newline="", encoding="utf-8") as f:
        return [r for r in csv.DictReader(f) if clean(r.get("Task"))]


def main():
    everyday = sorted(read("everyday-tasks.csv"), key=lambda r: float(r["#"]))
    days = {}
    for r in read("challenges.csv"):
        days.setdefault(r["Challenge"].strip(), []).append(r)
    challenges = []
    for meta in CHALLENGES:
        rows = sorted(days.get(meta["name"], []), key=lambda r: float(r["Day"]))
        challenges.append({**meta, "days": [task(r) for r in rows]})
    data = {"everyday": [task(r) for r in everyday], "challenges": challenges}
    OUT.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Wrote {OUT.relative_to(ROOT)}: {len(data['everyday'])} everyday tasks, "
          + ", ".join(f"{c['name']} {len(c['days'])}" for c in challenges))


if __name__ == "__main__":
    main()
