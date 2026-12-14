# UI screen checklist

This list is the source of the UI walker (`tools/ui-walk`). `build_checklist.py` writes it. Each row is one screen or state.
The walker opens the row with the launch arguments and the steps, then saves a screenshot named by the row ID.
Run the walker with `tools/ui-walk/run.sh`. The coverage report says which rows it reached.

## Call-site counts

| Kind | Call sites in the code | Checklist entries |
| --- | --- | --- |
| sheet (.sheet + .popover) | 73 | 73 |
| cover (.fullScreenCover) | 12 | 12 |
| dialog (.confirmationDialog + .alert) | 39 | 39 |
| route (AppRoute cases) | 47 | 66 |

A sheet, cover, or dialog has one entry per call site. Two call sites that present the same screen keep two entries. The second one says which entry shows the same screen.

## Routes and pages (`AppRoute`) (66)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `route-inventory-sealed` | inventory sealed | `App/AppNav.swift:312` | Rich save, the sealed tab | `-uifx rich -uiroute inventory:sealed` |
| `route-inventory-raw` | inventory raw | `App/AppNav.swift:312` | Rich save, the raw tab | `-uifx rich -uiroute inventory:raw` |
| `route-inventory-slabs` | inventory slabs | `App/AppNav.swift:312` | Rich save, the slabs tab | `-uifx rich -uiroute inventory:slabs` |
| `route-inventory-bulk` | inventory bulk | `App/AppNav.swift:312` | Rich save, the bulk tab | `-uifx rich -uiroute inventory:bulk` |
| `route-inventory-grading` | inventory grading | `App/AppNav.swift:312` | Rich save, the grading tab | `-uifx rich -uiroute inventory:grading` |
| `route-inventoryFiltered` | filtered | `App/AppNav.swift:313` | Rich save, Raw tab with the Listed filter | `-uifx rich -uiroute filtered` |
| `route-inventory-store-place` | inventory raw | `App/AppNav.swift:312` | Rich save with a store, Inventory Store place | `-uifx store -uiroute inventory:raw; tap:~Store` |
| `route-inventory-unit-place` | inventory raw | `App/AppNav.swift:312` | Rich save, Inventory Unit place | `-uifx rich -uiroute inventory:raw; tap:~Unit` |
| `route-collection` | collection | `App/AppNav.swift:314` | Rich save, Collection PC | `-uifx rich -uiroute collection` |
| `route-collection-sets` | collection | `App/AppNav.swift:314` | Rich save, Collection Sets | `-uifx rich -uiroute collection; tap:Sets` |
| `route-collection-display case` | collection | `App/AppNav.swift:314` | Rich save, Collection Display case | `-uifx rich -uiroute collection; tap:Display case` |
| `route-collection-bulk` | collection | `App/AppNav.swift:314` | Rich save, Collection Bulk | `-uifx rich -uiroute collection; tap:Bulk` |
| `route-collection-showcase-store` | collection | `App/AppNav.swift:314` | Store save, Collection Showcase with no case: the Setup tab button | `-uifx store -uiroute collection; tap:Display case` |
| `route-setPoll` | setPoll | `App/AppNav.swift:315` | A store with a poll and one counter ask | `-uifx store -uiroute setPoll` |
| `route-setPoll-empty` | setPoll empty | `App/AppNav.swift:315` | A store with no poll | `-uifx store -uiroute setPoll:empty` |
| `route-wallet` | wallet | `App/AppNav.swift:316` | Rich save | `-uifx rich -uiroute wallet` |
| `route-activity` | activity | `App/AppNav.swift:319` | Rich save | `-uifx rich -uiroute activity` |
| `route-buy` | buy | `App/AppNav.swift:325` | Rich save | `-uifx rich -uiroute buy` |
| `route-buyLocal` | buyLocal | `App/AppNav.swift:326` | Rich save | `-uifx rich -uiroute buyLocal` |
| `route-social` | social | `App/AppNav.swift:327` | Rich save with an account | `-uifx rich -uiroute social` |
| `route-calendar` | calendar | `App/AppNav.swift:336` | Rich save | `-uifx rich -uiroute calendar` |
| `route-contacts` | contacts | `App/AppNav.swift:338` | Rich save, regular contacts | `-uifx rich -uiroute contacts` |
| `route-settings` | settings | `App/AppNav.swift:340` | Rich save | `-uifx rich -uiroute settings` |
| `route-job` | job | `App/AppNav.swift:341` | Rich save, no job | `-uifx rich -uiroute job` |
| `route-upgrades` | upgrades | `App/AppNav.swift:342` | Rich save | `-uifx rich -uiroute upgrades` |
| `route-wholesale` | wholesale | `App/AppNav.swift:343` | Rich save | `-uifx rich -uiroute wholesale` |
| `route-chainSites` | chainSites | `App/AppNav.swift:344` | Rich save | `-uifx rich -uiroute chainSites` |
| `route-caseSplits` | caseSplits | `App/AppNav.swift:345` | Rich save with a split invite | `-uifx rich -uiroute caseSplits` |
| `route-supplies` | supplies | `App/AppNav.swift:347` | Rich save | `-uifx rich -uiroute supplies` |
| `route-loans` | loans | `App/AppNav.swift:348` | Rich save | `-uifx rich -uiroute loans` |
| `route-market` | market | `App/AppNav.swift:318` | Rich save | `-uifx rich -uiroute market` |
| `route-goals` | goals | `App/AppNav.swift:322` | Rich save | `-uifx rich -uiroute goals` |
| `route-messages` | messages | `App/AppNav.swift:323` | Rich save with three messages | `-uifx rich -uiroute messages` |
| `route-inbox` | inbox | `App/AppNav.swift:324` | Rich save with messages, offers, and a listing that ends soon | `-uifx rich -uiroute inbox` |
| `route-vending` | vending | `App/AppNav.swift:321` | Rich save with one machine | `-uifx rich -uiroute vending` |
| `route-shipQueue` | shipQueue | `App/AppNav.swift:349` | Rich save | `-uifx rich -uiroute shipQueue` |
| `route-callouts` | callouts | `App/AppNav.swift:350` | Rich save | `-uifx rich -uiroute callouts` |
| `route-auctions` | auctions | `App/AppNav.swift:351` | Rich save | `-uifx rich -uiroute auctions` |
| `route-storage` | storage | `App/AppNav.swift:352` | Rich save | `-uifx rich -uiroute storage` |
| `route-go` | go | `App/AppNav.swift:322` | Rich save | `-uifx rich -uiroute go` |
| `route-rentals` | rentals | `App/AppNav.swift:354` | Rich save | `-uifx rich -uiroute rentals` |
| `route-car` | car | `App/AppNav.swift:330` | Rich save with a used car | `-uifx rich -uiroute car` |
| `route-bank` | bank | `App/AppNav.swift:358` | Rich save | `-uifx rich -uiroute bank` |
| `route-cardStore` | cardStore | `App/AppNav.swift:346` | Store save | `-uifx store -uiroute cardStore` |
| `route-business` | business | `App/AppNav.swift:355` | Store save with a business account | `-uifx store -uiroute business` |
| `route-storage-shiporder` | storage with an order to ship | `App/AppNav.swift:352` | Rich save, a sold order in the unit | `-uifx rich -uistate shiporder -uiroute storage` |
| `route-marketing` | marketing | `App/AppNav.swift:318` | Store save | `-uifx store -uiroute marketing` |
| `route-walletStore` | walletStore | `App/AppNav.swift:317` | Store save, staff to pay and no business cash | `-uifx store -uistate nowages -uiroute walletStore` |
| `route-masterSet` | masterSet | `App/AppNav.swift:333` | Rich save with a started master set | `-uifx rich -uiroute masterSet` |
| `route-pokemonBinder` | pokemonBinder | `App/AppNav.swift:334` | Series save with a Pokémon binder | `-uifx series -uiroute pokemonBinder` |
| `route-themeBinder` | themeBinder | `App/AppNav.swift:335` | Themes save with the TAG TEAM GX binder | `-uifx themes -uiroute themeBinder` |
| `route-card` | card | `App/AppNav.swift:330` | Rich save, a raw card | `-uifx rich -uiroute card` |
| `route-slab` | slab | `App/AppNav.swift:330` | Rich save, a slab | `-uifx rich -uiroute slab` |
| `route-sealed` | sealed | `App/AppNav.swift:331` | Rich save, a sealed item | `-uifx rich -uiroute sealed` |
| `route-bulk` | bulk | `App/AppNav.swift:332` | Rich save, a bulk group | `-uifx rich -uiroute bulk` |
| `route-store-amazon` | store amazon | `App/AppNav.swift:328` | Rich save, the amazon storefront | `-uifx rich -uiroute store:amazon` |
| `route-store-ebay` | store ebay | `App/AppNav.swift:328` | Rich save, the ebay storefront | `-uifx rich -uiroute store:ebay` |
| `route-store-facebook` | store facebook | `App/AppNav.swift:328` | Rich save, the facebook storefront | `-uifx rich -uiroute store:facebook` |
| `route-store-reseller` | store reseller | `App/AppNav.swift:328` | Rich save, the reseller storefront | `-uifx rich -uiroute store:reseller` |
| `route-store-pokemon` | store pokemon | `App/AppNav.swift:328` | Rich save, the pokemon storefront | `-uifx rich -uiroute store:pokemon` |
| `route-shop-castle` | shop castle | `App/AppNav.swift:329` | Rich save, the castle shop | `-uifx rich -uiroute shop:castle` |
| `route-shop-topDeck` | shop topDeck | `App/AppNav.swift:329` | Rich save, the topDeck shop | `-uifx rich -uiroute shop:topDeck` |
| `route-auctions-selling` | auctions selling | `App/AppNav.swift:351` | Rich save | `-uifx rich -uiroute auctions; tap:Selling` |
| `route-auctions-ebay` | auctions ebay | `App/AppNav.swift:351` | Rich save | `-uifx rich -uiroute auctions; tap:eBay` |
| `route-auctions-houses` | auctions houses | `App/AppNav.swift:351` | Rich save | `-uifx rich -uiroute auctions; tap:Houses` |
| `route-hub` | The hub | `Hub/HubView.swift:4` | Rich save | `-uifx rich` |

