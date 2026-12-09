# Greenhill Farm — approved design

## World and playable races
A cozy halfling fantasy farming world. Straight is the default camera. The four approved playable races use the existing hobbit as the reference height (100%).

| Race | Height | Silhouette |
|---|---:|---|
| Hobbit | 100% | Short, stocky, large bare feet |
| Dwarf | 132% | Broadest, muscular, characteristic beard options |
| Human | 165% | Balanced proportions |
| Elf | 175% | Slender, long limbs, pointed ears |

Use distinct proportions rather than uniformly scaling one model. Future character creation: race, sex, name, appearance. Racial mechanical bonuses are NOT approved yet; discuss before implementing. The current playable farmer stays a hobbit until character creation is implemented.

## Trade
Orders and shipping are separate physical stations. Orders have categories, deliveries and refundable pending orders. Shipping shows packed goods, value and withdrawals before dawn. A hobbit merchant travels with a low, stocky pony and an OPEN wooden cart (no canopy), delivering and collecting at dawn. Animation is cosmetic and must never block access to deliveries or earnings. Preserve the existing daily economy.


## New farm — approved 20 decisions plus home (Alpha 0.8.0)
New sessions: no prescribed backstory, no tutorial, no stamina, no season system or obligatory goal. One young protected pig Ania (three care days until adult), provisional enclosure, six plots, 20 gold, six carrot seeds and six wheat seeds, 20 feed portions (ten days for Ania). All basic tools available. Each planting needs hoed soil; harvested beds must be prepared again. Buy six additional beds for 60 G, then twelve for 180 G; remove weeds with hoe, branches with axe, stones with pickaxe. Tool kit tiers 1/2/3: costs 90/250 G, increased work speed and up to 2/3 adjacent eligible beds per action, stronger clearing. Fixed building sites, one construction at a time: initial coop 60 G / 2 days, full pig pen 100 G / 2 days, hand quern 45 G / 1 day. Animals purchased separately. Existing upgrades take days in new sessions. Current trade station, day/night and fixed prices retained. Quern takes seconds, incubation already takes days; future processing recipes can use seconds or days.

Home is a hobbit burrow, preserving round front door and grassy hillside. Expand sideways into hill, no new floors:
1. Little burrow — starter, sleeping.
2. Cozy burrow — 120 G / 2 days, extra round window, pantry 100 items.
3. Spacious burrow — 350 G / 3 days, more frontage, chimney, pantry 250.
4. Hillside estate — 850 G / 5 days, garden fence, extra wing, pantry 500.
Actual navigable interiors, cooking, furniture, additional advanced processing and races are future work. Prices/durations/three land stages/one construction slot/shared tool tiers are provisional design choices. Old schema 1/2 saves keep existing assets and legacy mechanics; new sessions use progression.

Later ideas, not implemented now: optional materials reducing construction cost, free building placement, village and shops, NPC schedules, possible dynamic economy and optional story/quests/achievements. No commitment yet to seasons or energy.

## Alpha 0.8.1 — icons and Ania's provisional pen
Unique illustrated icons for tools, construction, menus, animal groups, grades of eggs and resources, consistent across the HUD, backpack and buttons. Ania starts in a physically smaller 3.5 × 4 m fenced patch with uneven reused boards, low lean-to with straw, and two simple troughs. No mud bath or truffle foraging until the permanent 6.4 × 5.6 m enclosure is built. Keep the entrance, collision, feeding and animal navigation aligned with the actual dimensions. Existing permanent pens unchanged.

## Alpha 0.9.0 — Cozy Hobbit + cozy farming sim art direction
Approved art direction inspired by the warm, readable stylized 3D of Harvest Moon-like farming games, with original hobbit-burrow architecture. Preserve the existing four camera modes, farming progression, save format and game balance. Sunny gold, leaf green, terracotta, warm timber and cream parchment palette. More sculpted burrow details (stone arch, living roof, amber lanterns and flowers), leafy trees with fruit reserved for the orchard, lily pond and animated ripples, tiled coop roofs, fuller wheat/carrot models, expressive animals and a straw-hatted bare-footed hobbit. Shared 64×64 procedural grass, earth, wood and roof textures; batched static decoration; no required high-end post-processing. Cream/wood UI, golden selected tools, green primary actions, consistent existing icons. Generated visual concept is inspiration, not a literal rendered gameplay screenshot; no premium currency, task requirements or seasons added. Keep both existing save progression modes. Physical phone performance and exact visual fidelity need playtesting.

## Alpha 0.10.0 — Storage and backpack
Approved: no decay, no freshness penalties, no root clamps. Root cellar protects reserves from selling and feeding; fixed building west of house, 90 G, 2 days, 200 produce (currently carrots and wheat). Separate from existing pantry. Backpack uses 12/24/36/48 slots, 50 units per item/egg-grade stack, gold and tools exempt. Upgrade prices 100/300/700 G, available in backpack menu. Old saves may exceed capacity without losing anything. Harvest requires space for whole yield; deliveries and collections leave excess at source; returned basic feed overflow waits at trading post, ground feed waits at quern. Schema 4 migration. No seasonal prices or additional crops yet; later integrate potatoes and other crops with this inventory system.

