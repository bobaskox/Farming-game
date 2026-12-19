extends RefCounted
# Soil, tools, crop work, fertilizer, harvest and weed regrowth.
# Stateless service: Farm owns all persisted and runtime fields. No retained Farm reference.
# Call the stable Farm methods when another subsystem is needed.
const CropCatalog = preload("res://Systems/CropCatalog.gd")
const PlantLifecycle = preload("res://Systems/PlantLifecycle.gd")
const SeasonSystem = preload("res://Systems/SeasonSystem.gd")
const WeatherSystem = preload("res://Systems/WeatherSystem.gd")

static func crop_days(farm: Node, crop: String) -> int:
	return CropCatalog.growth_days(crop)

static func crop_seed_count(farm: Node, crop: String) -> int:
	var key: String = str(CropCatalog.rules(crop).get("seed_key", ""))
	return 0 if key.is_empty() else int(farm.get(key))

# A two-cell crop occupies two real beds. Both carry identical crop state
# and reciprocal partner indexes, so any existing plot interaction can target either.
static func pumpkin_partner(farm: Node, index: int) -> int:
	if index<0 or index>=farm.plots.size(): return -1
	var uv: Vector2 = farm.plots[index].uv
	var offset := Vector2(0,1) if farm.pumpkin_vertical else Vector2(1,0)
	for j in range(farm.plots.size()):
		if farm.plots[j].uv==uv+offset: return j
	return -1

static func can_plant_on(farm: Node, index: int, crop: String) -> bool:
	if index<0 or index>=farm.plots.size() or not CropCatalog.in_season(crop,SeasonSystem.season(farm.day)): return false
	var bed: Dictionary = farm.plots[index]
	if int(bed.age)>=0 or int(bed.get("crop_partner",-1))!=-1: return false
	if farm.progression or CropCatalog.footprint(crop)>1:
		if int(bed.get("debris",0))!=0 or not bool(bed.get("prepared",false)): return false
	if CropCatalog.footprint(crop)==1: return true
	var other: int = pumpkin_partner(farm,index)
	if other<0: return false
	var second: Dictionary = farm.plots[other]
	return int(second.age)<0 and int(second.get("crop_partner",-1))==-1 and int(second.get("debris",0))==0 and bool(second.get("prepared",false))

static func sync_pair(farm: Node, index: int) -> void:
	var bed: Dictionary = farm.plots[index]
	var other: int = int(bed.get("crop_partner",-1))
	if other>=0 and other<farm.plots.size():
		var second: Dictionary = farm.plots[other]
		for key in ["age","crop","wet","fertilized","harvest_count","prepared","vacant_days"]:
			second[key]=bed.get(key,0)
		second.crop_partner=index
		if is_instance_valid(farm.scene_3d): farm.scene_3d.sync_bed(other)

static func clear_crop(farm: Node, index: int) -> void:
	if index<0 or index>=farm.plots.size(): return
	var other: int = int(farm.plots[index].get("crop_partner",-1))
	var cells: Array[int] = [index]
	if other>=0 and other<farm.plots.size() and other!=index: cells.append(other)
	for j in cells:
		var bed: Dictionary = farm.plots[j]
		bed.age=-1
		bed.vacant_days=0
		bed.wet=false
		bed.crop=""
		bed.fertilized=false
		bed.prepared=false
		bed.harvest_count=0
		bed.erase("crop_partner")
		if is_instance_valid(farm.scene_3d): farm.scene_3d.sync_bed(j)

static func can_water(bed: Dictionary) -> bool:
	var crop: String = str(bed.crop)
	return CropCatalog.requires_water(crop) and int(bed.age)>=0 and int(bed.age)<CropCatalog.growth_days(crop) and not bool(bed.wet)

static func can_fertilize(farm: Node, bed: Dictionary) -> bool:
	var crop: String = str(bed.crop)
	var cost: int = CropCatalog.fertilizer_cost(crop)
	return cost>0 and farm.manure>=cost and int(bed.age)>=0 and int(bed.age)<CropCatalog.growth_days(crop) and not bool(bed.get("fertilized",false))

