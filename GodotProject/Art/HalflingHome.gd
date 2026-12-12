extends Node3D
# Starter interior. Geometry and interaction points are local, never saved as farm coordinates.
const Motion = preload("res://Systems/GroundMotion.gd")
const Layout = preload("res://Systems/HomeLayout.gd")
const ORIGIN := Vector3(100,0,100)
const SPAWN := Layout.SPAWN
const EXIT := Layout.EXIT
const BED_ACCESS := Layout.BED_ACCESS
const HOME_ACTION := 1700
const SLEEP_ACTION := 1701
const RADIUS := .23
var obstacles: Array[Dictionary] = []
var world: Node3D
var furniture_nodes: Dictionary = {}
var edit_grid: Node3D
var edit_marker: MeshInstance3D
var marker_material: StandardMaterial3D
const ACCESS_POINTS := Layout.ACCESS_POINTS

func setup(source: Node3D) -> void:
	world=source
	position=ORIGIN
	name="HalflingHome"
	# Cutaway: tall back walls, low foreground edges, two open arches.
	floor_room(Vector2(0,2),Vector2(8,4),"#b78d5a")
	floor_room(Vector2(-2,-2),Vector2(4,4),"#c39d70")
	floor_room(Vector2(2,-2),Vector2(4,4),"#d8b889")
	var level: int=world.farm.house_level
	for wing in range(level-1):
		var z:=6.0+4.0*float(wing)
		floor_room(Vector2(-2.425,z),Vector2(3.15,4),["#c8a47a","#bba181","#cfae88"][wing])
		floor_room(Vector2(2.425,z),Vector2(3.15,4),["#d9b37c","#c4c0ac","#c6a378"][wing])
		floor_room(Vector2(0,z),Vector2(1.7,4),"#b78d5a")
		for side in [-1,1]:
			b(Vector3(float(side)*2.65,.025,z),Vector3(1.4,.035,1.25),["#9e7856","#78935b","#9b644e"][wing])
			var plaque:=Label3D.new()
			plaque.text=Layout.EXTRA_ROOMS[wing*2+(1 if side>0 else 0)]
			plaque.font_size=42
			plaque.pixel_size=.006
			plaque.modulate=Color("#5b402c")
			plaque.outline_modulate=Color("#fff0ce")
			plaque.outline_size=5
			plaque.position=Vector3(float(side)*2.35,.20,z+.65)
			plaque.rotation_degrees.x=-68
			add_child(plaque)
	for fixture in Layout.extra_fixtures(level):
		build_room_fixture(fixture)
	for segment in Layout.walls_for_level(level):
		wall(segment[0],segment[1],segment[2])
	for x in [-2.0,2.0]:
		# Rounded timber doorframe, with no solid overhead collision.
		for side in [-1,1]:
			b(Vector3(x+float(side)*.70,.47,0),Vector3(.13,.94,.25),"#805637")
		for i in range(10):
			var a := PI*float(i)/10.0
			var z := PI*float(i+1)/10.0
			world.rod(self,Vector3(x+cos(a)*.70,.94+sin(a)*.70,0),Vector3(x+cos(z)*.70,.94+sin(z)*.70,0),.065,"#805637")
	for x in [-2.5,2.5]:
		var rim: MeshInstance3D=world.cylinder(self,Vector3(x,1.04,-3.85),Vector3(.95,.12,.95),"#795136")
		rim.rotation_degrees.x=90
		var glass: MeshInstance3D=world.cylinder(self,Vector3(x,1.04,-3.77),Vector3(.74,.08,.74),"#ffd58c")
		glass.rotation_degrees.x=90
		b(Vector3(x,1.04,-3.70),Vector3(.70,.045,.045),"#98663f")
		b(Vector3(x,1.04,-3.70),Vector3(.045,.70,.045),"#98663f")
	# Bedroom: bed, wardrobe, bedside lamp.

	b(Vector3(-2.7,.24,-3),Vector3(1.35,.48,1.65),"#936b42")
	b(Vector3(-2.7,.52,-3),Vector3(1.23,.20,1.54),"#f6ead1")
	b(Vector3(-2.7,.66,-2.85),Vector3(1.21,.13,1.10),"#78935b")
	world.ball(self,Vector3(-2.7,.69,-3.53),Vector3(.96,.22,.38),"#fff0d6")
	b(Vector3(-2.7,.66,-3.77),Vector3(1.4,1.05,.12),"#936b42")
	var wardrobe := movable("wardrobe")
	world.box(wardrobe,Vector3(0,.78,0),Vector3(.8,1.56,.65),"#a27447")
	for x in [-.19,.19]:
		world.box(wardrobe,Vector3(x,.79,.35),Vector3(.35,1.33,.06),"#b88754")
		world.ball(wardrobe,Vector3(x,.76,.40),Vector3(.08,.08,.06),"#e0ad70")
	# Kitchen: counter and stove, with a work surface and visible cookware.

	b(Vector3(2,.42,-3.5),Vector3(3.4,.84,.65),"#ac8053")
	b(Vector3(2,.86,-3.5),Vector3(3.5,.12,.73),"#e3bf89")
	for x in [.65,1.35,2.05,2.75,3.45]:
		b(Vector3(x,.42,-3.14),Vector3(.61,.65,.045),"#c79a65")
		world.ball(self,Vector3(x,.58,-3.09),Vector3(.08,.06,.05),"#936b42")
	b(Vector3(3.18,.97,-3.5),Vector3(.75,.11,.61),"#504c43")
	for x in [2.98,3.38]:
		world.cylinder(self,Vector3(x,1.04,-3.5),Vector3(.27,.045,.27),"#777064")
	world.cylinder(self,Vector3(1.1,.99,-3.48),Vector3(.35,.25,.35),"#a1a99c")
	world.ball(self,Vector3(1.1,1.13,-3.48),Vector3(.39,.09,.39),"#bcc3b3")
	# Living room: hearth and armchair; clear centre and routes to both rooms.

	b(Vector3(-3.3,.57,1.45),Vector3(1.05,1.14,1.15),"#a79680")
	b(Vector3(-2.75,.39,1.45),Vector3(.05,.53,.74),"#44372d")
	for i in range(3):
		world.ball(self,Vector3(-2.70,.28+i*.10,1.28+i*.16),Vector3(.12,.25,.17),"#ef9b43")
	b(Vector3(-3.3,1.18,1.45),Vector3(1.13,.14,1.25),"#795136")
	var chair := movable("chair")
	world.box(chair,Vector3(0,.25,0),Vector3(1.1,.5,1.1),"#936b42")
	world.box(chair,Vector3(0,.53,0),Vector3(.94,.24,.92),"#a3af7c")
	world.box(chair,Vector3(.44,.88,0),Vector3(.23,.82,1.08),"#78935b")
	for z in [-.50,.50]:
		world.box(chair,Vector3(0,.68,z),Vector3(.94,.20,.16),"#78935b")
	var table := movable("side_table")
	world.box(table,Vector3(0,.39,0),Vector3(.75,.78,.70),"#936b42")
	world.box(table,Vector3(0,.81,0),Vector3(.82,.10,.76),"#b88754")
	world.cylinder(table,Vector3(0,.98,0),Vector3(.27,.27,.27),"#c47855")
	for i in range(5):
		world.ball(table,Vector3(cos(i*TAU/5)*.13,1.18,sin(i*TAU/5)*.13),Vector3(.20,.24,.20),"#739b4f")
	b(Vector3(0,.026,1.65),Vector3(2.5,.04,1.7),"#a86047")
	b(Vector3(0,.05,1.65),Vector3(2.28,.018,1.48),"#d2a06c")
	# Door mat, not an obstacle.
	b(Vector3(0,.03,3.55),Vector3(1.30,.04,.65),"#557d4b")
	var lamp := OmniLight3D.new()
	lamp.light_color=Color("#ffd095")
	lamp.light_energy=.8
	lamp.omni_range=5
	add_child(lamp)
	lamp.position=Vector3(-3.0,1.6,1.45)
	obstacles=Layout.fixed_obstacles(level)
	build_edit_grid()
	refresh_furniture()

