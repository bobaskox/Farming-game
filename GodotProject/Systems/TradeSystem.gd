extends RefCounted
# Orders, shipments, refunds, animal sales and merchant settlement.
# Stateless service: Farm owns all persisted and runtime fields. No retained Farm reference.
# Call the stable Farm methods when another subsystem is needed.
const LivestockRules = preload("res://LivestockRules.gd")
const CropCatalog = preload("res://Systems/CropCatalog.gd")
const SeasonSystem = preload("res://Systems/SeasonSystem.gd")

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
	var price = LivestockRules.sale_price("sheep",record) if kind==farm.SHEEP_KIND else (LivestockRules.sale_price("cow",record) if kind==farm.COW_KIND else (farm.pig_sale_price(index) if kind==3 else int(farm.BIRD_SALE_PRICES[kind])))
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
	var key = "ordered_"+farm.medicine_key(kind)
	var price = 30 if kind==farm.SHEEP_KIND else (50 if kind==farm.COW_KIND else (farm.PIG_MEDICINE_PRICE if kind==3 else farm.POULTRY_MEDICINE_PRICE))
	var count = mini(farm.quantity,farm.gold/price)
	if count<=0:
		farm.notice="Not enough gold."
		return
	farm.gold-=count*price
	farm.set(key,int(farm.get(key))+count)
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
	farm.delivered_sheep_medicine+=farm.ordered_sheep_medicine
	farm.ordered_sheep_medicine=0
	farm.delivered_cow_medicine+=farm.ordered_cow_medicine
	farm.ordered_cow_medicine=0
	farm.delivered_wheat_seeds+=farm.ordered_wheat_seeds
	farm.ordered_wheat_seeds=0
	farm.delivered_potato_seeds+=farm.ordered_potato_seeds
	farm.delivered_cabbage_seeds+=farm.ordered_cabbage_seeds
	farm.ordered_potato_seeds=0
	farm.ordered_cabbage_seeds=0
	farm.delivered_cucumber_seeds+=farm.ordered_cucumber_seeds
	farm.ordered_cucumber_seeds=0
	farm.delivered_strawberry_seeds+=farm.ordered_strawberry_seeds
	farm.ordered_strawberry_seeds=0
	farm.delivered_tomato_seeds+=farm.ordered_tomato_seeds
	farm.ordered_tomato_seeds=0
	farm.delivered_pumpkin_seeds+=farm.ordered_pumpkin_seeds
	farm.ordered_pumpkin_seeds=0
	farm.delivered_seeds+=farm.ordered_seeds
	farm.delivered_feed+=farm.ordered_feed
	farm.delivered_pig_medicine+=farm.ordered_pig_medicine
	farm.delivered_poultry_medicine+=farm.ordered_poultry_medicine
	farm.ordered_pig_medicine=0
	farm.ordered_poultry_medicine=0
	farm.delivered_carrots+=farm.ordered_carrots
	farm.delivered_wheat+=farm.ordered_wheat
	farm.ordered_carrots=0
	farm.ordered_wheat=0
	farm.ordered_seeds=0
	farm.ordered_feed=0
	farm.cash_due+=quoted_shipment
	farm.legacy_shipment_quote=false
	farm.legacy_carrot_orders=0
	farm.shipping_flour=0
	farm.shipping_milk=0
	farm.shipping_wool=0
	farm.shipping_truffles=0
	farm.shipping_wheat=0
	farm.egg_shipping.fill(0)
	farm.shipping_carrots=0
	farm.shipping_potatoes=0
	farm.shipping_cabbages=0
	farm.shipping_cucumbers=0
	farm.shipping_strawberries=0
	farm.shipping_tomatoes=0
	farm.shipping_pumpkins=0
	farm.shipping_eggs=0
	var arrivals = farm.pending_birds()
	for i in range(farm.ordered_hens):
		farm.hens+=1
		farm.hen_data.append(farm.new_bird("Hen",6))
	for i in range(farm.ordered_chicks+farm.ordered_male_chicks):
		farm.chick_ages.append(0)
		farm.chick_male.append(i>=farm.ordered_chicks)
		farm.chick_data.append(farm.new_bird("Chick",0))
	for i in range(farm.ordered_roosters):
		farm.rooster_data.append(farm.new_bird("Rooster",6))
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
	var price: int=farm.ORDER_PRICES[[3,4,5][kind]]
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
	var price: int = produce_buy_price(farm,kind)
	var count = mini(farm.quantity,farm.gold/price)
	if count<=0: return
	farm.gold-=count*price
	if kind==0: farm.ordered_carrots+=count
	else: farm.ordered_wheat+=count
	farm.notice="Ordered %d produce. Arrives tomorrow." % count
	farm.save_progress()

