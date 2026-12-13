extends RefCounted
const Layout = preload("res://UI/FarmLayout.gd")
const Style = preload("res://UI/CozyStyle.gd")
# Presentation/input adapter. All draw calls target the existing Farm CanvasItem.
# Gameplay operations remain in the Farm facade and domain systems.

static func label_at(farm: Node, text: String,at: Vector2,size: float=14.0,color: Color=Color("#fff2cf")) -> void:
	farm.draw_string(farm.font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,int(size*farm.ui),color)

static func draw_station_tag(farm: Node, label: String,at: Vector2,icon_key: String="") -> void:
	var size = int(10*farm.ui)
	var extra = 17*farm.ui if not icon_key.is_empty() else 0.0
	var width = 28*farm.ui if label.is_empty() else farm.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+14*farm.ui+extra
	var rect = Rect2(Vector2(clampf(at.x-width*.5,4*farm.ui,farm.screen.x-width-4*farm.ui),at.y-39*farm.ui),Vector2(width,21*farm.ui))
	farm.rounded_panel(rect,Color(.98,.89,.73,.96),Style.EDGE,int(6*farm.ui),1)
	if not icon_key.is_empty():
		farm.icon_at(icon_key,rect.get_center() if label.is_empty() else rect.position+Vector2(12,10)*farm.ui,19*farm.ui if label.is_empty() else 16*farm.ui)
	farm.draw_string(farm.font,rect.position+Vector2(7*farm.ui+extra,14*farm.ui),label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,farm.COZY_INK)

static func draw_plot_target(farm: Node, index: int) -> void:
	if index<0 or index>=farm.plots.size() or not is_instance_valid(farm.scene_3d): return
	var uv: Vector2=farm.plots[index].uv
	var corners = PackedVector2Array()
	for shift in [Vector2(.04,.04),Vector2(.96,.04),Vector2(.96,.96),Vector2(.04,.96),Vector2(.04,.04)]:
		corners.append(farm.scene_3d.grid_to_screen(uv+shift))
	farm.draw_polyline(corners,Color("#263f31"),4*farm.ui,true)
	farm.draw_polyline(corners,Color("#fff0a0"),2*farm.ui,true)

static func precipitation_count(farm: Node) -> int:
	if farm.weather==farm.WeatherSystem.RAINY: return 90 if farm.graphics_quality>0 else 38
	if farm.weather==farm.WeatherSystem.SNOWY: return 65 if farm.graphics_quality>0 else 26
	return 0

static func draw_precipitation(farm: Node) -> void:
	var count: int=farm.precipitation_count()
	if count==0 or farm.screen.x<=0 or farm.screen.y<=0: return
	var raining: bool=farm.weather==farm.WeatherSystem.RAINY
	var t: float=farm.clock
	for i in range(count):
		var seed: float=float(i)
		var x: float=fposmod(seed*137.31+(t*34.0 if raining else sin(t*.9+seed)*18.0),farm.screen.x+24.0)-12.0
		var speed: float=(340.0+fposmod(seed*19.7,140.0)) if raining else (26.0+fposmod(seed*11.3,36.0))
		var y: float=fposmod(seed*89.73+t*speed,farm.screen.y+40.0)-20.0
		var at=Vector2(x,y)
		if raining:
			farm.draw_line(at,at+Vector2(-3.5,13.0)*farm.ui,Color(.70,.83,.97,.48),maxf(1.0,farm.ui),true)
		else:
			farm.draw_circle(at,(1.2+fposmod(seed*.37,1.4))*farm.ui,Color(.98,.99,1.0,.88),true,-1.0,true)

