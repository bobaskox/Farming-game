extends RefCounted
# Recipe batches reserve all inputs up front. Outputs stay at the station.
# No UI, save calls, timers or Farm-specific recipe IDs in these operations.
static func valid_definition(spec: Dictionary, registry) -> bool:
	if not spec.has_all(["id","station","inputs","outputs","output_store","base_seconds","batch_seconds"]): return false
	if not spec.id is String or spec.id.is_empty() or not spec.station is String or spec.station.is_empty() or not spec.output_store is String: return false
	for field in ["base_seconds","batch_seconds"]:
		if not (spec[field] is float or spec[field] is int) or not is_finite(float(spec[field])) or float(spec[field])<0.0: return false
	if float(spec.base_seconds)+float(spec.batch_seconds)<=0.0: return false
	for field in ["inputs","outputs"]:
		if not spec[field] is Dictionary or spec[field].is_empty(): return false
		for key in spec[field]:
			if not registry.by_key.has(key) or not spec[field][key] is int or int(spec[field][key])<1: return false
			if ("bag" if field=="inputs" else spec.output_store) not in registry.by_key[key].stores: return false
	return true

static func duration(spec: Dictionary, batches: int) -> float:
	return float(spec.base_seconds)+float(batches)*float(spec.batch_seconds)

static func available_batches(farm: Node, spec: Dictionary, requested: int) -> int:
	if not valid_definition(spec,farm.item_registry): return 0
	var count: int=maxi(0,requested)
	for key in spec.inputs:
		count=mini(count,int(farm.stock.amount(farm,"bag",key))/int(spec.inputs[key]))
	return count

static func reserve_inputs(farm: Node, spec: Dictionary, requested: int) -> int:
	var count: int=available_batches(farm,spec,requested)
	if count<=0: return 0
	for key in spec.inputs:
		farm.stock.put(farm,"bag",key,farm.stock.amount(farm,"bag",key)-count*int(spec.inputs[key]))
	return count

# Output storage for the existing recipes is unbounded, independent of bag room.
# Only station stores with independently bounded item counts are supported here.
static func complete_outputs(farm: Node, spec: Dictionary, batches: int) -> bool:
	if batches<=0 or not valid_definition(spec,farm.item_registry): return false
	var store: String=spec.output_store
	if store not in ["mill"]: return false
	for key in spec.outputs:
		if batches>int(farm.stock.room(farm,store,key))/int(spec.outputs[key]): return false
	for key in spec.outputs:
		farm.stock.put(farm,store,key,farm.stock.amount(farm,store,key)+batches*int(spec.outputs[key]))
	return true
