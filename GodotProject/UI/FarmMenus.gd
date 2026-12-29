extends RefCounted
const Style = preload("res://UI/CozyStyle.gd")
const ShopCards = preload("res://UI/ShopCards.gd")
const Livestock = preload("res://UI/LivestockPanel.gd")
const CONTENT_TOP := 56.0
const CONTROL_HEIGHT := 44.0
const QUANTITY_AREA := 50.0
const PAGER_AREA := 52.0
# Presentation/input adapter. All draw calls target the existing Farm CanvasItem.
# Gameplay operations remain in the Farm facade and domain systems.

static func load_menu_icons(farm: Node) -> void:
	for key in farm.ICON_ART:
		var image = Image.new()
		if image.load_svg_from_string(farm.ICON_ART[key]) == OK:
			farm.icon_textures[key]=ImageTexture.create_from_image(image)
	var extra_icons: Dictionary={
		"mangalitsa":'<g stroke="#633c2b" stroke-width="1.5" stroke-linejoin="round"><path fill="#dca06d" d="M5 15 2 6 13 9h6L30 6l-3 10Z"/><path fill="#efcb91" d="M6 22Q1 20 5 15Q2 9 10 9Q14 2 19 7Q28 5 27 14Q32 20 26 23Q23 30 16 27Q7 30 6 22Z"/><path fill="none" d="M10 12q-1-4 4-3t1 4m4-1q-2-4 3-3"/><ellipse cx="16" cy="22" rx="7" ry="4.7" fill="#ed9f87"/><path d="M13 21v2m6-2v2M10 15v2m12-2v2" stroke-width="2.3" stroke-linecap="round"/></g>',
		"brush":'<g transform="rotate(-35 16 16)" stroke="#623a23" stroke-width="1.6"><path d="M4 13h16v10H4z" fill="#f3d9a2"/><path d="M8 16v7m4-7v7m4-7v7"/><path d="M3 9h17l10 1v4H3Z" fill="#c67b3a"/></g>',
		"goat":'<g stroke="#553322" stroke-width="1.4"><path d="M12 12 7 2q8 3 8 10m5 0 5-10q-8 3-8 10" fill="#c69557"/><path d="m9 11-7-1q0 7 7 7m14-6 7-1q0 7-7 7M14 24l2 6 3-6" fill="#c38650"/><path d="M8 13Q16 3 24 13L20 24Q16 28 12 24Z" fill="#ffe2ae"/><path d="M10 15h3m6 0h3m-8 6h4" stroke-width="2.6"/></g>',
		"curlyling":'<path d="M7 23Q0 22 4 15Q0 7 10 8Q16 0 22 8Q32 6 28 15Q33 22 25 23Q24 31 16 27Q9 31 7 23Z" fill="#fff0bd" stroke="#996331" stroke-width="1.6"/><ellipse cx="16" cy="18" rx="8" ry="7" fill="#ecb482"/><path d="M12 16v3m8-3v3m-6 2h4M10 10q5-7 9-2t-4 2" fill="none" stroke="#653928" stroke-width="2"/>',
		"cloudy":'<path d="M6 22 C0 22 1 11 8 11 C9 2 23 3 24 12 C32 12 33 23 25 23Z" fill="#c6d0d5" stroke="#657883" stroke-width="1.5"/>',
		"rainy":'<path d="M6 19 C0 19 1 9 8 9 C9 1 23 2 24 10 C32 10 33 20 25 20Z" fill="#a5bac6" stroke="#657883" stroke-width="1.5"/><path d="M9 23l-2 5m10-5l-2 5m10-5l-2 5" stroke="#4b8aa9" stroke-width="2.5" stroke-linecap="round"/>',
		"snowy":'<path d="M16 2v28M4 9l24 14M4 23L28 9M12 5l4 4 4-4M12 27l4-4 4 4" fill="none" stroke="#729aad" stroke-width="2" stroke-linecap="round"/>'
	}
	for key in ["duck","duckling","drake"]:
		var color:String={"duck":"#fffbdd","duckling":"#ffe050","drake":"#287562"}[key]
		extra_icons[key]='<path d="M3 13Q10 18 17 14Q13 3 23 5Q29 7 25 16Q30 27 16 27Q3 27 3 13Z" fill="'+color+'" stroke="#644124" stroke-width="1.6"/><path fill="#f59826" d="M24 11h7l-4 4h-4Z"/><circle cx="22" cy="10" r="1.6"/><path d="M8 18q3 8 11 2" fill="none" stroke="#cf9348" stroke-width="2"/>'
	# Small, distinct fruit icons use the same SVG pipeline as existing items.
	extra_icons["apple"]='<path d="M16 8Q5 3 4 16Q4 29 16 28Q28 29 28 16Q27 3 16 8Z" fill="#c94e45" stroke="#7b392c" stroke-width="1.5"/><path d="M16 9l2-7m0 4q6-5 10 0q-5 5-10 0" fill="#71974c" stroke="#4b6034" stroke-width="1.5"/>'
	extra_icons["pear"]='<path d="M16 5Q10 5 10 13Q1 23 9 28Q16 32 23 28Q31 23 22 13Q22 5 16 5Z" fill="#b5c75d" stroke="#71813d" stroke-width="1.5"/><path d="M16 6l3-5" stroke="#654226" stroke-width="2"/>'
	extra_icons["cherry"]='<path d="M8 19Q8 8 19 3Q19 13 24 20" fill="none" stroke="#658342" stroke-width="2"/><circle cx="8" cy="23" r="6" fill="#c94655" stroke="#873645"/><circle cx="24" cy="23" r="6" fill="#a72e47" stroke="#873645"/>'
	extra_icons["plum"]='<ellipse cx="16" cy="18" rx="11" ry="13" fill="#7960a3" stroke="#4d3b73" stroke-width="1.5"/><path d="M16 7Q11 18 16 29M16 6l3-5" fill="none" stroke="#514064" stroke-width="1.5"/>'
	for fruit in ["raspberry","blueberry","currant"]:
		var color:String={"raspberry":"#d25278","blueberry":"#6277ba","currant":"#b83951"}[fruit]
		var art:String='<path d="M16 7l4-5" stroke="#587846" stroke-width="2"/>'
		var centers:Array=[Vector2(11,10),Vector2(21,10),Vector2(7,18),Vector2(16,18),Vector2(25,18),Vector2(12,26),Vector2(21,26)] if fruit=="raspberry" else ([Vector2(10,11),Vector2(22,16),Vector2(12,24)] if fruit=="blueberry" else [Vector2(15,9),Vector2(10,17),Vector2(22,18),Vector2(16,26)])
		for at in centers: art+='<circle cx="%s" cy="%s" r="%s" fill="%s" stroke="#633f59" stroke-width="1"/>'%[at.x,at.y,5 if fruit=="raspberry" else 6,color]
		extra_icons[fruit]=art
	for key in extra_icons:
		var image:=Image.new()
		var svg: String='<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 32 32">'+str(extra_icons[key])+'</svg>'
		if image.load_svg_from_string(svg)==OK: farm.icon_textures[key]=ImageTexture.create_from_image(image)

const HILLS_ICONS={"hen":"duck","chick":"duckling","rooster":"drake","cow":"goat","sheep":"curlyling","shears":"brush","pig":"mangalitsa"}

static func icon_key(farm:Node,key:String) -> String:
	return HILLS_ICONS.get(key,key) if farm.profile==farm.HILLS else key

static func icon_at(farm: Node, key: String,center: Vector2,size: float,muted: bool=false) -> void:
	key=icon_key(farm,key)
	if not farm.icon_textures.has(key):
		return
	var tint = Color(.78,.78,.73,.62) if muted else Color.WHITE
	farm.draw_texture_rect(farm.icon_textures[key],Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size),false,tint)

static func detail_symbol(farm:Node,index:int,line:String) -> String:
	# Dynamic rows move when a building, journal or animal is unlocked.
	if farm.bird_kind()>=0 and index==0: return menu_detail_icon(farm,index)
	if line.begins_with("Trust:"): return "heart"
	if line.begins_with("Feed in bag:"): return "feed_sack"
	if line.begins_with("Bucket "): return "water"
	if line.begins_with("Sale price:"): return "coin"
	if line.begins_with("Sick animals:") or line.begins_with("Health:"): return "medicine"
	if line.begins_with("Fertilizer:"): return "manure"
	if line.begins_with("Pregnancy:") or line.begins_with("Recovery:"): return "clock"
	if line.begins_with("Eggs:"): return "egg"
	if line.begins_with("No milk"): return "milk"
	if line.begins_with("No wool") or line.begins_with("No curly wool"): return "wool"
	if line.begins_with("Choose a specific animal"): return "call"
	if line.begins_with("Collect with F"): return "hand"
	if line.begins_with("C at the feeder"): return "carrot"
	return menu_detail_icon(farm,index)

static func menu_detail_icon(farm: Node, index: int) -> String:
	if farm.menu==farm.TITLE_MENU: return "save" if index==0 else "sun"
	if farm.menu in [farm.NEW_GAME_MENU,farm.HELP_MENU]: return "book"
	if farm.menu==farm.DAILY_CARE_MENU: return "medicine" if index==0 else "animals"
	if farm.menu==farm.ORDER_DELIVERIES_MENU: return "parcel"
	if farm.menu==farm.RESOURCE_CHEST_MENU: return "crate"
	if farm.menu==farm.BAG_UPGRADE_MENU: return "bag"
	if farm.menu==farm.CELLAR_MENU: return "cellar"
	if farm.menu==farm.CARPENTER_MENU: return "coin" if index==0 else "hammer"
	if Livestock.is_ledger(farm,farm.menu):
		if farm.husbandry_tab==Livestock.UPGRADE_TAB: return "coin" if index==0 else "hammer"
		if farm.husbandry_tab==0: return ["feeder","feed_sack","medicine"][mini(index,2)]
		if farm.husbandry_tab==2: return {3:"egg",farm.PIG_PEN_MENU:"manure",farm.COW_LEDGER:"milk",farm.SHEEP_LEDGER:"wool"}[farm.menu]
		return "animals"
	var icons: Array[String]=["book"]
	if farm.menu==farm.BUILD_MENU: icons=["coin","hammer"]
	elif farm.menu==farm.LAND_MENU: icons=["land","hoe","coin"]
	elif farm.menu==farm.TOOLS_MENU: icons=["toolkit","pickaxe","upgrade"]
	elif farm.menu==farm.FIELD_TOOLS_MENU: icons=["toolkit"]
	elif farm.menu==farm.PANTRY_MENU: icons=["pantry","crate"]
	elif farm.menu==farm.SETTINGS_MENU: icons=["graphics","sound"]
	elif farm.bird_kind()>=0:
		icons=[["hen","chick","rooster","pig","cow","sheep"][farm.bird_kind()],"sun","heart","grain","medicine","book","clock"]
	elif farm.menu in [farm.COW_LEDGER,farm.SHEEP_LEDGER]: icons=["cow" if farm.menu==farm.COW_LEDGER else "sheep","feeder","medicine","feed_sack","clock"]
	elif farm.menu==farm.PIG_FEED_MENU: icons=["feeder","grain","feed_sack"]
	elif farm.menu in [farm.PIG_PEN_MENU,farm.SELL_PIGS_MENU,farm.PIG_BREED_MENU,farm.PIG_PRODUCTS_MENU]:
		icons=["pig","grain","water","coin","clock"]
	elif farm.menu in [farm.SHIP_EGGS_MENU,farm.SHIP_REMOVE_EGGS_MENU]:
		icons=["egg"]
	elif farm.menu in [farm.MILL_MENU,farm.SOW_MENU]:
		icons=["wheat","grain","seed"]
	elif farm.menu in [farm.ORDER_SEEDS_MENU,farm.ORDER_SUPPLIES_MENU,farm.ORDER_DELIVERIES_MENU,farm.ORDER_SUMMARY_MENU,farm.ORDER_CANCEL_MENU]:
		icons=["coin","parcel","grain","clock"]
	elif farm.menu in [farm.SHIP_ADD_MENU,farm.SHIP_REMOVE_MENU]:
		icons=["crate","bag","coin"]
	elif farm.menu>=farm.SELL_MENU:
		icons=["hen","coin","clock"]
	else:
		match farm.menu:
			0: icons=["coin","clock","parcel"]
			1: icons=["coin","carrot","crate","coin"]
			2: icons=["home","sun","clock"]
			3: icons=["hen","egg","chick","sun","egg"]
			4: icons=["grain","hen","grain","coin"]
			5: icons=["water","hen","sun"]
	return icons[clampi(index,0,icons.size()-1)]

static func rounded_panel(farm: Node, rect: Rect2,fill: Color,border: Color,radius: int=10,thickness: int=1) -> void:
	var key := Vector4i(fill.to_rgba32(),border.to_rgba32(),radius,thickness)
	if not farm.menu_styles.has(key):
		var style = StyleBoxFlat.new()
		style.bg_color=fill
		style.border_color=border
		style.set_border_width_all(thickness)
		style.set_corner_radius_all(radius)
		style.anti_aliasing=true
		style.border_blend=true
		farm.menu_styles[key]=style
	farm.draw_style_box(farm.menu_styles[key],rect)

