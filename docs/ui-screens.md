# UI screen checklist

This list is the source of the UI walker (`tools/ui-walk`). `build_checklist.py` writes it. Each row is one screen or state.
The walker opens the row with the launch arguments and the steps, then saves a screenshot named by the row ID.
Run the walker with `tools/ui-walk/run.sh`. The coverage report says which rows it reached.

## Call-site counts

| Kind | Call sites in the code | Checklist entries |
| --- | --- | --- |
| sheet (.sheet + .popover) | 55 | 55 |
| cover (.fullScreenCover) | 12 | 12 |
| dialog (.confirmationDialog + .alert) | 30 | 30 |
| route (AppRoute cases) | 39 | 66 |

A sheet, cover, or dialog has one entry per call site. Two call sites that present the same screen keep two entries. The second one says which entry shows the same screen.

## Routes and pages (`AppRoute`) (66)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `route-inventory-sealed` | inventory sealed | `App/AppNav.swift:293` | Rich save, the sealed tab | `-uifx rich -uiroute inventory:sealed` |
| `route-inventory-raw` | inventory raw | `App/AppNav.swift:293` | Rich save, the raw tab | `-uifx rich -uiroute inventory:raw` |
| `route-inventory-slabs` | inventory slabs | `App/AppNav.swift:293` | Rich save, the slabs tab | `-uifx rich -uiroute inventory:slabs` |
| `route-inventory-bulk` | inventory bulk | `App/AppNav.swift:293` | Rich save, the bulk tab | `-uifx rich -uiroute inventory:bulk` |
| `route-inventory-grading` | inventory grading | `App/AppNav.swift:293` | Rich save, the grading tab | `-uifx rich -uiroute inventory:grading` |
| `route-inventoryFiltered` | filtered | `App/AppNav.swift:294` | Rich save, Raw tab with the Listed filter | `-uifx rich -uiroute filtered` |
| `route-inventory-section-pc` | inventory raw | `App/AppNav.swift:293` | Rich save, Inventory section PC | `-uifx rich -uiroute inventory:raw; tap:PC` |
| `route-inventory-section-hold` | inventory raw | `App/AppNav.swift:293` | Rich save, Inventory section Hold | `-uifx rich -uiroute inventory:raw; tap:Hold` |
| `route-inventory-section-sets` | inventory raw | `App/AppNav.swift:293` | Rich save, Inventory section Sets | `-uifx rich -uiroute inventory:raw; tap:Sets` |
| `route-inventory-section-showcase` | inventory raw | `App/AppNav.swift:293` | Rich save, Inventory section Showcase | `-uifx rich -uiroute inventory:raw; tap:Showcase` |
| `route-inventory-store-owner` | inventory raw | `App/AppNav.swift:293` | Rich save with a store, Inventory Store owner | `-uifx store -uiroute inventory:raw; tap:Store` |
| `route-wallet` | wallet | `App/AppNav.swift:295` | Rich save | `-uifx rich -uiroute wallet` |
| `route-activity` | activity | `App/AppNav.swift:296` | Rich save | `-uifx rich -uiroute activity` |
| `route-buy` | buy | `App/AppNav.swift:301` | Rich save | `-uifx rich -uiroute buy` |
| `route-buyLocal` | buyLocal | `App/AppNav.swift:302` | Rich save | `-uifx rich -uiroute buyLocal` |
| `route-social` | social | `App/AppNav.swift:303` | Rich save with an account | `-uifx rich -uiroute social` |
| `route-calendar` | calendar | `App/AppNav.swift:310` | Rich save | `-uifx rich -uiroute calendar` |
| `route-contacts` | contacts | `App/AppNav.swift:312` | Rich save, regular contacts | `-uifx rich -uiroute contacts` |
| `route-settings` | settings | `App/AppNav.swift:314` | Rich save | `-uifx rich -uiroute settings` |
| `route-job` | job | `App/AppNav.swift:315` | Rich save, no job | `-uifx rich -uiroute job` |
| `route-upgrades` | upgrades | `App/AppNav.swift:316` | Rich save | `-uifx rich -uiroute upgrades` |
| `route-wholesale` | wholesale | `App/AppNav.swift:317` | Rich save | `-uifx rich -uiroute wholesale` |
| `route-chainSites` | chainSites | `App/AppNav.swift:318` | Rich save | `-uifx rich -uiroute chainSites` |
| `route-caseSplits` | caseSplits | `App/AppNav.swift:319` | Rich save with a split invite | `-uifx rich -uiroute caseSplits` |
| `route-supplies` | supplies | `App/AppNav.swift:321` | Rich save | `-uifx rich -uiroute supplies` |
| `route-loans` | loans | `App/AppNav.swift:322` | Rich save | `-uifx rich -uiroute loans` |
| `route-market` | market | `App/AppNav.swift:297` | Rich save | `-uifx rich -uiroute market` |
| `route-goals` | goals | `App/AppNav.swift:299` | Rich save | `-uifx rich -uiroute goals` |
| `route-messages` | messages | `App/AppNav.swift:300` | Rich save with three messages | `-uifx rich -uiroute messages` |
| `route-vending` | vending | `App/AppNav.swift:298` | Rich save with one machine | `-uifx rich -uiroute vending` |
| `route-shipQueue` | shipQueue | `App/AppNav.swift:323` | Rich save | `-uifx rich -uiroute shipQueue` |
| `route-callouts` | callouts | `App/AppNav.swift:324` | Rich save | `-uifx rich -uiroute callouts` |
| `route-auctions` | auctions | `App/AppNav.swift:325` | Rich save | `-uifx rich -uiroute auctions` |
| `route-storage` | storage | `App/AppNav.swift:326` | Rich save | `-uifx rich -uiroute storage` |
| `route-go` | go | `App/AppNav.swift:299` | Rich save | `-uifx rich -uiroute go` |
| `route-rentals` | rentals | `App/AppNav.swift:327` | Rich save | `-uifx rich -uiroute rentals` |
| `route-car` | car | `App/AppNav.swift:306` | Rich save with a used car | `-uifx rich -uiroute car` |
| `route-bank` | bank | `App/AppNav.swift:331` | Rich save | `-uifx rich -uiroute bank` |
| `route-cardStore` | cardStore | `App/AppNav.swift:320` | Store save | `-uifx store -uiroute cardStore` |
| `route-business` | business | `App/AppNav.swift:328` | Store save with a business account | `-uifx store -uiroute business` |
| `route-masterSet` | masterSet | `App/AppNav.swift:309` | Rich save with a started master set | `-uifx rich -uiroute masterSet` |
| `route-card` | card | `App/AppNav.swift:306` | Rich save, a raw card | `-uifx rich -uiroute card` |
| `route-slab` | slab | `App/AppNav.swift:306` | Rich save, a slab | `-uifx rich -uiroute slab` |
| `route-sealed` | sealed | `App/AppNav.swift:307` | Rich save, a sealed item | `-uifx rich -uiroute sealed` |
| `route-bulk` | bulk | `App/AppNav.swift:308` | Rich save, a bulk group | `-uifx rich -uiroute bulk` |
| `route-store-amazon` | store amazon | `App/AppNav.swift:304` | Rich save, the amazon storefront | `-uifx rich -uiroute store:amazon` |
| `route-store-ebay` | store ebay | `App/AppNav.swift:304` | Rich save, the ebay storefront | `-uifx rich -uiroute store:ebay` |
| `route-store-facebook` | store facebook | `App/AppNav.swift:304` | Rich save, the facebook storefront | `-uifx rich -uiroute store:facebook` |
| `route-store-reseller` | store reseller | `App/AppNav.swift:304` | Rich save, the reseller storefront | `-uifx rich -uiroute store:reseller` |
| `route-store-pokemon` | store pokemon | `App/AppNav.swift:304` | Rich save, the pokemon storefront | `-uifx rich -uiroute store:pokemon` |
| `route-shop-target` | shop target | `App/AppNav.swift:305` | Rich save, the target shop | `-uifx rich -uiroute shop:target` |
| `route-shop-walmart` | shop walmart | `App/AppNav.swift:305` | Rich save, the walmart shop | `-uifx rich -uiroute shop:walmart` |
| `route-shop-bestBuy` | shop bestBuy | `App/AppNav.swift:305` | Rich save, the bestBuy shop | `-uifx rich -uiroute shop:bestBuy` |
| `route-shop-gamestop` | shop gamestop | `App/AppNav.swift:305` | Rich save, the gamestop shop | `-uifx rich -uiroute shop:gamestop` |
| `route-shop-barnes` | shop barnes | `App/AppNav.swift:305` | Rich save, the barnes shop | `-uifx rich -uiroute shop:barnes` |
| `route-shop-castle` | shop castle | `App/AppNav.swift:305` | Rich save, the castle shop | `-uifx rich -uiroute shop:castle` |
| `route-shop-topDeck` | shop topDeck | `App/AppNav.swift:305` | Rich save, the topDeck shop | `-uifx rich -uiroute shop:topDeck` |
| `route-shop-club` | shop club | `App/AppNav.swift:305` | Rich save, the club shop | `-uifx rich -uiroute shop:club` |
| `route-shop-thriftWest` | shop thriftWest | `App/AppNav.swift:305` | Rich save, the thriftWest shop | `-uifx rich -uiroute shop:thriftWest` |
| `route-shop-thriftEast` | shop thriftEast | `App/AppNav.swift:305` | Rich save, the thriftEast shop | `-uifx rich -uiroute shop:thriftEast` |
| `route-shop-antiqueMall` | shop antiqueMall | `App/AppNav.swift:305` | Rich save, the antiqueMall shop | `-uifx rich -uiroute shop:antiqueMall` |
| `route-shop-pawnShop` | shop pawnShop | `App/AppNav.swift:305` | Rich save, the pawnShop shop | `-uifx rich -uiroute shop:pawnShop` |
| `route-auctions-selling` | auctions selling | `App/AppNav.swift:325` | Rich save | `-uifx rich -uiroute auctions; tap:Selling` |
| `route-auctions-ebay` | auctions ebay | `App/AppNav.swift:325` | Rich save | `-uifx rich -uiroute auctions; tap:eBay` |
| `route-auctions-houses` | auctions houses | `App/AppNav.swift:325` | Rich save | `-uifx rich -uiroute auctions; tap:Houses` |
| `route-hub` | The hub | `Hub/HubView.swift:4` | Rich save | `-uifx rich` |

