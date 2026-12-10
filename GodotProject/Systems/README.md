# Farm systems

One authoritative state lives in Farm.gd. These services are stateless RefCounted scripts; each operation receives the active Farm as its first argument. Farm retains compatibility methods for UI, scene code, saves and tests. No module keeps a persistent reference to Farm, and modules do not preload one another. Cross-system operations use Farm's stable methods. LivestockRules is the shared pure data/rules layer.

- **SaveSystem.gd** (10 functions): Snapshot, migration, validation, durable local persistence and restore.
- **CropSystem.gd** (14 functions): Soil, tools, crop work, fertilizer, harvest and weed regrowth.
- **TradeSystem.gd** (23 functions): Orders, shipments, refunds, animal sales and merchant settlement.
- **InventorySystem.gd** (22 functions): Stack capacity, storage, collection, emergency relief and quern queue.
- **ConstructionSystem.gd** (12 functions): Quotes, work crews, site conflicts, progress and upgrades.
- **AnimalSystem.gd** (94 functions): Animal records, daily care, production, growth, breeding and health.

Do not duplicate persisted fields in services. Add new persistent keys and migration rules in Farm and SaveSystem together. Keep the end-of-day orchestration in Farm until an explicit day lifecycle refactor. Use existing regression fixtures for behavior changes; do not change balances during structural refactors.
