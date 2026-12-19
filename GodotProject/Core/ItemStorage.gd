extends RefCounted

# Item quantities are addressed by location and registry key. Aliases only serve old callers and saves.
const PREFIX := {"bag":"","pantry":"pantry_","cellar":"cellar_","orders":"ordered_","deliveries":"delivered_","shipment":"shipping_"}
const LOCATIONS := ["bag","pantry","cellar","orders","deliveries","shipment","resource_chest","mill"]
var trade_revision:=0
var locations := {}
var aliases := {}
var registry

func configure(catalog) -> void:
	registry = catalog
	for place in LOCATIONS:
		if not locations.has(place): locations[place] = {}
	for key in catalog.by_key:
		var item: Dictionary = catalog.by_key[key]
		for place in item.stores:
			if place not in LOCATIONS: continue
			if not locations[place].has(key): locations[place][key] = 0
			if item.has("egg_grade") or place == "resource_chest": continue
			var field := alias(str(place), str(key))
			if field != "": aliases[field] = [place, key]

func alias(place: String, key: String) -> String:
	if place == "mill":
		if key == "feed": return "mill_ready"
		if key == "flour": return "mill_flour_ready"
	if not PREFIX.has(place): return ""
	return str(PREFIX[place]) + key

func amount(farm, place: String, key: String) -> int:
	var item: Dictionary = registry.by_key.get(key, {})
	if place not in item.get("stores", []) or place not in LOCATIONS: return 0
	if item.has("egg_grade"):
		if place == "shipment": return int(farm.egg_shipping[item.egg_grade])
		if place == "bag": return int(farm.egg_stock[item.egg_grade])
	return int(locations[place].get(key, 0))

func put(farm, place: String, key: String, count: int) -> void:
	var item: Dictionary = registry.by_key[key]
	if item.has("egg_grade") and place in ["bag","shipment"]:
		var grades: Array = farm.egg_stock if place == "bag" else farm.egg_shipping
		var delta: int = count - int(grades[item.egg_grade])
		grades[item.egg_grade] = count
		if place == "bag": farm.eggs += delta
		else: farm.shipping_eggs += delta
	else:
		locations[place][key] = count
		if place=="deliveries" or place=="shipment": trade_revision+=1

func total(farm, place: String) -> int:
	var count := 0
	for key in locations[place]: count += amount(farm, place, key)
	return count

func used_slots(farm) -> int:
	var used := 0
	for key in registry.bag_keys:
		var count := amount(farm, "bag", key)
		if count > 0: used += ceili(float(count) / float(registry.by_key[key].stack))
	return used

static func bag_space(count: int, stack: int, free_slots: int) -> int:
	return maxi(0,(free_slots+ceili(float(count)/stack))*stack-count)

func room(farm, place: String, key: String) -> int:
	if not locations.has(place) or not locations[place].has(key): return 0
	match place:
		"bag":
			var count := amount(farm, place, key)
			var stack: int = registry.by_key[key].stack
			return bag_space(count,stack,farm.bag_capacity()-used_slots(farm))
		"pantry": return maxi(0, int(farm.PANTRY_CAPS[farm.house_level-1]) - total(farm, place))
		"cellar": return maxi(0, int(farm.CELLAR_CAP) - total(farm, place)) if farm.cellar_built else 0
	return 9223372036854775807 - amount(farm, place, key)

# A welcome gift can share partly filled stacks even when the bag has no
# free slots. Count slots once, then track the ones each gift item takes.
func receive_gift(farm, items: Dictionary) -> bool:
	var free_slots:int=farm.bag_capacity()-used_slots(farm)
	var overflow:=false
	for key in items:
		var count:int=items[key]
		var held:=amount(farm,"bag",key)
		var stack:int=registry.by_key[key].stack
		var carried:=mini(count,bag_space(held,stack,free_slots))
		if carried>0:
			put(farm,"bag",key,held+carried)
			free_slots-=ceili(float(held+carried)/stack)-ceili(float(held)/stack)
		if carried<count:
			put(farm,"deliveries",key,amount(farm,"deliveries",key)+count-carried)
			overflow=true
	return overflow

