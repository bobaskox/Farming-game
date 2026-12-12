extends RefCounted
const Style = preload("res://UI/CozyStyle.gd")
const ShopCards = preload("res://UI/ShopCards.gd")
const Livestock = preload("res://UI/LivestockPanel.gd")
# Presentation/input adapter. All draw calls target the existing Farm CanvasItem.
# Gameplay operations remain in the Farm facade and domain systems.

static func load_menu_icons(farm: Node) -> void:
	for key in farm.ICON_ART:
		var image = Image.new()
		if image.load_svg_from_string(farm.ICON_ART[key]) == OK:
			farm.icon_textures[key]=ImageTexture.create_from_image(image)
	var weather_shapes: Dictionary={
		"cloudy":'<path d="M6 22 C0 22 1 11 8 11 C9 2 23 3 24 12 C32 12 33 23 25 23Z" fill="#c6d0d5" stroke="#657883" stroke-width="1.5"/>',
		"rainy":'<path d="M6 19 C0 19 1 9 8 9 C9 1 23 2 24 10 C32 10 33 20 25 20Z" fill="#a5bac6" stroke="#657883" stroke-width="1.5"/><path d="M9 23l-2 5m10-5l-2 5m10-5l-2 5" stroke="#4b8aa9" stroke-width="2.5" stroke-linecap="round"/>',
		"snowy":'<path d="M16 2v28M4 9l24 14M4 23L28 9M12 5l4 4 4-4M12 27l4-4 4 4" fill="none" stroke="#729aad" stroke-width="2" stroke-linecap="round"/>'
	}
	for key in weather_shapes:
		var image:=Image.new()
		var svg: String='<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 32 32">'+str(weather_shapes[key])+'</svg>'
		if image.load_svg_from_string(svg)==OK: farm.icon_textures[key]=ImageTexture.create_from_image(image)

static func icon_at(farm: Node, key: String,center: Vector2,size: float,muted: bool=false) -> void:
	if not farm.icon_textures.has(key):
		return
	var tint = Color(.78,.78,.73,.62) if muted else Color.WHITE
	farm.draw_texture_rect(farm.icon_textures[key],Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size),false,tint)

static func menu_detail_icon(farm: Node, index: int) -> String:
	# A safe fallback makes new detail rows independent of icon list length.
	var icons: Array[String]=["book"]
	if farm.menu==farm.BUILD_MENU: icons=["coin","hammer"]
	elif farm.menu==farm.LAND_MENU: icons=["land","hoe","coin"]
	elif farm.menu==farm.TOOLS_MENU: icons=["toolkit","pickaxe","upgrade"]
	elif farm.menu==farm.FIELD_TOOLS_MENU: icons=["toolkit"]
	elif farm.menu==farm.PANTRY_MENU: icons=["pantry","crate"]
	elif farm.menu==farm.SETTINGS_MENU: icons=["graphics","sound"]
	elif farm.bird_kind()>=0:
		icons=[["hen","chick","rooster","pig","cow","sheep"][farm.bird_kind()],"sun","heart","grain","water","egg","clock"]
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
			2: icons=["sun","moon","clock"]
			3: icons=["hen","egg","chick","sun","egg"]
			4: icons=["grain","hen","grain","coin"]
			5: icons=["water","hen","sun"]
	return icons[clampi(index,0,icons.size()-1)]

static func rounded_panel(farm: Node, rect: Rect2,fill: Color,border: Color,radius: int=10,thickness: int=1) -> void:
	var key = "%s:%s:%d:%d" % [fill.to_html(),border.to_html(),radius,thickness]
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
	if action==237 and farm.InventorySystem.relief_gold(farm.day)>0: return "coin"
	if Livestock.is_select(action): return Livestock.icon_for(action)
	if action==Livestock.UPGRADES_ACTION: return "upgrade"
	if action<=Livestock.FILTER_BASE and action>Livestock.FILTER_BASE-4: return ""
	if action>=farm.CELLAR_STORE_BASE and action<farm.CELLAR_TAKE_BASE+farm.CELLAR_KEYS.size():
		return farm.CELLAR_ICONS[(action-farm.CELLAR_STORE_BASE)%farm.CELLAR_KEYS.size()]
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
	if action in [804,805,806]: return "pig"
	if action==807: return "chick"
	if action>=farm.TOOL_UPGRADE_BASE and action<farm.TOOL_UPGRADE_BASE+farm.TOOL_KEYS.size(): return farm.TOOL_ICONS[action-farm.TOOL_UPGRADE_BASE]
	# Utility actions have their own glyphs; resource icons match inventory.
	if action in [-1,-2,-3,-6]: return ""
	if action==farm.PET_CALL_NEXT: return "call"
	if action>=farm.PET_CALL_BASE and action<farm.PET_CALL_BASE+256: return "call"
	if action>=761 and action<=768: return ["coop","pen","quern","home","coop","pen","feeder","feeder"][action-761]
	if action>=780 and action<=787: return ["carrot","wheat","feed_sack","carrot_seed"][(action-780)%4]
	if farm.menu==farm.ORDER_CANCEL_MENU and action>=170 and action<170+farm.ORDER_NAMES.size(): return ["carrot_seed","wheat_seed","feed_sack","hen","chick","rooster","pig","chick","pig","pig","pig","medicine","medicine","carrot","wheat","cow","cow","cow","cow","medicine","sheep","sheep","sheep","sheep","medicine","potato_seed","cabbage_seed","cucumber_seed","strawberry_seed","tomato_seed","pumpkin_seed"][action-170]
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

static func menu_button(farm: Node, rect: Rect2,label: String,action: int,enabled: bool=true) -> void:
	var primary = enabled and (action in [30,230,232,240,farm.PET_CALL_NEXT] or (action==-6 and farm.quantity_all))
	var danger: bool=Style.destructive(action,label)
	var fill: Color=Style.fill(enabled,primary,danger)
	var edge: Color=Style.PRIMARY if primary else Style.EDGE
	farm.rounded_panel(Rect2(rect.position+Vector2(0,2*farm.menu_ui),rect.size),Color(0.35,.20,.10,.18),Color.TRANSPARENT,int(9*farm.menu_ui),0)
	farm.rounded_panel(rect,fill,edge,int(9*farm.menu_ui),1)
	var color: Color=Style.ink(enabled,primary,danger)
	var icon_key = farm.menu_action_icon(action)
	var inset = 9*farm.menu_ui
	if not icon_key.is_empty():
		var icon_size = minf(29*farm.menu_ui,rect.size.y-6*farm.menu_ui)
		farm.icon_at(icon_key,rect.position+Vector2(7*farm.menu_ui+icon_size*.5,rect.size.y*.5),icon_size,not enabled)
		inset=12*farm.menu_ui+icon_size
	var text_size = maxi(15,int(19*farm.menu_ui))
	if action in [-1,-2,-3]:
		var center = rect.get_center()
		var radius = 6*farm.menu_ui
		if action==-1:
			farm.draw_line(center-Vector2.ONE*radius,center+Vector2.ONE*radius,color,2*farm.menu_ui,true)
			farm.draw_line(center+Vector2(-radius,radius),center+Vector2(radius,-radius),color,2*farm.menu_ui,true)
		else:
			farm.draw_line(center-Vector2(radius,0),center+Vector2(radius,0),color,2*farm.menu_ui,true)
			if action==-3:
				farm.draw_line(center-Vector2(0,radius),center+Vector2(0,radius),color,2*farm.menu_ui,true)
	else:
		var available = rect.size.x-inset-5*farm.menu_ui
		farm.draw_string(farm.font,rect.position+Vector2(inset,rect.size.y*.5+text_size*.34),label,HORIZONTAL_ALIGNMENT_CENTER if action in [-4,-5,-6] else HORIZONTAL_ALIGNMENT_LEFT,available,text_size,color)
	if enabled:
		farm.menu_buttons.append({"rect":rect,"action":action})