## Sheets (73)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `sheet-StoreRunViews-630` | ConsignSheet | `Buy/StoreRunViews.swift:630` | Call site sheet. | `-uifx rich -uisheet consign` |
| `sheet-AuctionsView-62` | BidSheet | `Hub/AuctionsView.swift:62` | Call site sheet. | `-uifx rich -uisheet bid` |
| `sheet-AuctionsView-63` | AuctionConsignManySheet | `Hub/AuctionsView.swift:63` | Call site sheet. | `-uifx rich -uisheet consignMany` |
| `sheet-CardStoreView-107` | StockShelvesSheet | `Hub/CardStoreView.swift:107` | Call site sheet. | `-uifx store -uisheet stockShelves` |
| `sheet-CardStoreView-121` | SellSheet | `Hub/CardStoreView.swift:121` | Call site sheet. | `-uifx store -uisheet sell` |
| `sheet-CardStoreView-122` | CaseOpenSheet | `Hub/CardStoreView.swift:122` | Call site sheet. | `-uifx store -uisheet caseOpen` |
| `sheet-CardStoreView-123` | GradeSheet | `Hub/CardStoreView.swift:123` | Call site sheet. | `-uifx store -uiroute cardStore; tap:Shelves, tap:Select, tap:shelfPickAll, tap:~Grade` |
| `sheet-ContactsView-30` | AddWantSheet | `Hub/ContactsView.swift:30` | Call site sheet. | `-uifx rich -uisheet addWant` |
| `sheet-GettingAroundView-29` | CarBuySheet | `Hub/GettingAroundView.swift:29` | Call site sheet. | `-uifx rich -uisheet carBuy` |
| `sheet-GettingAroundView-30` | VehicleBuySheet | `Hub/GettingAroundView.swift:30` | Call site sheet. | `-uifx rich -uisheet vehicleBuy` |
| `sheet-GoView-62` | CampView | `Hub/GoView.swift:62` | Call site sheet. | `-uifx rich -uisheet camp` |
| `sheet-HubView-153` | StreamSetupView | `Hub/HubView.swift:153` | Call site sheet. | `-uifx rich -uisheet streamSetup` |
| `sheet-HubView-176` | ? | `Hub/HubView.swift:176` | Call site sheet. | `-reveal` |
| `sheet-HubView-181` | ? | `Hub/HubView.swift:181` | Call site sheet. Same screen as `sheet-HubView-176`. | `-uifx rich -uisheet bills. Same screen as `sheet-HubView-176`.` |
| `sheet-HubView-191` | CampView | `Hub/HubView.swift:191` | Call site sheet. Same screen as `sheet-GoView-62`. | `-uifx rich -uisheet camp. Same screen as `sheet-GoView-62`.` |
| `sheet-IntroSheet-25` | IntroSheet | `Hub/IntroSheet.swift:25` | Call site sheet. | `-uifx rich -uistate contacts -uisheet introduction` |
| `sheet-MessagesView-167` | AskContactSheet | `Hub/MessagesView.swift:167` | Call site sheet. | `-uifx rich -uistate contacts -uisheet askContact` |
| `sheet-RentalViews-64` | RentalStockSheet | `Hub/RentalViews.swift:64` | Call site sheet. | `-uifx rich -uisheet rentalStock` |
| `sheet-SettingsView-145` | StopRuleSheet | `Hub/SettingsView.swift:145` | Call site sheet. | `-uifx rich -uisheet stopRule` |
| `sheet-VendingViews-34` | PlaceMachineSheet | `Hub/VendingViews.swift:34` | Call site sheet. | `-uifx rich -uisheet placeMachine` |
| `sheet-VendingViews-35` | RestockSheet | `Hub/VendingViews.swift:35` | Call site sheet. | `-uifx rich -uisheet restock` |
| `sheet-CollectionViews-165` | ? | `Inventory/CollectionViews.swift:165` | Call site sheet. Same screen as `sheet-HubView-176`. | `-uifx rich -uisheet startMasterSet. Same screen as `sheet-HubView-176`.` |
| `sheet-CollectionViews-171` | ? | `Inventory/CollectionViews.swift:171` | Call site sheet. Same screen as `sheet-HubView-176`. | `-uifx rich -uisheet startMasterSet. Same screen as `sheet-HubView-176`.` |
| `sheet-CollectionViews-177` | ? | `Inventory/CollectionViews.swift:177` | Call site sheet. Same screen as `sheet-HubView-176`. | `-uifx rich -uisheet startMasterSet. Same screen as `sheet-HubView-176`.` |
| `sheet-DetailViews-196` | SellSheet | `Inventory/DetailViews.swift:196` | Call site sheet. Same screen as `sheet-CardStoreView-121`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-121`.` |
| `sheet-DetailViews-392` | SellSheet | `Inventory/DetailViews.swift:392` | Call site sheet. Same screen as `sheet-CardStoreView-121`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-121`.` |
| `sheet-DetailViews-393` | GradeSheet | `Inventory/DetailViews.swift:393` | Call site sheet. Same screen as `sheet-CardStoreView-123`. | `-uifx rich -uisheet grade. Same screen as `sheet-CardStoreView-123`.` |
| `sheet-DetailViews-394` | LotSheet | `Inventory/DetailViews.swift:394` | Call site sheet. | `-uifx rich -uisheet lot` |
| `sheet-DetailViews-395` | MoveSheet | `Inventory/DetailViews.swift:395` | Call site sheet. | `-uifx rich -uiroute card -opensheet move` |
| `sheet-DetailViews-396` | NewPostSheet | `Inventory/DetailViews.swift:396` | Call site sheet. | `-uifx rich -uisheet newPost` |
| `sheet-DetailViews-397` | AuctionConsignSheet | `Inventory/DetailViews.swift:397` | Call site sheet. | `-uifx rich -uisheet consignAuction` |
| `sheet-DetailViews-753` | AuctionConsignSheet | `Inventory/DetailViews.swift:753` | Call site sheet. Same screen as `sheet-DetailViews-397`. | `-uifx rich -uisheet consignAuction. Same screen as `sheet-DetailViews-397`.` |
| `sheet-DetailViews-763` | SellSheet | `Inventory/DetailViews.swift:763` | Call site sheet. Same screen as `sheet-CardStoreView-121`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-121`.` |
| `sheet-DetailViews-764` | LotSheet | `Inventory/DetailViews.swift:764` | Call site sheet. Same screen as `sheet-DetailViews-394`. | `-uifx rich -uisheet lot. Same screen as `sheet-DetailViews-394`.` |
| `sheet-DetailViews-765` | CaseSplitSheet | `Inventory/DetailViews.swift:765` | Call site sheet. | `not wired: the case split needs a case in the back room of the store, and the store fixture has none` |
| `sheet-DetailViews-766` | MoveSheet | `Inventory/DetailViews.swift:766` | Call site sheet. Same screen as `sheet-DetailViews-395`. | `-uifx rich -uiroute card -opensheet move. Same screen as `sheet-DetailViews-395`.` |
| `sheet-DetailViews-767` | CaseOpenSheet | `Inventory/DetailViews.swift:767` | Call site sheet. Same screen as `sheet-CardStoreView-122`. | `-uifx rich -uisheet caseOpen. Same screen as `sheet-CardStoreView-122`.` |
| `sheet-InventoryView-333` | SellSheet | `Inventory/InventoryView.swift:333` | Call site sheet. Same screen as `sheet-CardStoreView-121`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-121`.` |
| `sheet-InventoryView-336` | GradeSheet | `Inventory/InventoryView.swift:336` | Call site sheet. Same screen as `sheet-CardStoreView-123`. | `-uifx rich -uisheet grade. Same screen as `sheet-CardStoreView-123`.` |
| `sheet-InventoryView-339` | LotSheet | `Inventory/InventoryView.swift:339` | Call site sheet. Same screen as `sheet-DetailViews-394`. | `-uifx rich -uisheet lot. Same screen as `sheet-DetailViews-394`.` |
| `sheet-InventoryView-342` | CaseOpenSheet | `Inventory/InventoryView.swift:342` | Call site sheet. Same screen as `sheet-CardStoreView-122`. | `-uifx rich -uisheet caseOpen. Same screen as `sheet-CardStoreView-122`.` |
| `sheet-InventoryView-343` | CaseSplitSheet | `Inventory/InventoryView.swift:343` | Call site sheet. Same screen as `sheet-DetailViews-765`. | `not wired: the case split needs a case in the back room of the store, and the store fixture has none. Same screen as `sheet-DetailViews-765`.` |
| `sheet-InventoryView-351` | MoveSheet | `Inventory/InventoryView.swift:351` | Call site sheet. Same screen as `sheet-DetailViews-395`. | `-uifx rich -uiroute card -opensheet move. Same screen as `sheet-DetailViews-395`.` |
| `sheet-LookInsideSheet-161` | LookInsideSheet | `Inventory/LookInsideSheet.swift:161` | Call site sheet. | `-uifx rich -uisheet lookInside` |
| `sheet-MoveViews-194` | MoveSheet | `Inventory/MoveViews.swift:194` | Call site sheet. Same screen as `sheet-DetailViews-395`. | `-uifx rich -uiroute card -opensheet move. Same screen as `sheet-DetailViews-395`.` |
| `sheet-MoveViews-195` | CaseSplitSheet | `Inventory/MoveViews.swift:195` | Call site sheet. Same screen as `sheet-DetailViews-765`. | `not wired: the case split needs a case in the back room of the store, and the store fixture has none. Same screen as `sheet-DetailViews-765`.` |
| `sheet-OfferLotViews-53` | CounterSheet | `Inventory/OfferLotViews.swift:53` | Call site sheet. | `-uifx rich -uisheet counter` |
| `sheet-SetPollViews-128` | PollSetupSheet | `Inventory/SetPollViews.swift:128` | Call site sheet. | `-uifx store -uiroute setPoll:empty; tap:~Put out a new poll` |
| `sheet-SetPollViews-129` | MoveSheet | `Inventory/SetPollViews.swift:129` | Call site sheet. Same screen as `sheet-DetailViews-395`. | `-uifx rich -uiroute card -opensheet move. Same screen as `sheet-DetailViews-395`.` |
| `sheet-SetPollViews-130` | CaseSplitSheet | `Inventory/SetPollViews.swift:130` | Call site sheet. Same screen as `sheet-DetailViews-765`. | `not wired: the case split needs a case in the back room of the store, and the store fixture has none. Same screen as `sheet-DetailViews-765`.` |
| `sheet-RipView-386` | ? | `Rip/RipView.swift:386` | Call site sheet. Same screen as `sheet-HubView-176`. | `-uifx rich -uirip pack; wait:2, tap:Stop rule. Same screen as `sheet-HubView-176`.` |
| `sheet-UnboxView-61` | PromoInfoSheet | `Rip/UnboxView.swift:61` | Call site sheet. | `-uifx rich -uisheet promoInfo` |
| `sheet-CollectionBuyViews-109` | CollectionTradeSheet | `Show/CollectionBuyViews.swift:109` | Call site sheet. | `-uifx rich -uishow collection; tap:Offer a trade from your table` |
| `sheet-CollectionBuyViews-339` | EbayLotSheet | `Show/CollectionBuyViews.swift:339` | Call site sheet. | `-uifx rich -uiroute store:ebay -openlot` |
| `sheet-CounterEventViews-301` | AskContactSheet | `Show/CounterEventViews.swift:301` | Call site sheet. Same screen as `sheet-MessagesView-167`. | `-uifx rich -uistate contacts -uisheet askContact. Same screen as `sheet-MessagesView-167`.` |
| `sheet-GoodsDetailSheet-225` | GoodsDetailSheet | `Show/GoodsDetailSheet.swift:225` | Call site sheet. | `-uifx rich -uishow sell; tapat:0.5,0.36` |
| `sheet-ShowDayView-64` | MysteryRevealView | `Show/ShowDayView.swift:64` | Call site sheet. | `-uifx rich -uishow mystery` |
| `sheet-ShowFloorStage-76` | GradingBoothSheet | `Show/ShowFloorStage.swift:76` | Call site sheet. | `-uifx rich -uishow floor; tap:~PSA grading booth` |
| `sheet-ShowGoodsRows-68` | GoodsDetailSheet | `Show/ShowGoodsRows.swift:68` | Call site sheet. Same screen as `sheet-GoodsDetailSheet-225`. | `-uifx rich -uishow vendor carddetail. Same screen as `sheet-GoodsDetailSheet-225`.` |
| `sheet-ShowSetupStage-101` | tableOptionsSheet | `Show/ShowSetupStage.swift:101` | Call site sheet. | `-uifx rich -uishow setup; tap:~Table options` |
| `sheet-ShowTableStage-404` | PackageOfferSheet | `Show/ShowTableStage.swift:404` | Call site sheet. | `-uifx store -uishow package; tap:Offer trade + cash` |
| `sheet-ShowVendorStage-172` | VendorTradeSheet | `Show/ShowVendorStage.swift:172` | Call site sheet. | `-uifx rich -uishow vendor tradesheet` |
| `sheet-ShowVendorStage-173` | VendorSellSheet | `Show/ShowVendorStage.swift:173` | Call site sheet. | `-uifx rich -uishow vendor; tap:~Sell to` |
| `sheet-CalloutViews-86` | CalloutReplySheet | `Social/CalloutViews.swift:86` | Call site sheet. | `-uifx rich -uisheet calloutReply` |
| `sheet-ShortsViews-58` | StartSeriesSheet | `Social/ShortsViews.swift:58` | Call site sheet. | `-uifx rich -uisheet startSeries` |
| `sheet-ShortsViews-59` | PokedexSheet | `Social/ShortsViews.swift:59` | Call site sheet. | `-uifx series -uisheet pokedex` |
| `sheet-ShortsViews-60` | PokemonSetSheet | `Social/ShortsViews.swift:60` | Call site sheet. | `-uifx series -uisheet pokemonSet` |
| `sheet-ShortsViews-61` | CoolKeepSheet | `Social/ShortsViews.swift:61` | Call site sheet. | `-uifx rich -uisheet coolKeep` |
| `sheet-ShortsViews-63` | ? | `Social/ShortsViews.swift:63` | Call site sheet. Same screen as `sheet-HubView-176`. | `-uifx series -uiroute social; tap:~Record. Same screen as `sheet-HubView-176`.` |
| `sheet-SocialViews-55` | NewPostSheet | `Social/SocialViews.swift:55` | Call site sheet. Same screen as `sheet-DetailViews-396`. | `-uifx rich -uisheet newPost. Same screen as `sheet-DetailViews-396`.` |
| `sheet-SocialViews-56` | StreamSetupView | `Social/SocialViews.swift:56` | Call site sheet. Same screen as `sheet-HubView-153`. | `-uifx rich -uisheet streamSetup. Same screen as `sheet-HubView-153`.` |
| `sheet-StreamView-49` | ? | `Stream/StreamView.swift:49` | Call site sheet. Same screen as `sheet-HubView-176`. | `-uifx rich -uistream; tap:Show a card. Same screen as `sheet-HubView-176`.` |
| `sheet-StreamView-110` | ? | `Stream/StreamView.swift:110` | Call site sheet. Same screen as `sheet-HubView-176`. | `-uifx rich -uistream ship; tap:Rip for Jess. Same screen as `sheet-HubView-176`.` |

