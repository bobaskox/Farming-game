extends Node2D
# Native Godot 4 farm prototype. World coordinates are isometric grid cells.
var player := Vector2(4.5, 6.8)
var target := player
var plots: Array[Dictionary] = []
var trees := [Vector2(.3,1.1),Vector2(1.2,.4),Vector2(3.5,.4),Vector2(8.7,.3),Vector2(10.4,1.8),Vector2(10.5,4.7),Vector2(10,8.5),Vector2(7.8,10.2),Vector2(1,9.5),Vector2(.4,6.6)]
var grass: Array[Vector2] = []
var day := 1
var gold := 20
var seeds := 12
const MAP_SIZE := 22.0
const STATIONS := [Vector2(3.8,4.2),Vector2(5.5,6.1),Vector2(2.3,4.25),Vector2(8.1,8.85),Vector2(7.0,9.25),Vector2(9.8,9.25)]
const STATION_NAMES := ["Orders","Shipping","Home","Coop","Feed","Water"]
var carrots := 0
var eggs := 0
var feed := 8
var ordered_seeds := 0
var ordered_feed := 0
var delivered_seeds := 0
var delivered_feed := 0
var shipping_carrots := 0
var shipping_eggs := 0
var cash_due := 0
var nest_eggs := 0
var fertile_eggs := 0
var incubating: Array[int] = []
var chick_ages: Array[int] = []
var hens := 4
var fed := 0
var watered := false
var trust: Array[int] = [0,0,0,0]
var petted: Array[bool] = [false,false,false,false]
var pet_fx := -1
var pet_until := 0.0
var feeding_until := 0.0
var pending_station := -1
var menu := -1
var quantity := 1
var menu_buttons: Array[Dictionary] = []
var mode := 0
var pending := -1
var pending_mode := 0
var joy := Vector2.ZERO
var finger := -99
var walking := false
var facing := Vector2.DOWN
var walk_phase := 0.0
var work_index := -1
var work_tool := -1
var work_elapsed := 0.0
var work_duration := 1.0
var work_applied := false
var work_position := Vector2.ZERO
var clock := 0.0
var notice := "Move with joystick or tap the farm."
var view_scale := 1.0
var offset := Vector2.ZERO
var screen := Vector2(960,650)
var ui := 1.0
var font: Font
const FarmWorldScript = preload("res://FarmWorld3D.gd")
var scene_3d: Node3D
var names := ["Sow","Water","Harvest"]

func _ready() -> void:
	font = ThemeDB.fallback_font
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	for i in range(650):
		grass.append(Vector2(rng.randf()*11,rng.randf()*11))
	for u in range(5,9):
		for v in range(3,6):
			plots.append({"uv":Vector2(u,v),"age":-1,"wet":false})
	scene_3d=FarmWorldScript.new()
	add_child(scene_3d)
	scene_3d.setup(self)
	update_camera()
	queue_redraw()

func p(uv: Vector2) -> Vector2:
	return Vector2(480+(uv.x-uv.y)*39,114+(uv.x+uv.y)*24)

func world(pt: Vector2) -> Vector2:
	return Vector2((pt.x-480)/78+(pt.y-114)/48,(pt.y-114)/48-(pt.x-480)/78)

func update_camera(delta: float=0.0) -> void:
	screen = get_viewport_rect().size
	ui = clampf(minf(screen.x/420.0,screen.y/520.0),0.72,1.6)
	var area := Vector2(screen.x,maxf(1,screen.y-110*ui))
	view_scale = maxf(area.x/960,area.y/650)
	var visible_world := area/view_scale
	var center := p(player)-visible_world/2
	center.x = clampf(center.x,0,maxf(0,960-visible_world.x))
	center.y = clampf(center.y,0,maxf(0,650-visible_world.y))
	if visible_world.x > 960:
		center.x = (960-visible_world.x)/2
	if visible_world.y > 650:
		center.y = (650-visible_world.y)/2
	offset = Vector2(0,54*ui)-center*view_scale
	if is_instance_valid(scene_3d):
		scene_3d.update_scene(delta)