## Alpha 0.10.1
Player approved uniform 20 items per stack for all items and egg grades. Same bag levels/prices, same cellar and pantry capacity. Preserve all old inventory, even above the new limit; free space or upgrade before adding more. UI reads STACK_SIZE directly.

## Alpha 0.11.0 — Interface and readability
Approved: Tools has a permanent Back-to-home action; Straight camera orthographic size is 90% of Classic, other views unchanged. Shipping quantity All applies to the selected product or egg grade even above 99; numeric controls and other menus remain unchanged. Backpack no longer lists gold; gold remains on the HUD. Clear chicken/pig Animals icon and feed portion icon. Station labels are icon-only; animal sale status remains visible. Harvest feedback is black with cream outline, displayed for 1.6 seconds and kept inside the usable screen. Wet soil darker; fertilized wet soil distinct; fertilized carrot foliage and roots 32% larger. No economy, crop yield, save schema or tool progression changes. Physical phone playtest pending.

## Alpha 0.12.0 — Individual tools and land clearing
All existing 24 beds visible without land purchase: 12 easy starter beds, six with tier-two debris and six with tier-three debris. Final larger layout deferred. Hoe, watering can and sickle affect one/two/three eligible nearby beds and work faster; axe/pickaxe clear progressively harder debris. Individual instant gold-only upgrades: hoe 90/250, watering can 100/250, sickle 120/300, axe and pickaxe 150/350. Wood and stone yield twice obstacle tier, weeds yield one fiber; all use regular bag stacks and full bag preserves obstacles. Weeds return only on vacant beds after at least three empty days, staggered across a 20-day cycle. Schema 5 migrates old shared tiers into each new tool tier; preserves purchased land and active crops. No crafting or building material requirements yet. Physical phone test pending.

## Alpha 0.13.0 — Animals and reproduction
Sex-specific chick and piglet orders, adult sow/boar orders 120 G, purchased animals start at zero trust. Both sexes retain identical fertilizer/truffle rules. Pregnant sow requires four portions; gestation pauses without full ration. Eggs record mother ID; selected incubation belongs to that hen, one egg per hen, stays in nest, cannot be sold or called away, fed remotely from supplied trough, pet locally, no new eggs while brooding. Incubation pauses without food. Older anonymous incubations assign available hens where possible. Legacy pending sex-unspecified purchases map to female. Disease immunity during gestation/brooding to be implemented with diseases in 0.14. Schema 7 migration.

## Alpha 0.14.0 — Health and Daily Care
Each eligible healthy animal has a 2% chance of illness at dawn. Pregnant animals and brooding hens are immune. Sick animals cannot reproduce; sick hens do not lay; sick pigs produce no manure or truffles. Growth still follows existing feeding and watering rules, unaffected by sickness. No death or spontaneous recovery. Species medicine (pig 30 G; poultry 15 G) ordered and collected like other supplies, consumed locally once per treatment; recover after two dawns. Visible thermometer/status plus more rest and slower wandering. Daily Care unlocked at home for 100 G, HUD read-only list of food/water/petting/health. Local lists remain free and show health. Schema 8 adds medicine and unlock fields, old records default healthy. Headless regression fixtures suppress random illnesses and use explicit rolls. No herbs yet.

## Alpha 0.15.0 — Merchant and quern
Only pending trade triggers cart visit. At dawn trade is locked, then settles once when cart stops at 8 game seconds. Purchases, livestock, and shipment proceeds become available then. Previous uncollected deliveries/proceeds remain available; order/sale edits and sleep are locked during arrival. Merchant waves while approaching. Produce orders: carrot 7 G, wheat 4 G; flour sells for 3 G (test prices). Shipping summary and cancellation/returns; visible unavailable livestock requirements. Quern queues up to 20 waiting jobs plus active recipe, wheat reserved on queue, 1 wheat -> 2 feed or 1 flour; duration 3+0.5s per wheat, overnight completes all queued jobs, output stays until collected, bag stack limits respected. Schema 9 retains old pending feed batch, prior settled merchant and existing stock. No bread until later.

Shipment summary also exposes direct cancellation of each listed animal; disabled during the locked morning arrival.

## Alpha 0.16.0 — Dwarf builders and full working days
Two independent construction jobs paid in gold at order; work begins following dawn. A one-day job ordered day 1 works day 2 and completes day 3. Two-day jobs complete day 4. Existing structures usable until upgrade finishes. Same coop/pen site cannot host concurrent building and feeder projects, other sites may run independently. All building upgrades use construction schedule, including legacy farms. Each active site has two larger bearded dwarf builders with simple hammering/walking animations and material piles. No workers on order day. Schema 10 stores job kind, remaining days and start day. Old paid projects retain remaining duration without extra charge or extra waiting day. Existing first-job fields mirrored for compatibility. No materials required. Manual visual test pending.