## Sheets (55)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `sheet-StoreRunViews-244` | leaveSheet | `Buy/StoreRunViews.swift:244` | Call site sheet. | `-run; tap:~Leave` |
| `sheet-StoreRunViews-773` | ConsignSheet | `Buy/StoreRunViews.swift:773` | Call site sheet. | `-uifx rich -uisheet consign` |
| `sheet-AuctionsView-47` | BidSheet | `Hub/AuctionsView.swift:47` | Call site sheet. | `-uifx rich -uisheet bid` |
| `sheet-CarView-37` | CarBuySheet | `Hub/CarView.swift:37` | Call site sheet. | `-uifx rich -uisheet carBuy` |
| `sheet-CardStoreView-90` | StockShelvesSheet | `Hub/CardStoreView.swift:90` | Call site sheet. | `-uifx store -uisheet stockShelves` |
| `sheet-CardStoreView-104` | SellSheet | `Hub/CardStoreView.swift:104` | Call site sheet. | `-uifx store -uisheet sell` |
| `sheet-CardStoreView-105` | CaseOpenSheet | `Hub/CardStoreView.swift:105` | Call site sheet. | `-uifx store -uisheet caseOpen` |
| `sheet-ContactsView-25` | AddWantSheet | `Hub/ContactsView.swift:25` | Call site sheet. | `-uifx rich -uisheet addWant` |
| `sheet-GoView-56` | CampView | `Hub/GoView.swift:56` | Call site sheet. | `-uifx rich -uisheet camp` |
| `sheet-HubView-151` | StreamSetupView | `Hub/HubView.swift:151` | Call site sheet. | `-uifx rich -uisheet streamSetup` |
| `sheet-HubView-174` | ? | `Hub/HubView.swift:174` | Call site sheet. | `-reveal` |
| `sheet-HubView-179` | ? | `Hub/HubView.swift:179` | Call site sheet. Same screen as `sheet-HubView-174`. | `-uifx rich -uisheet bills. Same screen as `sheet-HubView-174`.` |
| `sheet-HubView-189` | CampView | `Hub/HubView.swift:189` | Call site sheet. Same screen as `sheet-GoView-56`. | `-uifx rich -uisheet camp. Same screen as `sheet-GoView-56`.` |
| `sheet-RentalViews-65` | RentalStockSheet | `Hub/RentalViews.swift:65` | Call site sheet. | `-uifx rich -uisheet rentalStock` |
| `sheet-SettingsView-132` | StopRuleSheet | `Hub/SettingsView.swift:132` | Call site sheet. | `-uifx rich -uisheet stopRule` |
| `sheet-VendingViews-34` | PlaceMachineSheet | `Hub/VendingViews.swift:34` | Call site sheet. | `-uifx rich -uisheet placeMachine` |
| `sheet-VendingViews-35` | RestockSheet | `Hub/VendingViews.swift:35` | Call site sheet. | `-uifx rich -uisheet restock` |
| `sheet-CollectionViews-106` | ? | `Inventory/CollectionViews.swift:106` | Call site sheet. Same screen as `sheet-HubView-174`. | `-uifx rich -uisheet startMasterSet. Same screen as `sheet-HubView-174`.` |
| `sheet-DetailViews-173` | SellSheet | `Inventory/DetailViews.swift:173` | Call site sheet. Same screen as `sheet-CardStoreView-104`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-104`.` |
| `sheet-DetailViews-350` | SellSheet | `Inventory/DetailViews.swift:350` | Call site sheet. Same screen as `sheet-CardStoreView-104`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-104`.` |
| `sheet-DetailViews-351` | GradeSheet | `Inventory/DetailViews.swift:351` | Call site sheet. | `-uifx rich -uisheet grade` |
| `sheet-DetailViews-352` | LotSheet | `Inventory/DetailViews.swift:352` | Call site sheet. | `-uifx rich -uisheet lot` |
| `sheet-DetailViews-353` | NewPostSheet | `Inventory/DetailViews.swift:353` | Call site sheet. | `-uifx rich -uisheet newPost` |
| `sheet-DetailViews-354` | AuctionConsignSheet | `Inventory/DetailViews.swift:354` | Call site sheet. | `-uifx rich -uisheet consignAuction` |
| `sheet-DetailViews-675` | AuctionConsignSheet | `Inventory/DetailViews.swift:675` | Call site sheet. Same screen as `sheet-DetailViews-354`. | `-uifx rich -uisheet consignAuction. Same screen as `sheet-DetailViews-354`.` |
| `sheet-DetailViews-685` | SellSheet | `Inventory/DetailViews.swift:685` | Call site sheet. Same screen as `sheet-CardStoreView-104`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-104`.` |
| `sheet-DetailViews-686` | LotSheet | `Inventory/DetailViews.swift:686` | Call site sheet. Same screen as `sheet-DetailViews-352`. | `-uifx rich -uisheet lot. Same screen as `sheet-DetailViews-352`.` |
| `sheet-DetailViews-687` | CaseOpenSheet | `Inventory/DetailViews.swift:687` | Call site sheet. Same screen as `sheet-CardStoreView-105`. | `-uifx rich -uisheet caseOpen. Same screen as `sheet-CardStoreView-105`.` |
| `sheet-InventoryView-235` | SellSheet | `Inventory/InventoryView.swift:235` | Call site sheet. Same screen as `sheet-CardStoreView-104`. | `-uifx rich -uisheet sell. Same screen as `sheet-CardStoreView-104`.` |
| `sheet-InventoryView-238` | GradeSheet | `Inventory/InventoryView.swift:238` | Call site sheet. Same screen as `sheet-DetailViews-351`. | `-uifx rich -uisheet grade. Same screen as `sheet-DetailViews-351`.` |
| `sheet-InventoryView-241` | LotSheet | `Inventory/InventoryView.swift:241` | Call site sheet. Same screen as `sheet-DetailViews-352`. | `-uifx rich -uisheet lot. Same screen as `sheet-DetailViews-352`.` |
| `sheet-InventoryView-244` | CaseOpenSheet | `Inventory/InventoryView.swift:244` | Call site sheet. Same screen as `sheet-CardStoreView-105`. | `-uifx rich -uisheet caseOpen. Same screen as `sheet-CardStoreView-105`.` |
| `sheet-LookInsideSheet-160` | LookInsideSheet | `Inventory/LookInsideSheet.swift:160` | Call site sheet. | `-uifx rich -uisheet lookInside` |
| `sheet-OfferLotViews-77` | CounterSheet | `Inventory/OfferLotViews.swift:77` | Call site sheet. | `-uifx rich -uisheet counter` |
| `sheet-RipView-375` | ? | `Rip/RipView.swift:375` | Call site sheet. Same screen as `sheet-HubView-174`. | `-uifx rich -uirip pack; wait:2, tap:Stop rule. Same screen as `sheet-HubView-174`.` |
| `sheet-UnboxView-57` | PromoInfoSheet | `Rip/UnboxView.swift:57` | Call site sheet. | `-uifx rich -uisheet promoInfo` |
| `sheet-CollectionBuyViews-108` | CollectionTradeSheet | `Show/CollectionBuyViews.swift:108` | Call site sheet. | `-uifx rich -uishow collection; tap:Offer a trade from your table` |
| `sheet-CollectionBuyViews-329` | EbayLotSheet | `Show/CollectionBuyViews.swift:329` | Call site sheet. | `-uifx rich -uiroute store:ebay -openlot` |
| `sheet-GoodsDetailSheet-195` | GoodsDetailSheet | `Show/GoodsDetailSheet.swift:195` | Call site sheet. | `-uifx rich -uishow sell; tapat:0.5,0.36` |
| `sheet-ShowDayView-55` | MysteryRevealView | `Show/ShowDayView.swift:55` | Call site sheet. | `-uifx rich -uishow mystery` |
| `sheet-ShowFloorStage-67` | GradingBoothSheet | `Show/ShowFloorStage.swift:67` | Call site sheet. | `-uifx rich -uishow floor; tap:~PSA grading booth` |
| `sheet-ShowGoodsRows-70` | GoodsDetailSheet | `Show/ShowGoodsRows.swift:70` | Call site sheet. Same screen as `sheet-GoodsDetailSheet-195`. | `-uifx rich -uishow vendor carddetail. Same screen as `sheet-GoodsDetailSheet-195`.` |
| `sheet-ShowTableStage-317` | PackageOfferSheet | `Show/ShowTableStage.swift:317` | Call site sheet. | `-uifx store -uishow package; tap:Offer trade + cash` |
| `sheet-ShowVendorStage-151` | VendorTradeSheet | `Show/ShowVendorStage.swift:151` | Call site sheet. | `-uifx rich -uishow vendor tradesheet` |
| `sheet-ShowVendorStage-152` | VendorSellSheet | `Show/ShowVendorStage.swift:152` | Call site sheet. | `-uifx rich -uishow vendor; tap:~Sell to` |
| `sheet-CalloutViews-86` | CalloutReplySheet | `Social/CalloutViews.swift:86` | Call site sheet. | `-uifx rich -uisheet calloutReply` |
| `sheet-ShortsViews-55` | StartSeriesSheet | `Social/ShortsViews.swift:55` | Call site sheet. | `-uifx rich -uisheet startSeries` |
| `sheet-ShortsViews-56` | PokedexSheet | `Social/ShortsViews.swift:56` | Call site sheet. | `-uifx series -uisheet pokedex` |
| `sheet-ShortsViews-57` | PokemonSetSheet | `Social/ShortsViews.swift:57` | Call site sheet. | `-uifx rich -uisheet pokemonSet` |
| `sheet-ShortsViews-58` | CoolKeepSheet | `Social/ShortsViews.swift:58` | Call site sheet. | `-uifx rich -uisheet coolKeep` |
| `sheet-ShortsViews-60` | ? | `Social/ShortsViews.swift:60` | Call site sheet. Same screen as `sheet-HubView-174`. | `-uifx series -uiroute social; tap:~Record. Same screen as `sheet-HubView-174`.` |
| `sheet-SocialViews-55` | NewPostSheet | `Social/SocialViews.swift:55` | Call site sheet. Same screen as `sheet-DetailViews-353`. | `-uifx rich -uisheet newPost. Same screen as `sheet-DetailViews-353`.` |
| `sheet-SocialViews-56` | StreamSetupView | `Social/SocialViews.swift:56` | Call site sheet. Same screen as `sheet-HubView-151`. | `-uifx rich -uisheet streamSetup. Same screen as `sheet-HubView-151`.` |
| `sheet-StreamView-49` | ? | `Stream/StreamView.swift:49` | Call site sheet. Same screen as `sheet-HubView-174`. | `-uifx rich -uistream; tap:Show a card. Same screen as `sheet-HubView-174`.` |
| `sheet-StreamView-103` | ? | `Stream/StreamView.swift:103` | Call site sheet. Same screen as `sheet-HubView-174`. | `not wired: the buyer case sheet needs a Rip & Ship order with a case, and the fixture has none. Same screen as `sheet-HubView-174`.` |

