extends RefCounted
const Map = preload("res://Content/Hobbit/GreenhillMap.gd")
const Items = preload("res://Content/Hobbit/Items.gd")
const Crops = preload("res://Content/Hobbit/Crops.gd")

static func manifest() -> Dictionary:
	return {"id":"hobbit","version":1,"free":true,"dependencies":[],"races":[Map.RACE_ID],"maps":[Map.ID]}

static func install(content, items) -> String:
	var error: String=content.register_batch([manifest()])
	if not error.is_empty(): return error
	return items.register("hobbit",Items.definitions(),Crops.CROPS)
