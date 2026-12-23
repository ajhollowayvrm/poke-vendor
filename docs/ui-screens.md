# UI screen checklist

This list is the source of the UI walker (`tools/ui-walk`). `build_checklist.py` writes it. Each row is one screen or state.
The walker opens the row with the launch arguments and the steps, then saves a screenshot named by the row ID.
Run the walker with `tools/ui-walk/run.sh`. The coverage report says which rows it reached.

## Call-site counts

| Kind | Call sites in the code | Checklist entries |
| --- | --- | --- |
| sheet (.sheet + .popover) | 82 | 82 |
| cover (.fullScreenCover) | 13 | 13 |
| dialog (.confirmationDialog + .alert) | 42 | 42 |
| route (AppRoute cases) | 51 | 71 |

A sheet, cover, or dialog has one entry per call site. Two call sites that present the same screen keep two entries. The second one says which entry shows the same screen.

## Routes and pages (`AppRoute`) (71)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `route-inventory-sealed` | inventory sealed | `App/AppNav.swift:326` | Rich save, the sealed tab | `-uifx rich -uiroute inventory:sealed` |
| `route-inventory-raw` | inventory raw | `App/AppNav.swift:326` | Rich save, the raw tab | `-uifx rich -uiroute inventory:raw` |
| `route-inventory-slabs` | inventory slabs | `App/AppNav.swift:326` | Rich save, the slabs tab | `-uifx rich -uiroute inventory:slabs` |
| `route-inventory-bulk` | inventory bulk | `App/AppNav.swift:326` | Rich save, the bulk tab | `-uifx rich -uiroute inventory:bulk` |
| `route-inventory-grading` | inventory grading | `App/AppNav.swift:326` | Rich save, the grading tab | `-uifx rich -uiroute inventory:grading` |
| `route-inventoryFiltered` | filtered | `App/AppNav.swift:327` | Rich save, Raw tab with the Listed filter | `-uifx rich -uiroute filtered` |
| `route-inventory-store-place` | inventory raw | `App/AppNav.swift:326` | Rich save with a store, Inventory Store place | `-uifx store -uiroute inventory:raw; tap:~Store` |
| `route-inventory-unit-place` | inventory raw | `App/AppNav.swift:326` | Rich save, Inventory Unit place | `-uifx rich -uiroute inventory:raw; tap:~Unit` |
| `route-collection` | collection | `App/AppNav.swift:328` | Rich save, Collection PC | `-uifx rich -uiroute collection` |
| `route-collection-sets` | collection | `App/AppNav.swift:328` | Rich save, Collection Sets | `-uifx rich -uiroute collection; tap:Sets` |
| `route-collection-display case` | collection | `App/AppNav.swift:328` | Rich save, Collection Display case | `-uifx rich -uiroute collection; tap:Display case` |
| `route-collection-bulk` | collection | `App/AppNav.swift:328` | Rich save, Collection Bulk | `-uifx rich -uiroute collection; tap:Bulk` |
| `route-collection-showcase-store` | collection | `App/AppNav.swift:328` | Store save, Collection Showcase with no case: the Setup tab button | `-uifx store -uiroute collection; tap:Display case` |
| `route-gradeFinder` | gradeFinder | `App/AppNav.swift:330` | Raw cards that could grade a PSA 10, with likely and borderline rows | `-uifx rich -uiroute gradeFinder` |
| `route-gradeFinder-estimate` | gradeFinder estimate | `App/AppNav.swift:330` | The finder with the grade estimate service: every grader and the Black Label tab | `-uifx rich -uiroute gradeFinder:estimate` |
| `route-setPoll` | setPoll | `App/AppNav.swift:329` | A store with a poll and one counter ask | `-uifx store -uiroute setPoll` |
| `route-setPoll-empty` | setPoll empty | `App/AppNav.swift:329` | A store with no poll | `-uifx store -uiroute setPoll:empty` |
| `route-wallet` | wallet | `App/AppNav.swift:331` | Rich save | `-uifx rich -uiroute wallet` |
| `route-activity` | activity | `App/AppNav.swift:334` | Rich save | `-uifx rich -uiroute activity` |
| `route-buy` | buy | `App/AppNav.swift:340` | Rich save | `-uifx rich -uiroute buy` |
| `route-buyLocal` | buyLocal | `App/AppNav.swift:341` | Rich save | `-uifx rich -uiroute buyLocal` |
| `route-social` | social | `App/AppNav.swift:342` | Rich save with an account | `-uifx rich -uiroute social` |
| `route-calendar` | calendar | `App/AppNav.swift:351` | Rich save | `-uifx rich -uiroute calendar` |
| `route-contacts` | contacts | `App/AppNav.swift:353` | Rich save, regular contacts | `-uifx rich -uiroute contacts` |
| `route-settings` | settings | `App/AppNav.swift:355` | Rich save | `-uifx rich -uiroute settings` |
| `route-job` | job | `App/AppNav.swift:356` | Rich save, no job | `-uifx rich -uiroute job` |
| `route-upgrades` | upgrades | `App/AppNav.swift:357` | Rich save | `-uifx rich -uiroute upgrades` |
| `route-wholesale` | wholesale | `App/AppNav.swift:358` | Rich save | `-uifx rich -uiroute wholesale` |
| `route-chainSites` | chainSites | `App/AppNav.swift:359` | Rich save | `-uifx rich -uiroute chainSites` |
| `route-caseSplits` | caseSplits | `App/AppNav.swift:360` | Rich save with a split invite | `-uifx rich -uiroute caseSplits` |
| `route-supplies` | supplies | `App/AppNav.swift:362` | Rich save | `-uifx rich -uiroute supplies` |
| `route-loans` | loans | `App/AppNav.swift:363` | Rich save | `-uifx rich -uiroute loans` |
| `route-market` | market | `App/AppNav.swift:333` | Rich save | `-uifx rich -uiroute market` |
| `route-goals` | goals | `App/AppNav.swift:337` | Rich save | `-uifx rich -uiroute goals` |
| `route-messages` | messages | `App/AppNav.swift:338` | Rich save with three messages | `-uifx rich -uiroute messages` |
| `route-inbox` | inbox | `App/AppNav.swift:339` | Rich save with messages, offers, and a listing that ends soon | `-uifx rich -uiroute inbox` |
| `route-vending` | vending | `App/AppNav.swift:336` | Rich save with one machine | `-uifx rich -uiroute vending` |
| `route-shipQueue` | shipQueue | `App/AppNav.swift:364` | Rich save | `-uifx rich -uiroute shipQueue` |
| `route-callouts` | callouts | `App/AppNav.swift:365` | Rich save | `-uifx rich -uiroute callouts` |
| `route-marketCalls` | marketCalls | `App/AppNav.swift:366` | Rich save | `-uifx rich -uiroute marketCalls` |
| `route-auctions` | auctions | `App/AppNav.swift:369` | Rich save | `-uifx rich -uiroute auctions` |
| `route-storage` | storage | `App/AppNav.swift:370` | Rich save | `-uifx rich -uiroute storage` |
| `route-go` | go | `App/AppNav.swift:337` | Rich save | `-uifx rich -uiroute go` |
| `route-rentals` | rentals | `App/AppNav.swift:372` | Rich save | `-uifx rich -uiroute rentals` |
| `route-car` | car | `App/AppNav.swift:345` | Rich save with a used car | `-uifx rich -uiroute car` |
| `route-bank` | bank | `App/AppNav.swift:376` | Rich save | `-uifx rich -uiroute bank` |
| `route-cardStore` | cardStore | `App/AppNav.swift:361` | Store save | `-uifx store -uiroute cardStore` |
| `route-business` | business | `App/AppNav.swift:373` | Store save with a business account | `-uifx store -uiroute business` |
| `route-storage-shiporder` | storage with an order to ship | `App/AppNav.swift:370` | Rich save, a sold order in the unit | `-uifx rich -uistate shiporder -uiroute storage` |
| `route-marketing` | marketing | `App/AppNav.swift:333` | Store save | `-uifx store -uiroute marketing` |
| `route-walletStore` | walletStore | `App/AppNav.swift:332` | Store save, staff to pay and no business cash | `-uifx store -uistate nowages -uiroute walletStore` |
| `route-masterSet` | masterSet | `App/AppNav.swift:348` | Rich save with a started master set | `-uifx rich -uiroute masterSet` |
| `route-pokemonBinder` | pokemonBinder | `App/AppNav.swift:349` | Series save with a Pokémon binder | `-uifx series -uiroute pokemonBinder` |
| `route-themeBinder` | themeBinder | `App/AppNav.swift:350` | Themes save with the TAG TEAM GX binder | `-uifx themes -uiroute themeBinder` |
| `route-card` | card | `App/AppNav.swift:345` | Rich save, a raw card | `-uifx rich -uiroute card` |
| `route-slab` | slab | `App/AppNav.swift:345` | Rich save, a slab | `-uifx rich -uiroute slab` |
| `route-sealed` | sealed | `App/AppNav.swift:346` | Rich save, a sealed item | `-uifx rich -uiroute sealed` |
| `route-bulk` | bulk | `App/AppNav.swift:347` | Rich save, a bulk group | `-uifx rich -uiroute bulk` |
| `route-store-amazon` | store amazon | `App/AppNav.swift:343` | Rich save, the amazon storefront | `-uifx rich -uiroute store:amazon` |
| `route-store-ebay` | store ebay | `App/AppNav.swift:343` | Rich save, the ebay storefront | `-uifx rich -uiroute store:ebay` |
| `route-store-facebook` | store facebook | `App/AppNav.swift:343` | Rich save, the facebook storefront | `-uifx rich -uiroute store:facebook` |
| `route-store-reseller` | store reseller | `App/AppNav.swift:343` | Rich save, the reseller storefront | `-uifx rich -uiroute store:reseller` |
| `route-store-pokemon` | store pokemon | `App/AppNav.swift:343` | Rich save, the pokemon storefront | `-uifx rich -uiroute store:pokemon` |
| `route-shop-castle` | shop castle | `App/AppNav.swift:344` | Rich save, the castle shop | `-uifx rich -uiroute shop:castle` |
| `route-shop-topDeck` | shop topDeck | `App/AppNav.swift:344` | Rich save, the topDeck shop | `-uifx rich -uiroute shop:topDeck` |
| `route-auctions-selling` | auctions selling | `App/AppNav.swift:369` | Rich save | `-uifx rich -uiroute auctions; tap:Selling` |
| `route-auctions-ebay` | auctions ebay | `App/AppNav.swift:369` | Rich save | `-uifx rich -uiroute auctions; tap:eBay` |
| `route-auctions-houses` | auctions houses | `App/AppNav.swift:369` | Rich save | `-uifx rich -uiroute auctions; tap:Houses` |
| `route-sponsors` | Sponsor directory | `App/AppNav.swift:367` | Standing, an open deal, and a pitch that waits | `-uifx rich -uistate sponsors,sponsorpitch -uiroute sponsors` |
| `route-sponsor` | Sponsor detail with a pitch | `App/AppNav.swift:368` | A sealed shop with a history and an open pitch | `-uifx rich -uistate sponsors,sponsorpitch -uiroute sponsor:casecrackersupply` |
| `route-hub` | The hub | `Hub/HubView.swift:4` | Rich save | `-uifx rich` |

