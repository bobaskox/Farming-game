extends RefCounted
const Map = preload("res://Content/Halfling/GreenhillMap.gd")
const Items = preload("res://Content/Halfling/Items.gd")
const Crops = preload("res://Content/Halfling/Crops.gd")

static func manifest() -> Dictionary:
	return {"id":"halfling","version":1,"free":true,"dependencies":[],"races":[Map.RACE_ID],"maps":[Map.ID,"halfling:hills"]}

static func install(content, items) -> String:
	var error: String=content.register_batch([manifest()])
	if not error.is_empty(): return error
	return items.register("halfling",Items.definitions(),Crops.CROPS)