static func pending_order_counts(farm: Node) -> Array[int]:
	return [farm.ordered_seeds,farm.ordered_wheat_seeds,farm.ordered_feed,farm.ordered_hens,farm.ordered_chicks,farm.ordered_roosters,farm.ordered_pigs,farm.ordered_male_chicks,farm.ordered_male_piglets,farm.ordered_sows,farm.ordered_boars,farm.ordered_pig_medicine,farm.ordered_poultry_medicine,farm.ordered_carrots,farm.ordered_wheat,farm.ordered_female_calves,farm.ordered_male_calves,farm.ordered_cows,farm.ordered_bulls,farm.ordered_cow_medicine,farm.ordered_female_lambs,farm.ordered_male_lambs,farm.ordered_ewes,farm.ordered_rams,farm.ordered_sheep_medicine,farm.ordered_potato_seeds,farm.ordered_cabbage_seeds,farm.ordered_cucumber_seeds,farm.ordered_strawberry_seeds,farm.ordered_tomato_seeds,farm.ordered_pumpkin_seeds]

static func order_paid_value(farm: Node,kind: int,count: int) -> int:
	if kind==13:
		var old_count: int=mini(count,int(farm.legacy_carrot_orders))
		return old_count*farm.CARROT_BUY_PRICE+(count-old_count)*produce_buy_price(farm,0)
	var legacy: int=mini(count,int(farm.legacy_orders.get(str(kind),0)))
	return (count-legacy)*int(farm.ORDER_PRICES[kind])+legacy*int(farm.OLD_ORDER_PRICES.get(str(kind),farm.ORDER_PRICES[kind]))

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
	match kind:
		0: farm.ordered_seeds-=count
		1: farm.ordered_wheat_seeds-=count
		2: farm.ordered_feed-=count
		3: farm.ordered_hens-=count
		4: farm.ordered_chicks-=count
		5: farm.ordered_roosters-=count
		6: farm.ordered_pigs-=count
		7: farm.ordered_male_chicks-=count
		8: farm.ordered_male_piglets-=count
		9: farm.ordered_sows-=count
		10: farm.ordered_boars-=count
		11: farm.ordered_pig_medicine-=count
		12: farm.ordered_poultry_medicine-=count
		13: farm.ordered_carrots-=count
		14: farm.ordered_wheat-=count
		15: farm.ordered_female_calves-=count
		16: farm.ordered_male_calves-=count
		17: farm.ordered_cows-=count
		18: farm.ordered_bulls-=count
		19: farm.ordered_cow_medicine-=count
		20: farm.ordered_female_lambs-=count
		21: farm.ordered_male_lambs-=count
		22: farm.ordered_ewes-=count
		23: farm.ordered_rams-=count
		24: farm.ordered_sheep_medicine-=count
		25: farm.ordered_potato_seeds-=count
		26: farm.ordered_cabbage_seeds-=count
		27: farm.ordered_cucumber_seeds-=count
		28: farm.ordered_strawberry_seeds-=count
		29: farm.ordered_tomato_seeds-=count
		30: farm.ordered_pumpkin_seeds-=count
	var refund = order_paid_value(farm,kind,count)
	if kind==13: farm.legacy_carrot_orders=maxi(0,farm.legacy_carrot_orders-count)
	if farm.legacy_orders.has(str(kind)):
		farm.legacy_orders[str(kind)]=maxi(0,int(farm.legacy_orders[str(kind)])-count)
	farm.gold+=refund
	farm.notice="Cancelled %d | Refunded %d gold." % [count,refund]
	farm.save_progress()

# Prices are quoted on packing day and retained until the next morning's arrival.
static func quote_season(farm: Node) -> int:
	if farm.merchant_pending and farm.legacy_shipment_quote: return 4
	return SeasonSystem.season(farm.day-1 if farm.merchant_pending else farm.day)

static func crop_sale_price(farm: Node, product: String, quoted: bool=false) -> int:
	return CropCatalog.product_price(product,quote_season(farm) if quoted else SeasonSystem.season(farm.day))

static func produce_buy_price(farm: Node, kind: int) -> int:
	# Keep wheat milling cheaper than buying feed (3 G vs 4 G for two portions).
	# Carrots must not be cheaper to purchase than to ship in winter.
	if kind!=0: return farm.WHEAT_BUY_PRICE
	var order_day: int=farm.day-1 if farm.merchant_pending else farm.day
	return 9 if SeasonSystem.season(order_day)==3 else farm.CARROT_BUY_PRICE

static func shipment_value(farm: Node) -> int:
	var total: int=farm.egg_value(farm.egg_shipping)+farm.shipping_truffles*farm.TRUFFLE_PRICE+farm.shipping_flour*farm.FLOUR_PRICE+farm.shipping_milk*20+farm.shipping_wool*30
	for product in farm.CELLAR_KEYS:
		total+=int(farm.get("shipping_"+product))*crop_sale_price(farm,product,true)
	return total