static func draw_hud(farm: Node) -> void:
	if farm.font==null:
		return
	if farm.menu>=0:
		farm.draw_menu()
		return
	if not farm.pair_signals.is_empty(): draw_pair_signals(farm)
	if farm.inside_home:
		draw_home(farm)
		return
	# Tint the world only; controls and text retain their daytime contrast.
	var dusk = clampf((farm.day_elapsed-farm.EVENING_AT)/30.0,0.0,1.0)
	if dusk>0.0:
		farm.draw_rect(Rect2(Vector2.ZERO,farm.screen),Color(.08,.14,.30,.24*dusk))
	# Native 3D world is rendered by Camera3D. Canvas only draws the HUD.
	if farm.menu<0 and is_instance_valid(farm.scene_3d):
		var highlighted: int=farm.work_index if farm.work_index>=0 else farm.resolve_use_target().y
		farm.draw_plot_target(highlighted)
		if highlighted>=0 and highlighted<farm.plots.size():
			var second: int = int(farm.plots[highlighted].get("crop_partner",-1))
			if farm.mode==0 and farm.selected_crop=="pumpkin" and int(farm.plots[highlighted].age)<0:
				second=farm.CropSystem.pumpkin_partner(farm,highlighted)
			farm.draw_plot_target(second)
	if farm.menu<0 and is_instance_valid(farm.scene_3d) and farm.harvest_feedback_plot>=0 and farm.harvest_feedback_plot<farm.plots.size() and farm.clock<farm.harvest_feedback_until:
		var uv: Vector2=farm.plots[farm.harvest_feedback_plot].uv+Vector2(.5,.5)
		var point: Vector2=farm.scene_3d.grid_to_screen(uv)
		var feedback_size = maxi(15,int(17*farm.ui))
		var feedback_width = farm.font.get_string_size(farm.harvest_feedback,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_size).x
		var lift = (1.6-(farm.harvest_feedback_until-farm.clock))*14.0
		var at = Vector2(clampf(point.x-feedback_width*.5,4*farm.ui,maxf(4*farm.ui,farm.screen.x-feedback_width-4*farm.ui)),clampf(point.y-(44.0+lift)*farm.ui,75*farm.ui,maxf(75*farm.ui,farm.screen.y-100*farm.ui)))
		farm.draw_string_outline(farm.font,at,farm.harvest_feedback,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_size,maxi(3,int(4*farm.ui)),Color("#fff4d8"))
		farm.draw_string(farm.font,at,farm.harvest_feedback,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_size,Color("#15120e"))
	farm.draw_set_transform(Vector2.ZERO)
	if farm.menu<0: farm.draw_precipitation()
	var s: float=farm.ui
	var phase: String=farm.day_phase()
	var phase_icon: String="moon" if phase=="Night" else ("sunset" if phase=="Evening" else "sun")
	var weather_icon: String=["sun","cloudy","rainy","snowy"][clampi(farm.weather,0,3)]
	var phase_color: Color=Color("#b5c9f3") if phase=="Night" else Color("#f0c77e")
	if Layout.landscape(farm.screen):
		var date_rect:=Rect2(Vector2(6,5)*s,Vector2(185,44)*s)
		farm.rounded_panel(date_rect,Style.CARD,Style.EDGE,int(8*s),1)
		farm.icon_at(weather_icon,date_rect.position+Vector2(19,22)*s,30*s)
		farm.draw_string(farm.font,date_rect.position+Vector2(38,18)*s,"%s | Day %d" % [farm.SeasonSystem.season_name(farm.day),farm.SeasonSystem.season_day(farm.day)],HORIZONTAL_ALIGNMENT_LEFT,143*s,int(15*s),Style.INK)
		farm.draw_string(farm.font,date_rect.position+Vector2(38,36)*s,"Y%d | %s" % [farm.SeasonSystem.year(farm.day),farm.WeatherSystem.weather_name(farm.weather)],HORIZONTAL_ALIGNMENT_LEFT,143*s,int(13*s),Style.INK)
		var gold_rect:=Rect2(Vector2(farm.screen.x*.5-66*s,5*s),Vector2(132,44)*s)
		farm.rounded_panel(gold_rect,Style.CARD,Style.EDGE,int(8*s),1)
		farm.icon_at("coin",gold_rect.position+Vector2(20,22)*s,27*s)
		farm.draw_string(farm.font,gold_rect.position+Vector2(36,22 if farm.sandbox_mode else 28)*s,"%d G" % farm.gold,HORIZONTAL_ALIGNMENT_LEFT,90*s,int(19*s),Style.INK)
		if farm.sandbox_mode:
			farm.draw_string(farm.font,gold_rect.position+Vector2(36,38)*s,"SANDBOX",HORIZONTAL_ALIGNMENT_LEFT,90*s,int(10*s),Style.INK)
		var bag_rect:=Layout.bag_rect(farm.screen,s)
		farm.rounded_panel(bag_rect,Style.CARD,Style.EDGE,int(8*s),1)
		farm.icon_at("bag",bag_rect.get_center()-Vector2(0,6)*s,25*s)
		farm.draw_string(farm.font,bag_rect.position+Vector2(0,38)*s,"Bag",HORIZONTAL_ALIGNMENT_CENTER,bag_rect.size.x,int(11*s),Style.INK)
	else:
		farm.rounded_panel(Rect2(Vector2(3,2)*s,Vector2(farm.screen.x-6*s,53*s)),Style.CARD,Style.EDGE,int(10*s),1)
		farm.draw_string(farm.font,Vector2(10,18)*s,farm.SeasonSystem.label(farm.day),HORIZONTAL_ALIGNMENT_LEFT,farm.screen.x-20*s,int(14*s),Style.INK)
		farm.icon_at(weather_icon,Vector2(16,35)*s,19*s)
		farm.draw_string(farm.font,Vector2(29,40)*s,farm.WeatherSystem.weather_name(farm.weather)+" | "+str(farm.gold)+" G",HORIZONTAL_ALIGNMENT_LEFT,farm.screen.x-40*s,int(14*s),Style.INK)
	if farm.visible_notice().is_empty() and ((farm.day_elapsed>=farm.EVENING_AT and farm.day_elapsed<farm.EVENING_AT+5.0) or (farm.day_elapsed>=farm.NIGHT_AT and farm.day_elapsed<farm.NIGHT_AT+5.0)):
		var banner = "Evening - the farm grows quiet" if phase=="Evening" else "Night - the farm is resting"
		var banner_w = minf(farm.screen.x-20*farm.ui,320*farm.ui)
		var banner_rect = Rect2(Vector2((farm.screen.x-banner_w)*.5,99*farm.ui),Vector2(banner_w,34*farm.ui))
		farm.rounded_panel(banner_rect,Color("#715a43") if phase=="Evening" else Color("#48536d"),phase_color,int(10*farm.ui),1)
		farm.icon_at(phase_icon,banner_rect.position+Vector2(17,17)*farm.ui,23*farm.ui)
		farm.draw_string(farm.font,banner_rect.position+Vector2(34,22)*farm.ui,banner,HORIZONTAL_ALIGNMENT_LEFT,banner_w-40*farm.ui,int(12*farm.ui),Color("#fff2cf"))
	if farm.finger!=-99 and farm.menu<0:
		farm.draw_circle(farm.stick_center(),55*farm.ui,Color(.39,.27,.15,.48))
		farm.draw_arc(farm.stick_center(),55*farm.ui,0,TAU,48,farm.COZY_LIGHT,2,true)
		farm.draw_circle(farm.stick_center()+farm.joy*37*farm.ui,24*farm.ui,Color("#efd6a4"))
	farm.draw_circle(farm.use_center()+Vector2(0,3*farm.ui),38*farm.ui,Color(.31,.18,.09,.38))
	farm.draw_circle(farm.use_center(),38*farm.ui,farm.COZY_WOOD)
	farm.draw_circle(farm.use_center(),35*farm.ui,Style.CARD)
	farm.draw_arc(farm.use_center(),34*farm.ui,0,TAU,48,Color("#fff4d8"),2*farm.ui,true)
	farm.icon_at("hand",farm.use_center()+Vector2(0,-8*farm.ui),29*farm.ui,farm.work_index>=0)
	farm.label_at("..." if farm.work_index>=0 else ("PET" if farm.mode==farm.PET_MODE or farm.called_pet_index()>=0 else "USE"),farm.use_center()+Vector2(-13,23)*farm.ui,11,Color("#382a1a"))
	for i in range(farm.toolbar_slots()):
		var width = Layout.toolbar_width(farm.screen)/farm.toolbar_slots()
		var rect = Rect2(i*width+2,farm.screen.y-53*farm.ui,width-4,50*farm.ui)
		var selected = i==(2 if farm.mode>=farm.HOE_MODE else farm.mode)
		farm.rounded_panel(rect,Style.PRIMARY if selected else Style.CARD,Style.PRIMARY if selected else Style.EDGE,int(8*farm.ui),2 if selected else 1)
		var tool_keys = [str(farm.CropCatalog.rules(farm.selected_crop).get("seed_icon","carrot_seed")),"can","sickle","manure","heart","bag"]
		if farm.mode>=farm.HOE_MODE: tool_keys[2]=["hoe","axe","pickaxe","carrot"][farm.mode-farm.HOE_MODE]
		farm.icon_at(tool_keys[i],rect.get_center()-Vector2(0,8*farm.ui),27*farm.ui)
		var label: String=(("Pumpkin V" if farm.pumpkin_vertical else "Pumpkin H") if farm.selected_crop=="pumpkin" else "Sow "+farm.selected_crop) if i==0 else (farm.names[i] if i<3 else ("Fertilize" if i==3 else ("Pet" if i==farm.PET_MODE else "Bag")))
		if i==2 and farm.mode>=farm.HOE_MODE: label=["Hoe","Axe","Pickaxe","Harvest"][farm.mode-farm.HOE_MODE]
		farm.draw_string(farm.font,Vector2(rect.position.x,rect.position.y+44*farm.ui),label,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,int(11*farm.ui),Style.LIGHT if selected else Style.INK)

	if is_instance_valid(farm.scene_3d):
		for i in range(farm.STATIONS.size()):
			if i>=3 and not farm.coop_built: continue
			var at: Vector2=farm.scene_3d.grid_to_screen(farm.station_position(i))
			if at.x>0 and at.x<farm.screen.x and at.y>75*farm.ui and at.y<farm.screen.y-150*farm.ui:
				farm.draw_station_tag("",at,"hen" if i==3 else farm.MENU_ICONS[i])
		var carpenter_at: Vector2=farm.scene_3d.grid_to_screen(farm.CARPENTER_POSITION)
		if carpenter_at.x>0 and carpenter_at.x<farm.screen.x and carpenter_at.y>75*farm.ui and carpenter_at.y<farm.screen.y-150*farm.ui:
			farm.draw_station_tag("Carpenter",carpenter_at,"hammer")
		var cellar_at: Vector2=farm.scene_3d.grid_to_screen(farm.CELLAR_POSITION)
		if farm.cellar_built and cellar_at.x>0 and cellar_at.x<farm.screen.x and cellar_at.y>75*farm.ui and cellar_at.y<farm.screen.y-150*farm.ui:
			farm.draw_station_tag("",cellar_at,"cellar")
		var mill_at: Vector2=farm.scene_3d.grid_to_screen(farm.MILL_POSITION)
		if farm.mill_built and mill_at.x>0 and mill_at.x<farm.screen.x and mill_at.y>75*farm.ui and mill_at.y<farm.screen.y-150*farm.ui:
			farm.draw_station_tag("",mill_at,"quern")
		var pig_at: Vector2=farm.scene_3d.grid_to_screen(farm.pig_pen_position())
		if pig_at.x>0 and pig_at.x<farm.screen.x and pig_at.y>75*farm.ui and pig_at.y<farm.screen.y-150*farm.ui:
			farm.draw_station_tag("",pig_at,"pen" if farm.pen_built else "starter_pen")
		if farm.cow_level>0:
			var at: Vector2=farm.scene_3d.grid_to_screen(farm.COW_LEDGER_AT)
			if at.x>0 and at.x<farm.screen.x and at.y>75*farm.ui and at.y<farm.screen.y-150*farm.ui: farm.draw_station_tag("",at,"cow")
		if farm.sheep_level>0:
			var at: Vector2=farm.scene_3d.grid_to_screen(farm.SHEEP_LEDGER_AT)
			if at.x>0 and at.x<farm.screen.x and at.y>75*farm.ui and at.y<farm.screen.y-150*farm.ui: farm.draw_station_tag("",at,"sheep")
		for kind in range(6):
			var records = farm.animal_records(kind)
			for k in range(records.size()):
				var sick = farm.animal_is_sick(records[k])
				if not sick and not bool(records[k].get("for_sale",false)): continue
				var animal: Node3D=farm.scene_3d.animal_node(kind,k)
				if is_instance_valid(animal) and animal.visible:
					var pos: Vector2=farm.scene_3d.grid_to_screen(Vector2(animal.position.x,animal.position.z))
					if pos.x>0 and pos.x<farm.screen.x and pos.y>80*farm.ui and pos.y<farm.screen.y-100*farm.ui:
						if sick and farm.profile!=farm.LEGACY:
							farm.icon_at("sick",pos-Vector2(0,42)*farm.ui,26*farm.ui)
						else: farm.draw_station_tag(farm.health_status(records[k]) if sick else "For sale",pos,"sick" if sick else "coin")
		for k in range(2):
			var at: Vector2=farm.scene_3d.grid_to_screen(farm.scene_3d.pig_trough_position(k))
			if at.x>0 and at.x<farm.screen.x and at.y>75*farm.ui and at.y<farm.screen.y-150*farm.ui:
				farm.draw_station_tag("",at,"feeder" if k==0 else "trough")
		if farm.menu<0 and farm.mode==farm.PET_MODE:
			var nearest = farm.nearest_pet_target()
			if nearest.x>=0:
				var animal: Node3D=farm.scene_3d.animal_node(nearest.x,nearest.y)
				var at: Vector2=farm.scene_3d.grid_to_screen(Vector2(animal.position.x,animal.position.z))
				if at.x>0 and at.x<farm.screen.x and at.y>75*farm.ui and at.y<farm.screen.y-100*farm.ui:
					farm.draw_station_tag("",at,"heart")
		var pet_bird: Node3D=null
		if farm.pet_fx>=0 and farm.clock<farm.pet_until:
			if farm.pet_kind==0 and farm.pet_fx<farm.scene_3d.chickens.size(): pet_bird=farm.scene_3d.chickens[farm.pet_fx]
			elif farm.pet_kind==1 and farm.pet_fx<farm.scene_3d.chicks.size(): pet_bird=farm.scene_3d.chicks[farm.pet_fx]
			elif farm.pet_kind==2 and farm.pet_fx<farm.scene_3d.rooster_models.size(): pet_bird=farm.scene_3d.rooster_models[farm.pet_fx].root
			elif farm.pet_kind==3 and farm.pet_fx<farm.scene_3d.pigs.size(): pet_bird=farm.scene_3d.pigs[farm.pet_fx].root
			elif farm.pet_kind==farm.COW_KIND: pet_bird=farm.scene_3d.animal_node(farm.COW_KIND,farm.pet_fx)
			elif farm.pet_kind==farm.SHEEP_KIND: pet_bird=farm.scene_3d.animal_node(farm.SHEEP_KIND,farm.pet_fx)
		if is_instance_valid(pet_bird):
			var at: Vector2=farm.scene_3d.grid_to_screen(Vector2(pet_bird.position.x,pet_bird.position.z))
			var center = at-Vector2(0,40+(2-(farm.pet_until-farm.clock))*14)*farm.ui
			farm.draw_circle(center+Vector2(-4,-2)*farm.ui,5*farm.ui,Color("#e8788c"))
			farm.draw_circle(center+Vector2(4,-2)*farm.ui,5*farm.ui,Color("#e8788c"))
			farm.draw_colored_polygon(PackedVector2Array([center+Vector2(-8,0)*farm.ui,center+Vector2(8,0)*farm.ui,center+Vector2(0,10)*farm.ui]),Color("#e8788c"))
	if farm.menu<0 and farm.mode==farm.PET_MODE and farm.pet_call_parent>=0:
		var rect = farm.call_next_rect()
		var remaining = farm.hud_pets_left(farm.pet_call_parent)
		farm.rounded_panel(rect,Style.PRIMARY if remaining>0 else Style.CARD,Style.EDGE,int(8*farm.ui))
		farm.draw_string(farm.font,Vector2(rect.position.x,rect.get_center().y+5*farm.ui),"Call next (%d)" % remaining,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,int(13*farm.ui),farm.COZY_INK)
	if farm.daily_care_unlocked:
		var care_rect = farm.daily_care_rect()
		farm.rounded_panel(care_rect,Style.CARD,Style.EDGE,int(8*farm.ui),1)
		var remaining: int=farm.hud_care_left()
		if Layout.landscape(farm.screen):
			farm.icon_at("book",care_rect.position+Vector2(17,19)*farm.ui,22*farm.ui)
			farm.draw_string(farm.font,care_rect.position+Vector2(30,18)*farm.ui,("Check" if farm.profile==farm.LEGACY else "Journal"),HORIZONTAL_ALIGNMENT_LEFT,50*farm.ui,int(13*farm.ui),Style.INK)
			farm.draw_string(farm.font,care_rect.position+Vector2(30,35)*farm.ui,str(remaining),HORIZONTAL_ALIGNMENT_LEFT,50*farm.ui,int(14*farm.ui),Style.INK)
		else:
			farm.icon_at("book",care_rect.position+Vector2(15,17)*farm.ui,22*farm.ui)
			farm.draw_string(farm.font,care_rect.position+Vector2(29,22)*farm.ui,("Check (%d)" if farm.profile==farm.LEGACY else "Journal %d") % remaining,HORIZONTAL_ALIGNMENT_LEFT,88*farm.ui,int(13*farm.ui),Style.INK)
	var pause_rect = Layout.pause_rect(farm.screen,farm.ui)
	farm.rounded_panel(pause_rect,Style.CARD,Style.EDGE,int(8*farm.ui),1)
	if Layout.landscape(farm.screen):
		farm.icon_at("settings",pause_rect.get_center()-Vector2(0,6)*farm.ui,25*farm.ui)
		farm.draw_string(farm.font,pause_rect.position+Vector2(0,38)*farm.ui,"Menu",HORIZONTAL_ALIGNMENT_CENTER,pause_rect.size.x,int(11*farm.ui),Style.INK)
	else:
		farm.draw_string(farm.font,pause_rect.position+Vector2(0,21)*farm.ui,"MENU",HORIZONTAL_ALIGNMENT_CENTER,pause_rect.size.x,int(13*farm.ui),Style.INK)
	var view_rect = farm.camera_button_rect()
	farm.rounded_panel(view_rect,Style.CARD,Style.EDGE,int(8*farm.ui),1)
	var camera_center = view_rect.position+Vector2(17,17)*farm.ui
	farm.draw_rect(Rect2(camera_center-Vector2(9,6)*farm.ui,Vector2(18,12)*farm.ui),farm.COZY_WOOD,false,2)
	farm.draw_circle(camera_center,3.8*farm.ui,farm.COZY_WOOD,false,1.5)
	farm.draw_rect(Rect2(camera_center+Vector2(-5,-9)*farm.ui,Vector2(7,3)*farm.ui),farm.COZY_WOOD)
	farm.draw_string(farm.font,view_rect.position+Vector2(32,13)*farm.ui,"VIEW",HORIZONTAL_ALIGNMENT_LEFT,70*farm.ui,int(9*farm.ui),farm.COZY_WOOD)
	farm.draw_string(farm.font,view_rect.position+Vector2(32,27)*farm.ui,farm.CAMERA_NAMES[farm.camera_mode],HORIZONTAL_ALIGNMENT_LEFT,70*farm.ui,int(13*farm.ui),farm.COZY_INK)


	draw_notice(farm)

