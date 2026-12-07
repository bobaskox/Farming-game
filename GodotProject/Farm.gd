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
var mode := 0
var pending := -1
var pending_mode := 0
var joy := Vector2.ZERO
var finger := -99
var walking := false
var clock := 0.0
var notice := "Move with joystick or tap the farm."
var view_scale := 1.0
var offset := Vector2.ZERO
var screen := Vector2(960,650)
var ui := 1.0
var font: Font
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
	update_camera()
	queue_redraw()

func p(uv: Vector2) -> Vector2:
	return Vector2(480+(uv.x-uv.y)*39,114+(uv.x+uv.y)*24)

func world(pt: Vector2) -> Vector2:
	return Vector2((pt.x-480)/78+(pt.y-114)/48,(pt.y-114)/48-(pt.x-480)/78)

func update_camera() -> void:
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

func stick_center() -> Vector2:
	return Vector2(70*ui,screen.y-123*ui)

func use_center() -> Vector2:
	return Vector2(screen.x-57*ui,screen.y-123*ui)

func set_joy(pt: Vector2) -> void:
	joy = ((pt-stick_center())/(37*ui)).limit_length(1.0)

func press(pt: Vector2,id: int) -> void:
	if pt.distance_to(stick_center()) < 57*ui and finger == -99:
		finger=id
		pending=-1
		set_joy(pt)
		return
	if pt.distance_to(use_center()) < 43*ui:
		use_nearby()
		return
	if pt.y > screen.y-56*ui:
		var b := clampi(int(pt.x/(screen.x/4)),0,3)
		if b == 3:
			next_day()
		else:
			mode=b
			notice="Selected: "+names[mode]
		return
	if pt.y < 54*ui or finger != -99:
		return
	var uv := world((pt-offset)/view_scale)
	if uv.x<0 or uv.y<0 or uv.x>=11 or uv.y>=11:
		return
	target=uv
	pending=-1
	for i in range(plots.size()):
		var grid: Vector2=plots[i]["uv"]
		if uv.floor()==grid:
			target=grid+Vector2(.5,.5)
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
	var keyboard := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	keyboard += Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var move := (joy+keyboard).limit_length(1.0)
	walking=move.length()>.12
	if walking:
		var direction := Vector2(move.x/39+move.y/24,move.y/24-move.x/39).normalized()
		player+=direction*4*move.length()*dt
		player=player.clamp(Vector2(.15,.15),Vector2(10.85,10.85))
		target=player
		pending=-1
	else:
		walking=player.distance_to(target)>.035
		player=player.move_toward(target,4*dt)
		if player.distance_to(target)<.035 and pending>=0:
			apply_tool(pending,pending_mode)
			pending=-1
	update_camera()
	queue_redraw()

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
			gold+=8
			seeds+=2
			notice="Harvested! +8 gold, +2 seeds."
	plots[index]=bed

func use_nearby() -> void:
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
	apply_tool(nearest,mode)

func next_day() -> void:
	day+=1
	for bed in plots:
		if bed.wet and bed.age>=0:
			bed.age=mini(2,bed.age+1)
		bed.wet=false
	notice="New day! Watered plants grew."