static func draw_bag_items(farm: Node, origin: Vector2,w: float,h: float) -> void:
	var keys = farm.item_registry.bag_keys
	var m = farm.menu_ui
	var cols = 2 if w>=350*m else 1
	var cell_w = (w-24*m-float(cols-1)*8*m)/float(cols)
	var cell_h = 57*m
	var rows_per_page = maxi(1,floori((h-143*m)/(cell_h+5*m)))
	var cap_color = Color("#a45d49") if farm.bag_used()>=farm.bag_capacity() else Color("#52713d")
	farm.draw_string(farm.font,origin+Vector2(12*m,64*m),"%d / %d slots | %d per stack" % [farm.bag_used(),farm.bag_capacity(),farm.STACK_SIZE],HORIZONTAL_ALIGNMENT_LEFT,w-24*m,int(15*m),cap_color)
	farm.menu_button(Rect2(origin+Vector2(12*m,73*m),Vector2(w-24*m,32*m)),"Backpack upgrades",795)
	var per_page = rows_per_page*cols
	farm.menu_content_pages=ceili(float(keys.size())/float(per_page))
	farm.menu_content_page=clampi(farm.menu_content_page,0,farm.menu_content_pages-1)
	var first = farm.menu_content_page*per_page
	for i in range(first,mini(keys.size(),first+per_page)):
		var item: Dictionary = farm.item_registry.by_key[keys[i]]
		var amount = farm.bag_count(keys[i])
		var display_name = farm.tr(str(item.name))
		var local = i-first
		var pos = origin+Vector2(12*m+float(local%cols)*(cell_w+8*m),110*m+floorf(float(local)/float(cols))*(cell_h+5*m))
		var rect = Rect2(pos,Vector2(cell_w,cell_h))
		farm.rounded_panel(rect,Style.CARD,Style.EDGE,int(9*m))
		var icon_size = 33*m
		farm.icon_at(item.icon,pos+Vector2(icon_size*.5+6*m,cell_h*.5),icon_size*(float(farm.EGG_SCALES[item.egg_grade])/1.45 if item.has("egg_grade") else 1.0))
		var label_size = mini(int(16*m),maxi(10,int((cell_w-icon_size-14*m)/maxf(1.0,float(display_name.length())*.54))))
		farm.draw_string(farm.font,pos+Vector2(icon_size+11*m,cell_h*.38),display_name,HORIZONTAL_ALIGNMENT_LEFT,cell_w-icon_size-14*m,label_size,Color("#805c3a"))
		farm.draw_string(farm.font,pos+Vector2(icon_size+11*m,cell_h*.82),"%d (%d slots)" % [amount,farm.stack_slots(amount)],HORIZONTAL_ALIGNMENT_LEFT,cell_w-icon_size-14*m,int(15*m),Color("#52713d"))
	farm.draw_menu_pagination(origin,w,h)

static func draw_menu_pagination(farm: Node, origin: Vector2,w: float,h: float) -> void:
	if farm.menu_content_pages<=1: return
	var m = farm.menu_ui
	var y = origin.y+h-41*m
	farm.menu_button(Rect2(Vector2(origin.x+12*m,y),Vector2(93*m,32*m)),"Prev",-4,farm.menu_content_page>0)
	farm.menu_button(Rect2(Vector2(origin.x+w-105*m,y),Vector2(93*m,32*m)),"Next",-5,farm.menu_content_page+1<farm.menu_content_pages)
	farm.draw_string(farm.font,Vector2(origin.x+110*m,y+22*m),"%d / %d" % [farm.menu_content_page+1,farm.menu_content_pages],HORIZONTAL_ALIGNMENT_CENTER,w-220*m,int(16*m),farm.COZY_INK)

static func menu_wrap(farm: Node, value: String,width: float,size: int) -> Array[String]:
	var lines: Array[String]=[]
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

