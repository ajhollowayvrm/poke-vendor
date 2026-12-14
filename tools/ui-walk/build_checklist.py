#!/usr/bin/env python3
"""Builds tools/ui-walk/checklist.json (the walker's list) and docs/ui-screens.md (the screen checklist).

Run it after you change an entry: python3 tools/ui-walk/build_checklist.py
Each entry: id, group (route, sheet, cover, dialog, overlay, large), kind, name, src (file and pattern), state,
launch (launch arguments), steps (taps after launch).
"""
import json, os, re, subprocess

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
APP = os.path.join(ROOT, "app", "PokeVendor")
entries = []


def src(file, pattern):
    """file:line of the first line in the file that has the pattern."""
    path = os.path.join(APP, file)
    try:
        for n, line in enumerate(open(path, encoding="utf-8"), 1):
            if pattern in line:
                return f"{file}:{n}"
    except FileNotFoundError:
        pass
    return f"{file}:?"


def add(id, group, kind, name, file, pattern, state, launch, steps=None, wait=None, large=False):
    e = dict(id=id, group=group, kind=kind, name=name, src=src(file, pattern), state=state, launch=launch)
    if steps: e["steps"] = steps
    if wait: e["wait"] = wait
    if large: e["large"] = True
    entries.append(e)


def route(name, arg, case, state, fx="rich", steps=None, id=None, label=None):
    add(id or f"route-{name}{'-' + arg if arg and not id else ''}", "route", "route", label or f"{name} {arg}".strip(),
        "App/AppNav.swift", case, state, ["-uifx", fx, "-uiroute", f"{name}:{arg}" if arg else name], steps)


NAV = "App/AppNav.swift"
# --- Routes (AppRoute, App/AppNav.swift) ---
for tab in ["sealed", "raw", "slabs", "bulk", "grading"]:
    route("inventory", tab, "case .inventory(let tab)", f"Rich save, the {tab} tab")
route("filtered", "", "case .inventoryFiltered", "Rich save, Raw tab with the Listed filter", id="route-inventoryFiltered")
# Inventory by place (docs/66): the places, the Collection, and the set poll.
route("inventory", "raw", "case .inventory(let tab)", "Rich save with a store, Inventory Store place", fx="store", steps=["tap:~Store"],
      id="route-inventory-store-place")
route("inventory", "raw", "case .inventory(let tab)", "Rich save, Inventory Unit place", steps=["tap:~Unit"], id="route-inventory-unit-place")
route("collection", "", "case .collection", "Rich save, Collection PC")
for sec in ["Sets", "Display case", "Bulk"]:
    route("collection", "", "case .collection", f"Rich save, Collection {sec}", steps=[f"tap:{sec}"], id=f"route-collection-{sec.lower()}")
route("collection", "", "case .collection", "Store save, Collection Showcase with no case: the Setup tab button", fx="store", steps=["tap:Display case"],
      id="route-collection-showcase-store")
route("setPoll", "", "case .setPoll", "A store with a poll and one counter ask", fx="store")
route("setPoll", "empty", "case .setPoll", "A store with no poll", fx="store", id="route-setPoll-empty")
for n, case, st in [
    ("wallet", "case .wallet", "Rich save"), ("activity", "case .activity", "Rich save"), ("buy", "case .buy:", "Rich save"),
    ("buyLocal", "case .buyLocal", "Rich save"), ("social", "case .social", "Rich save with an account"),
    ("calendar", "case .calendar", "Rich save"), ("contacts", "case .contacts", "Rich save, regular contacts"),
    ("settings", "case .settings", "Rich save"), ("job", "case .job", "Rich save, no job"), ("upgrades", "case .upgrades", "Rich save"),
    ("wholesale", "case .wholesale", "Rich save"), ("chainSites", "case .chainSites", "Rich save"),
    ("caseSplits", "case .caseSplits", "Rich save with a split invite"), ("supplies", "case .supplies", "Rich save"),
    ("loans", "case .loans", "Rich save"), ("market", "case .market", "Rich save"), ("goals", "case .goals", "Rich save"),
    ("messages", "case .messages", "Rich save with three messages"), ("inbox", "case .inbox", "Rich save with messages, offers, and a listing that ends soon"), ("vending", "case .vending", "Rich save with one machine"),
    ("shipQueue", "case .shipQueue", "Rich save"), ("callouts", "case .callouts", "Rich save"), ("auctions", "case .auctions", "Rich save"),
    ("storage", "case .storage", "Rich save"), ("go", "case .go", "Rich save"), ("rentals", "case .rentals", "Rich save"),
    ("car", "case .car", "Rich save with a used car"), ("bank", "case .bank", "Rich save"),
]:
    route(n, "", case, st)
for n, case, st in [("cardStore", "case .cardStore", "Store save"), ("business", "case .business", "Store save with a business account")]:
    route(n, "", case, st, fx="store")
add("route-storage-shiporder", "route", "route", "storage with an order to ship", NAV, "case .storage", "Rich save, a sold order in the unit",
    ["-uifx", "rich", "-uistate", "shiporder", "-uiroute", "storage"])
route("marketing", "", "case .marketing", "Store save", fx="store")
add("route-walletStore", "route", "route", "walletStore", NAV, "case .walletStore", "Store save, staff to pay and no business cash",
    ["-uifx", "store", "-uistate", "nowages", "-uiroute", "walletStore"])
route("masterSet", "", "case .masterSet", "Rich save with a started master set")
route("pokemonBinder", "", "case .pokemonBinder", "Series save with a Pokémon binder", fx="series")
route("themeBinder", "", "case .themeBinder", "Themes save with the TAG TEAM GX binder", fx="themes")
route("card", "", "case .card(let id)", "Rich save, a raw card")
route("slab", "", "case .card(let id)", "Rich save, a slab")
route("sealed", "", "case .sealed(let id)", "Rich save, a sealed item")
route("bulk", "", "case .bulk(let id)", "Rich save, a bulk group")
for s in ["amazon", "ebay", "facebook", "reseller", "pokemon"]:
    route("store", s, "case .store(let store)", f"Rich save, the {s} storefront")
# Only the two game shops open ShopView (Buy/StoreRunViews.swift, the Shop link). The chain and thrift stops open no route.
for shop in ["castle", "topDeck"]:
    route("shop", shop, "case .shop(let shop)", f"Rich save, the {shop} shop")
for tab in ["selling", "ebay", "houses"]:
    add(f"route-auctions-{tab}", "route", "route", f"auctions {tab}", NAV, "case .auctions", "Rich save",
        ["-uifx", "rich", "-uiroute", "auctions"], steps=[f"tap:{ {'selling': 'Selling', 'ebay': 'eBay', 'houses': 'Houses'}[tab] }"])

# --- Covers and overlays by the older launch arguments (Hub/HubView+Debug.swift) ---
def cover(id, name, file, pat, state, launch, group="cover", steps=None, wait=None):
    add(id, group, group, name, file, pat, state, launch, steps, wait)

cover("overlay-report-reveal", "Morning report with slab reveals", "Hub/HubView.swift", "DayReportView(report: report)", "Three slabs back from grading", ["-reveal"], group="overlay", wait=4)
cover("overlay-report-milestones", "Morning report with milestones", "Hub/HubView.swift", "DayReportView(report: report)", "Four milestones", ["-milestones"], group="overlay", wait=4)
cover("overlay-night", "Night curtain", "Hub/HubView.swift", "NightCurtain(night: night)", "End Day pressed; the curtain holds",
      ["-night", "-nighthold"], group="overlay", wait=3)
cover("overlay-receipt", "Sale receipts", "Inventory/SaleReceiptView.swift", "func saleReceipts", "Three sales", ["-receipt"], group="overlay", wait=4)
cover("overlay-receipt-loss", "Sale receipts, loss", "Inventory/SaleReceiptView.swift", "func saleReceipts", "Three sales at a loss", ["-receipt", "loss"], group="overlay", wait=4)


# --- Presentations: one entry per call site (.sheet, .fullScreenCover, .confirmationDialog, .alert, .popover) ---
# The scan reads every Swift file in app/PokeVendor, except the game tests and the DEBUG fixtures. A call site with no
# recipe in RECIPES still gets an entry. It carries a "skip" reason, and the coverage report lists it as not reached.
KINDS = {"sheet": "sheet", "fullScreenCover": "cover", "confirmationDialog": "dialog", "alert": "dialog", "popover": "sheet"}
SKIP_FILES = {"GameTests.swift", "UIFixtures.swift", "HubView+Debug.swift"}
NOT_VIEWS = {"Binding", "Bindable", "LotID", "SlugBox", "Button", "NavigationStack", "ScrollView", "Text", "Task", "Set", "String"}
R = ["-uifx", "rich", "-uiroute"]


def sheet(name, fx="rich"):
    return dict(launch=["-uifx", fx, "-uisheet", name], wait=3)