## Sheets (82)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `sheet-StoreRunViews-653` | ConsignSheet | `Buy/StoreRunViews.swift:653` | Call site sheet. | `-uifx rich -uisheet consign` |
| `sheet-AuctionsView-62` | BidSheet | `Hub/AuctionsView.swift:62` | Call site sheet. | `-uifx rich -uisheet bid` |
| `sheet-AuctionsView-63` | AuctionConsignManySheet | `Hub/AuctionsView.swift:63` | Call site sheet. | `-uifx rich -uisheet consignMany` |
| `sheet-CardStoreView-106` | StockShelvesSheet | `Hub/CardStoreView.swift:106` | Call site sheet. | `-uifx store -uisheet stockShelves` |
| `sheet-CardStoreView-120` | SellSheet | `Hub/CardStoreView.swift:120` | Call site sheet. | `-uifx store -uisheet sell` |
| `sheet-CardStoreView-121` | CaseOpenSheet | `Hub/CardStoreView.swift:121` | Call site sheet. | `-uifx store -uisheet caseOpen` |
| `sheet-CardStoreView-122` | GradeSheet | `Hub/CardStoreView.swift:122` | Call site sheet. | `-uifx store -uiroute cardStore; tap:Shelves, tap:Select, tap:shelfPickAll, tap:~Grade` |
| `sheet-ContactsView-30` | AddWantSheet | `Hub/ContactsView.swift:30` | Call site sheet. | `-uifx rich -uisheet addWant` |
| `sheet-GettingAroundView-29` | CarBuySheet | `Hub/GettingAroundView.swift:29` | Call site sheet. | `-uifx rich -uisheet carBuy` |
| `sheet-GettingAroundView-30` | VehicleBuySheet | `Hub/GettingAroundView.swift:30` | Call site sheet. | `-uifx rich -uisheet vehicleBuy` |
| `sheet-GoView-62` | CampView | `Hub/GoView.swift:62` | Call site sheet. | `-uifx rich -uisheet camp` |
| `sheet-HubView-163` | StreamSetupView | `Hub/HubView.swift:163` | Call site sheet. | `-uifx rich -uisheet streamSetup` |
| `sheet-HubView-186` | ? | `Hub/HubView.swift:186` | Call site sheet. | `-reveal` |
| `sheet-HubView-191` | ? | `Hub/HubView.swift:191` | Call site sheet. Same screen as `sheet-HubView-186`. | `-uifx rich -uisheet bills. Same screen as `sheet-HubView-186`.` |
| `sheet-HubView-201` | CampView | `Hub/HubView.swift:201` | Call site sheet. Same screen as `sheet-GoView-62`. | `-uifx rich -uisheet camp. Same screen as `sheet-GoView-62`.` |
| `sheet-HubView-938` | DailySceneSheet | `Hub/HubView.swift:938` | Call site sheet. | `-uifx rich -uisheet dailyScene` |
| `sheet-IntroSheet-25` | IntroSheet | `Hub/IntroSheet.swift:25` | Call site sheet. | `-uifx rich -uistate contacts -uisheet introduction` |
| `sheet-MessagesView-169` | AskContactSheet | `Hub/MessagesView.swift:169` | Call site sheet. | `-uifx rich -uistate contacts -uisheet askContact` |
| `sheet-RentalViews-71` | RentalStockSheet | `Hub/RentalViews.swift:71` | Call site sheet. | `-uifx rich -uisheet rentalStock` |
| `sheet-SettingsView-145` | StopRuleSheet | `Hub/SettingsView.swift:145` | Call site sheet. | `-uifx rich -uisheet stopRule` |
| `sheet-VendingViews-34` | PlaceMachineSheet | `Hub/VendingViews.swift:34` | Call site sheet. | `-uifx rich -uisheet placeMachine` |
| `sheet-VendingViews-35` | RestockSheet | `Hub/VendingViews.swift:35` | Call site sheet. | `-uifx rich -uisheet restock` |
| `sheet-CollectionViews-165` | ? | `Inventory/CollectionViews.swift:165` | Call site sheet. Same screen as `sheet-HubView-186`. | `-uifx rich -uisheet startMasterSet. Same screen as `sheet-HubView-186`.` |
| `sheet-CollectionViews-171` | ? | `Inventory/CollectionViews.swift:171` | Call site sheet. Same screen as `sheet-HubView-186`. | `-uifx rich -uisheet startMasterSet. Same screen as `sheet-HubView-186`.` |
| `sheet-CollectionViews-177` | ? | `Inventory/CollectionViews.swift:177` | Call site sheet. Same screen as `sheet-HubView-186`. | `-uifx rich -uisheet startMasterSet. Same screen as `sheet-HubView-186`.` |
| `sheet-CostViews-36` | OwnedSheet | `Inventory/CostViews.swift:36` | Call site sheet. | `not wired: no fixture or tap path yet` |
| `sheet-DetailViews-201` | SellSheet | `Inventory/DetailViews.swift:201` | Call site sheet. Same screen as `sheet-CardStoreView-120`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-120`.` |
| `sheet-DetailViews-402` | SellSheet | `Inventory/DetailViews.swift:402` | Call site sheet. Same screen as `sheet-CardStoreView-120`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-120`.` |
| `sheet-DetailViews-403` | GradeSheet | `Inventory/DetailViews.swift:403` | Call site sheet. Same screen as `sheet-CardStoreView-122`. | `-uifx rich -uisheet grade. Same screen as `sheet-CardStoreView-122`.` |
| `sheet-DetailViews-404` | LotSheet | `Inventory/DetailViews.swift:404` | Call site sheet. | `-uifx rich -uisheet lot` |
| `sheet-DetailViews-405` | MoveSheet | `Inventory/DetailViews.swift:405` | Call site sheet. | `-uifx rich -uiroute card -opensheet move` |
| `sheet-DetailViews-406` | NewPostSheet | `Inventory/DetailViews.swift:406` | Call site sheet. | `-uifx rich -uisheet newPost` |
| `sheet-DetailViews-407` | AuctionConsignSheet | `Inventory/DetailViews.swift:407` | Call site sheet. | `-uifx rich -uisheet consignAuction` |
| `sheet-DetailViews-807` | AuctionConsignSheet | `Inventory/DetailViews.swift:807` | Call site sheet. Same screen as `sheet-DetailViews-407`. | `-uifx rich -uisheet consignAuction. Same screen as `sheet-DetailViews-407`.` |
| `sheet-DetailViews-817` | SellSheet | `Inventory/DetailViews.swift:817` | Call site sheet. Same screen as `sheet-CardStoreView-120`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-120`.` |
| `sheet-DetailViews-818` | LotSheet | `Inventory/DetailViews.swift:818` | Call site sheet. Same screen as `sheet-DetailViews-404`. | `-uifx rich -uisheet lot. Same screen as `sheet-DetailViews-404`.` |
| `sheet-DetailViews-819` | CaseSplitSheet | `Inventory/DetailViews.swift:819` | Call site sheet. | `not wired: the case split needs a case in the back room of the store, and the store fixture has none` |
| `sheet-DetailViews-820` | MoveSheet | `Inventory/DetailViews.swift:820` | Call site sheet. Same screen as `sheet-DetailViews-405`. | `-uifx rich -uiroute card -opensheet move. Same screen as `sheet-DetailViews-405`.` |
| `sheet-DetailViews-821` | CaseOpenSheet | `Inventory/DetailViews.swift:821` | Call site sheet. Same screen as `sheet-CardStoreView-121`. | `-uifx rich -uisheet caseOpen. Same screen as `sheet-CardStoreView-121`.` |
| `sheet-InventoryView-349` | SellSheet | `Inventory/InventoryView.swift:349` | Call site sheet. Same screen as `sheet-CardStoreView-120`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-120`.` |
| `sheet-InventoryView-352` | GradeSheet | `Inventory/InventoryView.swift:352` | Call site sheet. Same screen as `sheet-CardStoreView-122`. | `-uifx rich -uisheet grade. Same screen as `sheet-CardStoreView-122`.` |
| `sheet-InventoryView-355` | LotSheet | `Inventory/InventoryView.swift:355` | Call site sheet. Same screen as `sheet-DetailViews-404`. | `-uifx rich -uisheet lot. Same screen as `sheet-DetailViews-404`.` |
| `sheet-InventoryView-358` | CaseOpenSheet | `Inventory/InventoryView.swift:358` | Call site sheet. Same screen as `sheet-CardStoreView-121`. | `-uifx rich -uisheet caseOpen. Same screen as `sheet-CardStoreView-121`.` |
| `sheet-InventoryView-359` | CaseSplitSheet | `Inventory/InventoryView.swift:359` | Call site sheet. Same screen as `sheet-DetailViews-819`. | `not wired: the case split needs a case in the back room of the store, and the store fixture has none. Same screen as `sheet-DetailViews-819`.` |
| `sheet-InventoryView-367` | MoveSheet | `Inventory/InventoryView.swift:367` | Call site sheet. Same screen as `sheet-DetailViews-405`. | `-uifx rich -uiroute card -opensheet move. Same screen as `sheet-DetailViews-405`.` |
| `sheet-LookInsideSheet-161` | LookInsideSheet | `Inventory/LookInsideSheet.swift:161` | Call site sheet. | `-uifx rich -uisheet lookInside` |
| `sheet-MoveViews-194` | MoveSheet | `Inventory/MoveViews.swift:194` | Call site sheet. Same screen as `sheet-DetailViews-405`. | `-uifx rich -uiroute card -opensheet move. Same screen as `sheet-DetailViews-405`.` |
| `sheet-MoveViews-195` | CaseSplitSheet | `Inventory/MoveViews.swift:195` | Call site sheet. Same screen as `sheet-DetailViews-819`. | `not wired: the case split needs a case in the back room of the store, and the store fixture has none. Same screen as `sheet-DetailViews-819`.` |
| `sheet-OfferLotViews-54` | CounterSheet | `Inventory/OfferLotViews.swift:54` | Call site sheet. | `-uifx rich -uisheet counter` |
| `sheet-SetPollViews-128` | PollSetupSheet | `Inventory/SetPollViews.swift:128` | Call site sheet. | `-uifx store -uiroute setPoll:empty; tap:~Put out a new poll` |
| `sheet-SetPollViews-129` | MoveSheet | `Inventory/SetPollViews.swift:129` | Call site sheet. Same screen as `sheet-DetailViews-405`. | `-uifx rich -uiroute card -opensheet move. Same screen as `sheet-DetailViews-405`.` |
| `sheet-SetPollViews-130` | CaseSplitSheet | `Inventory/SetPollViews.swift:130` | Call site sheet. Same screen as `sheet-DetailViews-819`. | `not wired: the case split needs a case in the back room of the store, and the store fixture has none. Same screen as `sheet-DetailViews-819`.` |
| `sheet-RipView-428` | ? | `Rip/RipView.swift:428` | Call site sheet. Same screen as `sheet-HubView-186`. | `-uifx rich -uirip pack; wait:2, tap:Stop rule. Same screen as `sheet-HubView-186`.` |
| `sheet-UnboxView-61` | PromoInfoSheet | `Rip/UnboxView.swift:61` | Call site sheet. | `-uifx rich -uisheet promoInfo` |
| `sheet-CollectionBuyViews-109` | CollectionTradeSheet | `Show/CollectionBuyViews.swift:109` | Call site sheet. | `-uifx rich -uishow collection; tap:Offer a trade from your table` |
| `sheet-CollectionBuyViews-339` | EbayLotSheet | `Show/CollectionBuyViews.swift:339` | Call site sheet. | `-uifx rich -uiroute store:ebay -openlot` |
| `sheet-CounterEventViews-301` | AskContactSheet | `Show/CounterEventViews.swift:301` | Call site sheet. Same screen as `sheet-MessagesView-169`. | `-uifx rich -uistate contacts -uisheet askContact. Same screen as `sheet-MessagesView-169`.` |
| `sheet-GoodsDetailSheet-225` | GoodsDetailSheet | `Show/GoodsDetailSheet.swift:225` | Call site sheet. | `-uifx rich -uishow sell; tapat:0.5,0.36` |
| `sheet-NewItemsViews-29` | NewItemsSheet | `Show/NewItemsViews.swift:29` | Call site sheet. | `not wired: needs an active show with a buyer, a vendor, or a trade, and a tap path that the walker does not have yet` |
| `sheet-ShowDayView-64` | MysteryRevealView | `Show/ShowDayView.swift:64` | Call site sheet. | `-uifx rich -uishow mystery` |
| `sheet-ShowFloorStage-76` | GradingBoothSheet | `Show/ShowFloorStage.swift:76` | Call site sheet. | `-uifx rich -uishow floor; tap:~PSA grading booth` |
| `sheet-ShowGoodsRows-68` | GoodsDetailSheet | `Show/ShowGoodsRows.swift:68` | Call site sheet. Same screen as `sheet-GoodsDetailSheet-225`. | `-uifx rich -uishow vendor carddetail. Same screen as `sheet-GoodsDetailSheet-225`.` |
| `sheet-ShowSetupStage-102` | tableOptionsSheet | `Show/ShowSetupStage.swift:102` | Call site sheet. | `-uifx rich -uishow setup; tap:~Table options` |
| `sheet-ShowTableStage-408` | PackageOfferSheet | `Show/ShowTableStage.swift:408` | Call site sheet. | `-uifx store -uishow package; tap:Offer trade + cash` |
| `sheet-ShowVendorStage-177` | VendorTradeSheet | `Show/ShowVendorStage.swift:177` | Call site sheet. | `-uifx rich -uishow vendor tradesheet` |
| `sheet-ShowVendorStage-178` | VendorSellSheet | `Show/ShowVendorStage.swift:178` | Call site sheet. | `-uifx rich -uishow vendor; tap:~Sell to` |
| `sheet-CalloutViews-86` | CalloutReplySheet | `Social/CalloutViews.swift:86` | Call site sheet. | `-uifx rich -uisheet calloutReply` |
| `sheet-EpisodeGiveawayViews-46` | EpisodeGiveawaySheet | `Social/EpisodeGiveawayViews.swift:46` | Call site sheet. | `-uifx rich -uistate episodegiveaway -uiroute social; tap:Post the giveaway` |
| `sheet-MarketCallsView-42` | MakeCallSheet | `Social/MarketCallsView.swift:42` | Call site sheet. | `-uifx rich -uisheet makeCall` |
| `sheet-MarketCallsView-43` | CallSearchSheet | `Social/MarketCallsView.swift:43` | Call site sheet. | `-uifx rich -uisheet callSearch` |
| `sheet-MarketCallsView-44` | ? | `Social/MarketCallsView.swift:44` | Call site sheet. Same screen as `sheet-HubView-186`. | `-uifx rich -uistate calls -uiroute marketCalls; tap:Post a victory lap. Same screen as `sheet-HubView-186`.` |
| `sheet-MarketCallsView-369` | MakeCallSheet | `Social/MarketCallsView.swift:369` | Call site sheet. Same screen as `sheet-MarketCallsView-42`. | `-uifx rich -uisheet makeCall. Same screen as `sheet-MarketCallsView-42`.` |
| `sheet-ShortsViews-58` | StartSeriesSheet | `Social/ShortsViews.swift:58` | Call site sheet. | `-uifx rich -uisheet startSeries` |
| `sheet-ShortsViews-59` | PokedexSheet | `Social/ShortsViews.swift:59` | Call site sheet. | `-uifx series -uisheet pokedex` |
| `sheet-ShortsViews-60` | PokemonSetSheet | `Social/ShortsViews.swift:60` | Call site sheet. | `-uifx series -uisheet pokemonSet` |
| `sheet-ShortsViews-61` | CoolKeepSheet | `Social/ShortsViews.swift:61` | Call site sheet. | `-uifx rich -uisheet coolKeep` |
| `sheet-ShortsViews-63` | ? | `Social/ShortsViews.swift:63` | Call site sheet. Same screen as `sheet-HubView-186`. | `-uifx series -uiroute social; tap:~Record. Same screen as `sheet-HubView-186`.` |
| `sheet-SocialViews-66` | NewPostSheet | `Social/SocialViews.swift:66` | Call site sheet. Same screen as `sheet-DetailViews-406`. | `-uifx rich -uisheet newPost. Same screen as `sheet-DetailViews-406`.` |
| `sheet-SocialViews-67` | StreamSetupView | `Social/SocialViews.swift:67` | Call site sheet. Same screen as `sheet-HubView-163`. | `-uifx rich -uisheet streamSetup. Same screen as `sheet-HubView-163`.` |
| `sheet-SponsorViews-29` | MysteryRevealView | `Social/SponsorViews.swift:29` | Call site sheet. Same screen as `sheet-ShowDayView-64`. | `-uifx rich -uistate sponsors -uiroute social; swipeup:3, tap:Open, wait:5. Same screen as `sheet-ShowDayView-64`.` |
| `sheet-StreamView-49` | ? | `Stream/StreamView.swift:49` | Call site sheet. Same screen as `sheet-HubView-186`. | `-uifx rich -uistream; tap:Show a card. Same screen as `sheet-HubView-186`.` |
| `sheet-StreamView-110` | ? | `Stream/StreamView.swift:110` | Call site sheet. Same screen as `sheet-HubView-186`. | `-uifx rich -uistream ship; tap:Rip for Jess. Same screen as `sheet-HubView-186`.` |