# A transfer reserves stock by moving it into its destination (e.g. shipment).
# Both endpoints are checked before either changes. No signals, await or save between writes.
func transfer(farm, source: String, target: String, key: String, requested: int) -> int:
	if source == target or requested <= 0: return 0
	var count := mini(requested, mini(amount(farm,source,key), room(farm,target,key)))
	if count <= 0: return 0
	put(farm, source, key, amount(farm, source, key) - count)
	put(farm, target, key, amount(farm, target, key) + count)
	return count

# Disk schema 22 stores only one copy of each quantity. Keep the public flat snapshot
# as a compatibility view for older migration routines, UI fixtures and external callers.
func pack_state(farm, flat: Dictionary, owned: bool=false) -> Dictionary:
	# The save writer owns its detached snapshot. Other callers retain deep isolation.
	var data := flat if owned else flat.duplicate(true)
	var stores := {}
	for place in LOCATIONS:
		var contents := {}
		for key in locations[place]:
			var n := amount(farm, place, key)
			if n != 0: contents[registry.by_key[key].id] = n
		stores[place] = contents
	for field in aliases: data.erase(field)
	for field in ["resource_chest","eggs","shipping_eggs","egg_stock","egg_shipping","extra_stock"]:
		data.erase(field)
	data.stores = stores
	return data

func unpack_state(farm, packed: Dictionary, owned: bool=false) -> Dictionary:
	if not packed.get("stores") is Dictionary or packed.stores.size() != LOCATIONS.size(): return {}
	var data := packed.duplicate(not owned)
	data.erase("stores")
	for field in aliases:
		if data.has(field): return {}
		if field in farm.save_field_index: data[field] = 0
	for field in ["resource_chest","eggs","shipping_eggs","egg_stock","egg_shipping","extra_stock"]:
		if data.has(field): return {}
	data.merge({"eggs":0,"shipping_eggs":0,"egg_stock":[0,0,0,0],"egg_shipping":[0,0,0,0],"resource_chest":{},"extra_stock":{}})
	for key in farm.RESOURCE_KEYS: data.resource_chest[key] = 0
	for place in LOCATIONS:
		var contents: Variant = packed.stores.get(place)
		if not contents is Dictionary: return {}
		for id in contents:
			var n: Variant = contents[id]
			if not registry.items.has(id) or not n is int or n < 0: return {}
			var item: Dictionary = registry.items[id]
			var key: String = item.storage_key
			if not locations[place].has(key): return {}
			var field := alias(place,key)
			if item.has("egg_grade") and place in ["bag","shipment"]:
				var stock: Array = data.egg_stock if place == "bag" else data.egg_shipping
				stock[item.egg_grade] = n
				if place == "bag": data.eggs += n
				else: data.shipping_eggs += n
			elif place == "resource_chest" and key in farm.RESOURCE_KEYS: data.resource_chest[key] = n
			elif field in farm.save_field_index: data[field] = n
			else:
				if not data.extra_stock.has(place): data.extra_stock[place] = {}
				data.extra_stock[place][key] = n
	return data

func extra_snapshot(farm) -> Dictionary:
	var result := {}
	for place in LOCATIONS:
		for key in locations[place]:
			if not is_extra(farm,place,key): continue
			var n := amount(farm,place,key)
			if n == 0: continue
			if not result.has(place): result[place] = {}
			result[place][key] = n
	return result

func is_extra(farm, place: String, key: String) -> bool:
	if not locations.has(place) or not locations[place].has(key): return false
	if registry.by_key[key].has("egg_grade") and place in ["bag","shipment"]: return false
	if place == "resource_chest": return key not in farm.RESOURCE_KEYS
	return alias(place,key) not in farm.save_field_index
