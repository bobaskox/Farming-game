extends RefCounted

# Exercise the real CanvasItem draw path, including every page and ledger tab.
static func run(test) -> void:
	var f=load("res://Farm.tscn").instantiate()
	test.root.add_child(f)
	f.set_process(false)
	f.save_enabled=false
	f.daily_care_unlocked=true
	f.cow_data.append(f.new_cow(false,true))
	f.sheep_data.append(f.new_sheep(false,true))
	f.cow_level=1
	f.sheep_level=1
	f.open_menu(f.SETTINGS_MENU)
	f.notice="Welcome back!"
	f._process(2.0)
	test.check(f.visible_notice()=="Welcome back!","Greeting briefly visible")
	f._process(0.6)
	test.check(f.visible_notice().is_empty(),"Greeting expires while paused")
	f.notice="Ordered"
	f.open_menu(0)
	test.check(f.visible_notice().is_empty(),"Previous message hidden on menu change")
	f.notice="Ordered"
	test.check(f.visible_notice()=="Ordered","Repeated action renews feedback")
	test.check(f.menu_wrap("Ania\nHealthy",400,15)==["Ania","Healthy"],"Explicit line breaks")
	f.open_menu(3)
	f.menu_action(243)
	f.menu_action(152)
	f.menu_action(153)
	test.check(f.menu==3 and f.husbandry_tab==2,"Back restores the coop Products tab")
	f.open_menu(f.PIG_PEN_MENU)
	f.menu_action(f.LivestockPanel.UPGRADES_ACTION)
	f.menu_action(132)
	f.menu_action(102)
	test.check(f.menu==f.PIG_PEN_MENU and f.husbandry_tab==4,"Back restores pig upgrades")
	var menus: Array=range(7)+range(f.SELL_MENU,f.HELP_MENU+1)+range(f.BUILD_MENU,f.SHIP_SUMMARY_MENU+1)
	menus.append_array([f.FARMS_MENU,f.RESOURCE_CHEST_MENU,f.COW_LEDGER,f.SHEEP_LEDGER,f.CARPENTER_MENU])
	for kind in range(6):
		if not f.animal_records(kind).is_empty(): menus.append(f.animal_menu_id(kind,0))
	f.player=f.CARPENTER_POSITION
	if f.MILL_MENU not in menus: menus.append(f.MILL_MENU)
	var pages := 0
	for screen in [Vector2(320,568),Vector2(640,320),Vector2(844,390),Vector2(390,844),Vector2(1366,768)]:
		f.screen=screen
		test.check(f.toolbar_slots()==(5 if screen.x>screen.y else 6),"Single backpack shortcut per orientation")
		var close_anchor := Rect2()
		var back_anchor := Rect2()
		for panel in menus:
			f.open_menu(panel)
			test.check(f.menu==panel,"Open panel %d" % panel)
			for tab in range(5 if f.LivestockPanel.is_ledger(f,panel) else 1):
				f.husbandry_tab=tab
				var page := 0
				var service_found:=false
				while page==0 or page<f.menu_content_pages:
					f.menu_content_page=page
					f.queue_redraw()
					await test.process_frame
					await test.process_frame
					var context := "%s panel %d tab %d page %d" % [screen,panel,tab,page]
					var seen: Array[Rect2]=[]
					var close_count := 0
					var back_count := 0
					for button in f.menu_buttons:
						if panel==0 and button.action==f.MILL_SERVICE: service_found=true
						if panel==f.MILL_MENU and button.get("back",false) and button.action==87: service_found=true
						var area: Rect2=button.rect
						if button.action==-1:
							close_count+=1
							if not close_anchor.has_area(): close_anchor=area
							test.check(close_anchor==area,context+" fixed close position")
						if button.get("back",false):
							back_count+=1
							if not back_anchor.has_area(): back_anchor=area
							test.check(back_anchor==area,context+" fixed back position")
							test.check(area.position.x<screen.x*.5,context+" back at left")
						test.check(Rect2(Vector2.ZERO,screen).encloses(area),context+" button outside screen "+str(area))
						for other in seen:
							test.check(not area.intersects(other),context+" overlapping controls "+str(area)+" "+str(other))
						seen.append(area)
					var has_close: bool=f.session_active or panel not in [f.TITLE_MENU,f.FARMS_MENU,f.SETTINGS_MENU,f.HELP_MENU,f.NEW_GAME_MENU]
					test.check(close_count==int(has_close),context+" single close control when available")
					test.check(back_count<=1,context+" single back control")
					page+=1
					pages+=1
				if panel in [0,f.MILL_MENU]: test.check(service_found,"Milling service navigation "+str(screen)+" panel "+str(panel))
	f.set_profile(f.HILLS)
	f.sandbox_mode=true
	f.start_new_session()
	for screen in [Vector2(640,320),Vector2(390,844),Vector2(1366,768)]:
		f.screen=screen
		f.bucket_level=1
		for panel in [f.BUILD_MENU,f.ORDER_BIRDS,f.TOOLS_MENU,f.SMITH_MENU,3,f.COW_LEDGER,f.SHEEP_LEDGER]:
			f.open_menu(panel)
			for tab in range(5 if f.LivestockPanel.is_ledger(f,panel) else 1):
				f.husbandry_tab=tab
				f.menu_content_page=0
				f.queue_redraw()
				await test.process_frame
				test.check(not f.menu_buttons.is_empty(),"Hills livestock controls")
				if panel==f.SMITH_MENU: test.check(f.menu_buttons.any(func(b): return b.action==f.BUCKET_UPGRADE),"Blacksmith bucket action")
				for button in f.menu_buttons:
					test.check(Rect2(Vector2.ZERO,screen).encloses(button.rect),"Hills controls in bounds")
	await keyboard_tests(test,f)
	await navigation_tests(test,f)
	print("MENU_LAYOUT panels=",menus.size()," pages=",pages)
	f.queue_free()
	await test.process_frame

