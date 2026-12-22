"""Get the PSA, BGS, and CGC population counts of each card of our sets from GemRate (docs/77-gem-rates-plan.md).

Usage: python3 tools/ppt/gemrate_pop.py [--refetch]

- Reads the GemRate set index (one page), and finds the page of each set in set-index.json.
- Fetches one page for each set, with a delay. One page holds every card of the set.
- Saves the counts only, to tools/ppt/cache/gemrate/<slug>.json (not in git). A saved set is not fetched again.
- Stops when the site refuses a request. It does not try to pass a bot challenge. Run it again later to continue.
A 1st Edition set and its Unlimited set share one page, so they share the file of the Unlimited set.
"""
import html, json, os, re, subprocess, sys, time, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
OUT = os.path.join(HERE, "cache", "gemrate")
SET_INDEX = os.path.join(ROOT, "app", "PokeVendor", "Resources", "set-index.json")
URL = "https://www.gemrate.com/universal-pop-report"
DELAY = 5
KEEP = ("name", "card_number", "card_set", "parallel", "card_details")
GRADES = re.compile(r"^(psa|bgs|cgc)_(\d+[a-z]*)$")
SERIES = ("diamond and pearl", "heartgold and soulsilver", "black and white", "sun and moon", "sword and shield",
          "scarlet and violet", "mega evolution", "platinum", "ex", "xy")
# Names that the rules below do not find.
NAMES = {"151": "scarlet and violet 151 mew", "paldea-evolved": "scarlet and violet paldean evolved"}
# Pages that belong to a set in addition to its own page.
EXTRA = {"celebrations": ["sword and shield celebrations classic collection"]}


def plain(t):
    t = html.unescape(t).lower().replace("&", " and ").replace("é", "e").replace("'", "").replace("’", "")
    return re.sub(r"[^a-z0-9]+", " ", t).strip()


def get(url):
    r = subprocess.run(["curl", "-sL", "--compressed", "-m", "90", "-A", "Mozilla/5.0", "-w", "\n%{http_code}", url],
                       capture_output=True, text=True, errors="replace")
    body, _, code = r.stdout.rpartition("\n")
    if code != "200" or "Just a moment..." in body[:3000]:
        sys.exit(f"STOPPED: the site refused a request: {code} {url}")
    return body


def index():
    """{plain name without the year: link} of the English Pokemon sets."""
    links = set(re.findall(r'"set_link": "([^"]+)"', get(URL)))
    out = {}
    for link in links:
        name = urllib.parse.unquote(link.split("/")[-1])[41:].removesuffix("-TCG")
        m = re.match(r"\d{4} Pok.mon (.+)", name)
        if m and not m[1].startswith("Japanese"):
            out[plain(m[1])] = link
    return out


def find(slug, name, links):
    n = plain(name)
    n = n.removeprefix("ex ")
    options = [NAMES.get(slug), n, n + " base"] + [f"{s} {n}" for s in SERIES] + [f"pokemon {n}"]
    return next((links[o] for o in options if o in links), None)


def cards(page):
    m = re.search(r"rowData = JSON\.parse\('((?:[^'\\]|\\.)*)'\)", page)
    if not m:
        return None
    # A JavaScript string: only \\ , \' and \uXXXX need care, and JSON reads the rest.
    text = re.sub(r"\\(u[0-9a-fA-F]{4}|x[0-9a-fA-F]{2}|.)",
                  lambda e: chr(int(e[1][1:], 16)) if e[1][0] in "ux" and len(e[1]) > 1 else
                  {"n": "\n", "t": "\t", "r": "\r"}.get(e[1], e[1]), m[1])
    out = []
    for r in json.loads(text):
        row = {k: r.get(k) for k in KEEP}
        for k, v in r.items():
            if GRADES.match(k) and v not in (None, "", "0", 0):
                row[k] = int(float(v))
        out.append(row)
    return out


def main():
    refetch = "--refetch" in sys.argv
    os.makedirs(OUT, exist_ok=True)
    links = index()
    missing = []
    for s in json.load(open(SET_INDEX)):
        slug = s["slug"]
        path = os.path.join(OUT, slug + ".json")
        if slug.endswith("-1st-edition") or (os.path.exists(path) and not refetch):
            continue
        link = find(slug, s["name"], links)
        if not link:
            missing.append(slug)
            continue
        rows = []
        for url in [link] + [links[x] for x in EXTRA.get(slug, []) if x in links]:
            time.sleep(DELAY)
            got = cards(get(url))
            if got is None:
                sys.exit(f"STOPPED: no card data on {url}")
            rows += got
        json.dump({"url": link, "asOf": time.strftime("%Y-%m-%d"), "cards": rows}, open(path, "w"), ensure_ascii=False)
        print(slug, len(rows), "cards", sum(r.get("psa_10", 0) for r in rows), "PSA 10", flush=True)
    print("NO PAGE:", " ".join(missing))


if __name__ == "__main__":
    main()
