#!/usr/bin/env python3
"""Names the exported screenshots by checklist ID and writes the coverage report.
Usage: report.py <out dir> [id prefixes]"""
import json, os, shutil, sys

here = os.path.dirname(os.path.abspath(__file__))
out = sys.argv[1]
only = [p for p in (sys.argv[2].split(",") if len(sys.argv) > 2 else []) if p]
entries = json.load(open(os.path.join(here, "checklist.json")))
if only:
    entries = [e for e in entries if any(e["id"].startswith(p) for p in only)]
raw = os.path.join(out, "raw")
screens = os.path.join(out, "screens")
os.makedirs(screens, exist_ok=True)
reached, notes = {}, {}
manifest_path = os.path.join(raw, "manifest.json")
manifest = json.load(open(manifest_path)) if os.path.exists(manifest_path) else []
for test in manifest:
    for a in test.get("attachments", []):
        name = a.get("suggestedHumanReadableName") or a.get("exportedFileName", "")
        base = name.rsplit("_", 2)[0] if name.count("_") >= 2 else name
        # The suggested name is "<name>_<n>_<uuid>.<ext>". Cut it back to the name.
        stem = base
        src_file = os.path.join(raw, a["exportedFileName"])
        ext = os.path.splitext(a["exportedFileName"])[1]
        if stem.startswith("NOTREACHED-"):
            if ext == ".txt" or ext == "":
                notes[stem[len("NOTREACHED-"):]] = open(src_file, errors="replace").read().strip()
            else:
                shutil.copy(src_file, os.path.join(screens, stem + ".png"))
        elif os.path.exists(src_file):
            shutil.copy(src_file, os.path.join(screens, stem + ext))
            reached[stem] = stem + ext
rows, ok, problems = [], 0, 0
for e in entries:
    if e.get("skip"):
        rows.append(f"| `{e['id']}` | {e['name']} | NOT reached | not wired: {e['skip']} |")
    elif e["id"] in reached and e["id"] not in notes:
        ok += 1
        rows.append(f"| `{e['id']}` | {e['name']} | reached | `screens/{reached[e['id']]}` |")
    else:
        why = notes.get(e["id"], "no screenshot (the test did not finish, or the app crashed)")
        if why.startswith("walker problem"):
            problems += 1
            rows.append(f"| `{e['id']}` | {e['name']} | walker problem | {why[len('walker problem: '):]} |")
        else:
            rows.append(f"| `{e['id']}` | {e['name']} | NOT reached | {why} |")
counts = json.load(open(os.path.join(here, "counts.json")))
table = ["| Kind | Call sites in the code (grep) | Checklist entries |", "| --- | --- | --- |"]
table += [f"| {k} | {counts['grep'][k]} | {counts['checklist'][k]} |" for k in counts["grep"]]
text = ["# UI walk coverage", "", f"Reached {ok} of {len(entries)} entries. A shot counts as reached only when its expected element was on screen.",
        f"Walker problems: {problems}. Not reached: {len(entries) - ok - problems}.", "", "## Call sites and entries", ""] + table + [
        "", "Route cases with no entry: " + (", ".join(counts["route_cases_without_entry"]) or "none"), "", "## Entries", "",
        "| ID | Screen | Result | Screenshot or reason |", "| --- | --- | --- | --- |"] + rows
open(os.path.join(out, "coverage.md"), "w").write("\n".join(text) + "\n")
print(f"Reached {ok} of {len(entries)}; walker problems {problems}; not reached {len(entries) - ok - problems}")
