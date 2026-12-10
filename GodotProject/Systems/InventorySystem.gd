extends RefCounted
# Stack capacity, storage, collection, emergency relief and quern queue.
# Stateless service: Farm owns all persisted and runtime fields. No retained Farm reference.
# Call the stable Farm methods when another subsystem is needed.
const LivestockRules = preload("res://LivestockRules.gd")
const Production = preload("res://Systems/ProductionSystem.gd")

static func recovery_available(farm: Node) -> bool:
	# Only usable seeds, crops and sellable products count as income opportunities.
	# Feed, medicine, wood, stone and fertilizer alone cannot fund a new crop.
	if farm.pantry_carrots+farm.pantry_wheat+farm.pantry_seeds>0 or farm.cellar_total()>0 or farm.mill_flour_ready>0 or farm.flour>0 or farm.milk>0 or farm.wool>0: return false
	if farm.mill_pending>0 and farm.mill_kind==1: return false
	for job in farm.mill_queue:
		if int(job.kind)==1: return false
	if farm.gold>=2 or farm.seeds>0 or farm.wheat_seeds>0 or farm.potato_seeds>0 or farm.cabbage_seeds>0 or farm.potatoes>0 or farm.cabbages>0 or farm.cucumber_seeds>0 or farm.cucumbers>0 or farm.delivered_cucumber_seeds>0 or farm.strawberry_seeds>0 or farm.strawberries>0 or farm.delivered_strawberry_seeds>0 or farm.tomato_seeds>0 or farm.tomatoes>0 or farm.pumpkin_seeds>0 or farm.pumpkins>0 or farm.delivered_pumpkin_seeds>0 or farm.delivered_tomato_seeds>0 or farm.delivered_potato_seeds>0 or farm.delivered_cabbage_seeds>0 or farm.carrots>0 or farm.wheat>0 or farm.eggs>0 or farm.truffles>0 or farm.cash_due>0 or farm.shipment_value()>0 or farm.animal_sale_value()>0 or farm.pending_order_value()>0 or farm.delivered_seeds+farm.delivered_wheat_seeds+farm.delivered_carrots+farm.delivered_wheat>0 or farm.relief_day==farm.day: return false
	for bed in farm.plots:
		if int(bed.age)>=0: return false
	return true

static func request_recovery(farm: Node) -> void:
	if not farm.recovery_available(): return
	var count = mini(3,farm.bag_room("seeds"))
	farm.seeds+=count
	farm.delivered_seeds+=3-count
	farm.relief_day=farm.day
	farm.notice="The merchant donated 3 carrot seeds. Extra seeds wait at the trading post." if count<3 else "The merchant donated 3 carrot seeds. Plant and water them."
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
	var remaining: Array[Dictionary]=[]
	var moved = 0
	for record in farm.nest_records:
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
