extends RefCounted
# Pure lifecycle rules; no Farm reference, no rendering, no inventory mutation.
# Annual beds retain their historic age/harvest_count format.
static func valid_annual(spec: Dictionary) -> bool:
	if not spec.has_all(["growth_days","water","yield","fertilized_yield","fertilizer_cost","regrowth_days","max_harvests","seasons","footprint","seed_key","product_key","harvest_kind"]): return false
	for key in ["growth_days","yield","fertilized_yield","fertilizer_cost","regrowth_days","max_harvests","footprint"]:
		if not spec[key] is int or spec[key]<0: return false
	if spec.growth_days<1 or spec.yield<1 or spec.fertilized_yield<spec.yield or spec.max_harvests<1 or spec.footprint not in [1,2]: return false
	if spec.regrowth_days>spec.growth_days or (spec.max_harvests>1 and spec.regrowth_days<1): return false
	return spec.water is bool and spec.seed_key is String and spec.product_key is String and spec.harvest_kind in ["hand","sickle"] and valid_seasons(spec.seasons)

static func valid_seasons(value: Variant) -> bool:
	if not value is Array or value.is_empty(): return false
	var seen: Array = []
	for season in value:
		if not season is int or season<0 or season>3 or season in seen: return false
		seen.append(season)
	return true

static func advance_annual(spec: Dictionary, age: int, wet: bool) -> int:
	if age<0 or spec.is_empty(): return age
	return mini(int(spec.growth_days),age+1) if not bool(spec.water) or wet else age

static func annual_after_harvest(spec: Dictionary, completed: int) -> int:
	return int(spec.growth_days)-int(spec.regrowth_days) if completed<int(spec.max_harvests) else -1

# Separate state for persistent plants: juvenile growth and fruit progress are independent.
# This is a tested foundation, not a playable orchard or a purchase/harvest UI.
static func valid_perennial(spec: Dictionary) -> bool:
	if not spec.has_all(["growth_days","growth_seasons","fruit_seasons","fruit_days","regrowth_days","max_harvests","water_young","yield","fertilized_yield","fertilizer_cost"]): return false
	for key in ["growth_days","fruit_days","regrowth_days","max_harvests","yield","fertilized_yield","fertilizer_cost"]:
		if not spec[key] is int or spec[key]<1: return false
	return spec.water_young is bool and spec.fertilized_yield>=spec.yield and valid_seasons(spec.growth_seasons) and valid_seasons(spec.fruit_seasons)

static func perennial_state() -> Dictionary:
	return {"age":0,"wet":false,"fruit_progress":0,"harvest_count":0,"fertilized":false}

# Advance the completed day, then apply the arriving day's season/year boundary.
# A juvenile that becomes mature at dawn starts fruit growth on the following day.
static func advance_perennial(spec: Dictionary, state: Dictionary, old_season: int, new_season: int, new_year: bool) -> void:
	if int(state.age)<int(spec.growth_days):
		if old_season in spec.growth_seasons and (not bool(spec.water_young) or bool(state.wet)):
			state.age=mini(int(spec.growth_days),int(state.age)+1)
	elif old_season in spec.fruit_seasons and int(state.harvest_count)<int(spec.max_harvests):
		var days: int = int(spec.fruit_days) if int(state.harvest_count)==0 else int(spec.regrowth_days)
		state.fruit_progress=mini(days,int(state.fruit_progress)+1)
	state.wet=false
	if new_season not in spec.fruit_seasons: state.fruit_progress=0
	if new_year:
		state.harvest_count=0
		state.fertilized=false
		state.fruit_progress=0

static func perennial_yield(spec: Dictionary, state: Dictionary, season: int) -> int:
	if season not in spec.fruit_seasons or int(state.age)<int(spec.growth_days) or int(state.harvest_count)>=int(spec.max_harvests): return 0
	var days: int = int(spec.fruit_days) if int(state.harvest_count)==0 else int(spec.regrowth_days)
	if int(state.fruit_progress)<days: return 0
	return int(spec.fertilized_yield if bool(state.fertilized) else spec.yield)

# Caller must confirm inventory room before committing; no partial or duplicate yield.
static func harvest_perennial(spec: Dictionary, state: Dictionary, season: int, room: int) -> int:
	var count: int = perennial_yield(spec,state,season)
	if count<=0 or room<count: return 0
	state.harvest_count=int(state.harvest_count)+1
	state.fruit_progress=0
	return count
