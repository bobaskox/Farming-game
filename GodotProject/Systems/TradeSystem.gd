extends RefCounted
# Orders, shipments, refunds, animal sales and merchant settlement.
# Stateless service: Farm owns all persisted and runtime fields. No retained Farm reference.
# Call the stable Farm methods when another subsystem is needed.
const LivestockRules = preload("res://LivestockRules.gd")
const SeasonSystem = preload("res://Systems/SeasonSystem.gd")

# Legacy menu indices remain stable; item IDs and prices come from the registry.
const ITEM_ORDER_KEYS := {0:"seeds",1:"wheat_seeds",2:"feed",11:"pig_medicine",12:"poultry_medicine",13:"carrots",14:"wheat",19:"cow_medicine",24:"sheep_medicine",25:"potato_seeds",26:"cabbage_seeds",27:"cucumber_seeds",28:"strawberry_seeds",29:"tomato_seeds",30:"pumpkin_seeds",31:"onion_seeds",32:"radish_seeds"}
const SHIPMENT_KEYS := ["carrots","wheat","truffles","egg_0","egg_1","egg_2","egg_3","flour","milk","wool","potatoes","cabbages","cucumbers","strawberries","tomatoes","pumpkins","onions","radishes","apple","pear","cherry","plum","raspberry","blueberry","currant"]
# Stable menu action IDs and display order, separate from prices.
const SEED_MENU := [["seeds",10],["wheat_seeds",13],["potato_seeds",1602],["cabbage_seeds",1603],["cucumber_seeds",1613],["strawberry_seeds",1614],["tomato_seeds",1615],["pumpkin_seeds",1632],["onion_seeds",1662],["radish_seeds",1663]]
const SUPPLY_MENU := [["feed",11],["pig_medicine",809],["poultry_medicine",810],["cow_medicine",1324],["sheep_medicine",1424]]
const SHIP_ADD_MENU := [["carrots",20],["wheat",23],["eggs",21],["truffles",138],["flour",817],["milk",1335],["wool",1435],["potatoes",1604],["cabbages",1605],["cucumbers",1616],["strawberries",1617],["tomatoes",1618],["pumpkins",1633],["onions",1664],["radishes",1665]]
const SHIP_REMOVE_MENU := [["carrots",180],["wheat",181],["truffles",182],["eggs",147],["flour",818],["milk",1336],["wool",1436],["potatoes",1606],["cabbages",1607],["cucumbers",1619],["strawberries",1620],["tomatoes",1621],["pumpkins",1634],["onions",1666],["radishes",1667]]
const SUMMARY_PRIORITY := ["carrots","wheat","potatoes","cabbages","cucumbers","strawberries","tomatoes","pumpkins","onions","radishes","flour","truffles","milk","wool","egg_0","egg_1","egg_2","egg_3"]

static func shipment_summary_keys(farm: Node) -> Array:
	var keys: Array = SUMMARY_PRIORITY.duplicate()
	for key in farm.stock.locations.shipment:
		if key not in keys: keys.append(key)
	return keys

# Preserve the previous collection priority when the bag is nearly full.
const DELIVERY_PRIORITY := ["seeds","wheat_seeds","feed","pig_medicine","poultry_medicine","carrots","wheat","cow_medicine","sheep_medicine","potato_seeds","cabbage_seeds","cucumber_seeds","strawberry_seeds","tomato_seeds","pumpkin_seeds","onion_seeds","radish_seeds"]

static func delivery_keys(farm: Node) -> Array:
	var keys: Array = DELIVERY_PRIORITY.duplicate()
	for key in farm.stock.locations.deliveries:
		if key not in keys: keys.append(key)
	return keys

static func item_buy_price(farm: Node, key: String) -> int:
	if farm.profile==farm.HILLS and key=="cow_medicine": return LivestockRules.GOAT.medicine_price
	var order_day: int = farm.day-1 if farm.merchant_pending else farm.day
	return farm.item_registry.price(key, SeasonSystem.season(order_day), true)

static func item_order_price(farm: Node, kind: int) -> int:
	if ITEM_ORDER_KEYS.has(kind): return item_buy_price(farm, ITEM_ORDER_KEYS[kind])
	if farm.profile==farm.HILLS and kind>=15 and kind<=23:
		var spec:Dictionary=LivestockRules.GOAT if kind<20 else LivestockRules.CURLY
		return spec[["young_buy","young_buy","female_buy","male_buy"][kind%5]]
	return int(farm.ORDER_PRICES[kind])

