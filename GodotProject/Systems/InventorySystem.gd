extends RefCounted
# Stack capacity, storage, collection, emergency relief and quern queue.
# Stateless service: Farm owns all persisted and runtime fields. No retained Farm reference.
# Call the stable Farm methods when another subsystem is needed.
const LivestockRules = preload("res://LivestockRules.gd")
const Production = preload("res://Systems/ProductionSystem.gd")

const Calendar = preload("res://Systems/SeasonSystem.gd")
const Crops = preload("res://Systems/CropCatalog.gd")
const RELIEF_SEEDS := 3

# The harvest morning must still be in season, including across season boundaries.
static func can_mature(day: int, crop: String, age: int=0) -> bool:
	if not Crops.has_crop(crop): return false
	for offset in range(maxi(0,Crops.growth_days(crop)-age)+1):
		if not Crops.in_season(crop,Calendar.season(day+offset)): return false
	return true

static func relief_gold(day: int) -> int:
	return 0 if can_mature(day,"carrot") else RELIEF_SEEDS*int(Crops.rules("carrot").seed_price)

static func relief_label(day: int) -> String:
	var amount := relief_gold(day)
	return "Request one-time aid (%d G)" % amount if amount>0 else "Request 3 emergency carrot seeds"

static func recovery_available(farm: Node) -> bool:
	if farm.relief_day==farm.day or farm.gold>=int(Crops.rules("carrot").seed_price): return false
	# Late autumn and winter share one grant. Use the existing saved claim date.
	if farm.relief_day>0 and Calendar.year(farm.relief_day)==Calendar.year(farm.day):
		if relief_gold(farm.day)>0 and relief_gold(farm.relief_day)>0: return false
	if farm.cash_due>0 or farm.shipment_value()>0 or farm.animal_sale_value()>0 or farm.pending_order_value()>0: return false
	if farm.cellar_total()>0 or farm.mill_flour_ready>0 or farm.flour>0 or farm.milk>0 or farm.wool>0 or farm.eggs>0 or farm.truffles>0: return false
	if farm.profile==farm.HILLS:
		for fruit in farm.OrchardState.FRUITS:
			if farm.bag_count(fruit)>0: return false
		if farm.OrchardState.tasks(farm).y>0: return false
	if farm.mill_pending>0 and farm.mill_kind==1: return false
	for job in farm.mill_queue:
		if int(job.kind)==1: return false
	for crop in Crops.CROPS:
		var rules := Crops.rules(crop)
		var usable := can_mature(farm.day,crop)
		for place in ["bag","pantry","deliveries"]:
			if farm.stock.amount(farm,place,rules.product_key)>0: return false
			if usable and farm.stock.amount(farm,place,rules.seed_key)>0: return false
	for bed in farm.plots:
		if int(bed.age)>=0 and can_mature(farm.day,bed.crop,bed.age): return false
	return true

static func request_recovery(farm: Node) -> void:
	if not farm.recovery_available(): return
	var amount := relief_gold(farm.day)
	if amount>0:
		farm.gold+=amount
		farm.notice="Merchant aid: +%d G. One grant until spring." % amount
	else:
		var count := mini(RELIEF_SEEDS,farm.bag_room("seeds"))
		farm.seeds+=count
		farm.delivered_seeds+=RELIEF_SEEDS-count
		farm.notice="The merchant donated 3 carrot seeds. Extra seeds wait at the trading post." if count<RELIEF_SEEDS else "The merchant donated 3 carrot seeds. Plant and water them."
	farm.relief_day=farm.day
	farm.save_progress()

static func mill_feed(farm: Node, amount: int) -> void:
	farm.queue_mill(0,amount)

static func queue_mill(farm: Node, kind: int,amount: int) -> void:
	Production.queue_mill(farm,kind,amount)

static func start_mill_job(farm: Node, kind: int,count: int) -> void:
	Production.start_mill_job(farm,kind,count)

static func finish_mill(farm: Node, persist: bool=true) -> void:
	Production.finish_mill(farm,persist)

static func collect_mill_feed(farm: Node) -> void:
	Production.collect(farm,"feed")

static func collect_mill_flour(farm: Node) -> void:
	Production.collect(farm,"flour")

static func bag_count(farm: Node, key: String) -> int:
	return farm.stock.amount(farm, "bag", key)

