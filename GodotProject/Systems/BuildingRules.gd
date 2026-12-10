extends RefCounted
# Pure definition-based quotes, usable with a live Node or a saved Dictionary.
static func valid_definition(spec: Dictionary) -> bool:
	if not spec.has_all(["id","site","field","boolean","min_level","prices","days","requires","action"]): return false
	if not spec.id is String or spec.id.is_empty() or not spec.field is String or spec.field.is_empty(): return false
	if not spec.site is int or spec.site<1 or not spec.action is int or spec.action<1 or not spec.boolean is bool or not spec.min_level is int or spec.min_level<0: return false
	if not spec.prices is Array or not spec.days is Array or spec.prices.is_empty() or spec.prices.size()!=spec.days.size() or not spec.requires is Dictionary: return false
	if spec.boolean and (spec.min_level!=0 or spec.prices.size()!=1): return false
	for i in range(spec.prices.size()):
		if not spec.prices[i] is int or spec.prices[i]<1 or not spec.days[i] is int or spec.days[i]<1: return false
	for key in spec.requires:
		if not key is String or not spec.requires[key] is int or spec.requires[key]<0: return false
	return true

static func quote(spec: Dictionary, state: Variant) -> Vector2i:
	if spec.is_empty(): return Vector2i.ZERO
	for key in spec.requires:
		var requirement: Variant=state.get(key)
		if not (requirement is bool or requirement is int) or int(requirement)<int(spec.requires[key]): return Vector2i.ZERO
	var value: Variant=state.get(spec.field)
	if spec.boolean and not value is bool: return Vector2i.ZERO
	if not spec.boolean and not value is int: return Vector2i.ZERO
	var index: int=int(value)-int(spec.min_level)
	if index<0 or index>=spec.prices.size(): return Vector2i.ZERO
	return Vector2i(int(spec.prices[index]),int(spec.days[index]))

static func next_value(spec: Dictionary, state: Variant) -> Variant:
	if spec.boolean: return true
	return int(state.get(spec.field))+1
