"""Builds the feature dependency graph (docs/82-feature-dependency-graph.{json,md,html}).

Input:
- docs/80-feature-list.md: the features.
- tools/depgraph/features.json: the direct files of each feature. A person or an agent keeps it by hand.
- The code: every .swift and .metal file in app/PokeVendor, and the .py pipeline files in tools/.

The dependencies between files come from the code. This is a text analysis, not a compiler. The rules are:

1. Comments and string literals are removed first. The code inside a string interpolation stays.
2. A type name is a reference when exactly one file declares it. A nested type needs its outer name, or the use must
   be inside the outer type.
3. A member (func, var, let, case) of a type or of an extension is a reference when:
   a. the receiver is a type name (`Balance.rent`), or a name with a known type (`store: GameStore`, `store.data.day`);
   b. or the use has no receiver and is inside the type or an extension of it, and no local name hides it;
   c. or the receiver is unknown, exactly one file declares the member name, and the name is not in STOP.
4. When the receiver is unknown and more than one file declares the name, or the name is in STOP, there is no edge.
   The counts of these cases are in the JSON ("unresolved").
5. private and fileprivate names never make an edge.

Run: python3 -I tools/depgraph/build.py
"""
import ast
import collections
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HERE = os.path.join(ROOT, "tools", "depgraph")
APP = "app/PokeVendor"
LIST = "docs/80-feature-list.md"
OUT = "docs/82-feature-dependency-graph"
SHADER_FILE = APP + "/Rip/Effects.metal"

# Names that are too generic to identify a file when the receiver is unknown (standard library and SwiftUI names).
STOP = set("""
accent all amount any append background badge body bold border bottom button cancel card cards capsule center chance
chart circle clear close color contains content count current custom date day days default description detail disabled
dismiss done empty enabled end error false fill filter first font footer forEach format frame from full gap header hidden
high icon id image index info insert isEmpty item items key keys kind label last leading left level limit line list load
low main make map max message min mode model month more name new next none note number offset on opacity open option
overlay padding parent path percent picker play price progress range rank rate rating ready reason reduce remove replace
reset result right role row rows save score section select set sheet show shown side size skip sort source spacing start
state status step stop store style subtitle summary symbol tab tag tags target text time title toggle top total tracking
trailing transition true type update value values view visible week weight width year zoom
angle bounce bounds build caption data decode encode frame give help ignore jump large linear move passed pinned plain
prepare primary regular resolved response rotation round scale secondary shadow shipped smooth sorted success system
test tint trend watch
""".split())

# Python data dependencies: (reader, writer, text that the reader must contain). The build stops if the text is gone.
DATA_EDGES = [
    ("pokedex/build_dex.py", "export/catalog.py", "catalog.json"),
    ("pokedex/build_dex.py", "export/rip_set.py", '"Sets"'),
    ("export/cases.py", "export/catalog.py", "catalog.json"),
    ("export/cases.py", "ppt/sealed_contents.py", "sealed_contents.json"),
    ("export/cases.py", "cardlist/download.py", "TCGCSV"),
    ("export/catalog.py", "export/rip_set.py", "APP_SETS"),
    ("export/catalog.py", "ppt/sealed_contents.py", "sealed_contents.json"),
    ("export/catalog.py", "ppt/pull_sealed.py", "SEALED"),
    ("export/catalog.py", "ppt/pricecharting_sealed.py", "sealed_pricecharting.json"),
    ("export/catalog.py", "ppt/pricecharting_sales.py", "sealed_sales.json"),
    ("export/catalog.py", "cardlist/download.py", "TCGCSV"),
    ("export/rip_set.py", "images/destamp.py", "destamp.json"),
    ("export/rip_set.py", "images/check_photos.py", "missing_photos.json"),
    ("export/rip_set.py", "ppt/pull_sealed.py", "SEALED"),
    ("export/rip_set.py", "cardlist/download.py", "tcgcsv"),
    ("export/fill_graded.py", "export/catalog.py", "catalog.json"),
    ("export/fill_graded.py", "export/rip_set.py", "SETS"),
    ("export/add_errors.py", "export/rip_set.py", "SETS"),
    ("export/gem_rates.py", "export/rip_set.py", "SETS"),
    ("export/gem_rates.py", "ppt/gemrate_pop.py", "gemrate"),
    ("export/set_index.py", "export/rip_set.py", "SETS"),
    ("export/add_full_art.py", "export/catalog.py", "catalog.json"),
    ("export/add_extra_promos.py", "export/catalog.py", "catalog.json"),
    ("export/finish_catalog.py", "export/catalog.py", "catalog.json"),
    ("export/finish_catalog.py", "cardlist/download.py", "tcgcsv"),
    ("images/destamp.py", "export/rip_set.py", "SETS_DIR"),
    ("images/check_photos.py", "export/rip_set.py", "SETS"),
    ("ppt/gemrate_pop.py", "export/set_index.py", "set-index.json"),
    ("ppt/pricecharting_sealed.py", "export/set_index.py", "set-index.json"),
    ("ppt/pricecharting_sealed.py", "ppt/sealed_contents.py", "sealed_contents.json"),
    ("ppt/pricecharting_sales.py", "export/set_index.py", "set-index.json"),
    ("ppt/pricecharting_sales.py", "ppt/sealed_contents.py", "sealed_contents.json"),
    ("ppt/audit_guesses.py", "export/catalog.py", "catalog.json"),
    ("ppt/audit_guesses.py", "ppt/sealed_contents.py", "sealed_contents.json"),
    ("ppt/pull.py", "cardlist/download.py", "tcgcsv"),
    ("ppt/pull_sealed.py", "cardlist/download.py", "TCGCSV_CACHE"),
    ("ppt/join.py", "ppt/pull.py", "CACHE"),
    ("ppt/sealed_catalog.py", "ppt/pull_sealed.py", "SEALED"),
    ("ppt/sealed_catalog.py", "cardlist/download.py", "TCGCSV"),
    ("cardlist/from_tcgcsv.py", "cardlist/download.py", "tcgcsv"),
    ("cardlist/cardlist.py", "cardlist/download.py", "TCGCSV_DIR"),
    ("cardlist/cardlist.py", "cardlist/from_tcgcsv.py", "tcgdex"),
]
# Swift loaders of the resource files: (Swift file, resource name in the code, producer scripts).
RESOURCES = [
    ("Model/SetData.swift", None, ["export/rip_set.py", "export/fill_graded.py", "export/add_errors.py", "export/gem_rates.py"]),
    ("Model/Inventory.swift", '"set-index"', ["export/set_index.py"]),
    ("Model/Inventory.swift", '"catalog"', ["export/catalog.py", "export/add_extra_promos.py", "export/add_full_art.py",
                                            "export/fill_graded.py", "export/finish_catalog.py"]),
    ("Model/Inventory.swift", '"cases"', ["export/cases.py"]),
    ("Model/Pokedex.swift", '"pokedex"', ["pokedex/build_dex.py"]),
    ("Support/Support.swift", '"destamp"', ["images/destamp.py"]),
]