func stick_center() -> Vector2:
	return Vector2(70*ui,screen.y-123*ui)

func use_center() -> Vector2:
	return Vector2(screen.x-57*ui,screen.y-123*ui)

func set_joy(pt: Vector2) -> void:
	joy = ((pt-stick_center())/(37*ui)).limit_length(1.0)

func press(pt: Vector2,id: int) -> void:
	if menu>=0:
		for button in menu_buttons:
			var rect: Rect2=button.rect
			if rect.has_point(pt):
				menu_action(int(button.action))
				return
		return
	if work_index >= 0:
		return
	if pt.distance_to(stick_center()) < 57*ui and finger == -99:
		finger=id
		pending=-1
		pending_station=-1
		set_joy(pt)
		return
	if pt.distance_to(use_center()) < 43*ui:
		use_nearby()
		return
	if pt.y > screen.y-56*ui:
		var b := clampi(int(pt.x/(screen.x/4)),0,3)
		if b == 3:
			open_menu(6)
		else:
			mode=b
			notice="Selected: "+names[mode]
		return
	if pt.y < 54*ui or finger != -99:
		return
	var uv: Vector2 = scene_3d.screen_to_grid(pt)
	if uv.x<0 or uv.y<0 or uv.x>=MAP_SIZE or uv.y>=MAP_SIZE:
		return
	target=uv
	pending=-1
	pending_station=-1
	for i in range(STATIONS.size()):
		var station: Vector2=STATIONS[i]
		if uv.distance_to(station)<.72:
			walk_to_station(i,station)
			return
	var birds: Array=scene_3d.chickens
	for i in range(mini(hens,birds.size())):
		var bird: Node3D=birds[i]
		var at := Vector2(bird.position.x,bird.position.z)
		if uv.distance_to(at)<.36:
			walk_to_station(7+i,at)
			return
	for i in range(plots.size()):
		var grid: Vector2=plots[i]["uv"]
		if uv.floor()==grid:
			var center := grid+Vector2(.5,.5)
			var approach := (player-center).normalized()
			if approach.length()<.1:
				approach=Vector2(1,0)
			target=(center+approach*.85).clamp(Vector2(.15,.15),Vector2(MAP_SIZE-.15,MAP_SIZE-.15))
			pending=i
			pending_mode=mode
			break

