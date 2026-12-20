extends RefCounted
# Sparse records keyed by immutable orchard slot ID. Empty sites need no record.
const Catalog=preload("res://Content/Halfling/Orchard.gd")
const Lifecycle=preload("res://Systems/PlantLifecycle.gd")
const Seasons=preload("res://Systems/SeasonSystem.gd")
const Ground=preload("res://Art/OrchardGround.gd")
const MENU:=1946
const BUY:=1947
const WATER:=1948
const FERTILIZE:=1949
const HARVEST:=1950
const REMOVE_MENU:=1951
const REMOVE_CONFIRM:=1952
const SHIP_BASE:=1953
const RETURN_BASE:=1960
const STORE_BASE:=1967
const TAKE_BASE:=1974
const FRUITS:=Catalog.TREES+Catalog.BUSHES
const BOOK:=1981
const REMOVE_BACK:=1982
const BOOK_AT:=Vector2(22.0,4.35)
const HARVEST_DURATION:=.65
const Weather=preload("res://Systems/WeatherSystem.gd")
const USE_RANGE:=1.05

static func near_book(farm:Node) -> bool:
	return farm.profile==farm.HILLS and farm.orchard_level>0 and not farm.inside_home and farm.player.distance_to(BOOK_AT)<.85

# Counts are derived, not persisted; each ready plant counts as one job.
static func tasks(farm:Node) -> Vector2i:
	if farm.profile!=farm.HILLS or farm.orchard_level<1 or farm.orchard_plants.is_empty(): return Vector2i.ZERO
	var counts:=Vector2i.ZERO
	var season:=Seasons.season(farm.day)
	for id in farm.orchard_plants:
		var record:Dictionary=farm.orchard_plants[id]
		if record.delivered_day==0: continue
		var spec:=Catalog.rules(str(id).get_slice(":",0))
		if needs_water(spec,record,season): counts.x+=1
		if Lifecycle.perennial_yield(spec,record,season)>0: counts.y+=1
	return counts

static func task_lines(farm:Node) -> Array[String]:
	var lines:Array[String]=[]
	if farm.profile!=farm.HILLS or farm.orchard_level<1: return lines
	var season:=Seasons.season(farm.day)
	for slot in Catalog.slots(farm.orchard_level):
		var record:Dictionary=farm.orchard_plants.get(slot.id,{})
		if record.is_empty() or record.delivered_day==0: continue
		var spec:=Catalog.rules(slot.species)
		var label:String="%s #%s"%[spec.name,str(slot.id).get_slice(":",1)]
		if needs_water(spec,record,season): lines.append(label+" | Needs water")
		var count:=Lifecycle.perennial_yield(spec,record,season)
		if count>0: lines.append(label+" | Ready to harvest: %d"%count)
	return lines

static func book_lines(farm:Node) -> Array[String]:
	var lines:Array[String]=[]
	if farm.profile!=farm.HILLS or farm.orchard_level<1: return lines
	var slots:=Catalog.slots(farm.orchard_level)
	var ordered:=0
	var planted:=0
	for record in farm.orchard_plants.values():
		if record.delivered_day==0: ordered+=1
		else: planted+=1
	var season:=Seasons.season(farm.day)
	var work:=tasks(farm)
	lines.append("Level %d | %d places"%[farm.orchard_level,slots.size()])
	lines.append("Empty: %d | Ordered: %d | Planted: %d"%[slots.size()-ordered-planted,ordered,planted])
	lines.append("Need water: %d | Ready to harvest: %d"%[work.x,work.y])
	for slot in slots:
		var spec:=Catalog.rules(slot.species)
		var record:Dictionary=farm.orchard_plants.get(slot.id,{})
		var label:String="%s #%s"%[spec.name,str(slot.id).get_slice(":",1)]
		if record.is_empty():
			lines.append(label+" | Empty")
			continue
		if record.delivered_day==0:
			lines.append(label+" | Ordered - arrives tomorrow")
			continue
		var mature:bool=record.age>=spec.growth_days
		var count:=Lifecycle.perennial_yield(spec,record,season)
		var fruiting:bool=mature and season in spec.fruit_seasons and record.harvest_count<spec.max_harvests
		var status:String="Dormant" if season==3 else ("Ready to harvest" if count>0 else ("Fruit growing" if fruiting else ("Mature" if mature else "Growing")))
		var care:String="Needs water" if needs_water(spec,record,season) else ("Watered today" if record.wet else "No water needed")
		var days:int=spec.fruit_days if record.harvest_count==0 else spec.regrowth_days
		lines.append("%s | %s\nGrowth %d/%d days | %s\n%s | Fruit %d/%d days\nHarvests %d/%d | Ready fruit: %d"%[label,status,record.age,spec.growth_days,care,"Fertilized" if record.fertilized else "Not fertilized",record.fruit_progress,days,record.harvest_count,spec.max_harvests,count])
	return lines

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