## Full-screen covers (13)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `cover-StoreRunViews-252` | RipView | `Buy/StoreRunViews.swift:252` | Call site fullScreenCover. | `-run -uiinnerrip` |
| `cover-GoalsMarketViews-380` | GradeRevealStage | `Hub/GoalsMarketViews.swift:380` | Call site fullScreenCover. | `-reveal stage 0` |
| `cover-HubView-119` | ? | `Hub/HubView.swift:119` | Call site fullScreenCover. | `-demo` |
| `cover-HubView-124` | ShowDayView | `Hub/HubView.swift:124` | Call site fullScreenCover. | `-show local` |
| `cover-HubView-148` | ? | `Hub/HubView.swift:148` | Call site fullScreenCover. Same screen as `cover-HubView-119`. | `-auction. Same screen as `cover-HubView-119`.` |
| `cover-HubView-153` | ShowDayView | `Hub/HubView.swift:153` | Call site fullScreenCover. Same screen as `cover-HubView-124`. | `-browse. Same screen as `cover-HubView-124`.` |
| `cover-HubView-159` | StreamView | `Hub/HubView.swift:159` | Call site fullScreenCover. | `-uifx rich -uistream` |
| `cover-HubView-166` | ? | `Hub/HubView.swift:166` | Call site fullScreenCover. Same screen as `cover-HubView-119`. | `-run. Same screen as `cover-HubView-119`.` |
| `cover-HubView-209` | GameOverView | `Hub/HubView.swift:209` | Call site fullScreenCover. | `-uifx rich -uicover gameOver` |
| `cover-HubView-212` | MadeItView | `Hub/HubView.swift:212` | Call site fullScreenCover. | `-uifx rich -uicover madeIt` |
| `cover-ShowDayView-65` | RipView | `Show/ShowDayView.swift:65` | Call site fullScreenCover. Same screen as `cover-StoreRunViews-252`. | `-uifx rich -uishow table -uiinnerrip. Same screen as `cover-StoreRunViews-252`.` |
| `cover-ShortsViews-62` | WheelSpinView | `Social/ShortsViews.swift:62` | Call site fullScreenCover. | `-uifx series -uicover wheelSpin` |
| `cover-StreamView-74` | RipView | `Stream/StreamView.swift:74` | Call site fullScreenCover. Same screen as `cover-StoreRunViews-252`. | `-uifx rich -uistream -uiinnerrip. Same screen as `cover-StoreRunViews-252`.` |