# RECIPES: (file, text in the call line) -> how to open it. The first match wins. "view" is the presented screen.
RECIPES = [
    ("Hub/HubView.swift", "$nav.rip", dict(launch=["-demo"], wait=4)),
    ("Hub/HubView.swift", "$nav.showDay", dict(launch=["-show", "local"], wait=4)),
    ("Hub/HubView.swift", "$nav.encounter", dict(launch=["-browse"], wait=4)),
    ("Hub/HubView.swift", "$nav.stream", dict(launch=["-uifx", "rich", "-uistream"], wait=4)),
    ("Hub/HubView.swift", "$nav.storeRun", dict(launch=["-run"], wait=4)),
    ("Hub/HubView.swift", "gameOver != nil", dict(launch=["-uifx", "rich", "-uicover", "gameOver"], wait=3)),
    ("Hub/HubView.swift", "store.madeIt", dict(launch=["-uifx", "rich", "-uicover", "madeIt"], wait=3)),
    ("Hub/HubView.swift", "$streamSetup", sheet("streamSetup")),
    ("Hub/HubView.swift", "store.report", dict(launch=["-reveal"], wait=4)),
    ("Hub/HubView.swift", "$showBills", sheet("bills")),
    ("Hub/HubView.swift", "$haul", sheet("camp")),
    ("Social/ShortsViews.swift", "$spinning", dict(launch=["-uifx", "series", "-uicover", "wheelSpin"], wait=4)),
    ("Social/ShortsViews.swift", "$starting", sheet("startSeries")),
    ("Social/ShortsViews.swift", "$dexOpen", sheet("pokedex", "series")),
    ("Social/ShortsViews.swift", "pokemonSlots != nil", sheet("pokemonSet", "series")),
    ("Social/ShortsViews.swift", "$keepOpen", sheet("coolKeep")),
    ("Social/ShortsViews.swift", "ending = nil", dict(launch=["-uifx", "series", "-uiroute", "social"], steps=["tap:End series"])),
    ("Social/SocialViews.swift", "$newPost", sheet("newPost")),
    ("Social/SocialViews.swift", "$goLive", sheet("streamSetup")),
    ("Social/CalloutViews.swift", "$reply", sheet("calloutReply")),
    ("Rip/UnboxView.swift", "$info", sheet("promoInfo")),
    ("Inventory/DetailViews.swift", "$onlineSheet", sheet("sell")),
    ("Inventory/DetailViews.swift", "$sell", sheet("sell")),
    ("Inventory/DetailViews.swift", "$grade", sheet("grade")),
    ("Inventory/DetailViews.swift", "$lot", sheet("lot")),
    ("Inventory/DetailViews.swift", "$post", sheet("newPost")),
    ("Inventory/DetailViews.swift", "$auction", sheet("consignAuction")),
    ("Inventory/DetailViews.swift", "$auctionSealed", sheet("consignAuctionSealed")),
    ("Inventory/DetailViews.swift", "$caseRequest", sheet("caseOpen")),
    ("Hub/AuctionsView.swift", "$consigning", sheet("consignMany")),
    ("Inventory/SetPollViews.swift", "$setup", dict(launch=["-uifx", "store", "-uiroute", "setPoll:empty"], steps=["tap:~Put out a new poll"], wait=4)),
    ("Inventory/DetailViews.swift", '"Open the case?"', dict(launch=R + ["premiumcase"], steps=["tap:openCase"])),
    ("Inventory/InventoryView.swift", '"Open all cases?"', dict(launch=R + ["inventory:sealed"], steps=["tap:Open all cases"])),
    ("Inventory/InventoryView.swift", '"Open the case?"', dict(launch=R + ["inventory:sealed"], steps=["tap:~Open · loses"])),
    ("Show/ShowSetupStage.swift", "$tableOptions", dict(launch=["-uifx", "rich", "-uishow", "setup"], steps=["tap:~Table options"], wait=4)),
    ("Hub/ContactsView.swift", "from the book?", dict(launch=R + ["contacts"], steps=["tap:Remove from the book"])),
    ("Hub/RentalViews.swift", "End the rental at", dict(launch=["-uifx", "rich", "-uistate", "rental", "-uiroute", "rentals"], steps=["tap:End the rental"])),
    ("Buy/WholesaleViews.swift", '"Join this split?"', dict(launch=R + ["caseSplits"], steps=["tap:~Take"])),
    
    ("Inventory/InventoryView.swift", "confirm, titleVisibility", dict(launch=R + ["sealed"], steps=["tap:Break"])),
    ("Inventory/InventoryView.swift", "isPresented: confirm", dict(launch=R + ["sealed"], steps=["tap:Break"])),
    ("Rip/RipView.swift", "$stopRuleShown", dict(launch=["-uifx", "rich", "-uirip", "pack"], steps=["wait:2", "tap:Stop rule"])),
    ("Inventory/InventoryView.swift", "$sellIDs", sheet("sell")),
    ("Inventory/InventoryView.swift", "$gradeIDs", sheet("grade")),
    ("Inventory/InventoryView.swift", "$lotIDs", sheet("lot")),
    ("Inventory/InventoryView.swift", "$caseRequest", sheet("caseOpen")),
    ("Inventory/InventoryView.swift", "$confirmCrack", dict(launch=R + ["slab"], steps=["tap:Crack"])),
    ("Inventory/InventoryView.swift", "$confirmProtect", dict(launch=R + ["card"], steps=["tap:Protect"])),
    ("Inventory/CollectionViews.swift", "$picking", sheet("startMasterSet")),
    ("Inventory/CollectionViews.swift", "$pickingPokemon", sheet("startPokemonBinder", "series")),
    ("Inventory/CollectionViews.swift", "$pickingTheme", sheet("startThemeBinder", "themes")),
    ("Inventory/PokemonBinderViews.swift", "$confirmStop", dict(launch=["-uifx", "series", "-uiroute", "pokemonBinder"], steps=["swipeup:60", "tap:Stop this master set"], wait=5)),
    ("Rip/RipView.swift", "Palm the", dict(launch=["-uifx", "rich", "-uirip", "ship", "-sir", "-demo", "2"], steps=["wait:6", "tap:Palm it"], wait=8)),
    ("Stream/StreamView.swift", "$buyerCase", dict(launch=["-uifx", "rich", "-uistream", "ship"], steps=["tap:Rip for Jess"], wait=5)),
    ("Inventory/CollectionViews.swift", "$confirmStop", dict(launch=R + ["masterSet", "-uistopset"], wait=5)),
    ("Inventory/CollectionViews.swift", "$confirmAddAll", dict(launch=R + ["masterSet"], steps=["tap:~Add all"])),
    ("Inventory/InventoryView.swift", "$confirmBulk", dict(launch=R + ["inventory:raw"], steps=["tap:~Send"])),
    ("Hub/HubView.swift", "$fleaChoice", dict(launch=["-uifx", "rich", "-uiday", "5"], steps=["tap:~Flea market"])),
    ("Hub/HubView.swift", "meetChoice", dict(launch=["-uifx", "rich", "-uiday", "2"], steps=["tap:~Trade night"])),
    ("Stream/StreamView.swift", "$pick", dict(launch=["-uifx", "rich", "-uistream"], steps=["tap:Show a card"])),
    ("Social/ShortsViews.swift", "recordFor != nil", dict(launch=["-uifx", "series", "-uiroute", "social"], steps=["tap:~Record"])),
    ("Inventory/LookInsideSheet.swift", "$open", sheet("lookInside")),
    ("Inventory/OfferLotViews.swift", "$countering", sheet("counter")),
    ("Buy/StoreRunViews.swift", "$sheet", sheet("consign")),
    ("Hub/ContactsView.swift", "$adding", sheet("addWant")),
    ("Hub/MessagesView.swift", "$asking", dict(launch=["-uifx", "rich", "-uistate", "contacts", "-uisheet", "askContact"], wait=4)),
    ("Show/CounterEventViews.swift", "$asking", dict(launch=["-uifx", "rich", "-uistate", "contacts", "-uisheet", "askContact"], wait=4)),
    ("Hub/IntroSheet.swift", "$asking", dict(launch=["-uifx", "rich", "-uistate", "contacts", "-uisheet", "introduction"], wait=4)),
    ("Hub/CardStoreView.swift", "$stocking", sheet("stockShelves", "store")),
    ("Hub/CardStoreView.swift", "$onlineSheet", sheet("sell", "store")),
    ("Hub/CardStoreView.swift", "$caseRequest", sheet("caseOpen", "store")),
    ("Hub/CardStoreView.swift", "isPresent: $signing", dict(launch=R + ["cardStore"], steps=["tap:~Sign the lease"])),
    ("Hub/VendingViews.swift", "$placing", sheet("placeMachine")),
    ("Hub/VendingViews.swift", "$restocking", sheet("restock")),
    ("Hub/SettingsView.swift", "$resetting", dict(launch=R + ["settings"], steps=["tap:Reset save"])),
    ("Hub/SettingsView.swift", "SlugBox", sheet("stopRule")),
    ("Hub/JobView.swift", "$confirmQuit", dict(launch=R + ["job", "-uijob"], steps=["tap:Quit"])),
    ("Hub/GettingAroundView.swift", "$buyingVehicle", sheet("vehicleBuy")),
    ("Hub/GettingAroundView.swift", "$buying", sheet("carBuy")),
    ("Hub/GettingAroundView.swift", "Sell your \\(car", dict(launch=R + ["car"], steps=["tap:~Sell the car"])),
    ("Hub/GettingAroundView.swift", "Sell your \\(kind", dict(launch=["-uifx", "rich", "-uistate", "moped", "-uiroute", "car"], steps=["tap:~Sell ·"])),
    ("Hub/StorageView.swift", "$confirmEnd", dict(launch=R + ["storage"], steps=["tap:End the rental"])),
    ("Hub/GoView.swift", "$haul", sheet("camp")),
    ("Hub/GoView.swift", "meetChoice", dict(launch=R + ["go", "-uiday", "3"], steps=["tap:~League night"])),
    ("Hub/GoView.swift", "$fleaChoice", dict(launch=R + ["go", "-uiday", "5"], steps=["tap:~Flea market"])),
    ("Hub/AuctionsView.swift", "$bidLot", sheet("bid")),
    ("Hub/RentalViews.swift", "$stocking", sheet("rentalStock")),
    ("Show/ShowTableStage.swift", "$buildingPackage", dict(launch=["-uifx", "store", "-uishow", "package"], steps=["tap:Offer trade + cash"], wait=4)),
    ("Show/CollectionBuyViews.swift", "$trading", dict(launch=["-uifx", "rich", "-uishow", "collection"], steps=["tap:Offer a trade from your table"], wait=4)),
    ("Show/CollectionBuyViews.swift", "openID.map", dict(launch=["-uifx", "rich", "-uiroute", "store:ebay", "-openlot"], wait=4)),
    ("Show/GoodsDetailSheet.swift", "$open", dict(launch=["-uifx", "rich", "-uishow", "sell"], steps=["tapat:0.5,0.36"], wait=4)),
    ("Show/ShowGoodsRows.swift", "$detail", dict(launch=["-uifx", "rich", "-uishow", "vendor", "carddetail"], wait=4)),
    ("Show/ShowDayView.swift", "Bindable(session).reveal", dict(launch=["-uifx", "rich", "-uishow", "mystery"], wait=4)),
    ("Show/ShowFloorStage.swift", "$booth", dict(launch=["-uifx", "rich", "-uishow", "floor"], steps=["tap:~PSA grading booth"], wait=4)),
    ("Show/ShowVendorStage.swift", "$trading", dict(launch=["-uifx", "rich", "-uishow", "vendor", "tradesheet"], wait=4)),
    ("Show/ShowVendorStage.swift", "$selling", dict(launch=["-uifx", "rich", "-uishow", "vendor"], steps=["tap:~Sell to"], wait=4)),
    ("Hub/GoalsMarketViews.swift", "$stageCard", dict(launch=["-reveal", "stage", "0"], wait=5)),
    ("Hub/GettingAroundView.swift", "Scrap your \\(car", dict(launch=["-uifx", "rich", "-uistate", "brokencar", "-uiroute", "car"], steps=["tap:~Scrap"])),
    ("Hub/GettingAroundView.swift", "Scrap your \\(kind", dict(launch=["-uifx", "rich", "-uistate", "brokenmoped", "-uiroute", "car"], steps=["tap:~Scrap"])),
    ("Hub/CardStoreView.swift", '"Close the store?"', dict(launch=["-uifx", "store", "-uistate", "offer", "-uiroute", "cardStore"], steps=["tap:Leave"])),
    ("Hub/CardStoreView.swift", '"Where do these go?"', dict(launch=["-uifx", "store", "-uistate", "mixedstock", "-uiroute", "cardStore"], steps=["tap:Shelves", "tap:~List all"])),
    ("Hub/CardStoreView.swift", "$gradeRequest", dict(launch=["-uifx", "store", "-uiroute", "cardStore"], steps=["tap:Shelves", "tap:Select", "tap:shelfPickAll", "tap:~Grade"], wait=4, expect="Submit")),
    ("Hub/CardStoreView.swift", "store.breakTitle(breakable)", dict(launch=["-uifx", "store", "-uiroute", "cardStore"], steps=["tap:Shelves", "tap:Select", "tap:shelfPickAll", "tap:~Break"])),
    ("Hub/CardStoreView.swift", '"Close today and lock up?"', dict(launch=["-uifx", "store", "-uistate", "shift", "-uiday", "0", "-uiroute", "cardStore"], steps=["tap:Staff", "tap:Monday open"])),
    ("Hub/HubView.swift", "store.pendingDecision?.kind.title", dict(launch=["-uifx", "store", "-uistate", "decision"], steps=["tap:*If you wait"])),
    ("Hub/HubView.swift", '"Lock up \\(shop.name) today?"', dict(launch=["-uifx", "store", "-uistate", "shift"], steps=["tap:Lock up today"])),
    ("Stream/StreamView.swift", "$confirmEnd", dict(launch=["-uifx", "rich", "-uistream"], steps=["tap:End"])),
    # `-uiinnerrip`: the store run, the show, or the stream opens its own rip cover with a test pack.
    ("Buy/StoreRunViews.swift", "item: $rip", dict(launch=["-run", "-uiinnerrip"], wait=5)),
    ("Show/ShowDayView.swift", "item: $rip", dict(launch=["-uifx", "rich", "-uishow", "table", "-uiinnerrip"], wait=6)),
    ("Stream/StreamView.swift", "item: $rip", dict(launch=["-uifx", "rich", "-uistream", "-uiinnerrip"], wait=6)),
    ("Buy/BuyViews.swift", "isPresented: Binding(isPresent: $confirm)", dict(launch=R + ["store:amazon"], steps=["tap:offerBuy"])),
    ("Buy/PlugViews.swift", '"Prepay the plug?"', dict(launch=R + ["plug"], steps=["tap:plugPrepay"])),
    ("Inventory/InventoryView.swift", '"Record for which challenge?"', dict(launch=["-uifx", "series", "-uiroute", "pepack"], steps=["tap:Record & Rip"], wait=5)),
    ("Inventory/PokemonBinderViews.swift", "$confirmAddAll", dict(launch=["-uifx", "series", "-uiroute", "pokemonBinder"], steps=["tap:~Add all"], wait=5)),
    ("Social/CalloutViews.swift", "Call out \\(target", dict(launch=["-uifx", "rich", "-uistate", "rival", "-uiroute", "callouts"], steps=["tap:Call out"])),
]
# Recipes by the presented view, for a view that several call sites present (docs/66). They do not depend on line numbers.
VIEW_RECIPES = {
    "MoveSheet": dict(launch=R + ["card", "-opensheet", "move"], wait=4, expect="sheet:move"),
}
VIEW_SKIPS = {
    "CaseSplitSheet": "the case split needs a case in the back room of the store, and the store fixture has none",
}
SKIP_TEXT = {
    "Buy/PlugViews.swift:52": "the plug row did not show on the Buy screen in the rich save, and the prepay button lives in it",
    "Buy/BuyViews.swift:177": "needs a tap on one offer row of a storefront, and the rows have no label the walker can target",
    "Social/CalloutViews.swift:202": "needs a rival game shop and a tap on its call out button, and the fixture has no rival",
    "Inventory/PokemonBinderViews.swift:84": "the Add all button is off when the fixture holds no free Pokémon card, so no dialog shows",
    "Inventory/InventoryView.swift:822": "the challenge dialog needs two challenges that both count for one selected product, and a selection in Inventory",
    "Buy/StoreRunViews.swift:241": "a rip cover inside a store run needs a bought pack and a tap on its rip button, and the walker cannot target it",
    "Show/ShowDayView.swift:56": "a rip cover inside a show needs a bought pack and a tap on its rip button, and the walker cannot target it",
    "Stream/StreamView.swift:74": "a rip cover inside a stream needs a picked sealed item, and the picker rows have no label the walker can target",
    "Hub/CardStoreView.swift:766": "needs a store shift that waits today and a tap on an open day, and the fixture has no shift",
}
SKIPS = {
    "Rip/RipView.swift": "needs an open rip and a tap path that the walker does not have yet",
    "Stream/StreamView.swift": "needs a live stream with items and a tap path that the walker does not have yet",
    "Show/": "needs an active show with a buyer, a vendor, or a trade, and a tap path that the walker does not have yet",
    "Buy/StoreRunViews.swift": "needs an active store run and a tap path that the walker does not have yet",
}


