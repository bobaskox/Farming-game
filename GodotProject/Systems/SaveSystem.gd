extends RefCounted
# Snapshot, migration, validation, durable local persistence and restore.
# Stateless service: Farm owns all persisted and runtime fields. No retained Farm reference.
# Call the stable Farm methods when another subsystem is needed.
const LivestockRules = preload("res://LivestockRules.gd")
const CropCatalog = preload("res://Systems/CropCatalog.gd")
const WeatherSystem = preload("res://Systems/WeatherSystem.gd")
const ConstructionSystem = preload("res://Systems/ConstructionSystem.gd")
const Production = preload("res://Systems/ProductionSystem.gd")
const Tasks = preload("res://Systems/TaskRules.gd")
const HomeLayout = preload("res://Systems/HomeLayout.gd")

static func snapshot_state(farm: Node) -> Dictionary:
	return _collect_state(farm,true)

# Only the synchronous writer can borrow nested values. It never mutates
# or retains them. Public snapshots still own every nested record.
static func _collect_state(farm: Node, detach: bool) -> Dictionary:
	var data = {}
	for key in farm.SAVE_FIELDS:
		var value: Variant=farm.get(key)
		data[key]=value.duplicate(true) if detach and (value is Array or value is Dictionary) else value
	data.resource_chest = {}
	for key in farm.RESOURCE_KEYS: data.resource_chest[key] = farm.resource_chest[key]
	data.extra_stock = farm.stock.extra_snapshot(farm)
	return data

const PRIOR_QUOTES:={15:"ordered_female_calves",16:"ordered_male_calves",17:"ordered_cows",18:"ordered_bulls",19:"ordered_cow_medicine",20:"ordered_female_lambs",21:"ordered_male_lambs",22:"ordered_ewes",23:"ordered_rams","milk":"shipping_milk","wool":"shipping_wool"}

