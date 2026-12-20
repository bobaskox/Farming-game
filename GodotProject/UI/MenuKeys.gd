extends RefCounted

# Focus follows action IDs, never a row index that can change after a purchase.
const NONE:=-99999
const DIR={KEY_UP:Vector2.UP,KEY_W:Vector2.UP,KEY_DOWN:Vector2.DOWN,KEY_S:Vector2.DOWN,
	KEY_LEFT:Vector2.LEFT,KEY_A:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_D:Vector2.RIGHT}
var selected:=NONE
var using_keys:=false

func reset() -> void:
	selected=NONE
	using_keys=false

func items(f) -> Array:
	var result:Array=[]
	var shop=f.shop_panel
	var cards:bool=is_instance_valid(shop) and shop.visible and f.ShopCards.supports(f)
	for button in f.menu_buttons:
		if cards and shop.get_rect().has_point(button.rect.get_center()): continue
		result.append(button)
	if cards:
		# Include clipped cards for scrolling. Only visible enabled buttons can activate.
		for i in shop.rows.size():
			var rect:Rect2=shop.button_rect(i)
			rect.position+=shop.position
			result.append({"action":shop.rows[i].action,"rect":rect,"card":i})
	return result

func find_item(list:Array,id:int) -> int:
	for i in list.size():
		if list[i].action==id: return i
	return -1

func first(f,list:Array) -> int:
	var preferred:=NONE
	if f.menu==f.TITLE_MENU: preferred=240 if f.session_active else (230 if f.save_available else 231)
	if f.menu==f.NEW_GAME_MENU: preferred=234
	var index:=find_item(list,preferred)
	if index>=0: return index
	for i in list.size():
		if list[i].has("card"): return i
	for i in list.size():
		if list[i].action!=-1 and not list[i].get("back",false): return i
	return 0

func move_index(list:Array,current:int,dir:Vector2) -> int:
	var best:=current
	var cost:=INF
	var center:Vector2=list[current].rect.get_center()
	for i in list.size():
		var offset:Vector2=list[i].rect.get_center()-center
		var forward:=dir.dot(offset)
		var side:=absf(dir.cross(offset))
		if forward<1 or (dir.x!=0 and side>forward): continue
		var score:=forward+side*.65
		if score<cost:
			cost=score
			best=i
	return best

func focus(f,button:Dictionary) -> void:
	selected=button.action
	using_keys=true
	var shop=f.shop_panel
	if is_instance_valid(shop) and shop.visible:
		if button.has("card"):
			var top:float=button.card*shop.row_height
			var bottom:float=top+minf(shop.row_height,shop.size.y)
			shop.scroll_to(clampf(shop.offset,bottom-shop.size.y,top))
		shop.content.queue_redraw()
	f.queue_redraw()

func handle(f,event:InputEventKey) -> bool:
	var key:=event.physical_keycode
	if key==KEY_ESCAPE or key==KEY_BACKSPACE:
		if f.menu_touch_id!=-99: return true
		for button in f.menu_buttons:
			if button.get("back",false):
				f.menu_action(button.action)
				return true
		if find_item(f.menu_buttons,-1)>=0:
			f.menu_action(-1)
			return true
		if f.menu in [f.NEW_GAME_MENU,f.FARMS_MENU,f.SETTINGS_MENU,f.HELP_MENU]:
			f.open_menu(f.TITLE_MENU)
			return true
		return false
	var accept:=key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]
	if not accept and not DIR.has(key) and key not in [KEY_TAB,KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_END]: return false
	if f.menu_touch_id!=-99: return true
	if f.menu_buttons.is_empty() and f.menu!=f.TITLE_MENU: return true
	if f.menu==f.TITLE_MENU and not using_keys and key in [KEY_ENTER,KEY_KP_ENTER]: return false
	var list:=items(f)
	if list.is_empty(): return true
	var current:=find_item(list,selected)
	if key in [KEY_PAGEUP,KEY_PAGEDOWN]:
		var page:=-4 if key==KEY_PAGEUP else -5
		if find_item(list,page)>=0:
			selected=NONE
			f.menu_action(page)
			f.menu_buttons.clear()
		return true
	if accept and current>=0:
		# Revalidate the hit target after scroll, resize or inventory changes.
		for button in f.menu_buttons:
			if button.action==selected:
				f.menu_action(selected)
				f.menu_buttons.clear()
				f.queue_redraw()
				break
		return true
	if current<0:
		current=first(f,list)
	elif key==KEY_TAB:
		current=posmod(current+(-1 if event.shift_pressed else 1),list.size())
	elif DIR.has(key):
		current=move_index(list,current,DIR[key])
	if key==KEY_HOME: current=first(f,list)
	if key==KEY_END: current=list.size()-1
	focus(f,list[current])
	return true

func paint(f) -> void:
	if not using_keys or f.menu_buttons.is_empty(): return
	var list:=items(f)
	var i:=find_item(list,selected)
	if i<0:
		if selected!=NONE:
			selected=NONE
			return
		i=first(f,list)
		selected=list[i].action
	if list[i].has("card"): return
	outline(f,list[i].rect,f.menu_ui)

func outline(canvas:CanvasItem,rect:Rect2,m:float) -> void:
	canvas.draw_rect(rect.grow(-1.5*m),Color("#60381b"),false,3*m)
	canvas.draw_rect(rect.grow(-3.5*m),Color("#ffce69"),false,2*m)