def scan():
    sites, counts = [], {}
    for d, _, files in os.walk(APP):
        for f in sorted(files):
            if not f.endswith(".swift") or f in SKIP_FILES:
                continue
            path = os.path.join(d, f)
            rel = os.path.relpath(path, APP)
            lines = open(path, encoding="utf-8").read().split("\n")
            for n, line in enumerate(lines, 1):
                m = re.search(r"\.(sheet|fullScreenCover|confirmationDialog|alert|popover)\(", line)
                if not m:
                    continue
                if "nav.debugSheet" in line or "nav.debugCover" in line:
                    continue
                counts[m.group(1)] = counts.get(m.group(1), 0) + 1
                text = line[m.start():]
                nxt = lines[n].strip() if n < len(lines) else ""
                body = text.split("{", 1)[1] if "{" in text else ""
                view = next((v for v in re.findall(r"\b([A-Z]\w+)\(", body + " " + nxt) if v not in NOT_VIEWS), None)
                if view is None:
                    view = next((v for v in re.findall(r"\b(\w*[sS]heet)\b", body) ), None)
                title = re.search(r'"([^"]+)"', text)
                sites.append(dict(file=rel, line=n, call=m.group(1), text=text, view=view or "?", title=title.group(1) if title else ""))
    return sites, counts