static func validate_state(farm: Node, data: Dictionary) -> bool:
	if not data.get("house_level") is int or not HomeLayout.valid_layout(data.get("home_layout"),int(data.house_level)): return false
	var extra: Variant = data.get("extra_stock", {})
	if not extra is Dictionary: return false
	for place in extra:
		if not place is String or not extra[place] is Dictionary: return false
		for key in extra[place]:
			if not key is String or not farm.stock.is_extra(farm,place,key): return false
			if not extra[place][key] is int or extra[place][key] < 0: return false
			if farm.profile!=farm.HILLS and key in farm.OrchardState.FRUITS and extra[place][key]>0: return false
	for key in farm.SAVE_FIELDS:
		if not data.has(key): return false
		if typeof(data[key])!=typeof(farm.initial_state[key]): return false
	if data.orchard_level<0 or data.orchard_level>3 or (farm.profile!=farm.HILLS and data.orchard_level!=0): return false
	if not farm.OrchardState.valid(data.orchard_level,data.day,data.orchard_plants): return false
	if data.welcome_step<0 or data.welcome_step>farm.Welcome.SUPPLIES: return false
	if not farm.PonyCare.valid(data.pony_state): return false
	if data.saddle and farm.profile!=farm.HILLS: return false
	if data.riding and (not data.saddle or data.pony_state.get("growth",-1)!=farm.PonyCare.GROWTH): return false
	if not data.pony_state.is_empty() and (farm.profile!=farm.HILLS or (not farm.sandbox_mode and data.day<farm.PonyCare.ARRIVAL)): return false
	if data.welcome_step!=0:
		if data.day not in [1,farm.PonyCare.ARRIVAL] or data.merchant_day!=data.day or farm.profile!=farm.HILLS or farm.sandbox_mode or not data.pony_state.is_empty(): return false
		if data.merchant_pending and (data.day==1 or not data.pony_cart): return false
	if data.pond_open_day!=0 and (data.pond_open_day!=data.day or farm.SeasonSystem.season(data.day)!=3): return false
	if data.bucket_level<1 or data.bucket_level>3 or data.poured.size()!=6: return false
	for k in 6:
		var units=data.poured[k]
		if not units is int or units<0: return false
		if units==0: continue
		if k not in farm.Care.KINDS or data.get(farm.Care.WATER[k]): return false
		var count:int=data.hens+data.rooster_count+data.chick_ages.size() if k==0 else data[["","","","pig_data","cow_data","sheep_data"][k]].size()
		if units>=count*(2 if data.weather==WeatherSystem.HOT else 1): return false
	if data.bucket_water<0 or data.bucket_water>4*data.bucket_level or data.water_times.size()!=6: return false
	for stamp in data.water_times:
		if not stamp is float or not is_finite(stamp) or (stamp<0 and stamp not in [-2.0,-1.0]): return false
	for key in farm.SAVE_INT_FIELDS:
		if int(data[key])<0: return false
	if int(data.legacy_carrot_orders)>int(data.ordered_carrots): return false
	if bool(data.legacy_shipment_quote) and not bool(data.merchant_pending): return false
	for key in data.old_hills_quotes:
		if farm.profile!=farm.HILLS or not PRIOR_QUOTES.has(key): return false
		var units=data.old_hills_quotes[key]
		if not units is int or units<=0 or units>data[PRIOR_QUOTES[key]]: return false
	if data.legacy_orders.size()!=3: return false
	for pair in [["3","ordered_hens"],["5","ordered_roosters"],["14","ordered_wheat"]]:
		if not data.legacy_orders.has(pair[0]) or not data.legacy_orders[pair[0]] is int or int(data.legacy_orders[pair[0]])<0 or int(data.legacy_orders[pair[0]])>int(data[pair[1]]): return false
	if data.resource_chest.size()!=farm.RESOURCE_KEYS.size(): return false
	for key in farm.RESOURCE_KEYS:
		if not data.resource_chest.has(key) or not data.resource_chest[key] is int or int(data.resource_chest[key])<0: return false
	if int(data.day)<1 or int(data.camera_mode)>=farm.CAMERA_NAMES.size() or int(data.mode)>farm.HARVEST_MODE: return false
	if int(data.weather)>WeatherSystem.HOT: return false
	if int(data.coop_level)<1 or int(data.coop_level)>4 or int(data.pig_pen_level)<1 or int(data.pig_pen_level)>4: return false
	if int(data.feeder_level)<1 or int(data.feeder_level)>3 or int(data.pig_feeder_level)<1 or int(data.pig_feeder_level)>3: return false
	if int(data.graphics_quality)>1 or int(data.sound_level)>100 or float(data.day_elapsed)<0 or not is_finite(float(data.day_elapsed)): return false
	if not data.player.is_finite() or data.player.x<farm.MAP_MIN or data.player.x>farm.MAP_MAX or data.player.y<farm.MAP_MIN or data.player.y>farm.MAP_MAX: return false
	if not CropCatalog.has_crop(str(data.selected_crop)) or data.plots.size()!=farm.initial_state.plots.size(): return false
	if int(data.house_level)<1 or int(data.house_level)>4 or int(data.land_level)>2 or int(data.tool_level)<1 or int(data.tool_level)>3: return false
	for key in farm.TOOL_KEYS:
		if int(data[key])<1 or int(data[key])>3: return false
	var stored_total: int=0
	for n in extra.get("cellar",{}).values(): stored_total += n
	for key in farm.CELLAR_KEYS:
		if "cellar_"+key in farm.save_field_index: stored_total+=int(data["cellar_"+key])
	if int(data.bag_level)<1 or int(data.bag_level)>4 or stored_total>farm.CELLAR_CAP: return false
	if not bool(data.cellar_built) and stored_total>0: return false
	if data.construction_jobs.size()>farm.MAX_BUILDS: return false
	var occupied_sites: Array=[]
	for job in data.construction_jobs:
		if not ConstructionSystem.valid_saved_job(data,job): return false
		if job.kind==farm.Orchard.KIND and farm.profile!=farm.HILLS: return false
		var target: String="site:%d" % farm.construction_site(int(job.kind))
		if not Tasks.reserve(occupied_sites,target,farm.MAX_BUILDS): return false
	if data.construction_jobs.is_empty():
		if int(data.construction_kind)!=0 or int(data.construction_days)!=0: return false
	elif int(data.construction_kind)!=int(data.construction_jobs[0].kind) or int(data.construction_days)!=int(data.construction_jobs[0].remaining): return false
	if not Production.valid_saved_queue(data): return false
	if bool(data.merchant_pending) and int(data.merchant_day)!=int(data.day): return false
	var extra_pantry := 0
	for n in extra.get("pantry",{}).values(): extra_pantry += n
	if extra_pantry + int(data.pantry_carrots)+int(data.pantry_wheat)+int(data.pantry_feed)+int(data.pantry_seeds)>farm.PANTRY_CAPS[int(data.house_level)-1]: return false
	if not bool(data.coop_built) and int(data.hens)+int(data.rooster_count)+data.chick_ages.size()+data.incubating.size()+int(data.ordered_hens)+int(data.ordered_chicks)+int(data.ordered_male_chicks)+int(data.ordered_roosters)>0: return false
	if not bool(data.pen_built) and data.pig_data.size()+int(data.ordered_pigs)+int(data.ordered_male_piglets)+int(data.ordered_sows)+int(data.ordered_boars)>1: return false
	var original_plots:Array=farm.initial_state.plots
	for i in range(data.plots.size()):
		var bed: Variant=data.plots[i]
		if not bed is Dictionary or not bed.has_all(["uv","age","wet","crop"]): return false
		if not bed.uv is Vector2 or not bed.age is int or not bed.wet is bool or not bed.crop is String: return false
		for key in ["prepared","fertilized"]:
			if bed.has(key) and not bed[key] is bool: return false
		for key in ["debris","hardness","vacant_days"]:
			if bed.has(key) and not bed[key] is int: return false
		if bed.uv!=original_plots[i].uv or int(bed.age)<-1 or (str(bed.crop)!="" and not CropCatalog.has_crop(str(bed.crop))): return false
		if (bed.age==-1)!=(bed.crop==""): return false
		if bed.age>=0 and bed.age>farm.crop_days(bed.crop): return false
		var partner: Variant = bed.get("crop_partner",-1)
		if not partner is int: return false
		if bed.age>=0 and CropCatalog.footprint(bed.crop)==2:
			if partner<0 or partner>=data.plots.size() or partner==i: return false
			var second: Variant = data.plots[partner]
			if not second is Dictionary or not second.has_all(["uv","age","wet","crop"]): return false
			if not second.uv is Vector2 or not bed.uv is Vector2: return false
			var delta: Vector2 = second.uv-bed.uv
			if delta not in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]: return false
			if second.get("crop_partner",-1)!=i or str(second.crop)!=str(bed.crop): return false
			for key in ["age","wet","fertilized","harvest_count","prepared","vacant_days"]:
				if second.get(key,0)!=bed.get(key,0): return false
			if not bool(bed.get("prepared",false)) or int(bed.get("debris",0))!=0: return false
		elif partner!=-1: return false
		var count: Variant = bed.get("harvest_count",0)
		if not count is int or count<0 or count>=(1 if bed.age<0 else CropCatalog.max_harvests(bed.crop)): return false
		if count>0 and int(bed.age)<CropCatalog.growth_days(str(bed.crop))-CropCatalog.regrowth_days(str(bed.crop)): return false
		if int(bed.age)>=0 and ((not CropCatalog.requires_water(str(bed.crop)) and bool(bed.wet)) or (CropCatalog.fertilizer_cost(str(bed.crop))==0 and bool(bed.get("fertilized",false)))): return false
		if int(bed.get("debris",0)) not in [0,1,2,3] or int(bed.get("hardness",1)) not in [1,2,3]: return false
		if int(bed.get("vacant_days",0))<0 or int(bed.get("vacant_days",0))>farm.WEED_DELAY: return false
		if bool(data.progression) and int(bed.age)>=0 and (int(bed.get("debris",0))>0 or not bool(bed.get("prepared",false))): return false
	for key in ["egg_stock","egg_shipping"]:
		if data[key].size()!=4: return false
		for amount in data[key]:
			if not amount is int or amount<0: return false
	if data.hen_data.size()!=data.hens or data.rooster_data.size()!=data.rooster_count or data.chick_data.size()!=data.chick_ages.size() or data.chick_male.size()!=data.chick_ages.size(): return false
	if data.incubating.size()!=data.incubating_male.size() or data.incubating.size()!=data.incubation_quality.size() or data.incubating.size()!=data.incubating_hen_ids.size(): return false
	var brooding_ids = {}
	for parent_id in data.incubating_hen_ids:
		if not parent_id is int or parent_id<0: return false
		if parent_id==0: continue
		if brooding_ids.has(parent_id): return false
		var found_parent = false
		for hen in data.hen_data:
			if hen is Dictionary and int(hen.get("id",0))==parent_id and not bool(hen.get("for_sale",false)): found_parent=true
		if not found_parent: return false
		brooding_ids[parent_id]=true
	if data.hens+data.rooster_count+data.chick_data.size()+data.incubating.size()+data.ordered_hens+data.ordered_chicks+data.ordered_male_chicks+data.ordered_roosters>farm.COOP_CAPACITIES[data.coop_level-1]: return false
	if data.pig_data.size()+data.ordered_pigs+data.ordered_male_piglets+data.ordered_sows+data.ordered_boars>farm.PIG_CAPACITIES[data.pig_pen_level-1]: return false
	var seen = {}
	var hills: bool=farm.profile==farm.HILLS
	var protected_count = 0
	var litter_count = 0
	for key in ["hen_data","chick_data","rooster_data","pig_data","cow_data","sheep_data"]:
		for record in data[key]:
			if not record is Dictionary or not record.has_all(["id","name","age","trust","petted","custom_name","lifetime_eggs","cared_days"]): return false
			if int(record.id)<1 or int(record.id)>=int(data.next_bird_id) or seen.has(record.id) or int(record.trust)<0 or int(record.trust)>farm.LivestockRules.TRUST_MAX: return false
			seen[record.id]=true
			if record.has("pair_day") or record.has("partner_id"):
				if not record.get("pair_day") is int or not record.get("partner_id") is int: return false
				if record.pair_day<1 or record.pair_day>data.day or record.partner_id<1 or record.partner_id>=data.next_bird_id: return false
			if key=="chick_data" and record.has("mother_id"):
				if not record.mother_id is int or record.mother_id<1 or record.mother_id>=data.next_bird_id: return false
			if not record.get("sick",false) is bool or not record.get("treatment_days",0) is int: return false
			var remaining_treatment = int(record.get("treatment_days",0))
			if remaining_treatment<0 or remaining_treatment>farm.TREATMENT_DAYS or (remaining_treatment>0 and not bool(record.get("sick",false))): return false
			if bool(record.get("sick",false)) and (brooding_ids.has(record.id) or int(record.get("pregnancy",0))>0): return false
			if bool(record.get("for_sale",false)) and int(record.get("sale_price",0))<=0: return false
			if key in ["pig_data","cow_data","sheep_data"]:
				var credit: Variant=record.get("feed_credit",0)
				if not credit is int or int(credit)<0 or int(credit)>(1 if key=="sheep_data" else 2): return false
				if int(credit)>0 and (int(record.get("pregnancy",0))<=0 or bool(record.get("fed",false))): return false
			if key=="pig_data":
				if not record.has_all(["male","growth","fed","protected","special_ania","coat","pregnancy","litter","recovery","mother_id","lifetime_piglets","truffle_day"]): return false
				if int(record.growth)<0 or int(record.growth)>farm.PIG_GROWTH or int(record.coat)<0 or int(record.coat)>3 or int(record.litter)<0 or int(record.litter)>4: return false
				if not record.male is bool or not record.fed is bool: return false
				if not record.mother_id is int or int(record.mother_id)<-1: return false
				for field in ["growth","pregnancy","litter","recovery","lifetime_piglets","truffle_day"]:
					if not record[field] is int or int(record[field])<0: return false
				if int(record.pregnancy)>farm.PIG_PREGNANCY or int(record.recovery)>farm.PIG_RECOVERY: return false
				if int(record.litter) not in ([2,3,4] if int(record.pregnancy)>0 else [0]): return false
				if record.has("birth_count") and (not record.birth_count is int or int(record.litter)!=2 or int(record.birth_count) not in [1,2]): return false
				if int(record.pregnancy)>0 and (bool(record.male) or int(record.growth)<farm.PIG_GROWTH or bool(record.get("for_sale",false)) or int(record.recovery)>0): return false
				litter_count+=int(record.litter)
				if farm.profile!=farm.LEGACY:
					if not record.special_ania is bool or not record.protected is bool: return false
					if record.special_ania!=record.protected: return false
					if record.special_ania and (hills or record.name!="Ania" or record.male or record.coat!=0): return false
				if bool(record.protected):
					protected_count+=1
					if bool(record.get("for_sale",false)): return false
	if int(data.cow_level)>3 or int(data.cow_feeder_level)<1 or int(data.cow_feeder_level)>3: return false
	var cow_cap = 0 if int(data.cow_level)==0 else int(LivestockRules.SPECIES.cow.capacity[int(data.cow_level)-1])
	var reserved_cows = int(data.ordered_female_calves)+int(data.ordered_male_calves)+int(data.ordered_cows)+int(data.ordered_bulls)
	reserved_cows+=LivestockRules.reserved_places(data.cow_data,0)
	if reserved_cows>cow_cap: return false
	var cow_feed_cap = cow_cap*4 if int(data.cow_feeder_level)==1 else int(farm.COW_FEED_CAPS[int(data.cow_feeder_level)-1])
	if int(data.cow_feed_reserve)>cow_feed_cap: return false
	for cow in data.cow_data:
		if not cow.has_all(["male","growth","fed","pregnancy","litter","recovery","milk_ready"]): return false
		if not cow.male is bool or not cow.fed is bool: return false
		for field in ["growth","pregnancy","litter","recovery","milk_ready"]:
			if not cow[field] is int or int(cow[field])<0: return false
		if int(cow.growth)>LivestockRules.SPECIES.cow.growth or int(cow.pregnancy)>LivestockRules.SPECIES.cow.gestation or int(cow.recovery)>LivestockRules.SPECIES.cow.recovery or int(cow.milk_ready)>3: return false
		if cow.has("birth_count"):
			if not hills or cow.pregnancy<=0 or cow.litter!=2: return false
			if not cow.birth_count is int or cow.birth_count not in [1,2]: return false
		elif int(cow.litter)!=(1 if int(cow.pregnancy)>0 else 0): return false
		if bool(cow.male) and (int(cow.pregnancy)>0 or int(cow.milk_ready)>0): return false
		if int(cow.growth)<LivestockRules.SPECIES[farm.dairy_species].growth and (int(cow.pregnancy)>0 or int(cow.milk_ready)>0): return false
		if int(cow.pregnancy)>0 and bool(cow.get("for_sale",false)): return false
	if int(data.sheep_level)>3 or int(data.sheep_feeder_level)<1 or int(data.sheep_feeder_level)>3: return false
	var sheep_cap = 0 if int(data.sheep_level)==0 else int(LivestockRules.SPECIES.sheep.capacity[int(data.sheep_level)-1])
	var reserved_sheep = int(data.ordered_female_lambs)+int(data.ordered_male_lambs)+int(data.ordered_ewes)+int(data.ordered_rams)
	reserved_sheep+=LivestockRules.reserved_places(data.sheep_data,0)
	if reserved_sheep>sheep_cap: return false
	var sheep_feed_cap = sheep_cap*2 if int(data.sheep_feeder_level)==1 else int(farm.SHEEP_FEED_CAPS[int(data.sheep_feeder_level)-1])
	if int(data.sheep_feed_reserve)>sheep_feed_cap: return false
	for sheep in data.sheep_data:
		if not sheep.has_all(["male","growth","fed","pregnancy","litter","recovery","wool_days"]): return false
		if not sheep.male is bool or not sheep.fed is bool: return false
		for field in ["growth","pregnancy","litter","recovery","wool_days"]:
			if not sheep[field] is int or int(sheep[field])<0: return false
		if int(sheep.growth)>LivestockRules.SPECIES.sheep.growth or int(sheep.pregnancy)>LivestockRules.SPECIES.sheep.gestation or int(sheep.recovery)>LivestockRules.SPECIES.sheep.recovery or int(sheep.wool_days)>LivestockRules.SPECIES.sheep.wool_days: return false
		if int(sheep.litter) not in ([1,2] if int(sheep.pregnancy)>0 else [0]): return false
		if sheep.has("birth_count") and (not sheep.birth_count is int or int(sheep.litter)!=2 or int(sheep.birth_count) not in [1,2]): return false
		if bool(sheep.male) and int(sheep.pregnancy)>0: return false
		if int(sheep.growth)<LivestockRules.SPECIES.sheep.growth and (int(sheep.pregnancy)>0 or int(sheep.wool_days)>0): return false
		if int(sheep.pregnancy)>0 and bool(sheep.get("for_sale",false)): return false
	if protected_count!=(0 if hills else 1) or data.pig_data.size()+data.ordered_pigs+data.ordered_male_piglets+data.ordered_sows+data.ordered_boars+litter_count>farm.PIG_CAPACITIES[data.pig_pen_level-1]: return false
	if int(data.fed)>int(data.hens) or int(data.drunk_hens)>int(data.hens) or int(data.fed_roosters)>int(data.rooster_count) or int(data.drunk_roosters)>int(data.rooster_count) or int(data.fed_chicks)>data.chick_ages.size() or int(data.drunk_chicks)>data.chick_ages.size(): return false
	for age in data.chick_ages:
		if not age is int or age<0 or age>=LivestockRules.POULTRY.growth: return false
	for sex in data.chick_male+data.incubating_male:
		if not sex is bool: return false
	for remaining in data.incubating:
		if not remaining is int or remaining<1 or remaining>LivestockRules.POULTRY.incubation: return false
	for quality in data.incubation_quality:
		if not quality is int or quality<0 or quality>3: return false
	var egg_total = 0
	var packed_total = 0
	for amount in data.egg_stock: egg_total+=int(amount)
	for amount in data.egg_shipping: packed_total+=int(amount)
	if egg_total!=int(data.eggs) or packed_total!=int(data.shipping_eggs): return false
	if data.nest_records.size()!=data.nest_eggs: return false
	var fertile_count = 0
	for record in data.nest_records:
		if not record is Dictionary or not record.has_all(["quality","fertile"]) or int(record.quality)<0 or int(record.quality)>3: return false
		if bool(record.fertile): fertile_count+=1
	if fertile_count!=int(data.fertile_eggs): return false
	return true

