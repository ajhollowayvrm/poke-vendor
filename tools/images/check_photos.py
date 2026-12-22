"""List the special reverse holo photos that TCGplayer does not have.

Usage: python3 -I tools/images/check_photos.py

Some Poké Ball and Master Ball prints (157 on 2026-12-21, most of them in Black Bolt and White Flare) have a TCGplayer product
but no photo: the image URL gives HTTP 403. This script asks for each pattern photo of the Scarlet & Violet and Mega
Evolution set files, and writes the product IDs with no photo to tools/images/missing_photos.json. tools/export/rip_set.py then
uses the photo of another print of the same card number. Run it after rip_set.py in a price refresh. When the list changes,
run rip_set.py again for the sets that it names.
"""
import glob, json, os, re, subprocess
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
SETS = os.path.join(HERE, "..", "..", "app", "PokeVendor", "Resources", "Sets")
OUT = os.path.join(HERE, "missing_photos.json")
CDN = "https://tcgplayer-cdn.tcgplayer.com/product/%s_in_800x800.jpg"


def status(pid):
    r = subprocess.run(["curl", "-sI", "-m", "15", "-o", os.devnull, "-w", "%{http_code}", CDN % pid], capture_output=True, text=True)
    return pid, r.stdout


def main():
    known = set(json.load(open(OUT))) if os.path.exists(OUT) else set()
    ids = {}
    for path in sorted(glob.glob(os.path.join(SETS, "*.json"))):
        d = json.load(open(path))
        if d["era"] not in ("scarlet-violet", "mega-evolution"):
            continue
        for p in d["prints"]:
            m = re.search(r"/product/(\d+)_", p.get("image") or "")
            if m and p["variant"].startswith("Reverse holo ("):
                ids[m.group(1)] = d["slug"]
    missing = set()
    # The known ones are asked again too: TCGplayer can add a photo later.
    with ThreadPoolExecutor(12) as pool:
        for pid, code in pool.map(status, sorted(set(ids) | known)):
            if code in ("403", "404"):
                missing.add(pid)
    with open(OUT, "w") as f:
        json.dump(sorted(missing), f)
        f.write("\n")
    new = sorted({ids[p] for p in missing - known if p in ids})
    print(f"{len(missing)} photos missing, {len(known - missing)} came back. Run rip_set.py again for: {' '.join(new) or 'no set'}")


if __name__ == "__main__":
    main()