static func draw_home(farm: Node) -> void:
	var s: float=farm.ui
	var screen: Vector2=farm.screen
	if farm.home_edit:
		draw_home_edit(farm)
		return
	var barn:bool=farm.animal_room>=0
	var title: String=farm.scene_3d.lodgings.TITLES[farm.animal_room] if barn else farm.HomeLayout.room_at(farm.home_position,farm.house_level)
	var action: String=farm.scene_3d.lodgings.action(farm) if barn else farm.HalflingHome.action_at(farm.home_position,farm.house_level)
	farm.rounded_panel(Rect2(Vector2(4,4)*s,Vector2(screen.x-8*s,66*s)),Style.PRIMARY,Style.EDGE,int(10*s),1)
	farm.label_at("HALFLING HILLS" if barn else "HALFLING HOME",Vector2(12,21)*s,15)
	farm.label_at(title,Vector2(12,42)*s,17)
	farm.draw_string(farm.font,Vector2(12,58)*s,farm.SeasonSystem.short_label(farm.day)+"   |   "+str(farm.gold)+" G",HORIZONTAL_ALIGNMENT_LEFT,screen.x-24*s,int(12*s),farm.COZY_LIGHT)
	var pause_rect: Rect2=Layout.pause_rect(screen,s)
	farm.rounded_panel(pause_rect,Style.CARD,Style.EDGE,int(8*s),1)
	farm.draw_string(farm.font,pause_rect.position+Vector2(0,21)*s,"MENU",HORIZONTAL_ALIGNMENT_CENTER,pause_rect.size.x,int(13*s),farm.COZY_INK)
	if farm.menu<0:
		if not barn:
			var decorate: Rect2=Layout.decorate_rect(screen,s)
			farm.rounded_panel(decorate,Style.CARD,Style.EDGE,int(8*s),1)
			farm.draw_string(farm.font,decorate.position+Vector2(0,25*s),"DECORATE",HORIZONTAL_ALIGNMENT_CENTER,decorate.size.x,int(14*s),farm.COZY_INK)
		# Room labels follow the same 3D camera; no exterior station tags indoors.
		if not barn and is_instance_valid(farm.scene_3d.home):
			for point in [Vector2(-2,-.95),Vector2(2,-.95),Vector2(0,1.1)]:
				var p: Vector2=farm.scene_3d.camera.unproject_position(farm.HalflingHome.ORIGIN+Vector3(point.x,.05,point.y))
				if p.x>55*s and p.x<screen.x-55*s and p.y>142*s and p.y<screen.y-150*s:
					farm.draw_station_tag(farm.HomeLayout.room_at(point,farm.house_level),p)
		if farm.finger!=-99:
			farm.draw_circle(farm.stick_center(),55*s,Color(.39,.27,.15,.48))
			farm.draw_arc(farm.stick_center(),55*s,0,TAU,48,farm.COZY_LIGHT,2,true)
			farm.draw_circle(farm.stick_center()+farm.joy*37*s,24*s,Color("#efd6a4"))
		var use: Vector2=farm.use_center()
		farm.draw_circle(use,38*s,farm.COZY_WOOD)
		farm.draw_circle(use,34*s,Style.PRIMARY if not action.is_empty() else Style.CARD)
		farm.icon_at("hand",use+Vector2(0,-8*s),29*s,action.is_empty())
		farm.label_at("USE",use+Vector2(-13,23)*s,11,farm.COZY_INK)
		var bar:=Rect2(Vector2(4*s,screen.y-53*s),Vector2(screen.x-8*s,49*s))
		farm.rounded_panel(bar,Style.CARD,Style.EDGE,int(10*s),1)
		var message: String=("Exit by the green mat" if barn else "Walk to the bed or front door") if action.is_empty() else "USE: "+action
		farm.draw_string(farm.font,bar.position+Vector2(6,30)*s,message,HORIZONTAL_ALIGNMENT_CENTER,bar.size.x-12*s,int(14*s),Style.INK)
		draw_notice(farm)