func b(at: Vector3,size: Vector3,color: String) -> void:
	world.box(self,at,size,color)

func floor_room(center: Vector2,size: Vector2,color: String) -> void:
	b(Vector3(center.x,-.075,center.y),Vector3(size.x,.15,size.y),color)
	for i in range(1,int(size.x/.5)):
		b(Vector3(center.x-size.x*.5+float(i)*.5,.006,center.y),Vector3(.018,.012,size.y-.04),"#96724e")

func wall(center: Vector2,size: Vector2,height: float) -> void:
	b(Vector3(center.x,height*.5,center.y),Vector3(size.x,height,size.y),"#e2bf8d")
	b(Vector3(center.x,height+.04,center.y),Vector3(size.x+.035,.08,size.y+.035),"#936b42")

func move_local(from: Vector2,motion: Vector2) -> Vector2:
	var max_z:=3.88+4.0*float(world.farm.house_level-1)
	var destination:=Motion.move_on_ground(Layout.collision_list(obstacles,world.farm.home_layout),from,motion,RADIUS,-3.88,max_z,func(): return 1)
	return destination.clamp(Vector2(-3.65,-3.65),Vector2(3.65,max_z-RADIUS))

static func room_name(at: Vector2) -> String:
	return "Living Room" if at.y>=0 else ("Bedroom" if at.x<0 else "Kitchen")

