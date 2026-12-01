#!/usr/bin/env python3
"""Checks SimplicityChallenge/Resources/tasks.json before you rebuild the app.

Usage: python3 tools/validate_tasks.py [path/to/tasks.json]
"""
import json
import sys
from pathlib import Path

DEFAULT = Path(__file__).resolve().parent.parent / "SimplicityChallenge" / "Resources" / "tasks.json"
# Days in each season (winter gains a day in leap years; the app repeats day 1 then).
LENGTHS = {"winter": 90, "spring": 92, "summer": 92, "fall": 91}


def main() -> int:
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT
    data = json.loads(path.read_text(encoding="utf-8"))
    problems, warnings = [], []

    for season, need in LENGTHS.items():
        tasks = data.get(season)
        if not isinstance(tasks, list):
            problems.append(f"{season}: missing")
            continue
        if len(tasks) < need:
            problems.append(f"{season}: {len(tasks)} tasks, needs {need} (one per day)")
        elif len(tasks) > need:
            warnings.append(f"{season}: {len(tasks)} tasks, only the first {need} are used")
        for i, t in enumerate(tasks, 1):
            where = f"{season} day {i}"
            if not str(t.get("t") or "").strip():
                problems.append(f"{where}: no title")
            minutes = t.get("m")
            if not isinstance(minutes, int) or not 1 <= minutes <= 15:
                problems.append(f"{where}: minutes should be 1 to 15 (is {minutes!r})")
            steps = [s for s in (t.get("s") or []) if s and str(s).strip()]
            if not steps:
                problems.append(f"{where}: no steps")
            if not (t.get("p") or "").strip():
                warnings.append(f"{where}: no 'Give yourself permission' line")
            if "™" in json.dumps(t, ensure_ascii=False):
                warnings.append(f"{where}: uses ™, should be ®")

    for w in warnings:
        print("note:", w)
    for p in problems:
        print("PROBLEM:", p)
    total = sum(len(data.get(s) or []) for s in LENGTHS)
    print(f"\n{total} tasks checked. {len(problems)} problems, {len(warnings)} notes.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