## Full-screen covers (12)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `cover-StoreRunViews-241` | RipView | `Buy/StoreRunViews.swift:241` | Call site fullScreenCover. | `not wired: a rip cover inside a store run needs a bought pack and a tap on its rip button, and the walker cannot target it` |
| `cover-GoalsMarketViews-376` | GradeRevealStage | `Hub/GoalsMarketViews.swift:376` | Call site fullScreenCover. | `-reveal stage 0` |
| `cover-HubView-114` | ? | `Hub/HubView.swift:114` | Call site fullScreenCover. | `-demo` |
| `cover-HubView-119` | ShowDayView | `Hub/HubView.swift:119` | Call site fullScreenCover. | `-show local` |
| `cover-HubView-141` | ShowDayView | `Hub/HubView.swift:141` | Call site fullScreenCover. Same screen as `cover-HubView-119`. | `-browse. Same screen as `cover-HubView-119`.` |
| `cover-HubView-147` | StreamView | `Hub/HubView.swift:147` | Call site fullScreenCover. | `-uifx rich -uistream` |
| `cover-HubView-154` | ? | `Hub/HubView.swift:154` | Call site fullScreenCover. Same screen as `cover-HubView-114`. | `-run. Same screen as `cover-HubView-114`.` |
| `cover-HubView-197` | GameOverView | `Hub/HubView.swift:197` | Call site fullScreenCover. | `-uifx rich -uicover gameOver` |
| `cover-HubView-200` | MadeItView | `Hub/HubView.swift:200` | Call site fullScreenCover. | `-uifx rich -uicover madeIt` |
| `cover-ShowDayView-56` | RipView | `Show/ShowDayView.swift:56` | Call site fullScreenCover. Same screen as `cover-StoreRunViews-241`. | `not wired: a rip cover inside a show needs a bought pack and a tap on its rip button, and the walker cannot target it. Same screen as `cover-StoreRunViews-241`.` |
| `cover-ShortsViews-59` | WheelSpinView | `Social/ShortsViews.swift:59` | Call site fullScreenCover. | `-uifx series -uicover wheelSpin` |
| `cover-StreamView-74` | RipView | `Stream/StreamView.swift:74` | Call site fullScreenCover. Same screen as `cover-StoreRunViews-241`. | `not wired: a rip cover inside a stream needs a picked sealed item, and the picker rows have no label the walker can target. Same screen as `cover-StoreRunViews-241`.` |