func release(id: int) -> void:
	if finger == id:
		finger=-99
		joy=Vector2.ZERO

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		finger=-99
		joy=Vector2.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			press(event.position,event.index)
		else:
			release(event.index)
	elif event is InputEventScreenDrag:
		if event.index==finger:
			set_joy(event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			press(event.position,-1)
		else:
			release(-1)
	elif event is InputEventMouseMotion and finger==-1:
		set_joy(event.position)

func _process(delta: float) -> void:
	var dt := minf(delta,.05)
	clock += dt
	if menu>=0:
		walking=false
		update_camera(dt)
		queue_redraw()
		return
	if work_index >= 0:
		walking=false
		work_elapsed += dt
		if not work_applied and work_elapsed >= work_duration*.62:
			apply_tool(work_index,work_tool)
			work_applied=true
		if work_elapsed >= work_duration:
			work_index=-1
			work_tool=-1
		update_camera(dt)
		queue_redraw()
		return
	var before := player
	var keyboard := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	keyboard += Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var move := (joy+keyboard).limit_length(1.0)
	walking=move.length()>.12
	if walking:
		var direction := Vector2(move.x/39+move.y/24,move.y/24-move.x/39).normalized()
		player+=direction*4*move.length()*dt
		player=player.clamp(Vector2(.15,.15),Vector2(MAP_SIZE-.15,MAP_SIZE-.15))
		target=player
		pending=-1
		pending_station=-1
	else:
		walking=player.distance_to(target)>.035
		player=player.move_toward(target,4*dt)
		if player.distance_to(target)<.035 and pending>=0:
			var index := pending
			pending=-1
			start_work(index,pending_mode)
		elif player.distance_to(target)<.035 and pending_station>=0:
			var station := pending_station
			pending_station=-1
			open_menu(station)
	var travel := p(player)-p(before)
	if travel.length()>.05 and work_index<0:
		facing=travel.normalized()
		walk_phase+=travel.length()*.18
	else:
		walking=false
	update_camera(dt)
	queue_redraw()

func start_work(index: int,tool: int) -> void:
	if work_index>=0:
		return
	var bed: Dictionary=plots[index]
	if tool==0 and (bed.age>=0 or seeds<=0):
		notice="Already planted or no seeds."
		return
	if tool==1 and (bed.age<0 or bed.age>=2 or bed.wet):
		notice="Choose an unwatered growing crop."
		return
	if tool==2 and bed.age<2:
		notice="Not ready for harvest."
		return
	work_index=index
	work_tool=tool
	work_elapsed=0.0
	work_duration=[.95,1.35,1.15][tool]
	work_applied=false
	work_position=p(Vector2(bed.uv)+Vector2(.5,.5))
	var direction := work_position-p(player)
	if direction.length()>2:
		facing=direction.normalized()
	target=player
	pending=-1
	walking=false
	notice=["Sowing carrots...","Watering crops...","Harvesting carrots..."][tool]

func apply_tool(index: int,tool: int) -> void:
	var bed: Dictionary=plots[index]
	match tool:
		0:
			if bed.age>=0 or seeds<=0:
				notice="Already planted or no seeds."
				return
			bed.age=0
			seeds-=1
			notice="Carrots planted. Water them."
		1:
			if bed.age<0 or bed.age>=2:
				notice="Choose a growing crop."
				return
			bed.wet=true
			notice="Watered. Advance the day."
		2:
			if bed.age<2:
				notice="Not ready for harvest."
				return
			bed.age=-1
			bed.wet=false
			carrots+=3
			notice="Harvested! +3 carrots in your bag."
	plots[index]=bed

func use_nearby() -> void:
	var nearest_station := -1
	var station_distance := 1.4
	for i in range(STATIONS.size()):
		var d := player.distance_to(Vector2(STATIONS[i]))
		if d<station_distance:
			station_distance=d
			nearest_station=i
	var birds: Array=scene_3d.chickens
	for i in range(mini(hens,birds.size())):
		var bird: Node3D=birds[i]
		var d := player.distance_to(Vector2(bird.position.x,bird.position.z))
		if d<station_distance and d<.85:
			station_distance=d
			nearest_station=7+i
	if nearest_station>=0:
		open_menu(nearest_station)
		return
	var nearest := -1
	var distance := 1.45
	for i in range(plots.size()):
		var uv: Vector2=plots[i].uv
		var d := player.distance_to(uv+Vector2(.5,.5))
		if d<=distance:
			distance=d
			nearest=i
	if nearest<0:
		notice="Move closer to a plot."
		return
	pending=-1
	start_work(nearest,mode)

func walk_to_station(index: int,at: Vector2) -> void:
	var approach := (player-at).normalized()
	if approach.length()<.1:
		approach=Vector2(1,0)
	target=(at+approach*.55).clamp(Vector2(.15,.15),Vector2(MAP_SIZE-.15,MAP_SIZE-.15))
	pending=-1
	pending_station=index

func open_menu(index: int) -> void:
	menu=index
	quantity=1
	target=player
	joy=Vector2.ZERO
	finger=-99
	walking=false
	pending=-1
	pending_station=-1
	queue_redraw()

func close_menu() -> void:
	menu=-1
	menu_buttons.clear()
	queue_redraw()

func next_day() -> void:
	if work_index>=0:
		return
	day+=1
	for bed in plots:
		if bed.wet and bed.age>=0:
			bed.age=mini(2,bed.age+1)
		bed.wet=false
	delivered_seeds+=ordered_seeds
	delivered_feed+=ordered_feed
	ordered_seeds=0
	ordered_feed=0
	cash_due+=shipping_carrots*5+shipping_eggs*4
	shipping_carrots=0
	shipping_eggs=0
	if watered:
		var produced := mini(fed,hens)
		nest_eggs+=produced
		# A rooster lives in the yard. One egg per cared-for day can hatch.
		if produced>0:
			fertile_eggs+=1
	fed=0
	watered=false
	for i in range(petted.size()):
		petted[i]=false
	for i in range(chick_ages.size()-1,-1,-1):
		chick_ages[i]+=1
		if chick_ages[i]>=3:
			chick_ages.remove_at(i)
			hens+=1
			trust.append(0)
			petted.append(false)
	for i in range(incubating.size()-1,-1,-1):
		incubating[i]-=1
		if incubating[i]<=0:
			incubating.remove_at(i)
			chick_ages.append(0)
	notice="Good morning! Collect deliveries, earnings and eggs."

func menu_action(action: int) -> void:
	match action:
		-1: close_menu()
		-2: quantity=maxi(1,quantity-1)
		-3: quantity=mini(99,quantity+1)
		10,11:
			var count := mini(quantity,gold/2)
			if count<=0:
				notice="Not enough gold."
			else:
				gold-=count*2
				if action==10:
					ordered_seeds+=count
				else:
					ordered_feed+=count
				notice="Ordered %d. Delivery tomorrow." % count
		12:
			seeds+=delivered_seeds
			feed+=delivered_feed
			delivered_seeds=0
			delivered_feed=0
			notice="Deliveries collected."
		20:
			var count := mini(carrots,quantity)
			carrots-=count
			shipping_carrots+=count
			notice="Packed %d carrots." % count
		21:
			var count := mini(eggs,quantity)
			eggs-=count
			shipping_eggs+=count
			notice="Packed %d eggs." % count
		22:
			gold+=cash_due
			cash_due=0
			notice="Sales earnings collected."
		30:
			close_menu()
			next_day()
		40:
			eggs+=nest_eggs
			nest_eggs=0
			fertile_eggs=0
			notice="Eggs collected."
		41:
			if fertile_eggs>0 and nest_eggs>0 and hens+incubating.size()+chick_ages.size()<8:
				fertile_eggs-=1
				nest_eggs-=1
				incubating.append(3)
				notice="Egg incubating for 3 days."
			else:
				notice="No fertile egg or coop is full."
		50:
			var count := mini(feed,maxi(0,hens-fed))
			feed-=count
			fed+=count
			if count>0:
				feeding_until=clock+5
			notice="Fed %d hens. %d/%d today." % [count,fed,hens]
		60:
			watered=true
			notice="Fresh water for the flock."
		70:
			var i := menu-7
			if i>=0 and i<hens and not petted[i]:
				petted[i]=true
				trust[i]=mini(10,trust[i]+1)
				pet_fx=i
				pet_until=clock+2
				notice="Hen feels loved!"
				close_menu()
			else:
				notice="Already petted today."
	queue_redraw()

func menu_button(rect: Rect2,label: String,action: int,enabled: bool=true) -> void:
	draw_rect(rect,Color("#d5aa66") if enabled else Color("#526454"))
	var color := Color("#392c1c") if enabled else Color("#b2b9a2")
	draw_string(font,rect.position+Vector2(9*ui,rect.size.y*.65),label,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-12*ui,int(14*ui),color)
	if enabled:
		menu_buttons.append({"rect":rect,"action":action})

func draw_menu() -> void:
	menu_buttons.clear()
	draw_rect(Rect2(Vector2.ZERO,screen),Color(0,0,0,.60))
	var w := minf(screen.x-24*ui,440*ui)
	var h := minf(screen.y-30*ui,390*ui)
	var origin := (screen-Vector2(w,h))*.5
	draw_rect(Rect2(origin,Vector2(w,h)),Color("#263f31"))
	draw_rect(Rect2(origin,Vector2(w,h)),Color("#c6ae76"),false,2)
	var title := "Backpack"
	if menu<6:
		title=STATION_NAMES[menu]
	elif menu>=7:
		title="Hen %d" % (menu-6)
	label_at(title,origin+Vector2(13,25)*ui,20)
	menu_button(Rect2(origin+Vector2(w-45*ui,7*ui),Vector2(37,34)*ui),"X",-1)
	var details: Array[String]=[]
	var rows: Array[Dictionary]=[]
	var qty_needed := menu==0 or menu==1
	match menu:
		0:
			details=["Gold: %d | Orders arrive tomorrow" % gold,"Pending: %d seeds, %d feed" % [ordered_seeds,ordered_feed],"Ready: %d seeds, %d feed" % [delivered_seeds,delivered_feed]]
			rows=[{"text":"Order seeds - 2 gold each","id":10,"ok":gold>=2},{"text":"Order feed - 2 gold each","id":11,"ok":gold>=2},{"text":"Collect delivery","id":12,"ok":delivered_seeds+delivered_feed>0}]
		1:
			details=["Carrots: %d | Eggs: %d" % [carrots,eggs],"Packed: %d carrots, %d eggs" % [shipping_carrots,shipping_eggs],"Ready to collect: %d gold" % cash_due]
			rows=[{"text":"Ship carrots - 5 gold each","id":20,"ok":carrots>0},{"text":"Ship eggs - 4 gold each","id":21,"ok":eggs>0},{"text":"Collect earnings","id":22,"ok":cash_due>0}]
		2:
			details=["Day %d" % day,"Sleep to grow watered crops.","Orders, sales and eggs update at dawn."]
			rows=[{"text":"Sleep until tomorrow","id":30,"ok":true}]
		3:
			details=["Hens: %d | Rooster: 1" % hens,"Eggs: %d | Fertile: %d" % [nest_eggs,fertile_eggs],"Incubating: %d | Chicks: %d" % [incubating.size(),chick_ages.size()]]
			rows=[{"text":"Incubate fertile egg (3 days)","id":41,"ok":fertile_eggs>0 and hens+incubating.size()+chick_ages.size()<8},{"text":"Collect all remaining eggs","id":40,"ok":nest_eggs>0}]
		4:
			details=["Feed in bag: %d" % feed,"Fed today: %d/%d" % [fed,hens],"Fed hens need water to lay eggs."]
			rows=[{"text":"Feed hungry hens","id":50,"ok":feed>0 and fed<hens}]
		5:
			details=["Water: "+("Fresh" if watered else "Empty"),"Refill once every morning."]
			rows=[{"text":"Fill water trough","id":60,"ok":not watered}]
		6:
			details=["Gold: %d" % gold,"Seeds: %d    Carrots: %d" % [seeds,carrots],"Feed: %d    Eggs: %d" % [feed,eggs],"Visit the mailbox to order supplies.","Visit the shipping crate to sell.","Sleep at the house to advance the day."]
		_:
			var i := menu-7
			if i>=0 and i<hens:
				details=["Trust: %d/10" % trust[i],"Pet your hen once a day."]
				rows=[{"text":"Pet hen","id":70,"ok":not petted[i]}]
	var y := origin.y+51*ui
	for detail in details:
		draw_string(font,Vector2(origin.x+12*ui,y),detail,HORIZONTAL_ALIGNMENT_LEFT,w-24*ui,int(13*ui),Color("#fff2cf"))
		y+=21*ui
	if qty_needed:
		menu_button(Rect2(Vector2(origin.x+12*ui,y),Vector2(42,33)*ui),"-",-2)
		label_at("Qty: %d" % quantity,Vector2(origin.x+66*ui,y+22*ui),14)
		menu_button(Rect2(Vector2(origin.x+w-54*ui,y),Vector2(42,33)*ui),"+",-3)
		y+=40*ui
	var row_height := minf(38*ui,(origin.y+h-y-34*ui)/maxi(1,rows.size()))
	for row in rows:
		menu_button(Rect2(Vector2(origin.x+12*ui,y),Vector2(w-24*ui,maxf(22*ui,row_height-4*ui))),row.text,row.id,row.ok)
		y+=row_height
	draw_string(font,origin+Vector2(12*ui,h-12*ui),notice,HORIZONTAL_ALIGNMENT_LEFT,w-24*ui,int(10*ui),Color("#e5c992"))

func label_at(text: String,at: Vector2,size: float=14.0,color: Color=Color("#fff2cf")) -> void:
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,int(size*ui),color)