IDENT = re.compile(r"`?[A-Za-z_]\w*`?|\$\d+|\d[\w.]*|\n|->|\?\.|\S")


def die(message):
    sys.exit("depgraph: " + message)


def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as f:
        return f.read()


def strip_swift(src):
    """Removes comments and string literals. Keeps the code of interpolations and all newlines."""
    out, i, n = [], 0, len(src)

    def string(i, hashes, multi):
        quote = ('"""' if multi else '"') + "#" * hashes
        escape = "\\" + "#" * hashes
        while i < n:
            if src.startswith(escape + "(", i):
                out.append(" ")
                i = code(i + len(escape) + 1, True)
                out.append(" ")
            elif src.startswith(escape, i):
                i += len(escape) + 1
            elif src.startswith(quote, i):
                return i + len(quote)
            else:
                if src[i] == "\n":
                    out.append("\n")
                i += 1
        return i

    def code(i, inside_interpolation):
        depth = 0
        while i < n:
            c = src[i]
            if src.startswith("//", i):
                j = src.find("\n", i)
                i = n if j < 0 else j
                continue
            if src.startswith("/*", i):
                level, i = 1, i + 2
                while i < n and level:
                    if src.startswith("/*", i):
                        level, i = level + 1, i + 2
                    elif src.startswith("*/", i):
                        level, i = level - 1, i + 2
                    else:
                        if src[i] == "\n":
                            out.append("\n")
                        i += 1
                continue
            m = re.compile(r'(#*)("""|")').match(src, i)
            if m:
                out.append(' "" ')
                i = string(m.end(), len(m.group(1)), m.group(2) == '"""')
                continue
            if inside_interpolation:
                if c == "(":
                    depth += 1
                elif c == ")":
                    if depth == 0:
                        return i + 1
                    depth -= 1
            out.append(c)
            i += 1
        return i

    code(0, False)
    return "".join(out).replace('""', " STR ")


def is_name(token):
    return bool(token) and (token[0].isalpha() or token[0] in "_`")


TYPE_KEYWORDS = {"struct", "class", "enum", "protocol", "actor", "extension"}