static func menu_action_icon(farm: Node, action: int) -> String:
	if action==244 and farm.profile!=farm.LEGACY: return "book" if farm.daily_care_unlocked else "call"
	if action==243 and Livestock.is_ledger(farm,farm.menu):
		if farm.menu==3: return "egg"
		if farm.menu==farm.COW_LEDGER: return "milk"
		if farm.menu==farm.SHEEP_LEDGER: return "wool"
		return "manure"
	if action==237 and farm.InventorySystem.relief_gold(farm.day)>0: return "coin"
	if Livestock.is_select(action): return Livestock.icon_for(action)
	if action==Livestock.UPGRADES_ACTION: return "upgrade"
	if action<=Livestock.FILTER_BASE and action>Livestock.FILTER_BASE-4: return ""
	if action>=farm.OrchardState.SHIP_BASE and action<farm.OrchardState.TAKE_BASE+farm.OrchardState.FRUITS.size():
		return farm.OrchardState.FRUITS[(action-farm.OrchardState.SHIP_BASE)%farm.OrchardState.FRUITS.size()]
	if action==farm.OrchardState.REMOVE_CONFIRM: return "axe"
	if action>=farm.CELLAR_STORE_BASE and action<farm.CELLAR_TAKE_BASE+farm.CELLAR_KEYS.size():
		return farm.CELLAR_ICONS[(action-farm.CELLAR_STORE_BASE)%farm.CELLAR_KEYS.size()]
	if action>=1660 and action<=1667:
		var root_crop:String="onion" if action%2==0 else "radish"
		return root_crop+"_seed" if action<1664 else root_crop
	if action>=1630 and action<=1634: return "pumpkin_seed" if action<=1632 else "pumpkin"
	if action>=1610 and action<=1621:
		var crop: String = ["cucumber","strawberry","tomato"][(action-1610)%3]
		return crop+"_seed" if action<1616 else crop
	if action>=1600 and action<=1607: return ("potato_seed" if action%2==0 else "cabbage_seed") if action<1604 else ("potato" if action%2==0 else "cabbage")
	if action==1500: return "crate"
	if action>=1540 and action<1578: return "call"
	if action in [1580,1581]: return "back"
	if action>=1510 and action<1526: return farm.RESOURCE_ICONS[(action-1510)%8]
	if action>=1530 and action<=1534: return ["hen","pig","cow","sheep","back"][action-1530]
	if action in [1420,1421,1422,1423,1437,1438] or action>=1450 and action<1468: return "sheep"
	if action==1424: return "medicine"
	if action in [1430,1431,1432,1433]: return ["feeder","trough","manure","shears"][action-1430]
	if action in [1434,1435,1436]: return "wool"
	if action in [1412,1413]: return "hammer"
	if action==1439: return "call"
	if action in [1320,1321,1322,1323]: return "cow"
	if action==1324: return "medicine"
	if action in [1330,1331,1332,1333]: return ["feeder","trough","manure","milk_pail"][action-1330]
	if action in [1334,1335,1336]: return "milk"
	if action in [1310,1311]: return "hammer"
	if action>=1350 and action<1362: return "cow"
	if action in [1337,1338]: return "cow"
	if action==1339: return "call"
	if action>=farm.CANCEL_ANIMAL_SALE_BASE and action<farm.CANCEL_ANIMAL_SALE_BASE+384: return "cancel"
	if action in [815,816,817,818]: return "flour"
	if action in [812,813]: return "carrot"
	if action==814: return "wheat"
	if action==819: return "book"
	if action==808: return "book"
	if action in [809,810,811]: return "medicine"
	if action==farm.BUCKET_UPGRADE: return "water"
	if action in [804,805,806]: return "pig"
	if action==807: return "chick"
	if action>=farm.TOOL_UPGRADE_BASE and action<farm.TOOL_UPGRADE_BASE+5: return farm.TOOL_ICONS[action-farm.TOOL_UPGRADE_BASE]
	# Utility actions have their own glyphs; resource icons match inventory.
	if action in [-1,-2,-3,-6]: return ""
	if action==farm.PET_CALL_NEXT: return "call"
	if action>=farm.PET_CALL_BASE and action<farm.PET_CALL_BASE+256: return "call"
	if action>=761 and action<=768: return ["coop","pen","wheat","home","coop","pen","feeder","feeder"][action-761]
	if action>=780 and action<=787: return ["carrot","wheat","feed_sack","carrot_seed"][(action-780)%4]
	if farm.menu==farm.ORDER_CANCEL_MENU and action>=170 and action<170+farm.ORDER_NAMES.size(): return ["carrot_seed","wheat_seed","feed_sack","hen","chick","rooster","pig","chick","pig","pig","pig","medicine","medicine","carrot","wheat","cow","cow","cow","cow","medicine","sheep","sheep","sheep","sheep","medicine","potato_seed","cabbage_seed","cucumber_seed","strawberry_seed","tomato_seed","pumpkin_seed","onion_seed","radish_seed"][action-170]
	if action in [90,91,92,93]: return ["egg","egg_good","egg_high","egg_excellent"][action-90]
	if action>=183 and action<=186: return ["egg","egg_good","egg_high","egg_excellent"][action-183]
	if action>=190 and action<=193: return ["hen","chick","rooster","pig"][clampi(farm.animal_group,0,3)]
	if action>=80 and action<=83: return "rooster" if farm.menu==farm.SELL_ROOSTERS else ("chick" if farm.menu==farm.SELL_CHICKS else "hen")
	var keys = {-4:"back",-5:"forward",-10:"heart",-11:"check",-12:"check",-13:"animals",30:"bed",43:"rooster",46:"animals",49:"rooster",50:"feeder",51:"upgrade",52:"coop",60:"trough",73:"rename",84:"back",85:"forward",86:"back",87:"back",94:"back",98:"pig",100:"trough",101:"pig",102:"back",131:"pen" if farm.pen_built else "starter_pen",132:"feeder",133:"upgrade",135:"manure",140:"seed",143:"book",144:"cancel",148:"back",149:"back",150:"feeder",151:"trough",152:"egg",153:"back",154:"animals",155:"pig",156:"hen",157:"chick",158:"rooster",159:"back",160:"back",161:"call",162:"trough",163:"animals",164:"back",230:"home",231:"home",232:"home",233:"settings",234:"back",235:"graphics",236:"sound",237:"carrot_seed",238:"book",239:"save",240:"home",241:"feeder",242:"animals",243:"crate",244:"heart",769:"hammer",770:"land",771:"land",772:"toolkit",773:"upgrade",774:"hoe",775:"axe",776:"pickaxe",777:"pantry",778:"back",779:"sickle",788:"carrot",789:"cellar",790:"carrot",791:"wheat",792:"carrot",793:"wheat",794:"cellar",795:"bag",796:"upgrade",797:"feed_sack",798:"bag"}
	return str(keys.get(action,farm.ACTION_ICONS.get(action,"book")))

static func modern_button_color(farm: Node, enabled: bool,action: int) -> Color:
	if action==-12: return Color("#416b36")
	return farm.COZY_INK if enabled else Color("#927f63")

static func draw_modern_tab(farm: Node, rect: Rect2,label: String,action: int,active: bool) -> void:
	var m = farm.menu_ui
	farm.rounded_panel(rect,Style.PRIMARY if active else Style.CARD,Style.PRIMARY if active else Style.EDGE,int(8*m),1)
	var size = mini(maxi(10,int(12*m)),maxi(9,int(rect.size.x/(float(label.length())*.62+1))))
	farm.icon_at(farm.menu_action_icon(action),rect.position+Vector2(rect.size.x*.5,10*m),18*m)
	farm.draw_string(farm.font,Vector2(rect.position.x,rect.position.y+30*m),label,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,size,Style.LIGHT if active else Style.INK)
	farm.menu_buttons.append({"rect":rect,"action":action})

static func menu_button(farm: Node, rect: Rect2,label: String,action: int,enabled: bool=true,wrapped: String="") -> void:
	var primary = enabled and (action in [30,230,232,240,farm.PET_CALL_NEXT] or (action==-6 and farm.quantity_all))
	var danger: bool=Style.destructive(action,label if wrapped.is_empty() else wrapped)
	var fill: Color=Style.fill(enabled,primary,danger)
	if enabled and farm.menu_touch_has_action and not farm.menu_touch_moved and farm.menu_touch_action==action:
		fill=fill.darkened(0.12)
	var edge: Color=Style.PRIMARY if primary else Style.EDGE
	farm.rounded_panel(Rect2(rect.position+Vector2(0,2*farm.menu_ui),rect.size),Color(0.35,.20,.10,.18),Color.TRANSPARENT,int(9*farm.menu_ui),0)
	farm.rounded_panel(rect,fill,edge,int(9*farm.menu_ui),1)
	var color: Color=Style.ink(enabled,primary,danger)
	var button_icon = farm.menu_action_icon(action)
	var inset = 9*farm.menu_ui
	if not button_icon.is_empty() and action not in [-4,-5]:
		var icon_size = minf(29*farm.menu_ui,rect.size.y-6*farm.menu_ui)
		farm.icon_at(button_icon,rect.position+Vector2(7*farm.menu_ui+icon_size*.5,rect.size.y*.5),icon_size,not enabled)
		inset=12*farm.menu_ui+icon_size
	var text_size = maxi(15,int(19*farm.menu_ui))
	if action in [-2,-3,-4,-5]:
		var center := rect.get_center()
		var radius: float=6*farm.menu_ui
		if action in [-4,-5]:
			farm.icon_at(button_icon,center,26*farm.menu_ui,not enabled)
		else:
			farm.draw_line(center-Vector2(radius,0),center+Vector2(radius,0),color,2*farm.menu_ui,true)
			if action==-3:
				farm.draw_line(center-Vector2(0,radius),center+Vector2(0,radius),color,2*farm.menu_ui,true)
	else:
		var available = rect.size.x-inset-5*farm.menu_ui
		farm.draw_string(farm.font,rect.position+Vector2(inset,rect.size.y*.5+text_size*.34),label,HORIZONTAL_ALIGNMENT_CENTER if action==-6 else HORIZONTAL_ALIGNMENT_LEFT,available,text_size,color)
	if enabled:
		farm.menu_buttons.append({"rect":rect,"action":action})

static func draw_bag_items(farm: Node, origin: Vector2,w: float,h: float) -> void:
	var keys: Array=[]
	for key in farm.item_registry.bag_keys:
		if farm.bag_count(key)>0: keys.append(key)
	var m = farm.menu_ui
	var cols = 2 if w>=438*m else 1
	var cell_w = (w-24*m-float(cols-1)*8*m)/float(cols)
	var cell_h = 57*m
	var rows_per_page = maxi(1,floori((h-(122.0+PAGER_AREA)*m)/(cell_h+5*m)))
	var cap_color = Color("#a45d49") if farm.bag_used()>=farm.bag_capacity() else Color("#52713d")
	farm.draw_string(farm.font,origin+Vector2(12*m,70*m),"%d / %d slots | %d per stack" % [farm.bag_used(),farm.bag_capacity(),farm.STACK_SIZE],HORIZONTAL_ALIGNMENT_LEFT,w-24*m,int(15*m),cap_color)
	farm.menu_button(Rect2(origin+Vector2(12*m,73*m),Vector2(w-24*m,CONTROL_HEIGHT*m)),"Backpack upgrades",795)
	var per_page = rows_per_page*cols
	farm.menu_content_pages=maxi(1,ceili(float(keys.size())/float(per_page)))
	if keys.is_empty(): farm.draw_string(farm.font,origin+Vector2(12*m,148*m),"Your backpack is empty.",HORIZONTAL_ALIGNMENT_CENTER,w-24*m,int(17*m),Style.INK)
	farm.menu_content_page=clampi(farm.menu_content_page,0,farm.menu_content_pages-1)
	var first = farm.menu_content_page*per_page
	for i in range(first,mini(keys.size(),first+per_page)):
		var item: Dictionary = farm.item_registry.by_key[keys[i]]
		var amount = farm.bag_count(keys[i])
		var display_name = farm.tr(str(item.name))
		var local = i-first
		var pos = origin+Vector2(12*m+float(local%cols)*(cell_w+8*m),122*m+floorf(float(local)/float(cols))*(cell_h+5*m))
		var rect = Rect2(pos,Vector2(cell_w,cell_h))
		farm.rounded_panel(rect,Style.CARD,Style.EDGE,int(9*m))
		var icon_size = 33*m
		farm.icon_at(item.icon,pos+Vector2(icon_size*.5+6*m,cell_h*.5),icon_size*(float(farm.EGG_SCALES[item.egg_grade])/1.45 if item.has("egg_grade") else 1.0))
		display_name=farm.stock_label(display_name)
		var label_size = maxi(13,int(16*m))
		while label_size>12 and farm.font.get_string_size(display_name,HORIZONTAL_ALIGNMENT_LEFT,-1,label_size).x>cell_w-icon_size-14*m: label_size-=1
		farm.draw_string(farm.font,pos+Vector2(icon_size+11*m,cell_h*.38),display_name,HORIZONTAL_ALIGNMENT_LEFT,cell_w-icon_size-14*m,label_size,Color("#805c3a"))
		farm.draw_string(farm.font,pos+Vector2(icon_size+11*m,cell_h*.82),"%d (%d slots)" % [amount,farm.stack_slots(amount)],HORIZONTAL_ALIGNMENT_LEFT,cell_w-icon_size-14*m,int(15*m),Color("#52713d"))
	farm.draw_menu_pagination(origin,w,h)

static func draw_menu_pagination(farm: Node, origin: Vector2,w: float,h: float) -> void:
	if farm.menu_content_pages<=1: return
	var m = farm.menu_ui
	var y: float=origin.y+h-PAGER_AREA*m
	var size: Vector2=Vector2(64,CONTROL_HEIGHT)*m
	farm.menu_button(Rect2(Vector2(origin.x+12*m,y),size),"",-4,farm.menu_content_page>0)
	farm.menu_button(Rect2(Vector2(origin.x+w-12*m-size.x,y),size),"",-5,farm.menu_content_page+1<farm.menu_content_pages)
	farm.draw_string(farm.font,Vector2(origin.x+80*m,y+28*m),"%d / %d" % [farm.menu_content_page+1,farm.menu_content_pages],HORIZONTAL_ALIGNMENT_CENTER,w-160*m,int(16*m),Style.INK)

static func care_summary(fed: bool, watered: bool, petted: bool) -> String:
	return "Fed: %s   |   Water: %s   |   Petted: %s" % ["Yes" if fed else "No","Yes" if watered else "No","Yes" if petted else "No"]

static func menu_wrap(farm: Node, value: String,width: float,size: int) -> Array[String]:
	var lines: Array[String]=[]
	if value.contains("\n"):
		for part in value.split("\n"): lines.append_array(menu_wrap(farm,part,width,size))
		return lines
	var line = ""
	for word in value.split(" "):
		var candidate = word if line.is_empty() else line+" "+word
		if not line.is_empty() and farm.font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			lines.append(line)
			line=word
		else:
			line=candidate
	if not line.is_empty(): lines.append(line)
	return lines