static func key(f,code:int,shift:=false,echo:=false):
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	event.shift_pressed=shift
	event.echo=echo
	f._input(event)

static func keyboard_tests(test,f):
	f.screen=Vector2(640,320)
	f.open_menu(3)
	await test.process_frame
	await test.process_frame
	key(f,KEY_HOME)
	key(f,KEY_RIGHT)
	test.check(f.menu_keys.selected==242,"Right selects Animals")
	key(f,KEY_ENTER)
	test.check(f.husbandry_tab==1,"Activate livestock tab")
	await test.process_frame
	await test.process_frame
	key(f,KEY_TAB)
	key(f,KEY_TAB,true)
	test.check(f.menu_keys.selected==242,"Reverse traversal")
	key(f,KEY_S)
	test.check(f.menu_keys.selected!=242,"WASD moves into filters")
	f.open_menu(f.NEW_GAME_MENU)
	await test.process_frame
	await test.process_frame
	key(f,KEY_HOME)
	test.check(f.menu_keys.selected==234,"Cancel is the safe restart default")
	key(f,KEY_ENTER)
	test.check(f.menu==f.TITLE_MENU,"Enter cancels restart")
	f.open_menu(f.ORDER_SEEDS_MENU)
	f.merchant_pending=false
	f.gold=500
	await test.process_frame
	await test.process_frame
	key(f,KEY_END)
	await test.process_frame
	await test.process_frame
	test.check(f.shop_panel.offset>0 and f.menu_keys.selected==f.shop_panel.rows.back().action,"Shop scrolls to last item")
	key(f,KEY_HOME)
	await test.process_frame
	await test.process_frame
	test.check(f.shop_panel.offset==0,"Home returns to first card")
	var first=f.shop_panel.rows[0].action
	var prior=f.pending_order_value()
	key(f,KEY_ENTER,false,true)
	test.check(f.pending_order_value()==prior,"Held key cannot purchase")
	key(f,KEY_SPACE)
	test.check(f.pending_order_value()>prior,"Space orders selected item")
	await test.process_frame
	await test.process_frame
	key(f,KEY_ESCAPE)
	test.check(f.menu==0,"Shop Escape goes back")
	f.gold=0
	f.open_menu(f.ORDER_SEEDS_MENU)
	await test.process_frame
	await test.process_frame
	key(f,KEY_HOME)
	prior=f.pending_order_value()
	key(f,KEY_ENTER)
	test.check(f.menu_keys.selected==first and f.pending_order_value()==prior,"Disabled order stays blocked")
	f.open_menu(6)
	await test.process_frame
	await test.process_frame
	test.check(f.menu_content_pages>1,"Bag has multiple pages")
	key(f,KEY_PAGEDOWN)
	test.check(f.menu_content_page==1,"Bag next page")
	await test.process_frame
	await test.process_frame
	key(f,KEY_PAGEUP)
	test.check(f.menu_content_page==0,"Bag previous page")