static func draw_notice(farm: Node) -> void:
	var text: String=farm.visible_notice()
	if text.is_empty(): return
	if text.begins_with("Harvested!") and farm.harvest_feedback_plot>=0 and not text.contains(" | Harvest "): return
	var s: float=farm.ui
	var size := maxi(13,int(15*s))
	var max_width := minf(farm.screen.x-28*s,460*s)
	if Layout.landscape(farm.screen): max_width=maxf(120.0,minf(max_width,farm.screen.x-246*s))
	var lines: Array=farm.menu_wrap(text,max_width-28*s,size)
	var width := 0.0
	for line in lines: width=maxf(width,farm.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)
	width=minf(max_width,width+28*s)
	var line_h := maxf(20*s,size*1.35)
	var top := 132*s if farm.inside_home or not Layout.landscape(farm.screen) else 58*s
	var rect := Rect2(Vector2((farm.screen.x-width)*0.5,top),Vector2(width,lines.size()*line_h+12*s))
	var alpha := clampf(farm.notice_left/0.4,0.0,1.0)
	farm.rounded_panel(rect,Color(Style.CARD,alpha),Color(Style.EDGE,alpha),int(10*s),1)
	for i in range(lines.size()):
		farm.draw_string(farm.font,rect.position+Vector2(0,6*s+line_h*(i+0.76)),lines[i],HORIZONTAL_ALIGNMENT_CENTER,width,size,Color(Style.INK,alpha))