static func add_progression_defaults(farm: Node, old: Dictionary) -> Dictionary:
	var data = old.duplicate(true)
	if not data.has("home_layout"): data.home_layout=HomeLayout.defaults()
	if not data.has("legacy_shipment_quote"): data.legacy_shipment_quote=bool(data.get("merchant_pending",false))
	if not data.has("legacy_carrot_orders"): data.legacy_carrot_orders=int(data.get("ordered_carrots",0))
	for key in ["cellar_potatoes","cellar_cabbages","cellar_cucumbers","cellar_strawberries","cellar_tomatoes","cellar_pumpkins"]:
		if not data.has(key): data[key]=0
	if not data.has("weather"): data.weather=WeatherSystem.SUNNY
	if not data.has("pumpkin_vertical"): data.pumpkin_vertical=false
	for key in ["potato_seeds","cabbage_seeds","potatoes","cabbages","ordered_potato_seeds","ordered_cabbage_seeds","delivered_potato_seeds","delivered_cabbage_seeds","shipping_potatoes","shipping_cabbages","cucumber_seeds","cucumbers","ordered_cucumber_seeds","delivered_cucumber_seeds","shipping_cucumbers","strawberry_seeds","strawberries","ordered_strawberry_seeds","delivered_strawberry_seeds","shipping_strawberries","tomato_seeds","tomatoes","ordered_tomato_seeds","delivered_tomato_seeds","shipping_tomatoes","pumpkin_seeds","pumpkins","ordered_pumpkin_seeds","delivered_pumpkin_seeds","shipping_pumpkins"]:
		if not data.has(key): data[key]=0
	if not data.has("legacy_orders"):
		data.legacy_orders={"3":int(data.get("ordered_hens",0)),"5":int(data.get("ordered_roosters",0)),"14":int(data.get("ordered_wheat",0))}
	if not data.has("resource_chest"): data.resource_chest=farm.initial_state.resource_chest.duplicate(true)
	for key in ["cellar_built","progression","coop_built","pen_built","mill_built","house_level","land_level","tool_level","construction_kind","construction_days","mill_pending","mill_seconds","pantry_carrots","pantry_wheat","pantry_feed","pantry_seeds","bag_level","cellar_carrots","cellar_wheat","mill_ready"]:
		if not data.has(key): data[key]=farm.initial_state[key]
	for key in farm.TOOL_KEYS:
		if not data.has(key): data[key]=int(data.tool_level)
	if not data.has("daily_care_unlocked"): data.daily_care_unlocked=false
	if not data.has("merchant_pending"): data.merchant_pending=false
	for key in ["sheep_level","sheep_feeder_level","sheep_feed_reserve","sheep_manure_ready","wool","shipping_wool","sheep_medicine","ordered_sheep_medicine","delivered_sheep_medicine","ordered_female_lambs","ordered_male_lambs","ordered_ewes","ordered_rams","sheep_watered","shears","sheep_data"]:
		if not data.has(key): data[key]=farm.initial_state[key].duplicate(true) if farm.initial_state[key] is Array else farm.initial_state[key]
	for key in ["cow_level","cow_feeder_level","cow_feed_reserve","cow_manure_ready","milk","shipping_milk","cow_medicine","ordered_cow_medicine","delivered_cow_medicine","ordered_female_calves","ordered_male_calves","ordered_cows","ordered_bulls","cow_watered","milk_pail","cow_data"]:
		if not data.has(key): data[key]=farm.initial_state[key].duplicate(true) if farm.initial_state[key] is Array else farm.initial_state[key]
	if not data.has("construction_jobs"):
		var jobs: Array[Dictionary]=[]
		if int(data.construction_kind)>0 and int(data.construction_days)>0:
			jobs.append({"kind":int(data.construction_kind),"remaining":int(data.construction_days),"start_day":int(data.day)})
		data.construction_jobs=jobs
	if not data.has("mill_queue"): data.mill_queue=[]
	for key in ["flour","shipping_flour","mill_flour_ready","mill_kind","ordered_carrots","ordered_wheat","delivered_carrots","delivered_wheat"]:
		if not data.has(key): data[key]=0
	for key in ["wood","stone","fiber","ordered_male_chicks","ordered_male_piglets","ordered_sows","ordered_boars","pig_medicine","poultry_medicine","ordered_pig_medicine","ordered_poultry_medicine","delivered_pig_medicine","delivered_poultry_medicine"]:
		if not data.has(key): data[key]=0
	if not data.has("incubating_hen_ids"):
		var ids: Array[int]=[]
		if data.get("incubating") is Array and data.get("hen_data") is Array:
			for i in range(data.incubating.size()):
				var parent_id = 0
				for hen in data.hen_data:
					if hen is Dictionary and not bool(hen.get("for_sale",false)) and int(hen.get("id",0)) not in ids:
						parent_id=int(hen.get("id",0))
						break
				ids.append(parent_id)
		data.incubating_hen_ids=ids
	return data

