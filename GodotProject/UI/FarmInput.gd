extends RefCounted
const Layout = preload("res://UI/FarmLayout.gd")
# Presentation/input adapter. All draw calls target the existing Farm CanvasItem.
# Gameplay operations remain in the Farm facade and domain systems.

static func press(farm: Node, pt: Vector2,id: int) -> void:
	if farm.menu>=0:
		for button in farm.menu_buttons:
			var rect: Rect2=button.rect
			if rect.has_point(pt):
				farm.menu_action(int(button.action))
				return
		return
	if farm.inside_home:
		if farm.home_edit:
			var rects:=Layout.home_edit_rects(farm.screen,farm.ui)
			for key in rects:
				if rects[key].has_point(pt):
					farm.home_edit_command(key)
					return
			return
		if farm.animal_room<0 and Layout.decorate_rect(farm.screen,farm.ui).has_point(pt):
			farm.begin_home_edit()
			return
		if Layout.pause_rect(farm.screen,farm.ui).has_point(pt):
			farm.open_menu(farm.TITLE_MENU)
		elif pt.distance_to(farm.use_center())<43*farm.ui:
			farm.interact_or_pet()
		elif Layout.joystick_zone(farm.screen,farm.ui).has_point(pt) and farm.finger==-99:
			farm.finger=id
			farm.joy_origin=pt
			farm.joy=Vector2.ZERO
		return
	if farm.Riding.adult(farm) and farm.Riding.rect(farm).has_point(pt):
		farm.Riding.toggle(farm)
		return
	if farm.riding and pt.distance_to(farm.use_center())<43*farm.ui:
		farm.interact_or_pet()
		return
	if Layout.landscape(farm.screen) and Layout.bag_rect(farm.screen,farm.ui).has_point(pt) and farm.work_index<0:
		farm.open_menu(6)
		return
	# Bottom tools take priority over other controls on short viewports.
	if pt.y>Layout.bottom_tool_y(farm.screen,farm.ui) and pt.x<Layout.toolbar_width(farm.screen) and farm.work_index<0:
		var b = clampi(int(pt.x/(Layout.toolbar_width(farm.screen)/farm.toolbar_slots())),0,farm.toolbar_slots()-1)
		if b==farm.BAG_SLOT: farm.open_menu(6)
		elif b==0: farm.open_menu(farm.SOW_MENU)
		elif b==2: farm.open_menu(farm.FIELD_TOOLS_MENU)
		else:
			farm.mode=b
			farm.use_finger=farm.NO_USE_FINGER
			farm.notice="Pet: approach an animal and press PET." if farm.mode==farm.PET_MODE else ("Selected: Fertilizer" if farm.mode==3 else "Selected: "+farm.names[farm.mode])
		return
	if farm.mode==farm.PET_MODE and farm.pet_call_parent>=0 and farm.work_index<0 and farm.call_next_rect().has_point(pt):
		farm.call_next_animal(farm.pet_call_parent)
		return
	if Layout.pause_rect(farm.screen,farm.ui).has_point(pt) and farm.work_index<0:
		farm.open_menu(farm.TITLE_MENU)
		return
	if farm.daily_care_unlocked and farm.work_index<0 and farm.daily_care_rect().has_point(pt):
		farm.open_menu(farm.DAILY_CARE_MENU)
		return
	if farm.camera_button_rect().has_point(pt):
		farm.cycle_camera()
		return
	if pt.distance_to(farm.use_center()) < 43*farm.ui:
		if farm.work_index<0:
			var chosen = farm.resolve_use_target()
			if chosen.x in [2,farm.CARPENTER_MENU] or not farm.Interactions.hills_action(farm,chosen.x).is_empty():
				farm.interact_or_pet()
				return
			if chosen.y>=0 and (farm.mode<3 or farm.mode>=farm.HOE_MODE):
				farm.use_finger=id
			farm.interact_or_pet()
		return
	if farm.work_index >= 0:
		return
	# Floating stick starts only in the right-hand bottom third, outside HUD buttons.
	if Layout.joystick_zone(farm.screen,farm.ui).has_point(pt) and farm.finger==-99:
		farm.use_finger=farm.NO_USE_FINGER
		farm.finger=id
		farm.joy_origin=pt
		farm.joy=Vector2.ZERO
		farm.target=farm.player
		farm.pending=-1
		farm.pending_station=-1
	# All other world taps are intentionally ignored.