# A full day of care is credited before delivering the new orders.
static func dawn(farm:Node) -> bool:
	var changed:=false
	var old_season:=Seasons.season(farm.day-1)
	var season:=Seasons.season(farm.day)
	var new_year:=Seasons.year(farm.day)!=Seasons.year(farm.day-1)
	for id in farm.orchard_plants:
		var plant:Dictionary=farm.orchard_plants[id]
		if plant.delivered_day==0: continue
		var spec:=Catalog.rules(str(id).get_slice(":",0))
		var before:Dictionary=plant.duplicate()
		Lifecycle.advance_perennial(spec,plant,old_season,season,new_year)
		if before!=plant or old_season!=season: changed=true
	return deliver(farm) or changed

static func needs_water(spec:Dictionary,plant:Dictionary,season:int) -> bool:
	return not plant.is_empty() and plant.delivered_day>0 and season in spec.growth_seasons and plant.age<spec.growth_days and not plant.wet

static func can_fertilize(farm:Node,slot:Dictionary) -> bool:
	if slot.is_empty(): return false
	var plant:Dictionary=farm.orchard_plants.get(slot.id,{})
	var spec:=Catalog.rules(slot.species)
	return not plant.is_empty() and plant.delivered_day>0 and Seasons.season(farm.day)!=3 and plant.harvest_count==0 and not plant.fertilized and farm.manure>=int(spec.fertilizer_cost)

static func rain(farm:Node) -> bool:
	if farm.weather!=Weather.RAINY: return false
	var changed:=false
	var season:=Seasons.season(farm.day)
	for id in farm.orchard_plants:
		var plant:Dictionary=farm.orchard_plants[id]
		if needs_water(Catalog.rules(str(id).get_slice(":",0)),plant,season):
			plant.wet=true
			changed=true
	return changed

# Match field-tool batching: target plus at most tier-1 eligible neighbors,
# nearest first, within the tier-1 radius from the original target.
static func water(farm:Node,slot:Dictionary) -> int:
	if slot.is_empty() or near(farm).get("id","")!=slot.get("id",""): return 0
	var season:=Seasons.season(farm.day)
	var plant:Dictionary=farm.orchard_plants.get(slot.id,{})
	if not needs_water(Catalog.rules(slot.species),plant,season): return 0
	plant.wet=true
	var count:=1
	var tier:int=farm.tool_tier(1)
	var center:Vector2=slot.position
	var slots:=Catalog.slots(farm.orchard_level)
	for k in range(tier-1):
		var nearest:=float(tier-1)+.01
		var best:Dictionary={}
		for candidate in slots:
			var p:Dictionary=farm.orchard_plants.get(candidate.id,{})
			if not needs_water(Catalog.rules(candidate.species),p,season): continue
			var distance:float=center.distance_to(candidate.position)
			if distance<nearest:
				nearest=distance
				best=p
		if best.is_empty(): break
		best.wet=true
		count+=1
	farm.notice="Watered %d orchard plant(s)."%count
	commit_care(farm)
	return count

static func fertilize(farm:Node,slot:Dictionary) -> bool:
	if slot.is_empty() or near(farm).get("id","")!=slot.get("id","") or not can_fertilize(farm,slot): return false
	var spec:=Catalog.rules(slot.species)
	farm.manure-=int(spec.fertilizer_cost)
	farm.orchard_plants[slot.id].fertilized=true
	farm.notice="Fertilized for this year."
	commit_care(farm)
	return true

static func ready(farm:Node,slot:Dictionary) -> int:
	if slot.is_empty(): return 0
	var plant:Dictionary=farm.orchard_plants.get(slot.id,{})
	if plant.is_empty() or plant.delivered_day==0: return 0
	return Lifecycle.perennial_yield(Catalog.rules(slot.species),plant,Seasons.season(farm.day))

