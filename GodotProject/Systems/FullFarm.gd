extends RefCounted
# Optional fully upgraded starting fixture. Never applied to normal new games or loaded saves.
const Gold := 100000

static func populate(farm: Node, fresh: Dictionary) -> bool:
	fresh.gold=Gold
	for operation in farm.Buildings.OPERATIONS.values():
		var field: String=operation.field
		fresh[field]=true if bool(operation.boolean) else int(operation.min_level)+operation.prices.size()
	fresh.land_level=farm.LAND_COUNTS.size()-1
	fresh.bag_level=farm.BAG_CAPS.size()
	fresh.tool_level=3
	for key in farm.TOOL_KEYS: fresh[key]=3
	fresh.daily_care_unlocked=true
	fresh.milk_pail=true
	fresh.shears=true
	for bed in fresh.plots:
		bed.prepared=true
		bed.debris=0
		bed.hardness=1
		bed.vacant_days=0
	# Existing placement solver guarantees furniture does not block rooms.
	fresh.home_layout=farm.HomeLayout.defaults()
	for id in farm.HomeLayout.SHOP_IDS:
		var pose: Dictionary=farm.HomeLayout.find_purchase_pose(id,fresh.home_layout,fresh.house_level)
		if pose.is_empty(): return false
		fresh.home_layout[id]=pose
	# The constructors allocate unique IDs. Keep this temporary allocation separate
	# from the current live game until the completed snapshot passes validation.
	var previous_id: int=farm.next_bird_id
	farm.next_bird_id=fresh.next_bird_id
	for i in range(4): fresh.hen_data.append(farm.new_bird("Hen",farm.LivestockRules.POULTRY.growth))
	for i in range(2): fresh.rooster_data.append(farm.new_bird("Rooster",farm.LivestockRules.POULTRY.growth))
	for male in [false,true]:
		fresh.chick_data.append(farm.new_bird("Chick",0))
		fresh.chick_ages.append(0)
		fresh.chick_male.append(male)
	fresh.hens=fresh.hen_data.size()
	fresh.rooster_count=fresh.rooster_data.size()
	fresh.pig_data[0].growth=farm.PIG_GROWTH
	fresh.pig_data[0].age=farm.PIG_GROWTH
	for adult in [true,false]:
		for male in [false,true]:
			fresh.pig_data.append(farm.purchased_pig(male,adult))
			fresh.cow_data.append(farm.new_cow(male,adult))
			fresh.sheep_data.append(farm.new_sheep(male,adult))
	fresh.next_bird_id=farm.next_bird_id
	farm.next_bird_id=previous_id
	# Leave spare places for breeding and purchases, not a fully occupied pen.
	for key in ["pig_data","cow_data","sheep_data"]:
		for record in fresh[key]: record.fed=true
	fresh.pig_watered=true
	fresh.cow_watered=true
	fresh.sheep_watered=true
	fresh.watered=true
	fresh.fed=fresh.hens
	fresh.drunk_hens=fresh.hens
	fresh.fed_roosters=fresh.rooster_count
	fresh.drunk_roosters=fresh.rooster_count
	fresh.fed_chicks=fresh.chick_ages.size()
	fresh.drunk_chicks=fresh.chick_ages.size()
	fresh.stored_feed=farm.FEEDER_CAPACITIES[fresh.feeder_level-1]
	fresh.pig_feed_reserve=farm.PIG_FEED_CAPACITIES[fresh.pig_feeder_level-1]
	fresh.cow_feed_reserve=farm.COW_FEED_CAPS[fresh.cow_feeder_level-1]
	fresh.sheep_feed_reserve=farm.SHEEP_FEED_CAPS[fresh.sheep_feeder_level-1]
	for record in fresh.cow_data:
		if not bool(record.male) and farm.LivestockRules.adult("cow",record): record.milk_ready=2
	fresh.nest_records.clear()
	fresh.nest_records.append({"quality":1,"fertile":true})
	fresh.nest_records.append({"quality":2,"fertile":false})
	fresh.nest_eggs=fresh.nest_records.size()
	fresh.fertile_eggs=1
	fresh.manure_ready=3
	fresh.truffles_ready=2
	fresh.cow_manure_ready=2
	fresh.sheep_manure_ready=2
	# One small stack of every current item, with extra feed. Use canonical
	# saved aliases and the same egg-grade representation as the normal save.
	for key in farm.item_registry.bag_keys:
		var item: Dictionary=farm.item_registry.by_key[key]
		var count: int=80 if key=="feed" else (10 if item.category=="seed" else 5)
		if item.has("egg_grade"):
			fresh.egg_stock[item.egg_grade]=count
		elif key in farm.SAVE_FIELDS:
			fresh[key]=count
		else:
			if not fresh.extra_stock.has("bag"): fresh.extra_stock.bag={}
			fresh.extra_stock.bag[key]=count
	fresh.eggs=0
	for count in fresh.egg_stock: fresh.eggs+=int(count)
	for key in farm.RESOURCE_KEYS: fresh.resource_chest[key]=40
	fresh.pantry_feed=100
	fresh.pantry_wheat=40
	fresh.pantry_carrots=40
	fresh.pantry_seeds=40
	for key in farm.CELLAR_KEYS: fresh["cellar_"+key]=10
	if farm.profile==farm.HILLS:
		for key in ["hen_data","rooster_data","chick_data","chick_ages","chick_male","nest_records","cow_data","sheep_data"]: fresh[key].clear()
		for key in ["hens","rooster_count","fed","drunk_hens","fed_roosters","drunk_roosters","fed_chicks","drunk_chicks","stored_feed","cow_level","sheep_level","cow_feed_reserve","sheep_feed_reserve","cow_manure_ready","sheep_manure_ready","nest_eggs","fertile_eggs"]: fresh[key]=0
		for key in ["coop_built","watered","cow_watered","sheep_watered"]: fresh[key]=false
		for key in ["coop_level","feeder_level","cow_feeder_level","sheep_feeder_level"]: fresh[key]=1
	return farm.validate_state(fresh)
