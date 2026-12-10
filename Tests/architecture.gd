extends SceneTree

const Registry = preload("res://Core/ItemRegistry.gd")
const Items = preload("res://Content/Hobbit/Items.gd")
const Crops = preload("res://Systems/CropCatalog.gd")
const Trade = preload("res://Systems/TradeSystem.gd")

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var registry := Registry.new()
	check(registry.register("hobbit", Items.definitions(), Crops.CROPS) == "", "Register base items")
	check(registry.bag_keys.size() == 33 and registry.items.size() == 40, "All carried items and equipment")
	for crop in Crops.CROPS.values():
		check(registry.by_key.has(crop.product_key) and registry.by_key.has(crop.seed_key), "Catalog references")
	var sample := {"key":"sample","name":"Sample","category":"metal","icon":"stone","stack":7,"stores":["bag"]}
	check(registry.register("fixture", [sample, sample], {}) != "" and registry.items.size() == 40, "Atomic duplicate rejection")
	check(registry.register("fixture", [sample], {}) == "" and registry.items.has("fixture:sample"), "Namespaced extension")
	sample.crop = "absent"
	check(registry.register("invalid", [sample], {}) != "", "Reject broken crop reference")
	check(registry.price("carrots", 3, true) == 9 and registry.price("carrots", 3) == 8, "Winter spread")
	var farm = load("res://Farm.tscn").instantiate()
	root.add_child(farm)
	var legacy_path := ProjectSettings.globalize_path("res://../Tests/fixtures/alpha-0.22.9.save")
	var old: Dictionary = farm.read_single_save(legacy_path)
	check(not old.is_empty() and farm.restore_state(old), "Load actual Alpha 0.22.9 binary fixture")
	check(farm.gold == 4121 and farm.cellar_carrots == 17 and farm.egg_stock[2] == 3 and farm.delivered_feed == 9, "Legacy assets survive")
	check(farm.mill_pending == 3 and farm.mill_queue.size() == 1 and farm.construction_jobs.size() == 1, "Legacy jobs survive")
	var path := "user://architecture-fixture.save"
	check(farm.write_save(path), "Persist migrated state")
	var restored: Dictionary = farm.read_single_save(path)
	var original: Dictionary = farm.snapshot_state()
	check(restored == original and farm.restore_state(restored), "Exact legacy snapshot after disk round trip")
	var f := FileAccess.open(path,FileAccess.READ)
	var payload: Dictionary = f.get_var(false)
	f.close()
	check(payload.schema == 22 and not payload.state.has("cellar_carrots") and payload.state.stores.cellar["hobbit:carrots"] == 17, "Store canonical IDs once")
	sample.erase("crop")
	sample.stores = ["bag","cellar"]
	check(farm.item_registry.register("fixture",[sample],{}) == "", "Install isolated test item")
	farm.stock.configure(farm.item_registry)
	farm.stock.put(farm,"cellar","fixture:sample",80)
	check(farm.stock.transfer(farm,"cellar","bag","fixture:sample",4) == 4, "Move extension stock")
	check(farm.stock.transfer(farm,"bag","bag","fixture:sample",9) == 0, "Reject self transfer")
	check(farm.stock.transfer(farm,"bag","pantry","fixture:sample",9) == 0, "Reject wrong warehouse")
	check(farm.write_save(path), "Write extension stock")
	farm.stock.put(farm,"bag","fixture:sample",0)
	check(farm.restore_state(farm.read_save(path)) and farm.bag_count("fixture:sample") == 4, "Restore registered extension stock")
	# Compare catalog prices with every legacy item order index.
	farm.day = 1
	farm.merchant_pending = false
	for kind in Trade.ITEM_ORDER_KEYS:
		check(Trade.item_order_price(farm,kind) == farm.ORDER_PRICES[kind], "Base order price %d" % kind)
	var before_gold: int = farm.gold
	var before_order: int = farm.stock.amount(farm,"orders","seeds")
	check(Trade.place_item_order(farm,"seeds",3) == 3, "Catalog order")
	check(farm.gold == before_gold-6 and farm.stock.amount(farm,"orders","seeds") == before_order+3, "Order reserves money once")
	farm.cancel_order(0,2)
	check(farm.gold == before_gold-2 and farm.stock.amount(farm,"orders","seeds") == before_order+1, "Partial refund")
	var sale_fixture := {"key":"sale","name":"Sale fixture","category":"crop","icon":"stone","stack":20,"stores":["bag","shipment"],"sell":7,"season_prices":[7,8,9,10]}
	check(farm.item_registry.register("fixture",[sale_fixture],{}) == "", "Register isolated sale item")
	farm.stock.configure(farm.item_registry)
	farm.stock.put(farm,"bag","fixture:sale",3)
	var before_quote: int = farm.shipment_value()
	check(Trade.pack_product(farm,"fixture:sale",2) == 2, "Generic packing")
	check(farm.shipment_value() == before_quote+14, "Registry shipment valuation")
	farm.day = 31
	farm.merchant_pending = true
	check(farm.shipment_value() == before_quote+14, "Shipment quote across season boundary")
	check(Trade.pack_product(farm,"fixture:sale",1) == 0 and Trade.place_item_order(farm,"seeds",1) == 0, "Closed merchant blocks mutations")
	farm.merchant_pending = false
	# Existing menu actions use the same registry prices, not duplicated constants.
	farm.day = 1
	farm.item_registry.by_key["seeds"].buy = 4
	var menu_gold: int = farm.gold
	var menu_order: int = farm.ordered_seeds
	farm.open_menu(farm.ORDER_SEEDS_MENU)
	farm.quantity = 2
	farm.menu_action(10)
	check(farm.gold == menu_gold-8 and farm.ordered_seeds == menu_order+2, "Menu uses registry purchase price")
	farm.cancel_order(0,2)
	check(farm.gold == menu_gold and farm.ordered_seeds == menu_order, "Menu order refund uses registry price")
	farm.item_registry.by_key["seeds"].buy = 2
	# Empty the bag for deterministic delivery and egg grade tests.
	for key in farm.item_registry.bag_keys:
		farm.stock.put(farm,"bag",key,0)
	for key in Trade.delivery_keys(farm):
		farm.stock.put(farm,"deliveries",key,0)
	farm.stock.put(farm,"deliveries","wheat",7)
	farm.collect_delivery()
	farm.collect_delivery()
	check(farm.wheat == 7 and farm.delivery_item_count() == 0, "Repeated delivery cannot duplicate stock")
	farm.stock.put(farm,"bag","egg_2",4)
	var prior_grade: int = farm.egg_shipping[2]
	var prior_eggs: int = farm.shipping_eggs
	farm.pack_all_eggs()
	check(farm.eggs == 0 and farm.egg_shipping[2] == prior_grade+4 and farm.shipping_eggs == prior_eggs+4, "Pack all preserves grades and totals")
	farm.pack_all_eggs()
	check(farm.shipping_eggs == prior_eggs+4, "Repeated egg packing cannot duplicate stock")
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	farm.queue_free()
	await process_frame
	print("ARCHITECTURE ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