static func draw_frame(farm: Node,origin: Vector2,w: float,h: float,back_action: int=-1) -> void:
	var m: float=farm.menu_ui
	farm.rounded_panel(Rect2(origin+Vector2(0,4*m),Vector2(w,h)),Color(0,0,0,.24),Color.TRANSPARENT,int(16*m),0)
	farm.rounded_panel(Rect2(origin,Vector2(w,h)),Style.BACKGROUND,Style.EDGE,int(14*m),1)
	farm.rounded_panel(Rect2(origin+Vector2(5*m,5*m),Vector2(w-10*m,46*m)),Style.CARD,Style.EDGE,int(10*m),1)
	var title = "Backpack"
	if farm.menu<6:
		title=farm.STATION_NAMES[farm.menu]
	elif farm.bird_kind()==farm.SHEEP_KIND:
		title=str(farm.bird_record(farm.SHEEP_KIND,farm.bird_index()).get("name","Sheep"))
	elif farm.menu==farm.SHEEP_LEDGER: title="Sheep Barn"
	elif farm.bird_kind()==farm.COW_KIND:
		title=str(farm.bird_record(farm.COW_KIND,farm.bird_index()).get("name","Cattle"))
	elif farm.menu==farm.COW_LEDGER: title="Cowshed"
	elif farm.bird_kind()==3:
		title=str(farm.bird_record(3,farm.bird_index()).get("name","Pig"))
	elif farm.menu>=farm.SELL_MENU:
		title={farm.SMITH_MENU:"Blacksmith",farm.FARMS_MENU:"My Farms",farm.TITLE_MENU:("Full Farm Sandbox" if farm.sandbox_mode else "Greenhill Farm"),farm.SETTINGS_MENU:"Settings",farm.NEW_GAME_MENU:"New game",farm.HELP_MENU:"Controls",farm.BUILD_MENU:"Farm construction",farm.LAND_MENU:"Field expansion",farm.TOOLS_MENU:"Tools",farm.FIELD_TOOLS_MENU:"Choose tool",farm.PANTRY_MENU:"Pantry",farm.CELLAR_MENU:"Root Cellar",farm.BAG_UPGRADE_MENU:"Backpack upgrades",farm.DAILY_CARE_MENU:("Daily Check" if farm.profile==farm.LEGACY else "Animal Journal"),farm.RESOURCE_CHEST_MENU:"Resource Chest",farm.PIG_PEN_MENU:"Pig Pen",farm.SELL_PIGS_MENU:"Sell pigs",farm.PIG_BREED_MENU:"Breed pigs",farm.PIG_FEED_MENU:"Pig feed",farm.PIG_PRODUCTS_MENU:"Pig products",farm.SELL_MENU:"Sell birds",farm.SELL_HENS:"Sell hens",farm.SELL_CHICKS:"Sell chicks",farm.SELL_ROOSTERS:"Sell roosters",farm.ORDER_BIRDS:"Order animals",farm.SHIP_EGGS_MENU:"Ship eggs",farm.MILL_MENU:"Milling service",farm.SOW_MENU:"Choose seeds",farm.ORDER_PRODUCE_MENU:"Order produce",farm.SHIP_SUMMARY_MENU:"Shipment summary",farm.ORDER_SEEDS_MENU:"Order seeds",farm.ORDER_SUPPLIES_MENU:"Animal supplies",farm.ORDER_DELIVERIES_MENU:"Deliveries",farm.ORDER_SUMMARY_MENU:"Order summary",farm.ORDER_CANCEL_MENU:"Cancel orders",farm.PIG_WATER_MENU:"Pig water",farm.ANIMAL_LIST_MENU:"Animals",farm.ANIMAL_GROUP_MENU:"Choose animals",farm.COOP_PRODUCTS_MENU:"Eggs & incubation",farm.SHIP_ADD_MENU:"Add products",farm.SHIP_REMOVE_MENU:"Remove products",farm.SHIP_REMOVE_EGGS_MENU:"Return eggs"}.get(farm.menu,"Birds")
	elif farm.bird_kind()>=0:
		title=str(farm.bird_record(farm.bird_kind(),farm.bird_index()).get("name","Bird"))
	var title_icon: String=farm.MENU_ICONS[farm.menu] if farm.menu<7 else ("chick" if farm.bird_kind()==1 else ("egg" if farm.menu==farm.SHIP_EGGS_MENU else ("wheat" if farm.menu==farm.MILL_MENU else ("carrot_seed" if farm.menu==farm.SOW_MENU else "hen"))))
	if farm.bird_kind()==3 or farm.menu in [farm.PIG_PEN_MENU,farm.SELL_PIGS_MENU,farm.PIG_BREED_MENU,farm.PIG_FEED_MENU,farm.PIG_PRODUCTS_MENU]: title_icon="pig"
	if farm.menu in [farm.ORDER_SEEDS_MENU,farm.ORDER_SUPPLIES_MENU,farm.ORDER_DELIVERIES_MENU,farm.ORDER_SUMMARY_MENU,farm.ORDER_CANCEL_MENU]: title_icon="mail"
	if farm.menu in [farm.SHIP_ADD_MENU,farm.SHIP_REMOVE_MENU,farm.SHIP_REMOVE_EGGS_MENU]: title_icon="crate"
	if farm.menu==farm.PIG_WATER_MENU: title_icon="water"
	if farm.menu==farm.COOP_PRODUCTS_MENU: title_icon="egg"
	if farm.menu==farm.ANIMAL_LIST_MENU and farm.animal_group==3: title_icon="pig"
	if farm.bird_kind()==2: title_icon="rooster"
	if farm.bird_kind()==farm.COW_KIND or farm.menu==farm.COW_LEDGER: title_icon="cow"
	if farm.bird_kind()==farm.SHEEP_KIND or farm.menu==farm.SHEEP_LEDGER: title_icon="sheep"
	if farm.menu==farm.PIG_PEN_MENU:
		title_icon="pen" if farm.pen_built else "starter_pen"
		if farm.profile==farm.HILLS: title="Mangalitsa Pen"
		elif not farm.pen_built: title="Ania's temporary pen"
	var special_icons = {farm.SMITH_MENU:"hammer",farm.BUILD_MENU:"hammer",farm.LAND_MENU:"land",farm.TOOLS_MENU:"toolkit",farm.FIELD_TOOLS_MENU:"toolkit",farm.PANTRY_MENU:"pantry",farm.CELLAR_MENU:"cellar",farm.BAG_UPGRADE_MENU:"bag",farm.DAILY_CARE_MENU:"book",farm.RESOURCE_CHEST_MENU:"crate",farm.TITLE_MENU:"home",farm.SETTINGS_MENU:"settings",farm.NEW_GAME_MENU:"home",farm.HELP_MENU:"book",farm.ORDER_BIRDS:"animals",farm.SELL_HENS:"hen",farm.SELL_CHICKS:"chick",farm.SELL_ROOSTERS:"rooster",farm.SELL_MENU:"animals",farm.ANIMAL_GROUP_MENU:"animals",farm.PIG_FEED_MENU:"feeder",farm.PIG_WATER_MENU:"trough",farm.ORDER_PRODUCE_MENU:"carrot",farm.SHIP_SUMMARY_MENU:"book",farm.ORDER_SEEDS_MENU:"seed",farm.ORDER_SUPPLIES_MENU:"feed_sack",farm.ORDER_DELIVERIES_MENU:"parcel",farm.ORDER_SUMMARY_MENU:"book",farm.ORDER_CANCEL_MENU:"cancel"}
	title_icon=str(special_icons.get(farm.menu,title_icon))
	if farm.menu==farm.ORDER_BIRDS and farm.order_animal_group in [0,1,2,3]:
		title=["Order poultry","Order pigs","Order cattle","Order sheep"][farm.order_animal_group]
		if farm.profile==farm.HILLS and farm.order_animal_group==1: title="Order Mangalitsas"
		title_icon=["hen","pig","cow","sheep"][farm.order_animal_group]
	if farm.menu==farm.OrchardState.BOOK:
		title="Orchard Book"
		title_icon="book"
	if farm.menu in [farm.OrchardState.MENU,farm.OrchardState.REMOVE_MENU]:
		title="Remove plant?" if farm.menu==farm.OrchardState.REMOVE_MENU else "Orchard"
		title_icon="seed"
	if farm.menu==farm.CARPENTER_MENU:
		title="Carpenter"
		title_icon="hammer"
	if farm.bird_kind()<0 and farm.menu!=farm.FARMS_MENU: title=farm.stock_label(title)
	var back_width: float=(78.0 if w>=325*m else CONTROL_HEIGHT)*m
	var heading_width: float=w-2.0*(12*m+back_width)-30*m
	if farm.menu==farm.TITLE_MENU and farm.session_active: title="Paused"
	var full_width: float=farm.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,100).x
	var heading_size := clampi(int(heading_width/maxf(1.0,full_width)*100.0),12,int(24*m))
	var title_width: float=minf(heading_width,farm.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,heading_size).x)
	var title_x: float=(w-title_width+30*m)*.5
	farm.icon_at(title_icon,origin+Vector2(title_x-16*m,28*m),29*m)
	farm.draw_string(farm.font,origin+Vector2(title_x,28*m+heading_size*.35),title,HORIZONTAL_ALIGNMENT_LEFT,heading_width,heading_size,Style.INK)
	if back_action!=-1:
		draw_header_control(farm,Rect2(origin+Vector2(6,6)*m,Vector2(back_width,CONTROL_HEIGHT*m)),back_action)
	if farm.session_active or farm.menu not in [farm.TITLE_MENU,farm.FARMS_MENU,farm.SETTINGS_MENU,farm.HELP_MENU,farm.NEW_GAME_MENU]:
		draw_header_control(farm,Rect2(origin+Vector2(w-(6+CONTROL_HEIGHT)*m,6*m),Vector2.ONE*CONTROL_HEIGHT*m),-1)

static func draw_header_control(farm: Node, rect: Rect2, action: int) -> void:
	var m: float=farm.menu_ui
	var fill := Style.BACKGROUND
	if farm.menu_touch_has_action and not farm.menu_touch_moved and farm.menu_touch_action==action:
		fill=fill.darkened(.12)
	farm.rounded_panel(rect,fill,Style.EDGE,int(8*m))
	var center := rect.get_center()
	if action==-1:
		var d := Vector2.ONE*7*m
		farm.draw_line(center-d,center+d,Style.INK,2*m,true)
		farm.draw_line(center+Vector2(-d.x,d.y),center+Vector2(d.x,-d.y),Style.INK,2*m,true)
	else:
		var wide: bool=rect.size.x>CONTROL_HEIGHT*m
		var icon_pos := Vector2(rect.position.x+20*m,center.y) if wide else center
		farm.icon_at("back",icon_pos,24*m)
		if wide:
			farm.draw_string(farm.font,rect.position+Vector2(34,28)*m,"Back",HORIZONTAL_ALIGNMENT_LEFT,40*m,int(15*m),Style.INK)
	farm.menu_buttons.append({"rect":rect,"action":action,"back":action!=-1})


static func draw_pause_actions(farm: Node,origin: Vector2,w: float) -> float:
	var m: float=farm.menu_ui
	var start := origin+Vector2(12*m,CONTENT_TOP*m)
	var width := w-24*m
	var height := CONTROL_HEIGHT*m
	farm.menu_button(Rect2(start,Vector2(width,height)),"Resume farm",240)
	var gap := 8*m
	var second_row := start+Vector2(0,height+gap)
	var half := (width-gap)*.5
	farm.menu_button(Rect2(second_row,Vector2(half,height)),"Save now",239)
	farm.menu_button(Rect2(second_row+Vector2(half+gap,0),Vector2(half,height)),"Settings",233)
	return 2.0*(height+gap)

static func journal_lines(f:Node) -> Array[String]:
	var lines:Array[String]=[]
	if not f.daily_care_unlocked:
		lines.append("Purchase Daily Check at home first." if f.profile==f.LEGACY else "Buy the Animal Journal at home.")
		return lines
	var urgent:Array[String]=[]
	var pending:Array[String]=[]
	var done:Array[String]=[]
	var sick:=0
	if not f.pony_state.is_empty():
		var pony:String=f.PonyCare.summary(f.pony_state)+"\n"+f.PonyCare.status(f.pony_state)
		if f.PonyCare.pending(f.pony_state): pending.append(pony)
		else: done.append(pony)
	for kind in 6:
		var records:Array=f.animal_records(kind)
		var species:String=f.stock_label(["Hen","Chick","Rooster","Pig","Cattle","Sheep"][kind])
		for i in records.size():
			var animal:Dictionary=records[i]
			var trust:String=" | Trust %d/10"%animal.trust if f.profile!=f.LEGACY else ""
			var line:="%s (%s)%s\n%s"%[animal.name,species,trust,f.stock_label(f.care_line(kind,i))]
			var ill:bool=f.animal_is_sick(animal)
			if ill: sick+=1
			if ill and int(animal.get("treatment_days",0))<=0: urgent.append(line)
			elif f.fully_cared(kind,i): done.append(line)
			else: pending.append(line)
	var orchard:Array[String]=[]
	if f.profile==f.HILLS and f.orchard_level>0: orchard.assign(f.OrchardState.task_lines(f))
	var left:=urgent.size()+pending.size()+orchard.size()
	lines.append("Sick animals: %d  |  To do: %d  |  Done: %d"%[sick,left,done.size()])
	lines.append_array(urgent)
	lines.append_array(pending)
	lines.append_array(orchard)
	lines.append_array(done)
	return lines

