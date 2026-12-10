extends RefCounted
# Installed manifests and ownership are independent. Ownership is supplied by
# the application/platform, never by a save file. No DLC storefront is wired yet.
var packs: Dictionary={}
var races: Dictionary={}
var maps: Dictionary={}
var owned: Array[String]=[]
var load_order: Array[String]=[]

static func valid_id(value: Variant) -> bool:
	return value is String and value.is_valid_identifier()

static func valid_manifest(spec: Variant) -> bool:
	if not spec is Dictionary or not spec.has_all(["id","version","free","dependencies","races","maps"]): return false
	if not valid_id(spec.id) or not spec.version is int or spec.version<1 or not spec.free is bool: return false
	if not spec.dependencies is Array or not spec.races is Array or not spec.maps is Array: return false
	var seen: Array=[]
	for dependency in spec.dependencies:
		if not valid_id(dependency) or dependency==spec.id or dependency in seen: return false
		seen.append(dependency)
	for field in ["races","maps"]:
		seen.clear()
		for value in spec[field]:
			if not value is String or not value.begins_with(spec.id+":") or not valid_id(value.get_slice(":",1)) or value.count(":")!=1 or value in seen: return false
			seen.append(value)
	return true

# Topological order, atomic rejection of duplicates, missing dependencies or cycles.
func register_batch(definitions: Array) -> String:
	var pending: Dictionary={}
	for spec in definitions:
		if not valid_manifest(spec): return "Invalid content manifest"
		if packs.has(spec.id) or pending.has(spec.id): return "Duplicate pack: "+spec.id
		pending[spec.id]=spec.duplicate(true)
	var ordered: Array=[]
	var known: Dictionary=packs.duplicate()
	while not pending.is_empty():
		var progressed: bool=false
		for id in pending.keys():
			var spec: Dictionary=pending[id]
			var ready: bool=true
			for dep in spec.dependencies:
				if not known.has(dep):
					if not pending.has(dep): return "Missing dependency: "+dep
					ready=false
			if not ready: continue
			known[id]=spec
			ordered.append(id)
			pending.erase(id)
			progressed=true
		if not progressed: return "Cyclic pack dependencies"
	for id in ordered:
		var spec: Dictionary=known[id]
		packs[id]=spec
		load_order.append(id)
		for race in spec.races: races[race]=id
		for map_id in spec.maps: maps[map_id]=id
	return ""

func accessible(id: String) -> bool:
	var spec: Dictionary=packs.get(id,{})
	if spec.is_empty() or (not bool(spec.free) and id not in owned): return false
	for dep in spec.dependencies:
		if not accessible(dep): return false
	return true

func include_requirements(id: String, required: Dictionary) -> bool:
	if not accessible(id): return false
	if required.has(id): return true
	var spec: Dictionary=packs[id]
	required[id]=int(spec.version)
	for dep in spec.dependencies:
		if not include_requirements(dep,required): return false
	return true

func required_content(map_id: String,race_id: String,packed: Dictionary,items) -> Dictionary:
	if not maps.has(map_id) or not races.has(race_id): return {}
	var required: Dictionary={}
	if not include_requirements(maps[map_id],required) or not include_requirements(races[race_id],required): return {}
	var stores: Variant=packed.get("stores")
	if not stores is Dictionary: return {}
	for store in stores.values():
		if not store is Dictionary: return {}
		for id in store:
			if not id is String or not store[id] is int or int(store[id])<0: return {}
			if not items.items.has(id) or not include_requirements(items.items[id].pack,required): return {}
	return {"map":map_id,"race":race_id,"packs":required}

# Return a human-readable blocker, including incomplete or newer metadata.
func compatibility_error(metadata: Variant, expected_map: String, expected_race: String) -> String:
	if not metadata is Dictionary or not metadata.has_all(["map","race","packs"]) or not metadata.packs is Dictionary or metadata.packs.is_empty(): return "Invalid save content metadata"
	if not metadata.map is String or not metadata.race is String: return "Invalid save map or race"
	for id in metadata.packs:
		var version: Variant=metadata.packs[id]
		if not valid_id(id) or not version is int or version<1: return "Invalid required content"
		if not accessible(id): return "Required content unavailable: "+id
		if int(packs[id].version)<version: return "Content update required: "+id
		for dependency in packs[id].dependencies:
			if not metadata.packs.has(dependency): return "Incomplete required dependency: "+dependency
	if not maps.has(metadata.map) or not races.has(metadata.race): return "Required map or race unavailable"
	if not metadata.packs.has(maps[metadata.map]) or not metadata.packs.has(races[metadata.race]): return "Incomplete required content"
	# Only the base map has a playable scene and save validator at this stage.
	if metadata.map!=expected_map or metadata.race!=expected_race: return "Map or race not supported by this build"
	return ""