static func migrate_field_access(farm: Node, data: Dictionary) -> Dictionary:
	if not bool(data.progression): return data
	var previously_owned = int(farm.LAND_COUNTS[clampi(int(data.land_level),0,2)])
	for i in range(data.plots.size()):
		var bed: Dictionary=data.plots[i]
		if i>=previously_owned and i>=farm.STARTER_PLOTS and int(bed.age)<0:
			bed.debris=2+i%2
			bed.hardness=2 if i<18 else 3
			bed.prepared=false
		bed.vacant_days=0
	return data

static func migrate_legacy_state(farm: Node, old: Dictionary) -> Dictionary:
	old=farm.add_progression_defaults(old)
	for key in farm.SAVE_FIELDS:
		if not old.has(key): return {}
		if typeof(old[key])!=typeof(farm.initial_state[key]): return {}
	if old.plots.size()!=12: return {}
	var data = old.duplicate(true)
	var migrated: Array[Dictionary]=[]
	var refunded_manure = 0
	for i in range(12):
		var bed: Variant=data.plots[i]
		if not bed is Dictionary or not bed.has_all(["uv","age","wet","crop"]): return {}
		if bed.uv!=farm.initial_state.plots[i].uv or str(bed.crop) not in ["","carrot","wheat"]: return {}
		var crop: String=bed.crop
		var age: int=bed.age
		var previous_days = 3 if crop=="wheat" else 2
		if age< -1 or age>previous_days: return {}
		if age>=0:
			bed.age=mini(farm.crop_days(crop),floori(float(age)*float(farm.crop_days(crop))/float(previous_days)))
		if crop=="wheat":
			if bool(bed.get("fertilized",false)): refunded_manure+=1
			bed.wet=false
			bed.fertilized=false
		else:
			bed.fertilized=bool(bed.get("fertilized",false)) and age>=0
		migrated.append(bed)
	for i in range(12,farm.initial_state.plots.size()):
		migrated.append(farm.initial_state.plots[i].duplicate(true))
	data.plots=migrated
	# One-time transition supplies, equivalent to the increase for new farms.
	data.feed=int(data.feed)+farm.START_FEED-8
	data.wheat_seeds=int(data.wheat_seeds)+farm.START_WHEAT_SEEDS
	data.manure=int(data.manure)+refunded_manure
	return data