static func place_item_order(farm: Node, key: String, requested: int) -> int:
	if farm.merchant_pending or key not in ITEM_ORDER_KEYS.values(): return 0
	var price: int = item_buy_price(farm,key)
	if price <= 0: return 0
	var count: int = mini(maxi(0,requested), mini(farm.gold/price, farm.stock.room(farm,"orders",key)))
	if count <= 0: return 0
	farm.stock.put(farm,"orders",key,farm.stock.amount(farm,"orders",key)+count)
	farm.gold -= count*price
	return count

static func pack_product(farm: Node, key: String, requested: int) -> int:
	if farm.merchant_pending: return 0
	return farm.stock.transfer(farm,"bag","shipment",key,requested)


static func order_pig(farm: Node, male: bool=false,adult: bool=false) -> void:
	if farm.merchant_pending: return
	var price = farm.ADULT_PIG_PRICE if adult else farm.PIGLET_PRICE
	if farm.pig_reserved_places()>=farm.pig_capacity() or farm.gold<price:
		farm.notice="Not enough gold or pig pen space."
		return
	farm.gold-=price
	if adult:
		if male: farm.ordered_boars+=1
		else: farm.ordered_sows+=1
	elif male: farm.ordered_male_piglets+=1
	else: farm.ordered_pigs+=1
	farm.notice="Pig ordered. Arrives tomorrow."
	farm.save_progress()

static func animal_sale_value(farm: Node) -> int:
	var total = 0
	for kind in range(6):
		for record in farm.animal_records(kind):
			if bool(record.get("for_sale",false)): total+=int(record.get("sale_price",0))
	return total

static func animal_sale_count(farm: Node) -> int:
	var count = 0
	for kind in range(6):
		for record in farm.animal_records(kind):
			if bool(record.get("for_sale",false)): count+=1
	return count

static func toggle_animal_sale(farm: Node, kind: int,index: int) -> void:
	if farm.merchant_pending:
		farm.notice="Wait for the merchant to arrive."
		return
	var record = farm.bird_record(kind,index)
	if record.is_empty(): return
	if bool(record.get("for_sale",false)):
		record.for_sale=false
		record.sale_price=0
		farm.notice="%s stays on the farm." % record.name
		farm.save_progress()
		return
	if bool(record.get("protected",false)) or int(record.get("pregnancy",0))>0 or (kind==0 and farm.hen_brooding_slot(index)>=0):
		farm.notice="This animal cannot be sold."
		return
	var price = LivestockRules.sale_price(farm.fleece_species,record) if kind==farm.SHEEP_KIND else (LivestockRules.sale_price(farm.dairy_species,record) if kind==farm.COW_KIND else (farm.pig_sale_price(index) if kind==3 else int(farm.BIRD_SALE_PRICES[kind])))
	record.for_sale=true
	record.sale_price=price
	farm.notice="%s reserved for tomorrow | %d gold." % [record.name,price]
	farm.save_progress()

static func settle_animal_sales(farm: Node) -> void:
	for i in range(farm.sheep_data.size()-1,-1,-1):
		if bool(farm.sheep_data[i].get("for_sale",false)):
			farm.cash_due+=int(farm.sheep_data[i].sale_price)
			farm.sheep_data.remove_at(i)
	for i in range(farm.cow_data.size()-1,-1,-1):
		if bool(farm.cow_data[i].get("for_sale",false)):
			farm.cash_due+=int(farm.cow_data[i].sale_price)
			farm.cow_data.remove_at(i)
	# Settle after daily feed and egg production, before growth and new arrivals.
	for i in range(farm.pig_data.size()-1,-1,-1):
		if not bool(farm.pig_data[i].get("for_sale",false)): continue
		farm.cash_due+=int(farm.pig_data[i].sale_price)
		farm.pig_data.remove_at(i)
		farm.scene_3d.remove_pig(i)
	for i in range(farm.hen_data.size()-1,-1,-1):
		if not bool(farm.hen_data[i].get("for_sale",false)): continue
		farm.cash_due+=int(farm.hen_data[i].sale_price)
		if i<farm.fed: farm.fed-=1
		if i<farm.drunk_hens: farm.drunk_hens-=1
		farm.hens-=1
		farm.hen_data.remove_at(i)
		farm.scene_3d.remove_hen(i)
	for i in range(farm.chick_data.size()-1,-1,-1):
		if not bool(farm.chick_data[i].get("for_sale",false)): continue
		farm.cash_due+=int(farm.chick_data[i].sale_price)
		if i<farm.fed_chicks: farm.fed_chicks-=1
		if i<farm.drunk_chicks: farm.drunk_chicks-=1
		farm.chick_data.remove_at(i)
		farm.chick_ages.remove_at(i)
		farm.chick_male.remove_at(i)
		farm.scene_3d.remove_chick(i)
	for i in range(farm.rooster_data.size()-1,-1,-1):
		if not bool(farm.rooster_data[i].get("for_sale",false)): continue
		farm.cash_due+=int(farm.rooster_data[i].sale_price)
		if i<farm.fed_roosters: farm.fed_roosters-=1
		if i<farm.drunk_roosters: farm.drunk_roosters-=1
		farm.rooster_count-=1
		farm.rooster_data.remove_at(i)
		if i<farm.scene_3d.rooster_models.size():
			var model: Dictionary=farm.scene_3d.rooster_models[i]
			farm.scene_3d.rooster_models.remove_at(i)
			var bird: Node3D=model.root
			bird.hide()
			bird.queue_free()
	farm.called_id=-1
	farm.pet_fx=-1