## Alpha 0.17.0 — Shared livestock foundation
Added LivestockRules.gd: data-driven mammal definitions, rations, fixed sale prices, reserved places, care, health, growth, production eligibility and trust yield tiers. Pigs use shared rules now; poultry keeps original food and prices, shared care/health helpers preserve behavior. Piglets eat 1 portion, adults 2, pregnant sows 4. Feed trough accepts odd portions; carrot conversion remains 2 portions per carrot. New pig sale quotes are 18 G young, 75 G adult regardless of trust; already agreed pending sales retain their recorded quote. Ania protection unchanged. Cow/sheep definitions include approved costs, growth, gestation, recovery, building capacity and durations, milk/wool yield tiers and tentative site coordinates. No new purchasable animals/buildings yet; 0.18/0.19 will connect live models, orders, construction, inventory and save state. No save schema change needed for this foundational release. Feeder upgrade prices/capacities for the new species still require approval.

## Alpha 0.18.0 — Cattle
Cowshed at (20,12), levels 4/8/12 places, 1500/2500/4000 G and 3/4/5 full working days. Cattle and calf orders, shared feed, one reserved calf per pregnancy, 8 cared growth days, 10 fed gestation days, 5-day recovery. Milk at dawn 1/2/3 by trust, no accumulation, 150 G reusable pail, sells 20 G. Separate cow medicine 50 G, common manure 2/day per healthy cared adult. Cow feeder test upgrades 150/350 G, 48/112 portions, one full day each; manual water. Cow ledger, local actions, Daily Care, trade and saves schema 11. Procedural cow, bull, calf models and movement. Sheep deferred. Visual phone test pending.

## Alpha 0.19.0 — Sheep
Sheep barn levels 6/12/18 places, 1000/1800/3000 G, 3/4/5 full work days. Female/male lambs 150 G; ewe 300 G; ram 250 G. Fixed sales 100/220/180 G. Six cared growth days, eight fully fed gestation days, three recovery days, one or two lambs (equal test chance when two spaces available; otherwise one), reserved before pregnancy. Feed 1 portion, 2 during gestation. Feeder upgrades test 150/350 G, 36/84 portions. Wool stages 0–3, adult purchases start full, healthy fed/watered adult growth, no decay at full, blocked while sick, shears 100 G, yield by trust 1/2/3, sale 30 G. Sheep medicine 30 G, shared manure 1/day. Schema 12 and merchant, petting, Daily Care integration. Sheep barn site (20,23). No processing or seasons yet. Mobile visual verification pending.

## Alpha 0.20.0 — Herd audit and stability
Fixed carrot conversion for a single hungry piglet; leftover portions returned as feed. Prevent mid-dawn mill job saves and reject invalid snapshots before replacing local save. Validate cattle/sheep feeder bounds and partial pregnancy ration credits. Order cancellation only lists nonzero pending orders, uses existing readable menu pagination and saves refunds immediately. Correct cow/sheep ledger and detail icons. Spread larger herds over expanded yards, allow called cattle/sheep to approach in evening, batch static barn meshes and fleece/head meshes while keeping animated transforms. Mixed-farm regression exercises max cattle/sheep herds, separate reserves and production, fixed sale cancellation, save rejection, and read-only Daily Care. No price/ration/yield/illness balance changes beyond restoring existing carrot conversion. Browser/mobile hardware performance is not measured by headless tests.

## Alpha 0.20.1 — breeding consistency and stability
All mammal parents must be healthy, adult, fed, watered, not listed for sale; female has no pregnancy or recovery and enough free places. Trust is irrelevant. Gestation and incubation still pause only on insufficient feed. Fertile eggs require a fed and watered healthy rooster; hens wait for a requested feeding round to finish if a rooster has not yet been served. No changes to daily poultry ration or established prices.

Alpha 0.20.1 stability: verify temp save, rotate only a valid primary; retain good backup during recovery. Individual animal menus resolve stable ID across merchant removal; invalidate stale list button geometry, close sold detail/rename. Morning feed visits are deferred during merchant approach, then available to remaining animals. Pig records validate sex, gestation, litter, recovery and integer ranges. Critical generic transactions, name, egg/stock collection and sale toggles persist immediately.

## Alpha 0.20.2 — Inventory relief and trade categories
Free home Resource Chest holds wood, stone, plant fiber, common fertilizer and all four species medicines, without expiry or stack cap; backpack capacity still applies to withdrawal. Move quantity or All. Save schema 13, legacy saves initialize empty chest. Emergency seed eligibility ignores stock that cannot generate gold (feed and medicine alone); still blocks repeat grants or available income. Tools available on legacy non-progression saves. Nest storage cap is three times coop capacity (24/48/72/108), existing eggs never deleted, laying pauses until collection. Animal orders split into poultry, pigs, cattle, sheep with locked explanations. No price changes.

## Alpha 0.20.3 — Ledger ergonomics and low-risk render optimization
Cow and sheep ledgers now use Care, Animals, Products and Petting tabs like the older species. Product rows link to individual animals; no remote collection. Individual detail back returns to barn. Additional direct trade persistence. Bed visual signatures use integer keys without building strings, display props only update when their visual tier changes, distant cattle/sheep limb/head/tail cosmetics run every fourth frame while movement and interactions remain full rate. No measured FPS claim. Major module extraction and memory leak diagnosis remain separate tasks.
