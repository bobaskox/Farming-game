extends Node3D
# Starter interior. Geometry and interaction points are local, never saved as farm coordinates.
const Motion = preload("res://Systems/GroundMotion.gd")
const Layout = preload("res://Systems/HomeLayout.gd")
const ORIGIN := Vector3(100,0,100)
const SPAWN := Vector2(0,2.85)
const EXIT := Vector2(0,3.55)
const BED_ACCESS := Vector2(-2.7,-1.7)
const HOME_ACTION := 1700
const SLEEP_ACTION := 1701
const RADIUS := .23
var obstacles: Array[Dictionary] = []
var world: Node3D
var furniture_nodes: Dictionary = {}
var edit_grid: Node3D
var edit_marker: MeshInstance3D
var marker_material: StandardMaterial3D
const ACCESS_POINTS := [SPAWN,EXIT,BED_ACCESS,Vector2(-2,.65),Vector2(-2,-.65),Vector2(2,.65),Vector2(2,-.65)]

func setup(source: Node3D) -> void:
	world=source
	position=ORIGIN
	name="HobbitHome"
	# Cutaway: tall back walls, low foreground edges, two open arches.
	floor_room(Vector2(0,2),Vector2(8,4),"#b78d5a")
	floor_room(Vector2(-2,-2),Vector2(4,4),"#c39d70")
	floor_room(Vector2(2,-2),Vector2(4,4),"#d8b889")
	wall(Vector2(0,-4),Vector2(8.22,.22),1.7)
	wall(Vector2(-4,0),Vector2(.22,8),.68)
	wall(Vector2(4,0),Vector2(.22,8),.68)
	wall(Vector2(-2.4,4),Vector2(3.2,.22),.35)
	wall(Vector2(2.4,4),Vector2(3.2,.22),.35)
	wall(Vector2(0,-2),Vector2(.20,4),1.05)
	for segment in [Vector2(-3.35,1.3),Vector2(0,2.65),Vector2(3.35,1.3)]:
		wall(Vector2(segment.x,0),Vector2(segment.y,.20),.85)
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
	furniture(Vector2(-2.7,-3.0),Vector2(1.35,1.65))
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
	furniture(Vector2(2,-3.5),Vector2(3.4,.65))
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
	furniture(Vector2(-3.3,1.45),Vector2(1.05,1.15))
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
	build_edit_grid()
	refresh_furniture()

func b(at: Vector3,size: Vector3,color: String) -> void:
	world.box(self,at,size,color)

func floor_room(center: Vector2,size: Vector2,color: String) -> void:
	b(Vector3(center.x,-.075,center.y),Vector3(size.x,.15,size.y),color)
	for i in range(1,int(size.x/.5)):
		b(Vector3(center.x-size.x*.5+float(i)*.5,.006,center.y),Vector3(.018,.012,size.y-.04),"#96724e")

func furniture(center: Vector2,size: Vector2) -> void:
	obstacles.append({"center":center,"half":size*.5,"ellipse":false,"delivery":false})

func wall(center: Vector2,size: Vector2,height: float) -> void:
	furniture(center,size)
	b(Vector3(center.x,height*.5,center.y),Vector3(size.x,height,size.y),"#e2bf8d")
	b(Vector3(center.x,height+.04,center.y),Vector3(size.x+.035,.08,size.y+.035),"#936b42")

func move_local(from: Vector2,motion: Vector2) -> Vector2:
	return Motion.move_on_ground(Layout.collision_list(obstacles,world.farm.home_layout),from,motion,RADIUS,-3.88,3.88,func(): return 1)

static func room_name(at: Vector2) -> String:
	return "Living Room" if at.y>=0 else ("Bedroom" if at.x<0 else "Kitchen")

static func action_at(at: Vector2) -> String:
	if at.distance_to(EXIT)<1.02: return "Leave home"
	if at.distance_to(BED_ACCESS)<1.05: return "Sleep"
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
	for i in range(Layout.GRID_COUNT+1):
		var value: float=Layout.GRID_MIN+float(i)*Layout.CELL
		world.box(edit_grid,Vector3(value,.063,0),Vector3(.012,.012,8),"#fff0c8")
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