static func can_harvest(farm: Node, bed: Dictionary, kind: String) -> bool:
	var crop: String = str(bed.crop)
	var rules: Dictionary = CropCatalog.rules(crop)
	if rules.is_empty() or str(rules.harvest_kind)!=kind or int(bed.age)<CropCatalog.growth_days(crop): return false
	return farm.bag_room(str(rules.product_key))>=CropCatalog.harvest_amount(crop,bool(bed.get("fertilized",false)))

# Only expire crops on a season boundary, never on loading an older save.
# Count whole plants rather than occupied cells; clear_crop releases both pumpkin tiles.
static func expire_for_season(farm: Node, previous_day: int) -> int:
	if SeasonSystem.season(previous_day)==SeasonSystem.season(farm.day) and SeasonSystem.year(previous_day)==SeasonSystem.year(farm.day): return 0
	var expired: int = 0
	var season: int = SeasonSystem.season(farm.day)
	for i in range(farm.plots.size()):
		var bed: Dictionary = farm.plots[i]
		if int(bed.age)>=0 and not CropCatalog.in_season(str(bed.crop),season):
			clear_crop(farm,i)
			expired+=1
	return expired

# Rain is a single daily benefit. It never advances growth itself.
# Wheat is deliberately excluded from wet-state changes.
static func apply_rain(farm: Node, refresh: bool=true) -> void:
	if farm.weather!=WeatherSystem.RAINY: return
	for i in range(farm.plots.size()):
		var bed: Dictionary = farm.plots[i]
		var crop: String = str(bed.crop)
		if int(bed.age)>=0 and CropCatalog.requires_water(crop):
			bed.wet=true
		elif int(bed.age)<0 and bool(bed.get("prepared",false)) and int(bed.get("debris",0))==0:
			bed.wet=true
	if refresh and is_instance_valid(farm.scene_3d): farm.scene_3d.refresh_all_beds()

static func advance_day(farm: Node) -> void:
	for bed in farm.plots:
		var crop: String = str(bed.crop)
		bed.age=PlantLifecycle.advance_annual(CropCatalog.rules(crop),int(bed.age),bool(bed.wet))
		bed.wet=false

static func fertilize_plot(farm: Node, index: int) -> void:
	if index<0 or index>=farm.plots.size() or farm.manure<=0: return
	var bed: Dictionary=farm.plots[index]
	if not can_fertilize(farm,bed):
		farm.notice="Fertilizer is only for eligible growing crops, once per plant."
		return
	var crop: String = str(bed.crop)
	farm.manure-=CropCatalog.fertilizer_cost(crop)
	bed.fertilized=true
	sync_pair(farm,index)
	farm.notice="Fertilized. Harvest will yield %d %s." % [CropCatalog.harvest_amount(crop,true),CropCatalog.rules(crop).product_key]
	if is_instance_valid(farm.scene_3d): farm.scene_3d.sync_bed(index)

static func start_work(farm: Node, index: int,tool: int) -> void:
	if tool==3:
		farm.fertilize_plot(index)
		farm.save_progress()
		return
	if farm.work_index>=0:
		return
	if not farm.plot_can_use(index,tool):
		farm.notice="Prepare the plot or select the correct tool."
		return
	var bed: Dictionary=farm.plots[index]
	var crop: String=farm.selected_crop if tool==0 else str(bed.get("crop","carrot"))
	var maturity = farm.crop_days(crop)
	if tool==0 and (bed.age>=0 or farm.crop_seed_count(crop)<=0):
		farm.notice="Already planted or no %s seeds." % crop
		return
	if tool==1 and not can_water(bed):
		farm.notice="Only growing crops that need water can be watered."
		return
	if tool in [2,farm.HARVEST_MODE] and bed.age<maturity:
		farm.notice="Not ready for harvest."
		return
	farm.work_index=index
	farm.work_tool=tool
	farm.work_crop=crop
	farm.work_elapsed=0.0
	farm.work_duration=([.95,1.35,.65][tool] if tool<3 else (.65 if tool==farm.HARVEST_MODE else 1.2))/float(farm.tool_tier(tool))
	farm.work_applied=false
	farm.work_position=farm.p(Vector2(bed.uv)+Vector2(.5,.5))
	var direction = Vector2(bed.uv)+Vector2(.5,.5)-farm.player
	if direction.length()>.05:
		farm.facing=direction.normalized()
	farm.target=farm.player
	farm.pending=-1
	farm.walking=false
	farm.notice=("Harvesting %s..." % crop if tool==farm.HARVEST_MODE else (["Sowing %s..." % crop,"Watering crops...","Cutting wheat..."][tool] if tool<3 else ("Preparing soil..." if tool==farm.HOE_MODE else "Clearing land...")))