static func draw_home_edit(farm: Node) -> void:
	var s: float=farm.ui
	var screen: Vector2=farm.screen
	var title: String=farm.HomeLayout.DEFS[farm.home_selected].name
	var valid: bool=farm.home_edit_error.is_empty()
	farm.rounded_panel(Rect2(Vector2(4,4)*s,Vector2(screen.x-8*s,76*s)),farm.COZY_WOOD,Style.EDGE,int(10*s),1)
	farm.label_at("DECORATE",Vector2(12,21)*s,15)
	farm.label_at(title+"  |  "+str(int(farm.home_candidate.rotation)*90)+" deg",Vector2(12,43)*s,16)
	farm.draw_string(farm.font,Vector2(12,64)*s,"Choose a piece, move or rotate it",HORIZONTAL_ALIGNMENT_LEFT,screen.x-24*s,int(12*s),farm.COZY_LIGHT)
	var rects:=Layout.home_edit_rects(screen,s)
	var hint: Rect2=Rect2(Vector2(5*s,rects["prev"].position.y-44*s),Vector2(screen.x-10*s,39*s))
	farm.rounded_panel(hint,Color("#d6edc4") if valid else Color("#f8d2ba"),Style.EDGE,int(7*s),1)
	farm.draw_string(farm.font,hint.position+Vector2(4,24)*s,"Ready to place" if valid else farm.home_edit_error,HORIZONTAL_ALIGNMENT_CENTER,hint.size.x-8*s,int(12*s),farm.COZY_INK)
	var labels: Dictionary={"prev":"Prev","next":"Next","rotate":"Rotate","cancel":"Cancel","left":"Left","up":"Up","down":"Down","right":"Right","place":"PLACE"}
	for key in rects:
		var rect: Rect2=rects[key]
		var fill: Color=Style.PRIMARY if key=="place" and valid else Style.CARD
		if key=="place" and not valid: fill=Color("#b9a89a")
		farm.rounded_panel(rect,fill,Style.EDGE,int(8*s),1)
		farm.draw_string(farm.font,rect.position+Vector2(0,rect.size.y*.5+5*s)," "+labels[key],HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,int(14*s),farm.COZY_INK)