class SwiftFile:
    """The declarations and the identifier uses of one file."""

    def __init__(self, path, src):
        self.path = path
        self.tokens = IDENT.findall(strip_swift(src))
        self.types = []      # (name, outer or None, private)
        self.members = []    # (owner or None, name, private, declared type or None)
        self.locals = collections.defaultdict(set)  # member number -> names
        self.var_types = collections.defaultdict(set)
        self.decl_positions = set()
        self.scope = {}      # token position -> (tuple of enclosing type names, member number)
        self.parse()

    def declared_type(self, i):
        """The type that follows `name` at position i: `: Type`, or `= Type(`. Containers give None."""
        t = self.tokens
        if i + 2 < len(t) and t[i + 1] == ":":
            j = i + 2
            while t[j] in ("inout", "some", "any", "@", "escaping"):
                j += 1
            if not (is_name(t[j]) and t[j][0].isupper()):
                return None
            name = t[j]
            while j + 2 < len(t) and t[j + 1] == "." and is_name(t[j + 2]):
                j += 2
                name = t[j]
            return None if t[j + 1] == "<" else name
        if i + 3 < len(t) and t[i + 1] == "=" and is_name(t[i + 2]) and t[i + 2][0].isupper() and t[i + 3] == "(":
            return t[i + 2]
        return None

    def parse(self):
        t = self.tokens
        stack = []  # ("type", name, private) or ("body", None, False)
        pending = None
        member = 0
        parens = 0
        line_start = 0
        for i, tok in enumerate(t):
            types = tuple(f[1] for f in stack if f[0] == "type")
            at_decl_level = all(f[0] == "type" for f in stack) and parens == 0
            self.scope[i] = (types, member)
            if tok == "\n":
                line_start = i + 1
                continue
            if tok in "([":
                parens += 1
            elif tok in ")]":
                parens = max(0, parens - 1)
            elif tok == "{":
                if pending and parens == 0:
                    stack.append(("type",) + pending)
                    pending = None
                else:
                    stack.append(("body", None, False))
            elif tok == "}":
                if stack:
                    stack.pop()
            before = t[line_start:i]
            private = any(w in ("private", "fileprivate") and (k + 1 >= len(before) or before[k + 1] != "(")
                          for k, w in enumerate(before)) or any(f[2] for f in stack)
            nxt = t[i + 1] if i + 1 < len(t) else ""
            if tok in TYPE_KEYWORDS and is_name(nxt) and nxt not in ("func", "var", "let"):
                name, j = nxt, i + 1
                while j + 2 < len(t) and t[j + 1] == "." and is_name(t[j + 2]):
                    j += 2
                    name = t[j]
                pending = (name, private)
                if tok == "extension":
                    self.decl_positions.update(())  # an extension is a use of its type
                else:
                    self.types.append((name, types[-1] if types else None, private))
                    self.decl_positions.add(i + 1)
            elif tok == "typealias" and is_name(nxt) and at_decl_level:
                self.types.append((nxt, types[-1] if types else None, private))
                self.decl_positions.add(i + 1)
            elif tok in ("func", "var", "let") and is_name(nxt):
                self.decl_positions.add(i + 1)
                if at_decl_level and not pending:
                    member += 1
                    self.scope[i] = self.scope[i + 1] = (types, member)
                    kind = self.declared_type(i + 1) if tok != "func" else self.return_type(i + 1)
                    self.members.append((types[-1] if types else None, nxt.strip("`"), private, kind))
                else:
                    self.locals[member].add(nxt)
                declared = self.declared_type(i + 1) if tok != "func" else None
                if declared:
                    self.var_types[nxt].add(declared)
            elif tok == "case" and stack and stack[-1][0] == "type" and parens == 0:
                self.enum_case(i, types, private)
            elif is_name(tok) and nxt == ":" and (i == 0 or t[i - 1] in ("(", ",", "_", "\n") or is_name(t[i - 1])):
                # A parameter or an argument label. `name: Type` gives the name a type.
                declared = self.declared_type(i)
                if declared:
                    self.var_types[tok].add(declared)
                    if i and t[i - 1] in ("(", ",", "_") or (i and is_name(t[i - 1])):
                        self.locals[member + (1 if at_decl_level else 0)].add(tok)
                self.decl_positions.add(i)
            elif tok == "in" and i:  # closure parameters: `{ a, b in` or `for a in`
                j = i - 1
                while j >= 0 and (is_name(t[j]) or t[j] in ",()"):
                    if is_name(t[j]):
                        self.locals[member].add(t[j])
                    j -= 1
        # @Environment(Type.self) private var name
        flat = " ".join(x for x in t if x != "\n")
        for typ, name in re.findall(r"@ Environment \( (\w+) \. self \) (?:\w+ )*?var (\w+)", flat):
            self.var_types[name].add(typ)

    def return_type(self, i):
        t, depth, j = self.tokens, 0, i + 1
        while j < len(t) and t[j] not in ("{", "\n"):
            depth += {"(": 1, ")": -1}.get(t[j], 0)
            if t[j] == "->" and depth == 0 and is_name(t[j + 1]) and t[j + 2] in ("{", "?", "\n"):
                return t[j + 1]
            j += 1
        return None

    def enum_case(self, i, types, private):
        t, j = self.tokens, i + 1
        while j < len(t) and is_name(t[j]):
            self.members.append((types[-1], t[j].strip("`"), private, types[-1]))
            self.decl_positions.add(j)
            j += 1
            depth = 0
            while j < len(t) and (depth or t[j] not in (",", "\n", "}", ";")):
                depth += {"(": 1, "[": 1, ")": -1, "]": -1}.get(t[j], 0)
                j += 1
            if j >= len(t) or t[j] != ",":
                return
            j += 1
            while j < len(t) and t[j] == "\n":
                j += 1


