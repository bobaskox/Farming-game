extends RefCounted

# Qualified IDs are independent of labels, icons and old save field names.
var items: Dictionary = {}
var bag_keys: Array[String] = []
var by_key: Dictionary = {}
const STORES := ["bag", "pantry", "cellar", "resource_chest", "orders", "deliveries", "shipment", "mill", "equipment"]

func register(pack: String, definitions: Array, crops: Dictionary) -> String:
	if not pack.is_valid_identifier(): return "Invalid package ID"
	var batch := {}
	var keys := {}
	for entry in definitions:
		if not entry is Dictionary or not entry.has_all(["key","name","icon","category","stores","stack"]):
			return "Incomplete item definition"
		if not entry.key is String or not entry.key.is_valid_identifier(): return "Invalid item key"
		var id: String = pack + ":" + entry.key
		var key: String = entry.key if pack == "halfling" else id
		if items.has(id) or batch.has(id) or by_key.has(key): return "Duplicate item " + id
		if not entry.stack is int or entry.stack < 1: return "Invalid stack for " + id
		if not entry.name is String or entry.name.is_empty() or not entry.category is String or entry.category.is_empty() or not entry.icon is String: return "Invalid item metadata " + id
		if not entry.stores is Array or entry.stores.is_empty(): return "Missing storage for " + id
		for place in entry.stores:
			if place not in STORES: return "Unknown store in " + id
		if entry.has("crop") and not crops.has(entry.crop): return "Unknown crop in " + id
		for field in ["buy","sell"]:
			if entry.has(field) and (not entry[field] is int or entry[field] < 0): return "Invalid price in " + id
		for field in ["season_prices","buy_seasons"]:
			if not entry.has(field): continue
			if not entry[field] is Array or entry[field].size() != 4: return "Invalid seasons in " + id
			for price in entry[field]:
				if not price is int or price < 0: return "Invalid season price in " + id
		var record: Dictionary = entry.duplicate(true)
		record.id = id
		record.pack = pack
		record.storage_key = key
		record.tradable = entry.has("buy") or entry.has("sell")
		batch[id] = record
		keys[key] = id
	for key in keys:
		var record: Dictionary = batch[keys[key]]
		items[record.id] = record
		by_key[key] = record
		if "bag" in record.stores: bag_keys.append(key)
	return ""

func price(key: String, season: int, buying: bool = false) -> int:
	var item: Dictionary = by_key.get(key, {})
	var seasonal: Array = item.get("buy_seasons" if buying else "season_prices", [])
	if season >= 0 and season < seasonal.size(): return int(seasonal[season])
	return int(item.get("buy" if buying else "sell", 0))