static func tool_tier(farm: Node, tool: int) -> int:
	match tool:
		farm.HOE_MODE: return farm.hoe_level
		1: return farm.watering_level
		2: return farm.sickle_level
		farm.AXE_MODE: return farm.axe_level
		farm.PICK_MODE: return farm.pick_level
	return 1

static func apply_work_batch(farm: Node, index: int,tool: int) -> void:
	if not farm.plot_can_use(index,tool): return
	farm.apply_tool(index,tool)
	if tool not in [farm.HOE_MODE,1,2]: return
	var tier = farm.tool_tier(tool)
	var center: Vector2=farm.plots[index].uv
	var affected: Array[int]=[index]
	for k in range(tier-1):
		var chosen = -1
		var nearest = float(tier-1)+.01
		for i in range(farm.plots.size()):
			if i in affected or not farm.plot_can_use(i,tool): continue
			var distance = center.distance_to(Vector2(farm.plots[i].uv))
			if distance<nearest:
				nearest=distance
				chosen=i
		if chosen<0: break
		affected.append(chosen)
		farm.apply_tool(chosen,tool)

static func debris_resource(farm: Node, debris: int) -> String:
	return ["","fiber","wood","stone"][clampi(debris,0,3)]

static func debris_yield(farm: Node, bed: Dictionary) -> int:
	return 1 if int(bed.get("debris",0))==1 else 2*int(bed.get("hardness",1))

static func clear_debris(farm: Node, bed: Dictionary) -> bool:
	var key = farm.debris_resource(int(bed.get("debris",0)))
	if key.is_empty(): return false
	var amount = farm.debris_yield(bed)
	if farm.bag_room(key)<amount: return false
	farm.set(key,int(farm.get(key))+amount)
	bed.debris=0
	bed.hardness=1
	bed.prepared=false
	bed.vacant_days=0
	farm.notice="Collected %d %s. Hoe to prepare the soil." % [amount,key]
	return true

static func apply_tool(farm: Node, index: int,tool: int) -> void:
	if index<0 or index>=farm.plots.size(): return
	if (farm.progression or tool in [2,farm.HARVEST_MODE]) and not farm.plot_can_use(index,tool): return
	var bed: Dictionary=farm.plots[index]
	match tool:
		farm.HOE_MODE:
			if int(bed.get("debris",0))==1:
				if not farm.clear_debris(bed): return
				farm.notice="Collected 1 fiber. Hoe again to prepare the soil."
			else:
				bed.prepared=true
				bed.vacant_days=0
				bed.wet=farm.weather==WeatherSystem.RAINY
				farm.notice="Soil prepared. Choose seeds to sow."
		farm.AXE_MODE,farm.PICK_MODE:
			if not farm.clear_debris(bed): return
		0:
			var crop = farm.work_crop if farm.work_index==index and farm.work_tool==0 else farm.selected_crop
			if not can_plant_on(farm,index,crop) or farm.crop_seed_count(crop)<=0:
				farm.notice="Need empty prepared plots and seeds."
				return
			bed.age=0
			bed.vacant_days=0
			bed.crop=crop
			bed.wet=farm.weather==WeatherSystem.RAINY and CropCatalog.requires_water(crop)
			bed.fertilized=false
			bed.harvest_count=0
			if CropCatalog.footprint(crop)>1:
				bed.crop_partner=pumpkin_partner(farm,index)
				sync_pair(farm,index)
			var rules: Dictionary = CropCatalog.rules(crop)
			var seed_key: String = str(rules.seed_key)
			farm.set(seed_key,int(farm.get(seed_key))-1)
			farm.notice=str(rules.plant_notice)
		1:
			if not can_water(bed):
				farm.notice="Only growing crops that need water can be watered."
				return
			bed.wet=true
			sync_pair(farm,index)
			farm.notice="Watered. Advance the day."
		2,farm.HARVEST_MODE:
			if bed.age<farm.crop_days(str(bed.crop)):
				farm.notice="Not ready for harvest."
				return
			var crop: String = str(bed.crop)
			var product: String = str(CropCatalog.rules(crop).product_key)
			var amount: int = CropCatalog.harvest_amount(crop,bool(bed.get("fertilized",false)))
			farm.set(product,int(farm.get(product))+amount)
			farm.harvest_feedback="+%d %s" % [amount,product]
			var completed: int = int(bed.get("harvest_count",0))+1
			var limit: int = CropCatalog.max_harvests(crop)
			bed.vacant_days=0
			bed.wet=false
			if completed<limit:
				# Keep the mature plant, restart only the fruit growth interval.
				bed.harvest_count=completed
				bed.age=PlantLifecycle.annual_after_harvest(CropCatalog.rules(crop),completed)
				bed.wet=farm.weather==WeatherSystem.RAINY and CropCatalog.requires_water(crop)
				farm.notice="Harvested! %s | Harvest %d/%d." % [farm.harvest_feedback,completed,limit]
			else:
				clear_crop(farm,index)
				farm.notice="Harvested! %s in your bag." % farm.harvest_feedback
			farm.harvest_feedback_plot=index
			farm.harvest_feedback_until=farm.clock+1.6
	farm.plots[index]=bed
	if farm.soundscape!=null: farm.soundscape.play_effect(farm,farm.FarmSoundscape.effect_key(farm,tool))
	if is_instance_valid(farm.scene_3d): farm.scene_3d.sync_bed(index)

