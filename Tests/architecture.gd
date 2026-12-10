extends SceneTree

const Registry = preload("res://Core/ItemRegistry.gd")
const Items = preload("res://Content/Hobbit/Items.gd")
const Crops = preload("res://Systems/CropCatalog.gd")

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
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	farm.queue_free()
	await process_frame
	print("ARCHITECTURE ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
