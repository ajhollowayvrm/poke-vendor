"""Add the error prints of tools/export/errors.json to the set files (docs/proposals/realism.md, section 10).

Run it after rip_set.py, catalog.py, and fill_graded.py, because the error ladders come from the filled ladders of
the normal prints. The script is idempotent: it rebuilds the "errors" list of each set file in full, and it sets
"errorName" on a normal print that is itself the error. It never changes an existing print in any other way, so a
saved print reference (set, number, name, variant) loads the same print as before.

An error print takes its prices from its normal print in the game:
- raw price = normal raw price x observedPremium
- graded price = normal graded price x gradedPremium of that grade, or x observedPremium when the grade has no premium
- each ladder (PSA, CGC, BGS) rises with the grade, and a 10 stays above its 9 (memory feedback_real_prices_win)
An entry with relabelNormal (Blaine's Charizard and Fossil Zapdos) adds no print: the normal print is the error.

Use: python3 -I tools/export/add_errors.py
"""
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SETS = os.path.join(ROOT, "app", "PokeVendor", "Resources", "Sets")
ERRORS = os.path.join(ROOT, "tools", "export", "errors.json")
KEY = re.compile(r"^(psa|cgc|bgs)(\d+)(?:_(\d))?$")


def grade_of(key):
    m = KEY.match(key)
    return (m.group(1), int(m.group(2)) + (0.5 if m.group(3) else 0)) if m else None


def compact(text):
    def one(m):
        return m.group(1) + json.dumps(json.loads(m.group(2)), separators=(",", ":"))
    return re.sub(r'("graded(?:Real)?": )(\{[^{}]*\}|\[[^\[\]]*\])', one, text, flags=re.S)


def error_name(variant):
    m = re.search(r"\(([^()]*)\)\s*$", variant)
    return m.group(1) if m else variant


def error_ladder(normal, entry):
    """Return (graded, keys that the premium moved, so they are not real)."""
    premiums = entry.get("gradedPremium") or {}
    base = entry["observedPremium"]
    out = {}
    for key, value in normal["graded"].items():
        out[key] = None if value is None else round(value * premiums.get(key, base), 2)
    moved = set()
    for company in ("psa", "cgc", "bgs"):
        ladder = sorted((grade_of(k)[1], k) for k in out if grade_of(k) and grade_of(k)[0] == company and out[k] is not None)
        for i in range(1, len(ladder)):
            before, key = out[ladder[i - 1][1]], ladder[i][1]
            if out[key] < before:
                out[key] = before
                moved.add(key)
        ten, nine = f"{company}10", f"{company}9"
        if out.get(ten) is not None and out.get(nine) is not None and out[ten] <= out[nine]:
            ratio = normal["graded"][ten] / normal["graded"][nine] if normal["graded"].get(ten) and normal["graded"].get(nine) else 1.05
            out[ten] = round(max(out[nine] * max(ratio, 1.01), out[nine] + 0.01), 2)
            moved.add(ten)
    return out, moved


def main():
    entries = json.load(open(ERRORS))
    by_set = {}
    for e in entries:
        by_set.setdefault(e["set"], []).append(e)
    added = 0
    for slug, items in sorted(by_set.items()):
        path = os.path.join(SETS, slug + ".json")
        data = json.load(open(path))
        prints = {(p["num"], p["name"], p["variant"]): p for p in data["prints"]}
        for p in data["prints"]:
            p.pop("errorName", None)
        errors = []
        for e in items:
            normal = prints.get((e["num"], e["name"], e["normalVariant"]))
            if normal is None:
                raise SystemExit(f"{slug}: no normal print {e['num']} {e['name']} {e['normalVariant']}")
            if e.get("relabelNormal"):
                normal["errorName"] = error_name(e["variant"])
                continue
            error = {"num": normal["num"], "name": normal["name"], "rarity": normal["rarity"], "variant": e["variant"],
                     "market": None, "graded": {}, "image": normal.get("image"),
                     "errorOf": normal["variant"], "errorName": error_name(e["variant"]), "pullShare": e["pullShare"]}
            if e.get("replaces"):
                r = e["replaces"]
                error["replaces"] = "|".join([r["num"], r["name"], r["variant"]])
            if normal.get("market") is not None:
                error["market"] = round(normal["market"] * e["observedPremium"], 2)
            elif not any(v is not None for v in normal["graded"].values()):
                continue
            graded, moved = error_ladder(normal, e)
            error["graded"] = graded
            real = normal.get("gradedReal")
            keys = [k for k in (e.get("gradedPremium") or {}) if graded.get(k) is not None and (real is None or k in real)]
            error["gradedReal"] = [] if e["estimated"] else [k for k in keys if k not in moved]
            if e["estimated"] or normal.get("marketEstimated"):
                error["marketEstimated"] = True
            errors.append(error)
            added += 1
        if errors:
            data["errors"] = errors
        else:
            data.pop("errors", None)
        with open(path, "w") as f:
            f.write(compact(json.dumps(data, ensure_ascii=False, indent=1)))
    print(f"error prints in the set files: {added}")


if __name__ == "__main__":
    main()