sites, grep_counts = scan()
sites.sort(key=lambda x: (x["file"], x["line"]))
seen_view = {}
for st in sites:
    group = KINDS[st["call"]]
    recipe = next((r for f, needle, r in RECIPES if f == st["file"] and needle in st["text"]), None)
    recipe = recipe or VIEW_RECIPES.get(st["view"])
    base = os.path.splitext(os.path.basename(st["file"]))[0]
    pid = f"{group}-{base}-{st['line']}"
    name = st["title"] if group == "dialog" and st["title"] else st["view"]
    first = seen_view.get((group, st["view"]))
    seen_view.setdefault((group, st["view"]), pid)
    note = f" Same screen as `{first}`." if first and group != "dialog" else ""
    e = dict(id=pid, group=group, kind=st["call"], name=name, src=f"{st['file']}:{st['line']}",
             state=(recipe or {}).get("state", "Call site " + st["call"] + "." + note), launch=(recipe or {}).get("launch", ["-uifx", "rich"]))
    if recipe:
        if recipe.get("steps"): e["steps"] = recipe["steps"]
        if recipe.get("wait"): e["wait"] = recipe["wait"]
        if recipe.get("expect"): e["expect"] = recipe["expect"]
    else:
        e["skip"] = SKIP_TEXT.get(f"{st['file']}:{st['line']}") or VIEW_SKIPS.get(st["view"]) or next((v for k, v in SKIPS.items() if st["file"].startswith(k)), "no fixture or tap path yet")
    if note: e["note"] = note.strip()
    entries.append(e)


# --- Extra states: the stages of a rip, a stream, and a show that no call site names ---
def state(id, name, file, pat, st, launch, steps=None, wait=None):
    add(id, "state", "state", name, file, pat, st, launch, steps, wait)

AR = ["-autorip"]
OPEN = ["-demo", "0"]
state("state-rip-pack-sealed", "Rip, pack sealed", "Rip/RipView.swift", "struct RipView", "One normal pack, before the tear", ["-uifx", "rich", "-uirip", "pack"], wait=3)
state("state-rip-pack-opening", "Rip, cards in the stack", "Rip/RipView.swift", "struct RipView", "One normal pack, torn", ["-uifx", "rich", "-uirip", "pack"] + OPEN, wait=8)
state("state-rip-pack-summary", "Rip, pack summary", "Rip/RipView.swift", "showSummary", "One normal pack, finished", ["-uifx", "rich", "-uirip", "pack"] + AR, wait=20)
state("state-rip-god-opening", "Rip, god pack", "Rip/RipView+Special.swift", "isGod", "A forced god pack, torn", ["-uifx", "rich", "-uirip", "god", "-special", "god"] + OPEN, wait=8)
state("state-rip-god-summary", "Rip, god pack summary", "Rip/RipView+Special.swift", "isGod", "A forced god pack, finished", ["-uifx", "rich", "-uirip", "god", "-special", "god"] + AR, wait=22)
state("state-rip-hits", "Rip, a booster box with Hits only", "Rip/RipView.swift", "One swipe opens all", "A booster box, the combined stack before the swipe", ["-uifx", "rich", "-uirip", "hits"], wait=10)
state("state-rip-etb", "Rip, product with promo", "Rip/UnboxView.swift", "PromoInfoSheet", "An Elite Trainer Box, the promo and the packs", ["-uifx", "rich", "-uirip", "etb"], steps=["tap:Tap to lift the lid", "wait:4"], wait=6)
state("state-rip-live", "Rip, on a stream", "Rip/RipView.swift", "-live", "A pack with the live layer, torn", ["-uifx", "rich", "-uirip", "pack", "-live"] + OPEN, wait=8)
for v, label in [("table", "the table with its first visitor"), ("buy", "a buyer"), ("setup", "the setup with a stop at the storage unit"), ("sell", "a seller"), ("stash", "a seller's stash"), ("trade", "a trader"), ("coin", "a coin flip"),
                 ("floor", "the vendor floor"), ("vendor", "one vendor table"), ("summary", "the show summary"),
                 ("collection", "a collection seller")]:
    state(f"state-show-{v}", f"Show day, {label}", "Show/ShowDayView.swift", "struct ShowDayView", f"A regional show, {label}",
          ["-uifx", "rich", "-uishow", v], wait=4)
state("state-show-trade-binder", "Show day, trader binder rows", "Show/ShowTableStage.swift", "THEIR BINDER", "A trader's binder: set, condition, PSA 10 price, and a picture that opens the card",
      ["-uifx", "rich", "-uishow", "trade"], steps=["swipeup:1"], wait=4)
state("state-show-stash-rows", "Show day, seller stash rows", "Show/StashPanel.swift", "THEIR STASH", "A seller's stash rows: set, condition, PSA 10 price, and a picture that opens the card",
      ["-uifx", "rich", "-uishow", "stash"], steps=["swipeup:1"], wait=4)
state("state-show-trade-binder-card", "Show day, a binder card opened", "Show/GoodsDetailSheet.swift", "goodsDetailTap", "The sheet of one card in a trader's binder: big image, condition, PSA 10 price",
      ["-uifx", "rich", "-uishow", "trade"], steps=["swipeup:1", "tapat:0.19,0.454"], wait=4)
state("state-keep-card", "Card detail, kept for a contact", "Inventory/KeepMenu.swift", "struct KeepMenu", "A raw card kept for a contact: the Keep control shows who, and Sell is off",
      ["-uifx", "rich", "-uiroute", "keptcard"], wait=4)
state("state-show-keep-buyer", "Show day, buyer asks for a grade candidate", "Show/ShowTableStage.swift", "keepRows", "A buyer for a raw card with a big PSA 10 price: the orange warning, Keep for grading, and Keep",
      ["-uifx", "rich", "-uishow", "keepbuy"], wait=4)
state("state-store-leave", "Leave a store, then Go", "Hub/GoView.swift", "struct GoView", "A game shop, then Leave: Go from the store",
      ["-run"], steps=["tap:~Leave", "wait:3"], wait=3)
state("state-shop-ties", "Game shop, Shop to shop", "Buy/ShopTiesViews.swift", "struct ShopTiesBox", "A store, the Castle at Friend with referrals, the player at the Castle",
      ["-uifx", "store", "-uistate", "shopties", "-uiroute", "shop:castle"], steps=["swipeup"], wait=3)
state("state-back-room", "Back room, items moved in", "Hub/BackRoomView.swift", "struct BackRoomView",
      "A store with the back room shelving, the player at the store, items in the back room",
      ["-uifx", "store", "-uistate", "backroomstock", "-uiroute", "backroom"], wait=4)
state("state-floor-runner-shelves", "Store, Shelves, the floor runner setting", "Hub/CardStoreView.swift", "floorRunnerRow",
      "A store with the floor runner and raw cards in the back room: the Both, Singles, Sealed setting on the Shelves tab",
      ["-uifx", "store", "-uistate", "floorrunner", "-uiroute", "cardStore"], steps=["tap:Shelves"], wait=4)
state("state-floor-runner-upgrade", "Store, Setup, the floor runner upgrade", "Model/CardStore.swift", "case floorRunner",
      "A store with the back room and no floor runner: the Floor runner row with its price at the end of the Fixtures list",
      ["-uifx", "store", "-uistate", "floorrunnerbuy", "-uiroute", "cardStore"], steps=["tap:Setup", "swipeup:3"], wait=4)
state("state-floor-runner-report", "Morning report, the floor runner line", "Model/CardStore.swift", "Floor runner put",
      "A clerk day with 60 customers, then the morning report with the Floor runner line",
      ["-uifx", "store", "-uistate", "floorrunnerreport"], wait=4)
state("state-floor-runner-day", "Store, Shelves, after a floor runner day", "Hub/CardStoreView.swift", "floorRunnerRow",
      "After a clerk day: the Shelves tab shows the last floor runner day under the setting",
      ["-uifx", "store", "-uistate", "floorrunnerday", "-uiroute", "cardStore"], steps=["tap:Done", "tap:Shelves"], wait=4)
state("state-stock-from-storage", "Stock the shelves, items in the storage unit", "Hub/CardStoreView.swift", "struct StockShelvesSheet",
      "A store and a storage unit with sealed items, no visit today", ["-uifx", "store", "-uistate", "storedstock", "-uisheet", "stockShelves"], wait=4)
state("state-counter", "Store counter", "Show/ShowDayView.swift", "struct ShowDayView", "Store counter, open", ["-uifx", "store", "-uishow", "counter"], wait=4)
state("state-counter-scene", "Store counter, a scene", "Model/CounterScenes.swift", "enum CounterScene", "Store counter, the two-items scene (docs/67)",
      ["-uifx", "store", "-uishow", "counter", "-scene", "twoItems"], wait=4)
state("state-counter-seller", "Store counter, a seller", "Show/ShowDayView.swift", "struct ShowDayView", "Store counter, a seller seated", ["-uifx", "store", "-uishow", "package"], wait=4)
for k, step in [("show", "Show a card"), ("giveaway", "Give away"), ("rip", "Rip"), ("auction", "~Auction"), ("buynow", "~Buy now")]:
    state(f"state-stream-pick-{k}", f"Stream picker, {k}", "Stream/StreamView.swift", "StreamPickSheet", "A live stream with items",
          ["-uifx", "rich", "-uistream"], steps=[f"tap:{step}"], wait=4)
state("state-stream-ended", "Stream summary", "Stream/StreamView.swift", "session.ended", "A live stream, ended", ["-uifx", "rich", "-uistream"],
      steps=["tap:End", "tap:End stream"], wait=4)

# --- Set sections everywhere (docs/66-inventory-by-place.md, Part 3) ---
state("state-sections-sell", "Sell sheet, the items in set sections", "Inventory/SellGradeSheets.swift", "SetListSections(title: \"Items\"",
      "Rich save, three items in the sell sheet; scrolled to the Items section", ["-uifx", "rich", "-uisheet", "sell"], steps=["swipeup:3"], wait=4)
state("state-sections-grade", "Grade sheet, the cards in set sections", "Inventory/SellGradeSheets.swift", "SetListSections(title: \"Cards\"",
      "Rich save, cards in the grade sheet; scrolled to the Cards section", ["-uifx", "rich", "-uisheet", "grade"], steps=["swipeup:3"], wait=4)