static func read_payload(path: String) -> Variant:
	if not FileAccess.file_exists(path): return null
	var file = FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>2000000: return null
	var payload: Variant=file.get_var(false)
	file.close()
	if payload is Dictionary and payload.get("schema") in [22,23,24,25]:
		migrate_base_pack(payload)
	return payload

# Historical disk identifier only. Never change player-entered text.
const LEGACY_PACK := "hobbit"
static func migrate_base_pack(payload: Dictionary) -> void:
	var meta: Variant=payload.get("content")
	if meta is Dictionary:
		if meta.get("map")==LEGACY_PACK+":greenhill": meta.map="halfling:greenhill"
		if meta.get("race")==LEGACY_PACK+":"+LEGACY_PACK: meta.race="halfling:halfling"
		if meta.get("packs") is Dictionary and meta.packs.has(LEGACY_PACK) and not meta.packs.has("halfling"):
			meta.packs["halfling"]=meta.packs[LEGACY_PACK]
			meta.packs.erase(LEGACY_PACK)
	if not payload.get("state") is Dictionary or not payload.state.get("stores") is Dictionary: return
	for store in payload.state.stores.values():
		if not store is Dictionary: continue
		for id in store.keys():
			if not id is String or not id.begins_with(LEGACY_PACK+":"): continue
			var key: String="halfling:"+id.trim_prefix(LEGACY_PACK+":")
			if not store.has(key):
				store[key]=store[id]
				store.erase(id)