static func plot_can_use(farm: Node, index: int,tool: int) -> bool:
	if index<0 or index>=farm.plots.size(): return false
	var bed: Dictionary=farm.plots[index]
	var age: int=bed.age
	if farm.progression:
		var debris = int(bed.get("debris",0))
		if tool==farm.HOE_MODE: return age<0 and ((debris==1 and farm.bag_room("fiber")>=1) or (debris==0 and not bool(bed.get("prepared",false))))
		if tool==farm.AXE_MODE or tool==farm.PICK_MODE: return age<0 and debris==(2 if tool==farm.AXE_MODE else 3) and farm.tool_tier(tool)>=int(bed.get("hardness",1)) and farm.bag_room(farm.debris_resource(debris))>=farm.debris_yield(bed)
		if debris>0 or (tool==0 and not bool(bed.get("prepared",false))): return false
	match tool:
		0: return can_plant_on(farm,index,farm.selected_crop) and farm.crop_seed_count(farm.selected_crop)>0
		1: return can_water(bed)
		2: return can_harvest(farm,bed,"sickle")
		farm.HARVEST_MODE: return can_harvest(farm,bed,"hand")
		3: return can_fertilize(farm,bed)
	return false

static func nearest_work_plot(farm: Node) -> int:
	var chosen = -1
	var distance: float = farm.PLOT_USE_RANGE+.0001
	var player: Vector2=farm.player
	var plots: Array=farm.plots
	for i in range(plots.size()):
		var center: Vector2=plots[i].uv+Vector2(.5,.5)
		var d := player.distance_to(center)
		# Eligibility can scan the whole backpack. Only a closer plot can win.
		if d<distance and farm.plot_can_use(i,farm.mode):
			distance=d
			chosen=i
	return chosen

static func regrow_weeds(farm: Node) -> void:
	if not farm.progression: return
	for i in range(farm.plots.size()):
		var bed: Dictionary=farm.plots[i]
		if int(bed.age)>=0 or int(bed.get("debris",0))!=0:
			bed.vacant_days=0
			continue
		bed.vacant_days=mini(farm.WEED_DELAY,int(bed.get("vacant_days",0))+1)
		if int(bed.vacant_days)>=farm.WEED_DELAY and posmod(farm.day+i*7,farm.WEED_INTERVAL)==0:
			bed.debris=1
			bed.hardness=1
			bed.prepared=false
			bed.vacant_days=0

static func upgrade_tool(farm: Node, index: int) -> void:
	if index<0 or index>=farm.TOOL_KEYS.size(): return
	var key: String=farm.TOOL_KEYS[index]
	var tier = int(farm.get(key))
	if tier>=3: return
	var price: int=farm.TOOL_PRICES[index][tier-1]
	if farm.gold<price:
		farm.notice="Not enough gold."
		return
	farm.gold-=price
	farm.set(key,tier+1)
	farm.notice="%s upgraded to tier %d." % [farm.TOOL_NAMES[index],tier+1]
	farm.save_progress()