static func partner(f,kind:int,id:int) -> Node3D:
	var stock:Array=f.animal_records(kind)
	for i in stock.size():
		if stock[i].id==id: return f.scene_3d.animal_node(kind,i)
	return null

static func draw_pair_signals(f) -> void:
	if f.screen.y<=135*f.ui: return
	var w=f.scene_3d
	if not is_instance_valid(w) or (f.inside_home and f.animal_room<0): return
	for i in range(f.pair_signals.size()-1,-1,-1):
		var event:Dictionary=f.pair_signals[i]
		var kind:int=event.kind
		if event.start>=0 and f.clock-event.start>=3.2:
			f.pair_signals.remove_at(i)
			continue
		if f.animal_room>=0 and f.animal_room!=kind: continue
		var a:=partner(f,kind,event.mother)
		var b:=partner(f,2 if kind==0 else kind,event.father)
		if not is_instance_valid(a) or not is_instance_valid(b) or not a.visible or not b.visible: continue
		if minf(a.position.distance_to(w.farmer.position),b.position.distance_to(w.farmer.position))>4.5: continue
		var left:Vector2=w.camera.unproject_position(a.position)
		var right:Vector2=w.camera.unproject_position(b.position)
		var view:=Rect2(Vector2(0,80*f.ui),Vector2(f.screen.x,f.screen.y-135*f.ui))
		if not view.has_point(left) or not view.has_point(right): continue
		if event.start<0: event.start=f.clock
		var t:float=f.clock-event.start
		var center:Vector2=(left+right)*.5
		var rise:=Vector2.UP*(43+12*t)*float(f.ui)
		if t<1.8:
			for point in [left,right]:
				f.icon_at("heart",point.lerp(center,smoothstep(.35,1.8,t))+rise,24*f.ui)
		else:
			f.icon_at("heart",center+rise,(33+5*sin(t*9))*f.ui*(1-smoothstep(2.8,3.2,t)))