static func draw_menu(farm: Node) -> void:
	farm.menu_buttons.clear()
	farm.draw_rect(Rect2(Vector2.ZERO,farm.screen),Color(.14,.20,.10,.44))
	farm.menu_ui=clampf(minf(farm.screen.x/420.0,farm.screen.y/520.0),.9,1.5)
	var m = farm.menu_ui
	var w = minf(farm.screen.x-16*m,620*m)
	var h = minf(farm.screen.y-16*m,620*m)
	var origin = (farm.screen-Vector2(w,h))*.5
	farm.rounded_panel(Rect2(origin+Vector2(0,4*m),Vector2(w,h)),Color(0,0,0,.24),Color.TRANSPARENT,int(16*m),0)
	farm.rounded_panel(Rect2(origin,Vector2(w,h)),Style.BACKGROUND,Style.EDGE,int(14*m),1)
	farm.rounded_panel(Rect2(origin+Vector2(5*m,5*m),Vector2(w-10*m,39*m)),Style.CARD,Style.EDGE,int(10*m),1)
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
		title={farm.TITLE_MENU:"Greenhill Farm",farm.SETTINGS_MENU:"Settings",farm.NEW_GAME_MENU:"New game",farm.HELP_MENU:"Controls",farm.BUILD_MENU:"Farm construction",farm.LAND_MENU:"Field expansion",farm.TOOLS_MENU:"Tools",farm.FIELD_TOOLS_MENU:"Choose tool",farm.PANTRY_MENU:"Pantry",farm.CELLAR_MENU:"Root Cellar",farm.BAG_UPGRADE_MENU:"Backpack upgrades",farm.DAILY_CARE_MENU:"Daily Check",farm.RESOURCE_CHEST_MENU:"Resource Chest",farm.PIG_PEN_MENU:"Pig Pen",farm.SELL_PIGS_MENU:"Sell pigs",farm.PIG_BREED_MENU:"Breed pigs",farm.PIG_FEED_MENU:"Pig feed",farm.PIG_PRODUCTS_MENU:"Pig products",farm.SELL_MENU:"Sell birds",farm.SELL_HENS:"Sell hens",farm.SELL_CHICKS:"Sell chicks",farm.SELL_ROOSTERS:"Sell roosters",farm.ORDER_BIRDS:"Order animals",farm.SHIP_EGGS_MENU:"Ship eggs",farm.MILL_MENU:"Hand Quern",farm.SOW_MENU:"Choose seeds",farm.ORDER_PRODUCE_MENU:"Order produce",farm.SHIP_SUMMARY_MENU:"Shipment summary",farm.ORDER_SEEDS_MENU:"Order seeds",farm.ORDER_SUPPLIES_MENU:"Animal supplies",farm.ORDER_DELIVERIES_MENU:"Deliveries",farm.ORDER_SUMMARY_MENU:"Order summary",farm.ORDER_CANCEL_MENU:"Cancel orders",farm.PIG_WATER_MENU:"Pig water",farm.ANIMAL_LIST_MENU:"Animals",farm.ANIMAL_GROUP_MENU:"Choose animals",farm.COOP_PRODUCTS_MENU:"Eggs & incubation",farm.SHIP_ADD_MENU:"Add products",farm.SHIP_REMOVE_MENU:"Remove products",farm.SHIP_REMOVE_EGGS_MENU:"Return eggs"}.get(farm.menu,"Birds")
	elif farm.bird_kind()>=0:
		title=str(farm.bird_record(farm.bird_kind(),farm.bird_index()).get("name","Bird"))
	var title_icon: String=farm.MENU_ICONS[farm.menu] if farm.menu<7 else ("chick" if farm.bird_kind()==1 else ("egg" if farm.menu==farm.SHIP_EGGS_MENU else ("quern" if farm.menu==farm.MILL_MENU else ("carrot_seed" if farm.menu==farm.SOW_MENU else "hen"))))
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
		if not farm.pen_built: title="Ania's temporary pen"
	var special_icons = {farm.BUILD_MENU:"hammer",farm.LAND_MENU:"land",farm.TOOLS_MENU:"toolkit",farm.FIELD_TOOLS_MENU:"toolkit",farm.PANTRY_MENU:"pantry",farm.CELLAR_MENU:"cellar",farm.BAG_UPGRADE_MENU:"bag",farm.DAILY_CARE_MENU:"book",farm.RESOURCE_CHEST_MENU:"crate",farm.TITLE_MENU:"home",farm.SETTINGS_MENU:"settings",farm.NEW_GAME_MENU:"home",farm.HELP_MENU:"book",farm.ORDER_BIRDS:"animals",farm.SELL_HENS:"hen",farm.SELL_CHICKS:"chick",farm.SELL_ROOSTERS:"rooster",farm.SELL_MENU:"animals",farm.ANIMAL_GROUP_MENU:"animals",farm.PIG_FEED_MENU:"feeder",farm.PIG_WATER_MENU:"trough",farm.ORDER_PRODUCE_MENU:"carrot",farm.SHIP_SUMMARY_MENU:"book",farm.ORDER_SEEDS_MENU:"seed",farm.ORDER_SUPPLIES_MENU:"feed_sack",farm.ORDER_DELIVERIES_MENU:"parcel",farm.ORDER_SUMMARY_MENU:"book",farm.ORDER_CANCEL_MENU:"cancel"}
	title_icon=str(special_icons.get(farm.menu,title_icon))
	if farm.menu==farm.CARPENTER_MENU:
		title="Carpenter"
		title_icon="hammer"
	farm.icon_at(title_icon,origin+Vector2(25,23)*m,34*m)
	var heading_width = w-145*m
	var heading_size = mini(int(24*m),maxi(15,int(heading_width/maxf(1.0,farm.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,100).x)*100.0)))
	farm.draw_string(farm.font,origin+Vector2(49,31)*m,title,HORIZONTAL_ALIGNMENT_LEFT,heading_width,heading_size,Style.INK)
	farm.menu_button(Rect2(origin+Vector2(w-45*m,7*m),Vector2(37,34)*m),"X",-1)
	if ShopCards.supports(farm):
		draw_shop(farm,origin,w,h)
		return
	if farm.menu==6:
		farm.draw_bag_items(origin,w,h)
		return
	var details: Array[String]=[]
	var rows: Array[Dictionary]=[]
	var qty_needed = farm.menu in [farm.ORDER_PRODUCE_MENU,farm.ORDER_SEEDS_MENU,farm.ORDER_SUPPLIES_MENU,farm.ORDER_CANCEL_MENU,farm.SHIP_ADD_MENU,farm.SHIP_REMOVE_MENU,farm.SHIP_REMOVE_EGGS_MENU,farm.SHIP_EGGS_MENU,farm.MILL_MENU,farm.PANTRY_MENU,farm.CELLAR_MENU,farm.RESOURCE_CHEST_MENU]
	match farm.menu:
		farm.CARPENTER_MENU:
			details=["Gold: %d G" % farm.gold,"Furniture appears in your home immediately.","One of each design for now. Use Decorate to move it.",farm.notice]
			for i in range(farm.HomeLayout.SHOP_IDS.size()):
				var id: String=farm.HomeLayout.SHOP_IDS[i]
				var definition: Dictionary=farm.HomeLayout.DEFS[id]
				var owned: bool=farm.home_layout.has(id)
				var space: bool=not farm.carpenter_quotes.get(id,{}).is_empty()
				var label: String=definition.name+ (" | Owned" if owned else (" | No room" if not space else " | %d G" % definition.price))
				rows.append({"text":label,"id":farm.CARPENTER_BUY_BASE+i,"ok":not owned and space and farm.gold>=int(definition.price)})
		farm.RESOURCE_CHEST_MENU:
			details=["Store materials, fertilizer and medicine safely.","Free storage | No items expire."]
			for k in range(farm.RESOURCE_KEYS.size()):
				var key: String=farm.RESOURCE_KEYS[k]
				rows.append({"text":"Store %s (%d)" % [farm.RESOURCE_LABELS[k],int(farm.get(key))],"id":1510+k,"ok":int(farm.get(key))>0})
				rows.append({"text":"Take %s (%d)" % [farm.RESOURCE_LABELS[k],int(farm.resource_chest[key])],"id":1518+k,"ok":int(farm.resource_chest[key])>0 and farm.bag_room(key)>0})
			rows.append({"text":"Back home","id":778,"ok":true})
		farm.DAILY_CARE_MENU:
			if farm.daily_care_unlocked:
				details=[farm.SeasonSystem.label(farm.day)+" | "+farm.WeatherSystem.weather_name(farm.weather)+" | Read-only overview","Sick animals: %d" % (farm.sick_count()+farm.sick_count(true)+farm.cow_sick_count()+farm.sheep_sick_count())]
				for kind in range(6):
					var records = farm.animal_records(kind)
					for i in range(records.size()):
						details.append("%s (%s)\n%s" % [records[i].name,["Hen","Chick","Rooster","Pig","Cattle","Sheep"][kind],farm.care_line(kind,i)])
			else: details=["Purchase Daily Check at home first."]
		farm.COW_LEDGER:
			details=["Level %d | Places %d/%d" % [farm.cow_level,farm.cow_reserved_places(),farm.cow_capacity()],"Feed: %d/%d | Water: %s" % [farm.cow_feed_reserve,farm.cow_feeder_capacity(),"Fresh" if farm.cow_watered else "Empty"],"Sick: %d | Fertilizer ready: %d" % [farm.cow_sick_count(),farm.cow_manure_ready],"Feed in bag: %d" % farm.stock.locations.bag.feed]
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
			details=["Level %d | Places %d/%d" % [farm.sheep_level,farm.sheep_reserved_places(),farm.sheep_capacity()],"Feed: %d/%d | Water: %s" % [farm.sheep_feed_reserve,farm.sheep_feeder_capacity(),"Fresh" if farm.sheep_watered else "Empty"],"Sick: %d | Fertilizer ready: %d" % [farm.sheep_sick_count(),farm.sheep_manure_ready],"Feed in bag: %d" % farm.stock.locations.bag.feed]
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
		farm.TITLE_MENU:
			details=[farm.save_blocked if not farm.save_blocked.is_empty() else (farm.save_status if not farm.save_status.is_empty() else ("Local save available" if farm.save_available else "Welcome to Greenhill Farm"))]
			if not farm.save_blocked.is_empty(): details.append("Save preserved. Restore required content before playing.")
			if farm.session_active: rows.append({"text":"Resume farm","id":240,"ok":true})
			elif farm.save_available: rows.append({"text":"Continue saved game","id":230,"ok":true})
			rows.append({"text":"New game","id":231,"ok":farm.save_blocked.is_empty()})
			rows.append({"text":"Settings","id":233,"ok":true})
			rows.append({"text":"Controls","id":238,"ok":true})
			if farm.session_active: rows.append({"text":"Save now","id":239,"ok":true})
		farm.NEW_GAME_MENU:
			details=["Start over? Your current local save will be replaced."]
			rows=[{"text":"Start new farm","id":232,"ok":farm.save_blocked.is_empty()},{"text":"Cancel","id":234,"ok":true}]
		farm.SETTINGS_MENU:
			details=["Graphics: %s" % ("Standard" if farm.graphics_quality==1 else "Low (no shadows)"),"Sound: %d%%" % farm.sound_level]
			rows=[{"text":"Toggle graphics quality","id":235,"ok":true},{"text":"Change sound volume","id":236,"ok":true},{"text":"Back","id":234,"ok":true}]
		farm.HELP_MENU:
			details=["Move: WASD / arrows or touch joystick","Interact / pet: E or Space / USE","1: seeds | 2: water | 3: choose tool | 4: fertilizer | 5: pet | B/I: bag | V: camera","N: call next unpetted animal","Escape: close menu / pause","Autosave: local browser storage"]
			rows=[{"text":"Back","id":234,"ok":true}]
		0:
			details=["Gold: %d | Orders arrive tomorrow" % farm.gold,"Pending order value: %d gold" % farm.pending_order_value(),"Deliveries ready: %d items" % farm.delivery_item_count()]
			rows=[{"text":"Seeds","id":140,"ok":true},{"text":"Produce","id":812,"ok":true},{"text":"Animal supplies","id":141,"ok":true},{"text":"Animals","id":46,"ok":true},{"text":"Collect Delivery (%d)" % farm.delivery_item_count(),"id":142,"ok":farm.delivery_item_count()>0},{"text":"Order summary","id":143,"ok":true}]
			if farm.recovery_available(): rows.append({"text":farm.InventorySystem.relief_label(farm.day),"id":237,"ok":true})
		farm.ORDER_PRODUCE_MENU:
			details=["Gold: %d" % farm.gold,"Carrots ordered: %d | Wheat ordered: %d" % [farm.stock.locations.orders.carrots,farm.stock.locations.orders.wheat]]
			rows=[{"text":"Carrot | %d G each" % farm.produce_buy_price(0),"id":813,"ok":farm.gold>=farm.produce_buy_price(0) and not farm.merchant_pending},{"text":"Wheat | %d G each" % farm.produce_buy_price(1),"id":814,"ok":farm.gold>=farm.produce_buy_price(1) and not farm.merchant_pending},{"text":"Back","id":87,"ok":true}]
		farm.ORDER_SEEDS_MENU:
			details=["Gold: %d" % farm.gold]
			for entry in farm.TradeSystem.SEED_MENU:
				var key: String = entry[0]
				var name_text: String = farm.tr(farm.item_registry.by_key[key].name)
				var price: int = farm.TradeSystem.item_buy_price(farm,key)
				details.append("%s: %d | Ordered: %d" % [name_text,farm.bag_count(key),farm.stock.amount(farm,"orders",key)])
				rows.append({"text":"Order %s - %d G" % [name_text.to_lower(),price],"id":entry[1],"ok":farm.gold>=price and not farm.merchant_pending})
			rows.append({"text":"Back","id":87,"ok":true})
		farm.ORDER_SUPPLIES_MENU:
			details=["Gold: %d | Feed in bag: %d" % [farm.gold,farm.stock.locations.bag.feed],"Feed ordered: %d" % farm.stock.locations.orders.feed,"Pig medicine: %d in bag, %d ordered" % [farm.stock.locations.bag.pig_medicine,farm.stock.locations.orders.pig_medicine],"Poultry medicine: %d in bag, %d ordered" % [farm.stock.locations.bag.poultry_medicine,farm.stock.locations.orders.poultry_medicine]]
			for entry in farm.TradeSystem.SUPPLY_MENU:
				var key: String = entry[0]
				var price: int = farm.TradeSystem.item_buy_price(farm,key)
				var name_text: String = farm.tr(farm.item_registry.by_key[key].name)
				rows.append({"text":"%s - %d G" % ["Order feed" if key=="feed" else name_text,price],"id":entry[1],"ok":farm.gold>=price and not farm.merchant_pending})
			rows.append({"text":"Back","id":87,"ok":true})
		farm.ORDER_DELIVERIES_MENU:
			details=["Carrot seeds: %d" % farm.stock.locations.deliveries.seeds,"Wheat seeds: %d" % farm.stock.locations.deliveries.wheat_seeds,"Potato seeds: %d" % farm.stock.locations.deliveries.potato_seeds,"Cabbage seeds: %d" % farm.stock.locations.deliveries.cabbage_seeds,"Cucumber seeds: %d" % farm.stock.locations.deliveries.cucumber_seeds,"Strawberry seeds: %d" % farm.stock.locations.deliveries.strawberry_seeds,"Tomato seeds: %d" % farm.stock.locations.deliveries.tomato_seeds,"Pumpkin seeds: %d" % farm.stock.locations.deliveries.pumpkin_seeds,"Feed portions: %d" % farm.stock.locations.deliveries.feed,"Pig medicine: %d" % farm.stock.locations.deliveries.pig_medicine,"Poultry medicine: %d" % farm.stock.locations.deliveries.poultry_medicine,"Carrots: %d | Wheat: %d" % [farm.stock.locations.deliveries.carrots,farm.stock.locations.deliveries.wheat],"Cow medicine: %d" % farm.stock.locations.deliveries.cow_medicine,"Sheep medicine: %d" % farm.stock.locations.deliveries.sheep_medicine,"Animals arrive at their pens when the cart stops."]
			rows=[{"text":"Collect delivery","id":12,"ok":farm.delivery_item_count()>0},{"text":"Back","id":87,"ok":true}]
		farm.ORDER_SUMMARY_MENU:
			var counts = farm.pending_order_counts()
			details=["Today's orders | %d gold" % farm.pending_order_value()]
			for k in range(counts.size()):
				if counts[k]>0: details.append("%s: %d | %d gold" % [farm.ORDER_NAMES[k],counts[k],farm.order_paid_value(k,counts[k])])
			rows=[{"text":"Cancel pending items","id":144,"ok":farm.pending_order_value()>0},{"text":"Back","id":87,"ok":true}]
		farm.ORDER_CANCEL_MENU:
			var counts = farm.pending_order_counts()
			details=["Choose items to cancel. Full refund."]
			for k in range(counts.size()):
				if counts[k]>0: rows.append({"text":"%s (%d) - %d G paid" % [farm.ORDER_NAMES[k],counts[k],farm.order_paid_value(k,counts[k])],"id":170+k,"ok":not farm.merchant_pending})
			if rows.is_empty(): details.append("No pending orders.")
			rows.append({"text":"Back to summary","id":149,"ok":true})
		1:
			details=["Gold: %d" % farm.gold,"Pending shipment: %d gold" % (farm.shipment_value()+farm.animal_sale_value()),"Earnings ready: %d gold" % farm.cash_due,"Merchant: "+("On the way" if farm.merchant_pending else "Orders depart tomorrow") ]
			rows=[{"text":"Add products","id":145,"ok":not farm.merchant_pending},{"text":"Shipment summary","id":819,"ok":true},{"text":"Remove products","id":146,"ok":farm.shipment_value()>0 and not farm.merchant_pending},{"text":"Collect earnings","id":22,"ok":farm.cash_due>0}]
		farm.SHIP_SUMMARY_MENU:
			details=["Shipment total: %d G" % (farm.shipment_value()+farm.animal_sale_value()),"Prices: "+("Previous fixed prices" if farm.merchant_pending and farm.legacy_shipment_quote else farm.SeasonSystem.season_name(farm.day-1 if farm.merchant_pending else farm.day))]
			for key in farm.TradeSystem.shipment_summary_keys(farm):
				var count: int = farm.stock.amount(farm,"shipment",key)
				var item: Dictionary = farm.item_registry.by_key[key]
				if item.has("egg_grade") and count==0: continue
				var label: String = farm.EGG_NAMES[int(item.egg_grade)]+" eggs" if item.has("egg_grade") else farm.tr(item.name)
				details.append("%s: %d | %d G" % [label,count,count*farm.crop_sale_price(key,true)])
			rows=[{"text":"Remove products","id":146,"ok":farm.shipment_value()>0 and not farm.merchant_pending}]
			for kind in range(6):
				var records = farm.animal_records(kind)
				for index in range(records.size()):
					var record: Dictionary=records[index]
					if bool(record.get("for_sale",false)):
						rows.append({"text":"Cancel sale: %s | %d G" % [record.name,record.sale_price],"id":farm.CANCEL_ANIMAL_SALE_BASE+kind*64+index,"ok":not farm.merchant_pending})
			rows.append({"text":"Back","id":148,"ok":true})
		farm.SHIP_ADD_MENU:
			details=["Packed value: %d gold" % farm.shipment_value(),farm.SeasonSystem.label(farm.day),"Prices are fixed when the shipment is dispatched. Choose products from your bag."]
			for entry in farm.TradeSystem.SHIP_ADD_MENU:
				var key: String = entry[0]
				if key=="eggs":
					rows.append({"text":"Eggs (%d) - all grades" % farm.eggs if farm.quantity_all else "Eggs (%d) - choose grade" % farm.eggs,"id":entry[1],"ok":farm.eggs>0 and not farm.merchant_pending})
					continue
				var count: int = farm.bag_count(key)
				var item: Dictionary = farm.item_registry.by_key[key]
				rows.append({"text":"%s (%d) - %d G each" % [farm.tr(item.name),count,farm.crop_sale_price(key)],"id":entry[1],"ok":count>0 and not farm.merchant_pending})
			rows.append({"text":"Back","id":148,"ok":true})
		farm.SHIP_REMOVE_MENU:
			details=["Return packed products to your bag."]
			for entry in farm.TradeSystem.SHIP_REMOVE_MENU:
				var key: String = entry[0]
				var count: int = farm.shipping_eggs if key=="eggs" else farm.stock.amount(farm,"shipment",key)
				var name_text: String = "eggs" if key=="eggs" else farm.tr(farm.item_registry.by_key[key].name).to_lower()
				rows.append({"text":"Return %s (%d)" % [name_text,count],"id":entry[1],"ok":count>0 and not farm.merchant_pending})
			rows.append({"text":"Back","id":148,"ok":true})
		farm.SHIP_REMOVE_EGGS_MENU:
			details=["Choose egg grade to return."]
			for k in range(4): rows.append({"text":"%s (%d)" % [farm.EGG_NAMES[k],farm.egg_shipping[k]],"id":183+k,"ok":farm.egg_shipping[k]>0})
			rows.append({"text":"Back","id":146,"ok":true})
		farm.PIG_PEN_MENU:
			details=["Level %d | Places: %d/%d" % [farm.pig_pen_level,farm.pig_reserved_places(),farm.pig_capacity()],"Pigs: %d | Ordered: %d | Reserved births: %d" % [farm.pig_data.size(),farm.pending_pigs(),farm.pig_reserved_places()-farm.pig_data.size()-farm.pending_pigs()],"Fed: %d/%d | Water: %s" % [farm.pig_data.size()-farm.hungry_pigs(),farm.pig_data.size(),"Fresh" if farm.pig_watered else "Empty"]]
			rows=[{"text":"Feed & feeder upgrades","id":132,"ok":true},{"text":"Water trough","id":162,"ok":true},{"text":"Breed pigs","id":130,"ok":true},{"text":"Sell pigs","id":101,"ok":not farm.pig_data.is_empty()},{"text":"Collect fertilizer / truffles","id":135,"ok":true},{"text":"Animals","id":155,"ok":true}]
			if not farm.pen_built: rows.append({"text":"Build pig enclosure - %d G / %d days" % [farm.build_quote(2).x,farm.build_quote(2).y],"id":131,"ok":farm.can_begin_build(2)})
			elif farm.pig_pen_level<4: rows.append({"text":"Expand pen - %d gold" % farm.PIG_PEN_PRICES[farm.pig_pen_level-1],"id":131,"ok":farm.can_begin_build(6)})
		farm.PIG_WATER_MENU:
			details=["Water: %s" % ("Fresh" if farm.pig_watered else "Empty"),"Pigs: %d" % farm.pig_data.size()]
			rows=[{"text":"Fill water trough","id":100,"ok":not farm.pig_watered},{"text":"Back","id":102,"ok":true}]
		farm.ANIMAL_GROUP_MENU:
			details=["Choose an animal group."]
			rows=[{"text":"Hens (%d)" % farm.hens,"id":156,"ok":farm.hens>0},{"text":"Chicks (%d)" % farm.chick_data.size(),"id":157,"ok":not farm.chick_data.is_empty()},{"text":"Roosters (%d)" % farm.rooster_count,"id":158,"ok":farm.rooster_count>0},{"text":"Back","id":159,"ok":true}]
		farm.ANIMAL_LIST_MENU:
			var records = farm.animal_records(farm.animal_group)
			details=["Choose an animal to view or call.","Page %d/%d" % [farm.sale_page+1,maxi(1,ceili(float(records.size())/4.0))]]
			for k in range(farm.sale_page*4,mini(records.size(),farm.sale_page*4+4)):
				rows.append({"text":"%s | Trust %d%s" % [records[k].name,records[k].trust,(" | For sale" if bool(records[k].get("for_sale",false)) else "")+(" | "+farm.health_status(records[k]) if farm.animal_is_sick(records[k]) else "")+(" | %d cared days left" % (farm.LivestockRules.POULTRY.growth-farm.chick_ages[k]) if farm.animal_group==1 else "")],"id":190+k%4,"ok":true})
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
		farm.TOOLS_MENU:
			details=["Gold: %d" % farm.gold,"Upgrade each tool separately. Effects are immediate.","Hoe, watering can and sickle affect more nearby beds. Axe and pickaxe clear stronger debris."]
			for k in range(farm.TOOL_KEYS.size()):
				var tier = int(farm.get(farm.TOOL_KEYS[k]))
				var title_text = "%s | Lv %d/3" % [farm.TOOL_NAMES[k],tier]
				if tier<3:
					var price: int=farm.TOOL_PRICES[k][tier-1]
					rows.append({"text":title_text+" | Upgrade %d G" % price,"id":farm.TOOL_UPGRADE_BASE+k,"ok":farm.gold>=price})
				else: rows.append({"text":title_text+" | MAX","id":farm.TOOL_UPGRADE_BASE+k,"ok":false})
			rows.append({"text":"Milk Pail | Owned" if farm.milk_pail else "Buy Milk Pail | 150 G","id":1333,"ok":not farm.milk_pail and farm.gold>=150})
			rows.append({"text":"Shears | Owned" if farm.shears else "Buy Shears | 100 G","id":1433,"ok":not farm.shears and farm.gold>=100})
			rows.append({"text":"Back home","id":778,"ok":true})
		farm.CELLAR_MENU:
			details=["Stored %d / %d items | Backpack: %d / %d slots" % [farm.cellar_total(),farm.CELLAR_CAP,farm.bag_used(),farm.bag_capacity()],"Stored produce is protected from sales and animal feeding. No spoilage.","Choose quantity to store or take."]
			for k in range(farm.CELLAR_KEYS.size()):
				var key: String=farm.CELLAR_KEYS[k]
				rows.append({"text":"Store %s (%d in bag)" % [key,int(farm.get(key))],"id":farm.CELLAR_STORE_BASE+k,"ok":int(farm.get(key))>0 and farm.cellar_total()<farm.CELLAR_CAP})
				rows.append({"text":"Take %s (%d stored) | %d G each" % [key,int(farm.get("cellar_"+key)),farm.crop_sale_price(key)],"id":farm.CELLAR_TAKE_BASE+k,"ok":int(farm.get("cellar_"+key))>0 and farm.bag_room(key)>0})
			rows.append({"text":"Back home","id":778,"ok":true})
		farm.BAG_UPGRADE_MENU:
			details=["Backpack: %d / %d slots" % [farm.bag_used(),farm.bag_capacity()],"%d items per stack. Tools do not use slots." % farm.STACK_SIZE]
			if farm.bag_level<4: rows.append({"text":"Upgrade to %d slots | %d G" % [farm.BAG_CAPS[farm.bag_level],farm.BAG_PRICES[farm.bag_level-1]],"id":796,"ok":farm.gold>=farm.BAG_PRICES[farm.bag_level-1]})
			rows.append({"text":"Back to backpack","id":798,"ok":true})
		farm.PANTRY_MENU:
			details=["Stored %d / %d items" % [farm.pantry_total(),farm.PANTRY_CAPS[farm.house_level-1]],"Choose quantity, then deposit or withdraw."]
			for k in range(4):
				var key: String=["carrots","wheat","feed","seeds"][k]
				rows.append({"text":"Store %s (%d)" % [key,int(farm.get(key))],"id":780+k,"ok":int(farm.get(key))>0 and farm.pantry_total()<farm.PANTRY_CAPS[farm.house_level-1]})
				rows.append({"text":"Take %s (%d)" % [key,int(farm.get("pantry_"+key))],"id":784+k,"ok":int(farm.get("pantry_"+key))>0 and farm.bag_room(key)>0})
			rows.append({"text":"Back home","id":778,"ok":true})
		farm.MILL_MENU:
			details=["Wheat in bag: %d" % farm.stock.locations.bag.wheat,"1 wheat = 2 feed or 1 flour","Ready: %d feed | %d flour" % [farm.stock.locations.mill.feed,farm.stock.locations.mill.flour]]
			if farm.mill_pending>0: details.append("Grinding %s: %d wheat | %d s" % [farm.Production.output_name(farm.mill_kind),farm.mill_pending,ceili(farm.mill_seconds)])
			for job in farm.mill_queue: details.append("Queued: %s | %d wheat" % [farm.Production.output_name(int(job.kind)),int(job.count)])
			rows=[{"text":"Grind %d wheat into %d feed" % [mini(farm.stock.locations.bag.wheat,farm.quantity),mini(farm.stock.locations.bag.wheat,farm.quantity)*farm.FEED_PER_WHEAT],"id":95,"ok":farm.stock.locations.bag.wheat>0 and farm.mill_built and farm.mill_queue.size()<farm.MILL_QUEUE_LIMIT},{"text":"Grind %d wheat into %d flour" % [mini(farm.stock.locations.bag.wheat,farm.quantity),mini(farm.stock.locations.bag.wheat,farm.quantity)],"id":815,"ok":farm.stock.locations.bag.wheat>0 and farm.mill_built and farm.mill_queue.size()<farm.MILL_QUEUE_LIMIT}]
			if farm.stock.locations.mill.feed>0: rows.append({"text":"Collect feed (%d waiting)" % farm.stock.locations.mill.feed,"id":797,"ok":farm.bag_room("feed")>0})
			if farm.stock.locations.mill.flour>0: rows.append({"text":"Collect flour (%d waiting)" % farm.stock.locations.mill.flour,"id":816,"ok":farm.bag_room("flour")>0})
		farm.SOW_MENU:
			details=[farm.SeasonSystem.label(farm.day)+" | "+farm.WeatherSystem.weather_name(farm.weather),"Seasons: Sp = Spring, Su = Summer, Au = Autumn.","Choose what to plant on empty beds.","Carrots: 6 watered days, yield 3 (5 fertilized)","Wheat: 8 days, yield 8, no water or fertilizer","Potatoes: 10 watered days, yield 4 (6 fertilized)","Cabbages: 12 watered days, yield 1 (2 fertilized)","Cucumber: 10 days + 3 regrowth, 5 harvests, yield 4 (6 fertilized)","Strawberry: 12 days + 4 regrowth, 4 harvests, yield 4 (6 fertilized)","Tomato: 9 days + 3 regrowth, 4 harvests, yield 3 (5 fertilized)","Pumpkin: 14 watered days, 2 adjacent prepared plots, yield 1 (2 fertilized)"]
			rows=[{"text":"Carrot seeds (%d) | Sp/Su/Au" % farm.stock.locations.bag.seeds,"id":96,"ok":true},{"text":"Wheat seeds (%d) | Sp/Su" % farm.stock.locations.bag.wheat_seeds,"id":97,"ok":true},{"text":"Potato seeds (%d) | Sp/Su/Au" % farm.stock.locations.bag.potato_seeds,"id":1600,"ok":true},{"text":"Cabbage seeds (%d) | Sp/Au" % farm.stock.locations.bag.cabbage_seeds,"id":1601,"ok":true},{"text":"Cucumber seeds (%d) | Su" % farm.stock.locations.bag.cucumber_seeds,"id":1610,"ok":true},{"text":"Strawberry seeds (%d) | Sp/Su" % farm.stock.locations.bag.strawberry_seeds,"id":1611,"ok":true},{"text":"Tomato seeds (%d) | Su" % farm.stock.locations.bag.tomato_seeds,"id":1612,"ok":true},{"text":"Pumpkin (%d) | H | Su/Au" % farm.stock.locations.bag.pumpkin_seeds,"id":1630,"ok":true},{"text":"Pumpkin (%d) | V | Su/Au" % farm.stock.locations.bag.pumpkin_seeds,"id":1631,"ok":true}]
		farm.SHIP_EGGS_MENU:
			details=["Packed eggs value: %d gold" % farm.egg_value(farm.egg_shipping)]
			for i in range(4):
				rows.append({"text":"%s: %d | %d gold each" % [farm.EGG_NAMES[i],farm.egg_stock[i],farm.crop_sale_price("egg_%d" % i)],"id":90+i,"ok":farm.egg_stock[i]>0})
			rows.append({"text":"Back to shipping","id":94,"ok":true})
		2:
			details=[farm.SeasonSystem.label(farm.day)+" | "+farm.WeatherSystem.weather_name(farm.weather),"Home %d: %s | %d rooms" % [farm.house_level,farm.HOUSE_NAMES[farm.house_level-1],farm.HomeLayout.room_names(farm.house_level).size()],"Sleep to grow crops and advance construction. Crews: %d/2" % farm.construction_jobs.size(),"Crops and eggs update at dawn; trade settles when the merchant arrives."]
			rows=[{"text":"Leave home" if farm.inside_home else "Enter home","id":1700,"ok":true},{"text":"Sleep until tomorrow","id":30,"ok":not farm.merchant_pending},{"text":"Build & expand","id":769,"ok":true}]
			if not farm.daily_care_unlocked: rows.append({"text":"Unlock Daily Check | %d G" % farm.DAILY_CARE_PRICE,"id":808,"ok":farm.gold>=farm.DAILY_CARE_PRICE})
			rows.append({"text":"Tools & upgrades","id":772,"ok":true})
			rows.append({"text":"Resource Chest","id":1500,"ok":true})
			if farm.house_level>=2: rows.append({"text":"Pantry","id":777,"ok":true})
			if farm.cellar_built: rows.append({"text":"Root Cellar","id":794,"ok":true})
		3:
			details=["Level %d | Places: %d/%d" % [farm.coop_level,farm.reserved_places(),farm.coop_capacity()],"Fed: %d/%d | Water: %d/%d" % [farm.total_fed(),farm.flock_size(),farm.total_drunk(),farm.flock_size()],"Eggs: %d | For sale: %d animals" % [farm.nest_eggs,farm.animal_sale_count()]]
			rows=[{"text":"Feed & feeder upgrades","id":150,"ok":true},{"text":"Water trough","id":151,"ok":true},{"text":"Eggs & incubation","id":152,"ok":true},{"text":"Animals","id":154,"ok":true},{"text":"Sell birds","id":42,"ok":farm.flock_size()>0}]
			if farm.coop_level<4: rows.append({"text":"Expand coop - %d gold" % farm.COOP_PRICES[farm.coop_level-1],"id":52,"ok":farm.can_begin_build(5)})
		farm.COOP_PRODUCTS_MENU:
			details=["Eggs: %d/%d | Fertile: %d" % [farm.nest_eggs,farm.nest_storage_capacity(),farm.fertile_eggs],"Incubation slots: %d/%d" % [farm.incubating.size(),farm.incubation_capacity()]]
			if farm.nest_eggs>=farm.nest_storage_capacity(): details.append("Nest storage full. Collect eggs to resume laying.")
			rows=[{"text":"Incubate fertile egg (3 days)","id":41,"ok":farm.incubatable_egg_index()>=0},{"text":"Collect eggs (as many as fit)","id":40,"ok":farm.nest_eggs>0},{"text":"Back","id":153,"ok":true}]
		4:
			details=["Level %d | Bag: %d portions" % [farm.feeder_level,farm.stock.locations.bag.feed],"Fed today: %d/%d" % [farm.total_fed(),farm.flock_size()],"Stored: %d/%d portions" % [farm.stored_feed,farm.feeder_capacity()],"Daily refill only" if farm.feeder_level==1 else "Auto feeds each morning"]
			rows=[{"text":"Add %d portions" % farm.refill_amount(),"id":50,"ok":farm.refill_amount()>0}]
			if farm.feeder_level<3: rows.append({"text":"Upgrade feeder - %d gold" % farm.FEEDER_PRICES[farm.feeder_level-1],"id":51,"ok":farm.can_begin_build(7)})
			rows.append({"text":"Back","id":153,"ok":true})
		5:
			details=["Water: "+("Fresh" if farm.watered else "Empty"),"Drank today: %d/%d" % [farm.total_drunk(),farm.flock_size()],"Refill once every morning."]
			rows=[{"text":"Fill water trough","id":60,"ok":not farm.watered},{"text":"Back","id":153,"ok":true}]
		6:
			details=["Gold: %d" % farm.gold,"Seeds: %d    Carrots: %d" % [farm.stock.locations.bag.seeds,farm.stock.locations.bag.carrots],"Feed: %d    Eggs: %d" % [farm.stock.locations.bag.feed,farm.eggs],"Visit the mailbox to order supplies.","Visit the shipping crate to sell.","Sleep at the house to advance the day."]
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
					for k in range(4): rows.append({"text":"%s | %d G" % [farm.ORDER_NAMES[15+k],farm.ORDER_PRICES[15+k]],"id":1320+k,"ok":farm.can_order_cow(k)})
				3:
					details.append("Sheep places: %d/%d | Pending: %d" % [farm.sheep_reserved_places(),farm.sheep_capacity(),farm.sheep_pending()])
					if farm.sheep_level==0: details.append("Build a sheep barn to unlock sheep.")
					elif farm.sheep_reserved_places()>=farm.sheep_capacity(): details.append("Sheep barn is full.")
					for k in range(4): rows.append({"text":"%s | %d G" % [farm.ORDER_NAMES[20+k],farm.ORDER_PRICES[20+k]],"id":1420+k,"ok":farm.can_order_sheep(k)})
				_:
					rows=[{"text":"Poultry" if farm.coop_built else "Poultry (locked)","id":1530,"ok":true},{"text":"Pigs" if farm.pen_built else "Pigs (locked)","id":1531,"ok":true},{"text":"Cattle" if farm.cow_level>0 else "Cattle (locked)","id":1532,"ok":true},{"text":"Sheep" if farm.sheep_level>0 else "Sheep (locked)","id":1533,"ok":true}]
			if farm.order_animal_group>=0: rows.append({"text":"Back to animal types","id":1534,"ok":true})
			else: rows.append({"text":"Back to orders","id":87,"ok":true})
		farm.SELL_MENU:
			details=["Select a bird type to sell."]
			rows=[{"text":"Hens (%d)" % farm.hens,"id":47,"ok":farm.hens>0},{"text":"Chicks (%d)" % farm.chick_ages.size(),"id":48,"ok":not farm.chick_ages.is_empty()},{"text":"Roosters (%d)" % farm.rooster_count,"id":49,"ok":farm.rooster_count>0},{"text":"Back to coop","id":84,"ok":true}]
		farm.SELL_HENS,farm.SELL_CHICKS,farm.SELL_ROOSTERS:
			var count = farm.sale_count()
			var price: int = farm.BIRD_SALE_PRICES[farm.menu-farm.SELL_HENS]
			var kind = "Hen" if farm.menu==farm.SELL_HENS else ("Chick" if farm.menu==farm.SELL_CHICKS else "Rooster")
			details=["Choose an individual bird.", "Price: %d gold | Page %d/%d" % [price,farm.sale_page+1,maxi(1,ceili(float(count)/4.0))]]
			for i in range(farm.sale_page*4,mini(count,farm.sale_page*4+4)):
				var extra = ""
				if farm.menu==farm.SELL_HENS:
					extra=" | Trust %d" % int(farm.hen_data[i].trust)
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
				details=["%s | %s" % [farm.sheep_type(record),"Male" if bool(record.male) else "Female"],"Trust: %d/10" % int(record.trust),farm.care_line(kind,i),"Growth: %d/6 cared days" % int(record.growth),"Sale price: %d G" % farm.LivestockRules.sale_price("sheep",record)]
				rows=[{"text":"Pet","id":70,"ok":not bool(record.petted)},{"text":"Rename","id":73,"ok":true},{"text":"Cancel sale" if bool(record.get("for_sale",false)) else "Sell","id":1438,"ok":not farm.merchant_pending and int(record.pregnancy)==0}]
				if not adult: details.append("Adult in %d cared days" % maxi(0,int(farm.LivestockRules.SPECIES.sheep.growth)-int(record.growth)))
				if adult:
					details.append("Wool: %d/3 | %s" % [int(record.wool_days),"Shears owned" if farm.shears else "Buy Shears in Tools"])
					var amount = farm.LivestockRules.yield_for_trust(int(record.trust))
					rows.append({"text":"Shear (%d wool)" % amount,"id":1434,"ok":farm.shears and not farm.animal_is_sick(record) and int(record.wool_days)==3 and farm.bag_room("wool")>=amount})
					if not bool(record.male):
						details.append("Pregnancy: %d days | Recovery: %d days" % [int(record.pregnancy),int(record.recovery)])
						details.append(farm.LivestockRules.breeding_blockers("sheep",farm.sheep_data,i,farm.sheep_watered,farm.sheep_capacity()-farm.sheep_reserved_places(),2))
						rows.append({"text":"Breed","id":1437,"ok":farm.sheep_breed_ready(i)})
			elif not record.is_empty() and kind==farm.COW_KIND:
				var adult = farm.LivestockRules.adult("cow",record)
				details=["%s | %s" % [("Bull" if bool(record.male) else "Cow") if adult else "Calf","Male" if bool(record.male) else "Female"],"Trust: %d/10" % int(record.trust),farm.care_line(kind,i),"Growth: %d/8 cared days" % int(record.growth),"Sale price: %d G" % farm.LivestockRules.sale_price("cow",record)]
				rows=[{"text":"Pet","id":70,"ok":not bool(record.petted)},{"text":"Rename","id":73,"ok":true},{"text":"Cancel sale" if bool(record.get("for_sale",false)) else "Sell","id":1338,"ok":not farm.merchant_pending and int(record.pregnancy)==0}]
				if not adult: details.append("Adult in %d cared days" % maxi(0,int(farm.LivestockRules.SPECIES.cow.growth)-int(record.growth)))
				if adult and not bool(record.male):
					details.append("Pregnancy: %d days | Recovery: %d days" % [int(record.pregnancy),int(record.recovery)])
					details.append("Milk ready: %d | %s" % [0 if farm.animal_is_sick(record) else int(record.milk_ready),"Pail owned" if farm.milk_pail else "Buy Milk Pail in Tools"])
					rows.append({"text":"Collect Milk (%d)" % int(record.milk_ready),"id":1334,"ok":farm.milk_pail and not farm.animal_is_sick(record) and int(record.milk_ready)>0 and farm.bag_room("milk")>0})
					details.append(farm.LivestockRules.breeding_blockers("cow",farm.cow_data,i,farm.cow_watered,farm.cow_capacity()-farm.cow_reserved_places(),1))
					rows.append({"text":"Breed","id":1337,"ok":farm.cow_breed_ready(i)})
			elif not record.is_empty() and kind==3:
				details=["%s | %s" % [("Boar" if bool(record.male) else "Sow") if int(record.growth)>=farm.PIG_GROWTH else "Piglet","Male" if bool(record.male) else "Female"],"Age: %d days" % int(record.age),"Trust: %d/10" % int(record.trust),"Fed: %s | Water: %s" % ["Yes" if bool(record.fed) else "No","Yes" if farm.pig_watered else "No"],"Petted today: %s" % ("Yes" if bool(record.petted) else "No"),"Growth: %d/%d cared days" % [mini(farm.PIG_GROWTH,int(record.growth)),farm.PIG_GROWTH]]
				if int(record.growth)<farm.PIG_GROWTH: details.append("Adult in %d cared days" % (farm.PIG_GROWTH-int(record.growth)))
				if int(record.growth)>=farm.PIG_GROWTH:
					details[5]="Sale: %d gold" % farm.pig_sale_price(i) if not bool(record.protected) else "Part of the family"
					if not bool(record.male):
						details.append("Pregnancy: %d days left | Born: %d" % [int(record.pregnancy),int(record.lifetime_piglets)] if int(record.pregnancy)>0 else "Recovery: %d | Born: %d" % [int(record.recovery),int(record.lifetime_piglets)])
				rows=[{"text":"Pet","id":70,"ok":not bool(record.petted)}]
				if not bool(record.get("protected",false)):
					rows.append({"text":"Rename","id":73,"ok":true})
			elif not record.is_empty():
				var sex = "Female" if kind==0 or (kind==1 and not farm.chick_male[i]) else "Male"
				var fed_today: bool=[i<farm.fed,i<farm.fed_chicks,i<farm.fed_roosters][kind]
				var drank_today: bool=[i<farm.drunk_hens,i<farm.drunk_chicks,i<farm.drunk_roosters][kind]
				details=["%s | %s" % [["Hen","Chick","Rooster"][kind],sex],"Age: %d days" % int(record.age),"Trust: %d/10" % int(record.trust),"Fed: %s | Water: %s" % ["Yes" if fed_today else "No","Yes" if drank_today else "No"],"Petted today: %s" % ("Yes" if bool(record.petted) else "No")]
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
			details.append("Health: "+farm.health_status(record))
			if farm.animal_is_sick(record):
				var medicine = farm.medicine_key(farm.bird_kind())
				if int(record.get("treatment_days",0))==0: rows.append({"text":"Give medicine (%d available)" % int(farm.get(medicine)),"id":811,"ok":int(farm.get(medicine))>0})
			rows.append({"text":"Call to me","id":161,"ok":true})
			if farm.bird_kind() in [farm.COW_KIND,farm.SHEEP_KIND]: rows.append({"text":"Back to barn","id":1580,"ok":true})
			else: rows.append({"text":"Back to animals","id":1581,"ok":true})
	# Persistent husbandry tabs reduce long lists while retaining existing actions.
	if farm.menu in [0,1,farm.ORDER_PRODUCE_MENU,farm.ORDER_SEEDS_MENU,farm.ORDER_SUPPLIES_MENU,farm.ORDER_BIRDS,farm.ORDER_DELIVERIES_MENU,farm.ORDER_SUMMARY_MENU,farm.ORDER_CANCEL_MENU,farm.SHIP_SUMMARY_MENU,farm.SHIP_ADD_MENU,farm.SHIP_REMOVE_MENU,farm.SHIP_EGGS_MENU,farm.SHIP_REMOVE_EGGS_MENU] and farm.merchant_pending:
		details.push_front("Merchant on the way. New trade unlocks on arrival.")
		for row in rows:
			var action: int=row.id
			if action in [10,11,13,20,23,43,44,45,98,138,804,805,806,807,809,810,813,814,817,818,144,146,145] or action in [90,91,92,93] or (farm.menu==farm.ORDER_CANCEL_MENU and action>=170 and action<170+farm.ORDER_NAMES.size()) or (farm.menu in [farm.SHIP_REMOVE_MENU,farm.SHIP_REMOVE_EGGS_MENU] and action>=180 and action<=186): row.ok=false
	if farm.menu in [3,farm.PIG_PEN_MENU,4,farm.PIG_FEED_MENU]:
		var site = 2 if farm.menu in [farm.PIG_PEN_MENU,farm.PIG_FEED_MENU] else 1
		for job in farm.construction_jobs:
			if farm.construction_site(int(job.kind))==site: details.append("%s | %s" % [farm.BUILD_NAMES[int(job.kind)],farm.build_status(job)])
	if farm.menu in [3,farm.PIG_PEN_MENU,farm.COW_LEDGER,farm.SHEEP_LEDGER] and farm.husbandry_tab==farm.PET_LIST_TAB:
		var remaining = farm.daily_check_entries(farm.menu,false)
		var completed = farm.daily_check_entries(farm.menu,true)
		var total = remaining.size()+completed.size()
		details=[]
		rows=[]
		rows.append({"text":"Call next","id":farm.PET_CALL_NEXT,"ok":not farm.petting_entries(farm.menu,false).is_empty()})
		rows.append({"text":"Needs care (%d)" % remaining.size(),"id":-10,"ok":false,"section":true})
		for entry in remaining:
			var record = farm.bird_record(entry.x,entry.y)
			rows.append({"text":"%s | %s" % [record.name,farm.care_line(entry.x,entry.y)],"id":1540+(entry.x-4)*20+entry.y if entry.x>=4 else farm.PET_CALL_BASE+entry.x*64+entry.y,"ok":not bool(record.petted)})
		rows.append({"text":"Fully cared (%d)" % completed.size(),"id":-11,"ok":false,"section":true})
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
				for row in rows:
					if int(row.id) in care_ids: filtered.append(row)
			1:
				details=[]
				filtered=Livestock.animal_rows(farm,farm.menu,farm.livestock_filter)
				if filtered.is_empty(): details.append("No animals in this category.")
				for row in rows:
					if int(row.id) in animal_actions: filtered.append(row)
			2:
				for row in rows:
					if int(row.id) in product_ids: filtered.append(row)
				if farm.menu in [farm.COW_LEDGER,farm.SHEEP_LEDGER]:
					var is_cow: bool=farm.menu==farm.COW_LEDGER
					details=["Collect fertilizer here. Select an animal to collect %s." % ("milk" if is_cow else "wool")]
					var records: Array=farm.animal_records(farm.COW_KIND if is_cow else farm.SHEEP_KIND)
					for i in range(records.size()):
						var record: Dictionary=records[i]
						var amount: int=int(record.milk_ready) if is_cow else (farm.LivestockRules.yield_for_trust(int(record.trust)) if int(record.wool_days)==3 else 0)
						if amount>0: filtered.append({"text":"%s | %d %s" % [record.name,amount,"milk" if is_cow else "wool"],"id":(1350 if is_cow else 1450)+i,"ok":not farm.animal_is_sick(record)})
					if filtered.size()<=1: details.append("No milk or wool ready.")
			Livestock.UPGRADE_TAB:
				details=["Building and feeder upgrades use the existing construction rules."]
				for row in rows:
					if int(row.id) in upgrade_ids: filtered.append(row)
				# Poultry and pig feeder upgrade actions remain in their existing supplies screens.
				if farm.menu==3: filtered.append({"text":"Feeder upgrades","id":150,"ok":true})
				elif farm.menu==farm.PIG_PEN_MENU: filtered.append({"text":"Feeder upgrades","id":132,"ok":true})
				if filtered.is_empty(): details.append("Maximum level reached.")
		rows=filtered
	var livestock_top: float=50*m
	if Livestock.is_ledger(farm,farm.menu):
		var count: Vector4i=Livestock.counts(farm,farm.menu)
		var bar_rect:=Rect2(origin+Vector2(12*m,48*m),Vector2(w-24*m,29*m))
		farm.rounded_panel(bar_rect,Style.CARD,Style.EDGE,int(6*m))
		var summary_text: String="Level %d | Animals %d/%d | Reserved +%d" % [count.w,count.x,count.z,maxi(0,count.y-count.x)]
		farm.draw_string(farm.font,bar_rect.position+Vector2(6*m,14*m),summary_text,HORIZONTAL_ALIGNMENT_LEFT,bar_rect.size.x-12*m,int(13*m),Style.INK)
		var meter:=Rect2(bar_rect.position+Vector2(6*m,19*m),Vector2(bar_rect.size.x-12*m,5*m))
		farm.rounded_panel(meter,Style.MUTED,Color.TRANSPARENT,2,0)
		if count.z>0 and count.x>0:
			meter.size.x*=clampf(float(count.x)/float(count.z),0.0,1.0)
			farm.rounded_panel(meter,Style.PRIMARY,Color.TRANSPARENT,2,0)
		var tab_w: float=(w-24*m)/5.0
		for k in range(5):
			var rect:=Rect2(origin+Vector2(12*m+float(k)*tab_w,81*m),Vector2(tab_w-3*m,35*m))
			farm.draw_modern_tab(rect,["Supplies","Animals","Products","Daily Check","Upgrades"][k],Livestock.UPGRADES_ACTION if k==4 else 241+k,k==farm.husbandry_tab)
		livestock_top=120*m
		if farm.husbandry_tab==1:
			var filter_names: Array[String]=Livestock.count_labels(farm,farm.menu)
			var filter_w: float=(w-24*m)/4.0
			for k in range(4):
				var rect:=Rect2(origin+Vector2(12*m+float(k)*filter_w,120*m),Vector2(filter_w-3*m,35*m))
				var active: bool=k==farm.livestock_filter
				farm.rounded_panel(rect,Style.PRIMARY if active else Style.CARD,Style.EDGE,int(6*m))
				var label_size: int=mini(int(14*m),maxi(10,int(rect.size.x/(float(filter_names[k].length())*.56+1))))
				farm.draw_string(farm.font,rect.position+Vector2(2*m,22*m),filter_names[k],HORIZONTAL_ALIGNMENT_CENTER,rect.size.x-4*m,label_size,Style.LIGHT if active else Style.INK)
				farm.menu_buttons.append({"rect":rect,"action":Livestock.FILTER_BASE-k})
			livestock_top=160*m
	# Keep Back in the header on every content page; remove the duplicate bottom row.
	for k in range(rows.size()-1,-1,-1):
		if str(rows[k].text).begins_with("Back"):
			farm.menu_button(Rect2(origin+Vector2(w-88*m,7*m),Vector2(37,34)*m),"",int(rows[k].id))
			rows.remove_at(k)
			break
	# Build pages of readable blocks. Never compress buttons to fit a crowded menu.
	var blocks: Array[Dictionary]=[]
	var detail_size = maxi(15,int(18*m))
	var line_h = 23*m
	for k in range(details.size()):
		var lines = farm.menu_wrap(details[k],w-52*m,detail_size)
		var hearts = farm.bird_kind()>=0 and details[k].begins_with("Trust:")
		blocks.append({"kind":"detail","lines":lines,"index":k,"hearts":hearts,"height":maxf(line_h,float(lines.size())*line_h)+(20*m if hearts else 0.0)})
	if qty_needed:
		pass
	for row in rows:
		var button_width = w-24*m
		var inset = 44*m if not farm.menu_action_icon(int(row.id)).is_empty() else 14*m
		var lines = farm.menu_wrap(str(row.text),button_width-inset-8*m,maxi(15,int(19*m)))
		var section: bool=row.get("section",false)
		blocks.append({"kind":"section" if section else "button","row":row,"lines":lines,"height":29*m if section else maxf(44*m,float(lines.size())*24*m+12*m)})
	var pages: Array[Array]=[[]]
	var top: float=livestock_top
	if farm.menu in [3,farm.PIG_PEN_MENU,farm.COW_LEDGER,farm.SHEEP_LEDGER] and farm.husbandry_tab==farm.PET_LIST_TAB:
		var total = farm.daily_check_entries(farm.menu,true).size()+farm.daily_check_entries(farm.menu,false).size()
		var done = farm.daily_check_entries(farm.menu,true).size()
		var summary = Rect2(origin+Vector2(12*m,120*m),Vector2(w-24*m,42*m))
		farm.rounded_panel(summary,Color("#f9e9c5"),farm.COZY_EDGE,int(8*m))
		farm.draw_string(farm.font,summary.position+Vector2(10*m,17*m),"Fully cared   %d/%d" % [done,total],HORIZONTAL_ALIGNMENT_LEFT,summary.size.x-20*m,int(15*m),farm.COZY_INK)
		var bar = Rect2(summary.position+Vector2(10*m,25*m),Vector2(summary.size.x-20*m,8*m))
		farm.rounded_panel(bar,Color("#d1ba8a"),Color.TRANSPARENT,int(4*m),0)
		if done>0 and total>0:
			bar.size.x*=float(done)/float(total)
			farm.rounded_panel(bar,Color("#7fa75c"),Color.TRANSPARENT,int(4*m),0)
		top=168*m
	var capacity = maxf(45*m,h-top-67*m-(46*m if qty_needed else 0.0))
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
		farm.menu_button(Rect2(Vector2(origin.x+12*m,y+2*m),Vector2(48,39)*m),"-",-2)
		farm.draw_string(farm.font,Vector2(origin.x+70*m,y+29*m),"Qty: All" if farm.quantity_all else "Qty: %d" % farm.quantity,HORIZONTAL_ALIGNMENT_LEFT,w-200*m if farm.menu in [farm.SHIP_ADD_MENU,farm.SHIP_EGGS_MENU,farm.RESOURCE_CHEST_MENU] else w-135*m,int(20*m),farm.COZY_INK)
		if farm.menu in [farm.SHIP_ADD_MENU,farm.SHIP_EGGS_MENU,farm.RESOURCE_CHEST_MENU]:
			farm.menu_button(Rect2(Vector2(origin.x+w-125*m,y+2*m),Vector2(58,39)*m),"All",-6)
		farm.menu_button(Rect2(Vector2(origin.x+w-60*m,y+2*m),Vector2(48,39)*m),"+",-3)
		y+=46*m
	for block in pages[farm.menu_content_page]:
		var bh: float=block.height
		match str(block.kind):
			"detail":
				farm.rounded_panel(Rect2(Vector2(origin.x+12*m,y),Vector2(w-24*m,bh-2*m)),Style.CARD,Color.TRANSPARENT,int(6*m),0)
				farm.icon_at(farm.menu_detail_icon(int(block.index)),Vector2(origin.x+22*m,y+11*m),21*m)
				var lines: Array=block.lines
				for k in range(lines.size()):
					farm.draw_string(farm.font,Vector2(origin.x+37*m,y+18*m+float(k)*line_h),str(lines[k]),HORIZONTAL_ALIGNMENT_LEFT,w-49*m,detail_size,farm.COZY_INK)
				if bool(block.hearts):
					var trust: int=farm.bird_record(farm.bird_kind(),farm.bird_index()).get("trust",0)
					for k in range(10):
						farm.icon_at("heart",Vector2(origin.x+45*m+float(k)*18*m,y+float(lines.size())*line_h+9*m),16*m,k>=trust)
			"qty":
				farm.menu_button(Rect2(Vector2(origin.x+12*m,y+2*m),Vector2(48,39)*m),"-",-2)
				farm.draw_string(farm.font,Vector2(origin.x+70*m,y+29*m),"Qty: %d" % farm.quantity,HORIZONTAL_ALIGNMENT_LEFT,-1,int(20*m),farm.COZY_INK)
				farm.menu_button(Rect2(Vector2(origin.x+w-60*m,y+2*m),Vector2(48,39)*m),"+",-3)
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
					farm.menu_button(rect,"",int(row.id),bool(row.ok))
					var inset = 44*m if not farm.menu_action_icon(int(row.id)).is_empty() else 9*m
					var color = farm.modern_button_color(bool(row.ok),int(row.id))
					for k in range(lines.size()):
						farm.draw_string(farm.font,rect.position+Vector2(inset,22*m+float(k)*24*m),str(lines[k]),HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-inset-5*m,maxi(15,int(19*m)),color)
		y+=bh
	var footer_y = h-(48 if farm.menu_content_pages>1 else 12)*m
	var notice_lines = farm.menu_wrap(farm.notice,w-32*m,int(13*m))
	if not notice_lines.is_empty() and farm.notice!=farm.menu_open_notice:
		farm.rounded_panel(Rect2(origin+Vector2(10*m,footer_y-17*m),Vector2(w-20*m,22*m)),Style.CARD,Style.EDGE,int(6*m),0)
		farm.draw_string(farm.font,origin+Vector2(16*m,footer_y),notice_lines[0]+("..." if notice_lines.size()>1 else ""),HORIZONTAL_ALIGNMENT_LEFT,w-32*m,int(13*m),farm.COZY_INK)
	farm.draw_menu_pagination(origin,w,h)