## Dialogs and alerts (30)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `dialog-BuyViews-177` | ? | `Buy/BuyViews.swift:177` | Call site confirmationDialog. | `not wired: needs a tap on one offer row of a storefront, and the rows have no label the walker can target` |
| `dialog-PlugViews-52` | Prepay the plug? | `Buy/PlugViews.swift:52` | Call site confirmationDialog. | `not wired: the plug row did not show on the Buy screen in the rich save, and the prepay button lives in it` |
| `dialog-CarView-65` | Scrap your \(car.tier.name.lowercased()) for \(money(p.scrap))? | `Hub/CarView.swift:65` | Call site confirmationDialog. | `-uifx rich -uistate brokencar -uiroute car; tap:~Scrap` |
| `dialog-CarView-81` | Sell your \(car.tier.name.lowercased()) for \(money(store.carSaleValue))? | `Hub/CarView.swift:81` | Call site confirmationDialog. | `-uifx rich -uiroute car; tap:~Sell the car` |
| `dialog-CardStoreView-106` | Sign the lease? | `Hub/CardStoreView.swift:106` | Call site confirmationDialog. | `-uifx rich -uiroute cardStore; tap:~Sign the lease` |
| `dialog-CardStoreView-114` | Close the store? | `Hub/CardStoreView.swift:114` | Call site confirmationDialog. | `-uifx store -uistate offer -uiroute cardStore; tap:Leave` |
| `dialog-CardStoreView-406` | Where do these go? | `Hub/CardStoreView.swift:406` | Call site confirmationDialog. | `-uifx store -uistate mixedstock -uiroute cardStore; tap:~List all` |
| `dialog-CardStoreView-485` | ? | `Hub/CardStoreView.swift:485` | Call site confirmationDialog. | `-uifx store -uiroute cardStore; tap:~Break` |
| `dialog-CardStoreView-766` | Close today and lock up? | `Hub/CardStoreView.swift:766` | Call site confirmationDialog. | `-uifx store -uistate shift -uiroute cardStore; tap:~Lock up` |
| `dialog-GoView-57` | League night | `Hub/GoView.swift:57` | Call site confirmationDialog. | `-uifx rich -uiroute go -uiday 2; tap:~Trade night` |
| `dialog-GoView-65` | Flea market | `Hub/GoView.swift:65` | Call site confirmationDialog. | `-uifx rich -uiroute go -uiday 5; tap:~Flea market` |
| `dialog-HubView-275` | ? | `Hub/HubView.swift:275` | Call site confirmationDialog. | `-uifx store -uistate decision; tap:*If you wait` |
| `dialog-HubView-981` | Lock up \(shop.name) today? | `Hub/HubView.swift:981` | Call site confirmationDialog. | `-uifx store -uistate shift; tap:Lock up today` |
| `dialog-HubView-1017` | League night | `Hub/HubView.swift:1017` | Call site confirmationDialog. | `-uifx rich -uiday 2; tap:~Trade night` |
| `dialog-HubView-1039` | Flea market | `Hub/HubView.swift:1039` | Call site confirmationDialog. | `-uifx rich -uiday 5; tap:~Flea market` |
| `dialog-JobView-25` | Quit your job? | `Hub/JobView.swift:25` | Call site confirmationDialog. | `-uifx rich -uiroute job -uijob; tap:Quit` |
| `dialog-SettingsView-120` | Reset your save? | `Hub/SettingsView.swift:120` | Call site confirmationDialog. | `-uifx rich -uiroute settings; tap:Reset save` |
| `dialog-StorageView-90` | End the rental? | `Hub/StorageView.swift:90` | Call site confirmationDialog. | `-uifx rich -uiroute storage; tap:End the rental` |
| `dialog-CollectionViews-243` | Add \(addCount) cards to the binder? | `Inventory/CollectionViews.swift:243` | Call site confirmationDialog. | `-uifx rich -uiroute masterSet; tap:~Add all` |
| `dialog-CollectionViews-288` | Stop the \(SetLibrary.set(slug).name) master set? | `Inventory/CollectionViews.swift:288` | Call site confirmationDialog. | `-uifx rich -uiroute masterSet; swipeup:40, tap:Stop this master set` |
| `dialog-DetailViews-716` | Opening loses \(money(premium)) of case premium. You cannot close the case again. | `Inventory/DetailViews.swift:716` | Call site confirmationDialog. | `-uifx rich -uiroute sealedcase; tap:~Open` |
| `dialog-InventoryView-282` | Opening loses \(money(premium)) of case premium. You cannot close the cases again. | `Inventory/InventoryView.swift:282` | Call site confirmationDialog. | `-uifx rich -uiroute inventory:sealed; tap:Open all cases` |
| `dialog-InventoryView-296` | Move \(losers.count) card\(losers.count == 1 ?  | `Inventory/InventoryView.swift:296` | Call site confirmationDialog. | `-uifx rich -uiroute inventory:raw; tap:~Send` |
| `dialog-InventoryView-853` | Crack this slab? | `Inventory/InventoryView.swift:853` | Call site confirmationDialog. | `-uifx rich -uiroute slab; tap:Crack` |
| `dialog-InventoryView-895` | ? | `Inventory/InventoryView.swift:895` | Call site confirmationDialog. | `-uifx rich -uiroute sealed; tap:Break` |
| `dialog-InventoryView-956` | Protect \(ids.count == 1 ?  | `Inventory/InventoryView.swift:956` | Call site confirmationDialog. | `-uifx rich -uiroute card; tap:Protect` |
| `dialog-RipView-365` | Palm the \(palmAsk?.name ??  | `Rip/RipView.swift:365` | Call site confirmationDialog. | `not wired: the Palm it button shows only in a Rip & Ship rip with a big hit, so it needs a Rip & Ship order with a buyer, and the fixture has none` |
| `dialog-CalloutViews-202` | Call out \(target.flatMap { store.rival($0)?.name } ??  | `Social/CalloutViews.swift:202` | Call site confirmationDialog. | `not wired: needs a rival game shop and a tap on its call out button, and the fixture has no rival` |
| `dialog-ShortsViews-65` | End \(ending?.name ??  | `Social/ShortsViews.swift:65` | Call site confirmationDialog. | `-uifx series -uiroute social; tap:End series` |
| `dialog-StreamView-78` | End the stream? | `Stream/StreamView.swift:78` | Call site confirmationDialog. | `-uifx rich -uistream; tap:End` |

## Overlays and reports (5)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `overlay-report-reveal` | Morning report with slab reveals | `Hub/HubView.swift:176` | Three slabs back from grading | `-reveal` |
| `overlay-report-milestones` | Morning report with milestones | `Hub/HubView.swift:176` | Four milestones | `-milestones` |
| `overlay-night` | Night curtain | `Hub/HubView.swift:162` | End Day pressed | `-night` |
| `overlay-receipt` | Sale receipts | `Inventory/SaleReceiptView.swift:217` | Three sales | `-receipt` |
| `overlay-receipt-loss` | Sale receipts, loss | `Inventory/SaleReceiptView.swift:217` | Three sales at a loss | `-receipt loss` |

## Extra states (rip, show, stream stages) (25)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `state-rip-pack-sealed` | Rip, pack sealed | `Rip/RipView.swift:3` | One normal pack, before the tear | `-uifx rich -uirip pack -autorip` |
| `state-rip-pack-opening` | Rip, cards in the stack | `Rip/RipView.swift:3` | One normal pack, torn | `-uifx rich -uirip pack -autorip` |
| `state-rip-pack-summary` | Rip, pack summary | `Rip/RipView.swift:77` | One normal pack, finished | `-uifx rich -uirip pack -autorip` |
| `state-rip-god-opening` | Rip, god pack | `Rip/RipView+Special.swift:7` | A forced god pack, torn | `-uifx rich -uirip god -special god -autorip` |
| `state-rip-god-summary` | Rip, god pack summary | `Rip/RipView+Special.swift:7` | A forced god pack, finished | `-uifx rich -uirip god -special god -autorip` |
| `state-rip-hits` | Rip, Hits only queue | `Rip/RipView.swift:37` | A booster box, Hits only | `-uifx rich -uirip hits -autorip` |
| `state-rip-etb` | Rip, product with promo | `Rip/UnboxView.swift:57` | An Elite Trainer Box | `-uifx rich -uirip etb -autorip` |
| `state-rip-live` | Rip, on a stream | `Rip/RipView.swift:19` | A pack with the live layer | `-uifx rich -uirip pack -live -autorip` |
| `state-show-table` | Show day, an empty table | `Show/ShowDayView.swift:5` | A regional show, an empty table | `-uifx rich -uishow table` |
| `state-show-buy` | Show day, a buyer | `Show/ShowDayView.swift:5` | A regional show, a buyer | `-uifx rich -uishow buy` |
| `state-show-sell` | Show day, a seller | `Show/ShowDayView.swift:5` | A regional show, a seller | `-uifx rich -uishow sell` |
| `state-show-trade` | Show day, a trader | `Show/ShowDayView.swift:5` | A regional show, a trader | `-uifx rich -uishow trade` |
| `state-show-coin` | Show day, a coin flip | `Show/ShowDayView.swift:5` | A regional show, a coin flip | `-uifx rich -uishow coin` |
| `state-show-floor` | Show day, the vendor floor | `Show/ShowDayView.swift:5` | A regional show, the vendor floor | `-uifx rich -uishow floor` |
| `state-show-vendor` | Show day, one vendor table | `Show/ShowDayView.swift:5` | A regional show, one vendor table | `-uifx rich -uishow vendor` |
| `state-show-summary` | Show day, the show summary | `Show/ShowDayView.swift:5` | A regional show, the show summary | `-uifx rich -uishow summary` |
| `state-show-collection` | Show day, a collection seller | `Show/ShowDayView.swift:5` | A regional show, a collection seller | `-uifx rich -uishow collection` |
| `state-counter` | Store counter | `Show/ShowDayView.swift:5` | Store counter, open | `-uifx store -uishow counter` |
| `state-counter-seller` | Store counter, a seller | `Show/ShowDayView.swift:5` | Store counter, a seller seated | `-uifx store -uishow package` |
| `state-stream-pick-show` | Stream picker, show | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:Show a card` |
| `state-stream-pick-giveaway` | Stream picker, giveaway | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:Give away` |
| `state-stream-pick-rip` | Stream picker, rip | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:Rip` |
| `state-stream-pick-auction` | Stream picker, auction | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:~Auction` |
| `state-stream-pick-buynow` | Stream picker, buynow | `Stream/StreamView.swift:57` | A live stream with items | `-uifx rich -uistream; tap:~Buy Now` |
| `state-stream-ended` | Stream summary | `Stream/StreamView.swift:36` | A live stream, ended | `-uifx rich -uistream; tap:End, tap:End stream` |

## Large text pass (15)

| ID | Screen | Source | State | Launch and steps |
| --- | --- | --- | --- | --- |
| `large-wallet` | wallet at large text | `App/AppNav.swift:295` | Rich save, Accessibility L text | `-uifx rich -uiroute wallet` |
| `large-social` | social at large text | `App/AppNav.swift:303` | Rich save, Accessibility L text | `-uifx rich -uiroute social` |
| `large-buy` | buy at large text | `App/AppNav.swift:301` | Rich save, Accessibility L text | `-uifx rich -uiroute buy` |
| `large-settings` | settings at large text | `App/AppNav.swift:314` | Rich save, Accessibility L text | `-uifx rich -uiroute settings` |
| `large-go` | go at large text | `App/AppNav.swift:299` | Rich save, Accessibility L text | `-uifx rich -uiroute go` |
| `large-calendar` | calendar at large text | `App/AppNav.swift:310` | Rich save, Accessibility L text | `-uifx rich -uiroute calendar` |
| `large-job` | job at large text | `App/AppNav.swift:315` | Rich save, Accessibility L text | `-uifx rich -uiroute job` |
| `large-upgrades` | upgrades at large text | `App/AppNav.swift:316` | Rich save, Accessibility L text | `-uifx rich -uiroute upgrades` |
| `large-bank` | bank at large text | `App/AppNav.swift:331` | Rich save, Accessibility L text | `-uifx rich -uiroute bank` |
| `large-car` | car at large text | `App/AppNav.swift:306` | Rich save, Accessibility L text | `-uifx rich -uiroute car` |
| `large-market` | market at large text | `App/AppNav.swift:297` | Rich save, Accessibility L text | `-uifx rich -uiroute market` |
| `large-messages` | messages at large text | `App/AppNav.swift:300` | Rich save, Accessibility L text | `-uifx rich -uiroute messages` |
| `large-inventory` | inventory at large text | `App/AppNav.swift:293` | Rich save, Accessibility L text | `-uifx rich -uiroute inventory:raw` |
| `large-cardStore` | cardStore at large text | `App/AppNav.swift:320` | Store save, Accessibility L text | `-uifx store -uiroute cardStore` |
| `large-hub` | the hub at large text | `Hub/HubView.swift:4` | Rich save, Accessibility L text | `-uifx rich` |