static func navigation_tests(test,f) -> void:
	f.screen=Vector2(844,390)
	f.open_menu(1)
	f.open_menu(f.SHIP_SUMMARY_MENU)
	f.menu_action(146)
	f.menu_action(147)
	await test.process_frame
	await test.process_frame
	key(f,KEY_ESCAPE)
	test.check(f.menu==f.SHIP_REMOVE_MENU,"Back from eggs restores removal")
	await test.process_frame
	await test.process_frame
	key(f,KEY_BACKSPACE)
	test.check(f.menu==f.SHIP_SUMMARY_MENU,"Back from removal restores shipment summary")
	await test.process_frame
	await test.process_frame
	key(f,KEY_ESCAPE)
	test.check(f.menu==1,"Back from summary restores shipping")
	await test.process_frame
	await test.process_frame
	key(f,KEY_BACKSPACE)
	test.check(f.menu<0,"Backspace closes a root panel")
	f.open_menu(1)
	f.menu_action(146)
	await test.process_frame
	await test.process_frame
	var back := Vector2.ZERO
	var close := Vector2.ZERO
	for button in f.menu_buttons:
		if button.get("back",false): back=button.rect.get_center()
		if button.action==-1: close=button.rect.get_center()
	test.check(back!=Vector2.ZERO and close!=Vector2.ZERO,"Shipping child exposes distinct touch controls")
	f.FarmInput.modal_begin(f,back,1)
	f.FarmInput.modal_end(f,close,1)
	test.check(f.menu==f.SHIP_REMOVE_MENU,"Dragging from Back onto Close leaves the panel open")
	f.FarmInput.modal_begin(f,back,1)
	f.FarmInput.modal_end(f,back,1)
	test.check(f.menu==1,"Touch Back restores the shipping panel")
	f.open_menu(f.FARMS_MENU)
	await test.process_frame
	await test.process_frame
	close=Vector2.ZERO
	for button in f.menu_buttons:
		if button.action==-1: close=button.rect.get_center()
	test.check(close!=Vector2.ZERO,"My Farms has Close during play")
	f.FarmInput.modal_begin(f,close,1)
	f.FarmInput.modal_end(f,close,1)
	test.check(f.menu<0 and f.menu_touch_id==-99,"Touch Close releases the farm")

	f.orchard_level=1
	var slot: Dictionary=f.Orchard.slots(1)[0]
	var plant: Dictionary=f.OrchardState.Lifecycle.perennial_state()
	plant.ordered_day=1
	plant.delivered_day=2
	f.orchard_plants[slot.id]=plant
	f.player=slot.position
	f.mode=f.AXE_MODE if slot.species in f.Orchard.TREES else f.HOE_MODE
	f.open_menu(f.OrchardState.REMOVE_MENU)
	await test.process_frame
	await test.process_frame
	key(f,KEY_ESCAPE)
	test.check(f.menu==f.OrchardState.MENU and f.orchard_plants.has(slot.id),"Back cancels removal and shows the plant")
