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
	var pages := 0
	for screen in [Vector2(640,320),Vector2(844,390),Vector2(390,844),Vector2(1366,768)]:
		f.screen=screen
		test.check(f.toolbar_slots()==(5 if screen.x>screen.y else 6),"Single backpack shortcut per orientation")
		for panel in menus:
			f.open_menu(panel)
			test.check(f.menu==panel,"Open panel %d" % panel)
			for tab in range(5 if f.LivestockPanel.is_ledger(f,panel) else 1):
				f.husbandry_tab=tab
				var page := 0
				while page==0 or page<f.menu_content_pages:
					f.menu_content_page=page
					f.queue_redraw()
					await test.process_frame
					await test.process_frame
					var context := "%s panel %d tab %d page %d" % [screen,panel,tab,page]
					var seen: Array[Rect2]=[]
					var close_count := 0
					for button in f.menu_buttons:
						var area: Rect2=button.rect
						if button.action==-1: close_count+=1
						test.check(Rect2(Vector2.ZERO,screen).encloses(area),context+" button outside screen "+str(area))
						for other in seen:
							test.check(not area.intersects(other),context+" overlapping controls "+str(area)+" "+str(other))
						seen.append(area)
					test.check(close_count==1,context+" single close control")
					page+=1
					pages+=1
	f.set_profile(f.HILLS)
	f.sandbox_mode=true
	f.start_new_session()
	for screen in [Vector2(640,320),Vector2(390,844),Vector2(1366,768)]:
		f.screen=screen
		for panel in [f.BUILD_MENU,f.ORDER_BIRDS,f.TOOLS_MENU,3,f.COW_LEDGER,f.SHEEP_LEDGER]:
			f.open_menu(panel)
			for tab in range(5 if f.LivestockPanel.is_ledger(f,panel) else 1):
				f.husbandry_tab=tab
				f.menu_content_page=0
				f.queue_redraw()
				await test.process_frame
				test.check(not f.menu_buttons.is_empty(),"Hills livestock controls")
				for button in f.menu_buttons:
					test.check(Rect2(Vector2.ZERO,screen).encloses(button.rect),"Hills controls in bounds")
	print("MENU_LAYOUT panels=",menus.size()," pages=",pages)
	f.queue_free()
	await test.process_frame
