extends RefCounted
# Stateless action router. Farm retains the public entry point and the hot mill action.

static func menu_action(farm: Node, action: int) -> void:
	if farm.menu==farm.OrchardState.BOOK and action!=-1 and action!=-4 and action!=-5: return
	if action==farm.OrchardState.REMOVE_BACK:
		if farm.menu==farm.OrchardState.REMOVE_MENU: farm.open_menu(farm.OrchardState.MENU)
		return
	if action==farm.OrchardState.REMOVE_CONFIRM:
		farm.OrchardState.remove_confirmed(farm)
		return
	if action>=farm.OrchardState.SHIP_BASE and action<farm.OrchardState.TAKE_BASE+farm.OrchardState.FRUITS.size():
		if farm.profile!=farm.HILLS: return
		var key:String=farm.OrchardState.FRUITS[(action-farm.OrchardState.SHIP_BASE)%farm.OrchardState.FRUITS.size()]
		if action<farm.OrchardState.RETURN_BASE and farm.menu==farm.SHIP_ADD_MENU and not farm.merchant_pending:
			var count:int=farm.TradeSystem.pack_product(farm,key,farm.sale_amount(farm.bag_count(key)))
			farm.notice="Packed %d products."%count
			farm.save_progress()
		elif action>=farm.OrchardState.RETURN_BASE and action<farm.OrchardState.STORE_BASE and farm.menu==farm.SHIP_REMOVE_MENU:
			farm.withdraw_shipment(farm.TradeSystem.SHIPMENT_KEYS.find(key),farm.quantity)
		elif action>=farm.OrchardState.STORE_BASE and farm.menu==farm.CELLAR_MENU:
			farm.OrchardState.fruit_cellar(farm,key,action<farm.OrchardState.TAKE_BASE)
		farm.queue_redraw()
		return
	if action==farm.OrchardState.HARVEST:
		if farm.menu==farm.OrchardState.MENU: farm.OrchardState.start_harvest(farm,farm.OrchardState.selected(farm))
		return
	if action==farm.OrchardState.BUY:
		farm.OrchardState.purchase(farm)
		return
	if action in [farm.OrchardState.WATER,farm.OrchardState.FERTILIZE]:
		if farm.menu==farm.OrchardState.MENU:
			var slot: Dictionary =farm.OrchardState.selected(farm)
			if action==farm.OrchardState.WATER: farm.OrchardState.water(farm,slot)
			else: farm.OrchardState.fertilize(farm,slot)
		return
	if action==farm.SMITH_MENU:
		if farm.menu==2 and farm.profile!=farm.LEGACY: farm.open_menu(farm.SMITH_MENU)
		return
	if action==farm.Riding.BUY:
		farm.Riding.purchase(farm)
		return
	if action in [95,797] and farm.menu!=farm.MILL_MENU: return
	if farm.profile!=farm.LEGACY and action in [50,60,99,100,134,1330,1331,1430,1431,135,136,137,1332,1432,1334,1434]: return
	farm.queue_redraw()
	if action==farm.FARMS_MENU and farm.menu==farm.TITLE_MENU:
		farm.farm_error=""
		farm.open_menu(farm.FARMS_MENU)
		return
	if action>=farm.SELECT_FARM and action<farm.SELECT_FARM+3:
		farm.select_farm(action-farm.SELECT_FARM)
		return
	if action==farm.LivestockPanel.UPGRADES_ACTION:
		if farm.LivestockPanel.is_ledger(farm,farm.menu):
			farm.husbandry_tab=farm.LivestockPanel.UPGRADE_TAB
			farm.menu_content_page=0
			farm.menu_buttons.clear()
			farm.queue_redraw()
		return
	if action<=farm.LivestockPanel.FILTER_BASE and action>farm.LivestockPanel.FILTER_BASE-4:
		if farm.LivestockPanel.is_ledger(farm,farm.menu) and farm.husbandry_tab==1:
			farm.livestock_filter=farm.LivestockPanel.FILTER_BASE-action
			farm.menu_content_page=0
			farm.menu_buttons.clear()
			farm.queue_redraw()
		return
	if farm.LivestockPanel.is_select(action):
		if not farm.LivestockPanel.is_ledger(farm,farm.menu) or farm.husbandry_tab!=1: return
		var entry: Vector2i=farm.LivestockPanel.entry_for(action)
		if entry not in farm.LivestockPanel.entries(farm,farm.menu,farm.livestock_filter): return
		var parent: int=farm.menu
		var filter: int=farm.livestock_filter
		var page: int=farm.menu_content_page
		farm.open_menu(farm.animal_menu_id(entry.x,entry.y))
		farm.livestock_return_parent=parent
		farm.livestock_return_filter=filter
		farm.livestock_return_page=page
		return
	if action in [1580,1581] and farm.bird_kind()>=0 and farm.livestock_return_parent>=0:
		var parent: int=farm.livestock_return_parent
		var filter: int=farm.livestock_return_filter
		var page: int=farm.livestock_return_page
		farm.open_menu(parent)
		farm.husbandry_tab=1
		farm.livestock_filter=filter
		farm.menu_content_page=page
		return
	if action>=farm.CARPENTER_BUY_BASE and action<farm.CARPENTER_BUY_BASE+farm.HomeLayout.SHOP_IDS.size():
		farm.buy_furniture(farm.HomeLayout.SHOP_IDS[action-farm.CARPENTER_BUY_BASE])
		return
	if action==farm.HalflingHome.HOME_ACTION and farm.menu==2:
		if farm.inside_home: farm.leave_home()
		else: farm.enter_home()
		return
	if action>=farm.CELLAR_STORE_BASE and action<farm.CELLAR_TAKE_BASE+farm.CELLAR_KEYS.size():
		if farm.menu==farm.CELLAR_MENU:
			var deposit: bool=action<farm.CELLAR_TAKE_BASE
			farm.cellar_move(action-(farm.CELLAR_STORE_BASE if deposit else farm.CELLAR_TAKE_BASE),deposit)
		farm.queue_redraw()
		return
	if action>=1630 and action<=1634:
		if action in [1630,1631] and farm.menu==farm.SOW_MENU:
			farm.selected_crop="pumpkin"
			farm.pumpkin_vertical=action==1631
			farm.mode=0
			farm.notice="Selected: Pumpkin seeds ("+("vertical" if farm.pumpkin_vertical else "horizontal")+")"
			farm.close_menu()
		elif action>=1632 and farm.merchant_pending:
			farm.notice="Wait for the merchant to arrive."
		elif action==1632 and farm.menu==farm.ORDER_SEEDS_MENU:
			var count: int = farm.TradeSystem.place_item_order(farm,"pumpkin_seeds",farm.quantity)
			if count>0:
				farm.notice="Ordered %d pumpkin seeds. Delivery tomorrow." % count
			else: farm.notice="Not enough gold."
		elif action==1633 and farm.menu==farm.SHIP_ADD_MENU:
			var count: int = farm.TradeSystem.pack_product(farm,"pumpkins",farm.sale_amount(farm.stock.locations.bag.pumpkins))
			farm.notice="Packed %d pumpkins." % count
		elif action==1634 and farm.menu==farm.SHIP_REMOVE_MENU:
			farm.withdraw_shipment(15,farm.quantity)
		farm.save_progress()
		farm.queue_redraw()
		return
	if (action>=1600 and action<=1607) or (action>=1610 and action<=1621) or (action>=1660 and action<=1667):
		var group_size: int = 3 if action>=1610 and action<=1621 else 2
		var offset: int = action-(1660 if action>=1660 else (1600 if action<1610 else 1610))
		var slot: int = offset%group_size
		var operation: int = offset/group_size
		var crop: String = (["onion","radish"] if action>=1660 else (["potato","cabbage"] if action<1610 else ["cucumber","strawberry","tomato"]))[slot]
		var rules: Dictionary = farm.CropCatalog.rules(crop)
		var seed_key: String = str(rules.seed_key)
		var product: String = str(rules.product_key)
		if operation==0 and farm.menu==farm.SOW_MENU:
			farm.selected_crop=crop
			farm.mode=0
			farm.notice="Selected: %s seeds" % crop
			farm.close_menu()
		elif operation>0 and farm.merchant_pending:
			farm.notice="Wait for the merchant to arrive."
		elif operation==1 and farm.menu==farm.ORDER_SEEDS_MENU:
			var count: int = farm.TradeSystem.place_item_order(farm,seed_key,farm.quantity)
			if count>0:
				farm.notice="Ordered %d %s seeds. Delivery tomorrow." % [count,crop]
			else: farm.notice="Not enough gold."
		elif operation==2 and farm.menu==farm.SHIP_ADD_MENU:
			var count: int = farm.TradeSystem.pack_product(farm,product,farm.sale_amount(farm.bag_count(product)))
			farm.notice="Packed %d %s." % [count,product]
		elif operation==3 and farm.menu==farm.SHIP_REMOVE_MENU:
			farm.withdraw_shipment(farm.TradeSystem.SHIPMENT_KEYS.find(product),farm.quantity)
		farm.save_progress()
		farm.queue_redraw()
		return
	if farm.menu==farm.DAILY_CARE_MENU and action not in [-1,-4,-5]: return
	if action==1500 and farm.menu==2:
		farm.open_menu(farm.RESOURCE_CHEST_MENU)
		return
	if action>=1510 and action<1526:
		if farm.menu==farm.RESOURCE_CHEST_MENU: farm.resource_chest_move((action-1510)%8,action<1518)
		farm.queue_redraw()
		return
	if action>=1540 and action<1578:
		var kind: int = farm.COW_KIND if action<1560 else farm.SHEEP_KIND
		var index: int = action-(1540 if kind==farm.COW_KIND else 1560)
		if farm.menu==(farm.COW_LEDGER if kind==farm.COW_KIND else farm.SHEEP_LEDGER) and farm.husbandry_tab==farm.PET_LIST_TAB:
			var record: Dictionary = farm.bird_record(kind,index)
			if not record.is_empty() and not bool(record.petted): farm.call_animal(kind,index)
		return
	if action==1581 and farm.bird_kind() in [0,1,2,3]:
		farm.animal_group=farm.bird_kind()
		farm.animal_parent=farm.PIG_PEN_MENU if farm.animal_group==3 else 3
		farm.open_menu(farm.ANIMAL_LIST_MENU)
		return
	if action==1580 and farm.bird_kind() in [farm.COW_KIND,farm.SHEEP_KIND]:
		farm.open_menu(farm.COW_LEDGER if farm.bird_kind()==farm.COW_KIND else farm.SHEEP_LEDGER)
		return
	if action>=1530 and action<=1534:
		if farm.menu==farm.ORDER_BIRDS:
			farm.order_animal_group=action-1530 if action<1534 else -1
			farm.menu_content_page=0
			farm.menu_buttons.clear()
		farm.queue_redraw()
		return
	if action>=1400 and action<1500:
		farm.sheep_menu_action(action)
		farm.queue_redraw()
		return
	if action>=1300 and action<1400:
		farm.cow_menu_action(action)
		farm.queue_redraw()
		return
	if action>=farm.CANCEL_ANIMAL_SALE_BASE and action<farm.CANCEL_ANIMAL_SALE_BASE+384:
		if farm.menu==farm.SHIP_SUMMARY_MENU and not farm.merchant_pending:
			var kind: int = (action-farm.CANCEL_ANIMAL_SALE_BASE)/64
			var index: int = (action-farm.CANCEL_ANIMAL_SALE_BASE)%64
			var record: Dictionary = farm.bird_record(kind,index)
			if not record.is_empty() and bool(record.get("for_sale",false)):
				farm.toggle_animal_sale(kind,index)
				farm.save_progress()
		farm.queue_redraw()
		return
	if farm.merchant_pending and (action in [10,11,13,20,23,43,44,45,98,138,804,805,806,807,809,810,813,814,817,818] or action in [90,91,92,93] or (farm.menu==farm.ORDER_CANCEL_MENU and action>=170 and action<170+farm.ORDER_NAMES.size()) or (farm.menu in [farm.SHIP_REMOVE_MENU,farm.SHIP_REMOVE_EGGS_MENU] and action>=180 and action<=186)):
		farm.notice="Wait for the merchant to arrive."
		return
	if action==812:
		if farm.menu==0: farm.open_menu(farm.ORDER_PRODUCE_MENU)
		return
	if action in [813,814]:
		if farm.menu==farm.ORDER_PRODUCE_MENU: farm.order_produce(action-813)
		return
	if action==815:
		if farm.menu==farm.MILL_MENU: farm.queue_mill(1,farm.quantity)
		return
	if action==816:
		if farm.menu==farm.MILL_MENU: farm.collect_mill_flour()
		return
	if action==817:
		if farm.menu==farm.SHIP_ADD_MENU:
			farm.TradeSystem.pack_product(farm,"flour",farm.sale_amount(farm.bag_count("flour")))
			farm.save_progress()
			farm.queue_redraw()
		return
	if action==818:
		if farm.menu==farm.SHIP_REMOVE_MENU: farm.withdraw_shipment(7,farm.quantity)
		return
	if action==819:
		if farm.menu==1: farm.open_menu(farm.SHIP_SUMMARY_MENU)
		return
	if farm.menu==farm.DAILY_CARE_MENU and action not in [-1,-4,-5]: return
	if action==808:
		if farm.menu==2: farm.buy_daily_care()
		farm.queue_redraw()
		return
	if action in [809,810]:
		if farm.menu==farm.ORDER_SUPPLIES_MENU: farm.order_medicine(3 if action==809 else 0)
		farm.queue_redraw()
		return
	if action==811:
		if farm.bird_kind()>=0: farm.treat_animal(farm.bird_kind(),farm.bird_index())
		farm.queue_redraw()
		return
	if action==farm.BUCKET_UPGRADE:
		if farm.menu==farm.SMITH_MENU and farm.profile!=farm.LEGACY: farm.upgrade_tool(5)
		farm.queue_redraw()
		return
	if action>=farm.TOOL_UPGRADE_BASE and action<farm.TOOL_UPGRADE_BASE+5:
		if farm.menu==farm.TOOLS_MENU: farm.upgrade_tool(action-farm.TOOL_UPGRADE_BASE)
		farm.queue_redraw()
		return
	if action==farm.Orchard.ACTION:
		if farm.menu==farm.BUILD_MENU and farm.profile==farm.HILLS: farm.begin_build(farm.Orchard.KIND)
		farm.queue_redraw()
		return
	if action==789:
		farm.begin_build(9)
		return
	if action>=790 and action<=793:
		farm.cellar_move((action-790)%2,action<792)
		return
	if action>=761 and action<=768:
		farm.begin_build(action-760)
		return
	if action>=780 and action<=787:
		farm.pantry_move((action-780)%4,action<784)
		return
	if action==farm.PET_CALL_NEXT:
		if farm.menu in [3,farm.PIG_PEN_MENU,farm.COW_LEDGER,farm.SHEEP_LEDGER] and farm.husbandry_tab==farm.PET_LIST_TAB: farm.call_next_animal(farm.menu)
		return
	if action>=farm.PET_CALL_BASE and action<farm.PET_CALL_BASE+256:
		if farm.menu not in [3,farm.PIG_PEN_MENU] or farm.husbandry_tab!=farm.PET_LIST_TAB: return
		var kind: int = (action-farm.PET_CALL_BASE)/64
		var index: int = (action-farm.PET_CALL_BASE)%64
		if (kind==3)!=(farm.menu==farm.PIG_PEN_MENU): return
		var record: Dictionary = farm.bird_record(kind,index)
		if not record.is_empty() and not bool(record.petted): farm.call_animal(kind,index)
		return
	if action in [241,242,243,244]:
		if not farm.LivestockPanel.is_ledger(farm,farm.menu): return
		if farm.husbandry_tab!=1 and action==242: farm.livestock_filter=0
		farm.husbandry_tab=action-241
		farm.menu_content_page=0
		farm.menu_buttons.clear()
		farm.queue_redraw()
		return
	if action==-4 or action==-5:
		farm.menu_content_page=clampi(farm.menu_content_page+(-1 if action==-4 else 1),0,maxi(0,farm.menu_content_pages-1))
		farm.queue_redraw()
		return
	if action>=190 and action<=193 and farm.menu==farm.ANIMAL_LIST_MENU:
		var index: int = farm.sale_page*4+action-190
		if index<farm.animal_records(farm.animal_group).size(): farm.open_menu(farm.animal_menu_id(farm.animal_group,index))
		return
	if action>=170 and action<170+farm.ORDER_NAMES.size() and farm.menu==farm.ORDER_CANCEL_MENU:
		farm.cancel_order(action-170,farm.quantity)
		farm.save_progress()
		farm.queue_redraw()
		return
	if action>=180 and action<=186 and farm.menu in [farm.SHIP_REMOVE_MENU,farm.SHIP_REMOVE_EGGS_MENU]:
		farm.withdraw_shipment(action-180,farm.quantity)
		farm.queue_redraw()
		return
	if action>=110 and action<=113 and farm.menu==farm.SELL_PIGS_MENU:
		farm.sell_pig(farm.sale_page*4+action-110)
		farm.queue_redraw()
		return
	if action>=80 and action<=83 and farm.menu>=farm.SELL_HENS and farm.menu<=farm.SELL_ROOSTERS:
		farm.sell_bird(farm.sale_page*4+action-80)
		farm.queue_redraw()
		return
	if action>=120 and action<=123 and farm.menu==farm.PIG_BREED_MENU:
		if farm.profile==farm.LEGACY: farm.breed_pig(farm.sale_page*4+action-120)
		farm.queue_redraw()
		return
	match action:
		-1:
			if not farm.session_active and farm.save_enabled: farm.open_menu(farm.TITLE_MENU)
			else: farm.close_menu()
		769: farm.open_menu(farm.BUILD_MENU)
		770: farm.open_menu(farm.LAND_MENU)
		771: farm.notice="Clear land with your tools instead."
		772: farm.open_menu(farm.TOOLS_MENU)
		773: farm.notice="Choose an individual tool upgrade."
		774,775,776:
			if farm.progression:
				farm.mode=farm.HOE_MODE+action-774
				farm.close_menu()
		779:
			farm.mode=2
			farm.notice="Selected: Sickle (wheat)"
			farm.close_menu()
		788:
			farm.mode=farm.HARVEST_MODE
			farm.notice="Selected: Harvest (vegetables)"
			farm.close_menu()
		777: farm.open_menu(farm.PANTRY_MENU)
		778: farm.open_menu(2)
		794:
			if farm.cellar_built: farm.open_menu(farm.CELLAR_MENU)
		795: farm.open_menu(farm.BAG_UPGRADE_MENU)
		796: farm.upgrade_bag()
		797: farm.collect_mill_feed()
		798: farm.open_menu(6)
		230: farm.continue_session()
		231:
			if farm.profile==farm.LEGACY and farm.save_enabled: farm.open_menu(farm.FARMS_MENU)
			elif farm.session_active or farm.save_available: farm.open_menu(farm.NEW_GAME_MENU)
			else: farm.start_new_session()
		232: farm.start_new_session()
		233: farm.open_menu(farm.SETTINGS_MENU)
		234: farm.open_menu(farm.TITLE_MENU)
		235:
			farm.graphics_quality=1-farm.graphics_quality
			farm.apply_settings()
			farm.save_progress()
			farm.FarmSession.remember_settings(farm)
		236:
			farm.sound_level=(farm.sound_level+25)%125
			farm.apply_settings()
			farm.save_progress()
			farm.FarmSession.remember_settings(farm)
		237: farm.request_recovery()
		238: farm.open_menu(farm.HELP_MENU)
		239:
			farm.save_progress()
			farm.notice=farm.save_status
		240: farm.close_menu()
		-2:
			farm.quantity_all=false
			farm.quantity=maxi(1,farm.quantity-1)
		-3:
			farm.quantity_all=false
			farm.quantity=mini(99,farm.quantity+1)
		-6:
			if farm.menu in [farm.SHIP_ADD_MENU,farm.SHIP_EGGS_MENU,farm.RESOURCE_CHEST_MENU]: farm.quantity_all=not farm.quantity_all
		10,11:
			var count: int = farm.TradeSystem.place_item_order(farm,"seeds" if action==10 else "feed",farm.quantity)
			farm.notice="Ordered %d. Delivery tomorrow." % count if count>0 else "Not enough gold."
		13:
			var count: int = farm.TradeSystem.place_item_order(farm,"wheat_seeds",farm.quantity)
			farm.notice="Ordered %d wheat seeds. Delivery tomorrow." % count if count>0 else "Not enough gold."
		12: farm.collect_delivery()
		20:
			var count: int = farm.TradeSystem.pack_product(farm,"carrots",farm.sale_amount(farm.bag_count("carrots")))
			farm.notice="Packed %d carrots." % count
		23:
			var count: int = farm.TradeSystem.pack_product(farm,"wheat",farm.sale_amount(farm.bag_count("wheat")))
			farm.notice="Packed %d wheat." % count
		150: farm.open_menu(4)
		151: farm.open_menu(5)
		152: farm.open_menu(farm.COOP_PRODUCTS_MENU)
		153:
			farm.open_menu(3)
			farm.husbandry_tab=farm.ledger_back_tab
		154:
			farm.animal_parent=3
			farm.open_menu(farm.ANIMAL_GROUP_MENU)
		155:
			farm.animal_parent=farm.PIG_PEN_MENU
			farm.animal_group=3
			farm.open_menu(farm.ANIMAL_LIST_MENU)
		156,157,158:
			farm.animal_group=action-156
			farm.open_menu(farm.ANIMAL_LIST_MENU)
		159: farm.open_menu(farm.animal_parent)
		160: farm.open_menu(farm.ANIMAL_LIST_MENU if farm.animal_parent==farm.PIG_PEN_MENU else farm.ANIMAL_GROUP_MENU)
		161: farm.call_animal(farm.bird_kind(),farm.bird_index())
		162: farm.open_menu(farm.PIG_WATER_MENU)
		163: farm.open_menu(farm.ANIMAL_LIST_MENU)
		164: farm.open_menu(farm.ANIMAL_GROUP_MENU)
		140: farm.open_menu(farm.ORDER_SEEDS_MENU)
		141: farm.open_menu(farm.ORDER_SUPPLIES_MENU)
		142: farm.collect_delivery()
		143: farm.open_menu(farm.ORDER_SUMMARY_MENU)
		144: farm.open_menu(farm.ORDER_CANCEL_MENU)
		145: farm.open_menu(farm.SHIP_ADD_MENU)
		146: farm.open_menu(farm.SHIP_REMOVE_MENU)
		147: farm.open_menu(farm.SHIP_REMOVE_EGGS_MENU)
		148: farm.open_menu(farm.shipment_parent if farm.menu==farm.SHIP_REMOVE_MENU else 1)
		149: farm.open_menu(farm.ORDER_SUMMARY_MENU)
		21:
			if farm.quantity_all and farm.menu==farm.SHIP_ADD_MENU: farm.pack_all_eggs()
			else: farm.open_menu(farm.SHIP_EGGS_MENU)
		98: farm.order_pig()
		804: farm.order_pig(true,false)
		805: farm.order_pig(false,true)
		806: farm.order_pig(true,true)
		807: farm.order_bird(1,true)
		99: farm.refill_pigs()
		100:
			farm.pig_watered=true
			farm.notice="Fresh water for the pigs."
		101: farm.open_menu(farm.SELL_PIGS_MENU)
		102:
			farm.open_menu(farm.PIG_PEN_MENU)
			farm.husbandry_tab=farm.ledger_back_tab
		130:
			if farm.profile==farm.LEGACY: farm.open_menu(farm.PIG_BREED_MENU)
		131: farm.upgrade_pig_pen()
		132: farm.open_menu(farm.PIG_FEED_MENU)
		133: farm.upgrade_pig_feeder()
		134: farm.feed_pig_carrots()
		135: farm.open_menu(farm.PIG_PRODUCTS_MENU)
		136:
			var count: int = mini(farm.manure_ready,farm.bag_room("manure"))
			farm.stock.locations.bag.manure+=count
			farm.manure_ready-=count
			farm.notice="Collected %d fertilizer." % count
		137:
			var count: int = mini(farm.truffles_ready,farm.bag_room("truffles"))
			farm.stock.locations.bag.truffles+=count
			farm.truffles_ready-=count
			farm.notice="Collected %d truffles." % count
			farm.menu_buttons.clear()
		138:
			var count: int = farm.TradeSystem.pack_product(farm,"truffles",farm.sale_amount(farm.bag_count("truffles")))
			farm.notice="Packed %d truffles." % count
		95: farm.mill_feed(farm.quantity)
		96,97:
			farm.selected_crop="wheat" if action==97 else "carrot"
			farm.mode=0
			farm.notice="Selected: %s seeds" % farm.selected_crop
			farm.close_menu()
		90,91,92,93:
			if farm.quantity_all and farm.menu==farm.SHIP_EGGS_MENU:
				farm.pack_all_eggs()
				return
			var quality: int = action-90
			var count: int = farm.TradeSystem.pack_product(farm,"egg_%d" % quality,farm.sale_amount(farm.egg_stock[quality]))
			farm.notice="Packed %d %s eggs." % [count,farm.EGG_NAMES[quality]]
		94: farm.open_menu(farm.SHIP_ADD_MENU)
		22:
			farm.gold+=farm.cash_due
			farm.cash_due=0
			farm.notice="Sales earnings collected."
		30:
			farm.close_menu()
			farm.next_day()
		40:
			if farm.profile!=farm.HILLS: farm.collect_eggs()
		41: farm.start_incubation()
		42: farm.open_menu(farm.SELL_MENU)
		43: farm.order_bird(2)
		44: farm.order_bird(0)
		45: farm.order_bird(1)
		46: farm.open_menu(farm.ORDER_BIRDS)
		47: farm.open_menu(farm.SELL_HENS)
		48: farm.open_menu(farm.SELL_CHICKS)
		49: farm.open_menu(farm.SELL_ROOSTERS)
		84:
			farm.open_menu(farm.SELL_MENU if farm.menu!=farm.SELL_MENU else 3)
			if farm.menu==3: farm.husbandry_tab=farm.ledger_back_tab
		85: farm.sale_page+=1
		86: farm.sale_page=maxi(0,farm.sale_page-1)
		87: farm.open_menu(0)
		50: farm.refill_feeder()
		51: farm.upgrade_feeder()
		52: farm.upgrade_coop()
		60:
			if not farm.watered:
				farm.watered=true
				farm.drunk_hens=farm.hens
				farm.drunk_chicks=farm.chick_ages.size()
				farm.drunk_roosters=farm.rooster_count
				farm.notice="Fresh water for the whole flock."
				farm.close_menu()
		70: farm.pet_animal(farm.bird_kind(),farm.bird_index())
		73: farm.open_rename()

	if action in [10,11,13,20,22,23,50,60,90,91,92,93,99,100,134,136,137,138]: farm.save_progress()
	farm.queue_redraw()