func oval(at: Vector2,radii: Vector2,color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(32):
		var a := TAU*i/32.0
		points.append(at+Vector2(cos(a),sin(a))*radii)
	draw_colored_polygon(points,color)

func tile(uv: Vector2,color: Color,margin: float=0.0) -> void:
	draw_colored_polygon(PackedVector2Array([p(uv+Vector2(margin,margin)),p(uv+Vector2(1-margin,margin)),p(uv+Vector2(1-margin,1-margin)),p(uv+Vector2(margin,1-margin))]),color)

func tree(at: Vector2,index: int) -> void:
	oval(at+Vector2(6,4),Vector2(40,15),Color("#597748"))
	draw_line(at,at+Vector2(-3,-65),Color("#775036"),13,true)
	draw_line(at+Vector2(-2,-24),at+Vector2(18,-52),Color("#9a7046"),6,true)
	oval(at+Vector2(-19,-56),Vector2(32,32),Color("#477b41"))
	oval(at+Vector2(17,-61),Vector2(34,34),Color("#629449"))
	oval(at+Vector2(-3,-82),Vector2(38,33),Color("#90b95b"))
	oval(at+Vector2(-15,-94),Vector2(22,16),Color("#b2cb73"))
	if index%2==0:
		for i in range(6):
			var a := i*2.4
			var fruit := at+Vector2(cos(a)*26,-66+sin(a)*20)
			draw_circle(fruit,4.5,Color("#c55738"))
			draw_circle(fruit-Vector2(1,1),1.5,Color("#ffb56d"))

func house(at: Vector2) -> void:
	oval(at+Vector2(0,25),Vector2(116,40),Color("#597748"))
	oval(at-Vector2(0,18),Vector2(118,78),Color("#557b41"))
	oval(at-Vector2(9,24),Vector2(110,72),Color("#99b85e"))
	oval(at+Vector2(0,3),Vector2(91,51),Color("#896542"))
	oval(at,Vector2(84,46),Color("#dbb77d"))
	draw_rect(Rect2(at+Vector2(47,-108),Vector2(23,51)),Color("#988675"))
	draw_rect(Rect2(at+Vector2(43,-113),Vector2(31,9)),Color("#c9b9a2"))
	oval(at+Vector2(-14,8),Vector2(35,39),Color("#745033"))
	oval(at+Vector2(-14,8),Vector2(29,33),Color("#5e864e"))
	for i in range(-2,3):
		var x := i*9.0
		var h := sqrt(29.0*29-x*x)
		draw_line(at+Vector2(-14+x,8-h),at+Vector2(-14+x,8+h),Color("#426640"),2)
	draw_circle(at+Vector2(-3,9),4,Color("#f3c76e"))
	for x in [-59,57]:
		var w := at+Vector2(x,-2)
		draw_circle(w,18,Color("#795337"))
		draw_circle(w,14,Color("#f4cd80"))
		draw_line(w-Vector2(13,0),w+Vector2(13,0),Color("#987047"),3)
		draw_line(w-Vector2(0,13),w+Vector2(0,13),Color("#987047"),3)
	for i in range(10):
		var f := at+Vector2(-83+i*18,39+sin(i)*3)
		oval(f,Vector2(10,6),Color("#527640"))
		draw_circle(f-Vector2(0,5),4,Color("#e79ca6") if i%2==0 else Color("#f4d576"))
	for i in range(3):
		oval(at+Vector2(-14,47+i*8),Vector2(23+i*3,5),Color("#c6b28b"))

func pond(at: Vector2) -> void:
	oval(at,Vector2(80,35),Color("#aab68e"))
	oval(at,Vector2(72,29),Color("#599c9c"))
	oval(at-Vector2(9,5),Vector2(52,19),Color("#8fcac0"))
	for i in range(6):
		var a := i*2.4
		oval(at+Vector2(cos(a)*76,sin(a)*30),Vector2(8,5),Color("#c7bfa1"))
	for i in range(4):
		var q := at+Vector2(-34+i*22,sin(i*2)*12)
		oval(q,Vector2(10,5),Color("#6b9b4e"))
		if i%2==0:
			draw_circle(q-Vector2(0,3),4,Color("#f1afc5"))

func coop(at: Vector2) -> void:
	oval(at,Vector2(45,18),Color("#597748"))
	draw_colored_polygon(PackedVector2Array([at+Vector2(-35,-60),at+Vector2(4,-42),at+Vector2(4,8),at+Vector2(-35,-13)]),Color("#d2a164"))
	draw_colored_polygon(PackedVector2Array([at+Vector2(4,-42),at+Vector2(35,-60),at+Vector2(35,-9),at+Vector2(4,8)]),Color("#8f633f"))
	draw_colored_polygon(PackedVector2Array([at+Vector2(-48,-60),at+Vector2(-7,-99),at+Vector2(48,-67),at+Vector2(4,-41)]),Color("#9f593a"))
	draw_line(at+Vector2(-7,-99),at+Vector2(48,-67),Color("#74432f"),5)
	oval(at+Vector2(-14,-26),Vector2(10,16),Color("#4c3b28"))
	draw_line(at+Vector2(-14,-14),at+Vector2(-28,21),Color("#c3a06d"),13)

func chicken(at: Vector2,index: int) -> void:
	oval(at,Vector2(11,5),Color("#597748"))
	oval(at-Vector2(0,8),Vector2(11,8),Color("#f0e2c9") if index%2==0 else Color("#b87543"))
	draw_circle(at+Vector2(8,-16),6,Color("#f6e8ce"))
	draw_circle(at+Vector2(8,-22),3,Color("#bf5039"))
	draw_circle(at+Vector2(10,-17),1.2,Color("#49362b"))
	draw_line(at+Vector2(13,-16),at+Vector2(19,-15),Color("#e5aa49"),3)

func crop(bed: Dictionary) -> void:
	var uv: Vector2=bed.uv
	tile(uv,Color("#694934") if bed.wet else Color("#a87349"),.06)
	for i in range(3):
		draw_line(p(uv+Vector2(.17+i*.3,.12)),p(uv+Vector2(.17+i*.3,.88)),Color("#805635"),2)
	if bed.age<0:
		return
	for a in [.28,.70]:
		for b in [.25,.70]:
			var q := p(uv+Vector2(a,b))
			var h: float=5+bed.age*5
			draw_line(q,q-Vector2(0,h),Color("#3b773b"),2)
			oval(q+Vector2(-4,-h+2),Vector2(5,3),Color("#74ae4c"))
			oval(q+Vector2(4,-h),Vector2(5,3),Color("#97c85d"))
			if bed.age==2:
				draw_colored_polygon(PackedVector2Array([q+Vector2(-4,-1),q+Vector2(4,-1),q+Vector2(1,8)]),Color("#ed913e"))

func person(at: Vector2) -> void:
	var step := sin(clock*14)*4 if walking else 0.0
	var bob := absf(step)*.45 if walking else sin(clock*2)*.5
	oval(at+Vector2(5,3),Vector2(21,9),Color("#597748"))
	for k in [-1,1]:
		var foot := at+Vector2(k*10,-k*step)
		draw_line(at+Vector2(k*6,-13),foot,Color("#594333"),9,true)
		oval(foot,Vector2(8,4.5),Color("#e7b98a"))
	var q := at-Vector2(0,bob)
	oval(q-Vector2(0,23),Vector2(15,16),Color("#eedcb8"))
	for k in [-1,1]:
		oval(q+Vector2(k*8,-23),Vector2(6,13),Color("#527448"))
		draw_line(q+Vector2(k*13,-30),q+Vector2(k*18,-19+k*step*.6),Color("#ead6ad"),8,true)
		oval(q+Vector2(k*18,-16+k*step*.6),Vector2(5,6),Color("#daa376"))
		draw_colored_polygon(PackedVector2Array([q+Vector2(k*15,-53),q+Vector2(k*25,-57),q+Vector2(k*21,-44),q+Vector2(k*15,-42)]),Color("#e7b18a"))
	draw_line(q+Vector2(-11,-13),q+Vector2(11,-13),Color("#6a4930"),4)
	draw_circle(q-Vector2(0,13),3,Color("#e5bf74"))
	oval(q-Vector2(0,51),Vector2(20,20),Color("#805438"))
	oval(q-Vector2(0,49),Vector2(18,17),Color("#edbe91"))
	for i in range(9):
		var curl := q+Vector2(-16+i*4,-62-5*sin(i*PI/8))
		oval(curl,Vector2(6,7),Color("#785136"))
		oval(curl-Vector2(1,2),Vector2(4,5),Color("#ad8054"))
	for k in [-1,1]:
		var eye := q+Vector2(k*7,-49)
		oval(eye,Vector2(4,5),Color("#fff6dc"))
		oval(eye+Vector2(.5,.5),Vector2(2.7,4),Color("#473629"))
		draw_circle(eye-Vector2(.4,1),1.1,Color.WHITE)
		oval(q+Vector2(k*12,-43),Vector2(4,2.4),Color("#e7a08a"))
	draw_arc(q-Vector2(0,42),4,.35,PI-.35,12,Color("#965d47"),1.5,true)

func label_at(text: String,at: Vector2,size: float=14.0,color: Color=Color("#fff2cf")) -> void:
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,int(size*ui),color)