def swift_edges(files):
    """Returns {(from, to): set of symbols} and the counts of unresolved uses."""
    type_decls = collections.defaultdict(list)   # name -> [(file, outer)]
    members = collections.defaultdict(set)       # (owner, name) -> files
    by_name = collections.defaultdict(set)       # name -> files
    owners = collections.defaultdict(set)        # name -> owners
    member_type = {}                             # (owner, name) -> type name
    for f in files:
        for name, outer, private in f.types:
            if not private:
                type_decls[name].append((f.path, outer))
        for owner, name, private, kind in f.members:
            if private:
                continue
            members[(owner, name)].add(f.path)
            by_name[name].add(f.path)
            owners[name].add(owner)
            if kind:
                member_type[(owner, name)] = kind

    edges = collections.defaultdict(set)
    unresolved = collections.Counter()
    for f in files:
        t = f.tokens
        own_types = {name for name, _, _ in f.types}

        def add(targets, symbol):
            if f.path in targets:
                return
            if len(targets) == 1:
                edges[(f.path, next(iter(targets)))].add(symbol)
            elif targets:
                unresolved[symbol] += 1

        def type_target(name, scope_types, qualifier):
            """The file that declares this type, or None. Also tells if the name is a repo type."""
            found = [(p, o) for p, o in type_decls.get(name, [])
                     if o is None or o == qualifier or o in scope_types]
            if qualifier:
                found = [(p, o) for p, o in found if o == qualifier] or []
            return {p for p, _ in found}

        for i, tok in enumerate(t):
            if not is_name(tok) or tok == "STR":
                continue
            name = tok.strip("`")
            prev = t[i - 1] if i else ""
            nxt = t[i + 1] if i + 1 < len(t) else ""
            types, member = f.scope[i]
            if tok == "ShaderLibrary" and nxt == ".":
                edges[(f.path, SHADER_FILE)].add("ShaderLibrary." + t[i + 2])
            if i in f.decl_positions:
                continue
            dotted = prev in (".", "?.")
            if not dotted:
                if name in type_decls and name not in own_types:
                    targets = type_target(name, types, None)
                    if targets:
                        add(targets, name)
                        continue
                if name in type_decls or name in ("self", "Self"):
                    continue
                # A bare member name inside the type or one of its extensions.
                if name in f.locals[member]:
                    continue
                for owner in reversed(types):
                    if (owner, name) in members:
                        add(members[(owner, name)], f"{owner}.{name}")
                        break
                else:
                    if (None, name) in members and name not in STOP:
                        add(members[(None, name)], name)
                continue

            # A dotted use. Find the receiver chain: a.b?.c
            chain, j = [], i - 1
            while j >= 1 and t[j] in (".", "?.", "\n"):
                if t[j] == "\n":
                    j -= 1
                    continue
                k = j - 1
                while k >= 0 and t[k] in ("?", "!", "\n"):
                    k -= 1
                if k >= 0 and is_name(t[k]):
                    chain.insert(0, t[k].strip("`"))
                    j = k - 1
                else:
                    chain = None  # a call, a subscript, or an implicit member
                    break
            receivers = set()
            if chain:
                head = chain[0]
                if head in ("self", "Self"):
                    receivers = set(types[-1:])
                elif head in type_decls:
                    receivers = {head}
                elif head in f.var_types:
                    receivers = set(f.var_types[head])
                else:
                    for owner in types:
                        if (owner, head) in member_type:
                            receivers = {member_type[(owner, head)]}
                for step in chain[1:]:
                    following = set()
                    for r in receivers:
                        if (r, step) in member_type:
                            following.add(member_type[(r, step)])
                        elif step in type_decls:
                            following.add(step)
                    receivers = following
            # A nested type: Outer.Inner
            if name in type_decls and chain:
                targets = type_target(name, types, chain[-1])
                if targets:
                    add(targets, f"{chain[-1]}.{name}")
                    continue
            hit = False
            for r in receivers:
                if (r, name) in members:
                    add(members[(r, name)], f"{r}.{name}")
                    hit = True
            if hit or not by_name.get(name):
                continue
            if receivers and all(r in type_decls for r in receivers):
                continue  # a known repo type without this member: a standard or synthesized member
            if len(by_name[name]) == 1 and len(owners[name]) <= 2 and name not in STOP and len(name) > 3:
                add(by_name[name], name)
            elif f.path not in by_name[name]:
                unresolved[name] += 1
    return edges, unresolved


def python_edges(paths):
    edges = collections.defaultdict(set)
    modules = {os.path.basename(p)[:-3]: p for p in paths}
    if len(modules) != len(paths):
        die("two Python files have the same name")
    for p in paths:
        for node in ast.walk(ast.parse(read(p))):
            names = []
            if isinstance(node, ast.Import):
                names = [(a.name, "import " + a.name) for a in node.names]
            elif isinstance(node, ast.ImportFrom) and node.module:
                names = [(node.module, "from " + node.module)]
            for module, symbol in names:
                if module in modules and modules[module] != p:
                    edges[(p, modules[module], "import")].add(symbol)
    for reader, writer, text in DATA_EDGES:
        reader, writer = "tools/" + reader, "tools/" + writer
        if reader not in paths or writer not in paths:
            die(f"DATA_EDGES names a missing file: {reader} or {writer}")
        if text not in read(reader):
            die(f"DATA_EDGES is out of date: {reader} no longer contains {text}")
        edges[(reader, writer, "data")].add(text.strip('"'))
    return edges


def parse_features(codes):
    features, area, number = [], None, collections.Counter()
    for line in read(LIST).splitlines():
        if line.startswith("## "):
            area = line[3:].strip()
            if area not in codes:
                die(f"area with no code in features.json: {area}")
        elif line.startswith("- "):
            number[area] += 1
            features.append({"id": f"{codes[area]}-{number[area]:02d}", "area": area, "text": line[2:].strip()})
    return features


def closure(start, out):
    seen, todo = set(), list(start)
    while todo:
        x = todo.pop()
        if x not in seen:
            seen.add(x)
            todo.extend(out.get(x, ()))
    return seen