## Dialogs and alerts (42)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `dialog-BuyViews-159` | ? | `Buy/BuyViews.swift:159` | Call site confirmationDialog. | `-uifx rich -uiroute store:amazon; tap:offerBuy` |
| `dialog-PlugViews-52` | Prepay the plug? | `Buy/PlugViews.swift:52` | Call site confirmationDialog. | `-uifx rich -uiroute plug; tap:plugPrepay` |
| `dialog-WholesaleViews-235` | Join this split? | `Buy/WholesaleViews.swift:235` | Call site confirmationDialog. | `-uifx rich -uiroute caseSplits; tap:~Take` |
| `dialog-CardStoreView-123` | ? | `Hub/CardStoreView.swift:123` | Call site confirmationDialog. | `not wired: no fixture or tap path yet` |
| `dialog-CardStoreView-132` | Sign the lease? | `Hub/CardStoreView.swift:132` | Call site confirmationDialog. | `-uifx rich -uiroute cardStore; tap:~Sign the lease` |
| `dialog-CardStoreView-141` | Close the store? | `Hub/CardStoreView.swift:141` | Call site confirmationDialog. | `-uifx store -uistate offer -uiroute cardStore; tap:Leave` |
| `dialog-CardStoreView-528` | Where do these go? | `Hub/CardStoreView.swift:528` | Call site confirmationDialog. | `-uifx store -uistate mixedstock -uiroute cardStore; tap:Shelves, tap:~List all` |
| `dialog-CardStoreView-621` | ? | `Hub/CardStoreView.swift:621` | Call site confirmationDialog. | `-uifx store -uiroute cardStore; tap:Shelves, tap:Select, tap:shelfPickAll, tap:~Break` |
| `dialog-CardStoreView-938` | Close today and lock up? | `Hub/CardStoreView.swift:938` | Call site confirmationDialog. | `-uifx store -uistate shift -uiday 0 -uiroute cardStore; tap:Staff, tap:Monday open` |
| `dialog-ContactsView-349` | Remove \(contact.name) from the book? | `Hub/ContactsView.swift:349` | Call site confirmationDialog. | `-uifx rich -uiroute contacts; tap:Remove from the book` |
| `dialog-GettingAroundView-87` | Scrap your \(car.tier.name.lowercased()) for \(money(p.scrap))? | `Hub/GettingAroundView.swift:87` | Call site confirmationDialog. | `-uifx rich -uistate brokencar -uiroute car; tap:~Scrap` |
| `dialog-GettingAroundView-104` | Sell your \(car.tier.name.lowercased()) for \(money(store.carSaleValue))? | `Hub/GettingAroundView.swift:104` | Call site confirmationDialog. | `-uifx rich -uiroute car; tap:~Sell the car` |
| `dialog-GettingAroundView-227` | Scrap your \(kind.word) for \(money(p.scrap))? | `Hub/GettingAroundView.swift:227` | Call site confirmationDialog. | `-uifx rich -uistate brokenmoped -uiroute car; tap:~Scrap` |
| `dialog-GettingAroundView-245` | Sell your \(kind.word) for \(money(store.vehicleSaleValue(vehicle)))? | `Hub/GettingAroundView.swift:245` | Call site confirmationDialog. | `-uifx rich -uistate moped -uiroute car; tap:~Sell ·` |
| `dialog-GoView-63` | ? | `Hub/GoView.swift:63` | Call site confirmationDialog. | `-uifx rich -uiroute go -uiday 3; tap:~League night` |
| `dialog-GoView-72` | Flea market | `Hub/GoView.swift:72` | Call site confirmationDialog. | `-uifx rich -uiroute go -uiday 5; tap:~Flea market` |
| `dialog-HubView-322` | ? | `Hub/HubView.swift:322` | Call site confirmationDialog. | `-uifx store -uistate decision; tap:*If you wait` |
| `dialog-HubView-1038` | Lock up \(shop.name) today? | `Hub/HubView.swift:1038` | Call site confirmationDialog. | `-uifx store -uistate shift; tap:Lock up today` |
| `dialog-HubView-1077` | ? | `Hub/HubView.swift:1077` | Call site confirmationDialog. | `-uifx rich -uiday 2; tap:~Trade night` |
| `dialog-HubView-1100` | Flea market | `Hub/HubView.swift:1100` | Call site confirmationDialog. | `-uifx rich -uiday 5; tap:~Flea market` |
| `dialog-JobView-25` | Quit your job? | `Hub/JobView.swift:25` | Call site confirmationDialog. | `-uifx rich -uiroute job -uijob; tap:Quit` |
| `dialog-RentalViews-194` | End the rental at \(endSpot?.title ??  | `Hub/RentalViews.swift:194` | Call site confirmationDialog. | `-uifx rich -uistate rental -uiroute rentals; tap:End the rental` |
| `dialog-SettingsView-133` | Reset your save? | `Hub/SettingsView.swift:133` | Call site confirmationDialog. | `-uifx rich -uiroute settings; tap:Reset save` |
| `dialog-StorageView-116` | End the rental? | `Hub/StorageView.swift:116` | Call site confirmationDialog. | `-uifx rich -uiroute storage; tap:End the rental` |
| `dialog-CollectionViews-363` | Add \(addCount) cards to the binder? | `Inventory/CollectionViews.swift:363` | Call site confirmationDialog. | `-uifx rich -uiroute masterSet; tap:~Add all` |
| `dialog-CollectionViews-409` | Stop the \(SetLibrary.set(slug).name) master set? | `Inventory/CollectionViews.swift:409` | Call site confirmationDialog. | `-uifx rich -uiroute masterSet -uistopset` |
| `dialog-DetailViews-886` | Open the case? | `Inventory/DetailViews.swift:886` | Call site confirmationDialog. | `-uifx rich -uiroute premiumcase; tap:openCase` |
| `dialog-InventoryView-360` | Open the case? | `Inventory/InventoryView.swift:360` | Call site confirmationDialog. | `-uifx rich -uiroute inventory:sealed; tap:~Open · loses` |
| `dialog-InventoryView-457` | Open all cases? | `Inventory/InventoryView.swift:457` | Call site confirmationDialog. | `-uifx rich -uiroute inventory:sealed; tap:Open all cases` |
| `dialog-InventoryView-474` | Move \(losers.count) card\(losers.count == 1 ?  | `Inventory/InventoryView.swift:474` | Call site confirmationDialog. | `-uifx rich -uiroute inventory:raw; tap:~Send` |
| `dialog-InventoryView-1291` | Record for which challenge? | `Inventory/InventoryView.swift:1291` | Call site confirmationDialog. | `-uifx series -uiroute pepack; tap:Record & Rip` |
| `dialog-InventoryView-1344` | Crack this slab? | `Inventory/InventoryView.swift:1344` | Call site confirmationDialog. | `-uifx rich -uiroute slab; tap:Crack` |
| `dialog-InventoryView-1379` | ? | `Inventory/InventoryView.swift:1379` | Call site confirmationDialog. | `-uifx rich -uiroute sealed; tap:Break` |
| `dialog-InventoryView-1433` | Protect \(ids.count == 1 ?  | `Inventory/InventoryView.swift:1433` | Call site confirmationDialog. | `-uifx rich -uiroute card; tap:Protect` |
| `dialog-PokemonBinderViews-135` | Add \(spareList.count) cards to the binder? | `Inventory/PokemonBinderViews.swift:135` | Call site confirmationDialog. | `-uifx series -uiroute pokemonBinder; tap:~Add all` |
| `dialog-PokemonBinderViews-158` | Stop the \(store.binderName(ref))? | `Inventory/PokemonBinderViews.swift:158` | Call site confirmationDialog. | `-uifx series -uiroute pokemonBinder; swipeup:60, tap:Stop this master set` |
| `dialog-RipView-418` | Palm the \(palmAsk?.name ??  | `Rip/RipView.swift:418` | Call site confirmationDialog. | `-uifx rich -uirip ship -sir -demo 2; wait:6, tap:Palm it` |
| `dialog-CalloutViews-204` | Call out \(target.flatMap { store.rival($0)?.name } ??  | `Social/CalloutViews.swift:204` | Call site confirmationDialog. | `-uifx rich -uistate rival -uiroute callouts; tap:Call out` |
| `dialog-EpisodeGiveawayViews-39` | Keep everything? | `Social/EpisodeGiveawayViews.swift:39` | Call site confirmationDialog. | `-uifx rich -uistate episodegiveaway -uiroute social; tap:Keep everything` |
| `dialog-ShortsViews-68` | End \(ending?.name ??  | `Social/ShortsViews.swift:68` | Call site confirmationDialog. | `-uifx series -uiroute social; tap:End series` |
| `dialog-SponsorViews-30` | Drop the \(dropping?.brand ??  | `Social/SponsorViews.swift:30` | Call site confirmationDialog. | `-uifx rich -uistate sponsors -uiroute social; swipeup:1, tap:Drop sponsor` |
| `dialog-StreamView-84` | End the stream? | `Stream/StreamView.swift:84` | Call site confirmationDialog. | `-uifx rich -uistream; tap:End` |

## Overlays and reports (5)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `overlay-report-reveal` | Morning report with slab reveals | `Hub/HubView.swift:188` | Three slabs back from grading | `-reveal` |
| `overlay-report-milestones` | Morning report with milestones | `Hub/HubView.swift:188` | Four milestones | `-milestones` |
| `overlay-night` | Night curtain | `Hub/HubView.swift:174` | End Day pressed; the curtain holds | `-night -nighthold` |
| `overlay-receipt` | Sale receipts | `Inventory/SaleReceiptView.swift:223` | Three sales | `-receipt` |
| `overlay-receipt-loss` | Sale receipts, loss | `Inventory/SaleReceiptView.swift:223` | Three sales at a loss | `-receipt loss` |

## Extra states (rip, show, stream stages) (71)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `state-finish-preview` | Ball reverse holo foils side by side (DEBUG) | `Hub/UIFixtures.swift:817` | Prismatic Poké Ball Umbreon and Professor's Research, Master Ball Umbreon | `-uifx rich -uicover finishes` |
| `state-rip-pack-sealed` | Rip, pack sealed | `Rip/RipView.swift:3` | One normal pack, before the tear | `-uifx rich -uirip pack` |
| `state-rip-pack-opening` | Rip, cards in the stack | `Rip/RipView.swift:3` | One normal pack, torn | `-uifx rich -uirip pack -demo 0` |
| `state-rip-pack-summary` | Rip, pack summary | `Rip/RipView.swift:77` | One normal pack, finished | `-uifx rich -uirip pack -autorip` |
| `state-rip-god-opening` | Rip, god pack | `Rip/RipView+Special.swift:7` | A forced god pack, torn | `-uifx rich -uirip god -special god -demo 0` |
| `state-rip-god-summary` | Rip, god pack summary | `Rip/RipView+Special.swift:7` | A forced god pack, finished | `-uifx rich -uirip god -special god -autorip` |
| `state-rip-hits` | Rip, a booster box with Hits only | `Rip/RipView.swift:598` | A booster box, the combined stack before the swipe | `-uifx rich -uirip hits` |
| `state-rip-etb` | Rip, product with promo | `Rip/UnboxView.swift:61` | An Elite Trainer Box, the promo and the packs | `-uifx rich -uirip etb; tap:Tap to lift the lid, wait:4` |
| `state-rip-live` | Rip, on a stream | `Rip/RipView.swift:19` | A pack with the live layer, torn | `-uifx rich -uirip pack -live -demo 0` |
| `state-show-table` | Show day, the table with its first visitor | `Show/ShowDayView.swift:5` | A regional show, the table with its first visitor | `-uifx rich -uishow table` |
| `state-show-buy` | Show day, a buyer | `Show/ShowDayView.swift:5` | A regional show, a buyer | `-uifx rich -uishow buy` |
| `state-show-setup` | Show day, the setup with a stop at the storage unit | `Show/ShowDayView.swift:5` | A regional show, the setup with a stop at the storage unit | `-uifx rich -uishow setup` |
| `state-show-sell` | Show day, a seller | `Show/ShowDayView.swift:5` | A regional show, a seller | `-uifx rich -uishow sell` |
| `state-show-stash` | Show day, a seller's stash | `Show/ShowDayView.swift:5` | A regional show, a seller's stash | `-uifx rich -uishow stash` |
| `state-show-trade` | Show day, a trader | `Show/ShowDayView.swift:5` | A regional show, a trader | `-uifx rich -uishow trade` |
| `state-show-coin` | Show day, a coin flip | `Show/ShowDayView.swift:5` | A regional show, a coin flip | `-uifx rich -uishow coin` |
| `state-show-floor` | Show day, the vendor floor | `Show/ShowDayView.swift:5` | A regional show, the vendor floor | `-uifx rich -uishow floor` |
| `state-show-vendor` | Show day, one vendor table | `Show/ShowDayView.swift:5` | A regional show, one vendor table | `-uifx rich -uishow vendor` |
| `state-show-summary` | Show day, the show summary | `Show/ShowDayView.swift:5` | A regional show, the show summary | `-uifx rich -uishow summary` |
| `state-show-collection` | Show day, a collection seller | `Show/ShowDayView.swift:5` | A regional show, a collection seller | `-uifx rich -uishow collection` |
| `state-show-trade-binder` | Show day, trader binder rows | `Show/ShowTableStage.swift:196` | A trader's binder: set, condition, PSA 10 price, and a picture that opens the card | `-uifx rich -uishow trade; swipeup:1` |
| `state-show-stash-rows` | Show day, seller stash rows | `Show/StashPanel.swift:38` | A seller's stash rows: set, condition, PSA 10 price, and a picture that opens the card | `-uifx rich -uishow stash; swipeup:1` |
| `state-show-trade-binder-card` | Show day, a binder card opened | `Show/GoodsDetailSheet.swift:234` | The sheet of one card in a trader's binder: big image, condition, PSA 10 price | `-uifx rich -uishow trade; swipeup:1, tapat:0.19,0.454` |
| `state-keep-card` | Card detail, kept for a contact | `Inventory/KeepMenu.swift:6` | A raw card kept for a contact: the Keep control shows who, and Sell is off | `-uifx rich -uiroute keptcard` |
| `state-show-keep-buyer` | Show day, buyer asks for a grade candidate | `Show/ShowTableStage.swift:364` | A buyer for a raw card with a big PSA 10 price: the orange warning, Keep for grading, and Keep | `-uifx rich -uishow keepbuy` |
| `state-store-leave` | Leave a store, then Go | `Hub/GoView.swift:6` | A game shop, then Leave: Go from the store | `-run; tap:~Leave, wait:3` |
| `state-shop-ties` | Game shop, Shop to shop | `Buy/ShopTiesViews.swift:4` | A store, the Castle at Friend with referrals, the player at the Castle | `-uifx store -uistate shopties -uiroute shop:castle; swipeup` |
| `state-back-room` | Back room, items moved in | `Hub/BackRoomView.swift:5` | A store with the back room shelving, the player at the store, items in the back room | `-uifx store -uistate backroomstock -uiroute backroom` |
| `state-floor-runner-shelves` | Store, Shelves, the floor runner setting | `Hub/CardStoreView.swift:413` | A store with the floor runner and raw cards in the back room: the Both, Singles, Sealed setting on the Shelves tab | `-uifx store -uistate floorrunner -uiroute cardStore; tap:Shelves` |
| `state-floor-runner-upgrade` | Store, Setup, the floor runner upgrade | `Model/CardStore.swift:54` | A store with the back room and no floor runner: the Floor runner row with its price at the end of the Fixtures list | `-uifx store -uistate floorrunnerbuy -uiroute cardStore; tap:Setup, swipeup:3` |
| `state-floor-runner-report` | Morning report, the floor runner line | `Model/CardStore.swift:?` | A clerk day with 60 customers, then the morning report with the Floor runner line | `-uifx store -uistate floorrunnerreport` |
| `state-floor-runner-day` | Store, Shelves, after a floor runner day | `Hub/CardStoreView.swift:413` | After a clerk day: the Shelves tab shows the last floor runner day under the setting | `-uifx store -uistate floorrunnerday -uiroute cardStore; tap:Done, tap:Shelves` |
| `state-stock-from-storage` | Stock the shelves, items in the storage unit | `Hub/CardStoreView.swift:1086` | A store and a storage unit with sealed items, no visit today | `-uifx store -uistate storedstock -uisheet stockShelves` |
| `state-counter` | Store counter | `Show/ShowDayView.swift:5` | Store counter, open | `-uifx store -uishow counter` |
| `state-counter-scene` | Store counter, a scene | `Model/CounterScenes.swift:8` | Store counter, the two-items scene (docs/67) | `-uifx store -uishow counter -scene twoItems` |
| `state-counter-seller` | Store counter, a seller | `Show/ShowDayView.swift:5` | Store counter, a seller seated | `-uifx store -uishow package` |
| `state-stream-pick-show` | Stream picker, show | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:Show a card` |
| `state-stream-pick-giveaway` | Stream picker, giveaway | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:Give away` |
| `state-stream-pick-rip` | Stream picker, rip | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:Rip` |
| `state-stream-pick-auction` | Stream picker, auction | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:~Auction` |
| `state-stream-pick-buynow` | Stream picker, buynow | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:~Buy now` |
| `state-stream-ended` | Stream summary | `Stream/StreamView.swift:36` | A live stream, ended | `-uifx rich -uistream; tap:End, tap:End stream` |
| `state-sections-sell` | Sell sheet, the items in set sections | `Inventory/SellGradeSheets.swift:301` | Rich save, three items in the sell sheet; scrolled to the Items section | `-uifx rich -uisheet sell; swipeup:3` |
| `state-sections-grade` | Grade sheet, the cards in set sections | `Inventory/SellGradeSheets.swift:471` | Rich save, cards in the grade sheet; scrolled to the Cards section | `-uifx rich -uisheet grade; swipeup:3` |
| `state-sections-away` | Inventory, Away place with set sections | `Inventory/InventoryView.swift:589` | Rich save with four raw cards at a grader: the Away place, Raw kind | `-uifx rich -uistate away -uiroute inventory:raw -inventoryPlace Away` |
| `state-sections-scrolled` | Inventory, Store place, scrolled one page | `Inventory/InventoryView.swift:293` | Store save, Inventory Store place, scrolled up one swipe: the search field and the header numbers | `-uifx store -uiroute inventory:all -inventoryPlace Store; swipeup:1` |
| `state-challenge-picker` | Record sheet, challenge picker | `Social/RecordEpisodeSheet.swift:20` | Two master set challenges run, so the sheet asks which one | `-uifx series -uisheet recordMasterSet` |
| `state-car-vehicles` | Getting around with a car, a moped, an e-bike, and a bike | `Hub/GettingAroundView.swift:?` | Rich save with three vehicles; the e-bike used 12 miles of range today | `-uifx rich -uistate vehicles -uiroute car` |
| `state-job-delivery-ebike` | Job screen, the delivery shift by e-bike | `Hub/JobView.swift:4` | Rich save with the delivery app, an e-bike, and no car | `-uifx rich -uistate deliveryebike -uiroute job` |
| `state-fill-review-start` | New to the master set, before the animation | `Rip/MasterFillViews.swift:18` | Six new cards wait above the binder | `-uifx series -uisheet masterFill` |
| `state-fill-review-end` | New to the master set, after the animation | `Rip/MasterFillViews.swift:18` | Every card is in the binder | `-uifx series -uisheet masterFill` |
| `state-theme-list` | Master sets list with the two theme binders | `Inventory/CollectionViews.swift:147` | Themes save: both theme binders started | `-uifx themes -uiroute collection; tap:Sets` |
| `state-theme-fill-review` | New to the master set, a theme binder | `Rip/MasterFillViews.swift:?` | Six TAG TEAM GX cards wait above the binder | `-uifx themes -uisheet themeFill` |
| `state-fill-challenge-summary` | Challenge rip summary with the review | `Rip/MasterFillViews.swift:124` | A rip recorded for a master set challenge | `-uifx series -uirip challenge -autorip` |
| `state-fill-offer` | Regular rip summary with Add N | `Rip/MasterFillViews.swift:160` | A regular rip while a master set is started | `-uifx rich -uirip binder -autorip` |
| `state-sponsor-inbox` | Sponsor inbox, a product deal | `Social/SponsorViews.swift:4` | A product deal, two offers, and sponsor packs | `-uifx rich -uistate sponsors -uiroute social; swipeup:1` |
| `state-sponsor-packs` | A sponsor mystery pack, opened | `Social/SponsorViews.swift:22` | One pack of a sponsor, opened off camera | `-uifx rich -uistate sponsors -uiroute social; swipeup:3, tap:Open, wait:5` |
| `state-sponsor-video` | Rip summary with a sponsored video | `Social/ShortsViews.swift:551` | A cash deal and no series | `-uifx rich -uistate sponsordeal -uirip pack -autorip; swipeup:4` |
| `state-sponsor-switch` | Rip summary with the sponsored switch | `Social/ShortsViews.swift:550` | A cash deal and a rip filmed for a challenge | `-uifx series -uistate sponsordeal -uirip challenge -autorip; swipeup:4` |
| `state-episode-switch` | Record sheet, Give away everything | `Social/RecordEpisodeSheet.swift:118` | A Rip until I hit series | `-uifx rich -uistate episodegiveaway -uisheet recordRipUntil` |
| `state-episode-post` | Episode giveaway post sheet | `Social/EpisodeGiveawayViews.swift:51` | A promised pile of three hits and bulk | `-uifx rich -uistate episodegiveaway -uisheet episodeGiveaway` |
| `state-episode-cards` | Social hub, episode piles and a running giveaway | `Social/EpisodeGiveawayViews.swift:4` | One running episode giveaway and two piles | `-uifx rich -uistate episodegiveaway -uiroute social; swipeup:1` |
| `state-episode-summary` | Rip summary, give away everything | `Social/ShortsViews.swift:576` | A filmed rip after its episode post | `-uifx rich -uistate episodegiveaway -uirip pack -autorip; swipeup:4, tap:~Post episode, wait:3, swipeup:2` |
| `state-episode-promised` | Rip summary of a promised rip | `Rip/Panels.swift:526` | A promised rip with a master set started | `-uifx rich -uirip promised -autorip` |
| `state-sponsor-cashdeal` | Sponsor inbox, a cash deal | `Social/SponsorViews.swift:57` | An accepted cash deal | `-uifx rich -uistate sponsordeal -uiroute social; swipeup:1` |
| `state-contacts-top` | Contacts, filters and the want hint | `Hub/ContactsView.swift:5` | Rich save with the contact network: a Trusted contact that owes a favor, a Friend and a Regular with wants | `-uifx rich -uistate contacts -uiroute contacts` |
| `state-contacts-favors` | Contacts, favors and introductions | `Hub/FavorsBox.swift:4` | An offered favor, a favor in progress, and a contact that owes a favor | `-uifx rich -uistate contacts -uiroute contacts; swipeup:1` |
| `state-contacts-book` | Contacts, the book with specialty, influence, wants, and a missed favor | `Hub/ContactsView.swift:310` | The contact book rows: specialty tag, influence, circle, wants, owes a favor, remembers a missed favor, a check-in | `-uifx rich -uistate contacts -uiroute contacts; swipeup:2` |
| `state-messages-contacts` | Messages with a favor, a found card, and a lot from an introduction | `Hub/MessagesView.swift:4` | A request to ask a contact about, a card that a contact found, and a private collector's lot | `-uifx rich -uistate contacts -uiroute messages; swipeup:1` |
| `state-show-watch-table` | Show vendor table with a Watch their table favor | `Show/ShowVendorStage.swift:64` | A regional show, one dealer table, and a favor to watch it | `-uifx rich -uishow vendorfavor` |
| `state-inbox-rows` | Inbox, the lease offer, a distributor bill, and a loan payment | `Model/Inbox.swift:206` | A store save: a lease offer 12 days before the term ends, a bill due in 5 days, and a loan payment due in 2 days | `-uifx store -uistate inboxrows -uiroute inbox; swipeup:2` |

## Large text pass (16)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `large-wallet` | wallet at large text | `App/AppNav.swift:331` | Rich save, Accessibility L text | `-uifx rich -uiroute wallet` |
| `large-social` | social at large text | `App/AppNav.swift:342` | Rich save, Accessibility L text | `-uifx rich -uiroute social` |
| `large-buy` | buy at large text | `App/AppNav.swift:340` | Rich save, Accessibility L text | `-uifx rich -uiroute buy` |
| `large-settings` | settings at large text | `App/AppNav.swift:355` | Rich save, Accessibility L text | `-uifx rich -uiroute settings` |
| `large-go` | go at large text | `App/AppNav.swift:337` | Rich save, Accessibility L text | `-uifx rich -uiroute go` |
| `large-calendar` | calendar at large text | `App/AppNav.swift:351` | Rich save, Accessibility L text | `-uifx rich -uiroute calendar` |
| `large-job` | job at large text | `App/AppNav.swift:356` | Rich save, Accessibility L text | `-uifx rich -uiroute job` |
| `large-upgrades` | upgrades at large text | `App/AppNav.swift:357` | Rich save, Accessibility L text | `-uifx rich -uiroute upgrades` |
| `large-bank` | bank at large text | `App/AppNav.swift:376` | Rich save, Accessibility L text | `-uifx rich -uiroute bank` |
| `large-car` | car at large text | `App/AppNav.swift:345` | Rich save, Accessibility L text | `-uifx rich -uiroute car` |
| `large-market` | market at large text | `App/AppNav.swift:333` | Rich save, Accessibility L text | `-uifx rich -uiroute market` |
| `large-messages` | messages at large text | `App/AppNav.swift:338` | Rich save, Accessibility L text | `-uifx rich -uiroute messages` |
| `large-inbox` | inbox at large text | `App/AppNav.swift:339` | Rich save, Accessibility L text | `-uifx rich -uiroute inbox` |
| `large-inventory` | inventory at large text | `App/AppNav.swift:326` | Rich save, Accessibility L text | `-uifx rich -uiroute inventory:raw` |
| `large-cardStore` | cardStore at large text | `App/AppNav.swift:361` | Store save, Accessibility L text | `-uifx store -uiroute cardStore` |
| `large-hub` | the hub at large text | `Hub/HubView.swift:4` | Rich save, Accessibility L text | `-uifx rich` |