static func start_harvest(farm:Node,slot:Dictionary) -> bool:
	if farm.work_index>=0 or farm.riding or slot.is_empty() or near(farm).get("id","")!=slot.get("id",""): return false
	var count:=ready(farm,slot)
	if count<=0:
		farm.notice="No ripe fruit yet."
		return false
	if farm.bag_room(slot.species)<count:
		farm.notice="Not enough backpack room for the whole harvest."
		return false
	farm.close_menu(false)
	farm.orchard_work_slot=slot.duplicate()
	# Non-field work uses the existing animation/movement/save lock.
	farm.work_index=farm.plots.size()
	farm.work_tool=farm.HARVEST_MODE
	farm.work_elapsed=0.0
	farm.work_duration=HARVEST_DURATION
	farm.work_applied=false
	farm.work_position=farm.p(slot.position)
	var direction:Vector2=slot.position-farm.player
	if direction.length()>.05: farm.facing=direction.normalized()
	farm.target=farm.player
	farm.pending=-1
	farm.walking=false
	farm.use_finger=farm.NO_USE_FINGER
	farm.notice="Picking fruit..."
	return true

# Commit the whole batch only after the animation; check room and target again.
static func finish_harvest(farm:Node,slot:Dictionary) -> int:
	if slot.is_empty() or near(farm).get("id","")!=slot.get("id",""): return 0
	var plant:Dictionary=farm.orchard_plants.get(slot.id,{})
	if plant.is_empty() or plant.delivered_day==0: return 0
	var count:=Lifecycle.harvest_perennial(Catalog.rules(slot.species),plant,Seasons.season(farm.day),farm.bag_room(slot.species))
	if count<=0:
		farm.notice="No ripe fruit or not enough backpack room."
		return 0
	farm.stock.put(farm,"bag",slot.species,farm.bag_count(slot.species)+count)
	farm.notice="Picked %d %s."%[count,slot.species.capitalize()]
	if is_instance_valid(farm.scene_3d): Ground.refresh_plants(farm.scene_3d)
	farm.queue_redraw()
	return count

static func can_remove(farm:Node,slot:Dictionary) -> bool:
	if slot.is_empty() or farm.work_index>=0 or farm.riding: return false
	var plant:Dictionary=farm.orchard_plants.get(slot.id,{})
	return not plant.is_empty() and plant.delivered_day>0 and farm.mode==(farm.AXE_MODE if slot.species in Catalog.TREES else farm.HOE_MODE)

static func remove_confirmed(farm:Node) -> bool:
	if farm.menu!=REMOVE_MENU: return false
	var slot:=selected(farm)
	if not can_remove(farm,slot): return false
	farm.orchard_plants.erase(slot.id)
	farm.notice="Plant removed. The planting place is empty."
	farm.close_menu(false)
	commit_care(farm)
	return true

static func fruit_cellar(farm:Node,key:String,deposit:bool) -> int:
	if farm.profile!=farm.HILLS or not farm.cellar_built or key not in FRUITS: return 0
	var count:int=farm.stock.transfer(farm,"bag" if deposit else "cellar","cellar" if deposit else "bag",key,farm.quantity)
	farm.notice=("Stored %d safely." if deposit else "Returned %d to backpack.")%count if count>0 else "No room or no items to move."
	farm.save_progress()
	farm.queue_redraw()
	return count

static func commit_care(farm:Node) -> void:
	if is_instance_valid(farm.scene_3d): Ground.refresh_plants(farm.scene_3d)
	farm.save_progress()
	farm.queue_redraw()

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
		var spec:=Catalog.rules(slots[id].species)
		if p.delivered_day==0:
			if p.age!=0 or p.fruit_progress!=0 or p.harvest_count!=0 or p.wet or p.fertilized: return false
			continue
		if p.age<0 or p.age>mini(int(spec.growth_days),day-int(p.delivered_day)): return false
		if p.harvest_count<0 or p.harvest_count>spec.max_harvests: return false
		var fruit_days:int=spec.fruit_days if p.harvest_count==0 else spec.regrowth_days
		if p.fruit_progress<0 or p.fruit_progress>fruit_days: return false
		if p.age<spec.growth_days and (p.harvest_count!=0 or p.fruit_progress!=0): return false
		if p.wet and (p.age>=spec.growth_days or Seasons.season(day)==3): return false
		if p.fruit_progress>0 and (Seasons.season(day) not in spec.fruit_seasons or p.harvest_count>=spec.max_harvests): return false
	return true

static func season_text(spec:Dictionary) -> String:
	var names:=PackedStringArray()
	for season in spec.fruit_seasons: names.append(Seasons.NAMES[season])
	return " / ".join(names)