static func draw_menu(farm: Node) -> void:
	farm.menu_buttons.clear()
	farm.draw_rect(Rect2(Vector2.ZERO,farm.screen),Color(.14,.20,.10,.44))
	farm.menu_ui=clampf(minf(farm.screen.x/420.0,farm.screen.y/520.0),.9,1.5)
	var m = farm.menu_ui
	var w = minf(farm.screen.x-16*m,620*m)
	var h = minf(farm.screen.y-16*m,620*m)
	var origin = (farm.screen-Vector2(w,h))*.5
	if ShopCards.supports(farm):
		draw_frame(farm,origin,w,h,87 if ShopCards.ordering(farm) else 148)
		draw_shop(farm,origin,w,h)
		return
	if farm.menu==6:
		draw_frame(farm,origin,w,h)
		farm.draw_bag_items(origin,w,h)
		return
	var details: Array[String]=[]
	var rows: Array[Dictionary]=[]
	var qty_needed = farm.menu in [farm.ORDER_CANCEL_MENU,farm.SHIP_REMOVE_EGGS_MENU,farm.SHIP_EGGS_MENU,farm.MILL_MENU,farm.PANTRY_MENU,farm.CELLAR_MENU,farm.RESOURCE_CHEST_MENU]
	match farm.menu:
		farm.OrchardState.BOOK:
			details=farm.OrchardState.book_lines(farm)
		farm.OrchardState.REMOVE_MENU:
			var slot:Dictionary=farm.OrchardState.selected(farm)
			if not slot.is_empty():
				details=["Remove %s #%s?"%[farm.Orchard.rules(slot.species).name,str(slot.id).get_slice(":",1)],"This destroys the plant and any fruit. No refund or materials."]
				rows=[{"text":"Confirm removal","id":farm.OrchardState.REMOVE_CONFIRM,"ok":farm.OrchardState.can_remove(farm,slot)},{"text":"Back","id":farm.OrchardState.REMOVE_BACK,"ok":true}]
		farm.OrchardState.MENU:
			var slot:Dictionary=farm.OrchardState.selected(farm)
			if slot.is_empty():
				details=["Move closer to a planting place."]
			else:
				var spec:Dictionary=farm.Orchard.rules(slot.species)
				var plant:Dictionary=farm.orchard_plants.get(slot.id,{})
				details=["%s #%s"%[spec.name,str(slot.id).get_slice(":",1)],"Matures in %d cared days | Fruits: %s"%[spec.growth_days,farm.OrchardState.season_text(spec)],"Gold: %d G"%farm.gold]
				if plant.is_empty():
					details.append("Empty | Delivered tomorrow")
					rows.append({"text":"Plant %s | %d G"%[spec.name,spec.price],"id":farm.OrchardState.BUY,"ok":farm.OrchardState.can_buy(farm,slot)})
				elif plant.delivered_day==0:
					details.append("Ordered | Arrives tomorrow")
				else:
					var season:int=farm.SeasonSystem.season(farm.day)
					var mature:bool=plant.age>=spec.growth_days
					var status:String="Dormant" if season==3 else ("Mature" if mature else "Growing")
					details.append("%s | Growth %d/%d days"%[status,plant.age,spec.growth_days])
					var thirsty:bool=farm.OrchardState.needs_water(spec,plant,season)
					details.append("Needs water" if thirsty else ("Watered today" if plant.wet else "No water needed"))
					details.append("Fertilized this year" if plant.fertilized else "Not fertilized this year")
					if mature:
						details.append("Harvests this year: %d/%d"%[plant.harvest_count,spec.max_harvests])
						var amount:int=farm.OrchardState.ready(farm,slot)
						if amount>0:
							details.append("Ready to harvest: %d"%amount)
							rows.append({"text":"Pick %d %s"%[amount,str(slot.species).capitalize()],"id":farm.OrchardState.HARVEST,"ok":farm.bag_room(slot.species)>=amount})
							if farm.bag_room(slot.species)<amount: details.append("Not enough backpack room for the whole harvest.")
						elif season in spec.fruit_seasons and plant.harvest_count<spec.max_harvests:
							details.append("Fruit growing: %d/%d days"%[plant.fruit_progress,spec.fruit_days if plant.harvest_count==0 else spec.regrowth_days])
					if thirsty: rows.append({"text":"Water with watering can","id":farm.OrchardState.WATER,"ok":true})
					if not plant.fertilized and season!=3 and plant.harvest_count==0:
						rows.append({"text":"Fertilize | %d manure"%spec.fertilizer_cost,"id":farm.OrchardState.FERTILIZE,"ok":farm.OrchardState.can_fertilize(farm,slot)})
		farm.CARPENTER_MENU:
			details=["%d G" % farm.gold,"Use Decorate at home to move purchased furniture."]
			for i in range(farm.HomeLayout.SHOP_IDS.size()):
				var id: String=farm.HomeLayout.SHOP_IDS[i]
				var definition: Dictionary=farm.HomeLayout.DEFS[id]
				var owned: bool=farm.home_layout.has(id)
				var space: bool=not farm.carpenter_quotes.get(id,{}).is_empty()
				var label: String=definition.name+ (" | Owned" if owned else (" | No room" if not space else " | %d G" % definition.price))
				rows.append({"text":label,"id":farm.CARPENTER_BUY_BASE+i,"ok":not owned and space and farm.gold>=int(definition.price)})
		farm.RESOURCE_CHEST_MENU:
			details=["Materials, fertilizer and medicine   |   Free storage"]
			for k in range(farm.RESOURCE_KEYS.size()):
				var key: String=farm.RESOURCE_KEYS[k]
				if int(farm.get(key))>0:
					rows.append({"text":"Store %s (%d)" % [farm.RESOURCE_LABELS[k],int(farm.get(key))],"id":1510+k,"ok":int(farm.get(key))>0})
				if int(farm.resource_chest[key])>0:
					rows.append({"text":"Take %s (%d)" % [farm.RESOURCE_LABELS[k],int(farm.resource_chest[key])],"id":1518+k,"ok":int(farm.resource_chest[key])>0 and farm.bag_room(key)>0})
			rows.append({"text":"Back home","id":778,"ok":true})
		farm.DAILY_CARE_MENU:
			details=journal_lines(farm)
		farm.COW_LEDGER:

			for job in farm.construction_jobs:
				if farm.construction_site(int(job.kind))==10: details.append(farm.build_status(job))
			rows=[{"text":"Add feed (%d)" % farm.cow_refill_amount(),"id":1330,"ok":farm.cow_refill_amount()>0},{"text":"Fill water trough","id":1331,"ok":not farm.cow_watered},{"text":"Collect fertilizer (%d)" % farm.cow_manure_ready,"id":1332,"ok":farm.cow_manure_ready>0 and farm.bag_room("manure")>0}]
			rows.append({"text":"Call next unpetted animal","id":1339,"ok":not farm.petting_entries(farm.COW_LEDGER,false).is_empty()})
			for i in range(farm.cow_data.size()):
				var cow: Dictionary=farm.cow_data[i]
				rows.append({"text":"%s | %s" % [cow.name,farm.care_line(farm.COW_KIND,i)],"id":1350+i,"ok":true})
			for k in [10,11]:
				var quote = farm.build_quote(k)
				if quote.x>0: rows.append({"text":"Upgrade %s | %d G | %d days" % [farm.BUILD_NAMES[k],quote.x,quote.y],"id":1300+k,"ok":farm.can_begin_build(k)})
		farm.SHEEP_LEDGER:

			for job in farm.construction_jobs:
				if farm.construction_site(int(job.kind))==12: details.append(farm.build_status(job))
			rows=[{"text":"Add feed (%d)" % farm.sheep_refill_amount(),"id":1430,"ok":farm.sheep_refill_amount()>0},{"text":"Fill water trough","id":1431,"ok":not farm.sheep_watered},{"text":"Collect fertilizer (%d)" % farm.sheep_manure_ready,"id":1432,"ok":farm.sheep_manure_ready>0 and farm.bag_room("manure")>0}]
			rows.append({"text":"Call next unpetted animal","id":1439,"ok":not farm.petting_entries(farm.SHEEP_LEDGER,false).is_empty()})
			for i in range(farm.sheep_data.size()):
				var sheep: Dictionary=farm.sheep_data[i]
				rows.append({"text":"%s | %s" % [sheep.name,farm.care_line(farm.SHEEP_KIND,i)],"id":1450+i,"ok":true})
			for k in [12,13]:
				var quote = farm.build_quote(k)
				if quote.x>0: rows.append({"text":"Upgrade %s | %d G | %d days" % [farm.BUILD_NAMES[k],quote.x,quote.y],"id":1400+k,"ok":farm.can_begin_build(k)})
		farm.FARMS_MENU:
			details=[farm.farm_error if not farm.farm_error.is_empty() else "Separate saves. Only the farm you play advances."]
			for id in [farm.HUMAN,farm.HILLS,farm.LEGACY]:
				var saved: bool=farm.occupied_slots[id]
				if id==farm.LEGACY and not saved: continue
				var verb: String="Resume" if farm.session_active and id==farm.profile else ("Play" if saved else "Start")
				var animals: String=["Original save","Ania","Ducks"][id]
				rows.append({"text":"%s  |  %s  ·  %s" % [verb,farm.FARM_NAMES[id],animals],"id":farm.SELECT_FARM+id,"ok":true})
			rows.append({"text":"Back","id":234,"ok":true})
		farm.TITLE_MENU:
			details=[farm.FARM_NAMES[farm.profile]]
			if not farm.save_blocked.is_empty(): details.append(farm.save_blocked)
			elif not farm.save_status.is_empty() and farm.save_status!=farm.visible_notice():
				details.append(farm.save_status)
			if farm.session_active: details.append(farm.SeasonSystem.label(farm.day))
			if not farm.save_blocked.is_empty(): details.append("Save preserved. Restore required content before playing.")
			if not farm.session_active:
				if farm.save_available:
					rows.append({"text":"Continue saved game","id":230,"ok":true})
				elif farm.profile!=farm.LEGACY:
					rows.append({"text":"Start "+farm.FARM_NAMES[farm.profile],"id":231,"ok":farm.save_blocked.is_empty()})
				rows.append({"text":"Settings","id":233,"ok":true})
			rows.append({"text":"My Farms","id":farm.FARMS_MENU,"ok":true})
			rows.append({"text":"Controls","id":238,"ok":true})
			if farm.profile!=farm.LEGACY and (farm.session_active or farm.save_available):
				rows.append({"text":"Restart "+farm.FARM_NAMES[farm.profile],"id":231,"ok":farm.save_blocked.is_empty()})
		farm.NEW_GAME_MENU:
			details=["Restart "+farm.FARM_NAMES[farm.profile]+"? Its progress and backups will be replaced."]
			rows=[{"text":"Start new farm","id":232,"ok":farm.save_blocked.is_empty()},{"text":"Back","id":234,"ok":true}]
		farm.SETTINGS_MENU:
			details=[]
			rows=[{"text":"Graphics   |   "+("Standard" if farm.graphics_quality==1 else "Low (lighter models, no shadows)"),"id":235,"ok":true},{"text":"Sound   |   %d%%" % farm.sound_level,"id":236,"ok":true},{"text":"Back","id":234,"ok":true}]
		farm.HELP_MENU:
			details=["Move: WASD / arrows or touch joystick","Interact or pet: E, Space or the action button","1: seeds | 2: water | 3: choose tool | 4: fertilizer | 5: pet | B/I: bag | V: camera","N: call next unpetted animal","Escape: close menu / pause","Autosave: local browser storage"]
			details.append("Menus: arrows or WASD, Tab / Shift+Tab, Enter to select, Esc to go back, PgUp / PgDn for pages.")
			rows=[{"text":"Back","id":234,"ok":true}]
		0:
			details=["%d G   |   Orders: %d G" % [farm.gold,farm.pending_order_value()]]
			if not farm.merchant_pending: details.append("Delivery tomorrow")
			rows=[{"text":"Seeds","id":140,"ok":true},{"text":"Produce","id":812,"ok":true},{"text":"Animal supplies","id":141,"ok":true},{"text":"Animals","id":46,"ok":true},{"text":"Collect Delivery (%d)" % farm.delivery_item_count(),"id":142,"ok":farm.delivery_item_count()>0},{"text":"Order summary","id":143,"ok":true}]
			if farm.mill_built: rows.append({"text":"Milling service","id":farm.MILL_SERVICE,"ok":true})
			if farm.recovery_available(): rows.append({"text":farm.InventorySystem.relief_label(farm.day),"id":237,"ok":true})
		farm.ORDER_DELIVERIES_MENU:
			for key in farm.TradeSystem.delivery_keys(farm):
				var amount: int=farm.stock.amount(farm,"deliveries",key)
				if amount>0: details.append("%s   × %d" % [farm.item_registry.by_key[key].name,amount])
			if details.is_empty(): details.append("No deliveries waiting.")
			rows=[{"text":"Collect delivery","id":12,"ok":farm.delivery_item_count()>0},{"text":"Back","id":87,"ok":true}]
		farm.ORDER_SUMMARY_MENU:
			var counts = farm.pending_order_counts()
			details=["Today's orders | %d gold" % farm.pending_order_value()]
			for k in range(counts.size()):
				if counts[k]>0: details.append("%s: %d | %d gold" % [farm.ORDER_NAMES[k],counts[k],farm.order_paid_value(k,counts[k])])
			rows=[{"text":"Cancel pending items","id":144,"ok":farm.pending_order_value()>0},{"text":"Back","id":87,"ok":true}]
		farm.ORDER_CANCEL_MENU:
			var counts = farm.pending_order_counts()
			details=["Select an item for a refund."]
			for k in range(counts.size()):
				if counts[k]>0: rows.append({"text":"%s (%d) - %d G paid" % [farm.ORDER_NAMES[k],counts[k],farm.order_paid_value(k,counts[k])],"id":170+k,"ok":not farm.merchant_pending})
			if rows.is_empty():
				details=["No pending orders."]
				qty_needed=false
			rows.append({"text":"Back to summary","id":149,"ok":true})
		1:
			details=["%d G   |   Pending shipment: %d G" % [farm.gold,farm.shipment_value()+farm.animal_sale_value()]]
			rows=[{"text":"Add products","id":145,"ok":not farm.merchant_pending},{"text":"Shipment summary","id":819,"ok":true},{"text":"Remove products","id":146,"ok":farm.shipment_value()>0 and not farm.merchant_pending},{"text":"Collect earnings (%d G)" % farm.cash_due,"id":22,"ok":farm.cash_due>0}]
		farm.SHIP_SUMMARY_MENU:
			details=["Shipment total: %d G" % (farm.shipment_value()+farm.animal_sale_value()),"Prices: "+("Previous fixed prices" if farm.merchant_pending and farm.legacy_shipment_quote else farm.SeasonSystem.season_name(farm.day-1 if farm.merchant_pending else farm.day))]
			for key in farm.TradeSystem.shipment_summary_keys(farm):
				var count: int = farm.stock.amount(farm,"shipment",key)
				var item: Dictionary = farm.item_registry.by_key[key]
				if count==0: continue
				var label: String = farm.EGG_NAMES[int(item.egg_grade)]+" eggs" if item.has("egg_grade") else farm.tr(item.name)
				details.append("%s: %d | %d G" % [label,count,farm.TradeSystem.shipment_line(farm,key,count,farm.TradeSystem.quote_season(farm))])
			rows=[{"text":"Remove products","id":146,"ok":farm.shipment_value()>0 and not farm.merchant_pending}]
			for kind in range(6):
				var records = farm.animal_records(kind)
				for index in range(records.size()):
					var record: Dictionary=records[index]
					if bool(record.get("for_sale",false)):
						rows.append({"text":"Cancel sale: %s | %d G" % [record.name,record.sale_price],"id":farm.CANCEL_ANIMAL_SALE_BASE+kind*64+index,"ok":not farm.merchant_pending})
			rows.append({"text":"Back","id":148,"ok":true})
		farm.SHIP_REMOVE_EGGS_MENU:
			details=["Choose egg grade to return."]
			for k in range(4): rows.append({"text":"%s (%d)" % [farm.EGG_NAMES[k],farm.egg_shipping[k]],"id":183+k,"ok":farm.egg_shipping[k]>0})
			rows.append({"text":"Back","id":146,"ok":true})
		farm.PIG_PEN_MENU:

			rows=[{"text":"Feed trough","id":132,"ok":true},{"text":"Water trough","id":162,"ok":true},{"text":"Breed pigs","id":130,"ok":true},{"text":"Sell pigs","id":101,"ok":not farm.pig_data.is_empty()},{"text":"Collect fertilizer / truffles","id":135,"ok":true},{"text":"Animals","id":155,"ok":true}]
			if farm.profile!=farm.LEGACY: rows.remove_at(2)
			if not farm.pen_built: rows.append({"text":"Build pig enclosure - %d G / %d days" % [farm.build_quote(2).x,farm.build_quote(2).y],"id":131,"ok":farm.can_begin_build(2)})
			elif farm.pig_pen_level<4: rows.append({"text":"Expand pen - %d gold" % farm.PIG_PEN_PRICES[farm.pig_pen_level-1],"id":131,"ok":farm.can_begin_build(6)})
		farm.PIG_WATER_MENU:
			details=["Water: %s" % ("Fresh" if farm.pig_watered else ("Stale" if farm.water_times[3]==-1.0 else "Empty"))]
			rows=[{"text":"Fill water trough","id":100,"ok":not farm.pig_watered},{"text":"Back","id":102,"ok":true}]
		farm.ANIMAL_GROUP_MENU:
			details=[]
			rows=[{"text":"Hens (%d)" % farm.hens,"id":156,"ok":farm.hens>0},{"text":"Chicks (%d)" % farm.chick_data.size(),"id":157,"ok":not farm.chick_data.is_empty()},{"text":"Roosters (%d)" % farm.rooster_count,"id":158,"ok":farm.rooster_count>0},{"text":"Back","id":159,"ok":true}]
		farm.ANIMAL_LIST_MENU:
			var records = farm.animal_records(farm.animal_group)
			details=["Page %d/%d" % [farm.sale_page+1,maxi(1,ceili(float(records.size())/4.0))]]
			for k in range(farm.sale_page*4,mini(records.size(),farm.sale_page*4+4)):
				rows.append({"text":"%s%s%s" % [records[k].name,(" | Trust %d" % records[k].trust if farm.has_care_records() else ""),(" | For sale" if bool(records[k].get("for_sale",false)) else "")+(" | "+farm.health_status(records[k]) if farm.animal_is_sick(records[k]) else "")+(" | %d cared days left" % (farm.LivestockRules.POULTRY.growth-farm.chick_ages[k]) if farm.animal_group==1 else "")],"id":190+k%4,"ok":true})
			if farm.sale_page>0: rows.append({"text":"Previous","id":86,"ok":true})
			if (farm.sale_page+1)*4<records.size(): rows.append({"text":"Next","id":85,"ok":true})
			rows.append({"text":"Back","id":159 if farm.animal_group==3 else 164,"ok":true})
		farm.PIG_FEED_MENU:
			details=["Feeder level %d | Stored %d/%d" % [farm.pig_feeder_level,farm.pig_feed_reserve,farm.pig_feeder_capacity()],"Bag: %d feed | %d carrots" % [farm.stock.locations.bag.feed,farm.stock.locations.bag.carrots],"1 carrot = 2 feed portions","Piglet: 1 portion | Adult: 2 | Pregnant sow: 4."]
			rows=[{"text":"Add %d feed" % farm.pig_refill_amount(),"id":99,"ok":farm.pig_refill_amount()>0},{"text":"Add %d carrots" % farm.pig_carrot_amount(),"id":134,"ok":farm.pig_carrot_amount()>0}]
			if farm.pen_built and farm.pig_feeder_level<3: rows.append({"text":"Upgrade feeder - %d gold" % farm.PIG_FEED_PRICES[farm.pig_feeder_level-1],"id":133,"ok":farm.can_begin_build(8)})
			rows.append({"text":"Back","id":102,"ok":true})
		farm.PIG_PRODUCTS_MENU:
			details=["Fertilizer: %d ready | %d in bag" % [farm.manure_ready,farm.stock.locations.bag.manure],"Truffles: %d ready | %d in bag" % [farm.truffles_ready,farm.stock.locations.bag.truffles],"Cared adults produce fertilizer.","Trusted adults may find truffles."]
			rows=[{"text":"Collect fertilizer","id":136,"ok":farm.manure_ready>0},{"text":"Collect truffles","id":137,"ok":farm.truffles_ready>0 and farm.bag_room("truffles")>0},{"text":"Back","id":102,"ok":true}]
		farm.SELL_PIGS_MENU,farm.PIG_BREED_MENU:
			var breeding = farm.menu==farm.PIG_BREED_MENU
			details=["Adult boar: %s | Free places: %d" % ["Yes" if farm.has_boar() else "No",farm.pig_capacity()-farm.pig_reserved_places()] if breeding else "Choose an individual pig to sell.","Page %d/%d" % [farm.sale_page+1,maxi(1,ceili(float(farm.pig_data.size())/4.0))]]
			for i in range(farm.sale_page*4,mini(farm.pig_data.size(),farm.sale_page*4+4)):
				var pig: Dictionary=farm.pig_data[i]
				var locked = bool(pig.protected) or int(pig.pregnancy)>0
				if breeding:
					var state = farm.LivestockRules.breeding_blockers("pig",farm.pig_data,i,farm.pig_watered,farm.pig_capacity()-farm.pig_reserved_places(),2)
					rows.append({"text":"%s | %s" % [pig.name,state],"id":120+i%4,"ok":farm.sow_ready(i)})
				else:
					rows.append({"text":"Cancel sale: %s" % pig.name if bool(pig.get("for_sale",false)) else ("%s - Not for sale" % pig.name if locked else "%s - %d gold" % [pig.name,farm.pig_sale_price(i)]),"id":110+i%4,"ok":not locked})
			if farm.sale_page>0: rows.append({"text":"Previous","id":86,"ok":true})
			if (farm.sale_page+1)*4<farm.pig_data.size(): rows.append({"text":"Next","id":85,"ok":true})
			rows.append({"text":"Back","id":102,"ok":true})
		farm.BUILD_MENU:
			details=["Gold: %d | Crews: %d/%d" % [farm.gold,farm.construction_jobs.size(),farm.MAX_BUILDS],"Work begins tomorrow. Existing buildings remain usable."]
			for job in farm.construction_jobs: details.append("%s | %s" % [farm.BUILD_NAMES[int(job.kind)],farm.build_status(job)])
			for k in farm.Buildings.OPERATIONS:
				var quote = farm.build_quote(k)
				if quote.x>0:
					var name: String=farm.BUILD_NAMES[k]
					if k==4: name="Home Lv %d | %d rooms" % [farm.house_level+1,3+2*farm.house_level]
					if k==farm.Orchard.KIND: name="Orchard Lv %d | %d places"%[farm.orchard_level+1,farm.Orchard.slots(farm.orchard_level+1).size()]
					rows.append({"text":"%s | %d G | %d days" % [name,quote.x,quote.y],"id":farm.Buildings.OPERATIONS[k].action,"ok":farm.can_begin_build(k)})
			rows.append({"text":"Back home","id":778,"ok":true})
		farm.LAND_MENU:
			details=["All %d beds belong to your farm." % farm.plots.size(),"Clear weeds, branches and stones with the right tools.","Stronger obstacles require higher tool tiers."]
			rows.append({"text":"Back home","id":778,"ok":true})
		farm.FIELD_TOOLS_MENU:
			rows=[{"text":"Sickle","id":779,"ok":true},{"text":"Harvest","id":788,"ok":true}]
			if farm.progression:
				rows.append({"text":"Hoe","id":774,"ok":true})
				rows.append({"text":"Axe","id":775,"ok":true})
				rows.append({"text":"Pickaxe","id":776,"ok":true})
		farm.SMITH_MENU:
			var size:int=farm.Care.capacity(farm)
			details=["Water bucket | %d units | %d G"%[size,farm.gold],"One unit per animal, two on hot days. Refill at the well or pond." if farm.profile==farm.HILLS else "One unit per animal, two on hot days. Refill at the well."]
			if farm.bucket_level<3:
				var cost:int=farm.TOOL_PRICES[5][farm.bucket_level-1]
				var next_size:int=size+farm.Care.UNITS_PER_LEVEL
				if farm.profile==farm.HILLS:
					var water:int=farm.Care.daily_demand(farm)
					details.append("Daily bucket fills: %d → %d"%[ceili(float(water)/size),ceili(float(water)/next_size)])
				rows.append({"text":"Upgrade to %d units | %d G"%[next_size,cost],"id":farm.BUCKET_UPGRADE,"ok":farm.gold>=cost})
			else: details.append("Your bucket is fully upgraded.")
			rows.append({"text":"Back home","id":778,"ok":true})
		farm.TOOLS_MENU:
			details=["%d G   |   Upgrades apply immediately" % farm.gold,"Hoe, watering can and sickle cover more beds. Axe and pickaxe clear tougher debris."]
			for k in range(5):
				var tier = int(farm.get(farm.TOOL_KEYS[k]))
				var title_text = "%s | Lv %d/3" % [farm.TOOL_NAMES[k],tier]
				if tier<3:
					var price: int=farm.TOOL_PRICES[k][tier-1]
					rows.append({"text":title_text+" | Upgrade %d G" % price,"id":farm.TOOL_UPGRADE_BASE+k,"ok":farm.gold>=price})
				else: rows.append({"text":title_text+" | MAX","id":farm.TOOL_UPGRADE_BASE+k,"ok":false})
			rows.append({"text":"Milk Pail | Owned" if farm.milk_pail else "Buy Milk Pail | 150 G","id":1333,"ok":not farm.milk_pail and farm.gold>=150})
			rows.append({"text":"Shears | Owned" if farm.shears else "Buy Shears | %d G"%farm.fleece_tool_price,"id":1433,"ok":not farm.shears and farm.gold>=farm.fleece_tool_price})
			if farm.profile==farm.HILLS:
				rows.append({"text":"Saddle | Owned" if farm.saddle else "Buy Saddle | %d G"%farm.Riding.PRICE,"id":farm.Riding.BUY,"ok":not farm.saddle and farm.gold>=farm.Riding.PRICE})
			rows.append({"text":"Back home","id":778,"ok":true})
		farm.CELLAR_MENU:
			details=["Stored %d / %d items | Backpack: %d / %d slots" % [farm.cellar_total(),farm.CELLAR_CAP,farm.bag_used(),farm.bag_capacity()],"Stored produce is protected from sales and animal feeding. No spoilage."]
			for k in range(farm.CELLAR_KEYS.size()):
				var key: String=farm.CELLAR_KEYS[k]
				if int(farm.get(key))>0:
					rows.append({"text":"Store %s (%d in bag)" % [key,int(farm.get(key))],"id":farm.CELLAR_STORE_BASE+k,"ok":int(farm.get(key))>0 and farm.cellar_total()<farm.CELLAR_CAP})
				if int(farm.get("cellar_"+key))>0:
					rows.append({"text":"Take %s (%d stored) | %d G each" % [key,int(farm.get("cellar_"+key)),farm.crop_sale_price(key)],"id":farm.CELLAR_TAKE_BASE+k,"ok":int(farm.get("cellar_"+key))>0 and farm.bag_room(key)>0})
			if farm.profile==farm.HILLS:
				for k in farm.OrchardState.FRUITS.size():
					var key:String=farm.OrchardState.FRUITS[k]
					var owned:int=farm.bag_count(key)
					var stored:int=farm.stock.amount(farm,"cellar",key)
					if owned>0: rows.append({"text":"Store %s (%d in bag)"%[key,owned],"id":farm.OrchardState.STORE_BASE+k,"ok":farm.cellar_total()<farm.CELLAR_CAP})
					if stored>0: rows.append({"text":"Take %s (%d stored) | %d G each"%[key,stored,farm.crop_sale_price(key)],"id":farm.OrchardState.TAKE_BASE+k,"ok":farm.bag_room(key)>0})
			rows.append({"text":"Back home","id":778,"ok":true})
		farm.BAG_UPGRADE_MENU:
			details=["Backpack: %d / %d slots" % [farm.bag_used(),farm.bag_capacity()],"%d items per stack. Tools do not use slots." % farm.STACK_SIZE]
			if farm.bag_level<4: rows.append({"text":"Upgrade to %d slots | %d G" % [farm.BAG_CAPS[farm.bag_level],farm.BAG_PRICES[farm.bag_level-1]],"id":796,"ok":farm.gold>=farm.BAG_PRICES[farm.bag_level-1]})
			rows.append({"text":"Back to backpack","id":798,"ok":true})
		farm.PANTRY_MENU:
			details=["Stored %d / %d items" % [farm.pantry_total(),farm.PANTRY_CAPS[farm.house_level-1]]]
			for k in range(4):
				var key: String=["carrots","wheat","feed","seeds"][k]
				if int(farm.get(key))>0:
					rows.append({"text":"Store %s (%d)" % [key,int(farm.get(key))],"id":780+k,"ok":int(farm.get(key))>0 and farm.pantry_total()<farm.PANTRY_CAPS[farm.house_level-1]})
				if int(farm.get("pantry_"+key))>0:
					rows.append({"text":"Take %s (%d)" % [key,int(farm.get("pantry_"+key))],"id":784+k,"ok":int(farm.get("pantry_"+key))>0 and farm.bag_room(key)>0})
			rows.append({"text":"Back home","id":778,"ok":true})
		farm.MILL_MENU:
			details=["Wheat in bag: %d" % farm.stock.locations.bag.wheat,"1 wheat = 2 feed or 1 flour"]
			if farm.mill_pending>0: details.append("Grinding %s: %d wheat | %d s" % [farm.Production.output_name(farm.mill_kind),farm.mill_pending,ceili(farm.mill_seconds)])
			for job in farm.mill_queue: details.append("Queued: %s | %d wheat" % [farm.Production.output_name(int(job.kind)),int(job.count)])
			rows=[{"text":"Grind %d wheat into %d feed" % [mini(farm.stock.locations.bag.wheat,farm.quantity),mini(farm.stock.locations.bag.wheat,farm.quantity)*farm.FEED_PER_WHEAT],"id":95,"ok":farm.stock.locations.bag.wheat>0 and farm.mill_built and farm.mill_queue.size()<farm.MILL_QUEUE_LIMIT},{"text":"Grind %d wheat into %d flour" % [mini(farm.stock.locations.bag.wheat,farm.quantity),mini(farm.stock.locations.bag.wheat,farm.quantity)],"id":815,"ok":farm.stock.locations.bag.wheat>0 and farm.mill_built and farm.mill_queue.size()<farm.MILL_QUEUE_LIMIT}]
			if farm.stock.locations.mill.feed>0: rows.append({"text":"Collect feed (%d waiting)" % farm.stock.locations.mill.feed,"id":797,"ok":farm.bag_room("feed")>0})
			if farm.stock.locations.mill.flour>0: rows.append({"text":"Collect flour (%d waiting)" % farm.stock.locations.mill.flour,"id":816,"ok":farm.bag_room("flour")>0})
			rows.append({"text":"Back","id":87,"ok":true})
		farm.SOW_MENU:
			details=[farm.SeasonSystem.label(farm.day)+" | "+farm.WeatherSystem.weather_name(farm.weather),"Seasons: Sp = Spring, Su = Summer, Au = Autumn.","Choose what to plant on empty beds.","Carrots: 6 watered days, yield 3 (5 fertilized)","Wheat: 8 days, yield 8, no water or fertilizer","Potatoes: 10 watered days, yield 4 (6 fertilized)","Cabbages: 12 watered days, yield 1 (2 fertilized)","Cucumber: 10 days + 3 regrowth, 5 harvests, yield 4 (6 fertilized)","Strawberry: 12 days + 4 regrowth, 4 harvests, yield 4 (6 fertilized)","Tomato: 9 days + 3 regrowth, 4 harvests, yield 3 (5 fertilized)","Pumpkin: 14 watered days, 2 adjacent prepared plots, yield 1 (2 fertilized)"]
			rows=[{"text":"Carrot seeds (%d) | Sp/Su/Au" % farm.stock.locations.bag.seeds,"id":96,"ok":true},{"text":"Wheat seeds (%d) | Sp/Su" % farm.stock.locations.bag.wheat_seeds,"id":97,"ok":true},{"text":"Potato seeds (%d) | Sp/Su/Au" % farm.stock.locations.bag.potato_seeds,"id":1600,"ok":true},{"text":"Cabbage seeds (%d) | Sp/Au" % farm.stock.locations.bag.cabbage_seeds,"id":1601,"ok":true},{"text":"Cucumber seeds (%d) | Su" % farm.stock.locations.bag.cucumber_seeds,"id":1610,"ok":true},{"text":"Strawberry seeds (%d) | Sp/Su" % farm.stock.locations.bag.strawberry_seeds,"id":1611,"ok":true},{"text":"Tomato seeds (%d) | Su" % farm.stock.locations.bag.tomato_seeds,"id":1612,"ok":true},{"text":"Pumpkin (%d) | H | Su/Au" % farm.stock.locations.bag.pumpkin_seeds,"id":1630,"ok":true},{"text":"Pumpkin (%d) | V | Su/Au" % farm.stock.locations.bag.pumpkin_seeds,"id":1631,"ok":true}]
			rows.append({"text":"Onion seeds (%d) | Sp/Su" % farm.stock.locations.bag.onion_seeds,"id":1660,"ok":true})
			var radishes:int=farm.stock.locations.bag.radish_seeds
			var radish_row:Dictionary={"text":"Radish seeds (%d) | Sp/Au | 4 days"%radishes,"id":1661,"ok":true}
			if farm.profile==farm.HILLS and radishes>0 and farm.CropCatalog.in_season("radish",farm.SeasonSystem.season(farm.day)):
				rows.push_front(radish_row)
			else: rows.append(radish_row)
		farm.SHIP_EGGS_MENU:
			details=["Packed eggs value: %d gold" % farm.egg_value(farm.egg_shipping)]
			for i in range(4):
				rows.append({"text":"%s: %d | %d gold each" % [farm.EGG_NAMES[i],farm.egg_stock[i],farm.crop_sale_price("egg_%d" % i)],"id":90+i,"ok":farm.egg_stock[i]>0})
			rows.append({"text":"Back to shipping","id":94,"ok":true})
		2:
			details=["%s   |   %d rooms" % [farm.HOUSE_NAMES[farm.house_level-1],farm.HomeLayout.room_names(farm.house_level).size()],farm.SeasonSystem.label(farm.day)+"   |   "+farm.WeatherSystem.weather_name(farm.weather)]
			if farm.merchant_pending: details.append("Wait for the merchant before sleeping.")
			rows=[{"text":"Leave home" if farm.inside_home else "Enter home","id":1700,"ok":true},{"text":"Sleep until tomorrow","id":30,"ok":not farm.merchant_pending},{"text":"Build & expand","id":769,"ok":true}]
			if not farm.daily_care_unlocked: rows.append({"text":("Unlock Daily Check | %d G" if farm.profile==farm.LEGACY else "Animal Journal | %d G") % farm.DAILY_CARE_PRICE,"id":808,"ok":farm.gold>=farm.DAILY_CARE_PRICE})
			if farm.profile!=farm.LEGACY: rows.append({"text":"Blacksmith | Water bucket","id":farm.SMITH_MENU,"ok":true})
			rows.append({"text":"Tools & upgrades","id":772,"ok":true})
			rows.append({"text":"Resource Chest","id":1500,"ok":true})
			if farm.house_level>=2: rows.append({"text":"Pantry","id":777,"ok":true})
			if farm.cellar_built: rows.append({"text":"Root Cellar","id":794,"ok":true})
		3:

			rows=[{"text":"Feed trough","id":150,"ok":true},{"text":"Water trough","id":151,"ok":true},{"text":"Eggs & incubation","id":152,"ok":true},{"text":"Animals","id":154,"ok":true},{"text":"Sell birds","id":42,"ok":farm.flock_size()>0}]
			if farm.coop_level<4: rows.append({"text":"Expand coop - %d gold" % farm.COOP_PRICES[farm.coop_level-1],"id":52,"ok":farm.can_begin_build(5)})
		farm.COOP_PRODUCTS_MENU:
			details=["Eggs: %d/%d | Fertile: %d" % [farm.nest_eggs,farm.nest_storage_capacity(),farm.fertile_eggs],"Incubation slots: %d/%d" % [farm.incubating.size(),farm.incubation_capacity()]]
			if farm.nest_eggs>=farm.nest_storage_capacity(): details.append("Nest storage full. Collect eggs to resume laying.")
			rows=[{"text":"Incubate fertile egg (3 days)","id":41,"ok":farm.incubatable_egg_index()>=0},{"text":"Collect eggs (as many as fit)","id":40,"ok":farm.nest_eggs>0},{"text":"Back","id":153,"ok":true}]
			if farm.profile==farm.HILLS:
				rows.remove_at(1)
				details.append("Pick up white eggs inside the duck house.")
		4:
			details=["Level %d | Bag: %d portions" % [farm.feeder_level,farm.stock.locations.bag.feed],"Fed today: %d/%d" % [farm.total_fed(),farm.flock_size()],"Stored: %d/%d portions" % [farm.stored_feed,farm.feeder_capacity()],"Daily refill only" if farm.feeder_level==1 else "Auto feeds each morning"]
			rows=[{"text":"Add %d portions" % farm.refill_amount(),"id":50,"ok":farm.refill_amount()>0}]
			if farm.feeder_level<3: rows.append({"text":"Upgrade feeder - %d gold" % farm.FEEDER_PRICES[farm.feeder_level-1],"id":51,"ok":farm.can_begin_build(7)})
			rows.append({"text":"Back","id":153,"ok":true})
		5:
			details=["Water: "+("Fresh" if farm.watered else "Empty"),"Drank today: %d/%d" % [farm.total_drunk(),farm.flock_size()],"Refill once every morning."]
			rows=[{"text":"Fill water trough","id":60,"ok":not farm.watered},{"text":"Back","id":153,"ok":true}]
		farm.ORDER_BIRDS:
			details=["Gold: %d" % farm.gold]
			match farm.order_animal_group:
				0:
					details.append("Poultry places: %d/%d | Pending: %d" % [farm.reserved_places(),farm.coop_capacity(),farm.pending_birds()])
					if not farm.coop_built: details.append("Build a chicken coop to unlock poultry.")
					elif farm.reserved_places()>=farm.coop_capacity(): details.append("Coop is full.")
					rows=[{"text":"Order hen - 30 G","id":44,"ok":farm.gold>=30 and farm.reserved_places()<farm.coop_capacity()},{"text":"Order female chick - 9 G","id":45,"ok":farm.gold>=9 and farm.reserved_places()<farm.coop_capacity()},{"text":"Order male chick - 9 G","id":807,"ok":farm.gold>=9 and farm.reserved_places()<farm.coop_capacity()},{"text":"Order rooster - 28 G","id":43,"ok":farm.gold>=28 and farm.reserved_places()<farm.coop_capacity()}]
				1:
					details.append("Pig places: %d/%d | Pending: %d" % [farm.pig_reserved_places(),farm.pig_capacity(),farm.pending_pigs()])
					if not farm.pen_built: details.append("Build a pig enclosure to unlock pigs.")
					elif farm.pig_reserved_places()>=farm.pig_capacity(): details.append("Enclosure is full.")
					rows=[{"text":"Female piglet - 30 G","id":98,"ok":farm.gold>=30 and farm.pig_reserved_places()<farm.pig_capacity()},{"text":"Male piglet - 30 G","id":804,"ok":farm.gold>=30 and farm.pig_reserved_places()<farm.pig_capacity()},{"text":"Adult sow - 120 G","id":805,"ok":farm.gold>=120 and farm.pig_reserved_places()<farm.pig_capacity()},{"text":"Adult boar - 120 G","id":806,"ok":farm.gold>=120 and farm.pig_reserved_places()<farm.pig_capacity()}]
				2:
					details.append("Cattle places: %d/%d | Pending: %d" % [farm.cow_reserved_places(),farm.cow_capacity(),farm.cow_pending()])
					if farm.cow_level==0: details.append("Build a cowshed to unlock cattle.")
					elif farm.cow_reserved_places()>=farm.cow_capacity(): details.append("Cowshed is full.")
					for k in range(4): rows.append({"text":"%s | %d G" % [farm.ORDER_NAMES[15+k],farm.TradeSystem.item_order_price(farm,15+k)],"id":1320+k,"ok":farm.can_order_cow(k)})
				3:
					details.append("Sheep places: %d/%d | Pending: %d" % [farm.sheep_reserved_places(),farm.sheep_capacity(),farm.sheep_pending()])
					if farm.sheep_level==0: details.append("Build a sheep barn to unlock sheep.")
					elif farm.sheep_reserved_places()>=farm.sheep_capacity(): details.append("Sheep barn is full.")
					for k in range(4): rows.append({"text":"%s | %d G" % [farm.ORDER_NAMES[20+k],farm.TradeSystem.item_order_price(farm,20+k)],"id":1420+k,"ok":farm.can_order_sheep(k)})
				_:
					rows=[{"text":"Poultry" if farm.coop_built else "Poultry (locked)","id":1530,"ok":true},{"text":"Pigs" if farm.pen_built else "Pigs (locked)","id":1531,"ok":true},{"text":"Cattle" if farm.cow_level>0 else "Cattle (locked)","id":1532,"ok":true},{"text":"Sheep" if farm.sheep_level>0 else "Sheep (locked)","id":1533,"ok":true}]
			if farm.profile==farm.HILLS and farm.order_animal_group<0:
				rows[1].text="Mangalitsas" if farm.pen_built else "Mangalitsas (locked)"
			if farm.order_animal_group>=0: rows.append({"text":"Back to animal types","id":1534,"ok":true})
			else: rows.append({"text":"Back to orders","id":87,"ok":true})
		farm.SELL_MENU:
			details=[]
			rows=[{"text":"Hens (%d)" % farm.hens,"id":47,"ok":farm.hens>0},{"text":"Chicks (%d)" % farm.chick_ages.size(),"id":48,"ok":not farm.chick_ages.is_empty()},{"text":"Roosters (%d)" % farm.rooster_count,"id":49,"ok":farm.rooster_count>0},{"text":"Back to coop","id":84,"ok":true}]
		farm.SELL_HENS,farm.SELL_CHICKS,farm.SELL_ROOSTERS:
			var count = farm.sale_count()
			var price: int = farm.BIRD_SALE_PRICES[farm.menu-farm.SELL_HENS]
			details=["Price: %d gold | Page %d/%d" % [price,farm.sale_page+1,maxi(1,ceili(float(count)/4.0))]]
			for i in range(farm.sale_page*4,mini(count,farm.sale_page*4+4)):
				var extra = ""
				if farm.menu==farm.SELL_HENS:
					if farm.has_care_records(): extra=" | Trust %d" % int(farm.hen_data[i].trust)
				elif farm.menu==farm.SELL_CHICKS:
					extra=" | %s" % ("M" if farm.chick_male[i] else "F")
				var record = farm.bird_record(0 if farm.menu==farm.SELL_HENS else (1 if farm.menu==farm.SELL_CHICKS else 2),i)
				rows.append({"text":"Cancel sale: %s" % record.name if bool(record.get("for_sale",false)) else "Sell %s%s" % [record.name,extra],"id":80+i%4,"ok":farm.menu!=farm.SELL_HENS or farm.hen_brooding_slot(i)<0})
			if farm.sale_page>0:
				rows.append({"text":"Previous page","id":86,"ok":true})
			if (farm.sale_page+1)*4<count:
				rows.append({"text":"Next page","id":85,"ok":true})
			rows.append({"text":"Back","id":84,"ok":true})
		_:
			var kind = farm.bird_kind()
			var i = farm.bird_index()
			var record = farm.bird_record(kind,i)
			if not record.is_empty() and kind==farm.SHEEP_KIND:
				var adult = farm.LivestockRules.adult("sheep",record)
				details=[farm.sheep_type(record)+("" if adult else (" | Male" if record.male else " | Female")),"Age: %d days" % record.age,"Trust: %d/10" % record.trust,care_summary(record.fed,farm.sheep_watered,record.petted),"Sale price: %d G" % (record.sale_price if record.get("for_sale",false) else farm.LivestockRules.sale_price(farm.fleece_species,record))]
				rows=[{"text":"Pet","id":70,"ok":not bool(record.petted)},{"text":"Rename","id":73,"ok":true},{"text":"Cancel sale" if bool(record.get("for_sale",false)) else "Sell","id":1438,"ok":not farm.merchant_pending and int(record.pregnancy)==0}]
				if not adult: details.append("Adult in %d cared days" % maxi(0,int(farm.LivestockRules.SPECIES.sheep.growth)-int(record.growth)))
				if adult:
					details.append("Wool: %d/3 | %s" % [int(record.wool_days),"Shears owned" if farm.shears else "Buy Shears in Tools"])
					var amount = farm.LivestockRules.yield_for_trust(int(record.trust))
					rows.append({"text":"Shear (%d wool)" % amount,"id":1434,"ok":farm.shears and not farm.animal_is_sick(record) and int(record.wool_days)==3 and farm.bag_room("wool")>=amount})
					if not bool(record.male):
						if (farm.profile==farm.LEGACY or farm.daily_care_unlocked) and record.pregnancy>0: details.append("Pregnancy: %d days left" % record.pregnancy)
						elif record.recovery>0: details.append("Recovery: %d days left" % record.recovery)
						if farm.profile==farm.LEGACY: details.append(farm.LivestockRules.breeding_blockers("sheep",farm.sheep_data,i,farm.sheep_watered,farm.sheep_capacity()-farm.sheep_reserved_places(),2))
						if farm.profile==farm.LEGACY: rows.append({"text":"Breed","id":1437,"ok":farm.sheep_breed_ready(i)})
			elif not record.is_empty() and kind==farm.COW_KIND:
				var adult = farm.LivestockRules.adult(farm.dairy_species,record)
				details=[farm.cow_type(record)+("" if adult else (" | Male" if record.male else " | Female")),"Age: %d days" % record.age,"Trust: %d/10" % record.trust,care_summary(record.fed,farm.cow_watered,record.petted),"Sale price: %d G" % (record.sale_price if record.get("for_sale",false) else farm.LivestockRules.sale_price(farm.dairy_species,record))]
				rows=[{"text":"Pet","id":70,"ok":not bool(record.petted)},{"text":"Rename","id":73,"ok":true},{"text":"Cancel sale" if bool(record.get("for_sale",false)) else "Sell","id":1338,"ok":not farm.merchant_pending and int(record.pregnancy)==0}]
				if not adult: details.append("Adult in %d cared days" % maxi(0,int(farm.LivestockRules.SPECIES[farm.dairy_species].growth)-int(record.growth)))
				if adult and not bool(record.male):
					if (farm.profile==farm.LEGACY or farm.daily_care_unlocked) and record.pregnancy>0: details.append("Pregnancy: %d days left" % record.pregnancy)
					elif record.recovery>0: details.append("Recovery: %d days left" % record.recovery)
					if not farm.milk_pail: details.append("Buy a Milk Pail in Tools.")
					rows.append({"text":"Collect Milk (%d)" % int(record.milk_ready),"id":1334,"ok":farm.milk_pail and not farm.animal_is_sick(record) and int(record.milk_ready)>0 and farm.bag_room("milk")>0})
					if farm.profile==farm.LEGACY: details.append(farm.LivestockRules.breeding_blockers("cow",farm.cow_data,i,farm.cow_watered,farm.cow_capacity()-farm.cow_reserved_places(),farm.dairy_birth_places()))
					if farm.profile==farm.LEGACY: rows.append({"text":"Breed","id":1337,"ok":farm.cow_breed_ready(i)})
			elif not record.is_empty() and kind==3:
				details=[("Boar" if record.male else "Sow") if record.growth>=farm.PIG_GROWTH else ("Piglet | Male" if record.male else "Piglet | Female"),"Age: %d days" % record.age,"Trust: %d/10" % record.trust,care_summary(record.fed,farm.pig_watered,record.petted)]
				if int(record.growth)<farm.PIG_GROWTH: details.append("Adult in %d cared days" % (farm.PIG_GROWTH-int(record.growth)))
				if int(record.growth)>=farm.PIG_GROWTH:
					details.append("Sale price: %d G" % farm.pig_sale_price(i) if not bool(record.protected) else "Part of the family")
					if not bool(record.male):
						if farm.profile==farm.LEGACY or farm.daily_care_unlocked: details.append("Pregnancy: %d days left | Born: %d" % [int(record.pregnancy),int(record.lifetime_piglets)] if int(record.pregnancy)>0 else "Recovery: %d | Born: %d" % [int(record.recovery),int(record.lifetime_piglets)])
				rows=[{"text":"Pet","id":70,"ok":not bool(record.petted)}]
				if not bool(record.get("protected",false)):
					rows.append({"text":"Rename","id":73,"ok":true})
			elif not record.is_empty():
				var sex = "Female" if kind==0 or (kind==1 and not farm.chick_male[i]) else "Male"
				var fed_today: bool=[i<farm.fed,i<farm.fed_chicks,i<farm.fed_roosters][kind]
				var drank_today: bool=[i<farm.drunk_hens,i<farm.drunk_chicks,i<farm.drunk_roosters][kind]
				details=[["Hen","Chick | "+sex,"Rooster"][kind],"Age: %d days" % record.age,"Trust: %d/10" % record.trust,care_summary(fed_today,drank_today,record.petted)]
				if kind==0:
					details.append("Egg quality: %s" % ("High 67% / Excellent 33%" if int(record.trust)==10 else farm.EGG_NAMES[farm.egg_quality(int(record.trust),1.0)]))
					details.append("Lifetime eggs: %d" % int(record.lifetime_eggs))
					var slot = farm.hen_brooding_slot(i)
					if slot>=0: details.append("Brooding: %d fed days left" % farm.incubating[slot])
				elif kind==1:
					details.append("Care days to adulthood: %d" % (6-farm.chick_ages[i]))
				else:
					details.append("Cared days: %d" % int(record.cared_days))
				rows=[{"text":"Pet","id":70,"ok":not bool(record.petted)},{"text":"Rename","id":73,"ok":true}]

	if farm.bird_kind()>=0:
		var record = farm.bird_record(farm.bird_kind(),farm.bird_index())
		if not record.is_empty():
			if bool(record.get("for_sale",false)): details[0]+=" | For sale"
			details.insert(4,"Health: "+farm.health_status(record))
			if farm.animal_is_sick(record):
				var medicine = farm.medicine_key(farm.bird_kind())
				if int(record.get("treatment_days",0))==0: rows.append({"text":"Give medicine (%d available)" % int(farm.get(medicine)),"id":811,"ok":int(farm.get(medicine))>0})
			rows.append({"text":"Call to me","id":161,"ok":true})
			if farm.bird_kind() in [farm.COW_KIND,farm.SHEEP_KIND]: rows.append({"text":"Back to barn","id":1580,"ok":true})
			else: rows.append({"text":"Back to animals","id":1581,"ok":true})
			if not farm.has_care_records():
				var basic=[details[0]]
				for line in details:
					if line.begins_with("Sale price:") or line=="Part of the family": basic.append(line)
				details.assign(basic)
				if farm.animal_is_sick(record): details.append(farm.health_status(record))
			if farm.profile!=farm.LEGACY:
				for j in range(rows.size()-1,-1,-1):
					if rows[j].id==70: rows.remove_at(j)
	# Persistent husbandry tabs reduce long lists while retaining existing actions.
	if farm.menu in [0,1,farm.ORDER_PRODUCE_MENU,farm.ORDER_SEEDS_MENU,farm.ORDER_SUPPLIES_MENU,farm.ORDER_BIRDS,farm.ORDER_DELIVERIES_MENU,farm.ORDER_SUMMARY_MENU,farm.ORDER_CANCEL_MENU,farm.SHIP_SUMMARY_MENU,farm.SHIP_ADD_MENU,farm.SHIP_REMOVE_MENU,farm.SHIP_EGGS_MENU,farm.SHIP_REMOVE_EGGS_MENU] and farm.merchant_pending:
		details.push_front("Merchant on the way. New trade unlocks on arrival.")
		for row in rows:
			var action: int=row.id
			if action in [10,11,13,20,23,43,44,45,98,138,804,805,806,807,809,810,813,814,817,818,144,146,145] or action in [90,91,92,93] or (farm.menu==farm.ORDER_CANCEL_MENU and action>=170 and action<170+farm.ORDER_NAMES.size()) or (farm.menu in [farm.SHIP_REMOVE_MENU,farm.SHIP_REMOVE_EGGS_MENU] and action>=180 and action<=186): row.ok=false
	if farm.menu in [4,farm.PIG_FEED_MENU]:
		var site = 2 if farm.menu in [farm.PIG_PEN_MENU,farm.PIG_FEED_MENU] else 1
		for job in farm.construction_jobs:
			if farm.construction_site(int(job.kind))==site: details.append("%s | %s" % [farm.BUILD_NAMES[int(job.kind)],farm.build_status(job)])
	if Livestock.is_ledger(farm,farm.menu) and farm.husbandry_tab==farm.PET_LIST_TAB and not farm.has_care_records():
		details=["Choose a specific animal under Animals, or call the next one here."]
		rows=[{"text":"Call next","id":farm.PET_CALL_NEXT,"ok":true}]
	elif Livestock.is_ledger(farm,farm.menu) and farm.husbandry_tab==farm.PET_LIST_TAB:
		var remaining = farm.daily_check_entries(farm.menu,false)
		var completed = farm.daily_check_entries(farm.menu,true)
		var total = remaining.size()+completed.size()
		details=[]
		rows=[]
		if not farm.petting_entries(farm.menu,false).is_empty(): rows.append({"text":"Call next","id":farm.PET_CALL_NEXT,"ok":true})
		if not remaining.is_empty(): rows.append({"text":"Needs care (%d)" % remaining.size(),"id":-10,"ok":false,"section":true})
		for entry in remaining:
			var record = farm.bird_record(entry.x,entry.y)
			rows.append({"text":"%s | %s" % [record.name,farm.care_line(entry.x,entry.y)],"id":1540+(entry.x-4)*20+entry.y if entry.x>=4 else farm.PET_CALL_BASE+entry.x*64+entry.y,"ok":not bool(record.petted)})
		if not completed.is_empty() and not remaining.is_empty(): rows.append({"text":"Fully cared","id":-11,"ok":false,"section":true})
		for entry in completed:
			var record = farm.bird_record(entry.x,entry.y)
			rows.append({"text":"%s | %s" % [record.name,farm.care_line(entry.x,entry.y)],"id":-12,"ok":false,"done":true})
		if total==0: rows.append({"text":"No animals yet","id":-13,"ok":false})
	elif Livestock.is_ledger(farm,farm.menu):
		var filtered: Array[Dictionary]=[]
		var care_ids: Array=[]
		var upgrade_ids: Array=[]
		var product_ids: Array=[]
		var animal_actions: Array=[]
		match farm.menu:
			3:
				care_ids=[150,151]
				upgrade_ids=[52]
				product_ids=[152]
				animal_actions=[42]
			farm.PIG_PEN_MENU:
				care_ids=[132,162]
				upgrade_ids=[131]
				product_ids=[135]
				animal_actions=[130,101]
			farm.COW_LEDGER:
				care_ids=[1330,1331]
				upgrade_ids=[1310,1311]
				product_ids=[1332]
			farm.SHEEP_LEDGER:
				care_ids=[1430,1431]
				upgrade_ids=[1412,1413]
				product_ids=[1432]
		match farm.husbandry_tab:
			0:
				if farm.menu==3:
					details=["Fed: %d/%d   |   Water: %d/%d" % [farm.total_fed(),farm.flock_size(),farm.total_drunk(),farm.flock_size()],"Feed in bag: %d" % farm.feed]
				elif farm.menu==farm.PIG_PEN_MENU:
					details=["Fed: %d/%d   |   Water: %s" % [farm.pig_data.size()-farm.hungry_pigs(),farm.pig_data.size(),"Fresh" if farm.pig_watered else ("Stale" if farm.water_times[3]==-1.0 else "Empty")],"Feed in bag: %d   |   Carrots: %d" % [farm.feed,farm.carrots]]
					if farm.pig_reserved_places()>farm.pig_data.size(): details.append("Ordered: %d   |   Birth slots: %d" % [farm.pending_pigs(),farm.pig_reserved_places()-farm.pig_data.size()-farm.pending_pigs()])
				else:
					var cow: bool=farm.menu==farm.COW_LEDGER
					var stored: int=farm.cow_feed_reserve if cow else farm.sheep_feed_reserve
					var capacity: int=farm.cow_feeder_capacity() if cow else farm.sheep_feeder_capacity()
					var fresh: bool=farm.cow_watered if cow else farm.sheep_watered
					details=["Feed: %d/%d   |   Water: %s" % [stored,capacity,"Fresh" if fresh else ("Stale" if farm.water_times[4 if cow else 5]==-1.0 else "Empty")],"Feed in bag: %d" % farm.feed]
				for row in rows:
					if int(row.id) in care_ids: filtered.append(row)
				var sick := 0
				if farm.menu==3: sick=farm.sick_count()
				elif farm.menu==farm.PIG_PEN_MENU: sick=farm.sick_count(true)
				elif farm.menu==farm.COW_LEDGER: sick=farm.cow_sick_count()
				else: sick=farm.sheep_sick_count()
				if sick>0: details.append("Sick animals: %d" % sick)
			1:
				details=[]
				filtered=Livestock.animal_rows(farm,farm.menu,farm.livestock_filter)
				if filtered.is_empty(): details.append("No animals in this category.")
				for row in rows:
					if int(row.id) in animal_actions: filtered.append(row)
			2:
				details=[]
				if farm.menu==3: details.append("Eggs: %d   |   Fertile: %d" % [farm.nest_eggs,farm.fertile_eggs])
				if farm.menu==farm.PIG_PEN_MENU: details.append("Fertilizer: %d   |   Truffles: %d" % [farm.manure_ready,farm.truffles_ready])
				for row in rows:
					if int(row.id) in product_ids: filtered.append(row)
				if farm.menu in [farm.COW_LEDGER,farm.SHEEP_LEDGER]:
					var is_cow: bool=farm.menu==farm.COW_LEDGER
					details=[]
					var records: Array=farm.animal_records(farm.COW_KIND if is_cow else farm.SHEEP_KIND)
					for i in range(records.size()):
						var record: Dictionary=records[i]
						var amount: int=int(record.milk_ready) if is_cow else (farm.LivestockRules.yield_for_trust(int(record.trust)) if int(record.wool_days)==3 else 0)
						if amount>0: filtered.append({"text":"%s | %d %s" % [record.name,amount,"milk" if is_cow else "wool"],"id":(1350 if is_cow else 1450)+i,"ok":not farm.animal_is_sick(record)})
					if filtered.size()<=1: details.append("No "+("milk" if is_cow else "wool")+" ready.")
			Livestock.UPGRADE_TAB:
				details=["%d G" % farm.gold]
				for job in farm.construction_jobs:
					if farm.construction_site(job.kind)=={3:1,farm.PIG_PEN_MENU:2,farm.COW_LEDGER:10,farm.SHEEP_LEDGER:12}[farm.menu]: details.append(farm.BUILD_NAMES[job.kind]+" | "+farm.build_status(job))
				for row in rows:
					if int(row.id) in upgrade_ids: filtered.append(row)
				# Poultry and pig feeder upgrade actions remain in their existing supplies screens.
				if farm.menu==3: filtered.append({"text":"Feeder upgrades","id":150,"ok":true})
				elif farm.menu==farm.PIG_PEN_MENU: filtered.append({"text":"Feeder upgrades","id":132,"ok":true})
				if filtered.is_empty(): details.append("Maximum level reached.")
		rows=filtered
	if farm.profile!=farm.LEGACY and farm.menu==farm.HELP_MENU:
		details.append("E at the well, then E at each trough. Fill the whole bar for the herd. Hot days double water needs. C: carrots at pig feeder.")
		if farm.profile==farm.HILLS: details.append("Pond: use E or the action button on the north bank. In winter, clear the ice first, then use again to fill the bucket.")
		details.append("J opens the Animal Journal after purchase at home.")
		details.append("F beside an animal or pile to collect its products.")
	if farm.profile!=farm.LEGACY:
		for i in range(rows.size()-1,-1,-1):
			if rows[i].id in [135,136,137,1332,1432,1334,1434]: rows.remove_at(i)
		if farm.husbandry_tab==2 and farm.menu in [farm.PIG_PEN_MENU,farm.COW_LEDGER,farm.SHEEP_LEDGER]:
			if farm.menu!=farm.PIG_PEN_MENU: details.append("Fertilizer: %d" % (farm.cow_manure_ready if farm.menu==farm.COW_LEDGER else farm.sheep_manure_ready))
			if not farm.has_care_records(): details.append("Collect with F beside the animal or pile.")
	if farm.profile!=farm.LEGACY and (Livestock.is_ledger(farm,farm.menu) or farm.menu in [4,5,farm.PIG_FEED_MENU,farm.PIG_WATER_MENU]):
		for i in range(rows.size()-1,-1,-1):
			if rows[i].id in [50,60,99,100,134,1330,1331,1430,1431,151,162] or (farm.husbandry_tab==0 and rows[i].id in [132,150]): rows.remove_at(i)
		if Livestock.is_ledger(farm,farm.menu) and farm.husbandry_tab==0:
			if not farm.has_care_records(): details=["Feed in bag: %d" % farm.feed]
			if farm.menu==farm.PIG_PEN_MENU: details.append("C at the feeder adds carrots.")
	if farm.profile==farm.HILLS and farm.menu!=farm.DAILY_CARE_MENU:
		for k in details.size(): details[k]=farm.stock_label(details[k])
		for row in rows: row.text=farm.stock_label(row.text)
	var back_action := -1
	# Keep Back in the header on every content page; remove the duplicate bottom row.
	for k in range(rows.size()-1,-1,-1):
		if str(rows[k].text)=="Back" or str(rows[k].text).begins_with("Back "):
			back_action=int(rows[k].id)
			rows.remove_at(k)
			break
	draw_frame(farm,origin,w,h,back_action)
	var livestock_top: float=CONTENT_TOP*m
	if Livestock.is_ledger(farm,farm.menu):
		var count: Vector4i=Livestock.counts(farm,farm.menu)
		var bar_rect:=Rect2(origin+Vector2(12*m,CONTENT_TOP*m),Vector2(w-24*m,29*m))
		farm.rounded_panel(bar_rect,Style.CARD,Style.EDGE,int(6*m))
		var summary_text: String="Level %d   |   Animals %d/%d" % [count.w,count.x,count.z]
		if count.y>count.x: summary_text+="   |   Reserved: %d" % (count.y-count.x)
		farm.draw_string(farm.font,bar_rect.position+Vector2(6*m,14*m),summary_text,HORIZONTAL_ALIGNMENT_LEFT,bar_rect.size.x-12*m,int(13*m),Style.INK)
		var meter:=Rect2(bar_rect.position+Vector2(6*m,19*m),Vector2(bar_rect.size.x-12*m,5*m))
		farm.rounded_panel(meter,Style.MUTED,Color.TRANSPARENT,2,0)
		if count.z>0 and count.y>count.x:
			var reserved:=meter
			reserved.size.x*=clampf(float(count.y)/float(count.z),0.0,1.0)
			farm.rounded_panel(reserved,Color("#C99A52"),Color.TRANSPARENT,2,0)
		if count.z>0 and count.x>0:
			meter.size.x*=clampf(float(count.x)/float(count.z),0.0,1.0)
			farm.rounded_panel(meter,Style.PRIMARY,Color.TRANSPARENT,2,0)
		var tab_w: float=(w-24*m)/5.0
		for k in range(5):
			var rect:=Rect2(origin+Vector2(12*m+float(k)*tab_w,89*m),Vector2(tab_w-3*m,35*m))
			farm.draw_modern_tab(rect,["Supplies","Animals","Products",("Daily Check" if farm.profile==farm.LEGACY else ("Journal" if farm.daily_care_unlocked else "Call")),"Upgrades"][k],Livestock.UPGRADES_ACTION if k==4 else 241+k,k==farm.husbandry_tab)
		livestock_top=128*m
		if farm.husbandry_tab==1:
			var filter_names: Array[String]=Livestock.count_labels(farm,farm.menu)
			for k in filter_names.size(): filter_names[k]=farm.stock_label(filter_names[k])
			var filter_w: float=(w-24*m)/4.0
			for k in range(4):
				var rect:=Rect2(origin+Vector2(12*m+float(k)*filter_w,128*m),Vector2(filter_w-3*m,35*m))
				var active: bool=k==farm.livestock_filter
				farm.rounded_panel(rect,Style.PRIMARY if active else Style.CARD,Style.EDGE,int(6*m))
				var label_size: int=mini(int(14*m),maxi(10,int(rect.size.x/(float(filter_names[k].length())*.56+1))))
				farm.draw_string(farm.font,rect.position+Vector2(2*m,22*m),filter_names[k],HORIZONTAL_ALIGNMENT_CENTER,rect.size.x-4*m,label_size,Style.LIGHT if active else Style.INK)
				farm.menu_buttons.append({"rect":rect,"action":Livestock.FILTER_BASE-k})
			livestock_top=168*m
	# Build pages of readable blocks. Never compress buttons to fit a crowded menu.
	var blocks: Array[Dictionary]=[]
	if farm.profile!=farm.LEGACY and Livestock.is_ledger(farm,farm.menu) and farm.husbandry_tab==0:
		var pen:int=Livestock.kinds(farm,farm.menu)[0]
		for drink in [false,true]:
			blocks.append({"kind":"supply","item":Livestock.supply(farm,pen,drink),"height":42*m})
		if not farm.has_care_records():
			details.append("Bucket %d/%d"%[farm.bucket_water,farm.Care.capacity(farm)])
		else:
			details[1]="Bucket %d/%d  |  Bag: %d feed"%[farm.bucket_water,farm.Care.capacity(farm),farm.feed]
			if pen==3: details[1]+="  |  Carrots: %d"%farm.carrots
			if pen>=4:
				var fed_count:=0
				for animal in farm.animal_records(pen):
					if animal.fed: fed_count+=1
				details[0]="Fed today: %d/%d"%[fed_count,farm.animal_records(pen).size()]
	if farm.menu in [farm.RESOURCE_CHEST_MENU,farm.CELLAR_MENU,farm.PANTRY_MENU]:
		if rows.is_empty():
			details.append("No items available to transfer.")
			qty_needed=false
	var detail_size = maxi(15,int(17*m))
	var line_h = 25*m
	for k in range(details.size()):
		var lines = farm.menu_wrap(details[k],w-52*m,detail_size)
		var hearts = farm.bird_kind()>=0 and details[k].begins_with("Trust:")
		blocks.append({"kind":"detail","lines":lines,"index":k,"hearts":hearts,"height":maxf(line_h,float(lines.size())*line_h)+(20*m if hearts else 0.0)})
	for row in rows:
		var button_width = w-24*m
		var inset = 44*m if not farm.menu_action_icon(int(row.id)).is_empty() else 14*m
		var lines = farm.menu_wrap(str(row.text),button_width-inset-8*m,maxi(15,int(19*m)))
		var section: bool=row.get("section",false)
		blocks.append({"kind":"section" if section else "button","row":row,"lines":lines,"height":29*m if section else maxf(44*m,float(lines.size())*24*m+12*m)})
	var pages: Array[Array]=[[]]
	var top: float=livestock_top
	if farm.menu==farm.TITLE_MENU and farm.session_active:
		top+=draw_pause_actions(farm,origin,w)
	if farm.menu in [3,farm.PIG_PEN_MENU,farm.COW_LEDGER,farm.SHEEP_LEDGER] and farm.husbandry_tab==farm.PET_LIST_TAB and farm.has_care_records():
		var total = farm.daily_check_entries(farm.menu,true).size()+farm.daily_check_entries(farm.menu,false).size()
		var done = farm.daily_check_entries(farm.menu,true).size()
		var summary = Rect2(origin+Vector2(12*m,128*m),Vector2(w-24*m,42*m))
		farm.rounded_panel(summary,Color("#f9e9c5"),farm.COZY_EDGE,int(8*m))
		farm.draw_string(farm.font,summary.position+Vector2(10*m,17*m),"Fully cared   %d/%d" % [done,total],HORIZONTAL_ALIGNMENT_LEFT,summary.size.x-20*m,int(15*m),farm.COZY_INK)
		var bar = Rect2(summary.position+Vector2(10*m,25*m),Vector2(summary.size.x-20*m,8*m))
		farm.rounded_panel(bar,Color("#d1ba8a"),Color.TRANSPARENT,int(4*m),0)
		if done>0 and total>0:
			bar.size.x*=float(done)/float(total)
			farm.rounded_panel(bar,Color("#7fa75c"),Color.TRANSPARENT,int(4*m),0)
		top=176*m
	var feedback: String=farm.visible_notice()
	if feedback in details: feedback=""
	var footer_area: float=6.0 if feedback.is_empty() else 42.0
	var quantity_area: float=QUANTITY_AREA if qty_needed else 0.0
	var capacity: float=h-top-(footer_area+quantity_area)*m
	var full_height := 0.0
	for block in blocks:
		full_height+=float(block.height)
	if full_height>capacity:
		capacity=maxf(45*m,capacity-(PAGER_AREA-6.0)*m)
	var used = 0.0
	for block in blocks:
		var block_h: float=block.height
		if used+block_h>capacity and not pages[-1].is_empty():
			pages.append([])
			used=0.0
		pages[-1].append(block)
		used+=block_h
	farm.menu_content_pages=pages.size()
	farm.menu_content_page=clampi(farm.menu_content_page,0,farm.menu_content_pages-1)
	var y = origin.y+top
	if qty_needed:
		draw_quantity(farm,Vector2(origin.x,y),w,farm.menu in [farm.SHIP_EGGS_MENU,farm.RESOURCE_CHEST_MENU])
		y+=QUANTITY_AREA*m
	for block in pages[farm.menu_content_page]:
		var bh: float=block.height
		match str(block.kind):
			"supply":
				Livestock.draw_supply(farm,Rect2(Vector2(origin.x+12*m,y),Vector2(w-24*m,bh-3*m)),m,block.item)
			"detail":
				farm.rounded_panel(Rect2(Vector2(origin.x+12*m,y),Vector2(w-24*m,bh-2*m)),Style.CARD,Color.TRANSPARENT,int(6*m),0)
				farm.icon_at(detail_symbol(farm,int(block.index),details[block.index]),Vector2(origin.x+22*m,y+11*m),21*m)
				var lines: Array=block.lines
				for k in range(lines.size()):
					farm.draw_string(farm.font,Vector2(origin.x+37*m,y+18*m+float(k)*line_h),str(lines[k]),HORIZONTAL_ALIGNMENT_LEFT,w-49*m,detail_size,farm.COZY_INK)
				if bool(block.hearts):
					var trust: int=farm.bird_record(farm.bird_kind(),farm.bird_index()).get("trust",0)
					for k in range(10):
						farm.icon_at("heart",Vector2(origin.x+45*m+float(k)*18*m,y+float(lines.size())*line_h+9*m),16*m,k>=trust)
			"section":
				var row: Dictionary=block.row
				farm.draw_string(farm.font,Vector2(origin.x+15*m,y+20*m),str(row.text),HORIZONTAL_ALIGNMENT_LEFT,w-30*m,int(16*m),Color("#4e7339") if int(row.id)==-11 else Color("#986638"))
			"button":
				var row: Dictionary=block.row
				var lines: Array=block.lines
				var rect = Rect2(Vector2(origin.x+12*m,y),Vector2(w-24*m,bh-4*m))
				if lines.size()<=1:
					farm.menu_button(rect,str(row.text),int(row.id),bool(row.ok))
				else:
					menu_button(farm,rect,"",int(row.id),bool(row.ok),str(row.text))
					var inset = 44*m if not farm.menu_action_icon(int(row.id)).is_empty() else 9*m
					var color = Style.ink(bool(row.ok),false,Style.destructive(int(row.id),str(row.text)))
					for k in range(lines.size()):
						farm.draw_string(farm.font,rect.position+Vector2(inset,22*m+float(k)*24*m),str(lines[k]),HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-inset-5*m,maxi(15,int(19*m)),color)
		y+=bh
	draw_footer(farm,origin,w,h,feedback)
	farm.draw_menu_pagination(origin,w,h)