# An unsupported but structurally recognizable save is NOT a corrupt file.
# Preserve both copies rather than falling back to an older save and overwriting it.
static func content_block(farm: Node, payload: Variant) -> String:
	if not payload is Dictionary or not payload.get("state") is Dictionary: return ""
	if not payload.get("schema") is int: return ""
	var schema: int=payload.schema
	if schema>farm.SAVE_SCHEMA: return "Save requires a newer game version"
	if schema in [23,24,25]:
		var error: String=farm.content_registry.compatibility_error(payload.get("content"),farm.ACTIVE_MAP,farm.ACTIVE_RACE)
		if not error.is_empty(): return error
	# Unknown furniture IDs are not corrupt data; preserve both save copies.
	if payload.state.get("home_layout") is Dictionary:
		for id in payload.state.home_layout:
			if id not in HomeLayout.IDS: return "Required home furniture unavailable: "+str(id)
	if schema not in [22,23,24,25]: return ""
	var stores: Variant=payload.state.get("stores")
	if not stores is Dictionary: return ""
	for contents in stores.values():
		if not contents is Dictionary: continue
		for id in contents:
			if not id is String or not contents[id] is int or int(contents[id])<0: continue
			if not farm.item_registry.items.has(id): return "Required item unavailable: "+id
			var pack: String=farm.item_registry.items[id].pack
			if not farm.content_registry.accessible(pack): return "Required content unavailable: "+pack
			if schema in [23,24,25] and not payload.content.packs.has(pack): return "Incomplete required content: "+pack
	if schema in [23,24,25]:
		var required: Dictionary=farm.content_registry.required_content(farm.ACTIVE_MAP,farm.ACTIVE_RACE,payload.state,farm.item_registry)
		if not required.is_empty():
			for id in required.packs:
				if not payload.content.packs.has(id): return "Incomplete required dependency: "+id
	return ""

