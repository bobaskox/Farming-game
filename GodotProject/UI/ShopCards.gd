extends Control
# Clipped, continuously scrollable cards. Only UI data; existing actions own all transactions.
const Style = preload("res://UI/CozyStyle.gd")
const CONTENT_LEFT := 68.0
const NARROW_WIDTH := 360.0
var farm: Node
var content: Node2D
var rows: Array[Dictionary]=[]
var offset: float=0.0
var scale_ui: float=1.0
var max_offset: float=0.0
var row_height: float=78.0
var row_width: float=0.0
var narrow := false
var styles: Dictionary={}

static func supports(f: Node) -> bool:
	return f.menu in [f.ORDER_SEEDS_MENU,f.ORDER_SUPPLIES_MENU,f.ORDER_PRODUCE_MENU,f.SHIP_ADD_MENU,f.SHIP_REMOVE_MENU]

static func ordering(f: Node) -> bool:
	return f.menu in [f.ORDER_SEEDS_MENU,f.ORDER_SUPPLIES_MENU,f.ORDER_PRODUCE_MENU]

static func quote(f: Node,key: String) -> Vector2i:
	var price: int=f.TradeSystem.item_buy_price(f,key)
	if f.merchant_pending or price<=0: return Vector2i(0,price)
	var count: int=mini(maxi(0,f.quantity),mini(f.gold/price,f.stock.room(f,"orders",key)))
	return Vector2i(count,price)

static func entries(f: Node) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	var list: Array=[]
	match f.menu:
		f.ORDER_SEEDS_MENU: list=f.TradeSystem.SEED_MENU
		f.ORDER_SUPPLIES_MENU: list=f.TradeSystem.SUPPLY_MENU
		f.ORDER_PRODUCE_MENU: list=[["carrots",813],["wheat",814]]
		f.SHIP_ADD_MENU: list=f.TradeSystem.SHIP_ADD_MENU
		f.SHIP_REMOVE_MENU: list=f.TradeSystem.SHIP_REMOVE_MENU
	if f.profile==f.HILLS and f.menu in [f.SHIP_ADD_MENU,f.SHIP_REMOVE_MENU]:
		list=list.duplicate()
		var base:int=f.OrchardState.SHIP_BASE if f.menu==f.SHIP_ADD_MENU else f.OrchardState.RETURN_BASE
		for k in f.OrchardState.FRUITS.size(): list.append([f.OrchardState.FRUITS[k],base+k])
	for entry in list:
		var key: String=entry[0]
		var action: int=entry[1]
		var is_egg: bool=key=="eggs"
		var item: Dictionary={} if is_egg else f.item_registry.by_key[key]
		var title: String="Eggs" if is_egg else f.tr(str(item.name))
		title=f.stock_label(title)
		var icon_key: String="egg" if is_egg else str(item.icon)
		var owned: int=f.eggs if is_egg else f.bag_count(key)
		var packed: int=f.shipping_eggs if is_egg else f.stock.amount(f,"shipment",key)
		var info: String=""
		var sub: String=""
		var button: String=""
		var cost: String=""
		var enabled: bool=false
		if ordering(f):
			var q: Vector2i=quote(f,key)
			info="In bag: %d  ·  Ordered: %d" % [owned,f.stock.amount(f,"orders",key)]
			sub="%d G / item" % q.y
			button="Order"
			cost="%d G" % (q.x*q.y)
			enabled=q.x>0
			if f.merchant_pending: cost="—"
			elif q.x==0: sub="Not enough gold" if f.gold<q.y else "Order limit reached"
			elif q.x<f.quantity: sub+="  ·  Only %d affordable" % q.x
		elif f.menu==f.SHIP_ADD_MENU:
			info="In bag: %d  ·  Packed: %d" % [owned,packed]
			button="Pack"
			if is_egg:
				sub="All grades" if f.quantity_all else "Choose egg grade"
				cost="All" if f.quantity_all else "Choose"
			else:
				var count: int=mini(f.sale_amount(owned),f.stock.room(f,"shipment",key))
				sub="%d G / item" % f.crop_sale_price(key)
				cost="%d items" % count
			enabled=owned>0 and not f.merchant_pending
			if not enabled and not f.merchant_pending: sub="None in bag"
		else:
			info="In bag: %d  ·  Packed: %d" % [owned,packed]
			button="Return"
			var count: int=mini(f.quantity,mini(packed,f.bag_room(key))) if not is_egg else packed
			cost="Choose" if is_egg else "%d items" % count
			sub="Choose egg grade" if is_egg else "Return to backpack"
			enabled=count>0 and not f.merchant_pending
			if not enabled and not f.merchant_pending: sub=("None packed" if packed==0 else "Backpack full")
		result.append({"title":title,"icon":icon_key,"info":info,"sub":sub,"button":button,"cost":cost,"enabled":enabled,"action":action})
	return result

func setup(owner_farm: Node) -> void:
	farm=owner_farm
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	z_index=5
	content=Node2D.new()
	add_child(content)
	content.draw.connect(draw_cards)
	hide()