static func draw_quantity(farm: Node, origin: Vector2,w: float,show_all: bool,summary: String="") -> void:
	var m: float=farm.menu_ui
	var right: float=origin.x+w-12*m
	if show_all:
		farm.menu_button(Rect2(Vector2(right-52*m,origin.y),Vector2(52,CONTROL_HEIGHT)*m),"All",-6)
		right-=58*m
	var size := Vector2(CONTROL_HEIGHT,CONTROL_HEIGHT)*m
	var qty_width: float=(104.0 if summary.is_empty() else 52.0)*m
	farm.menu_button(Rect2(Vector2(right-size.x,origin.y),size),"+",-3)
	var qty_x: float=right-size.x-qty_width
	var amount: String="All" if farm.quantity_all else str(farm.quantity)
	if summary.is_empty(): amount="Qty: "+amount
	farm.draw_string(farm.font,Vector2(qty_x,origin.y+28*m),amount,HORIZONTAL_ALIGNMENT_CENTER,qty_width,int(18*m),Style.INK)
	var minus_x: float=qty_x-size.x
	farm.menu_button(Rect2(Vector2(minus_x,origin.y),size),"-",-2)
	if not summary.is_empty():
		farm.icon_at("coin",origin+Vector2(25,22)*m,24*m)
		farm.draw_string(farm.font,origin+Vector2(42,28)*m,summary,HORIZONTAL_ALIGNMENT_LEFT,minus_x-origin.x-46*m,int(16*m),Style.INK)