def build():
    swift = sorted(os.path.relpath(p, ROOT) for p in glob.glob(os.path.join(ROOT, APP, "**", "*.swift"), recursive=True))
    metal = sorted(os.path.relpath(p, ROOT) for p in glob.glob(os.path.join(ROOT, APP, "**", "*.metal"), recursive=True))
    python = sorted(os.path.relpath(p, ROOT) for p in glob.glob(os.path.join(ROOT, "tools", "**", "*.py"), recursive=True)
                    if not os.path.relpath(p, ROOT).startswith("tools/depgraph"))
    paths = swift + metal + python

    mapping = json.loads(read("tools/depgraph/features.json"))
    features = parse_features(mapping["areas"])
    entries = {e["id"]: e for e in mapping["features"]}
    errors = []
    for x in features:
        e = entries.pop(x["id"], None)
        if not e or not e.get("files"):
            errors.append(f"{x['id']} has no file: {x['text']}")
            continue
        if e["text"] != x["text"]:
            errors.append(f"{x['id']} text does not agree with the list: {x['text']!r} / {e['text']!r}")
        x["files"] = list(dict.fromkeys(e["files"]))
        errors += [f"{x['id']} maps a path that does not exist: {p}" for p in x["files"] if p not in paths]
    errors += [f"features.json has an entry with no feature: {i}" for i in entries]
    shared = mapping["shared"]
    errors += [f"shared maps a path that does not exist: {p}" for p in shared if p not in paths]
    used = {p for x in features for p in x.get("files", [])}
    errors += [f"code file with no feature and no shared label: {p}" for p in paths if p not in used and p not in shared]
    if errors:
        die("\n  " + "\n  ".join(errors))

    parsed = [SwiftFile(p, read(p)) for p in swift]
    symbol_edges, unresolved = swift_edges(parsed)
    edges = {}
    for (a, b), symbols in symbol_edges.items():
        edges[(a, b, "shader" if b.endswith(".metal") else "symbol")] = symbols
    edges.update(python_edges(python))
    for loader, literal, producers in RESOURCES:
        loader = APP + "/" + loader
        if literal and literal not in read(loader):
            die(f"RESOURCES is out of date: {loader} no longer contains {literal}")
        for producer in producers:
            if "tools/" + producer not in python:
                die(f"RESOURCES names a missing file: {producer}")
            edges.setdefault((loader, "tools/" + producer, "resource"), set()).add((literal or '"<set slug>"').strip('"'))

    out = collections.defaultdict(set)
    for a, b, _ in edges:
        out[a].add(b)
    for x in features:
        direct = set(x["files"])
        x["deps"] = sorted({b for p in direct for b in out[p]} - direct)
        x["closureSize"] = len(closure(direct, out))

    files = []
    for p in paths:
        users = [x["id"] for x in features if p in x["files"]]
        files.append({
            "path": p,
            "kind": "tool" if p.endswith(".py") else "shader" if p.endswith(".metal") else "app",
            "role": shared[p]["role"] if p in shared else "feature",
            "why": shared[p]["why"] if p in shared else None,
            "lines": read(p).count("\n"),
            "features": users,
        })
    edge_list = [{"from": a, "to": b, "kind": k, "count": len(s), "symbols": sorted(s)[:8]}
                 for (a, b, k), s in sorted(edges.items())]
    sizes = sorted(x["closureSize"] for x in features)
    stats = {
        "features": len(features),
        "files": len(paths),
        "swiftFiles": len(swift),
        "metalFiles": len(metal),
        "pythonFiles": len(python),
        "edges": len(edge_list),
        "edgesByKind": dict(collections.Counter(e["kind"] for e in edge_list)),
        "featureFileLinks": sum(len(x["files"]) for x in features),
        "closureMin": sizes[0],
        "closureMedian": sizes[len(sizes) // 2],
        "closureMax": sizes[-1],
        "closureOver80Percent": sum(s > 0.8 * len(paths) for s in sizes),
        "unresolvedUses": sum(unresolved.values()),
    }
    return {"stats": stats, "areas": mapping["areas"], "features": features, "files": files, "edges": edge_list,
            "unresolved": dict(unresolved.most_common(40))}


def short(path):
    return os.path.basename(path).removesuffix(".swift")


def mermaid_id(path):
    return "f_" + re.sub(r"\W", "_", short(path))


def ranges(ids):
    """START-01, START-02, START-03 -> START-01..03"""
    nums = sorted(int(i.rsplit("-", 1)[1]) for i in ids)
    code, parts = ids[0].rsplit("-", 1)[0], []
    for n in nums:
        if parts and n == parts[-1][1] + 1:
            parts[-1][1] = n
        else:
            parts.append([n, n])
    return code + "-" + ", ".join(f"{a:02d}" if a == b else f"{a:02d}..{b:02d}" for a, b in parts)


DEPENDENCY_CAP = 40
HUB_LIMIT = 0.25  # a file that more than this share of the code files use is a hub


def markdown(g):
    stats = g["stats"]
    used_by = collections.Counter(e["to"] for e in g["edges"])
    hubs = {p for p, n in used_by.items() if n > HUB_LIMIT * stats["files"]}
    strength = {}
    for e in g["edges"]:
        strength[(e["from"], e["to"])] = strength.get((e["from"], e["to"]), 0) + e["count"]
    deps = collections.defaultdict(list)
    for (a, b), n in strength.items():
        deps[a].append(b)

    md = ["# Feature dependency graph", "",
          "`tools/depgraph/build.py` writes this file. Do not edit it by hand. Edit `tools/depgraph/features.json`,",
          "then run `python3 -I tools/depgraph/build.py`.", "",
          "Related files: `82-feature-dependency-graph.json` (all data) and `82-feature-dependency-graph.html` (a page to",
          "search and to see the graph). The features come from `80-feature-list.md`.", "",
          "## Numbers", "",
          f"- Features: {stats['features']}.",
          f"- Code files: {stats['files']} ({stats['swiftFiles']} Swift, {stats['metalFiles']} Metal, {stats['pythonFiles']} Python).",
          f"- Links from a feature to a direct file: {stats['featureFileLinks']}.",
          f"- Dependencies between files: {stats['edges']} "
          f"({', '.join(f'{v} {k}' for k, v in sorted(stats['edgesByKind'].items()))}).", "",
          "## How to read this document", "",
          "- A **direct file** implements the feature. A person or an agent selected it. This is a judgment.",
          "- A **dependency** is a file that a direct file uses. The script finds it in the code.",
          "- This document lists one hop only. The full set (the transitive closure) is large. The median feature reaches",
          f"  {stats['closureMedian']} of {stats['files']} files. {stats['closureOver80Percent']} of {stats['features']} features reach more than",
          f"  80 percent of all code files. The reason is that `GameStore.swift` and other core files use",
          "  most of the game, and most of the game uses them. To compute the closure, follow `edges` in the JSON.",
          "- **Hub files** are files that more than a quarter of all files use. The diagrams do not draw dependencies to them:",
          "  " + ", ".join(f"`{short(p)}`" for p in sorted(hubs, key=lambda p: -used_by[p])) + ".",
          "- In a diagram, a solid arrow goes from a feature group to its direct files. A dotted arrow goes from a file to a",
          f"  file that it uses. A diagram shows at most {DEPENDENCY_CAP} dotted arrows: the ones with the most symbols.", "",
          "## Files that no feature claims", "",
          "| File | Role | Purpose |", "|---|---|---|"]
    md += [f"| `{f['path']}` | {f['role']} | {f['why']} |" for f in g["files"] if f["role"] != "feature"]

    for area, code in g["areas"].items():
        features = [x for x in g["features"] if x["area"] == area]
        groups = collections.OrderedDict()
        for x in features:
            groups.setdefault(tuple(sorted(x["files"])), []).append(x["id"])
        direct = sorted({p for x in features for p in x["files"]})
        inner = sorted(((n, a, b) for (a, b), n in strength.items() if a in direct and b in direct and b not in hubs),
                       key=lambda e: (-e[0], e[1], e[2]))
        md += ["", f"## {area}", "", "```mermaid", "flowchart LR"]
        for n, (files, ids) in enumerate(groups.items()):
            md.append(f'  {code}{n}(["{ranges(ids)}"])')
        md += [f'  {mermaid_id(p)}["{short(p)}"]' for p in direct]
        for n, (files, ids) in enumerate(groups.items()):
            md += [f"  {code}{n} --> {mermaid_id(p)}" for p in files]
        md += [f"  {mermaid_id(a)} -.-> {mermaid_id(b)}" for _, a, b in inner[:DEPENDENCY_CAP]]
        md.append("```")
        if len(inner) > DEPENDENCY_CAP:
            md += ["", f"The diagram omits {len(inner) - DEPENDENCY_CAP} weaker dependencies."]
        md.append("")
        for x in features:
            names = ", ".join(f"`{short(p)}`" for p in x["files"])
            md += [f"**{x['id']}** {x['text']}", f"- Direct: {names}"]
            hop = sorted({b for p in x["files"] for b in deps[p]} - set(x["files"]),
                         key=lambda p: (p in hubs, short(p).lower()))
            plain = [f"`{short(p)}`" for p in hop if p not in hubs]
            shared = [f"`{short(p)}`" for p in hop if p in hubs]
            md.append(f"- Uses: {', '.join(plain) if plain else 'no other file'}"
                      + (f". Hubs: {', '.join(shared)}" if shared else ""))
            md.append("")
    md += ["## File names", "",
           "The names above are short. The full paths are:", ""]
    md += [f"- `{short(f['path'])}`: `{f['path']}`" for f in sorted(g["files"], key=lambda f: short(f["path"]).lower())]
    return "\n".join(md) + "\n"


PAGE = r'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Feature dependency graph</title>
<style>
:root{--bg:#fbfbfa;--panel:#fff;--text:#1c1d1f;--muted:#66696f;--line:#dddcd8;--accent:#2a62c9;--feat:#fdeccc;--file:#e2ebfb;--dep:#ecebe7;--edge:#8a8d93}
@media (prefers-color-scheme:dark){:root{--bg:#141517;--panel:#1d1f22;--text:#e8e8e6;--muted:#9a9da3;--line:#33363b;--accent:#7fabff;--feat:#4a3a18;--file:#1f3154;--dep:#2a2c30;--edge:#777b82}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--text);font:15px/1.45 -apple-system,system-ui,sans-serif}
main{max-width:1000px;margin:0 auto;padding:16px}
h1{font-size:20px;margin:0 0 4px}h2{font-size:17px;margin:20px 0 6px}
p{margin:4px 0}.muted{color:var(--muted);font-size:13px}
.bar{display:flex;flex-wrap:wrap;gap:8px;margin:12px 0}
input,select,button{font:inherit;color:var(--text);background:var(--panel);border:1px solid var(--line);border-radius:8px;padding:8px 10px;min-width:0;max-width:100%}
input,select{flex:1 1 240px}
button{cursor:pointer}button[aria-pressed=true]{border-color:var(--accent);color:var(--accent)}
.list{list-style:none;margin:0;padding:0;max-height:260px;overflow:auto;border:1px solid var(--line);border-radius:8px;background:var(--panel)}
.list li{border-bottom:1px solid var(--line)}.list li:last-child{border:0}
.list button{display:block;width:100%;text-align:left;border:0;border-radius:0;background:none;padding:7px 10px}
a{color:var(--accent);cursor:pointer;overflow-wrap:anywhere}
.chips{display:flex;flex-wrap:wrap;gap:6px}
.chips a{border:1px solid var(--line);border-radius:999px;padding:2px 9px;background:var(--panel);font-size:13px}
svg{display:block;width:100%;height:auto;overflow:visible}
svg text{fill:var(--text);font-size:12px}
svg .head{fill:var(--muted);font-size:11px}
svg rect{stroke:var(--line)}
svg path{fill:none;stroke:var(--edge);stroke-opacity:.35}
svg g.node{cursor:pointer}
svg g.node:hover rect,svg g.node:focus rect{stroke:var(--accent);stroke-width:2}
svg path.on{stroke:var(--accent);stroke-opacity:1;stroke-width:1.6}
</style>
</head>
<body>
<main>
<h1>Feature dependency graph</h1>
<p class="muted" id="counts"></p>
<p class="muted">A direct file implements the feature (a judgment). A dependency is a file that a direct file uses (found in the code). Point at a box to see its links. Select a box to open it.</p>
<div class="bar">
<button id="mf" aria-pressed="true">Features</button><button id="mi" aria-pressed="false">Files</button>
<select id="area" aria-label="Area"></select>
<input id="q" type="search" placeholder="Search" aria-label="Search">
</div>
<ul class="list" id="list"></ul>
<div class="bar"><button id="hubs" aria-pressed="true">Hide hub files</button></div>
<section id="view" aria-live="polite"></section>
</main>
<script id="data" type="application/json">__DATA__</script>
<script>
"use strict";
const D=JSON.parse(document.getElementById("data").textContent);
const $=id=>document.getElementById(id);
const F=new Map(D.features.map(f=>[f.id,f])), P=new Map(D.files.map(f=>[f.path,f]));
const out=new Map(), inn=new Map();
for(const e of D.edges){
  if(!out.has(e.from))out.set(e.from,new Map());
  if(!inn.has(e.to))inn.set(e.to,new Map());
  for(const [m,a,b] of [[out,e.from,e.to],[inn,e.to,e.from]]){
    const l=m.get(a).get(b)||[]; l.push(...e.symbols); m.get(a).set(b,l);
  }
}
const hubs=new Set(D.files.filter(f=>(inn.get(f.path)?.size||0)>D.files.length*0.25).map(f=>f.path));
const short=p=>p.split("/").pop().replace(/\.swift$/,"");
const byName=a=>[...a].sort((x,y)=>short(x).localeCompare(short(y)));
let mode="feature", current=D.features[0].id, hideHubs=true;

function el(tag,props,...kids){const n=document.createElement(tag);Object.assign(n,props||{});n.append(...kids);return n}
function svg(tag,attrs){const n=document.createElementNS("http://www.w3.org/2000/svg",tag);for(const k in attrs)n.setAttribute(k,attrs[k]);return n}
function open(m,key,keep){
  mode=m;current=key;
  if(!keep){history.replaceState(null,"","#"+encodeURIComponent(key))}
  $("mf").setAttribute("aria-pressed",m==="feature");$("mi").setAttribute("aria-pressed",m==="file");
  $("area").hidden=m!=="feature";
  list();view();
}
function list(){
  const q=$("q").value.trim().toLowerCase(), a=$("area").value;
  const rows=mode==="feature"
    ?D.features.filter(f=>(!a||f.area===a)&&(!q||(f.id+" "+f.text+" "+f.files.join(" ")).toLowerCase().includes(q))).map(f=>[f.id,f.id+"  "+f.text])
    :D.files.filter(f=>!q||f.path.toLowerCase().includes(q)).map(f=>[f.path,f.path+"  ("+f.features.length+" features)"]);
  $("list").replaceChildren(...rows.map(([k,t])=>el("li",null,el("button",{textContent:t,onclick:()=>{open(mode,k);$("view").scrollIntoView({behavior:"smooth"})}}))));
  if(!rows.length)$("list").append(el("li",null,el("button",{textContent:"No match.",disabled:true})));
}

/* A layered graph. cols: [{title, nodes:[{key,label,kind,go}]}], links: [from, to, title]. */
function graph(cols,links){
  const W=Math.max(300,Math.min($("view").clientWidth||960,968)), gap=W<600?22:70;
  const cw=(W-gap*(cols.length-1))/cols.length, row=26, h=20;
  const H=30+row*Math.max(1,...cols.map(c=>c.nodes.length));
  const s=svg("svg",{viewBox:`0 0 ${W} ${H}`,role:"img","aria-label":"Dependency graph"});
  const pos=new Map(), paths=[];
  cols.forEach((c,i)=>{
    const t=svg("text",{x:i*(cw+gap),y:12,class:"head"});t.textContent=c.title;s.append(t);
    const free=(Math.max(...cols.map(x=>x.nodes.length))-c.nodes.length)*row/2;
    c.nodes.forEach((n,j)=>pos.set(i+"|"+n.key,{x:i*(cw+gap),y:22+free+j*row}));
  });
  for(const [a,b,title] of links){
    const p=pos.get(a),q=pos.get(b);if(!p||!q)continue;
    const x1=p.x+cw,y1=p.y+h/2,x2=q.x,y2=q.y+h/2,m=(x1+x2)/2;
    const path=svg("path",{d:`M${x1} ${y1}C${m} ${y1} ${m} ${y2} ${x2} ${y2}`});
    const tt=svg("title",{});tt.textContent=title;path.append(tt);s.append(path);paths.push([a,b,path]);
  }
  cols.forEach((c,i)=>c.nodes.forEach(n=>{
    const key=i+"|"+n.key,{x,y}=pos.get(key),g=svg("g",{class:"node",tabindex:0});
    g.append(svg("rect",{x,y,width:cw,height:h,rx:5,style:`fill:var(--${n.kind})`}));
    const max=Math.max(4,Math.floor((cw-10)/6.6));
    const t=svg("text",{x:x+5,y:y+14});t.textContent=n.label.length>max?n.label.slice(0,max-1)+"…":n.label;
    const tt=svg("title",{});tt.textContent=n.key;g.append(t,tt);
    const hi=on=>paths.forEach(([a,b,p])=>{if(a===key||b===key){p.classList.toggle("on",on);if(on)p.parentNode.insertBefore(p,p.parentNode.querySelector("g"))}});
    g.onmouseenter=g.onfocus=()=>hi(true);g.onmouseleave=g.onblur=()=>hi(false);
    g.onclick=n.go;g.onkeydown=e=>{if(e.key==="Enter")n.go()};
    s.append(g);
  }));
  return s;
}
const fileNode=(p,kind)=>({key:p,label:short(p),kind,go:()=>open("file",p)});
const featNode=id=>({key:id,label:id+" "+F.get(id).text,kind:"feat",go:()=>open("feature",id)});
const chips=(items,label,go)=>el("div",{className:"chips"},...items.map(i=>el("a",{textContent:label(i),tabIndex:0,onclick:()=>go(i),onkeydown:e=>{if(e.key==="Enter")go(i)}})));
const fileChips=ps=>chips(byName(ps),short,p=>open("file",p));

function view(){
  const v=$("view");v.replaceChildren();
  if(mode==="feature"){
    const f=F.get(current);
    const direct=f.files, deps=byName(f.deps.filter(p=>!(hideHubs&&hubs.has(p))));
    const all=[...deps];
    const links=[];
    for(const p of direct){
      links.push(["0|"+f.id,"1|"+p,"implements"]);
      for(const [b,syms] of out.get(p)||[]){
        if(all.includes(b))links.push(["1|"+p,"2|"+b,short(p)+" uses "+syms.join(", ")]);
      }
    }
    const inside=[];
    for(const p of direct)for(const [b,syms] of out.get(p)||[])if(direct.includes(b))inside.push(short(p)+" uses "+short(b));
    v.append(el("h2",{textContent:f.id+" — "+f.area}),el("p",{textContent:f.text}));
    v.append(graph([{title:"Feature",nodes:[featNode(f.id)]},{title:"Direct files",nodes:direct.map(p=>fileNode(p,"file"))},{title:"They use",nodes:all.map(p=>fileNode(p,"dep"))}],links));
    v.append(el("h2",{textContent:"Direct files"}),fileChips(direct));
    if(inside.length)v.append(el("p",{className:"muted",textContent:"Between the direct files: "+inside.join("; ")+"."}));
    v.append(el("h2",{textContent:"Files that they use (one hop): "+f.deps.length}),fileChips(f.deps));
    v.append(el("p",{className:"muted",textContent:"All hops: "+f.closureSize+" of "+D.stats.files+" files."}));
  }else{
    const file=P.get(current);
    const uses=byName([...(out.get(current)?.keys()||[])]), users=byName([...(inn.get(current)?.keys()||[])]);
    const shown=uses.filter(p=>!(hideHubs&&hubs.has(p)));
    v.append(el("h2",{textContent:short(current)}),el("p",{className:"muted",textContent:file.path+" · "+file.lines+" lines · "+(file.role==="feature"?file.features.length+" features":file.role+": "+file.why)}));
    const mid={title:"This file",nodes:[fileNode(current,"file")]};
    v.append(graph([{title:"Features",nodes:file.features.map(featNode)},mid,{title:"It uses",nodes:shown.map(p=>fileNode(p,"dep"))}],
      [...file.features.map(id=>["0|"+id,"1|"+current,"implemented by"]),...shown.map(p=>["1|"+current,"2|"+p,"uses "+out.get(current).get(p).join(", ")])]));
    v.append(el("h2",{textContent:"Features that use this file directly: "+file.features.length}));
    v.append(el("div",null,...file.features.map(id=>el("p",null,el("a",{textContent:id,onclick:()=>open("feature",id)})," "+F.get(id).text))));
    v.append(el("h2",{textContent:"It uses: "+uses.length}),fileChips(uses));
    v.append(el("h2",{textContent:"Used by: "+users.length}),fileChips(users));
  }
}
$("counts").textContent=`${D.stats.features} features, ${D.stats.files} code files, ${D.stats.edges} dependencies between files.`;
$("area").append(el("option",{value:"",textContent:"All areas"}),...Object.keys(D.areas).map(a=>el("option",{value:a,textContent:a})));
$("area").onchange=list;$("q").oninput=list;
$("mf").onclick=()=>{$("q").value="";open("feature",F.has(current)?current:D.features[0].id)};
$("mi").onclick=()=>{$("q").value="";open("file",P.has(current)?current:D.features.find(f=>f.id===current).files[0])};
$("hubs").onclick=()=>{hideHubs=!hideHubs;$("hubs").setAttribute("aria-pressed",hideHubs);view()};
let width=innerWidth;addEventListener("resize",()=>{if(innerWidth!==width){width=innerWidth;view()}});
const hash=decodeURIComponent(location.hash.slice(1));
open(P.has(hash)?"file":"feature",P.has(hash)||F.has(hash)?hash:current,true);
</script>
</body>
</html>
'''


def main():
    g = build()
    with open(os.path.join(ROOT, OUT + ".json"), "w", encoding="utf-8") as f:
        f.write("{\n")
        keys = list(g)
        for key in keys:
            value = g[key]
            if key in ("features", "files", "edges"):
                body = "[\n" + ",\n".join("  " + json.dumps(v, ensure_ascii=False) for v in value) + "\n ]"
            else:
                body = json.dumps(value, ensure_ascii=False)
            f.write(f" {json.dumps(key)}: {body}{',' if key != keys[-1] else ''}\n")
        f.write("}\n")
    with open(os.path.join(ROOT, OUT + ".md"), "w", encoding="utf-8") as f:
        f.write(markdown(g))
    data = json.dumps({k: g[k] for k in ("stats", "areas", "features", "files", "edges")},
                      ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    with open(os.path.join(ROOT, OUT + ".html"), "w", encoding="utf-8") as f:
        f.write(PAGE.replace("__DATA__", data))
    print(json.dumps(g["stats"], indent=1))


if __name__ == "__main__":
    main()