const BACKUPS := [".bak", ".bak2", ".bak3"]

static func refresh_block(farm: Node,path: String) -> String:
	return check_files(farm,path,read_payload(path))

# Read the actual bytes on every check, including same-size replacements.
# Cache decoding only. Always check against the live map, packs and inventory.
static func _backup_block(farm: Node,path:String,suffix:String) -> String:
	var cache:Dictionary=farm.backup_payloads
	if not FileAccess.file_exists(path):
		cache.erase(suffix)
		return ""
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null: return content_block(farm,read_payload(path))
	var size:=file.get_length()
	if size<4 or size>131072:
		file.close()
		cache.erase(suffix)
		return content_block(farm,read_payload(path))
	var bytes:=file.get_buffer(size)
	file.close()
	if bytes.size()!=size or bytes.decode_u32(0)!=size-4:
		cache.erase(suffix)
		return content_block(farm,read_payload(path))
	var entry:Dictionary=cache.get(suffix,{})
	if entry.is_empty() or entry.bytes!=bytes:
		var payload:Variant=bytes.decode_var(4,false)
		if not payload is Dictionary:
			cache.erase(suffix)
			return content_block(farm,read_payload(path))
		if payload.get("schema") in [22,23,24,25]: migrate_base_pack(payload)
		entry={"bytes":bytes,"payload":payload}
		cache[suffix]=entry
	return content_block(farm,entry.payload)

static func check_files(farm: Node,path:String,primary:Variant) -> String:
	var reason: String=content_block(farm,primary)
	for suffix in BACKUPS:
		if not reason.is_empty(): break
		reason=_backup_block(farm,path+suffix,suffix)
	if path==farm.save_path: farm.save_blocked=reason
	return reason

static func read_single_save(farm: Node, path: String) -> Dictionary:
	var payload: Variant=read_payload(path)
	if not content_block(farm,payload).is_empty(): return {}
	if payload is Dictionary and payload.get("state") is Dictionary and payload.get("schema") is int:
		var prior_hills:bool=not payload.state.has("old_hills_quotes") and farm.profile==farm.HILLS
		var schema: int=payload.schema
		var data: Dictionary=payload.state
		# Schema 24 was used before and after the orchard release. Only an
		# older save missing BOTH fields may use the legacy locked-orchard default.
		# From schema 25 onward the pair is mandatory; partial pairs are never valid.
		var has_level:bool=data.has("orchard_level")
		var has_plants:bool=data.has("orchard_plants")
		if has_level!=has_plants or (schema>=25 and not has_level): return {}
		if schema in [22,23,24,25]: data = farm.stock.unpack_state(farm, data,true)
		if schema>=1 and schema<24 and not data.is_empty() and not data.has("home_layout"):
			data.home_layout=HomeLayout.defaults()
		if not data.is_empty():
			if not data.has("old_hills_quotes"):
				data.old_hills_quotes={}
				if farm.profile==farm.HILLS:
					for key in PRIOR_QUOTES:
						var count=data.get(PRIOR_QUOTES[key],0)
						if count is int and count>0: data.old_hills_quotes[key]=count
			if schema<25 and not data.has("orchard_level"):
				data.orchard_level=0
				data.orchard_plants={}
			if not data.has("saddle"): data.saddle=false
			if not data.has("riding"): data.riding=false
			if not data.has("pony_cart"): data.pony_cart=false
			if not data.has("pony_state"):
				data.pony_state={}
				if farm.profile==farm.HILLS and data.get("day") is int and (farm.sandbox_mode or data.day>=farm.PonyCare.ARRIVAL):
					data.pony_state=farm.PonyCare.new_pony()
			if not data.has("welcome_step"): data.welcome_step=0
			if not data.has("pond_open_day"): data.pond_open_day=0
			if not data.has("bucket_level"): data.bucket_level=1
			if not data.has("poured"): data.poured=[0,0,0,0,0,0]
			if not data.has("bucket_water"): data.bucket_water=0
			if not data.has("water_times"): data.water_times=farm.initial_state.water_times.duplicate()
		# Preserve the absolute day of older saves. Ice is a seasonal visual only.
		if not payload.has("season_length") and data.get("day") is int and data.get("pond_open_day")==data.day and farm.SeasonSystem.season(data.day)!=3:
			data.pond_open_day=0
		if schema==1: data=farm.migrate_legacy_state(data)
		if schema in [2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20]: data=farm.add_progression_defaults(data)
		if schema in [1,2,3,4] and farm.validate_state(data): data=farm.migrate_field_access(data)
		if schema in [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,farm.SAVE_SCHEMA] and farm.validate_state(data):
			if prior_hills:
				for animal in data.cow_data:
					if animal.growth in [6,7] and not animal.get("custom_name",false):
						animal.name="%s %d"%[farm.cow_type(animal),animal.id]
			return data
	return {}