func _draw() -> void:
	if font==null:
		return
	draw_set_transform(offset,0,Vector2.ONE*view_scale)
	draw_rect(Rect2(0,0,960,650),Color("#8ca96b"))
	var greens := [Color("#93b760"),Color("#9abd65"),Color("#9ab963"),Color("#a1bf69")]
	for u in range(11):
		for v in range(11):
			tile(Vector2(u,v),Color("#c6ad7d") if v==6 or (u==4 and v<4) else greens[(u*13+v*7)%4])
	for i in range(grass.size()):
		var q := p(grass[i])
		draw_line(q,q+Vector2(-2,-4),Color("#789e52"),1)
		if i%8==0:
			draw_circle(q,2,Color("#f0e2a0"))
	for bed in plots:
		crop(bed)
	pond(p(Vector2(2.2,7.3)))
	var objects: Array[Dictionary]=[]
	for i in range(trees.size()):
		var uv: Vector2=trees[i]
		objects.append({"z":uv.x+uv.y,"kind":0,"uv":uv,"i":i})
	objects.append({"z":4.8,"kind":1,"uv":Vector2(2.4,2.4),"i":0})
	objects.append({"z":15.5,"kind":2,"uv":Vector2(8,7.5),"i":0})
	for i in range(4):
		var uv := Vector2(7+i*.65+sin(clock*.8+i)*.15,8.5+cos(clock+i)*.15)
		objects.append({"z":uv.x+uv.y,"kind":3,"uv":uv,"i":i})
	objects.append({"z":player.x+player.y,"kind":4,"uv":player,"i":0})
	objects.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.z<b.z)
	for obj in objects:
		var at := p(obj.uv)
		match obj.kind:
			0: tree(at,obj.i)
			1: house(at)
			2: coop(at)
			3: chicken(at,obj.i)
			4: person(at)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0,0,screen.x,54*ui),Color("#243e2f"))
	label_at("GREENHILL FARM",Vector2(10,18)*ui,14)
	label_at("Day %d   Gold %d   Seeds %d" % [day,gold,seeds],Vector2(10,36)*ui,13)
	label_at(notice,Vector2(10,50)*ui,10)
	draw_circle(stick_center(),55*ui,Color(0.13,.22,.15,.68))
	draw_arc(stick_center(),55*ui,0,TAU,48,Color("#c7d4a0"),2,true)
	draw_circle(stick_center()+joy*37*ui,24*ui,Color("#d5aa66"))
	draw_circle(use_center(),36*ui,Color("#d5aa66"))
	label_at("USE",use_center()+Vector2(-13,5)*ui,13,Color("#382a1a"))
	for i in range(4):
		var width := screen.x/4
		var rect := Rect2(i*width+2,screen.y-53*ui,width-4,50*ui)
		draw_rect(rect,Color("#d5aa66") if i==mode else Color("#304e3a"))
		label_at(names[i] if i<3 else "Next day",rect.position+Vector2(7*ui,30*ui),13,Color("#382a1a") if i==mode else Color("#fff2cf"))