func reset() -> void:
	offset=0.0
	max_offset=0.0
	if visible: hide()

func scroll_to(value: float) -> void:
	offset=clampf(value,0.0,max_offset)
	content.position.y=-offset
	queue_redraw()

func sync(rect: Rect2,m: float) -> void:
	var next_rows: Array[Dictionary]=entries(farm)
	var next_width: float=rect.size.x-12*m
	var changed: bool=rows!=next_rows or not is_equal_approx(scale_ui,m) or not is_equal_approx(row_width,next_width)
	rows=next_rows
	scale_ui=m
	row_width=next_width
	narrow=row_width<NARROW_WIDTH*m
	var previous_height := row_height
	row_height=(128.0 if narrow else 78.0)*m
	position=rect.position
	size=rect.size
	max_offset=maxf(0.0,float(rows.size())*row_height-size.y)
	scroll_to(offset*row_height/previous_height)
	show()
	if changed: content.queue_redraw()
	# Only the clipped, visible part of an enabled action can be pressed.
	for i in range(rows.size()):
		if not bool(rows[i].enabled): continue
		var button: Rect2=button_rect(i)
		button.position+=position+Vector2(0,-offset)
		var visible_rect: Rect2=button.intersection(rect)
		if visible_rect.size.y>=24*m:
			farm.menu_buttons.append({"rect":visible_rect,"action":int(rows[i].action)})

func button_rect(index: int) -> Rect2:
	var m: float=scale_ui
	var y := float(index)*row_height
	if narrow:
		return Rect2(Vector2(8*m,y+69*m),Vector2(row_width-16*m,51*m))
	return Rect2(Vector2(row_width-107*m,y+10*m),Vector2(98*m,51*m))

func text_width() -> float:
	var right_margin := 8.0 if narrow else 116.0
	return maxf(10.0,row_width-(CONTENT_LEFT+right_margin)*scale_ui)

func panel(canvas: CanvasItem,rect: Rect2,fill: Color,border: Color,radius: int=8) -> void:
	var key: String="%s:%s:%d" % [fill.to_html(),border.to_html(),radius]
	if not styles.has(key):
		var style:=StyleBoxFlat.new()
		style.bg_color=fill
		style.border_color=border
		style.set_border_width_all(1)
		style.set_corner_radius_all(radius)
		styles[key]=style
	canvas.draw_style_box(styles[key],rect)

func draw_cards() -> void:
	var m: float=scale_ui
	var left := CONTENT_LEFT*m
	var available := text_width()
	for i in range(rows.size()):
		var row: Dictionary=rows[i]
		var y: float=float(i)*row_height
		panel(content,Rect2(Vector2(0,y),Vector2(row_width,row_height-6*m)),Style.CARD,Style.EDGE,int(9*m))
		panel(content,Rect2(Vector2(8*m,y+10*m),Vector2(50,50)*m),Style.BACKGROUND,Style.EDGE,int(7*m))
		var symbol:String=farm.FarmMenus.icon_key(farm,row.icon)
		if farm.icon_textures.has(symbol):
			content.draw_texture_rect(farm.icon_textures[symbol],Rect2(Vector2(13*m,y+15*m),Vector2(40,40)*m),false)
		content.draw_string(farm.font,Vector2(left,y+23*m),str(row.title),HORIZONTAL_ALIGNMENT_LEFT,available,int(18*m),Style.INK)
		content.draw_string(farm.font,Vector2(left,y+43*m),str(row.info),HORIZONTAL_ALIGNMENT_LEFT,available,int(13*m),Style.INK)
		content.draw_string(farm.font,Vector2(left,y+61*m),str(row.sub),HORIZONTAL_ALIGNMENT_LEFT,available,int(12*m),Style.INK if bool(row.enabled) else Style.DANGER)
		var btn: Rect2=button_rect(i)
		var enabled: bool=bool(row.enabled)
		panel(content,btn,Style.PRIMARY if enabled else Style.MUTED,Style.PRIMARY if enabled else Style.EDGE,int(7*m))
		var ink: Color=Style.LIGHT if enabled else Style.INK
		content.draw_string(farm.font,btn.position+Vector2(0,19*m),str(row.button),HORIZONTAL_ALIGNMENT_CENTER,btn.size.x,int(14*m),ink)
		content.draw_string(farm.font,btn.position+Vector2(0,39*m),str(row.cost),HORIZONTAL_ALIGNMENT_CENTER,btn.size.x,int(16*m),ink)
		if farm.menu_keys.using_keys and farm.menu_keys.selected==row.action:
			farm.menu_keys.outline(content,btn,m)

func _draw() -> void:
	if max_offset<=0.0: return
	var m: float=scale_ui
	var track:=Rect2(Vector2(size.x-7*m,0),Vector2(5*m,size.y))
	draw_rect(track,Style.MUTED)
	var thumb_h: float=maxf(18*m,size.y*size.y/(size.y+max_offset))
	var thumb:=Rect2(Vector2(track.position.x,(size.y-thumb_h)*offset/max_offset),Vector2(track.size.x,thumb_h))
	draw_rect(thumb,Style.PRIMARY)
