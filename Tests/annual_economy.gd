extends RefCounted
# Paired cash-flow benchmark. Use a fresh game, normal deliveries and construction.
# Skip travel and animations. Disable random illness so only the feed policy differs.
const FarmScene = preload("res://Farm.tscn")
const Trade = preload("res://Systems/TradeSystem.gd")
const Inventory = preload("res://Systems/InventorySystem.gd")
const Calendar = preload("res://Systems/SeasonSystem.gd")

static func simulate(test, grind: bool) -> Array:
	var f = FarmScene.instantiate()
	test.root.add_child(f)
	f.save_enabled=false
	f.start_new_session()
	f.illness_rolls_enabled=false
	f.set_process(false)
	var label := "quern" if grind else "ready"
	var opening: int=f.gold
	var start_feed: int=f.feed
	var bought_feed := 0
	var bought_wheat := 0
	var consumed := 0
	var yield_per_wheat: int=preload("res://Content/Halfling/Recipes.gd").FEED_PER_WHEAT
	var balances := []
	var season_open := opening
	var revenue := 0
	var inputs := 0
	var seed_cost := 0
	var building := 0
	var carrots := 0
	var wheat := 0
	var milled := 0
	var lowest := opening
	var build_day := 0
	for day in range(1,Calendar.DAYS_PER_YEAR+1):
		var context := "%s day %d" % [label,day]
		test.check(f.day==day and not f.merchant_pending,context+" calendar")
		f.collect_delivery()
		if f.mill_ready>0: f.collect_mill_feed()
		var wheat_before: int=f.wheat
		# Use the six free wheat seeds once, then dedicate all starter plots to carrots.
		for i in range(f.STARTER_PLOTS):
			for tool in [2,f.HARVEST_MODE,f.AXE_MODE,f.PICK_MODE,f.HOE_MODE,f.HOE_MODE]:
				if f.plot_can_use(i,tool): f.apply_tool(i,tool)
			f.selected_crop="wheat" if day==1 and i>=6 else "carrot"
			if Inventory.can_mature(day,f.selected_crop) and f.plot_can_use(i,0): f.apply_tool(i,0)
			if f.plot_can_use(i,1): f.apply_tool(i,1)
		carrots+=f.carrots
		wheat+=f.wheat-wheat_before
		consumed+=f.pig_ration(0)
		f.refill_pigs()
		f.menu_action(100)
		f.settle_pig_care()
		test.check(f.pig_data[0].fed and f.pig_watered,context+" Ania fed and watered")
		if grind and f.mill_built and f.wheat>0:
			milled+=f.wheat
			f.mill_feed(f.wheat)
		for product in ["carrots","wheat"]:
			if product=="wheat" and grind: continue
			var count: int=f.bag_count(product)
			if count>0: test.check(Trade.pack_product(f,product,count)==count,context+" shipment "+product)
		var before: int=f.gold
		if grind and not f.mill_built and f.can_begin_build(3):
			f.begin_build(3)
			build_day=day
		building+=before-f.gold
		before=f.gold
		# Keep a short reserve. Bought wheat needs one extra night to grind.
		var remaining := Calendar.DAYS_PER_YEAR-day
		var reserve: int=f.feed+f.mill_pending*yield_per_wheat
		if remaining>0 and reserve<=2*f.PIG_RATION and reserve<remaining*f.PIG_RATION:
			var portions: int=mini(10,remaining)*f.PIG_RATION-reserve
			if grind: bought_wheat+=Trade.place_item_order(f,"wheat",ceili(float(portions)/yield_per_wheat))
			else: bought_feed+=Trade.place_item_order(f,"feed",portions)
		inputs+=before-f.gold
		before=f.gold
		# Buy tomorrow's seeds only when a plot will be free and the crop can finish.
		var needed := 0
		if day<Calendar.DAYS_PER_YEAR and Inventory.can_mature(day+1,"carrot"):
			for i in range(f.STARTER_PLOTS):
				var bed: Dictionary=f.plots[i]
				if bed.age<0 or bed.age+1>=f.crop_days(bed.crop): needed+=1
		if needed>f.seeds: Trade.place_item_order(f,"seeds",needed-f.seeds)
		seed_cost+=before-f.gold
		lowest=mini(lowest,f.gold)
		var quote: int=f.shipment_value()
		f.next_day()
		if f.merchant_pending:
			f.day_elapsed=f.MERCHANT_ARRIVAL
			f.settle_merchant_arrival()
		before=f.gold
		f.open_menu(1)
		f.menu_action(22)
		f.close_menu()
		test.check(f.gold-before==quote and f.cash_due==0,context+" collect quoted earnings")
		revenue+=quote
		test.check(f.gold==season_open+revenue-inputs-seed_cost-building and f.gold>=0,context+" cash reconciliation")
		test.check(f.bag_used()<=f.bag_capacity() and f.validate_state(f.snapshot_state()),context+" valid inventory and save")
		test.check(start_feed+bought_feed+milled*yield_per_wheat==consumed+f.feed+f.delivered_feed+f.mill_ready,context+" feed conservation")
		balances.append(f.gold)
		if day%Calendar.DAYS_PER_SEASON==0:
			print("ECONOMY ",label," ",Calendar.season_name(day)," sales=",revenue," seeds=",seed_cost," feed_inputs=",inputs," construction=",building," net=",f.gold-season_open," closing=",f.gold," feed=",f.feed," mill_ready=",f.mill_ready)
			season_open=f.gold
			revenue=0
			seed_cost=0
			inputs=0
			building=0
		if day%10==0: await test.process_frame
	test.check(f.day==121 and f.relief_day==0 and carrots>0 and wheat>0,label+" full year from starting resources")
	test.check(f.mill_built==grind and (milled>0)==grind,label+" feed strategy")
	print("ECONOMY ",label," opening=",opening," minimum=",lowest," carrots=",carrots," wheat=",wheat," consumed=",consumed," bought_feed=",bought_feed," bought_wheat=",bought_wheat," milled=",milled," build_day=",build_day," closing=",f.gold)
	f.queue_free()
	await test.process_frame
	return [balances,carrots,wheat,consumed]

static func run(test) -> void:
	var a: Array=await simulate(test,false)
	var b: Array=await simulate(test,true)
	test.check(a.slice(1)==b.slice(1),"Both farms harvest equal crops and feed the same rations")
	var ready: Array=a[0]
	var quern: Array=b[0]
	var last_deficit := 0
	for i in range(ready.size()):
		if quern[i]<ready[i]: last_deficit=i+1
	print("ECONOMY quern cash advantage=",quern.back()-ready.back()," last day behind=",last_deficit)