static func order_medicine(farm: Node, kind: int) -> void:
	if farm.merchant_pending: return
	var count: int = place_item_order(farm,farm.medicine_key(kind),farm.quantity)
	if count<=0:
		farm.notice="Not enough gold."
		return
	farm.notice="Ordered %d medicine. Arrives tomorrow." % count
	farm.save_progress()

static func settle_merchant_arrival(farm: Node) -> void:
	if not farm.merchant_pending or farm.merchant_day!=farm.day or farm.day_elapsed<farm.MERCHANT_ARRIVAL: return
	# Snapshot the quoted value before clearing the pending flag, which selects yesterday\'s prices.
	var quoted_shipment: int=shipment_value(farm)
	farm.merchant_pending=false
	farm.settle_animal_sales()
	# Index-based list buttons must be rebuilt before another touch is accepted.
	farm.menu_buttons.clear()
	if farm.menu_animal_id>=0 and farm.bird_kind()>=0 and farm.bird_index()<0:
		farm.menu=-1
		farm.menu_animal_id=-1
	if not farm.rename_bird.is_empty():
		var still_present = false
		for kind in range(6):
			for record in farm.animal_records(kind):
				if int(record.id)==int(farm.rename_bird.id): still_present=true
		if not still_present:
			farm.rename_bird={}
			farm.rename_dialog.hide()
	farm.deliver_pigs()
	farm.deliver_cows()
	farm.deliver_sheep()
	for key in delivery_keys(farm):
		farm.stock.transfer(farm,"orders","deliveries",key,farm.stock.amount(farm,"orders",key))
	farm.cash_due+=quoted_shipment
	farm.old_hills_quotes.clear()
	farm.legacy_shipment_quote=false
	farm.legacy_carrot_orders=0
	for key in farm.stock.locations.shipment:
		farm.stock.put(farm,"shipment",key,0)
	var arrivals = farm.pending_birds()
	for i in range(farm.ordered_hens):
		farm.hens+=1
		farm.hen_data.append(farm.new_bird("Hen",LivestockRules.POULTRY.growth))
	for i in range(farm.ordered_chicks+farm.ordered_male_chicks):
		farm.chick_ages.append(0)
		farm.chick_male.append(i>=farm.ordered_chicks)
		farm.chick_data.append(farm.new_bird("Chick",0))
	for i in range(farm.ordered_roosters):
		farm.rooster_data.append(farm.new_bird("Rooster",LivestockRules.POULTRY.growth))
	farm.rooster_count+=farm.ordered_roosters
	farm.ordered_hens=0
	farm.ordered_chicks=0
	farm.ordered_male_chicks=0
	farm.ordered_roosters=0
	for key in farm.legacy_orders: farm.legacy_orders[key]=0
	if arrivals>0:
		farm.notice="%d new birds arrived at the coop!" % arrivals
	if farm.watered:
		farm.drunk_hens=farm.hens
		farm.drunk_chicks=farm.chick_ages.size()
		farm.drunk_roosters=farm.rooster_count
	farm.feeding_requested=farm.stored_feed>0 and farm.total_fed()<farm.flock_size()
	farm.notice="Merchant arrived! Deliveries and earnings ready."
	farm.save_progress()

static func order_bird(farm: Node, kind: int,male: bool=false) -> void:
	if farm.merchant_pending: return
	var price: int=LivestockRules.POULTRY.buy[kind]
	if farm.gold<price or farm.reserved_places()>=farm.coop_capacity():
		farm.notice="Not enough gold or coop space."
		return
	farm.gold-=price
	match kind:
		0: farm.ordered_hens+=1
		1:
			if male: farm.ordered_male_chicks+=1
			else: farm.ordered_chicks+=1
		2: farm.ordered_roosters+=1
	farm.notice="Bird ordered. Arrives tomorrow."
	farm.save_progress()