static func withdraw_shipment(farm: Node, kind: int,amount: int) -> void:
	if farm.merchant_pending: return
	var count = maxi(0,amount)
	match kind:
		0:
			count=mini(count,mini(farm.shipping_carrots,farm.bag_room("carrots")))
			farm.shipping_carrots-=count
			farm.carrots+=count
		1:
			count=mini(count,mini(farm.shipping_wheat,farm.bag_room("wheat")))
			farm.shipping_wheat-=count
			farm.wheat+=count
		2:
			count=mini(count,mini(farm.shipping_truffles,farm.bag_room("truffles")))
			farm.shipping_truffles-=count
			farm.truffles+=count
		9:
			count=mini(count,mini(farm.shipping_wool,farm.bag_room("wool")))
			farm.shipping_wool-=count
			farm.wool+=count
		8:
			count=mini(count,mini(farm.shipping_milk,farm.bag_room("milk")))
			farm.shipping_milk-=count
			farm.milk+=count
		7:
			count=mini(count,mini(farm.shipping_flour,farm.bag_room("flour")))
			farm.shipping_flour-=count
			farm.flour+=count
		10,11,12,13,14,15:
			var product: String = ["potatoes","cabbages","cucumbers","strawberries","tomatoes","pumpkins"][kind-10]
			var source: String = "shipping_"+product
			count=mini(count,mini(int(farm.get(source)),farm.bag_room(product)))
			farm.set(source,int(farm.get(source))-count)
			farm.set(product,int(farm.get(product))+count)
		3,4,5,6:
			var quality = kind-3
			count=mini(count,mini(farm.egg_shipping[quality],farm.bag_room("egg_%d" % quality)))
			farm.egg_shipping[quality]-=count
			farm.egg_stock[quality]+=count
			farm.shipping_eggs-=count
			farm.eggs+=count
		_: return
	farm.notice="Returned %d products to your bag." % count
	farm.save_progress()

static func delivery_item_count(farm: Node) -> int:
	return farm.delivered_seeds+farm.delivered_wheat_seeds+farm.delivered_feed+farm.delivered_pig_medicine+farm.delivered_poultry_medicine+farm.delivered_carrots+farm.delivered_wheat+farm.delivered_cow_medicine+farm.delivered_sheep_medicine+farm.delivered_potato_seeds+farm.delivered_cabbage_seeds+farm.delivered_cucumber_seeds+farm.delivered_strawberry_seeds+farm.delivered_tomato_seeds+farm.delivered_pumpkin_seeds

static func collect_delivery(farm: Node) -> void:
	var moved = 0
	for pair in [["seeds","delivered_seeds"],["wheat_seeds","delivered_wheat_seeds"],["feed","delivered_feed"],["pig_medicine","delivered_pig_medicine"],["poultry_medicine","delivered_poultry_medicine"],["carrots","delivered_carrots"],["wheat","delivered_wheat"],["cow_medicine","delivered_cow_medicine"],["sheep_medicine","delivered_sheep_medicine"],["potato_seeds","delivered_potato_seeds"],["cabbage_seeds","delivered_cabbage_seeds"],["cucumber_seeds","delivered_cucumber_seeds"],["strawberry_seeds","delivered_strawberry_seeds"],["tomato_seeds","delivered_tomato_seeds"],["pumpkin_seeds","delivered_pumpkin_seeds"]]:
		var key: String=pair[0]
		var source: String=pair[1]
		var count = mini(int(farm.get(source)),farm.bag_room(key))
		farm.set(key,int(farm.get(key))+count)
		farm.set(source,int(farm.get(source))-count)
		moved+=count
	farm.notice="Collected %d items. Remaining supplies stay here." % moved if farm.delivery_item_count()>0 else "Deliveries collected."
	farm.save_progress()

static func sale_amount(farm: Node, stock: int) -> int:
	return stock if farm.quantity_all and farm.menu in [farm.SHIP_ADD_MENU,farm.SHIP_EGGS_MENU] else mini(stock,farm.quantity)

static func can_order_cow(farm: Node, kind: int) -> bool:
	return kind>=0 and kind<4 and not farm.merchant_pending and farm.cow_reserved_places()<farm.cow_capacity() and farm.gold>=int(farm.ORDER_PRICES[15+kind])

static func order_cow(farm: Node, kind: int) -> void:
	if not farm.can_order_cow(kind):
		farm.notice="Build a cowshed, reserve space and check gold."
		return
	farm.gold-=int(farm.ORDER_PRICES[15+kind])
	var key: String=["ordered_female_calves","ordered_male_calves","ordered_cows","ordered_bulls"][kind]
	farm.set(key,int(farm.get(key))+1)
	farm.notice="Cattle ordered. Arrives tomorrow."
	farm.save_progress()

static func can_order_sheep(farm: Node, kind: int) -> bool:
	return kind>=0 and kind<4 and not farm.merchant_pending and farm.sheep_reserved_places()<farm.sheep_capacity() and farm.gold>=int(farm.ORDER_PRICES[20+kind])

static func order_sheep(farm: Node, kind: int) -> void:
	if not farm.can_order_sheep(kind):
		farm.notice="Build a sheep barn, reserve space and check gold."
		return
	farm.gold-=int(farm.ORDER_PRICES[20+kind])
	var key: String=["ordered_female_lambs","ordered_male_lambs","ordered_ewes","ordered_rams"][kind]
	farm.set(key,int(farm.get(key))+1)
	farm.notice="Sheep ordered. Arrives tomorrow."
	farm.save_progress()