state("state-sections-away", "Inventory, Away place with set sections", "Inventory/InventoryView.swift", "SetSections(items: rows",
      "Rich save with four raw cards at a grader: the Away place, Raw kind", ["-uifx", "rich", "-uistate", "away", "-uiroute", "inventory:raw", "-inventoryPlace", "Away"], wait=4)
state("state-sections-scrolled", "Inventory, Store place, scrolled one page", "Inventory/InventoryView.swift", "searchable(text: $search",
      "Store save, Inventory Store place, scrolled up one swipe: the search field and the header numbers", ["-uifx", "store", "-uiroute", "inventory:all", "-inventoryPlace", "Store"],
      steps=["swipeup:1"], wait=4)

# --- Master set challenges (docs/60-master-set-challenges.md) ---
state("state-challenge-picker", "Record sheet, challenge picker", "Social/RecordEpisodeSheet.swift", "Challenge", "Two master set challenges run, so the sheet asks which one",
      ["-uifx", "series", "-uisheet", "recordMasterSet"], wait=9)
state("state-car-vehicles", "Getting around with a car, a moped, an e-bike, and a bike", "Hub/GettingAroundView.swift", "struct GettingAroundView",
      "Rich save with three vehicles; the e-bike used 12 miles of range today", ["-uifx", "rich", "-uistate", "vehicles", "-uiroute", "car"], wait=3)
state("state-job-delivery-ebike", "Job screen, the delivery shift by e-bike", "Hub/JobView.swift", "struct JobView",
      "Rich save with the delivery app, an e-bike, and no car", ["-uifx", "rich", "-uistate", "deliveryebike", "-uiroute", "job"], wait=3)
state("state-fill-review-start", "New to the master set, before the animation", "Rip/MasterFillViews.swift", "fill:start", "Six new cards wait above the binder",
      ["-uifx", "series", "-uisheet", "masterFill"], wait=3)
state("state-fill-review-end", "New to the master set, after the animation", "Rip/MasterFillViews.swift", "fill:end", "Every card is in the binder",
      ["-uifx", "series", "-uisheet", "masterFill"], wait=12)
state("state-theme-list", "Master sets list with the two theme binders", "Inventory/CollectionViews.swift", "ForEach(themes)",
      "Themes save: both theme binders started", ["-uifx", "themes", "-uiroute", "collection"], steps=["tap:Sets"], wait=4)
state("state-theme-fill-review", "New to the master set, a theme binder", "Rip/MasterFillViews.swift", "fill:theme", "Six TAG TEAM GX cards wait above the binder",
      ["-uifx", "themes", "-uisheet", "themeFill"], wait=12)
state("state-fill-challenge-summary", "Challenge rip summary with the review", "Rip/MasterFillViews.swift", "MasterFillBox", "A rip recorded for a master set challenge",
      ["-uifx", "series", "-uirip", "challenge"] + AR, wait=24)
state("state-fill-offer", "Regular rip summary with Add N", "Rip/MasterFillViews.swift", "fill:offer", "A regular rip while a master set is started",
      ["-uifx", "rich", "-uirip", "binder"] + AR, wait=24)

# --- Contacts expansion (docs/62-contacts.md) ---
CN = ["-uifx", "rich", "-uistate", "contacts"]
state("state-contacts-top", "Contacts, filters and the want hint", "Hub/ContactsView.swift", "struct ContactsView",
      "Rich save with the contact network: a Trusted contact that owes a favor, a Friend and a Regular with wants", CN + ["-uiroute", "contacts"], wait=3)
state("state-contacts-favors", "Contacts, favors and introductions", "Hub/FavorsBox.swift", "struct FavorsBox",
      "An offered favor, a favor in progress, and a contact that owes a favor", CN + ["-uiroute", "contacts"], steps=["swipeup:1"], wait=3)
state("state-contacts-book", "Contacts, the book with specialty, influence, wants, and a missed favor", "Hub/ContactsView.swift", "struct ContactRow",
      "The contact book rows: specialty tag, influence, circle, wants, owes a favor, remembers a missed favor, a check-in", CN + ["-uiroute", "contacts"], steps=["swipeup:2"], wait=3)
state("state-messages-contacts", "Messages with a favor, a found card, and a lot from an introduction", "Hub/MessagesView.swift", "struct MessagesView",
      "A request to ask a contact about, a card that a contact found, and a private collector's lot", CN + ["-uiroute", "messages"], steps=["swipeup:1"], wait=3)
state("state-show-watch-table", "Show vendor table with a Watch their table favor", "Show/ShowVendorStage.swift", "Watch their table",
      "A regional show, one dealer table, and a favor to watch it", ["-uifx", "rich", "-uishow", "vendorfavor"], wait=4)

# --- Business funding (docs/proposals/business-funding.md) ---
state("state-funding-bizloan", "Loans, a loan of the business account", "Hub/LoansView.swift", "Paid from the business account",
      "A store save with a loan on the business account: the Loans box says that the business account pays it",
      ["-uifx", "store", "-uistate", "bizloan", "-uiroute", "loans"], steps=["swipeup:1"], wait=3)

state("state-funding-inbox", "Inbox, the lease offer, a distributor bill, and a loan payment", "Model/Inbox.swift", "lease-offer",
      "A store save: a lease offer 12 days before the term ends, a bill due in 5 days, and a loan payment due in 2 days",
      ["-uifx", "store", "-uistate", "fundinginbox", "-uiroute", "inbox"], steps=["swipeup:2"], wait=3)

state("state-funding-bills", "Business, distributor bills with the discount and the late steps", "Hub/BusinessView.swift", "billStatus",
      "A store save, a Preferred account: a bill with the 2% discount, and a bill that is late with interest",
      ["-uifx", "store", "-uistate", "fundingbills", "-uiroute", "business"], steps=["swipeup:4"], wait=3)

state("state-funding-secondary-steps", "Distributor, trade terms with the next step", "Buy/SecondaryTermsViews.swift", "needs:",
      "A rich save with a seller's permit, 4 paid orders, and 61 days since the first order: prepay, and what net 15 needs",
      ["-uifx", "rich", "-uistate", "secondarysteps", "-uiroute", "wholesale"], wait=3)

state("state-funding-secondary-terms", "Distributor, net 30 terms with two bills", "Buy/SecondaryTermsViews.swift", "Buy on net terms",
      "A rich save at net 30: the limit, the toggle, a bill with the 2% discount, and a late bill with interest",
      ["-uifx", "rich", "-uistate", "secondary", "-uiroute", "wholesale"], wait=3)

state("state-funding-secondary-inbox", "Inbox, secondary wholesaler bills", "Model/Inbox.swift", "Late \\(p.supplier) bill",
      "A rich save with a secondary wholesaler bill on its discount and a late bill: the late bill is a must-answer",
      ["-uifx", "rich", "-uistate", "secondary", "-uiroute", "inbox"], wait=3)

state("state-funding-tab-box", "Game shop, the tab", "Buy/ShopTiesViews.swift", "Pay the tab",
      "A store, the Castle at Friend with a tab of $320 due in 2 days: the Put it on the tab choice, and the Pay the tab button",
      ["-uifx", "store", "-uistate", "shopties,shoptab", "-uiroute", "shop:castle"], steps=["swipeup:3"], wait=3)

state("state-funding-tab-late", "Game shop, a late tab", "Buy/ShopTiesViews.swift", "closed your tab",
      "A store, the Castle with a late tab: the late steps, and the tab closed for 54 more days",
      ["-uifx", "store", "-uistate", "shopties,shoptablate", "-uiroute", "shop:castle"], steps=["swipeup:2"], wait=3)

state("state-funding-tab-inbox", "Inbox, a tab at a game shop", "Model/Inbox.swift", "Late tab",
      "A store with a late tab at the Castle: a must-answer in Bills",
      ["-uifx", "store", "-uistate", "shopties,shoptablate", "-uiroute", "inbox"], steps=["swipeup:2"], wait=3)

state("state-funding-collector-offer", "Store, Buying, a collector's lot offer", "Hub/StoreGrowthViews.swift", "Take the lot at",
      "A store save with a lot offer from a private collector at Trusted: the cards, the cut buttons with the yes chance, and Decline",
      ["-uifx", "store", "-uistate", "collectoroffer", "-uiroute", "cardStore"], steps=["tap:Buying", "swipeup:1"], wait=3)

state("state-funding-collector-lot", "Store, Buying, a collector's lot in the cases", "Hub/StoreGrowthViews.swift", "The store owes",
      "A store save with a lot in the cases and one card sold: the lot line, and the payout that the store owes the collector",
      ["-uifx", "store", "-uistate", "collectorlot", "-uiroute", "cardStore"], steps=["tap:Buying", "swipeup:1"], wait=3)

state("state-funding-collector-inbox", "Inbox, a collector's lot", "Model/Inbox.swift", "collector-offer",
      "A store save with a lot offer in the Inbox, Your store section",
      ["-uifx", "store", "-uistate", "collectoroffer", "-uiroute", "inbox"], steps=["swipeup:2"], wait=3)

state("state-funding-contract-offer", "Business, a supply contract offer", "Hub/ContractsView.swift", "offers a contract",
      "A store save with a supply contract offer from the Castle at Trusted: the product, the units, the price, and Sign and Decline",
      ["-uifx", "store", "-uistate", "contractoffer", "-uiroute", "business"], steps=["swipeup:1"], wait=3)