static func draw_shop(farm: Node,origin: Vector2,w: float,h: float) -> void:
	var m: float=farm.menu_ui
	var buying: bool=ShopCards.ordering(farm)
	var back: int=87 if buying else 148
	farm.menu_button(Rect2(origin+Vector2(w-88*m,7*m),Vector2(37,34)*m),"",back)
	var summary: String="%d G" % farm.gold if buying else "%d G packed" % farm.shipment_value()
	farm.icon_at("coin",origin+Vector2(25*m,72*m),25*m)
	farm.draw_string(farm.font,origin+Vector2(42*m,79*m),summary,HORIZONTAL_ALIGNMENT_LEFT,w-235*m,int(20*m),Style.INK)
	var show_all: bool=farm.menu==farm.SHIP_ADD_MENU
	var right: float=origin.x+w-12*m
	if show_all:
		farm.menu_button(Rect2(Vector2(right-48*m,origin.y+53*m),Vector2(48,40)*m),"All",-6)
		right-=54*m
	farm.menu_button(Rect2(Vector2(right-43*m,origin.y+53*m),Vector2(43,40)*m),"+",-3)
	farm.draw_string(farm.font,Vector2(right-105*m,origin.y+79*m),"All" if farm.quantity_all else str(farm.quantity),HORIZONTAL_ALIGNMENT_CENTER,62*m,int(20*m),Style.INK)
	farm.menu_button(Rect2(Vector2(right-148*m,origin.y+53*m),Vector2(43,40)*m),"-",-2)
	farm.menu_content_pages=1
	farm.menu_content_page=0
	var list_rect:=Rect2(origin+Vector2(12*m,102*m),Vector2(w-24*m,maxf(30*m,h-136*m)))
	farm.shop_panel.sync(list_rect,m)
	var footer: String="Delivery tomorrow" if buying else ("Choose products to pack" if farm.menu==farm.SHIP_ADD_MENU else "Return products to your bag")
	if farm.merchant_pending: footer="Merchant on the way"
	elif farm.notice!=farm.menu_open_notice: footer=farm.notice
	farm.draw_string(farm.font,origin+Vector2(12*m,h-12*m),footer,HORIZONTAL_ALIGNMENT_CENTER,w-24*m,int(13*m),Style.INK)