static func release(farm: Node, id: int) -> void:
	if farm.use_finger==id: farm.use_finger=farm.NO_USE_FINGER
	if farm.finger == id:
		farm.finger=-99
		farm.joy=Vector2.ZERO

static func cancel_modal(farm: Node) -> void:
	farm.menu_touch_id=-99
	farm.menu_touch_has_action=false
	farm.menu_touch_moved=false
	farm.menu_scroll_drag=false

# Capture the modal gesture until release. A swipe turns pages, never buys
# an item or sends a touch through to the world below.
static func modal_begin(farm: Node, pt: Vector2,id: int) -> void:
	farm.menu_keys.reset()
	if is_instance_valid(farm.shop_panel): farm.shop_panel.content.queue_redraw()
	if farm.menu_touch_id!=-99: return
	farm.queue_redraw()
	farm.menu_touch_id=id
	farm.menu_touch_start=pt
	farm.menu_touch_index=farm.menu
	farm.menu_touch_has_action=false
	farm.menu_touch_moved=false
	farm.menu_scroll_drag=is_instance_valid(farm.shop_panel) and farm.shop_panel.visible and farm.shop_panel.get_rect().has_point(pt)
	if farm.menu_scroll_drag: farm.menu_scroll_start=farm.shop_panel.offset
	for button in farm.menu_buttons:
		var rect: Rect2=button.rect
		if rect.has_point(pt):
			farm.menu_touch_action=int(button.action)
			farm.menu_touch_has_action=true
			break

static func modal_move(farm: Node, pt: Vector2,id: int) -> void:
	if farm.menu_touch_id!=id or farm.menu<0: return
	var delta: Vector2=pt-farm.menu_touch_start
	if delta.length()>12*farm.menu_ui: farm.menu_touch_moved=true
	if farm.menu_scroll_drag and farm.menu_touch_moved:
		farm.shop_panel.scroll_to(farm.menu_scroll_start-delta.y)
		farm.menu_buttons.clear()
		farm.queue_redraw()

static func modal_end(farm: Node, pt: Vector2,id: int,canceled: bool=false) -> void:
	if farm.menu_touch_id!=id: return
	farm.queue_redraw()
	if not canceled: modal_move(farm,pt,id)
	var was_scroll: bool=farm.menu_scroll_drag
	var moved: bool=farm.menu_touch_moved
	var same: bool=farm.menu_touch_index==farm.menu and farm.menu>=0
	var motion: Vector2=pt-farm.menu_touch_start
	var chosen: int=farm.menu_touch_action
	var has_action: bool=farm.menu_touch_has_action
	cancel_modal(farm)
	if not same or canceled: return
	if was_scroll and moved: return
	if moved or motion.length()>30*farm.menu_ui:
		if absf(motion.y)>=absf(motion.x) and farm.menu_content_pages>1:
			farm.menu_action(-5 if motion.y<0 else -4)
		return
	if has_action:
		for button in farm.menu_buttons:
			var rect: Rect2=button.rect
			if int(button.action)==chosen and rect.has_point(pt):
				farm.menu_action(chosen)
				return