state("state-funding-contract-active", "Business, supply contracts that run", "Hub/ContractsView.swift", "Break",
      "A store save with two contracts: one with a short delivery before and 4 of 6 units in the store, and one for a hot product with Deliver and Break",
      ["-uifx", "store", "-uistate", "contractactive", "-uiroute", "business"], steps=["swipeup:1"], wait=3)

state("state-funding-contract-inbox", "Inbox, a delivery and a hot product", "Model/Inbox.swift", "contract-hot-",
      "A store save with a delivery in 2 days that the stock cannot fill, and a hot product that needs Deliver or Break",
      ["-uifx", "store", "-uistate", "contractactive", "-uiroute", "inbox"], steps=["swipeup:2"], wait=3)

state("state-funding-bulk-offer", "Inventory, Bulk, a bulk contract offer", "Hub/ContractsView.swift", "Bulk contract",
      "A rich save after two sales to the card club: the offer at $35 for each 1,000 cards, with Sign and Decline",
      ["-uifx", "rich", "-uistate", "bulkoffer", "-uiroute", "inventory:bulk"], wait=3)

state("state-funding-bulk-active", "Inventory, Bulk, a bulk contract that runs", "Hub/ContractsView.swift", "Mark all bulk",
      "A rich save with a signed bulk contract: the next pickup, the cards marked, and Mark all bulk and Clear marks",
      ["-uifx", "rich", "-uistate", "bulkactive", "-uiroute", "inventory:bulk"], wait=3)

state("state-funding-bulk-group", "Bulk group, For the bulk buyer", "Inventory/DetailViews.swift", "For the bulk buyer",
      "A rich save with a signed bulk contract: the group page has a For the bulk buyer switch",
      ["-uifx", "rich", "-uistate", "bulkactive", "-uiroute", "bulk"], wait=3)

state("state-funding-overstock-offer", "Business, the overstock buyer's offer", "Hub/ContractsView.swift", "A liquidator wants your dead stock",
      "A store save with dead stock and an offer: the items, the market value, and the three choices with the pay for each",
      ["-uifx", "store", "-uistate", "liquidatoroffer", "-uiroute", "business"], steps=["swipeup:1"], wait=3)

state("state-funding-overstock-pay", "Business, the overstock pay on its way", "Hub/ContractsView.swift", "The liquidator pays",
      "A store save after a pickup: the liquidator pays $640 in 4 days",
      ["-uifx", "store", "-uistate", "liquidatorpay", "-uiroute", "business"], steps=["swipeup:1"], wait=3)

state("state-funding-plug-open", "Gray market, the front button", "Buy/PlugViews.swift", "Take it on a front",
      "A rich save with the plug after 6 clean orders and no open front: each offer has Prepay and Take it on a front",
      ["-uifx", "rich", "-uistate", "plugfrontopen", "-uiroute", "wholesale"], steps=["swipeup:6"], wait=3)

state("state-funding-plug-front", "Gray market, a front that is due", "Buy/PlugViews.swift", "Pay by day",
      "A rich save with the plug after 6 clean orders: the Front rule, and a fronted order with the debt and its due day",
      ["-uifx", "rich", "-uistate", "plugfront", "-uiroute", "wholesale"], steps=["swipeup:9"], wait=3)

state("state-funding-plug-miss", "Gray market, the plug gone after a miss", "Buy/PlugViews.swift", "The plug is gone",
      "A rich save after a missed front: the plug is gone, and the debt stays with a Pay button",
      ["-uifx", "rich", "-uistate", "plugfrontmiss", "-uiroute", "wholesale"], steps=["swipeup:9"], wait=3)

state("state-funding-plug-inbox", "Inbox, a plug front", "Model/Inbox.swift", "Plug front",
      "A rich save with a front due in 5 days: a row in Bills",
      ["-uifx", "rich", "-uistate", "plugfront", "-uiroute", "inbox"], steps=["swipeup:3"], wait=3)

state("state-funding-renew", "Store, the lease offer with Renew 24", "Hub/CardStoreView.swift", "Renew for \\(Balance.leaseRenewLongPeriods) periods",
      "A store save with the landlord's offer in the last days of the term: Accept, Renew 24, Negotiate, Leave",
      ["-uifx", "store", "-uistate", "offer", "-uiroute", "cardStore"], wait=3)
state("state-funding-relief", "Store, the rent relief button", "Hub/CardStoreView.swift", "Ask the landlord for relief",
      "A store save two days before the rent, with a business account that is short",
      ["-uifx", "store", "-uistate", "reliefshort", "-uiroute", "cardStore"], wait=3)

state("state-funding-family-box", "Loans, the Family box", "Hub/LoansView.swift", "familyBox",
      "A rich save with no family loan: the relative by name, the terms, the amount stepper, and Ask",
      ["-uifx", "rich", "-uiroute", "loans"], steps=["swipeup:1"], wait=3)
state("state-funding-family-loan", "Loans, a family loan with a call-back", "Hub/LoansView.swift", "pay any amount",
      "A rich save with a family loan of $2,000 that the relative called back: Pay $100, Pay $500, Pay off",
      ["-uifx", "rich", "-uistate", "familyloan", "-uiroute", "loans"], steps=["swipeup:1"], wait=3)

state("state-funding-advance-offer", "Business, the revenue advance offer", "Hub/BusinessView.swift", "struct AdvanceBox",
      "A store save with 28 days of store sales: the offer from the card processor with the fee, the total, the holdback, and the APR",
      ["-uifx", "store", "-uistate", "advanceoffer", "-uiroute", "business"], steps=["swipeup:1"], wait=3)
state("state-funding-advance-open", "Business, an open revenue advance", "Hub/BusinessView.swift", "Paying early does not lower the total",
      "A store save with a $12,000 advance open: what is left, the holdback, the minimum, Pay and Pay off",
      ["-uifx", "store", "-uistate", "advanceopen", "-uiroute", "business"], steps=["swipeup:1"], wait=3)

state("state-funding-community-box", "Loans, the community loan form", "Hub/LoansView.swift", "Start the private round",
      "A rich save: the amount, the term, the lenders needed and the lenders you have, and the risk",
      ["-uifx", "rich", "-uiroute", "loans"], steps=["swipeup:2"], wait=3)
state("state-funding-community-round", "Loans, a community round that is open", "Hub/LoansView.swift", "lenders joined",
      "A rich save with a private round open: 4 of 17 lenders joined",
      ["-uifx", "rich", "-uistate", "communityround", "-uiroute", "loans"], steps=["swipeup:2"], wait=3)
state("state-funding-community-default", "Loans, a community loan in default", "Hub/LoansView.swift", "In default",
      "A rich save with a community loan in default: no due day, no more community loans",
      ["-uifx", "rich", "-uistate", "communitydefault", "-uiroute", "loans"], steps=["swipeup:1"], wait=3)

state("state-funding-partners-offers", "Business, partner offers", "Hub/BusinessView.swift", "Look for a partner",
      "A store save with two offers for a share of the store: a silent partner and an active partner, with Accept and Decline",
      ["-uifx", "store", "-uistate", "partnersoffer", "-uiroute", "business"], steps=["swipeup:1"], wait=3)
state("state-funding-partners-signed", "Business, partners with an ask", "Hub/BusinessView.swift", "Buy out",
      "A store save with the lease investor, a silent partner, and an active partner with trust and an ask: Accept, Decline, Buy out",
      ["-uifx", "store", "-uistate", "partnerssigned", "-uiroute", "business"], steps=["swipeup:1"], wait=3)
state("state-funding-partners-out", "Business, a partner who wants out", "Hub/BusinessView.swift", "Wants out",
      "A store save with an active partner at trust 0: the buyout is due in 40 days",
      ["-uifx", "store", "-uistate", "partnersout", "-uiroute", "business"], steps=["swipeup:1"], wait=3)
state("state-funding-partners-inbox", "Inbox, partner offers and an ask", "Model/Inbox.swift", "partner-ask-",
      "A store save with an active partner's ask and two offers in the Inbox",
      ["-uifx", "store", "-uistate", "partnerssigned,partnersoffer", "-uiroute", "inbox"], steps=["swipeup:2"], wait=3)

state("state-funding-micro-apply", "Loans, the microloan form", "Hub/BigLoansView.swift", "Button(\"Apply\")",
      "A rich save with a seller's permit and a score of 720: what the fund offers, the limit, the decision time, and Apply",
      ["-uifx", "rich", "-uistate", "microapply", "-uiroute", "loans"], steps=["swipeup:1"], wait=3)
state("state-funding-micro-offer", "Loans, a microloan offer to sign", "Hub/BigLoansView.swift", "Turn it down",
      "A rich save with a microloan offer: the amount, the term, the payment, the rate, the lien, and Sign",
      ["-uifx", "rich", "-uistate", "microoffer", "-uiroute", "loans"], steps=["swipeup:1"], wait=3)
state("state-funding-sba-gaps", "Loans, the SBA checklist with gaps", "Hub/BigLoansView.swift", "store.sbaRequirements",
      "A store save with no history: each SBA requirement with a check mark or the gap",
      ["-uifx", "store", "-uiroute", "loans"], steps=["swipeup:2"], wait=3)
state("state-funding-sba-apply", "Loans, the SBA form", "Hub/BigLoansView.swift", "LoanUse.allCases",
      "A store save with 12 month-end reviews: every requirement met, the use, the limit, and Apply",
      ["-uifx", "store", "-uistate", "sbaapply", "-uiroute", "loans"], steps=["swipeup:2"], wait=3)