static func sale_count(farm: Node) -> int:
	match farm.menu:
		farm.SELL_HENS: return farm.hens
		farm.SELL_CHICKS: return farm.chick_ages.size()
		farm.SELL_ROOSTERS: return farm.rooster_count
	return 0

static func sell_bird(farm: Node, index: int) -> void:
	if index<0 or index>=farm.sale_count(): return
	farm.toggle_animal_sale(0 if farm.menu==farm.SELL_HENS else (1 if farm.menu==farm.SELL_CHICKS else 2),index)

static func order_produce(farm: Node, kind: int) -> void:
	if farm.merchant_pending: return
	var count: int = place_item_order(farm,"carrots" if kind==0 else "wheat",farm.quantity)
	if count<=0: return
	farm.notice="Ordered %d produce. Arrives tomorrow." % count
	farm.save_progress()

static func pending_order_counts(farm: Node) -> Array[int]:
	return [farm.ordered_seeds,farm.ordered_wheat_seeds,farm.ordered_feed,farm.ordered_hens,farm.ordered_chicks,farm.ordered_roosters,farm.ordered_pigs,farm.ordered_male_chicks,farm.ordered_male_piglets,farm.ordered_sows,farm.ordered_boars,farm.ordered_pig_medicine,farm.ordered_poultry_medicine,farm.ordered_carrots,farm.ordered_wheat,farm.ordered_female_calves,farm.ordered_male_calves,farm.ordered_cows,farm.ordered_bulls,farm.ordered_cow_medicine,farm.ordered_female_lambs,farm.ordered_male_lambs,farm.ordered_ewes,farm.ordered_rams,farm.ordered_sheep_medicine,farm.ordered_potato_seeds,farm.ordered_cabbage_seeds,farm.ordered_cucumber_seeds,farm.ordered_strawberry_seeds,farm.ordered_tomato_seeds,farm.ordered_pumpkin_seeds,farm.ordered_onion_seeds,farm.ordered_radish_seeds]

static func order_paid_value(farm: Node,kind: int,count: int) -> int:
	if kind==13:
		var old_count: int=mini(count,int(farm.legacy_carrot_orders))
		return old_count*farm.CARROT_BUY_PRICE+(count-old_count)*produce_buy_price(farm,0)
	if farm.old_hills_quotes.has(kind):
		var prior:=mini(count,farm.old_hills_quotes[kind])
		return prior*int(farm.ORDER_PRICES[kind])+(count-prior)*item_order_price(farm,kind)
	var legacy: int=mini(count,int(farm.legacy_orders.get(str(kind),0)))
	var price: int = item_order_price(farm,kind)
	return (count-legacy)*price+legacy*int(farm.OLD_ORDER_PRICES.get(str(kind),price))

static func pending_order_value(farm: Node) -> int:
	var counts = farm.pending_order_counts()
	var total = 0
	for i in range(counts.size()): total+=order_paid_value(farm,i,counts[i])
	return total

static func cancel_order(farm: Node, kind: int,amount: int) -> void:
	if farm.merchant_pending: return
	var counts = farm.pending_order_counts()
	if kind<0 or kind>=counts.size(): return
	var count = mini(maxi(0,amount),counts[kind])
	if count==0: return
	if ITEM_ORDER_KEYS.has(kind):
		var key: String = ITEM_ORDER_KEYS[kind]
		farm.stock.put(farm,"orders",key,farm.stock.amount(farm,"orders",key)-count)
	else:
		match kind:
			3: farm.ordered_hens-=count
			4: farm.ordered_chicks-=count
			5: farm.ordered_roosters-=count
			6: farm.ordered_pigs-=count
			7: farm.ordered_male_chicks-=count
			8: farm.ordered_male_piglets-=count
			9: farm.ordered_sows-=count
			10: farm.ordered_boars-=count
			15: farm.ordered_female_calves-=count
			16: farm.ordered_male_calves-=count
			17: farm.ordered_cows-=count
			18: farm.ordered_bulls-=count
			20: farm.ordered_female_lambs-=count
			21: farm.ordered_male_lambs-=count
			22: farm.ordered_ewes-=count
			23: farm.ordered_rams-=count
	var refund = order_paid_value(farm,kind,count)
	if kind==13: farm.legacy_carrot_orders=maxi(0,farm.legacy_carrot_orders-count)
	if farm.legacy_orders.has(str(kind)):
		farm.legacy_orders[str(kind)]=maxi(0,int(farm.legacy_orders[str(kind)])-count)
	consume_old_quote(farm,kind,count)
	farm.gold+=refund
	farm.notice="Cancelled %d | Refunded %d gold." % [count,refund]
	farm.save_progress()