static func action_at(at: Vector2, level: int=1) -> String:
	if at.distance_to(EXIT)<1.02: return "Leave home"
	if at.distance_to(BED_ACCESS)<1.05: return "Sleep"
	if level>=2 and Layout.room_at(at,level)=="Pantry": return "Pantry"
	return ""

func movable(id: String) -> Node3D:
	var node:=Node3D.new()
	node.name=id
	add_child(node)
	furniture_nodes[id]=node
	return node

func build_edit_grid() -> void:
	edit_grid=Node3D.new()
	add_child(edit_grid)
	var depth: int=Layout.grid_depth(world.farm.house_level)
	var depth_units:=float(depth)*Layout.CELL
	for i in range(Layout.GRID_COUNT+1):
		var value: float=Layout.GRID_MIN+float(i)*Layout.CELL
		world.box(edit_grid,Vector3(value,.063,Layout.GRID_MIN+depth_units*.5),Vector3(.012,.012,depth_units),"#fff0c8")
	for i in range(depth+1):
		var value: float=Layout.GRID_MIN+float(i)*Layout.CELL
		world.box(edit_grid,Vector3(0,.063,value),Vector3(8,.012,.012),"#fff0c8")
	edit_marker=world.box(edit_grid,Vector3.ZERO,Vector3.ONE,"#78935b")
	marker_material=StandardMaterial3D.new()
	marker_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	edit_marker.material_override=marker_material
	edit_marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	edit_grid.hide()

func refresh_furniture() -> void:
	var farm: Node=world.farm
	for id in Layout.IDS:
		if not farm.home_layout.has(id):
			if furniture_nodes.has(id): furniture_nodes[id].hide()
			continue
		if not furniture_nodes.has(id): build_shop_piece(id)
		furniture_nodes[id].show()
		var pose: Dictionary=farm.home_layout[id]
		if farm.home_edit and id==farm.home_selected:
			pose=farm.home_candidate
		var rect:=Layout.rect_of(id,pose)
		var center:=rect.get_center()
		var node: Node3D=furniture_nodes[id]
		node.position=Vector3(center.x,0,center.y)
		node.rotation.y=float(pose.rotation)*PI*.5
	edit_grid.visible=farm.home_edit
	if farm.home_edit:
		var rect:=Layout.rect_of(farm.home_selected,farm.home_candidate)
		var center:=rect.get_center()
		edit_marker.position=Vector3(center.x,.09,center.y)
		edit_marker.scale=Vector3(rect.size.x,.02,rect.size.y)
		marker_material.albedo_color=Color(.32,.85,.39,.65) if farm.home_edit_error.is_empty() else Color(.94,.23,.19,.72)

func build_shop_piece(id: String) -> void:
	var model:=movable(id)
	match id:
		"dresser":
			world.box(model,Vector3(0,.37,0),Vector3(.88,.74,.72),"#a27447")
			world.box(model,Vector3(0,.78,0),Vector3(.96,.08,.80),"#bd9060")
			for y in [.18,.40,.62]:
				world.box(model,Vector3(0,y,.38),Vector3(.78,.18,.05),"#c89b68")
				world.ball(model,Vector3(0,y,.43),Vector3(.08,.07,.07),"#795136")
		"nightstand":
			world.box(model,Vector3(0,.28,0),Vector3(.39,.56,.37),"#a27447")
			world.box(model,Vector3(0,.59,0),Vector3(.47,.06,.45),"#c89b68")
			world.box(model,Vector3(0,.40,.20),Vector3(.34,.18,.04),"#bd9060")
			world.ball(model,Vector3(0,.40,.23),Vector3(.06,.06,.035),"#795136")
		"bookshelf":
			world.box(model,Vector3(0,.73,-.28),Vector3(.89,1.46,.08),"#936b42")
			for x in [-.42,.42]:
				world.box(model,Vector3(x,.73,0),Vector3(.09,1.46,.68),"#a27447")
			for y in [.09,.52,.95,1.46]:
				world.box(model,Vector3(0,y,0),Vector3(.93,.08,.69),"#bd9060")
			for row in range(3):
				for i in range(4):
					world.box(model,Vector3(-.29+i*.18,.28+row*.43,-.04),Vector3(.13,.28,.37),["#78935b","#a86047","#7d9ca5","#d8b889"][i])
		"stool":
			world.cylinder(model,Vector3(0,.48,0),Vector3(.45,.09,.45),"#bd9060")
			for x in [-.13,.13]:
				for z in [-.13,.13]:
					world.box(model,Vector3(x,.22,z),Vector3(.07,.44,.07),"#936b42")
		"crate":
			world.box(model,Vector3(0,.24,0),Vector3(.88,.48,.43),"#a27447")
			world.box(model,Vector3(0,.51,0),Vector3(.95,.07,.48),"#bd9060")
			for x in [-.33,.33]:
				world.box(model,Vector3(x,.26,.23),Vector3(.07,.47,.03),"#795136")
			world.box(model,Vector3(0,.39,.24),Vector3(.12,.12,.04),"#d4ad6e")
		"plant":
			world.cylinder(model,Vector3(0,.18,0),Vector3(.32,.36,.32),"#c47855")
			world.cylinder(model,Vector3(0,.34,0),Vector3(.38,.07,.38),"#d6956c")
			for i in range(5):
				var angle:=float(i)*TAU/5.0
				world.ball(model,Vector3(cos(angle)*.12,.52+float(i%2)*.08,sin(angle)*.12),Vector3(.17,.28,.17),"#739b4f")