state("state-funding-sba-offer", "Loans, an SBA offer to sign", "Hub/BigLoansView.swift", "guaranty fee is",
      "A store save with an SBA offer: the amount, the term, the payment, the rate, the guaranty fee, the lien, and Sign",
      ["-uifx", "store", "-uistate", "sbaoffer", "-uiroute", "loans"], steps=["swipeup:1"], wait=3)
state("state-funding-sba-loan", "Loans, an SBA loan with two missed payments", "Hub/LoansView.swift", "bigLoanNote",
      "A store save with an SBA loan of the business account: the use, the fee, the lien, the guarantee, and 2 missed payments in a row",
      ["-uifx", "store", "-uistate", "sbaloan", "-uiroute", "loans"], steps=["swipeup:1"], wait=3)
state("state-funding-sba-inbox", "Inbox, an SBA offer and a missed payment", "Model/Inbox.swift", "Missed \\(loan.kind",
      "A store save with an SBA offer and an SBA loan with two missed payments: the default step",
      ["-uifx", "store", "-uistate", "sbaoffer,sbaloan", "-uiroute", "inbox"], steps=["swipeup:3", "swipedown:1"], wait=3)

state("state-funding-move-options", "Store, Setup, Move the store", "Hub/StoreMoveView.swift", "Move the store",
      "A store save with $40,000 in the business account: the term, each other location with its rent, build-out, traffic, and the whole cost",
      ["-uifx", "store", "-uistate", "movecash", "-uiroute", "cardStore"], steps=["tap:Setup", "swipeup:4"], wait=3)
state("state-funding-move-takeover", "Store, Setup, a lease takeover", "Hub/StoreMoveView.swift", "Lease takeover until",
      "A store save with a closed rival shop: its space at the mall with key money, half the build-out, and rent 10% lower",
      ["-uifx", "store", "-uistate", "movecash,movetakeover", "-uiroute", "cardStore"], steps=["tap:Setup", "swipeup:4"], wait=3)
state("state-funding-move-building", "Store, after a move", "Hub/CardStoreView.swift", "storeHeader",
      "A store save that moved: the BUILDING tag, the opening tasks, and the new lease",
      ["-uifx", "store", "-uistate", "movecash,moved", "-uiroute", "cardStore"], steps=["tap:Today"], wait=3)
state("state-funding-move-inbox", "Inbox, a move and a takeover", "Model/Inbox.swift", "takeover",
      "A store save with a takeover offer, and a store that moved with its build-out under way",
      ["-uifx", "store", "-uistate", "movecash,movetakeover,moved", "-uiroute", "inbox"], steps=["swipeup:3", "swipedown:1"], wait=3)

# --- Large text pass (accessibility L) ---
for n in ["wallet", "social", "buy", "settings", "go", "calendar", "job", "upgrades", "bank", "car", "market", "messages", "inbox"]:
    add(f"large-{n}", "large", "large", f"{n} at large text", NAV, f"case .{n}", "Rich save, Accessibility L text",
        ["-uifx", "rich", "-uiroute", n], large=True)
add("large-inventory", "large", "large", "inventory at large text", NAV, "case .inventory(let tab)", "Rich save, Accessibility L text",
    ["-uifx", "rich", "-uiroute", "inventory:raw"], large=True)
add("large-cardStore", "large", "large", "cardStore at large text", NAV, "case .cardStore", "Store save, Accessibility L text",
    ["-uifx", "store", "-uiroute", "cardStore"], large=True)
add("large-hub", "large", "large", "the hub at large text", "Hub/HubView.swift", "struct HubView", "Rich save, Accessibility L text",
    ["-uifx", "rich"], large=True)
add("route-hub", "route", "route", "The hub", "Hub/HubView.swift", "struct HubView", "Rich save", ["-uifx", "rich"])

try:
    extra = json.load(open(os.path.join(os.path.dirname(__file__), "extra_entries.json")))
    for e in extra:
        e["src"] = src(*e["src"]) if isinstance(e.get("src"), list) else e.get("src", "?")
        entries.append(e)
except FileNotFoundError:
    pass

EXPECT = {
    "state-sections-away": "~GRADING", "state-sections-scrolled": "~STORE",
    "state-counter-scene": "~CAN ONLY GET ONE",
    "state-rip-pack-sealed": "rip:sealed", "state-rip-pack-opening": "rip:open", "state-rip-pack-summary": "*:summary",
    "state-rip-god-opening": "rip:open", "state-rip-god-summary": "*:summary", "state-rip-hits": "*Hits only. One swipe",
    "state-rip-etb": "~PROMO CARD", "state-rip-live": "LIVE",
    "state-car-vehicles": "*Range left today", "state-job-delivery-ebike": "~Your shift is by e-bike",
    "state-challenge-picker": "sheet:recordMasterSet", "state-fill-review-start": "fill:start", "state-fill-review-end": "fill:end",
    "state-fill-challenge-summary": "~NEW TO THE MASTER SET", "state-fill-offer": "fill:offer", "state-theme-list": "~TAG TEAM GX master set",
    "state-show-table": "~show:table", "state-show-buy": "show:table|buy|-|-", "state-show-sell": "show:table|sell|-|-", "state-show-stash": "~THEIR STASH", "state-keep-card": "~Kept for", "state-show-keep-buyer": "~Grading candidate", "state-show-trade-binder": "~THEIR BINDER", "state-show-trade-binder-card": "~You own", "state-show-stash-rows": "~THEIR STASH", "state-show-setup": "~Stop at your storage unit", "state-shop-ties": "~Stock swap", "state-stock-from-storage": "~Items marked IN STORAGE", "state-back-room": "~Take home all",
    "state-show-trade": "show:table|trade|-|-", "state-show-coin": "*|coin|", "state-show-floor": "~show:floor",
    "state-show-vendor": "*|vendor", "state-show-summary": "~show:summary", "state-show-collection": "show:table|collection|-|-",
    "state-store-leave": "~Pick where to go now", "state-counter": "~show:table", "state-counter-seller": "~show:table",
    "state-stream-pick-show": "Show a card", "state-stream-pick-giveaway": "Give away", "state-stream-pick-rip": "Rip on stream",
    "state-stream-pick-auction": "Auction", "state-stream-pick-buynow": "Buy now", "state-stream-ended": "Stream over",
    "overlay-report-reveal": "~Good morning", "overlay-report-milestones": "~Good morning", "overlay-night": "~Day ",
    "overlay-receipt": "~YOU GOT", "overlay-receipt-loss": "~YOU GOT",
    "state-funding-bizloan": "route:loans", "state-funding-plug-open": "~Take it on a front", "state-funding-plug-front": "~Fronted", "state-funding-plug-miss": "~You owe", "state-funding-plug-inbox": "~Plug front", "state-funding-overstock-offer": "~Decline", "state-funding-overstock-pay": "~The liquidator pays", "state-funding-bulk-offer": "~Sign", "state-funding-bulk-active": "~Mark all bulk", "state-funding-bulk-group": "~For the bulk buyer", "state-funding-contract-offer": "~Sign", "state-funding-contract-active": "~Deliver", "state-funding-contract-inbox": "route:inbox", "state-funding-collector-offer": "~Take the lot at", "state-funding-collector-lot": "~The store owes", "state-funding-collector-inbox": "route:inbox", "state-funding-tab-box": "~Pay the tab", "state-funding-tab-late": "~Put it on the tab", "state-funding-tab-inbox": "route:inbox", "state-funding-secondary-steps": "~6 paid orders", "state-funding-secondary-terms": "~Buy on net terms", "state-funding-secondary-inbox": "route:inbox", "state-funding-inbox": "route:inbox", "state-funding-bills": "route:business", "state-funding-renew": "route:cardStore", "state-funding-family-box": "route:loans", "state-funding-family-loan": "route:loans", "state-funding-advance-offer": "route:business", "state-funding-partners-offers": "route:business", "state-funding-partners-signed": "route:business", "state-funding-partners-out": "route:business", "state-funding-partners-inbox": "route:inbox", "state-funding-community-box": "route:loans", "state-funding-micro-apply": "route:loans", "state-funding-micro-offer": "route:loans", "state-funding-sba-gaps": "route:loans", "state-funding-sba-apply": "route:loans", "state-funding-sba-offer": "route:loans", "state-funding-sba-loan": "route:loans", "state-funding-sba-inbox": "route:inbox", "state-funding-move-options": "route:cardStore", "state-funding-move-takeover": "route:cardStore", "state-funding-move-building": "route:cardStore", "state-funding-move-inbox": "route:inbox", "state-funding-community-round": "route:loans", "state-funding-community-default": "route:loans", "state-funding-advance-open": "route:business", "state-funding-relief": "route:cardStore", "state-contacts-top": "route:contacts", "state-contacts-favors": "route:contacts", "state-contacts-book": "route:contacts",
    "state-messages-contacts": "route:messages", "state-show-watch-table": "~Watch their table",
}
SKIP_IDS = {}
EXPECT.update({"state-floor-runner-shelves": "~Floor runner refills", "state-floor-runner-upgrade": "~Floor runner", "state-floor-runner-report": "~Floor runner put", "state-floor-runner-day": "~Day 1: Floor runner"})
# The expected element of a call site, by the file and the text of its call line. A line number in an ID moves when the file
# changes, so these do not use the ID. The first call site whose text has the needle gets the element.
EXPECT_SITE = [
    ("Hub/GoalsMarketViews.swift", "$stageCard", "Tap to continue"), ("Rip/RipView.swift", "$stopRuleShown", "Most common first"),
    ("Show/ShowDayView.swift", "Bindable(session).reveal", "~You paid"), ("Show/ShowGoodsRows.swift", "$detail", "Done"),
    ("Show/ShowVendorStage.swift", "$trading", "Their items"), ("Show/ShowVendorStage.swift", "$selling", "Dealer quote"),
    ("Stream/StreamView.swift", "$pick", "Show a card"), ("Stream/StreamView.swift", "$buyerCase", "~Rip all"),
    ("Inventory/PokemonBinderViews.swift", "Add \\(spareList.count)", "*One copy of each missing print"),
    ("Buy/StoreRunViews.swift", "item: $rip", "~rip:"), ("Show/ShowDayView.swift", "item: $rip", "~rip:"), ("Stream/StreamView.swift", "item: $rip", "~rip:"),
    ("Show/ShowSetupStage.swift", "$tableOptions", "~HELPER"),
    ("Hub/HubView.swift", "gameOver != nil", "Game over"), ("Hub/HubView.swift", "store.madeIt", "You made it"),
    ("Hub/HubView.swift", "$nav.rip", "~rip:"), ("Hub/HubView.swift", "$nav.showDay", "~show:"),
    ("Hub/HubView.swift", "$nav.encounter", "~show:"), ("Hub/HubView.swift", "$nav.stream", "End"),
    ("Hub/HubView.swift", "$nav.storeRun", "~Leave"), ("Hub/HubView.swift", "store.report", "~Good morning"),
    ("Hub/HubView.swift", "pendingDecision?.kind.title", "Do the interview"), ("Hub/HubView.swift", "meetChoice.map", "~Trade night"),
    # The Break tile also starts with "Break", so the dialog is the "Break into" title. The fixtures have no breakable product yet.
    ("Hub/CardStoreView.swift", "store.breakTitle(breakable)", "~Break into"), ("Inventory/InventoryView.swift", "store.breakTitle(breakable)", "~Break into"),
    ("Inventory/CollectionViews.swift", "Add \\(addCount) cards", "~Add "),
    ("Show/CollectionBuyViews.swift", "$trading", "~Trade $"), ("Show/CollectionBuyViews.swift", "openID.map", "~Buy "),
    ("Show/GoodsDetailSheet.swift", "$open", "Done"),
    ("Social/ShortsViews.swift", "recordFor != nil", "Record & Rip"), ("Social/ShortsViews.swift", "End \\(ending", "~End "),
    ("Buy/BuyViews.swift", "confirm?.title", "Cancel"),
]
for _file, _needle, _expect in EXPECT_SITE:
    _site = next((x for x in sites if x["file"] == _file and _needle in x["text"]), None)
    if _site is None:
        print("STALE SITE (no call site has this text):", _file, _needle)
        continue
    EXPECT[f"{KINDS[_site['call']]}-{os.path.splitext(os.path.basename(_file))[0]}-{_site['line']}"] = _expect