## Full-screen covers (12)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `cover-StoreRunViews-239` | RipView | `Buy/StoreRunViews.swift:239` | Call site fullScreenCover. | `-run -uiinnerrip` |
| `cover-GoalsMarketViews-376` | GradeRevealStage | `Hub/GoalsMarketViews.swift:376` | Call site fullScreenCover. | `-reveal stage 0` |
| `cover-HubView-116` | ? | `Hub/HubView.swift:116` | Call site fullScreenCover. | `-demo` |
| `cover-HubView-121` | ShowDayView | `Hub/HubView.swift:121` | Call site fullScreenCover. | `-show local` |
| `cover-HubView-143` | ShowDayView | `Hub/HubView.swift:143` | Call site fullScreenCover. Same screen as `cover-HubView-121`. | `-browse. Same screen as `cover-HubView-121`.` |
| `cover-HubView-149` | StreamView | `Hub/HubView.swift:149` | Call site fullScreenCover. | `-uifx rich -uistream` |
| `cover-HubView-156` | ? | `Hub/HubView.swift:156` | Call site fullScreenCover. Same screen as `cover-HubView-116`. | `-run. Same screen as `cover-HubView-116`.` |
| `cover-HubView-199` | GameOverView | `Hub/HubView.swift:199` | Call site fullScreenCover. | `-uifx rich -uicover gameOver` |
| `cover-HubView-202` | MadeItView | `Hub/HubView.swift:202` | Call site fullScreenCover. | `-uifx rich -uicover madeIt` |
| `cover-ShowDayView-65` | RipView | `Show/ShowDayView.swift:65` | Call site fullScreenCover. Same screen as `cover-StoreRunViews-239`. | `-uifx rich -uishow table -uiinnerrip. Same screen as `cover-StoreRunViews-239`.` |
| `cover-ShortsViews-62` | WheelSpinView | `Social/ShortsViews.swift:62` | Call site fullScreenCover. | `-uifx series -uicover wheelSpin` |
| `cover-StreamView-74` | RipView | `Stream/StreamView.swift:74` | Call site fullScreenCover. Same screen as `cover-StoreRunViews-239`. | `-uifx rich -uistream -uiinnerrip. Same screen as `cover-StoreRunViews-239`.` |