static func bag_keys(farm: Node) -> Array[String]:
	return farm.item_registry.bag_keys

static func stack_slots(farm: Node, count: int) -> int:
	return ceili(float(maxi(0,count))/float(farm.STACK_SIZE))

static func bag_used(farm: Node) -> int:
	return farm.stock.used_slots(farm)

static func bag_capacity(farm: Node) -> int:
	return farm.BAG_CAPS[farm.bag_level-1]

static func bag_room(farm: Node, key: String) -> int:
	return farm.stock.room(farm, "bag", key)

static func upgrade_bag(farm: Node) -> void:
	if farm.bag_level>=4 or farm.gold<farm.BAG_PRICES[farm.bag_level-1]: return
	farm.gold-=farm.BAG_PRICES[farm.bag_level-1]
	farm.bag_level+=1
	farm.notice="Backpack upgraded to %d slots." % farm.bag_capacity()
	farm.save_progress()

static func return_feed(farm: Node, amount: int) -> void:
	var count = mini(amount,farm.bag_room("feed"))
	farm.feed+=count
	# Unused basic feeder rations are never lost if the backpack filled meanwhile.
	farm.delivered_feed+=amount-count

static func collect_eggs(farm: Node) -> void:
	var ducks:bool=farm.profile==farm.HILLS
	if ducks and (farm.animal_room!=0 or not farm.coop_built or not farm.scene_3d.lodgings.at_basket(farm)): return
	var remaining: Array[Dictionary]=[]
	var moved = 0
	for record in farm.nest_records:
		if ducks and (record.fertile or moved>0):
			remaining.append(record)
			continue
		var quality = int(record.quality)
		if farm.bag_room("egg_%d" % quality)>0:
			farm.egg_stock[quality]+=1
			farm.eggs+=1
			moved+=1
		else: remaining.append(record)
	farm.nest_records.assign(remaining)
	farm.nest_eggs=farm.nest_records.size()
	farm.fertile_eggs=0
	for record in farm.nest_records:
		if bool(record.fertile): farm.fertile_eggs+=1
	if ducks:
		farm.notice="Egg picked up." if moved>0 else ("Backpack full." if farm.nest_eggs>farm.fertile_eggs else "No table eggs.")
		if moved>0: farm.save_progress()
		return
	farm.notice="Collected %d eggs. Remaining eggs stay in nest." % moved if farm.nest_eggs>0 else "Eggs collected."
	farm.save_progress()

static func cellar_total(farm: Node) -> int:
	return farm.stock.total(farm, "cellar")

static func cellar_move(farm: Node, index: int,deposit: bool) -> void:
	var keys: Array = farm.CELLAR_KEYS
	if not farm.cellar_built or index < 0 or index >= keys.size(): return
	var moved: int = farm.stock.transfer(farm, "bag" if deposit else "cellar", "cellar" if deposit else "bag", keys[index], farm.quantity)
	if moved == 0:
		farm.notice = "No room or no items to move."
		return
	farm.notice = "Stored %d safely." % moved if deposit else "Returned %d to backpack." % moved
	farm.save_progress()

static func pantry_total(farm: Node) -> int:
	return farm.stock.total(farm, "pantry")

static func pantry_move(farm: Node, index: int,deposit: bool) -> void:
	var keys: Array = ["carrots","wheat","feed","seeds"]
	if farm.house_level < 2 or index < 0 or index >= keys.size(): return
	var moved: int = farm.stock.transfer(farm, "bag" if deposit else "pantry", "pantry" if deposit else "bag", keys[index], farm.quantity)
	if moved == 0:
		farm.notice = "No room or no items to move."
		return
	farm.save_progress()

static func resource_chest_move(farm: Node, index: int,deposit: bool) -> void:
	var keys: Array = farm.RESOURCE_KEYS
	if index < 0 or index >= keys.size(): return
	var moved: int = farm.stock.transfer(farm, "bag" if deposit else "resource_chest", "resource_chest" if deposit else "bag", keys[index], 9223372036854775807 if farm.quantity_all else farm.quantity)
	if moved == 0:
		farm.notice = "No items or backpack space."
		return
	farm.notice = "Stored %d safely." % moved if deposit else "Returned %d to backpack." % moved
	farm.save_progress()