func build_room_fixture(fixture: Dictionary) -> void:
	var center: Vector2=fixture.center
	var model:=Node3D.new()
	model.name=fixture.id.replace(" ","")+"Fitting"
	add_child(model)
	model.position=Vector3(center.x,0,center.y)
	match fixture.id:
		"Pantry":
			world.box(model,Vector3(0,.70,-.34),Vector3(1.20,1.4,.09),"#936b42")
			for x in [-.56,.56]:
				world.box(model,Vector3(x,.70,0),Vector3(.09,1.4,.80),"#a27447")
			for y in [.12,.52,.92,1.37]:
				world.box(model,Vector3(0,y,0),Vector3(1.20,.08,.80),"#b88754")
			for row in range(3):
				for i in range(3):
					world.cylinder(model,Vector3(-.36+float(i)*.36,.27+row*.40,0),Vector3(.24,.23,.24),"#c9ac85" if i%2==0 else "#bd9060")
					world.cylinder(model,Vector3(-.36+float(i)*.36,.405+row*.40,0),Vector3(.25,.04,.25),"#795136")
		"Dining Room":
			world.box(model,Vector3(0,.62,0),Vector3(1.22,.10,1.03),"#b88754")
			for x in [-.49,.49]:
				for z in [-.40,.40]:
					world.box(model,Vector3(x,.30,z),Vector3(.11,.60,.11),"#936b42")
			for x in [-.32,.32]:
				world.cylinder(model,Vector3(x,.69,0),Vector3(.28,.035,.28),"#e6d5b7")
			world.cylinder(model,Vector3(0,.78,0),Vector3(.16,.18,.16),"#a27447")
			world.ball(model,Vector3(0,.91,0),Vector3(.22,.20,.22),"#78935b")
		"Study":
			world.box(model,Vector3(0,.67,0),Vector3(1.22,.10,.95),"#a27447")
			world.box(model,Vector3(-.43,.34,0),Vector3(.30,.60,.88),"#936b42")
			world.box(model,Vector3(.51,.32,0),Vector3(.12,.63,.88),"#936b42")
			for y in [.19,.40,.57]:
				world.box(model,Vector3(-.43,y,.46),Vector3(.25,.13,.04),"#b88754")
			world.box(model,Vector3(.10,.74,.05),Vector3(.45,.04,.34),"#f3d9ae")
			world.cylinder(model,Vector3(.40,.81,-.29),Vector3(.12,.16,.12),"#564b44")
		"Bathroom":
			world.box(model,Vector3(0,.25,0),Vector3(1.18,.50,1.00),"#b2bab3")
			world.box(model,Vector3(0,.50,0),Vector3(1.05,.08,.88),"#e3ddd0")
			world.box(model,Vector3(0,.55,0),Vector3(.91,.03,.74),"#9fbec2")
			world.rod(model,Vector3(-.42,.51,-.32),Vector3(-.42,.80,-.32),.035,"#c6a378")
		"Guest Room":
			world.box(model,Vector3(0,.24,0),Vector3(1.22,.48,1.04),"#936b42")
			world.box(model,Vector3(0,.51,0),Vector3(1.16,.14,.98),"#f6ead1")
			world.box(model,Vector3(.18,.60,0),Vector3(.76,.11,.95),"#b17f61")
			world.ball(model,Vector3(-.43,.62,0),Vector3(.30,.16,.69),"#f4e3bf")
			world.box(model,Vector3(-.61,.62,0),Vector3(.09,.85,1.06),"#936b42")
		"Trophy Room":
			world.box(model,Vector3(0,.37,0),Vector3(1.22,.74,.90),"#936b42")
			world.box(model,Vector3(0,.79,0),Vector3(1.26,.10,1.00),"#bd9060")
			for x in [-.36,0.0,.36]:
				world.box(model,Vector3(x,.87,0),Vector3(.23,.08,.29),"#a27447")
			# Empty display plinths until an achievement system is designed.