static func read_save(farm: Node, path: String) -> Dictionary:
	if not refresh_block(farm,path).is_empty(): return {}
	for suffix in [""] + BACKUPS:
		var candidate: Dictionary = farm.read_single_save(path+suffix)
		if not candidate.is_empty(): return candidate
	return {}

# Move older days first. A failed rotation always leaves the primary or its backup readable.
static func archive_day(farm: Node, path: String, previous_day: int) -> bool:
	var absolute := ProjectSettings.globalize_path(path)
	var newest: Dictionary = farm.read_single_save(path+".bak")
	if not newest.is_empty() and newest.day != previous_day:
		var second: Dictionary = farm.read_single_save(path+".bak2")
		if not second.is_empty() and second.day != newest.day:
			if DirAccess.rename_absolute(absolute+".bak2",absolute+".bak3") != OK: return false
		if DirAccess.rename_absolute(absolute+".bak",absolute+".bak2") != OK: return false
	return DirAccess.rename_absolute(absolute,absolute+".bak") == OK

static func write_save(farm: Node, path: String) -> bool:
	if farm.work_index>=0: return false
	var primary:Variant=read_payload(path)
	if not check_files(farm,path,primary).is_empty(): return false
	var state = _collect_state(farm,false)
	# Never replace a good save/backup with an invalid intermediate state.
	if not farm.validate_state(state): return false
	var packed: Dictionary=farm.stock.pack_state(farm,state,true)
	var metadata: Dictionary=farm.content_registry.required_content(farm.ACTIVE_MAP,farm.ACTIVE_RACE,packed,farm.item_registry)
	if metadata.is_empty(): return false
	var file = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null: return false
	file.store_var({"schema":farm.SAVE_SCHEMA,"season_length":farm.SeasonSystem.DAYS_PER_SEASON,"content":metadata,"state":packed},false)
	file.flush()
	var error = file.get_error()
	file.close()
	if error!=OK: return false
	var absolute = ProjectSettings.globalize_path(path)
	if farm.read_single_save(path+".tmp").is_empty(): return false
	if farm.reset_save_history and path == farm.save_path:
		# Only a confirmed new game may discard the old farm's history.
		for suffix in BACKUPS:
			if FileAccess.file_exists(path+suffix) and DirAccess.remove_absolute(absolute+suffix) != OK: return false
	elif primary is Dictionary and primary.get("state") is Dictionary:
		# A same-day autosave with a backup never rotates. Fully validate any
		# previous file before letting it replace a known-good backup.
		var first_backup := not FileAccess.file_exists(path+".bak") and not FileAccess.file_exists(path+".bak2") and not FileAccess.file_exists(path+".bak3")
		if first_backup or primary.state.get("day")!=state.day:
			var previous: Dictionary = farm.read_single_save(path)
			if not previous.is_empty() and (previous.day<state.day or first_backup):
				if not archive_day(farm,path,previous.day): return false
	if DirAccess.rename_absolute(absolute+".tmp",absolute) != OK: return false
	if path == farm.save_path: farm.reset_save_history=false
	return true

static func save_progress(farm: Node) -> void:
	if not farm.save_enabled or not farm.session_active or farm.work_index>=0: return
	var saved = farm.write_save(farm.save_path)
	farm.save_available=saved or not farm.read_save(farm.save_path).is_empty()
	farm.save_status=farm.save_blocked if not farm.save_blocked.is_empty() else ("Saved locally" if saved else "Save failed - try again")
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		farm.save_status="Browser storage unavailable - progress may be lost"
	farm.save_tick=0.0

static func restore_state(farm: Node, data: Dictionary) -> bool:
	if not farm.validate_state(data): return false
	# Indoor session is transient; saved player position remains safely outdoors.
	farm.pony_at=Vector2.INF
	farm.inside_home=false
	farm.animal_room=-1
	farm.home_position=farm.HalflingHome.SPAWN
	farm.home_edit=false
	farm.home_candidate.clear()
	farm.home_edit_error=""
	for key in farm.SAVE_FIELDS:
		if key in farm.SAVE_ARRAY_FIELDS:
			var destination: Array=farm.get(key)
			destination.assign(data[key].duplicate(true))
		else: farm.set(key,data[key].duplicate(true) if data[key] is Dictionary else data[key])
	for place in farm.stock.locations:
		for key in farm.stock.locations[place]:
			if farm.stock.is_extra(farm,place,key):
				farm.stock.put(farm,place,key,int(data.get("extra_stock",{}).get(place,{}).get(key,0)))
	farm.pair_signals=farm.Natural.signals(farm)
	farm.first_backup_left=0.0
	farm.naming_pony=false
	farm.rename_bird={}
	farm.invalidate_care_counts()
	farm.target=farm.player
	farm.menu_animal_id=-1
	farm.orchard_selected=""
	farm.orchard_work_slot.clear()
	farm.work_index=-1
	farm.work_tool=-1
	farm.work_applied=false
	farm.harvest_feedback_plot=-1
	farm.harvest_feedback_until=0.0
	farm.called_id=-1
	farm.pet_call_parent=-1
	farm.pet_fx=-1
	farm.crow_until=0.0
	farm.joy=Vector2.ZERO
	farm.finger=-99
	farm.use_finger=farm.NO_USE_FINGER
	farm.rebuild_world()
	return true