# Prices are quoted on packing day and retained until the next morning's arrival.
static func quote_season(farm: Node) -> int:
	if farm.merchant_pending and farm.legacy_shipment_quote: return 4
	return SeasonSystem.season(farm.day-1 if farm.merchant_pending else farm.day)

static func crop_sale_price(farm: Node, product: String, quoted: bool=false) -> int:
	if farm.profile==farm.HILLS:
		if product=="milk": return LivestockRules.GOAT.product_price
		if product=="wool": return LivestockRules.CURLY.product_price
	return farm.item_registry.price(product,quote_season(farm) if quoted else SeasonSystem.season(farm.day))

static func produce_buy_price(farm: Node, kind: int) -> int:
	return item_buy_price(farm,"carrots" if kind==0 else "wheat")

static func consume_old_quote(farm,key,count:int) -> void:
	if not farm.old_hills_quotes.has(key): return
	farm.old_hills_quotes[key]-=count
	if farm.old_hills_quotes[key]<=0: farm.old_hills_quotes.erase(key)

static func shipment_line(farm,key:String,count:int,season:int) -> int:
	if count<=0: return 0
	if farm.profile==farm.HILLS and key in ["milk","wool"]:
		var prior:=mini(count,farm.old_hills_quotes.get(key,0))
		return prior*farm.item_registry.price(key,season)+(count-prior)*crop_sale_price(farm,key)
	return count*farm.item_registry.price(key,season)

static func shipment_value(farm: Node) -> int:
	var total: int = 0
	var season: int = quote_season(farm)
	for key in farm.stock.locations.shipment:
		total += shipment_line(farm,key,farm.stock.amount(farm,"shipment",key),season)
	return total

static func withdraw_shipment(farm: Node, kind: int,amount: int) -> void:
	if farm.merchant_pending or kind<0 or kind>=SHIPMENT_KEYS.size(): return
	var count: int = farm.stock.transfer(farm,"shipment","bag",SHIPMENT_KEYS[kind],amount)
	consume_old_quote(farm,SHIPMENT_KEYS[kind],count)
	farm.notice="Returned %d products to your bag." % count
	farm.save_progress()

static func delivery_item_count(farm: Node) -> int:
	return farm.stock.total(farm,"deliveries")

static func collect_delivery(farm: Node) -> void:
	var moved: int = 0
	for key in delivery_keys(farm):
		moved += farm.stock.transfer(farm,"deliveries","bag",key,farm.stock.amount(farm,"deliveries",key))
	farm.notice="Collected %d items. Remaining supplies stay here." % moved if farm.delivery_item_count()>0 else "Deliveries collected."
	farm.save_progress()

static func sale_amount(farm: Node, stock: int) -> int:
	return stock if farm.quantity_all and farm.menu in [farm.SHIP_ADD_MENU,farm.SHIP_EGGS_MENU] else mini(stock,farm.quantity)

static func can_order_cow(farm: Node, kind: int) -> bool:
	return kind>=0 and kind<4 and not farm.merchant_pending and farm.cow_reserved_places()<farm.cow_capacity() and farm.gold>=item_order_price(farm,15+kind)

static func order_cow(farm: Node, kind: int) -> void:
	if not farm.can_order_cow(kind):
		farm.notice="Build a cowshed, reserve space and check gold."
		return
	farm.gold-=item_order_price(farm,15+kind)
	var key: String=["ordered_female_calves","ordered_male_calves","ordered_cows","ordered_bulls"][kind]
	farm.set(key,int(farm.get(key))+1)
	farm.notice="Cattle ordered. Arrives tomorrow."
	farm.save_progress()

static func can_order_sheep(farm: Node, kind: int) -> bool:
	return kind>=0 and kind<4 and not farm.merchant_pending and farm.sheep_reserved_places()<farm.sheep_capacity() and farm.gold>=item_order_price(farm,20+kind)

static func order_sheep(farm: Node, kind: int) -> void:
	if not farm.can_order_sheep(kind):
		farm.notice="Build a sheep barn, reserve space and check gold."
		return
	farm.gold-=item_order_price(farm,20+kind)
	var key: String=["ordered_female_lambs","ordered_male_lambs","ordered_ewes","ordered_rams"][kind]
	farm.set(key,int(farm.get(key))+1)
	farm.notice="Sheep ordered. Arrives tomorrow."
	farm.save_progress()

