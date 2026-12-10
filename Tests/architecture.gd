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
	print("ARCHITECTURE ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