static func draw_shop(farm: Node,origin: Vector2,w: float,h: float) -> void:
	var m: float=farm.menu_ui
	var buying: bool=ShopCards.ordering(farm)
	var summary: String="%d G" % farm.gold if buying else "%d G packed" % farm.shipment_value()
	draw_quantity(farm,origin+Vector2(0,CONTENT_TOP*m),w,farm.menu==farm.SHIP_ADD_MENU,summary)
	farm.menu_content_pages=1
	farm.menu_content_page=0
	var list_top: float=(CONTENT_TOP+QUANTITY_AREA)*m
	var list_rect := Rect2(origin+Vector2(12*m,list_top),Vector2(w-24*m,maxf(30*m,h-list_top-43*m)))
	farm.shop_panel.sync(list_rect,m)
	var footer: String=farm.visible_notice()
	if farm.merchant_pending: footer="Merchant on the way. Trading resumes on arrival."
	elif footer.is_empty() and buying: footer="Delivery tomorrow"
	draw_footer(farm,origin,w,h,footer)

static func draw_footer(farm: Node,origin: Vector2,w: float,h: float,text: String) -> void:
	if text.is_empty(): return
	var m: float=farm.menu_ui
	var size := maxi(12,int(14*m))
	var lines := menu_wrap(farm,text,w-32*m,size)
	var bottom: float=h-(PAGER_AREA if farm.menu_content_pages>1 else 6.0)*m
	var count := mini(2,lines.size())
	for i in range(count):
		var line: String=lines[i]
		if i==1 and lines.size()>2: line+="…"
		farm.draw_string(farm.font,origin+Vector2(16*m,bottom-(4+18*(count-1-i))*m),line,HORIZONTAL_ALIGNMENT_CENTER,w-32*m,size,Style.INK)