# A key that names no entry is stale: a line number in an ID moved. Fix the key.
_ids = {e["id"] for e in entries}
for _k in list(EXPECT) + list(SKIP_IDS):
    if _k not in _ids:
        print("STALE KEY (no entry has this ID):", _k)
for e in entries:
    if e["id"] in SKIP_IDS:
        e["skip"] = SKIP_IDS[e["id"]]
        continue
    if e["id"] in EXPECT:
        e["expect"] = EXPECT[e["id"]]
    elif "-uisheet" in e["launch"] and not e.get("skip"):
        e["expect"] = "sheet:" + e["launch"][e["launch"].index("-uisheet") + 1]
    elif "-uicover" in e["launch"] and not e.get("skip"):
        e["expect"] = "cover:" + e["launch"][e["launch"].index("-uicover") + 1]

# --- Expected elements: the walker takes a shot only when the expected element is on screen ---
ROUTE_CASE = {"filtered": "inventoryFiltered", "slab": "card", "sealedcase": "sealed"}
view_file = {}
for d, _, files in os.walk(APP):
    for f in files:
        if f.endswith(".swift") and f not in SKIP_FILES:
            for m in re.finditer(r"^\s*(?:private |fileprivate )?struct (\w+)\s*(?:<[^>]*>)?\s*:\s*[\w, .]*View\b", open(os.path.join(d, f), encoding="utf-8").read(), re.M):
                view_file.setdefault(m.group(1), os.path.join(d, f))


def title_of(view):
    """The literal navigation title of a view struct, or None."""
    path = view_file.get(view)
    if not path:
        return None
    text = open(path, encoding="utf-8").read()
    start = text.find(f"struct {view}")
    body = text[start:]
    m = re.search(r'\.navigationTitle\("([^"\\]+)"\)', body)
    return m.group(1) if m else None


def prefix_of(text):
    """A dialog title up to its first interpolation: an exact title, or a label prefix."""
    if "\\(" in text:
        head = text.split("\\(", 1)[0]
        return "~" + head if len(head.strip()) >= 4 else None
    return text or None


for e in entries:
    if e.get("expect") or e.get("skip"):
        continue
    launch = e["launch"]
    if e["group"] in ("route", "large") and "-uiroute" in launch:
        case = launch[launch.index("-uiroute") + 1].split(":")[0]
        e["expect"] = "route:" + ROUTE_CASE.get(case, case)
    elif e["id"] in ("route-hub", "large-hub"):
        e["expect"] = "~End Day"
    elif e["group"] == "dialog":
        t = next((x for x in sites if f"{x['file']}:{x['line']}" == e["src"]), None)
        if t:
            e["expect"] = prefix_of(t["title"])
    elif e["group"] in ("sheet", "cover"):
        t = next((x for x in sites if f"{x['file']}:{x['line']}" == e["src"]), None)
        if t and t["view"] != "?":
            ttl = title_of(t["view"])
            if ttl:
                e["expect"] = ttl

# AppRoute cases: each case name must have a route entry.
nav = open(os.path.join(APP, "App", "AppNav.swift"), encoding="utf-8").read()
enum_body = nav.split("enum AppRoute: Hashable {", 1)[1].split("\n}\n", 1)[0]
route_cases = re.findall(r"^\s+case (\w+)", enum_body, re.M)
route_text = " ".join(e["id"] + " " + " ".join(e["launch"]) for e in entries if e["group"] == "route")
missing_cases = [c for c in route_cases if c not in route_text and c not in ("opportunity", "show")]
by_group = {}
for e in entries:
    by_group[e["group"]] = by_group.get(e["group"], 0) + 1
counts = dict(
    grep={"sheet (.sheet + .popover)": grep_counts.get("sheet", 0) + grep_counts.get("popover", 0),
          "cover (.fullScreenCover)": grep_counts.get("fullScreenCover", 0),
          "dialog (.confirmationDialog + .alert)": grep_counts.get("confirmationDialog", 0) + grep_counts.get("alert", 0),
          "route (AppRoute cases)": len(route_cases)},
    checklist={"sheet (.sheet + .popover)": by_group.get("sheet", 0), "cover (.fullScreenCover)": by_group.get("cover", 0),
               "dialog (.confirmationDialog + .alert)": by_group.get("dialog", 0), "route (AppRoute cases)": by_group.get("route", 0)},
    route_cases_without_entry=missing_cases)
json.dump(counts, open(os.path.join(os.path.dirname(__file__), "counts.json"), "w"), indent=1)
json.dump(entries, open(os.path.join(os.path.dirname(__file__), "checklist.json"), "w"), indent=1)

# --- docs/ui-screens.md ---
out = ["# UI screen checklist", "",
       "This list is the source of the UI walker (`tools/ui-walk`). `build_checklist.py` writes it. Each row is one screen or state.",
       "The walker opens the row with the launch arguments and the steps, then saves a screenshot named by the row ID.",
       "Run the walker with `tools/ui-walk/run.sh`. The coverage report says which rows it reached.", ""]
titles = {"route": "Routes and pages (`AppRoute`)", "sheet": "Sheets", "cover": "Full-screen covers", "dialog": "Dialogs and alerts",
          "overlay": "Overlays and reports", "state": "Extra states (rip, show, stream stages)", "large": "Large text pass"}
out += ["## Call-site counts", "", "| Kind | Call sites in the code | Checklist entries |", "| --- | --- | --- |"]
for k in counts["grep"]:
    out.append(f"| {k} | {counts['grep'][k]} | {counts['checklist'][k]} |")
out += ["", "A sheet, cover, or dialog has one entry per call site. Two call sites that present the same screen keep two entries. The second one says which entry shows the same screen.", ""]
for g in ["route", "sheet", "cover", "dialog", "overlay", "state", "large"]:
    rows = [e for e in entries if e["group"] == g]
    out += [f"## {titles[g]} ({len(rows)})", "", "| ID | Screen | Source | State | Launch and steps |", "| --- | --- | --- | --- | --- |"]
    for e in rows:
        how = " ".join(e["launch"]) + ("; " + ", ".join(e["steps"]) if e.get("steps") else "")
        if e.get("skip"): how = "not wired: " + e["skip"]
        if e.get("note"): how += ". " + e["note"]
        out.append(f"| `{e['id']}` | {e['name']} | `{e['src']}` | {e['state']} | `{how}` |")
    out.append("")
open(os.path.join(ROOT, "docs", "ui-screens.md"), "w").write("\n".join(out))
print(len(entries), "entries")
