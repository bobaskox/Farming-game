extends RefCounted
# Sparse records keyed by immutable orchard slot ID. Empty sites need no record.
const Catalog=preload("res://Content/Halfling/Orchard.gd")
const Lifecycle=preload("res://Systems/PlantLifecycle.gd")
const Seasons=preload("res://Systems/SeasonSystem.gd")
const Ground=preload("res://Art/OrchardGround.gd")
const MENU:=1946
const BUY:=1947
const USE_RANGE:=1.05

static func near(farm:Node) -> Dictionary:
	if farm.profile!=farm.HILLS or farm.orchard_level<1 or farm.inside_home or not Catalog.BOUNDS.has_point(farm.player): return {}
	var best:Dictionary={}
	var distance:float=USE_RANGE
	for slot in Catalog.slots(farm.orchard_level):
		var d:float=farm.player.distance_to(slot.position)
		if d<distance:
			distance=d
			best=slot
	return best

static func selected(farm:Node) -> Dictionary:
	var slot:=near(farm)
	if slot.get("id","")!=farm.orchard_selected: return {}
	return slot

static func can_buy(farm:Node,slot:Dictionary) -> bool:
	return not slot.is_empty() and not farm.orchard_plants.has(slot.id) and farm.gold>=int(Catalog.rules(slot.species).price)

static func purchase(farm:Node) -> bool:
	if farm.menu!=MENU: return false
	var slot:=selected(farm)
	if not can_buy(farm,slot): return false
	var spec:=Catalog.rules(slot.species)
	var plant:=Lifecycle.perennial_state()
	plant.ordered_day=farm.day
	plant.delivered_day=0
	farm.gold-=int(spec.price)
	farm.orchard_plants[slot.id]=plant
	farm.notice="Sapling ordered. It arrives tomorrow."
	if is_instance_valid(farm.scene_3d): Ground.refresh_plants(farm.scene_3d)
	farm.save_progress()
	farm.queue_redraw()
	return true

# Called after advancing the absolute calendar, independent of merchant orders.
# A newly delivered plant has zero age and no growth is applied on delivery.
static func deliver(farm:Node) -> bool:
	var changed:=false
	for plant in farm.orchard_plants.values():
		if plant.delivered_day==0 and plant.ordered_day<farm.day:
			plant.delivered_day=farm.day
			changed=true
	return changed

static func valid(level:int,day:int,plants:Dictionary) -> bool:
	var slots:Dictionary={}
	for slot in Catalog.slots(level): slots[slot.id]=slot
	for id in plants:
		if not id is String or not slots.has(id): return false
		var p:Variant=plants[id]
		if not p is Dictionary or not p.has_all(["ordered_day","delivered_day","age","wet","fruit_progress","harvest_count","fertilized"]): return false
		for field in ["ordered_day","delivered_day","age","fruit_progress","harvest_count"]:
			if not p[field] is int: return false
		if not p.wet is bool or not p.fertilized is bool: return false
		if p.ordered_day<1 or p.ordered_day>day: return false
		if p.delivered_day==0:
			if p.ordered_day!=day: return false
		elif p.delivered_day!=p.ordered_day+1 or p.delivered_day>day: return false
		# Stage two only creates pristine plants; future care extends this validator.
		if p.age!=0 or p.fruit_progress!=0 or p.harvest_count!=0 or p.wet or p.fertilized: return false
	return true

static func season_text(spec:Dictionary) -> String:
	var names:=PackedStringArray()
	for season in spec.fruit_seasons: names.append(Seasons.NAMES[season])
	return " / ".join(names)