static func handle_input(farm: Node, event: InputEvent) -> void:
	if is_instance_valid(farm.rename_dialog) and farm.rename_dialog.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if farm.home_edit:
			var command: String={KEY_LEFT:"left",KEY_A:"left",KEY_RIGHT:"right",KEY_D:"right",KEY_UP:"up",KEY_W:"up",KEY_DOWN:"down",KEY_S:"down",KEY_R:"rotate",KEY_Q:"prev",KEY_TAB:"next",KEY_ENTER:"place",KEY_KP_ENTER:"place",KEY_ESCAPE:"cancel"}.get(event.physical_keycode,"")
			if not command.is_empty(): farm.home_edit_command(command)
			return
		if farm.menu>=0 and farm.menu_keys.handle(farm,event):
			farm.get_viewport().set_input_as_handled()
			return
		if farm.menu<0 and not farm.inside_home and event.physical_keycode==KEY_R:
			farm.Riding.toggle(farm)
			return
		if farm.riding and event.physical_keycode in [KEY_F,KEY_C,KEY_N]: return
		if farm.menu<0 and event.physical_keycode==KEY_F:
			if not farm.inside_home or farm.animal_room>=0:
				farm.collect_nearby()
				return
			farm.begin_home_edit()
			return
		match event.physical_keycode:
			KEY_ENTER,KEY_KP_ENTER:
				if farm.menu==farm.TITLE_MENU:
					if farm.session_active: farm.close_menu()
					elif farm.save_available: farm.continue_session()
					else: farm.start_new_session()
				return
			KEY_ESCAPE:
				if not farm.session_active and farm.save_enabled:
					farm.open_menu(farm.TITLE_MENU)
					return
				if farm.menu>=0: farm.close_menu()
				elif farm.work_index<0: farm.open_menu(farm.TITLE_MENU)
				return
			KEY_E,KEY_SPACE:
				if farm.menu<0: farm.interact_or_pet()
				return
			KEY_C:
				if farm.profile!=farm.LEGACY and not farm.inside_home: farm.Care.use(farm,true)
				return
			KEY_J:
				if farm.profile!=farm.LEGACY and farm.menu==farm.DAILY_CARE_MENU: farm.close_menu()
				elif farm.profile!=farm.LEGACY and farm.menu<0 and farm.work_index<0:
					if farm.daily_care_unlocked: farm.open_menu(farm.DAILY_CARE_MENU)
					else: farm.notice="Buy the Animal Journal at home for %d G." % farm.DAILY_CARE_PRICE
				return
			KEY_N:
				if farm.menu<0 and not farm.inside_home and farm.mode==farm.PET_MODE and farm.pet_call_parent>=0 and farm.work_index<0: farm.call_next_animal(farm.pet_call_parent)
				return
			KEY_I,KEY_B:
				if farm.menu<0 and farm.work_index<0: farm.open_menu(6)
				return
			KEY_V:
				if farm.menu<0: farm.cycle_camera()
				return
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
				if farm.menu<0 and farm.work_index<0 and not farm.inside_home:
					var slot = int(event.physical_keycode)-KEY_1
					if slot==0: farm.open_menu(farm.SOW_MENU)
					elif slot==2: farm.open_menu(farm.FIELD_TOOLS_MENU)
					else:
						farm.mode=slot
						if farm.mode==farm.PET_MODE: farm.notice="Pet: approach an animal and press PET."
				return
	if event is InputEventScreenTouch:
		if farm.menu>=0 or farm.menu_touch_id==event.index:
			if event.canceled: modal_end(farm,event.position,event.index,true)
			elif event.pressed: modal_begin(farm,event.position,event.index)
			else: modal_end(farm,event.position,event.index)
			return
		if event.canceled:
			farm.release(event.index)
		elif event.pressed:
			farm.press(event.position,event.index)
		else:
			farm.release(event.index)
	elif event is InputEventScreenDrag:
		if farm.menu>=0:
			modal_move(farm,event.position,event.index)
			return
		if event.index==farm.finger:
			farm.set_joy(event.position)
	elif event is InputEventMouseButton and farm.menu>=0 and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed:
			if is_instance_valid(farm.shop_panel) and farm.shop_panel.visible:
				farm.shop_panel.scroll_to(farm.shop_panel.offset+(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)*65*farm.menu_ui)
				farm.menu_buttons.clear()
				farm.queue_redraw()
			else: farm.menu_action(-4 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -5)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if farm.menu>=0 or farm.menu_touch_id==-1:
			if event.pressed: modal_begin(farm,event.position,-1)
			else: modal_end(farm,event.position,-1)
			return
		if event.pressed:
			farm.press(event.position,-1)
		else:
			farm.release(-1)
	elif event is InputEventMouseMotion:
		if farm.menu>=0: modal_move(farm,event.position,-1)
		elif farm.finger==-1: farm.set_joy(event.position)