## Dialogs and alerts (39)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `dialog-BuyViews-159` | ? | `Buy/BuyViews.swift:159` | Call site confirmationDialog. | `-uifx rich -uiroute store:amazon; tap:offerBuy` |
| `dialog-PlugViews-67` | Prepay the plug? | `Buy/PlugViews.swift:67` | Call site confirmationDialog. | `-uifx rich -uiroute plug; tap:plugPrepay` |
| `dialog-WholesaleViews-241` | Join this split? | `Buy/WholesaleViews.swift:241` | Call site confirmationDialog. | `-uifx rich -uiroute caseSplits; tap:~Take` |
| `dialog-CardStoreView-124` | Sign the lease? | `Hub/CardStoreView.swift:124` | Call site confirmationDialog. | `-uifx rich -uiroute cardStore; tap:~Sign the lease` |
| `dialog-CardStoreView-133` | Close the store? | `Hub/CardStoreView.swift:133` | Call site confirmationDialog. | `-uifx store -uistate offer -uiroute cardStore; tap:Leave` |
| `dialog-CardStoreView-528` | Where do these go? | `Hub/CardStoreView.swift:528` | Call site confirmationDialog. | `-uifx store -uistate mixedstock -uiroute cardStore; tap:Shelves, tap:~List all` |
| `dialog-CardStoreView-621` | ? | `Hub/CardStoreView.swift:621` | Call site confirmationDialog. | `-uifx store -uiroute cardStore; tap:Shelves, tap:Select, tap:shelfPickAll, tap:~Break` |
| `dialog-CardStoreView-910` | Close today and lock up? | `Hub/CardStoreView.swift:910` | Call site confirmationDialog. | `-uifx store -uistate shift -uiday 0 -uiroute cardStore; tap:Staff, tap:Monday open` |
| `dialog-ContactsView-349` | Remove \(contact.name) from the book? | `Hub/ContactsView.swift:349` | Call site confirmationDialog. | `-uifx rich -uiroute contacts; tap:Remove from the book` |
| `dialog-GettingAroundView-87` | Scrap your \(car.tier.name.lowercased()) for \(money(p.scrap))? | `Hub/GettingAroundView.swift:87` | Call site confirmationDialog. | `-uifx rich -uistate brokencar -uiroute car; tap:~Scrap` |
| `dialog-GettingAroundView-104` | Sell your \(car.tier.name.lowercased()) for \(money(store.carSaleValue))? | `Hub/GettingAroundView.swift:104` | Call site confirmationDialog. | `-uifx rich -uiroute car; tap:~Sell the car` |
| `dialog-GettingAroundView-227` | Scrap your \(kind.word) for \(money(p.scrap))? | `Hub/GettingAroundView.swift:227` | Call site confirmationDialog. | `-uifx rich -uistate brokenmoped -uiroute car; tap:~Scrap` |
| `dialog-GettingAroundView-245` | Sell your \(kind.word) for \(money(store.vehicleSaleValue(vehicle)))? | `Hub/GettingAroundView.swift:245` | Call site confirmationDialog. | `-uifx rich -uistate moped -uiroute car; tap:~Sell ·` |
| `dialog-GoView-63` | League night | `Hub/GoView.swift:63` | Call site confirmationDialog. | `-uifx rich -uiroute go -uiday 3; tap:~League night` |
| `dialog-GoView-72` | Flea market | `Hub/GoView.swift:72` | Call site confirmationDialog. | `-uifx rich -uiroute go -uiday 5; tap:~Flea market` |
| `dialog-HubView-312` | ? | `Hub/HubView.swift:312` | Call site confirmationDialog. | `-uifx store -uistate decision; tap:*If you wait` |
| `dialog-HubView-978` | Lock up \(shop.name) today? | `Hub/HubView.swift:978` | Call site confirmationDialog. | `-uifx store -uistate shift; tap:Lock up today` |
| `dialog-HubView-1015` | League night | `Hub/HubView.swift:1015` | Call site confirmationDialog. | `-uifx rich -uiday 2; tap:~Trade night` |
| `dialog-HubView-1038` | Flea market | `Hub/HubView.swift:1038` | Call site confirmationDialog. | `-uifx rich -uiday 5; tap:~Flea market` |
| `dialog-JobView-25` | Quit your job? | `Hub/JobView.swift:25` | Call site confirmationDialog. | `-uifx rich -uiroute job -uijob; tap:Quit` |
| `dialog-RentalViews-184` | End the rental at \(endSpot?.title ??  | `Hub/RentalViews.swift:184` | Call site confirmationDialog. | `-uifx rich -uistate rental -uiroute rentals; tap:End the rental` |
| `dialog-SettingsView-133` | Reset your save? | `Hub/SettingsView.swift:133` | Call site confirmationDialog. | `-uifx rich -uiroute settings; tap:Reset save` |
| `dialog-StorageView-116` | End the rental? | `Hub/StorageView.swift:116` | Call site confirmationDialog. | `-uifx rich -uiroute storage; tap:End the rental` |
| `dialog-CollectionViews-363` | Add \(addCount) cards to the binder? | `Inventory/CollectionViews.swift:363` | Call site confirmationDialog. | `-uifx rich -uiroute masterSet; tap:~Add all` |
| `dialog-CollectionViews-409` | Stop the \(SetLibrary.set(slug).name) master set? | `Inventory/CollectionViews.swift:409` | Call site confirmationDialog. | `-uifx rich -uiroute masterSet -uistopset` |
| `dialog-DetailViews-832` | Open the case? | `Inventory/DetailViews.swift:832` | Call site confirmationDialog. | `-uifx rich -uiroute premiumcase; tap:openCase` |
| `dialog-InventoryView-344` | Open the case? | `Inventory/InventoryView.swift:344` | Call site confirmationDialog. | `-uifx rich -uiroute inventory:sealed; tap:~Open · loses` |
| `dialog-InventoryView-441` | Open all cases? | `Inventory/InventoryView.swift:441` | Call site confirmationDialog. | `-uifx rich -uiroute inventory:sealed; tap:Open all cases` |
| `dialog-InventoryView-458` | Move \(losers.count) card\(losers.count == 1 ?  | `Inventory/InventoryView.swift:458` | Call site confirmationDialog. | `-uifx rich -uiroute inventory:raw; tap:~Send` |
| `dialog-InventoryView-1183` | Record for which challenge? | `Inventory/InventoryView.swift:1183` | Call site confirmationDialog. | `-uifx series -uiroute pepack; tap:Record & Rip` |
| `dialog-InventoryView-1235` | Crack this slab? | `Inventory/InventoryView.swift:1235` | Call site confirmationDialog. | `-uifx rich -uiroute slab; tap:Crack` |
| `dialog-InventoryView-1270` | ? | `Inventory/InventoryView.swift:1270` | Call site confirmationDialog. | `-uifx rich -uiroute sealed; tap:Break` |
| `dialog-InventoryView-1322` | Protect \(ids.count == 1 ?  | `Inventory/InventoryView.swift:1322` | Call site confirmationDialog. | `-uifx rich -uiroute card; tap:Protect` |
| `dialog-PokemonBinderViews-135` | Add \(spareList.count) cards to the binder? | `Inventory/PokemonBinderViews.swift:135` | Call site confirmationDialog. | `-uifx series -uiroute pokemonBinder; tap:~Add all` |
| `dialog-PokemonBinderViews-158` | Stop the \(store.binderName(ref))? | `Inventory/PokemonBinderViews.swift:158` | Call site confirmationDialog. | `-uifx series -uiroute pokemonBinder; swipeup:60, tap:Stop this master set` |
| `dialog-RipView-376` | Palm the \(palmAsk?.name ??  | `Rip/RipView.swift:376` | Call site confirmationDialog. | `-uifx rich -uirip ship -sir -demo 2; wait:6, tap:Palm it` |
| `dialog-CalloutViews-204` | Call out \(target.flatMap { store.rival($0)?.name } ??  | `Social/CalloutViews.swift:204` | Call site confirmationDialog. | `-uifx rich -uistate rival -uiroute callouts; tap:Call out` |
| `dialog-ShortsViews-68` | End \(ending?.name ??  | `Social/ShortsViews.swift:68` | Call site confirmationDialog. | `-uifx series -uiroute social; tap:End series` |
| `dialog-StreamView-84` | End the stream? | `Stream/StreamView.swift:84` | Call site confirmationDialog. | `-uifx rich -uistream; tap:End` |

## Overlays and reports (5)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `overlay-report-reveal` | Morning report with slab reveals | `Hub/HubView.swift:178` | Three slabs back from grading | `-reveal` |
| `overlay-report-milestones` | Morning report with milestones | `Hub/HubView.swift:178` | Four milestones | `-milestones` |
| `overlay-night` | Night curtain | `Hub/HubView.swift:164` | End Day pressed; the curtain holds | `-night -nighthold` |
| `overlay-receipt` | Sale receipts | `Inventory/SaleReceiptView.swift:223` | Three sales | `-receipt` |
| `overlay-receipt-loss` | Sale receipts, loss | `Inventory/SaleReceiptView.swift:223` | Three sales at a loss | `-receipt loss` |

## Extra states (rip, show, stream stages) (107)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `state-rip-pack-sealed` | Rip, pack sealed | `Rip/RipView.swift:3` | One normal pack, before the tear | `-uifx rich -uirip pack` |
| `state-rip-pack-opening` | Rip, cards in the stack | `Rip/RipView.swift:3` | One normal pack, torn | `-uifx rich -uirip pack -demo 0` |
| `state-rip-pack-summary` | Rip, pack summary | `Rip/RipView.swift:78` | One normal pack, finished | `-uifx rich -uirip pack -autorip` |
| `state-rip-god-opening` | Rip, god pack | `Rip/RipView+Special.swift:7` | A forced god pack, torn | `-uifx rich -uirip god -special god -demo 0` |
| `state-rip-god-summary` | Rip, god pack summary | `Rip/RipView+Special.swift:7` | A forced god pack, finished | `-uifx rich -uirip god -special god -autorip` |
| `state-rip-hits` | Rip, a booster box with Hits only | `Rip/RipView.swift:551` | A booster box, the combined stack before the swipe | `-uifx rich -uirip hits` |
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
| `state-show-trade-binder` | Show day, trader binder rows | `Show/ShowTableStage.swift:195` | A trader's binder: set, condition, PSA 10 price, and a picture that opens the card | `-uifx rich -uishow trade; swipeup:1` |
| `state-show-stash-rows` | Show day, seller stash rows | `Show/StashPanel.swift:38` | A seller's stash rows: set, condition, PSA 10 price, and a picture that opens the card | `-uifx rich -uishow stash; swipeup:1` |
| `state-show-trade-binder-card` | Show day, a binder card opened | `Show/GoodsDetailSheet.swift:234` | The sheet of one card in a trader's binder: big image, condition, PSA 10 price | `-uifx rich -uishow trade; swipeup:1, tapat:0.19,0.454` |
| `state-keep-card` | Card detail, kept for a contact | `Inventory/KeepMenu.swift:6` | A raw card kept for a contact: the Keep control shows who, and Sell is off | `-uifx rich -uiroute keptcard` |
| `state-show-keep-buyer` | Show day, buyer asks for a grade candidate | `Show/ShowTableStage.swift:360` | A buyer for a raw card with a big PSA 10 price: the orange warning, Keep for grading, and Keep | `-uifx rich -uishow keepbuy` |
| `state-store-leave` | Leave a store, then Go | `Hub/GoView.swift:6` | A game shop, then Leave: Go from the store | `-run; tap:~Leave, wait:3` |
| `state-shop-ties` | Game shop, Shop to shop | `Buy/ShopTiesViews.swift:4` | A store, the Castle at Friend with referrals, the player at the Castle | `-uifx store -uistate shopties -uiroute shop:castle; swipeup` |
| `state-back-room` | Back room, items moved in | `Hub/BackRoomView.swift:5` | A store with the back room shelving, the player at the store, items in the back room | `-uifx store -uistate backroomstock -uiroute backroom` |
| `state-floor-runner-shelves` | Store, Shelves, the floor runner setting | `Hub/CardStoreView.swift:413` | A store with the floor runner and raw cards in the back room: the Both, Singles, Sealed setting on the Shelves tab | `-uifx store -uistate floorrunner -uiroute cardStore; tap:Shelves` |
| `state-floor-runner-upgrade` | Store, Setup, the floor runner upgrade | `Model/CardStore.swift:54` | A store with the back room and no floor runner: the Floor runner row with its price at the end of the Fixtures list | `-uifx store -uistate floorrunnerbuy -uiroute cardStore; tap:Setup, swipeup:3` |
| `state-floor-runner-report` | Morning report, the floor runner line | `Model/CardStore.swift:?` | A clerk day with 60 customers, then the morning report with the Floor runner line | `-uifx store -uistate floorrunnerreport` |
| `state-floor-runner-day` | Store, Shelves, after a floor runner day | `Hub/CardStoreView.swift:413` | After a clerk day: the Shelves tab shows the last floor runner day under the setting | `-uifx store -uistate floorrunnerday -uiroute cardStore; tap:Done, tap:Shelves` |
| `state-stock-from-storage` | Stock the shelves, items in the storage unit | `Hub/CardStoreView.swift:1066` | A store and a storage unit with sealed items, no visit today | `-uifx store -uistate storedstock -uisheet stockShelves` |
| `state-counter` | Store counter | `Show/ShowDayView.swift:5` | Store counter, open | `-uifx store -uishow counter` |
| `state-counter-scene` | Store counter, a scene | `Model/CounterScenes.swift:8` | Store counter, the two-items scene (docs/67) | `-uifx store -uishow counter -scene twoItems` |
| `state-counter-seller` | Store counter, a seller | `Show/ShowDayView.swift:5` | Store counter, a seller seated | `-uifx store -uishow package` |
| `state-stream-pick-show` | Stream picker, show | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:Show a card` |
| `state-stream-pick-giveaway` | Stream picker, giveaway | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:Give away` |
| `state-stream-pick-rip` | Stream picker, rip | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:Rip` |
| `state-stream-pick-auction` | Stream picker, auction | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:~Auction` |
| `state-stream-pick-buynow` | Stream picker, buynow | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:~Buy now` |
| `state-stream-ended` | Stream summary | `Stream/StreamView.swift:36` | A live stream, ended | `-uifx rich -uistream; tap:End, tap:End stream` |
| `state-sections-sell` | Sell sheet, the items in set sections | `Inventory/SellGradeSheets.swift:300` | Rich save, three items in the sell sheet; scrolled to the Items section | `-uifx rich -uisheet sell; swipeup:3` |
| `state-sections-grade` | Grade sheet, the cards in set sections | `Inventory/SellGradeSheets.swift:471` | Rich save, cards in the grade sheet; scrolled to the Cards section | `-uifx rich -uisheet grade; swipeup:3` |
| `state-sections-away` | Inventory, Away place with set sections | `Inventory/InventoryView.swift:534` | Rich save with four raw cards at a grader: the Away place, Raw kind | `-uifx rich -uistate away -uiroute inventory:raw -inventoryPlace Away` |
| `state-sections-scrolled` | Inventory, Store place, scrolled one page | `Inventory/InventoryView.swift:277` | Store save, Inventory Store place, scrolled up one swipe: the search field and the header numbers | `-uifx store -uiroute inventory:all -inventoryPlace Store; swipeup:1` |
| `state-challenge-picker` | Record sheet, challenge picker | `Social/RecordEpisodeSheet.swift:18` | Two master set challenges run, so the sheet asks which one | `-uifx series -uisheet recordMasterSet` |
| `state-car-vehicles` | Getting around with a car, a moped, an e-bike, and a bike | `Hub/GettingAroundView.swift:?` | Rich save with three vehicles; the e-bike used 12 miles of range today | `-uifx rich -uistate vehicles -uiroute car` |
| `state-job-delivery-ebike` | Job screen, the delivery shift by e-bike | `Hub/JobView.swift:4` | Rich save with the delivery app, an e-bike, and no car | `-uifx rich -uistate deliveryebike -uiroute job` |
| `state-fill-review-start` | New to the master set, before the animation | `Rip/MasterFillViews.swift:18` | Six new cards wait above the binder | `-uifx series -uisheet masterFill` |
| `state-fill-review-end` | New to the master set, after the animation | `Rip/MasterFillViews.swift:18` | Every card is in the binder | `-uifx series -uisheet masterFill` |
| `state-theme-list` | Master sets list with the two theme binders | `Inventory/CollectionViews.swift:147` | Themes save: both theme binders started | `-uifx themes -uiroute collection; tap:Sets` |
| `state-theme-fill-review` | New to the master set, a theme binder | `Rip/MasterFillViews.swift:?` | Six TAG TEAM GX cards wait above the binder | `-uifx themes -uisheet themeFill` |
| `state-fill-challenge-summary` | Challenge rip summary with the review | `Rip/MasterFillViews.swift:124` | A rip recorded for a master set challenge | `-uifx series -uirip challenge -autorip` |
| `state-fill-offer` | Regular rip summary with Add N | `Rip/MasterFillViews.swift:160` | A regular rip while a master set is started | `-uifx rich -uirip binder -autorip` |
| `state-contacts-top` | Contacts, filters and the want hint | `Hub/ContactsView.swift:5` | Rich save with the contact network: a Trusted contact that owes a favor, a Friend and a Regular with wants | `-uifx rich -uistate contacts -uiroute contacts` |
| `state-contacts-favors` | Contacts, favors and introductions | `Hub/FavorsBox.swift:4` | An offered favor, a favor in progress, and a contact that owes a favor | `-uifx rich -uistate contacts -uiroute contacts; swipeup:1` |
| `state-contacts-book` | Contacts, the book with specialty, influence, wants, and a missed favor | `Hub/ContactsView.swift:310` | The contact book rows: specialty tag, influence, circle, wants, owes a favor, remembers a missed favor, a check-in | `-uifx rich -uistate contacts -uiroute contacts; swipeup:2` |
| `state-messages-contacts` | Messages with a favor, a found card, and a lot from an introduction | `Hub/MessagesView.swift:4` | A request to ask a contact about, a card that a contact found, and a private collector's lot | `-uifx rich -uistate contacts -uiroute messages; swipeup:1` |
| `state-show-watch-table` | Show vendor table with a Watch their table favor | `Show/ShowVendorStage.swift:64` | A regional show, one dealer table, and a favor to watch it | `-uifx rich -uishow vendorfavor` |
| `state-funding-bizloan` | Loans, a loan of the business account | `Hub/LoansView.swift:110` | A store save with a loan on the business account: the Loans box says that the business account pays it | `-uifx store -uistate bizloan -uiroute loans; swipeup:1` |
| `state-funding-inbox` | Inbox, the lease offer, a distributor bill, and a loan payment | `Model/Inbox.swift:336` | A store save: a lease offer 12 days before the term ends, a bill due in 5 days, and a loan payment due in 2 days | `-uifx store -uistate fundinginbox -uiroute inbox; swipeup:2` |
| `state-funding-bills` | Business, distributor bills with the discount and the late steps | `Hub/BusinessView.swift:347` | A store save, a Preferred account: a bill with the 2% discount, and a bill that is late with interest | `-uifx store -uistate fundingbills -uiroute business; swipeup:4` |
| `state-funding-secondary-steps` | Distributor, trade terms with the next step | `Buy/SecondaryTermsViews.swift:26` | A rich save with a seller's permit, 4 paid orders, and 61 days since the first order: prepay, and what net 15 needs | `-uifx rich -uistate secondarysteps -uiroute wholesale` |
| `state-funding-secondary-terms` | Distributor, net 30 terms with two bills | `Buy/SecondaryTermsViews.swift:38` | A rich save at net 30: the limit, the toggle, a bill with the 2% discount, and a late bill with interest | `-uifx rich -uistate secondary -uiroute wholesale` |
| `state-funding-secondary-inbox` | Inbox, secondary wholesaler bills | `Model/Inbox.swift:265` | A rich save with a secondary wholesaler bill on its discount and a late bill: the late bill is a must-answer | `-uifx rich -uistate secondary -uiroute inbox` |
| `state-funding-tab-box` | Game shop, the tab | `Buy/ShopTiesViews.swift:83` | A store, the Castle at Friend with a tab of $320 due in 2 days: the Put it on the tab choice, and the Pay the tab button | `-uifx store -uistate shopties,shoptab -uiroute shop:castle; swipeup:3` |
| `state-funding-tab-late` | Game shop, a late tab | `Buy/ShopTiesViews.swift:?` | A store, the Castle with a late tab: the late steps, and the tab closed for 54 more days | `-uifx store -uistate shopties,shoptablate -uiroute shop:castle; swipeup:2` |
| `state-funding-tab-inbox` | Inbox, a tab at a game shop | `Model/Inbox.swift:314` | A store with a late tab at the Castle: a must-answer in Bills | `-uifx store -uistate shopties,shoptablate -uiroute inbox; swipeup:2` |
| `state-funding-collector-offer` | Store, Buying, a collector's lot offer | `Hub/StoreGrowthViews.swift:150` | A store save with a lot offer from a private collector at Trusted: the cards, the cut buttons with the yes chance, and Decline | `-uifx store -uistate collectoroffer -uiroute cardStore; tap:Buying, swipeup:1` |
| `state-funding-collector-lot` | Store, Buying, a collector's lot in the cases | `Hub/StoreGrowthViews.swift:120` | A store save with a lot in the cases and one card sold: the lot line, and the payout that the store owes the collector | `-uifx store -uistate collectorlot -uiroute cardStore; tap:Buying, swipeup:1` |
| `state-funding-collector-inbox` | Inbox, a collector's lot | `Model/Inbox.swift:352` | A store save with a lot offer in the Inbox, Your store section | `-uifx store -uistate collectoroffer -uiroute inbox; swipeup:2` |
| `state-funding-contract-offer` | Business, a supply contract offer | `Hub/ContractsView.swift:19` | A store save with a supply contract offer from the Castle at Trusted: the product, the units, the price, and Sign and Decline | `-uifx store -uistate contractoffer -uiroute business; swipeup:1` |
| `state-funding-contract-active` | Business, supply contracts that run | `Hub/ContractsView.swift:39` | A store save with two contracts: one with a short delivery before and 4 of 6 units in the store, and one for a hot product with Deliver and Break | `-uifx store -uistate contractactive -uiroute business; swipeup:1` |
| `state-funding-contract-inbox` | Inbox, a delivery and a hot product | `Model/Inbox.swift:369` | A store save with a delivery in 2 days that the stock cannot fill, and a hot product that needs Deliver or Break | `-uifx store -uistate contractactive -uiroute inbox; swipeup:2` |
| `state-funding-bulk-offer` | Inventory, Bulk, a bulk contract offer | `Hub/ContractsView.swift:66` | A rich save after two sales to the card club: the offer at $35 for each 1,000 cards, with Sign and Decline | `-uifx rich -uistate bulkoffer -uiroute inventory:bulk` |
| `state-funding-bulk-active` | Inventory, Bulk, a bulk contract that runs | `Hub/ContractsView.swift:83` | A rich save with a signed bulk contract: the next pickup, the cards marked, and Mark all bulk and Clear marks | `-uifx rich -uistate bulkactive -uiroute inventory:bulk` |
| `state-funding-bulk-group` | Bulk group, For the bulk buyer | `Inventory/DetailViews.swift:900` | A rich save with a signed bulk contract: the group page has a For the bulk buyer switch | `-uifx rich -uistate bulkactive -uiroute bulk` |
| `state-funding-overstock-offer` | Business, the overstock buyer's offer | `Hub/ContractsView.swift:109` | A store save with dead stock and an offer: the items, the market value, and the three choices with the pay for each | `-uifx store -uistate liquidatoroffer -uiroute business; swipeup:1` |
| `state-funding-overstock-pay` | Business, the overstock pay on its way | `Hub/ContractsView.swift:121` | A store save after a pickup: the liquidator pays $640 in 4 days | `-uifx store -uistate liquidatorpay -uiroute business; swipeup:1` |
| `state-funding-plug-open` | Gray market, the front button | `Buy/PlugViews.swift:98` | A rich save with the plug after 6 clean orders and no open front: each offer has Prepay and Take it on a front | `-uifx rich -uistate plugfrontopen -uiroute wholesale; swipeup:6` |
| `state-funding-plug-front` | Gray market, a front that is due | `Buy/PlugViews.swift:?` | A rich save with the plug after 6 clean orders: the Front rule, and a fronted order with the debt and its due day | `-uifx rich -uistate plugfront -uiroute wholesale; swipeup:9` |
| `state-funding-plug-miss` | Gray market, the plug gone after a miss | `Buy/PlugViews.swift:52` | A rich save after a missed front: the plug is gone, and the debt stays with a Pay button | `-uifx rich -uistate plugfrontmiss -uiroute wholesale; swipeup:9` |
| `state-funding-plug-inbox` | Inbox, a plug front | `Model/Inbox.swift:287` | A rich save with a front due in 5 days: a row in Bills | `-uifx rich -uistate plugfront -uiroute inbox; swipeup:3` |
| `state-funding-renew` | Store, the lease offer with Renew 24 | `Hub/CardStoreView.swift:1011` | A store save with the landlord's offer in the last days of the term: Accept, Renew 24, Negotiate, Leave | `-uifx store -uistate offer -uiroute cardStore` |
| `state-funding-relief` | Store, the rent relief button | `Hub/CardStoreView.swift:345` | A store save two days before the rent, with a business account that is short | `-uifx store -uistate reliefshort -uiroute cardStore` |
| `state-funding-family-box` | Loans, the Family box | `Hub/LoansView.swift:37` | A rich save with no family loan: the relative by name, the terms, the amount stepper, and Ask | `-uifx rich -uiroute loans; swipeup:1` |
| `state-funding-family-loan` | Loans, a family loan with a call-back | `Hub/LoansView.swift:162` | A rich save with a family loan of $2,000 that the relative called back: Pay $100, Pay $500, Pay off | `-uifx rich -uistate familyloan -uiroute loans; swipeup:1` |
| `state-funding-advance-offer` | Business, the revenue advance offer | `Hub/BusinessView.swift:478` | A store save with 28 days of store sales: the offer from the card processor with the fee, the total, the holdback, and the APR | `-uifx store -uistate advanceoffer -uiroute business; swipeup:1` |
| `state-funding-advance-open` | Business, an open revenue advance | `Hub/BusinessView.swift:512` | A store save with a $12,000 advance open: what is left, the holdback, the minimum, Pay and Pay off | `-uifx store -uistate advanceopen -uiroute business; swipeup:1` |
| `state-funding-community-box` | Loans, the community loan form | `Hub/LoansView.swift:232` | A rich save: the amount, the term, the lenders needed and the lenders you have, and the risk | `-uifx rich -uiroute loans; swipeup:2` |
| `state-funding-community-round` | Loans, a community round that is open | `Hub/LoansView.swift:204` | A rich save with a private round open: 4 of 17 lenders joined | `-uifx rich -uistate communityround -uiroute loans; swipeup:2` |
| `state-funding-community-default` | Loans, a community loan in default | `Hub/LoansView.swift:155` | A rich save with a community loan in default: no due day, no more community loans | `-uifx rich -uistate communitydefault -uiroute loans; swipeup:1` |
| `state-funding-partners-offers` | Business, partner offers | `Hub/BusinessView.swift:567` | A store save with two offers for a share of the store: a silent partner and an active partner, with Accept and Decline | `-uifx store -uistate partnersoffer -uiroute business; swipeup:1` |
| `state-funding-partners-signed` | Business, partners with an ask | `Hub/BusinessView.swift:598` | A store save with the lease investor, a silent partner, and an active partner with trust and an ask: Accept, Decline, Buy out | `-uifx store -uistate partnerssigned -uiroute business; swipeup:1` |
| `state-funding-partners-out` | Business, a partner who wants out | `Hub/BusinessView.swift:593` | A store save with an active partner at trust 0: the buyout is due in 40 days | `-uifx store -uistate partnersout -uiroute business; swipeup:1` |
| `state-funding-partners-inbox` | Inbox, partner offers and an ask | `Model/Inbox.swift:401` | A store save with an active partner's ask and two offers in the Inbox | `-uifx store -uistate partnerssigned,partnersoffer -uiroute inbox; swipeup:2` |
| `state-funding-micro-apply` | Loans, the microloan form | `Hub/BigLoansView.swift:70` | A rich save with a seller's permit and a score of 720: what the fund offers, the limit, the decision time, and Apply | `-uifx rich -uistate microapply -uiroute loans; swipeup:1` |
| `state-funding-micro-offer` | Loans, a microloan offer to sign | `Hub/BigLoansView.swift:136` | A rich save with a microloan offer: the amount, the term, the payment, the rate, the lien, and Sign | `-uifx rich -uistate microoffer -uiroute loans; swipeup:1` |
| `state-funding-sba-gaps` | Loans, the SBA checklist with gaps | `Hub/BigLoansView.swift:44` | A store save with no history: each SBA requirement with a check mark or the gap | `-uifx store -uiroute loans; swipeup:2` |
| `state-funding-sba-apply` | Loans, the SBA form | `Hub/BigLoansView.swift:60` | A store save with 12 month-end reviews: every requirement met, the use, the limit, and Apply | `-uifx store -uistate sbaapply -uiroute loans; swipeup:2` |
| `state-funding-sba-offer` | Loans, an SBA offer to sign | `Hub/BigLoansView.swift:124` | A store save with an SBA offer: the amount, the term, the payment, the rate, the guaranty fee, the lien, and Sign | `-uifx store -uistate sbaoffer -uiroute loans; swipeup:1` |
| `state-funding-sba-loan` | Loans, an SBA loan with two missed payments | `Hub/LoansView.swift:113` | A store save with an SBA loan of the business account: the use, the fee, the lien, the guarantee, and 2 missed payments in a row | `-uifx store -uistate sbaloan -uiroute loans; swipeup:1` |
| `state-funding-sba-inbox` | Inbox, an SBA offer and a missed payment | `Model/Inbox.swift:193` | A store save with an SBA offer and an SBA loan with two missed payments: the default step | `-uifx store -uistate sbaoffer,sbaloan -uiroute inbox; swipeup:3, swipedown:1` |
| `state-funding-move-options` | Store, Setup, Move the store | `Hub/StoreMoveView.swift:3` | A store save with $40,000 in the business account: the term, each other location with its rent, build-out, traffic, and the whole cost | `-uifx store -uistate movecash -uiroute cardStore; tap:Setup, swipeup:4` |
| `state-funding-move-takeover` | Store, Setup, a lease takeover | `Hub/StoreMoveView.swift:20` | A store save with a closed rival shop: its space at the mall with key money, half the build-out, and rent 10% lower | `-uifx store -uistate movecash,movetakeover -uiroute cardStore; tap:Setup, swipeup:4` |
| `state-funding-move-building` | Store, after a move | `Hub/CardStoreView.swift:49` | A store save that moved: the BUILDING tag, the opening tasks, and the new lease | `-uifx store -uistate movecash,moved -uiroute cardStore; tap:Today` |
| `state-funding-move-inbox` | Inbox, a move and a takeover | `Model/Inbox.swift:341` | A store save with a takeover offer, and a store that moved with its build-out under way | `-uifx store -uistate movecash,movetakeover,moved -uiroute inbox; swipeup:3, swipedown:1` |

## Large text pass (16)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `large-wallet` | wallet at large text | `App/AppNav.swift:316` | Rich save, Accessibility L text | `-uifx rich -uiroute wallet` |
| `large-social` | social at large text | `App/AppNav.swift:327` | Rich save, Accessibility L text | `-uifx rich -uiroute social` |
| `large-buy` | buy at large text | `App/AppNav.swift:325` | Rich save, Accessibility L text | `-uifx rich -uiroute buy` |
| `large-settings` | settings at large text | `App/AppNav.swift:340` | Rich save, Accessibility L text | `-uifx rich -uiroute settings` |
| `large-go` | go at large text | `App/AppNav.swift:322` | Rich save, Accessibility L text | `-uifx rich -uiroute go` |
| `large-calendar` | calendar at large text | `App/AppNav.swift:336` | Rich save, Accessibility L text | `-uifx rich -uiroute calendar` |
| `large-job` | job at large text | `App/AppNav.swift:341` | Rich save, Accessibility L text | `-uifx rich -uiroute job` |
| `large-upgrades` | upgrades at large text | `App/AppNav.swift:342` | Rich save, Accessibility L text | `-uifx rich -uiroute upgrades` |
| `large-bank` | bank at large text | `App/AppNav.swift:358` | Rich save, Accessibility L text | `-uifx rich -uiroute bank` |
| `large-car` | car at large text | `App/AppNav.swift:330` | Rich save, Accessibility L text | `-uifx rich -uiroute car` |
| `large-market` | market at large text | `App/AppNav.swift:318` | Rich save, Accessibility L text | `-uifx rich -uiroute market` |
| `large-messages` | messages at large text | `App/AppNav.swift:323` | Rich save, Accessibility L text | `-uifx rich -uiroute messages` |
| `large-inbox` | inbox at large text | `App/AppNav.swift:324` | Rich save, Accessibility L text | `-uifx rich -uiroute inbox` |
| `large-inventory` | inventory at large text | `App/AppNav.swift:312` | Rich save, Accessibility L text | `-uifx rich -uiroute inventory:raw` |
| `large-cardStore` | cardStore at large text | `App/AppNav.swift:346` | Store save, Accessibility L text | `-uifx store -uiroute cardStore` |
| `large-hub` | the hub at large text | `Hub/HubView.swift:4` | Rich save, Accessibility L text | `-uifx rich` |