func _draw() -> void:
	if font==null:
		return
	# Native 3D world is rendered by Camera3D. Canvas only draws the HUD.
	if work_index>=0 and work_tool==2 and work_applied:
		var uv: Vector2=plots[work_index].uv+Vector2(.5,.5)
		var point: Vector2=scene_3d.grid_to_screen(uv)
		label_at("+3 carrots",point-Vector2(22,44+(work_elapsed/work_duration)*22),14,Color("#fff0a0"))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0,0,screen.x,54*ui),Color("#243e2f"))
	label_at("GREENHILL FARM",Vector2(10,18)*ui,14)
	label_at("Day %d   Gold %d   Seeds %d" % [day,gold,seeds],Vector2(10,36)*ui,13)
	label_at(notice,Vector2(10,50)*ui,10)
	draw_circle(stick_center(),55*ui,Color(0.13,.22,.15,.68))
	draw_arc(stick_center(),55*ui,0,TAU,48,Color("#c7d4a0"),2,true)
	draw_circle(stick_center()+joy*37*ui,24*ui,Color("#d5aa66"))
	draw_circle(use_center(),36*ui,Color("#d5aa66"))
	label_at("..." if work_index>=0 else "USE",use_center()+Vector2(-13,5)*ui,13,Color("#382a1a"))
	for i in range(4):
		var width := screen.x/4
		var rect := Rect2(i*width+2,screen.y-53*ui,width-4,50*ui)
		draw_rect(rect,Color("#d5aa66") if i==mode else Color("#304e3a"))
		label_at(names[i] if i<3 else "Bag",rect.position+Vector2(7*ui,30*ui),13,Color("#382a1a") if i==mode else Color("#fff2cf"))

	if is_instance_valid(scene_3d):
		for i in range(STATIONS.size()):
			var at: Vector2=scene_3d.grid_to_screen(STATIONS[i])
			if at.x>0 and at.x<screen.x and at.y>75*ui and at.y<screen.y-150*ui:
				var pos := at-Vector2(22,25)*ui
				draw_rect(Rect2(pos-Vector2(3,13)*ui,Vector2(68,18)*ui),Color(0.13,.24,.17,.85))
				label_at(STATION_NAMES[i],pos,10)
		if pet_fx>=0 and clock<pet_until and pet_fx<scene_3d.chickens.size():
			var bird: Node3D=scene_3d.chickens[pet_fx]
			var at: Vector2=scene_3d.grid_to_screen(Vector2(bird.position.x,bird.position.z))
			var center := at-Vector2(0,40+(2-(pet_until-clock))*14)*ui
			draw_circle(center+Vector2(-4,-2)*ui,5*ui,Color("#e8788c"))
			draw_circle(center+Vector2(4,-2)*ui,5*ui,Color("#e8788c"))
			draw_colored_polygon(PackedVector2Array([center+Vector2(-8,0)*ui,center+Vector2(8,0)*ui,center+Vector2(0,10)*ui]),Color("#e8788c"))
	if menu>=0:
		draw_menu()
