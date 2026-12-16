extends Node3D
const SeasonSystem = preload("res://Systems/SeasonSystem.gd")
const WeatherSystem = preload("res://Systems/WeatherSystem.gd")
const GroundMotion = preload("res://Systems/GroundMotion.gd")
const NatureVisuals = preload("res://Art/NatureVisuals.gd")
var nature := NatureVisuals.new()
var field_wood:=preload("res://Art/FieldWood.gd").new()
const Terrain=preload("res://Art/HillsTerrain.gd")
var terrain: Terrain

func ground_height(p: Vector2) -> float:
	return terrain.height(p) if terrain!=null and p.y< -3.5 else 0.0

# Low-poly storybook assets built from reusable Godot meshes and materials.
var materials: Dictionary = {}
var grass_texture: ImageTexture
var wood_texture: ImageTexture
var earth_texture: ImageTexture
var roof_texture: ImageTexture
var window_material: StandardMaterial3D
const Reactions=preload("res://Systems/HerdReactions.gd")
const PondGuests=preload("res://Art/PondGuests.gd")
var outing:=preload("res://Systems/DuckOuting.gd").new()
var winter_pond=preload("res://Systems/WinterPond.gd").new()
var pond_guests:PondGuests
var hills_stock:=preload("res://Art/HillsStock.gd").new()
var next_pond_frame:=-1.0
var pond_ripples: Array[Node3D]=[]
const COZY_PALETTE := {
	"#789f59":"#7ba64c","#91b963":"#94bd52","#719648":"#729a43","#a3c16b":"#9dc95b",
	"#598a43":"#467a39","#72a14c":"#77ad44","#9bbf65":"#a8cd5d",
	"#e3bf89":"#efd3a1","#b38758":"#b77c48","#557d4b":"#417439",
	"#41623e":"#294932","#805637":"#86532e","#b48a58":"#c89a64",
	"#a45d40":"#bd6346","#854830":"#a94e37","#c79a65":"#e0ad70",
	"#b9a17c":"#cbb088","#c8bea5":"#d6c9aa","#69b2b5":"#64bbc9",
	"#e7aaa5":"#efa6a8","#efbbb3":"#f8c3b9","#d78d91":"#e98d98",
	"#f0e2cc":"#fff0d6","#f6ead1":"#fff4dd","#f4ca64":"#ffcf68",
	"#ffe18a":"#ffe898","#54764a":"#68924e","#527748":"#6c9854","#42643d":"#537b44"
}
const WOOD_COLORS := ["#805637","#916943","#b38758","#795136","#b48a58","#815b3b","#997348","#785135","#c79a65","#af8050","#a48153","#bd9b68","#a88857","#c1a06d","#94683e","#b18c60","#b47749","#925734","#ae8556","#795435","#b88754","#a27447","#8c603c","#b88d5a","#8a603e","#b48a58"]
const ROOF_COLORS := ["#a45d40","#854830","#9c6443","#b47a4c","#97613d"]
# Explicit natural surfaces only: keep fruits, animal coats and faces unchanged.
const PAINTED_LEAVES := ["tree_dark","tree_mid","tree_light","tree_tip","tree_bright","#719747","#96b65d","#d09a48","#7d9d4c","#a8bd60","#dcb94c","#477f49","#78a65d","#c7794b","#64894d","#8ca85c","#b99752","#648d46","#99b458","#ba8b45","#5f8566","#91af79","#ae544b","#759a43","#a1bd58","#b09f49","#d09f49"]
const PAINTED_EARTH := ["#9c7350","#c69b69","#daaa6b","#a37349","#8b5e3a"]

# Seasonal materials are shared and recolored in place, not rebuilt each frame.
const SEASON_PALETTES := {
	"#789f59": ["#95bb69","#7ba64c","#b2a065","#dce7e9"],
	"#91b963": ["#a4c85e","#94bd52","#bba66b","#f1f5f4"],
	"#719648": ["#789b42","#729a43","#a99358","#d7e5e9"],
	"#a3c16b": ["#adca4f","#9dc95b","#cfb26b","#f5f8f6"],
	"#86ae69": ["#a0c17b","#86ae69","#b0a378","#d0dfe4"],
	"#8eb473": ["#a8c987","#8eb473","#b9aa81","#dce6e9"],
	"#80aa56": ["#a0c96d","#80aa56","#ba9e56","#d9e5e4"],
	"#759e4f": ["#9cbe65","#759e4f","#af9253","#d6e3e3"],
	"tree_dark": ["#699945","#467a39","#a06532","#a5b8b8"],
	"tree_mid": ["#8bb947","#77ad44","#cf8439","#c5d5d7"],
	"tree_light": ["#b3d45a","#a8cd5d","#e9b64d","#eff5f5"],
	"tree_tip": ["#95bf47","#77ad44","#d79a40","#d7e4e6"],
	"tree_bright": ["#c4da6a","#a8cd5d","#e9c363","#f3f7f7"],
	"#81b64f": ["#a6d274","#81b64f","#bb9b51","#e1ebeb"],
	"#a6cf63": ["#c0de85","#a6cf63","#d3b369","#f0f5f4"],
	"#6c9f43": ["#96bf63","#6c9f43","#a9904d","#d3e2e4"]
}
const SEASON_LIGHT := [Color("#fff1d2"),Color("#ffe6b4"),Color("#ffddb7"),Color("#e2efff")]
const SEASON_SKY := [Color("#b4dce7"),Color("#a8d9f2"),Color("#c4d6db"),Color("#dce8f1")]
var visual_season := -1
var snow_caps: Array[Node3D] = []
var seasonal_flowers: Array[Node3D] = []

func seasonal_color(key: String, season: int) -> Color:
	if SEASON_PALETTES.has(key):
		return Color(SEASON_PALETTES[key][clampi(season,0,3)])
	return Color(str(COZY_PALETTE.get(key,key)))

func update_season_visuals() -> void:
	var season: int = SeasonSystem.season(farm.day)
	if season==visual_season: return
	visual_season=season
	nature.season(season)
	for key in SEASON_PALETTES:
		if materials.has(key):
			materials[key].albedo_color=seasonal_color(key,season)
	for i in range(snow_caps.size()-1,-1,-1):
		if not is_instance_valid(snow_caps[i]): snow_caps.remove_at(i)
		else: snow_caps[i].visible=season==3
	for i in range(seasonal_flowers.size()-1,-1,-1):
		if not is_instance_valid(seasonal_flowers[i]): seasonal_flowers.remove_at(i)
		else: seasonal_flowers[i].visible=season<2

func add_snow_cap(roof: MeshInstance3D, height: float=.64) -> void:
	# Local dimensions follow the roof slope and scale, without collision.
	var cap := box(roof,Vector3(0,height,0),Vector3(.96,.24,.96),"#f3f7f7")
	cap.name="SeasonalSnowCap"
	cap.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cap.visible=SeasonSystem.season(farm.day)==3
	snow_caps.append(cap)

const Storybook=preload("res://Art/Storybook.gd")
const HillsGarden = preload("res://Art/HillsGarden.gd")
const HomeInterior = preload("res://Art/HalflingHome.gd")
const Care=preload("res://Systems/WaterCare.gd")
var care_scene:=Care.new()
var gestures:=preload("res://Art/FarmGestures.gd").new()
var lodgings:=preload("res://Art/Lodgings.gd").new()
var home: Node3D
var farmer: Node3D
var torso: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var chickens: Array[Node3D] = []
var beds: Array[Node3D] = []
var plants: Array[Node3D] = []
var soil_materials: Array[StandardMaterial3D] = []
var bed_state: Array[int] = []
var trade_display_state: Array[int]=[]
var cosmetic_frame := 0
var last_trade_revision:=-1
var last_packed_eggs:=-1
var previous_egg_count:=0
var egg_visual_state: Array[int]=[]
var poultry_trough_state: Array[int]=[]
var pig_trough_state: Array[int]=[]
var tree_crowns: Array[Node3D] = []
var crown_origins:=PackedVector3Array()
var tools: Array[Node3D] = []
var droplets: Array[Node3D] = []
var seeds_fx: Array[Node3D] = []
var camera: Camera3D
var pond_surface: MeshInstance3D
var farm: Node
var heading := 0.0
var rng := RandomNumberGenerator.new()
var sphere_mesh: SphereMesh
var box_mesh: BoxMesh
var cylinder_mesh: CylinderMesh
var cone_mesh: CylinderMesh
var camera_initialized := false
const CAMERA_OFFSETS := [Vector3(13,15,13),Vector3(0,15,18.384776),Vector3(14,7.5,14),Vector3(5,22,5)]
const CAMERA_ZOOMS := [1.0,.90,.76,1.18]
var active_camera_offset := Vector3(13,15,13)
var daylight: DirectionalLight3D
var farm_environment: Environment
var nest_visitor: Node3D
var behavior_rng := RandomNumberGenerator.new()
# Ground-plane collision footprints; birds intentionally never register here.
const PLAYER_RADIUS := .23
var obstacles: Array[Dictionary] = []
var nearby_obstacles: Array[Dictionary]=[]
var nearby_origin := Vector2.INF
const NEARBY_RANGE := 2.0

# Every intermediate axis step stays in this square. Keep the full list for
# long moves and out-of-map starts where clamping could move the player farther.
func motion_candidates(start: Vector2, motion: Vector2) -> Array:
	var low: float=farm.MAP_MIN+PLAYER_RADIUS
	var high: float=farm.MAP_MAX-PLAYER_RADIUS
	if motion.length_squared()>1.0 or start.x<low or start.y<low or start.x>high or start.y>high:
		return obstacles
	if start.distance_squared_to(nearby_origin)>1.0:
		nearby_origin=start
		nearby_obstacles.clear()
		for obstacle in obstacles:
			var half: Vector2=obstacle.half
			var diff: Vector2=(start-Vector2(obstacle.center)).abs()
			if diff.x<=half.x+PLAYER_RADIUS+NEARBY_RANGE and diff.y<=half.y+PLAYER_RADIUS+NEARBY_RANGE:
				nearby_obstacles.append(obstacle)
	return nearby_obstacles

func obstacle_ellipse(at: Vector2,radii: Vector2) -> void:
	nearby_origin=Vector2.INF
	obstacles.append({"center":at,"half":radii,"ellipse":true,"delivery":false})

func obstacle_box(at: Vector2,half: Vector2,delivery: bool=false) -> void:
	nearby_origin=Vector2.INF
	obstacles.append({"center":at,"half":half,"ellipse":false,"delivery":delivery})

func obstacle_clearance(pt: Vector2,obstacle: Dictionary) -> float:
	return GroundMotion.obstacle_clearance(pt,obstacle,PLAYER_RADIUS)

func can_step(from: Vector2,to: Vector2) -> bool:
	return GroundMotion.can_step(obstacles,from,to,PLAYER_RADIUS,Callable(farm,"delivery_item_count"))

func move_on_ground(from: Vector2,motion: Vector2) -> Vector2:
	return GroundMotion.move_on_ground(motion_candidates(from,motion),from,motion,PLAYER_RADIUS,float(farm.MAP_MIN),float(farm.MAP_MAX),Callable(farm,"delivery_item_count"))

var rooster_models: Array[Dictionary] = []
var chicks: Array[Node3D] = []
# One visitor at a time; each visit approaches, consumes and clears the station.
var care_kind := -1
var care_index := -1
var care_task := -1
var care_phase := 0
var care_elapsed := 0.0
var eggs_display: Array[Node3D] = []
var water_surface: Node3D
var grain_display: Node3D
var pigs: Array[Dictionary] = []
var pig_feed_mesh: Node3D
var pig_water_mesh: Node3D
var pig_visitor := -1
var pig_eat_elapsed := 0.0
var pig_pen_root: Node3D
var pig_pen_obstacles: Array[Dictionary]=[]
var pig_hopper_fill: Node3D
var manure_piles:Dictionary={}
var pig_product_display: Node3D
var pig_truffle_display: Node3D
var pig_pen_depth := 2.8
var pig_pen_width := 3.2
var pig_feed_at := Vector3.ZERO
var pig_water_at := Vector3.ZERO
var pig_pen_center := Vector3(-3.8,0,10.5)
var pig_mud_at := Vector3(-2.15,0,12.05)
var pig_search_at := Vector3(-5.65,0,12.2)
# All pig pen geometry, collisions and animation targets share one origin.
const PIG_PEN_ORIGIN := Vector3(-3.8,0,10.5)
const PIG_PEN_HALF_WIDTH := 3.2
const PIG_PEN_HALF_DEPTH := 2.8
const PIG_FEED_AT := PIG_PEN_ORIGIN+Vector3(-2.10,0,.15)
const PIG_WATER_AT := PIG_PEN_ORIGIN+Vector3(2.15,0,.15)
const PIG_MUD_AT := PIG_PEN_ORIGIN+Vector3(1.65,0,1.55)
var coop_root: Node3D
var nest_root: Node3D
var feeder_root: Node3D
var reserve_grain: Node3D
var coop_obstacles: Array[Dictionary] = []
var coop_fence_obstacles: Array[Dictionary]=[]
var chicken_nav: AStarGrid2D
var pig_nav: AStarGrid2D
var pig_wall_blocks: Array[Rect2]=[]
var chicken_nav_dirty := true
var pig_nav_dirty := true
const NAV_STEP := .25
var feeder_obstacles: Array[Dictionary] = []
var delivery_display: Node3D
var shipment_display: Node3D
var delivery_flag: Node3D
var delivery_groups: Array[Node3D]=[]
var shipment_groups: Array[Node3D]=[]
var construction_sites: Dictionary={}
var cow_models: Dictionary={}
var sheep_models: Dictionary={}
const MARKET_ROAD_Z := 6.68
var gift_party:Node3D
var gift_foal
var gift_lead:Node3D
var gift_walker:Node3D
var walking_feet:Array[Node3D]=[]
var merchant_cart: Node3D
var merchant_wave_arm: Node3D
var merchant_wheels: Array[Node3D]=[]
var pony_legs: Array[Node3D]=[]
var pony_head: Node3D

# Variant A: bake soft brush marks into the same four shared 64px textures.
# No screen overlay, animation uniform, extra lights or additional draw pass.
const Painterly=preload("res://Art/Painterly.gd")

func cozy_texture(kind: int) -> ImageTexture:
	return ImageTexture.create_from_image(Painterly.image(kind))

func material(hex: String) -> StandardMaterial3D:
	if materials.has(hex):
		return materials[hex]
	var mat := StandardMaterial3D.new()
	mat.albedo_color=seasonal_color(hex,SeasonSystem.season(farm.day))
	mat.roughness=.92
	mat.specular_mode=BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.metallic_specular=.20
	if hex=="#91b963":
		mat.albedo_texture=grass_texture
		mat.uv1_scale=Vector3(22,22,22)
	elif hex in WOOD_COLORS or hex in ["#557d4b","#69492e"]:
		mat.albedo_texture=wood_texture
		mat.uv1_scale=Vector3(2,1,1)
	elif hex in ROOF_COLORS:
		mat.albedo_texture=roof_texture
		mat.uv1_scale=Vector3(2,3,1)
	elif hex in ["#719648","#a3c16b"]:
		mat.albedo_texture=grass_texture
		mat.uv1_scale=Vector3(6,4,1)
	elif hex in PAINTED_LEAVES:
		mat.albedo_texture=grass_texture
		mat.uv1_scale=Vector3(1.5,1.5,1)
	elif hex in PAINTED_EARTH:
		mat.albedo_texture=earth_texture
		mat.uv1_scale=Vector3(1.5,1.5,1)
	elif hex=="#ffd58c":
		mat.emission_enabled=true
		mat.emission=Color("#ffc76f")
		mat.emission_energy_multiplier=.12
		window_material=mat
	materials[hex]=mat
	return mat

func group(parent: Node3D, at: Vector3=Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position=at
	return node

func mesh(parent: Node3D, shape: Mesh, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh=shape
	node.material_override=material(color)
	parent.add_child(node)
	node.position=at
	node.scale=size
	return node

func ball(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return mesh(parent,sphere_mesh,at,size,color)

func box(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return mesh(parent,box_mesh,at,size,color)

func cylinder(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return mesh(parent,cylinder_mesh,at,size,color)

func cone(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return mesh(parent,cone_mesh,at,size,color)

func rod(parent: Node3D, a: Vector3,b: Vector3,r: float,color: String) -> MeshInstance3D:
	var direction := b-a
	var node := cylinder(parent,(a+b)*.5,Vector3(r*2,direction.length(),r*2),color)
	if direction.length()>.001:
		node.quaternion=Quaternion(Vector3.UP,direction.normalized())
	return node

func set_quality(level: int) -> void:
	# Shared primitive meshes also cover batched instances. HUD and physics stay native.
	var segments := 12 if level==0 else 16
	if is_instance_valid(sphere_mesh) and sphere_mesh.radial_segments!=segments:
		sphere_mesh.radial_segments=segments
		sphere_mesh.rings=6 if level==0 else 9
		cylinder_mesh.radial_segments=12 if level==0 else 20
		cone_mesh.radial_segments=8 if level==0 else 10
	if is_instance_valid(daylight):
		daylight.shadow_enabled=level>0
		daylight.directional_shadow_max_distance=36 if level>0 else 12

# Batch immutable small meshes sharing a shape and material. Keep animated
# rigs, individual interactive objects, and dirt paths independent.
func batch_static(parent: Node3D,nodes: Array,measure_bounds:=false) -> void:
	var batches := {}
	for item in nodes:
		if not item is MeshInstance3D: continue
		var node: MeshInstance3D=item
		if node.mesh==null or node.material_override==null or node.get_child_count()>0: continue
		var key := "%d:%d" % [node.mesh.get_instance_id(),node.material_override.get_instance_id()]
		if not batches.has(key): batches[key]=[]
		batches[key].append(node)
	for key in batches:
		var list: Array=batches[key]
		if list.size()<2: continue
		var first: MeshInstance3D=list[0]
		var multi := MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=first.mesh
		multi.instance_count=list.size()
		for i in range(list.size()):
			var instance: MeshInstance3D=list[i]
			multi.set_instance_transform(i,instance.transform)
		# Static character bounds also work on the headless renderer.
		if measure_bounds:
			var bounds:=first.transform*first.get_aabb()
			for part in list:
				bounds=bounds.merge(part.transform*part.get_aabb())
			multi.custom_aabb=bounds
		var merged := MultiMeshInstance3D.new()
		merged.multimesh=multi
		merged.material_override=first.material_override
		merged.cast_shadow=first.cast_shadow
		parent.add_child(merged)
		for item in list:
			parent.remove_child(item)
			item.queue_free()

func shared_assets() -> Dictionary:
	return {"grass":grass_texture,"wood":wood_texture,"earth":earth_texture,"roof":roof_texture,"sphere":sphere_mesh,"box":box_mesh,"cylinder":cylinder_mesh,"cone":cone_mesh,"nature":nature.shared_assets()}

func setup(owner_node: Node,assets: Dictionary={}) -> void:
	farm=owner_node
	rng.seed=123
	behavior_rng.randomize()
	nature.configure(assets.get("nature",{}))
	if assets.is_empty():
		grass_texture=cozy_texture(0)
		wood_texture=cozy_texture(1)
		earth_texture=cozy_texture(2)
		roof_texture=cozy_texture(3)
		sphere_mesh=SphereMesh.new()
		sphere_mesh.radius=.5
		sphere_mesh.height=1
		sphere_mesh.radial_segments=16
		sphere_mesh.rings=9
		box_mesh=BoxMesh.new()
		box_mesh.size=Vector3.ONE
		cylinder_mesh=CylinderMesh.new()
		cylinder_mesh.top_radius=.5
		cylinder_mesh.bottom_radius=.5
		cylinder_mesh.height=1
		cylinder_mesh.radial_segments=20
		cylinder_mesh.rings=1
		cone_mesh=CylinderMesh.new()
		cone_mesh.top_radius=.04
		cone_mesh.bottom_radius=.5
		cone_mesh.height=1
		cone_mesh.radial_segments=10
		cone_mesh.rings=1
	else:
		grass_texture=assets.grass
		wood_texture=assets.wood
		earth_texture=assets.earth
		roof_texture=assets.roof
		sphere_mesh=assets.sphere
		box_mesh=assets.box
		cylinder_mesh=assets.cylinder
		cone_mesh=assets.cone
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#b4dce7")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#fff1df")
	environment.ambient_light_energy=.50
	env.environment=environment
	farm_environment=environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	daylight=sun
	add_child(sun)
	sun.rotation_degrees=Vector3(-52,-42,0)
	sun.light_color=Color("#fff1d2")
	sun.light_energy=.72
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=36
	sun.shadow_bias=.065
	sun.shadow_normal_bias=.55
	camera=Camera3D.new()
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=12.8
	camera.current=true
	camera.near=.1
	camera.far=80
	var ground_start := get_child_count()
	build_ground()
	var decorations := get_children().slice(ground_start)
	batch_static(self,decorations)
	build_house()
	if farm.cellar_built: build_cellar()
	build_pond()
	build_coop()
	build_economy_stations()
	build_carpenter()
	if farm.profile==farm.HILLS:
		lodgings.stable(self)
		if farm.orchard_level>0:
			preload("res://Art/OrchardGround.gd").build(self,farm.orchard_level)
			preload("res://Art/OrchardGround.gd").refresh_plants(self)
	build_pig_pen()
	if int(farm.cow_level)>0: build_cowshed()
	if int(farm.sheep_level)>0: build_sheep_barn()
	if farm.coop_built: ball(self,Vector3(7.5,.015,10.45),Vector3(.94,.025,.69),"#c8af83")
	# No tall vegetation in or in front of the chicken yard.
	for uv in [Vector2(.6,1.0),Vector2(1.7,.1),Vector2(4.5,.1),Vector2(8.7,.35),Vector2(10.3,1.2)]:
		if farm.profile==farm.HILLS and uv.x<3: continue
		if int(farm.house_level)>1 and uv.x<1.8 and uv.y<2.0: continue
		build_tree(Vector3(uv.x,0,uv.y))
	for i in range(int(farm.hens)):
		build_chicken(i)
	for i in range(int(farm.rooster_count)):
		build_rooster()
	for bed in farm.plots:
		build_bed(Vector2(bed.uv))
	build_farmer()
	if farm.profile!=farm.LEGACY: care_scene.well(self)
	if farm.profile!=farm.LEGACY: gestures.build(self)
	var race_showcase:=preload("res://Art/RaceShowcase.gd").new()
	add_child(race_showcase)
	race_showcase.setup(self)
	update_scene(0.0)
	if not nature.placed_counts.is_empty(): print("KENNEY_VISUALS ",nature.placed_counts)

# Continuous, hand-shaped dirt ribbons with soft grassy verges. Vertex colors
# and a batched scatter mesh keep the paths inexpensive on mobile.
func path_vertex(surface: SurfaceTool,point: Vector2,height: float,color: Color) -> void:
	surface.set_normal(Vector3.UP)
	surface.set_color(color)
	# Continuous world-space UVs, no seams at path segment joins.
	surface.set_uv(point/1.7)
	surface.add_vertex(Vector3(point.x,height,point.y))

func path_mesh(parent: Node3D,surface: SurfaceTool,node_name: String) -> void:
	var instance := MeshInstance3D.new()
	instance.name=node_name
	instance.mesh=surface.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	if node_name!="PathFlecks": mat.albedo_texture=earth_texture
	mat.roughness=1.0
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	instance.material_override=mat
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

func build_dirt_path(parent: Node3D,points: PackedVector2Array,width: float,height: float,seed_value: int,soil: Color,verge: Color) -> void:
	if points.size()<2: return
	var random := RandomNumberGenerator.new()
	random.seed=seed_value
	var samples := PackedVector2Array()
	for i in range(points.size()-1):
		var a: Vector2=points[maxi(0,i-1)]
		var b: Vector2=points[i]
		var c: Vector2=points[i+1]
		var d: Vector2=points[mini(points.size()-1,i+2)]
		var steps := maxi(2,ceili(b.distance_to(c)/.23))
		for j in range(steps):
			var t := float(j)/float(steps)
			samples.append(b.cubic_interpolate(c,a,d,t))
	samples.append(points[points.size()-1])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var scatter := SurfaceTool.new()
	scatter.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector2Array()
	var previous_colors := PackedColorArray()
	var flecks := 0
	for i in range(samples.size()):
		var center: Vector2=samples[i]
		var tangent := (samples[mini(samples.size()-1,i+1)]-samples[maxi(0,i-1)]).normalized()
		var lateral := Vector2(-tangent.y,tangent.x)
		var half_width := width*.5*(1.0+.07*sin(float(i)*.83)+.045*sin(float(i)*2.1))
		# Rounded ends, slightly irregular shoulders, worn golden center.
		var end_scale := .42 if i==0 or i==samples.size()-1 else ( .85 if i==1 or i==samples.size()-2 else 1.0)
		half_width*=end_scale
		var row := PackedVector2Array()
		var colors := PackedColorArray()
		var tone := random.randf_range(-.035,.035)
		for j in range(5):
			var across := float(j-2)*.5
			row.append(center+lateral*half_width*across)
			var color := verge if j==0 or j==4 else soil.lightened(.045+tone) if j==2 else soil.darkened(.08-tone)
			colors.append(color)
		if i>0:
			for j in range(4):
				path_vertex(surface,previous[j],height,previous_colors[j])
				path_vertex(surface,row[j],height,colors[j])
				path_vertex(surface,row[j+1],height,colors[j+1])
				path_vertex(surface,previous[j],height,previous_colors[j])
				path_vertex(surface,row[j+1],height,colors[j+1])
				path_vertex(surface,previous[j+1],height,previous_colors[j+1])
		previous=row
		previous_colors=colors
		if i>1 and i<samples.size()-2 and i%2==0:
			# Small irregular ochre and stone-colored flecks, all in one mesh.
			var at := center+lateral*half_width*random.randf_range(-.78,.78)
			var radius := random.randf_range(.022,.069)
			if i%6==0 and width>.8:
				# Broken stone edges and a shallow shaded bevel in the existing scatter mesh.
				var stone:=center+lateral*.09*sin(i)
				for k in 7:
					var a:=TAU*k/7.0
					var b:=TAU*(k+1)/7.0
					var p:=Vector2(.188*cos(a),.129*sin(a))
					var q:=Vector2(.188*cos(b),.129*sin(b))
					path_vertex(scatter,stone,height+.030,Color("#d3af83"))
					path_vertex(scatter,stone+p,height+.018,Color("#c79c71"))
					path_vertex(scatter,stone+q,height+.018,Color("#c79c71"))
					for edge in [p,q,q*1.15,p,q*1.15,p*1.15]:
						path_vertex(scatter,stone+edge,height+(.018 if edge==p or edge==q else .001),Color("#a87c55"))
			var tint := soil.darkened(random.randf_range(.12,.25)) if i%4==0 else soil.lightened(random.randf_range(.12,.28))
			for j in range(5):
				var angle := float(j)*TAU/5.0
				var next_angle := float(j+1)*TAU/5.0
				path_vertex(scatter,at,height+.001,tint)
				path_vertex(scatter,at+Vector2(cos(angle),sin(angle)*.65)*radius,height+.001,tint)
				path_vertex(scatter,at+Vector2(cos(next_angle),sin(next_angle)*.65)*radius,height+.001,tint)
			flecks+=1
	path_mesh(parent,surface,"DirtRibbon")
	if flecks>0: path_mesh(parent,scatter,"PathFlecks")

func build_ground() -> void:
	var flowers := group(self)
	flowers.name="SeasonalMeadowFlowers"
	flowers.visible=SeasonSystem.season(farm.day)<2
	seasonal_flowers.append(flowers)
	if farm.profile==farm.HILLS: HillsGarden.new().meadow(flowers)
	var extent: float=farm.MAP_SIZE
	var center: float=(float(farm.MAP_MIN)+float(farm.MAP_MAX))*.5
	box(self,Vector3(center,-.32,center),Vector3(extent+18,.55,extent+18),"#789f59")
	box(self,Vector3(center,-.12,center),Vector3(extent,.22,extent),"#91b963")
	var paths := group(self)
	paths.name="FarmPaths"
	var soil := Color("#daaa6b")
	var verge := Color("#a6bb58")
	# A through road keeps the full team parallel to the narrow coop fence.
	var road := PackedVector2Array()
	for x in [-10,-7,-4,-1,2,5,8,11,14,17,20,23,26,29,32]:
		road.append(Vector2(x,MARKET_ROAD_Z))
	build_dirt_path(paths,road,1.56,.012,210,soil,verge)
	# A worn apron joins the cellar steps and both counters.
	build_dirt_path(paths,PackedVector2Array([Vector2(-5.65,5.42),Vector2(-3.32,5.5),Vector2(-1.32,5.46),Vector2(.58,5.45),Vector2(2.45,5.16)]),1.52,.014,216,soil,verge)
	build_dirt_path(paths,PackedVector2Array([Vector2(4.5,.1),Vector2(4.35,2.3),Vector2(4.35,4.0),Vector2(4.35,5.6),Vector2(4.5,6.5),Vector2(4.5,8.5),Vector2(4.35,11.4),Vector2(4.5,13.7),Vector2(4.1,14.4),Vector2(2.1,14.4),Vector2(.15,14.4)]),1.30,.016,211,soil,verge)
	if farm.profile==farm.HILLS:
		build_dirt_path(paths,PackedVector2Array([Vector2(-1.5,-3.3),Vector2(-1.5,-1.7),Vector2(-2,.12),Vector2(-4.1,.64),Vector2(-4.33,2.6),Vector2(-4.45,5.55)]),.89,.025,492,soil,verge)
		terrain=Terrain.new()
		var ridge:=mesh(self,terrain.build(),Vector3.ZERO,Vector3.ONE,"#91b963")
		ridge.name="WalkableRidge"
	# Short branch to the round front door.
	build_dirt_path(paths,PackedVector2Array([Vector2(2.3,4.05),Vector2(2.45,4.65),Vector2(3.35,5.05),Vector2(4.35,5.05)]),1.14,.019,212,soil,verge)
	# Temporary comparison plaza, connected to the existing meadow walk.
	build_dirt_path(paths,PackedVector2Array([Vector2(14.55,17.5),Vector2(12.5,17.9),Vector2(10.0,18.75),Vector2(9.85,21.75)]),1.20,.023,215,soil,verge)
	# Meadow walks remain narrow and softly winding.
	build_dirt_path(paths,PackedVector2Array([Vector2(14.55,6.5),Vector2(14.5,10),Vector2(14.7,13.8),Vector2(14.55,17.5),Vector2(14.4,22),Vector2(14.6,26),Vector2(14.55,29.8)]),1.32,.022,213,soil,verge)
	build_dirt_path(paths,PackedVector2Array([Vector2(14.55,17.5),Vector2(16.5,17.7),Vector2(20.3,17.32),Vector2(25,17.6),Vector2(29.8,17.5)]),1.18,.025,214,soil,verge)
	for i in range(60):
		var x := rng.randf_range(-7.6,29.6)
		var z := rng.randf_range(-7.6,29.6)
		if absf(z-MARKET_ROAD_Z)<.75 or (x<2 and z>4.35 and z<6): continue
		if farm.profile==farm.HILLS and x<3 and z>=-3.5 and z<.5: continue
		if x>=0 and x<=22 and z>=0 and z<=22:
			continue
		if absf(x-PIG_PEN_ORIGIN.x)<4.2 and absf(z-PIG_PEN_ORIGIN.z)<4.1:
			continue
		var floor_y:=ground_height(Vector2(x,z))
		if i%3==0:
			if nature.place(self,"grass",Vector3(x,floor_y,z),.40,.23,float(i)*2.39996)==null:
				ball(self,Vector3(x,floor_y+.065,z),Vector3(.28,.11,.21),"#80aa56")
		else: ball(self,Vector3(x,floor_y+.065,z),Vector3(.28,.11,.21),"#80aa56")
		if i%3==0:
			if nature.place(flowers,"flower",Vector3(x,floor_y,z),.24,.25,float(i)*2.39996)==null:
				ball(flowers,Vector3(x,floor_y+.15,z),Vector3(.13,.11,.13),"#f3d37e" if i%2==0 else "#e5a1b0")
	for at in [Vector3(-5.6,0,-4.8),Vector3(-2.8,0,-5.7),Vector3(7.5,0,-4.5),Vector3(23.7,0,3.8),Vector3(26.0,0,10.7),Vector3(25.0,0,23.5),Vector3(17.5,0,26.8),Vector3(5.0,0,27.0),Vector3(-6.5,0,26.0)]:
		build_tree(at+Vector3.UP*ground_height(Vector2(at.x,at.z)))
	# Low orchard away from the hens.
	for i in range(7):
		build_tree(Vector3(16.2+float(i%4)*2.1,0,1.3+float(i/4)*2.0))
	for i in range(45):
		var x := rng.randf_range(11.3,21.7)
		var z := rng.randf_range(8.0,21.7)
		if absf(x-14.55)<.7 or absf(z-17.5)<.7:
			continue
		ball(self,Vector3(x,.065,z),Vector3(.28,.11,.21),"#80aa56")
		if i%3==0:
			ball(flowers,Vector3(x,.15,z),Vector3(.13,.11,.13),"#f3d37e" if i%2==0 else "#e5a1b0")
	# Small flowers and grass along the existing paths, clear of the crops.
	for i in range(12):
		var x := 3.1+float(i)*.63
		var side := -1.0 if i%2==0 else 1.0
		var z := MARKET_ROAD_Z+side*.96
		if x>4.65 and side<0: continue
		if x>6.0 and side>0: continue
		var at := Vector3(x,.022,z)
		ball(self,at+Vector3(0,.028,0),Vector3(.13,.065,.09),"#a69b83")
		if i%3==0:
			rod(flowers,at,at+Vector3(.12,.16,0),.014,"#4f813d")
			ball(flowers,at+Vector3(.12,.17,0),Vector3(.105,.075,.105),"#f3d37e" if i%2==0 else "#e5a1b0")
	for i in range(90):
		var x := rng.randf_range(.15,10.8)
		var z := rng.randf_range(.15,10.8)
		if x<1.6 and z>4.3 and z<6: continue
		if (x>4.65 and x<14.3 and z>2.65 and z<6.9) or (x>6 and z>7) or absf(z-MARKET_ROAD_Z)<.87 or absf(x-4.5)<.6:
			continue
		if Vector2(x,z).distance_to(Vector2(2.4,2.4))<2.1 or Vector2(x,z).distance_to(Vector2(2.2,7.3))<1.6:
			continue
		var at := Vector3(x,.065,z)
		if i%4==0:
			rod(flowers,at,at+Vector3(.03,.16,0),.018,"#4f813d")
			ball(flowers,at+Vector3(.03,.19,0),Vector3(.15,.09,.15),"#f3d37e" if i%2==0 else "#e5a1b0")
		else:
			ball(self,at,Vector3(.18,.09,.11),"#759e4f")
	# Curated low flower clumps away from roads, buildings and crop beds.
	for at in [Vector3(.45,.02,3.8),Vector3(.40,.02,4.2),Vector3(1.56,.02,4.52),Vector3(3.24,.02,5.85),Vector3(1.12,.02,9.20),Vector3(2.10,.02,10.6),Vector3(4.0,.02,1.6),Vector3(5.15,.02,2.25),Vector3(14.05,.02,2.2),Vector3(15.85,.02,5.1),Vector3(-4.52,.02,4.91),Vector3(-1.55,.02,7.0)]:
		flower_patch(self,at,3,int(absf(at.x*101.0+at.z*97.0)))
	batch_static(flowers,flowers.get_children())
	# Distant, low hills are behind the farm, never above the chickens.
	for i in range(15):
		var x := -10.0+i*2.7
		ball(self,Vector3(x,-.45,-11.1),Vector3(4.2,2.6,4.0),"#86ae69")
	for i in range(15):
		var z := -10.0+i*2.7
		if absf(z-MARKET_ROAD_Z)<2.8: continue
		ball(self,Vector3(-11.1,-.55,z),Vector3(4,2.3,4),"#8eb473")

# A tiny daisy cluster with sculpted petals; no separate physics or scripts.
func meadow_flower(parent: Node3D,at: Vector3,tone: String,height: float=.20) -> void:
	rod(parent,at,at+Vector3(.025,height,0),.014,"#538744")
	ball(parent,at+Vector3(-.055,height*.42,0),Vector3(.13,.045,.065),"#7cad49").rotation_degrees.z=-30
	var center := at+Vector3(.025,height,0)
	for k in range(5):
		var angle := float(k)*TAU/5.0
		ball(parent,center+Vector3(cos(angle)*.052,0,sin(angle)*.052),Vector3(.085,.045,.085),tone)
	ball(parent,center+Vector3(0,.026,0),Vector3(.074,.05,.074),"#efc45c")

func flower_patch(parent: Node3D,at: Vector3,count: int,seed_value: int) -> void:
	var patch := group(parent,at)
	patch.name="Wildflowers"
	patch.visible=SeasonSystem.season(farm.day)<2
	seasonal_flowers.append(patch)
	var random := RandomNumberGenerator.new()
	random.seed=seed_value
	for k in range(count):
		var pos := Vector3(random.randf_range(-.24,.24),0,random.randf_range(-.17,.17))
		var tone: String=["#fff0d6","#f2bbd4","#c1a0e3"][k%3]
		var height: float=random.randf_range(.13,.25)
		if nature.place(patch,"flower",pos,.22,height,float(k)*2.39996)==null:
			meadow_flower(patch,pos,tone,height)
	batch_static(patch,patch.get_children())

func lantern(parent: Node3D,at: Vector3,merge_into_home:=false) -> void:
	var lamp := group(parent,at)
	lamp.name="HalflingLantern"
	rod(lamp,Vector3(0,.19,-.12),Vector3(0,.19,0),.018,"#765439")
	rod(lamp,Vector3(0,.19,0),Vector3(0,.08,0),.016,"#765439")
	box(lamp,Vector3(0,-.045,0),Vector3(.17,.23,.17),"#ffd58c")
	for x in [-.09,.09]:
		for z in [-.09,.09]:
			box(lamp,Vector3(x,-.045,z),Vector3(.024,.27,.024),"#795136")
	box(lamp,Vector3(0,-.18,0),Vector3(.22,.04,.22),"#795136")
	cone(lamp,Vector3(0,.10,0),Vector3(.27,.12,.27),"#795136")
	if merge_into_home:
		for part in lamp.get_children(): part.reparent(parent,true)
	else:
		batch_static(lamp,lamp.get_children())

func decorate_burrow(home: Node3D) -> void:
	var trim := group(home)
	trim.name="CarvedDoorArch"
	# Individually colored stone blocks following the curve of the round entrance.
	for k in range(11):
		var a := PI*float(k)/10.0
		var stone := box(trim,Vector3(cos(a)*.59,.58+sin(a)*.59,1.74),Vector3(.17,.17,.15),["#c9ac85","#d8bd95","#bba07b"][k%3])
		stone.rotation.z=a-PI*.5
	for side in [-1,1]:
		var x := float(side)*.60
		for k in range(2):
			box(trim,Vector3(x,.23+float(k)*.17,1.72),Vector3(.15,.16,.13),"#c9ac85")
	lantern(home,Vector3(-1.43,.88,1.52),farm.profile==farm.HILLS)
	lantern(home,Vector3(1.43,.88,1.52),farm.profile==farm.HILLS)
	# Roof vegetation hugs the hill; leaves and flowers are static batched detail.
	var roof := group(home)
	roof.name="LivingRoof"
	for k in range(18):
		var a := float(k)*2.39996
		var radius := .25+float(k%5)*.11
		var x := cos(a)*1.80*radius
		var z := sin(a)*1.60*radius-.08
		var y := .80+1.125*sqrt(maxf(.04,1.0-pow(x/1.85,2)-pow((z+.08)/1.675,2)))
		for j in range(3):
			var leaf := ball(roof,Vector3(x+float(j-1)*.075,y+.025,z),Vector3(.12,.09,.19),["#81b64f","#a6cf63","#6c9f43"][j])
			leaf.rotation.y=a+float(j)*.7
		if k%4==0: meadow_flower(roof,Vector3(x,y,z),"#fff0d6",.11)
	batch_static(roof,roof.get_children())
	batch_static(trim,trim.get_children())
	# Low pots stay alongside the facade, not in the approach to the door.
	for side in [-1,1]:
		var planter := group(home,Vector3(float(side)*1.40,0,1.43))
		cylinder(planter,Vector3(0,.10,0),Vector3(.29,.20,.29),"#b8754e")
		cylinder(planter,Vector3(0,.20,0),Vector3(.31,.06,.31),"#d69d68")
		for k in range(3):
			meadow_flower(planter,Vector3(float(k-1)*.07,.22,0),"#c1a0e3",.16+float(k%2)*.07)
		batch_static(planter,planter.get_children())

func build_cellar() -> void:
	var at: Vector2=farm.CELLAR_POSITION
	var cellar := group(self,Vector3(at.x,0,at.y-1.10))
	cellar.name="RootCellar"
	obstacle_ellipse(Vector2(at.x,at.y-1.10),Vector2(1.05,.95))
	ball(cellar,Vector3(0,.39,-.08),Vector3(2.30,1.52,2.0),"#719648")
	ball(cellar,Vector3(0,.53,-.12),Vector3(2.14,1.42,1.87),"#a3c16b")
	box(cellar,Vector3(0,.47,.66),Vector3(1.28,.94,.33),"#b9a17c")
	box(cellar,Vector3(0,.43,.85),Vector3(.80,.86,.14),"#795136")
	for k in range(4):
		box(cellar,Vector3(-.285+float(k)*.19,.43,.94),Vector3(.17,.79,.055),"#b88754")
	for height in [.19,.66]:
		box(cellar,Vector3(0,height,.99),Vector3(.79,.07,.07),"#60452f")
	ball(cellar,Vector3(.25,.45,1.02),Vector3(.075,.075,.075),"#e6bb6c")
	for k in range(9):
		var angle := float(k)*PI/8.0
		var stone := box(cellar,Vector3(cos(angle)*.57,.48+sin(angle)*.52,.83),Vector3(.17,.18,.19),"#c9ac85")
		stone.rotation.z=angle-PI*.5
	lantern(cellar,Vector3(.80,.77,.71))
	for k in range(3):
		ball(cellar,Vector3(0,.05,1.14+float(k)*.28),Vector3(.85,.13,.28),"#c9b797")
	batch_static(cellar,cellar.get_children())

func build_cottage() -> void:
	var house:=group(self,Vector3(2.3,0,2.2))
	house.name="HumanCottage"
	for i in range(farm.house_level):
		var x: float=0.0 if i==0 else -1.60-float(i)*1.32
		var width: float=3.10 if i==0 else 1.32
		var height: float=2.04 if i==0 else 1.66
		var depth: float=3.18 if i==0 else 2.66
		obstacle_box(Vector2(2.3+x,2.2),Vector2(width*.5,depth*.5))
		box(house,Vector3(x,height*.5,0),Vector3(width,height,depth),"#e3bf89")
		for side in [-1,1]:
			var k:=float(side)
			var roof:=box(house,Vector3(x,height+.37,k*depth*.25),Vector3(width+.24,.14,depth*.64),"#a45d40" if side==1 else "#854830")
			roof.rotation_degrees.x=k*27
			add_snow_cap(roof)
			box(house,Vector3(x+k*(width*.5-.05),height*.5,depth*.5),Vector3(.1,height,.12),"#795136")
		box(house,Vector3(x,height-.07,depth*.5),Vector3(width,.15,.13),"#795136")
		for dx in ([-.96,.96] if i==0 else [0.0]):
			var at:=Vector3(x+dx,1.02,depth*.5)
			box(house,at,Vector3(.71,.81,.14),"#795136")
			box(house,at+Vector3(0,0,.08),Vector3(.58,.68,.04),"#ffd58c")
			box(house,at+Vector3(0,0,.12),Vector3(.05,.70,.04),"#795136")
			box(house,at+Vector3(0,0,.12),Vector3(.60,.05,.04),"#795136")
	box(house,Vector3(0,.92,1.62),Vector3(.96,1.84,.12),"#69492e")
	box(house,Vector3(0,.87,1.70),Vector3(.79,1.74,.07),"#557d4b")
	ball(house,Vector3(.28,.91,1.77),Vector3(.09,.09,.09),"#ebc16b")
	box(house,Vector3(.9,2.52,-.54),Vector3(.42,1.32,.42),"#997660")
	box(house,Vector3(.9,3.18,-.54),Vector3(.53,.13,.53),"#795136")
	batch_static(house,house.get_children())

func build_house() -> void:
	if farm.profile==farm.HUMAN:
		build_cottage()
		return
	var home := group(self,Vector3(2.3,0,2.2))
	home.name="HalflingBurrow"
	obstacle_ellipse(Vector2(2.3,2.2),Vector2(1.86,1.61))
	obstacle_ellipse(Vector2(2.3,3.55),Vector2(1.40,.43))
	ball(home,Vector3(0,.62,0),Vector3(3.9,2.5,3.4),"#719648")
	ball(home,Vector3(0,.80,-.08),Vector3(3.7,2.25,3.35),"#a3c16b")
	# The front wall and round timber door face the camera.
	ball(home,Vector3(0,.75,1.16),Vector3(3.0,1.65,.86),"#b38758")
	ball(home,Vector3(0,.75,1.43),Vector3(2.81,1.49,.48),"#e3bf89")
	var door := cylinder(home,Vector3(0,.58,1.70),Vector3(1.05,.14,1.05),"#69492e")
	door.rotation_degrees.x=90
	var green := cylinder(home,Vector3(0,.58,1.79),Vector3(.88,.09,.88),"#557d4b")
	green.rotation_degrees.x=90
	for i in range(-2,3):
		var x := i*.15
		var h := sqrt(.40*.40-x*x)
		rod(home,Vector3(x,.58-h,1.85),Vector3(x,.58+h,1.85),.012,"#41623e")
	if farm.profile==farm.HILLS:
		ball(home,Vector3(.21,.62,1.895),Vector3(.09,.09,.11),"#ebad45")
	else:
		ball(home,Vector3(.23,.58,1.89),Vector3(.11,.11,.08),"#ebc16b")
	for side in [-1,1]:
		var x := float(side)*.92
		var rim := cylinder(home,Vector3(x,.85,1.62),Vector3(.59,.13,.59),"#795136")
		rim.rotation_degrees.x=90
		var window := cylinder(home,Vector3(x,.85,1.70),Vector3(.46,.08,.46),"#ffd58c")
		window.rotation_degrees.x=90
		box(home,Vector3(x,.85,1.76),Vector3(.43,.035,.035),"#98663f")
		box(home,Vector3(x,.85,1.76),Vector3(.035,.43,.035),"#98663f")
		box(home,Vector3(x,.48,1.65),Vector3(.65,.19,.30),"#a27447")
		for i in range(4):
			ball(home,Vector3(x-.22+i*.14,.63,1.67),Vector3(.18,.16,.17),"#739b4f")
			ball(home,Vector3(x-.22+i*.14,.72,1.67),Vector3(.10,.09,.10),"#e79aa4" if i%2==0 else "#f2cd72")
	box(home,Vector3(.83,1.71,-.25),Vector3(.36,.90,.38),"#a79680")
	for i in range(3):
		box(home,Vector3(.83,1.4+i*.23,-.25),Vector3(.38,.025,.40),"#837563")
	box(home,Vector3(.83,2.18,-.25),Vector3(.49,.15,.49),"#d0bea5")
	for i in range(3):
		ball(home,Vector3(0,.055,1.98+i*.29),Vector3(.95+i*.08,.16,.28),"#c9b797")
	for i in range(6):
		var x := -1.35+i*.21
		var log := cylinder(home,Vector3(x,.12,.95),Vector3(.17,.55,.17),"#986944")
		log.rotation_degrees.x=90
	decorate_burrow(home)
	if farm.profile==farm.HILLS:
		var garden:=HillsGarden.new()
		garden.burrow(home)
		var vines:=group(home)
		vines.name="SpringVines"
		vines.visible=SeasonSystem.season(farm.day)<2
		seasonal_flowers.append(vines)
		garden.blossoms(vines)
	# The same round front door stays in place. New rooms extend west and back
	# beneath a continuous grassy hillside instead of adding floors.
	for k in range(1,int(farm.house_level)):
		var x := -1.55-float(k)*1.32
		var wing := group(home,Vector3(x,0,-.18))
		wing.name="BurrowWing%d" % k
		obstacle_ellipse(Vector2(2.3+x,2.02),Vector2(1.25,1.58))
		ball(wing,Vector3(.38,.63,-.17),Vector3(3.0,2.35,3.55),"#719648")
		ball(wing,Vector3(.38,.83,-.25),Vector3(2.94,2.11,3.45),"#a3c16b")
		ball(wing,Vector3(.24,.74,1.17),Vector3(1.89,1.46,.65),"#b38758")
		ball(wing,Vector3(.24,.74,1.40),Vector3(1.73,1.31,.32),"#e3bf89")
		var rim := cylinder(wing,Vector3(.24,.79,1.57),Vector3(.75,.13,.75),"#795136")
		rim.rotation_degrees.x=90
		var pane := cylinder(wing,Vector3(.24,.79,1.65),Vector3(.60,.07,.60),"#ffd58c")
		pane.rotation_degrees.x=90
		box(wing,Vector3(.24,.79,1.70),Vector3(.56,.035,.035),"#98663f")
		box(wing,Vector3(.24,.79,1.70),Vector3(.035,.56,.035),"#98663f")
		box(wing,Vector3(.24,.36,1.57),Vector3(.83,.20,.31),"#a27447")
		for j in range(5):
			ball(wing,Vector3(-.09+j*.16,.58,1.58),Vector3(.16,.18,.15),"#7eaa55")
			ball(wing,Vector3(-.09+j*.16,.67,1.58),Vector3(.12,.10,.10),"#e79aa4" if j%2==0 else "#f2cd72")
		for j in range(4):
			ball(wing,Vector3(-.38+j*.43,.045,2.04),Vector3(.38,.07,.27),"#c9b797")
		lantern(wing,Vector3(.86,.95,1.40),farm.profile==farm.HILLS)
		flower_patch(wing,Vector3(-.43,.03,1.75),3,610+k)
		if k>=2:
			box(wing,Vector3(.75,1.70,-.35),Vector3(.32,.85,.35),"#a79680")
			box(wing,Vector3(.75,2.15,-.35),Vector3(.44,.12,.43),"#d0bea5")
		if k==3:
			for j in range(5):
				box(wing,Vector3(-.7+j*.32,.24,2.48),Vector3(.07,.46,.07),"#997348")
			box(wing,Vector3(-.06,.22,2.48),Vector3(1.42,.09,.08),"#b58a54")
			box(wing,Vector3(-.06,.42,2.48),Vector3(1.42,.09,.08),"#b58a54")
			obstacle_box(Vector2(2.3+x-.06,2.02+2.48),Vector2(.71,.05))

		if farm.profile==farm.HILLS:
			# Group identical materials across extensions. Keep seasonal clusters independent.
			for part in wing.get_children():
				if part is MeshInstance3D: part.reparent(home,true)
	if farm.profile==farm.HILLS: batch_static(home,home.get_children())

func build_pond() -> void:
	var pond := group(self,Vector3(2.1,0,8.55))
	obstacle_ellipse(Vector2(2.1,8.55),Vector2(1.36,1.06))
	ball(pond,Vector3(0,.035,0),Vector3(2.65,.18,2.05),"#a9b191")
	if farm.profile==farm.HILLS: HillsGarden.new().bank(pond)
	if farm.profile==farm.HILLS:
		pond_guests=PondGuests.new()
		pond_guests.setup(self,pond)
	pond_surface=MeshInstance3D.new()
	pond_surface.name="TurquoisePond"
	pond_surface.mesh=Storybook.pool()
	pond_surface.scale=Vector3(1.225,1,.93)
	var water:=StandardMaterial3D.new()
	water.vertex_color_use_as_albedo=true
	water.roughness=.49
	pond_surface.material_override=water
	pond_surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pond.add_child(pond_surface)
	for i in range(12):
		var a := i*TAU/12
		if farm.profile==farm.HILLS and i==0: continue
		if nature.place(pond,"rock",Vector3(cos(a)*1.25,.005,sin(a)*.95),.32,.23,a)==null:
			ball(pond,Vector3(cos(a)*1.25,.12,sin(a)*.95),Vector3(.32,.23,.27),"#c8bea5")
	var lilies:=group(pond)
	lilies.name="WaterLilies"
	for i in range(4):
		var x := -.65+i*.38
		if pond_guests: x=(float(i)-1.5)*.24
		var z := sin(i*2.4)*(.12 if pond_guests else .42)
		ball(lilies,Vector3(x,.18,z),Vector3(.34,.035,.27),"#78a94e")
		if i%2==0:
			ball(lilies,Vector3(x,.24,z),Vector3(.15,.13,.15),"#edb0c9")
	# Delicate pink and ivory water lilies with a small, animated surface ripple.
	for point in [Vector3(-.48,.182,-.22),Vector3(.52,.182,.26)]:
		if pond_guests: point*=Vector3(.43,1,.46)
		for k in range(6):
			var angle := float(k)*TAU/6.0
			var petal := ball(lilies,point+Vector3(cos(angle)*.078,.045,sin(angle)*.078),Vector3(.13,.065,.09),"#fff0e3" if k%2==0 else "#efb0c9")
			petal.rotation.y=-angle
		ball(lilies,point+Vector3(0,.083,0),Vector3(.10,.055,.10),"#f3d37e")
	batch_static(lilies,lilies.get_children())
	if pond_guests: winter_pond.build(self,pond,lilies)
	var ripple_mesh := TorusMesh.new()
	ripple_mesh.inner_radius=.43
	ripple_mesh.outer_radius=.48
	ripple_mesh.rings=16
	ripple_mesh.ring_segments=6
	for i in range(2):
		var ripple := mesh(pond,ripple_mesh,Vector3(.28-float(i)*.55,.169,-.12+float(i)*.25),Vector3(.72,.035,.72),"#99d6d4")
		ripple.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pond_ripples.append(ripple)
	for i in range(6):
		var at := Vector3(-1.05+i*.13,.09,-.68)
		rod(pond,at,at+Vector3(.05,.4,0),.025,"#668b45")

func build_tree(at: Vector3) -> void:
	if farm.profile==farm.HILLS and farm.orchard_level>0 and farm.Orchard.BOUNDS.has_point(Vector2(at.x,at.z)): return
	var root := group(self,at)
	obstacle_ellipse(Vector2(at.x,at.z),Vector2(.16,.16))
	# Keep the decorative orchard, its fruit and animations unchanged.
	if not (at.x>=16.0 and at.x<24.0 and at.z<5.0):
		var imported:=nature.place(root,"tree",Vector3.ZERO,2.1,2.6,at.x*2.39996+at.z)
		if imported!=null:
			tree_crowns.append(imported)
			crown_origins.append(imported.global_position)
			return
	cylinder(root,Vector3(0,.67,0),Vector3(.29,1.34,.29),"#805637")
	rod(root,Vector3(0,.65,0),Vector3(.45,1.42,.12),.10,"#916943")
	rod(root,Vector3(0,.75,0),Vector3(-.43,1.42,-.15),.085,"#916943")
	var crown := group(root,Vector3(0,1.35,0))
	var fruit_group := group(crown)
	fruit_group.visible=SeasonSystem.season(farm.day)<2
	seasonal_flowers.append(fruit_group)
	ball(crown,Vector3(-.37,.10,0),Vector3(1.35,1.30,1.35),"tree_dark")
	ball(crown,Vector3(.38,.14,.12),Vector3(1.35,1.34,1.27),"tree_mid")
	ball(crown,Vector3(0,.57,-.15),Vector3(1.40,1.35,1.35),"tree_light")
	ball(crown,Vector3(.08,.14,.42),Vector3(1.21,.97,1.05),"tree_tip")
	ball(crown,Vector3(-.12,.37,-.48),Vector3(1.10,1.18,1.15),"tree_tip")
	for i in range(5):
		var a := float(i)*2.4
		var tuft := ball(crown,Vector3(cos(a)*.54,.48+sin(a*2.0)*.15,sin(a)*.54),Vector3(.47,.32,.49),"tree_bright" if i%2==0 else "tree_tip")
		tuft.rotation.y=a
		if at.x>=16.0 and at.x<24.0 and at.z<5.0:
			ball(fruit_group,Vector3(cos(a)*.79,.21+sin(a)*.21,sin(a)*.78),Vector3(.218,.213,.212),"#e34e2e")
	for k in range(3):
		var a := float(k)*TAU/3.0
		rod(root,Vector3(0,.14,0),Vector3(cos(a)*.31,.04,sin(a)*.31),.075,"#916943")
	for piece in crown.get_children():
		if piece is MeshInstance3D: piece.mesh=Storybook.canopy()
	crown.name="OrchardCrown"
	batch_static(fruit_group,fruit_group.get_children())
	batch_static(crown,crown.get_children())
	tree_crowns.append(crown)
	crown_origins.append(crown.global_position)

func poultry_obstacle(at: Vector2,half: Vector2,owned: Array[Dictionary]) -> void:
	var record := {"center":at,"half":half,"ellipse":false,"delivery":false}
	nearby_origin=Vector2.INF
	obstacles.append(record)
	owned.append(record)

func remove_poultry_obstacles(owned: Array[Dictionary]) -> void:
	for record in owned:
		nearby_origin=Vector2.INF
		obstacles.erase(record)
	owned.clear()

func replace_group(old: Node3D) -> void:
	if is_instance_valid(old):
		old.hide()
		old.queue_free()

func rebuild_coop() -> void:
	egg_visual_state.clear()
	poultry_trough_state.clear()
	care_scene.last_phase=-1
	replace_group(coop_root)
	remove_poultry_obstacles(coop_obstacles)
	remove_poultry_obstacles(coop_fence_obstacles)
	build_coop()
	rebuild_nests()

# A low halfling-sized management lectern with an open farm ledger.
func management_ledger(parent: Node3D,at: Vector3,pig: bool,animal_icon: String="") -> Node3D:
	var stand := group(parent,at)
	stand.name="PigLedger" if pig else "CoopLedger"
	var wood := "#936c43" if pig else "#ad8051"
	var dark := "#715035"
	box(stand,Vector3(0,.045,0),Vector3(.52,.09,.43),dark)
	for x in [-.17,.17]:
		box(stand,Vector3(x,.34,0),Vector3(.095,.60,.115),wood)
		box(stand,Vector3(x,.12,.02),Vector3(.16,.10,.31),dark)
	box(stand,Vector3(0,.27,0),Vector3(.38,.09,.10),dark)
	var desk := group(stand,Vector3(0,.67,0))
	desk.rotation_degrees.x=18
	box(desk,Vector3.ZERO,Vector3(.64,.095,.47),wood)
	box(desk,Vector3(0,.057,.218),Vector3(.65,.045,.045),dark)
	var book := group(desk,Vector3(0,.065,-.015))
	book.name="OpenBook"
	box(book,Vector3(0,.007,0),Vector3(.49,.042,.32),"#654c37" if pig else "#526c48")
	for side in [-1,1]:
		var k := float(side)
		var page := group(book,Vector3(k*.117,.045,0))
		page.rotation_degrees.z=-k*7
		box(page,Vector3.ZERO,Vector3(.229,.035,.287),"#f2dfb6")
		box(page,Vector3(0,.021,0),Vector3(.224,.007,.277),"#fff0ce")
		for line in range(5):
			var length := .150 if line<4 else .095
			box(page,Vector3(-.018,.027,-.085+float(line)*.040),Vector3(length,.003,.008),"#a99372")
		for line in range(3):
			box(page,Vector3(.116,-.005,-.075+float(line)*.07),Vector3(.004,.012,.06),"#c9b18a")
	box(book,Vector3(0,.045,0),Vector3(.018,.026,.29),"#cfb58c")
	box(book,Vector3(.017,.041,.148),Vector3(.024,.012,.10),"#ad5849")
	# Small inkwell and quill beside the ledger.
	cylinder(desk,Vector3(.265,.088,-.13),Vector3(.072,.065,.072),"#48564c")
	rod(desk,Vector3(.265,.10,-.13),Vector3(.295,.26,-.17),.009,"#ac8c63")
	var feather := ball(desk,Vector3(.295,.242,-.17),Vector3(.050,.13,.025),"#e5d4ad")
	feather.rotation_degrees.z=-12
	# Wooden plaque with the actual animal icon; no "Coop" lettering.
	box(stand,Vector3(0,.42,.09),Vector3(.39,.30,.055),dark)
	box(stand,Vector3(0,.42,.125),Vector3(.32,.23,.018),"#d8b98a")
	var emblem := Sprite3D.new()
	emblem.name="AnimalEmblem"
	emblem.texture=farm.icon_textures.get(animal_icon if not animal_icon.is_empty() else ("pig" if pig else "hen"))
	emblem.pixel_size=.0035
	emblem.position=Vector3(0,.42,.139)
	emblem.shaded=false
	stand.add_child(emblem)
	batch_static(stand,stand.get_children())
	return stand

func animal_node(kind: int,index: int) -> Node3D:
	if index<0: return null
	match kind:
		0:
			if index<chickens.size(): return chickens[index]
		1:
			if index<chicks.size(): return chicks[index]
		2:
			if index<rooster_models.size(): return rooster_models[index].root
		3:
			if index<pigs.size(): return pigs[index].root
		4:
			if index<farm.cow_data.size():
				var id: int=farm.cow_data[index].id
				if cow_models.has(id): return cow_models[id].root
		5:
			if index<farm.sheep_data.size():
				var id: int=farm.sheep_data[index].id
				if sheep_models.has(id): return sheep_models[id].root
	return null

func pig_trough_position(kind: int) -> Vector2:
	var at := pig_feed_at if kind==0 else pig_water_at
	return Vector2(at.x,at.z)

func build_animal_nav(pig: bool) -> AStarGrid2D:
	var nav := AStarGrid2D.new()
	var lower: Vector2
	var upper: Vector2
	var blockers: Array[Rect2]=[]
	if pig:
		lower=Vector2(pig_pen_center.x-pig_pen_width+.3,pig_pen_center.z-pig_pen_depth+.3)
		upper=Vector2(pig_pen_center.x+pig_pen_width-.3,pig_pen_center.z+pig_pen_depth-.3)
		blockers.assign(pig_wall_blocks)
	else:
		lower=Vector2(6.45,7.05)
		upper=Vector2(10.2+float(farm.coop_level-1)*1.12,11.15+float(farm.coop_level-1)*1.55)
		for i in range(int(farm.coop_level)):
			blockers.append(Rect2(Vector2(8.1+float(i)*1.12-.60,7.0),Vector2(1.20,1.08)))
		blockers.append(Rect2(Vector2(6.74,8.99),Vector2(.52,.52)))
		blockers.append(Rect2(Vector2(9.435,9.035),Vector2(.73,.43)))
		if int(farm.feeder_level)>1:
			blockers.append(Rect2(Vector2(6.67,8.61),Vector2(.66,.42)))
	var first := Vector2i(ceili(lower.x/NAV_STEP),ceili(lower.y/NAV_STEP))
	var last := Vector2i(floori(upper.x/NAV_STEP),floori(upper.y/NAV_STEP))
	nav.region=Rect2i(first,last-first+Vector2i.ONE)
	nav.cell_size=Vector2.ONE*NAV_STEP
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var id := Vector2i(x,y)
			var pos := Vector2(id)*NAV_STEP
			for rect in blockers:
				if rect.grow(.13 if pig else .07).has_point(pos):
					nav.set_point_solid(id,true)
					break
	return nav

func nearest_nav_cell(nav: AStarGrid2D,at: Vector2) -> Vector2i:
	var rounded := Vector2i(roundi(at.x/NAV_STEP),roundi(at.y/NAV_STEP))
	var first := nav.region.position
	var last := nav.region.end-Vector2i.ONE
	rounded=rounded.clamp(first,last)
	if not nav.is_point_solid(rounded): return rounded
	var best := rounded
	var best_distance := INF
	for y in range(maxi(first.y,rounded.y-5),mini(last.y,rounded.y+5)+1):
		for x in range(maxi(first.x,rounded.x-5),mini(last.x,rounded.x+5)+1):
			var id := Vector2i(x,y)
			if nav.is_point_solid(id): continue
			var distance := (Vector2(id)*NAV_STEP).distance_squared_to(at)
			if distance<best_distance:
				best_distance=distance
				best=id
	return best

func animal_nav(pig: bool) -> AStarGrid2D:
	if pig:
		if pig_nav_dirty or pig_nav==null:
			pig_nav=build_animal_nav(true)
			pig_nav_dirty=false
		return pig_nav
	if chicken_nav_dirty or chicken_nav==null:
		chicken_nav=build_animal_nav(false)
		chicken_nav_dirty=false
	return chicken_nav

func animal_step(root: Node3D,target: Vector3,speed: float,delta: float,pig: bool) -> Vector3:
	var planar := Vector3(root.position.x,0,root.position.z)
	var nav := animal_nav(pig)
	var start := nearest_nav_cell(nav,Vector2(planar.x,planar.z))
	var end := nearest_nav_cell(nav,Vector2(target.x,target.z))
	var cached_end: Vector2i=root.get_meta("nav_end",Vector2i(999,999))
	var cached_nav: int=root.get_meta("nav_grid",0)
	var path: Array=root.get_meta("nav_path",[])
	if cached_end!=end or cached_nav!=nav.get_instance_id():
		path.assign(nav.get_id_path(start,end))
		root.set_meta("nav_reachable",start==end or not path.is_empty())
		root.set_meta("nav_end",end)
		root.set_meta("nav_grid",nav.get_instance_id())
	# Move to the first safe waypoint; drop waypoints only after arrival.
	while not path.is_empty():
		var cell: Vector2i=path[0]
		var waypoint := Vector3(float(cell.x)*NAV_STEP,0,float(cell.y)*NAV_STEP)
		if planar.distance_to(waypoint)>.045:
			root.set_meta("nav_path",path)
			return planar.move_toward(waypoint,speed*delta)
		path.pop_front()
	root.set_meta("nav_path",path)
	# Exact interaction positions are retained if their nearest cell is usable.
	if not bool(root.get_meta("nav_reachable",false)): return planar
	var end_pos := Vector3(float(end.x)*NAV_STEP,0,float(end.y)*NAV_STEP)
	var dest := target if target.distance_to(end_pos)<.23 else end_pos
	return planar.move_toward(dest,speed*delta)

func call_destination(kind: int) -> Vector3:
	var at: Vector2=farm.player
	if kind==3:
		at.x=clampf(at.x,pig_pen_center.x-pig_pen_width+.50,pig_pen_center.x+pig_pen_width-.50)
		at.y=clampf(at.y,pig_pen_center.z-pig_pen_depth+(1.45 if not farm.pen_built else 1.9),pig_pen_center.z+pig_pen_depth-.50)
	else:
		at.x=clampf(at.x,6.65,10.05+float(farm.coop_level-1)*1.12)
		at.y=clampf(at.y,9.0,10.95+float(farm.coop_level-1)*1.55)
	var toward: Vector2=farm.player-at
	if toward.length()<.45:
		at.y+=.40 if kind==3 and at.y<pig_pen_center.z+pig_pen_depth-1.0 else (-.40 if kind==3 else .40)
	if kind==3:
		at.y=clampf(at.y,pig_pen_center.z-pig_pen_depth+(1.45 if not farm.pen_built else 1.9),pig_pen_center.z+pig_pen_depth-.50)
	else:
		at.y=clampf(at.y,9.0,10.95+float(farm.coop_level-1)*1.55)
	var nav := animal_nav(kind==3)
	var id := nearest_nav_cell(nav,at)
	return Vector3(float(id.x)*NAV_STEP,0,float(id.y)*NAV_STEP)

func is_called(kind: int,index: int) -> bool:
	if int(farm.called_id)<0 or int(farm.call_kind)!=kind or float(farm.clock)>float(farm.call_until): return false
	var record: Dictionary=farm.bird_record(kind,index)
	return not record.is_empty() and int(record.id)==int(farm.called_id)

# Tile courses are children of the sloped roof mesh and inherit its angle.
func cozy_roof_tiles(roof: MeshInstance3D) -> void:
	for k in range(4):
		var z := -.375+float(k)*.25
		box(roof,Vector3(0,.60,z),Vector3(.98,.24,.055),"#d4895f")
	for side in [-1,1]:
		box(roof,Vector3(float(side)*.47,.56,0),Vector3(.06,.32,1.02),"#8c4c35")
	batch_static(roof,roof.get_children())
	add_snow_cap(roof,.88)

func build_coop() -> void:
	chicken_nav_dirty=true
	coop_root=group(self,Vector3(8.1,0,7.55))
	var coop := group(coop_root,Vector3(0,0,.49))
	coop.scale.z=.64
	if not farm.coop_built: return
	poultry_obstacle(Vector2(8.1,8.04),Vector2(.65,.352),coop_obstacles)
	poultry_obstacle(Vector2(8.1,8.65),Vector2(.24,.28),coop_obstacles)
	for x in [-.46,.46]:
		for z in [-.32,.32]:
			box(coop,Vector3(x,.22,z),Vector3(.11,.44,.11),"#765036")
	box(coop,Vector3(0,.77,0),Vector3(1.25,.86,1.05),"#c79a65")
	for i in range(5):
		box(coop,Vector3(0,.42+i*.16,.54),Vector3(1.24,.025,.035),"#9b7048")
	for side in [-1,1]:
		var roof := box(coop,Vector3(float(side)*.35,1.37,0),Vector3(.91,.13,1.29),"#a45d40" if side<0 else "#854830")
		roof.rotation_degrees.z=-float(side)*29
		cozy_roof_tiles(roof)
	box(coop,Vector3(0,1.59,0),Vector3(.12,.12,1.32),"#78432e")
	ball(coop,Vector3(0,.65,.55),Vector3(.48,.60,.05),"#503b2a")
	var ramp := box(coop,Vector3(0,.22,.96),Vector3(.47,.08,.89),"#bd965f")
	ramp.rotation_degrees.x=26
	for i in range(4):
		box(coop,Vector3(0,.08+i*.09,1.33-i*.18),Vector3(.46,.045,.045),"#8b643d")
	# Additional wooden bays extend east without blocking the original entrance.
	for i in range(1,int(farm.coop_level)):
		var x := float(i)*1.12
		box(coop,Vector3(x,.66,0),Vector3(1.15,1.12,1.05),"#c79a65")
		for j in range(5):
			box(coop,Vector3(x,.22+j*.19,.54),Vector3(1.12,.025,.035),"#9b7048")
		for side in [-1,1]:
			var roof := box(coop,Vector3(x+float(side)*.30,1.37,0),Vector3(.78,.13,1.29),"#a45d40" if side<0 else "#854830")
			roof.rotation_degrees.z=-float(side)*29
			cozy_roof_tiles(roof)
		box(coop,Vector3(x,1.59,0),Vector3(.12,.12,1.32),"#78432e")
		box(coop,Vector3(x,.81,.56),Vector3(.36,.34,.06),"#795136")
		box(coop,Vector3(x,.81,.60),Vector3(.27,.25,.04),"#dfbc77")
		poultry_obstacle(Vector2(8.1+x,8.04),Vector2(.58,.352),coop_obstacles)
	batch_static(coop,coop.get_children())
	coop=coop_root
	# Enlarged open-front yard; a clear walking route remains between stations.
	var right := 2.4+float(int(farm.coop_level)-1)*1.12
	var depth := 3.9+float(int(farm.coop_level)-1)*1.55
	var left := -1.95
	var width := right-left
	for i in range(ceili(width/.65)+1):
		var x := left+width*float(i)/float(ceili(width/.65))
		box(coop,Vector3(x,.27,-.10),Vector3(.09,.54,.09),"#997348")
	for y in [.23,.42]:
		box(coop,Vector3((right+left)*.5,y,-.10),Vector3(width,.085,.08),"#b58a54")
	for side in [-1,1]:
		var x := left if side<0 else right
		for i in range(ceili(depth/.7)+1):
			if farm.profile==farm.HILLS and side<0 and absf(float(i)*depth/float(ceili(depth/.7))-2.63)<.45: continue
			box(coop,Vector3(x,.22,float(i)*depth/float(ceili(depth/.7))),Vector3(.09,.44,.09),"#997348")
		if farm.profile==farm.HILLS and side<0:
			for span in [Vector2(-.10,2.18),Vector2(3.08,depth)]:
				box(coop,Vector3(x,.22,(span.x+span.y)*.5),Vector3(.08,.08,span.y-span.x),"#b58a54")
			continue
		box(coop,Vector3(x,.22,(depth-.10)*.5),Vector3(.08,.08,depth+.10),"#b58a54")
	# Solid player fence segments. The gate is clear on every level.
	poultry_obstacle(Vector2(8.1+(left+right)*.5,7.45),Vector2(width*.5,.065),coop_fence_obstacles)
	for x in [left,right]:
		poultry_obstacle(Vector2(8.1+x,7.55+(depth-.10)*.5),Vector2(.065,(depth+.10)*.5),coop_fence_obstacles)
	# Front rails with a broad entrance; leave the feeder and water inside.
	for side in [-1,1]:
		var outer := left if side<0 else right
		var inner := -.75 if side<0 else .75
		var length := absf(outer-inner)
		poultry_obstacle(Vector2(8.1+(outer+inner)*.5,7.55+depth),Vector2(length*.5,.065),coop_fence_obstacles)
		for y in [.21,.40]:
			box(coop,Vector3((outer+inner)*.5,y,depth),Vector3(length,.08,.08),"#b58a54")
		for x in [outer,inner]:
			box(coop,Vector3(x,.27,depth),Vector3(.10,.54,.10),"#997348")
	var ledger_at: Vector2=farm.coop_ledger_position()
	management_ledger(coop,Vector3(ledger_at.x-8.1,0,ledger_at.y-7.55),false)
	poultry_obstacle(ledger_at,Vector2(.27,.23),coop_fence_obstacles)
	batch_static(coop,coop.get_children())

func brooding_position(slot: int) -> Vector3:
	return Vector3(8.1,.13,8.85) if slot==0 else Vector3(10.55+float((slot-1)%2)*.7,.13,8.85+floorf(float(slot-1)/2.0)*.66)

func rebuild_nests() -> void:
	egg_visual_state.clear()
	replace_group(nest_root)
	nest_root=group(self)
	eggs_display.clear()
	for i in range(int(farm.incubation_capacity())):
		var at := Vector3(8.1,0,8.85) if i==0 else Vector3(10.55+float((i-1)%2)*.7,0,8.85+floorf(float(i-1)/2.0)*.66)
		var nest := group(nest_root,at)
		ball(nest,Vector3(0,.07,0),Vector3(.67,.14,.56),"#d3ae6b")
		ball(nest,Vector3(0,.13,0),Vector3(.51,.10,.41),"#9c793f")
		for j in range(6):
			var a := j*TAU/6
			eggs_display.append(ball(nest,Vector3(cos(a)*.15,.22,sin(a)*.13),Vector3(.13,.19,.13),"#fff0d6"))

	previous_egg_count=eggs_display.size()

func rebuild_feeder() -> void:
	poultry_trough_state.clear()
	chicken_nav_dirty=true
	replace_group(feeder_root)
	remove_poultry_obstacles(feeder_obstacles)
	feeder_root=group(self,Vector3(7,0,9.25))
	var feeder := feeder_root
	feeder.visible=bool(farm.coop_built)
	cylinder(feeder,Vector3(0,.08,0),Vector3(.52,.16,.52),"#ad7446")
	cylinder(feeder,Vector3(0,.17,0),Vector3(.42,.035,.42),"#72502f")
	grain_display=group(feeder,Vector3(0,.20,0))
	for i in range(7):
		var a := i*2.4
		ball(grain_display,Vector3(cos(a)*.13,.01,sin(a)*.13),Vector3(.065,.04,.055),"#eed08a")
	reserve_grain=null
	if int(farm.feeder_level)>1:
		var height := .68 if int(farm.feeder_level)==2 else 1.02
		var width := .48 if int(farm.feeder_level)==2 else .65
		var hopper := group(feeder,Vector3(0,0,-.43))
		box(hopper,Vector3(0,height*.5,0),Vector3(width,height,.38),"#b88d5a")
		for side in [-1,1]:
			box(hopper,Vector3(float(side)*width*.47,height*.5,0),Vector3(.05,height+.04,.42),"#805637")
		box(hopper,Vector3(0,height+.035,0),Vector3(width+.12,.10,.50),"#8c5938")
		box(hopper,Vector3(0,height*.53,.205),Vector3(width*.58,height*.62,.026),"#624d37")
		reserve_grain=box(hopper,Vector3(0,height*.22,.224),Vector3(width*.51,height*.56,.027),"#e4be71")
		# Raised hopper body is solid; bowl and front access stay walkable.
		poultry_obstacle(Vector2(7,8.82),Vector2(width*.5,.21),feeder_obstacles)


func trade_crate(parent: Node3D,at: Vector3,size: Vector3) -> Node3D:
	var crate := group(parent,at)
	box(crate,Vector3(0,size.y*.18,0),Vector3(size.x,size.y*.35,size.z),"#b78c59")
	for side in [-1,1]:
		var k := float(side)
		box(crate,Vector3(k*size.x*.46,size.y*.62,0),Vector3(.045,size.y*.8,size.z),"#a47748")
		box(crate,Vector3(0,size.y*.62,k*size.z*.46),Vector3(size.x,size.y*.8,.045),"#c39a63")
		for x in [-.34,.34]:
			box(crate,Vector3(size.x*x,size.y*.62,k*size.z*.49),Vector3(.04,size.y*.92,.035),"#825837")
	return crate

func trade_goods(parent: Node3D,kind: int) -> void:
	if kind==2:
		ball(parent,Vector3(0,.15,0),Vector3(.31,.30,.34),"#d5b883")
		ball(parent,Vector3(0,.31,0),Vector3(.12,.09,.13),"#c4a06d")
		rod(parent,Vector3(-.065,.27,0),Vector3(.065,.27,0),.018,"#8c6841")
		ball(parent,Vector3(0,.18,.165),Vector3(.14,.11,.025),"#e8c66f")
		return
	var crate := trade_crate(parent,Vector3.ZERO,Vector3(.36,.20,.36))
	for i in range(4):
		var x := -.085+float(i%2)*.17
		var z := -.075+float(i/2)*.15
		if kind==0:
			var carrot := cone(crate,Vector3(x,.23,z),Vector3(.085,.20,.085),"#e89139")
			carrot.rotation_degrees.x=75
			ball(crate,Vector3(x,.27,z+.055),Vector3(.075,.075,.075),"#639744")
		elif kind==1:
			ball(crate,Vector3(x,.235,z),Vector3(.12,.16,.12),"#f3e5c4")
		else:
			ball(crate,Vector3(x,.22,z),Vector3(.115,.10,.10),"#70523e")

func trade_parcel(parent: Node3D,kind: int) -> void:
	if kind==2:
		ball(parent,Vector3(0,.20,0),Vector3(.32,.40,.34),"#c9b081")
		ball(parent,Vector3(0,.40,0),Vector3(.12,.07,.14),"#b89b6d")
		rod(parent,Vector3(-.07,.35,0),Vector3(.07,.35,0),.018,"#755236")
	else:
		box(parent,Vector3(0,.13,0),Vector3(.29,.26,.29),"#d8b27b")
		box(parent,Vector3(0,.14,0),Vector3(.055,.28,.30),"#906b48")
		box(parent,Vector3(0,.13,.151),Vector3(.13,.10,.013),"#e9d8b3")
		ball(parent,Vector3(0,.14,.164),Vector3(.065,.065,.016),"#e28d3b" if kind==0 else "#bd9b42")

func build_economy_stations() -> void:
	var post: Vector2=farm.station_position(0)
	var dispatch: Vector2=farm.station_position(1)
	var mail := group(self,Vector3(post.x,0,post.y))
	mail.name="TradingPost"
	obstacle_box(post+Vector2(-.28,-.06),Vector2(.57,.26))
	obstacle_box(post+Vector2(.46,.12),Vector2(.26,.22),true)
	box(mail,Vector3(0,.41,0),Vector3(.16,.82,.16),"#8e653e")
	box(mail,Vector3(0,.82,0),Vector3(.55,.35,.37),"#547b58")
	var roof_a := box(mail,Vector3(-.14,1.03,0),Vector3(.36,.09,.46),"#b47749")
	roof_a.rotation_degrees.z=28
	add_snow_cap(roof_a)
	var roof_b := box(mail,Vector3(.14,1.03,0),Vector3(.36,.09,.46),"#925734")
	roof_b.rotation_degrees.z=-28
	add_snow_cap(roof_b)
	box(mail,Vector3(0,.88,.197),Vector3(.32,.045,.02),"#303e31")
	# Flag is raised only while supplies are waiting.
	delivery_flag=group(mail,Vector3(.30,.83,0))
	box(delivery_flag,Vector3(0,.16,0),Vector3(.045,.32,.045),"#81583d")
	box(delivery_flag,Vector3(.10,.29,0),Vector3(.20,.13,.035),"#bc5844")
	# Compact notice board, with pinned parchment under a wooden roof.
	var board := group(mail,Vector3(-.60,0,-.18))
	box(board,Vector3(0,.42,0),Vector3(.09,.84,.09),"#8a603e")
	box(board,Vector3(0,.71,0),Vector3(.43,.39,.09),"#96673e")
	box(board,Vector3(0,.71,.055),Vector3(.35,.30,.02),"#d9b98b")
	for i in range(2):
		box(board,Vector3(-.075+i*.15,.72,.071),Vector3(.11,.20,.01),"#f2dfb6")
		box(board,Vector3(-.075+i*.15,.75,.079),Vector3(.07,.015,.008),"#a48b61")
	box(board,Vector3(0,.94,0),Vector3(.54,.075,.21),"#92603d")
	# Supply platform and item-specific parcels.
	box(mail,Vector3(.39,.045,.12),Vector3(.66,.09,.46),"#b18c60")
	delivery_display=group(mail,Vector3(.39,.09,.12))
	for k in range(3):
		var category := group(delivery_display)
		delivery_groups.append(category)
		for j in range(3):
			var parcel := group(category,Vector3(-.20+float(k)*.20,float(j/2)*.24,-.11+float(j%2)*.22))
			parcel.scale=Vector3.ONE*.72
			trade_parcel(parcel,k)
	var shipping := group(self,Vector3(dispatch.x,0,dispatch.y))
	shipping.name="ShippingStation"
	obstacle_box(dispatch,Vector2(.68,.44))
	var canvas:=StandardMaterial3D.new()
	canvas.albedo_texture=Storybook.striped_canvas()
	canvas.roughness=1
	box(shipping,Vector3(0,.075,0),Vector3(1.38,.15,.87),"#ae8556")
	for side in [-1,1]:
		var k := float(side)
		box(shipping,Vector3(k*.62,.58,-.34),Vector3(.10,1.12,.10),"#795435")
		box(shipping,Vector3(k*.62,.58,.34),Vector3(.10,1.12,.10),"#795435")
		var roof := box(shipping,Vector3(0,1.23,k*.26),Vector3(1.54,.12,.62),"#b47a4c" if side<0 else "#97613d")
		roof.rotation_degrees.x=k*18
		roof.name="CanvasFront" if side>0 else "CanvasBack"
		roof.material_override=canvas
		add_snow_cap(roof)
	box(shipping,Vector3(0,1.34,0),Vector3(1.60,.09,.10),"#795033")
	# Matching green canvas valance and a short plank loading step.
	for i in range(9):
		var shade:="#63844b" if i%2==0 else "#ffedba"
		var x:=(i-4)*.171
		box(shipping,Vector3(x,1.113,.54),Vector3(.171,.104,.045),shade)
		ball(shipping,Vector3(x,1.064,.54),Vector3(.17,.148,.055),shade)
	for i in range(3):
		box(shipping,Vector3(0,.028,.53+.14*i),Vector3(1.42,.045,.128),"#b88c57" if i%2==0 else "#c99d68")
	batch_static(shipping,shipping.get_children())
	# Merchant's sign on the front and a low loading shelf.
	box(shipping,Vector3(0,.98,.44),Vector3(.50,.21,.08),"#8c603c")
	box(shipping,Vector3(0,.98,.487),Vector3(.38,.12,.015),"#d8b986")
	for k in range(3):
		box(shipping,Vector3(-.12+.12*k,.98,.50),Vector3(.07,.065,.015),"#8c603c")
	shipment_display=group(shipping,Vector3(0,.15,0))
	for k in range(4):
		var category := group(shipment_display,Vector3(-.46+float(k)*.30,0,.03))
		shipment_groups.append(category)
		for j in range(3):
			var pack := group(category,Vector3(0,float(j/2)*.22,-.18+float(j%2)*.37))
			pack.scale=Vector3.ONE*.77
			trade_goods(pack,k)
	build_merchant()
	rebuild_nests()
	rebuild_feeder()
	var trough := group(self,Vector3(9.8,0,9.25))
	trough.visible=bool(farm.coop_built)
	box(trough,Vector3(0,.12,0),Vector3(.73,.24,.43),"#9b7954")
	box(trough,Vector3(0,.245,0),Vector3(.61,.025,.32),"#624d37")
	water_surface=box(trough,Vector3(0,.27,0),Vector3(.60,.026,.32),"#77c0d0")
	delivery_display.hide()
	shipment_display.hide()
	grain_display.hide()
	water_surface.hide()

func build_merchant() -> void:
	merchant_cart=group(self)
	merchant_cart.name="MorningMerchant"
	# Wheel hubs must clear the field edge at 6 and the fence at 7.385.
	merchant_cart.scale=Vector3.ONE*.94
	merchant_cart.rotation.y=-PI*.5
	# Low, open, four-wheeled wooden cart; no canopy.
	var wagon := group(merchant_cart,Vector3(0,0,-.88))
	box(wagon,Vector3(0,.37,0),Vector3(1.02,.12,1.36),"#9e7148")
	for side in [-1,1]:
		var k := float(side)
		box(wagon,Vector3(k*.48,.56,0),Vector3(.085,.30,1.36),"#b38858")
		for z in [-.46,.46]:
			var wheel := group(wagon,Vector3(k*.55,.28,z))
			merchant_wheels.append(wheel)
			var tire := cylinder(wheel,Vector3.ZERO,Vector3(.54,.10,.54),"#604736")
			tire.rotation_degrees.z=90
			var disc := cylinder(wheel,Vector3(k*.055,0,0),Vector3(.43,.025,.43),"#b38655")
			disc.rotation_degrees.z=90
			for i in range(4):
				var angle := float(i)*TAU/4
				rod(wheel,Vector3(k*.076,0,0),Vector3(k*.076,sin(angle)*.20,cos(angle)*.20),.022,"#795638")
		rod(merchant_cart,Vector3(k*.39,.42,-.33),Vector3(k*.34,.40,.71),.038,"#875e3a")
	box(wagon,Vector3(0,.55,-.65),Vector3(.99,.31,.08),"#a87a4d")
	box(wagon,Vector3(0,.65,.38),Vector3(.90,.10,.28),"#a97949")
	for i in range(3):
		var cargo := group(wagon,Vector3(-.30+i*.30,.44,-.30))
		trade_parcel(cargo,i)
	# Halfling driver, same short broad proportions as the current farmer.
	var driver := group(wagon,Vector3(0,.70,.38))
	driver.name="HalflingMerchant"
	driver.scale=Vector3.ONE*1.15
	ball(driver,Vector3(0,.26,0),Vector3(.43,.43,.32),"#9b6946")
	halfling.head(driver,Vector3(0,.69,.04))
	for side in [-1,1]:
		var k := float(side)
		ball(driver,Vector3(k*.13,.09,.19),Vector3(.18,.17,.27),"#76563f")
		halfling.bare_foot(driver,Vector3(k*.14,.02,.36),k)
		if side==1:
			merchant_wave_arm=group(driver,Vector3(.21,.34,0))
			rod(merchant_wave_arm,Vector3.ZERO,Vector3(.04,-.12,.33),.065,"#e1c49c")
			ball(merchant_wave_arm,Vector3(.04,-.12,.33),Vector3(.11,.12,.11),"#e9ba8c")
		else: rod(driver,Vector3(k*.21,.34,.0),Vector3(k*.25,.22,.33),.065,"#e1c49c")
		rod(merchant_cart,Vector3(k*.25,.92,-.10),Vector3(k*.20,.72,1.0),.012,"#684b35")
	# Stocky little pony, approximately halfling shoulder height, with short legs.
	var pony := group(merchant_cart,Vector3(0,0,.87))
	pony.name="MiniaturePony"
	ball(pony,Vector3(0,.55,0),Vector3(.59,.60,.91),"#a67950")
	ball(pony,Vector3(0,.73,.28),Vector3(.36,.54,.39),"#b88d61")
	pony_head=group(pony,Vector3(0,.93,.43))
	ball(pony_head,Vector3(0,0,0),Vector3(.37,.39,.49),"#b68a60")
	ball(pony_head,Vector3(0,-.13,.19),Vector3(.32,.22,.28),"#ddc1a0")
	for side in [-1,1]:
		var k := float(side)
		var ear := cone(pony_head,Vector3(k*.12,.21,-.035),Vector3(.095,.22,.09),"#a47750")
		ear.rotation_degrees.z=-k*16
		ball(pony_head,Vector3(k*.158,.045,.10),Vector3(.045,.06,.04),"#43332a")
		for z in [-.29,.29]:
			var leg := group(pony,Vector3(k*.19,.39,z))
			pony_legs.append(leg)
			box(leg,Vector3(0,-.16,0),Vector3(.14,.33,.15),"#98704b")
			box(leg,Vector3(0,-.32,.025),Vector3(.16,.10,.18),"#604636")
	for i in range(5):
		ball(pony,Vector3(0,.97-float(i)*.07,.10-float(i)*.068),Vector3(.17,.18,.20),"#735039")
	ball(pony,Vector3(0,.38,-.50),Vector3(.17,.45,.20),"#735039")
	box(pony,Vector3(0,.63,.26),Vector3(.62,.10,.09),"#71513a")
	merchant_cart.hide()

func show_gift_party(walk:float,moving:bool) -> void:
	var cart:bool=farm.pony_cart
	if not is_instance_valid(gift_party):
		gift_party=group(self)
		gift_party.name="PonyHandover"
		gift_foal=preload("res://Art/HillsPony.gd").new()
		gift_foal.build(self,gift_party,Vector3(0,0,-2.61 if cart else -1.32))
		gift_foal.root.rotation.y=0
		gift_lead=rod(gift_party,Vector3(0,.62,-2.11 if cart else -.82),Vector3(0,.46,-1.47) if cart else Vector3(.26,.55,-.12),.022,"#966138")
		if not cart:
			gift_walker=group(gift_party)
			halfling.head(gift_walker,Vector3(0,.96,0))
			ball(gift_walker,Vector3(0,.52,0),Vector3(.48,.54,.35),"#9b6946")
			for side in [-1,1]:
				var foot:=group(gift_walker,Vector3(.12*side,.35,0))
				walking_feet.append(foot)
				rod(foot,Vector3.ZERO,Vector3(0,-.23,0),.09,"#76563f")
				halfling.bare_foot(foot,Vector3(0,-.27,.06),float(side))
				rod(gift_walker,Vector3(.18*side,.63,0),Vector3(.26*side,.48,-.12),.066,"#e1c49c")
	gift_party.transform=merchant_cart.transform
	gift_party.visible=true
	merchant_cart.visible=cart
	gift_foal.root.visible=farm.pony_state.is_empty()
	gift_lead.visible=gift_foal.root.visible
	gift_foal.update(0,farm.day_elapsed)
	gift_foal.root.position.y=.075+(.03*absf(sin(walk)) if moving else 0.0)
	for i in walking_feet.size():
		walking_feet[i].rotation.x=sin(walk+i*PI)*.5 if moving else 0.0

func update_merchant() -> void:
	if not is_instance_valid(merchant_cart): return
	if gift_party!=null: gift_party.visible=false
	var elapsed: float=farm.day_elapsed
	merchant_cart.visible=int(farm.merchant_day)==int(farm.day) and elapsed<16.0
	if not merchant_cart.visible: return
	var arrival: float=farm.MERCHANT_ARRIVAL
	var departure := arrival+3.0
	var moving := elapsed<arrival or elapsed>departure
	if is_instance_valid(merchant_wave_arm):
		var waving := elapsed>=4.0 and elapsed<10.0
		merchant_wave_arm.rotation.x=-1.85 if waving else 0.0
		merchant_wave_arm.rotation.z=.45+sin(elapsed*8.0)*.35 if waving else 0.0
	var stop: float=(farm.station_position(0).x+farm.station_position(1).x)*.5
	# The welcome visit stops on the lane in front of the burrow, in portrait view.
	if farm.profile==farm.HILLS and not farm.sandbox_mode and farm.day==1: stop=2.3
	var handover:bool=farm.profile==farm.HILLS and not farm.sandbox_mode and farm.day==farm.PonyCare.ARRIVAL
	if handover: stop=1.2 if farm.pony_cart else 1.65
	var entry: float=farm.MAP_MAX+2.0
	var exit_x: float=farm.MAP_MIN-2.0
	var x := stop
	if elapsed<arrival:
		var t := elapsed/arrival
		# Ease to a stop without reversing the pony or swinging the rear axle.
		x=lerpf(entry,stop,t+t*t*(1.0-t))
	elif elapsed>departure:
		var t := (elapsed-departure)/(16.0-departure)
		x=lerpf(stop,exit_x,t*t*(2.0-t))
	merchant_cart.position=Vector3(x,0,MARKET_ROAD_Z)
	var distance := (entry-x)/merchant_cart.scale.z
	var walk := distance*7.0
	if handover: show_gift_party(walk,moving)
	for i in range(pony_legs.size()):
		pony_legs[i].rotation.x=sin(walk+float(i%2)*PI+float(i/2)*PI)*.38 if moving else 0.0
	pony_head.rotation.x=sin(walk*.5)*.045 if moving else .025
	for wheel in merchant_wheels:
		wheel.rotation.x=distance/.27

func update_trade_displays() -> void:
	update_merchant()
	if last_trade_revision==farm.stock.trade_revision and last_packed_eggs==farm.shipping_eggs: return
	last_trade_revision=farm.stock.trade_revision
	last_packed_eggs=farm.shipping_eggs
	# Read the canonical storage directly instead of resolving old save aliases every frame.
	var incoming: Dictionary=farm.stock.locations.deliveries
	var outgoing: Dictionary=farm.stock.locations.shipment
	var deliveries := [int(incoming.seeds)+int(incoming.carrots)+int(incoming.potato_seeds)+int(incoming.cabbage_seeds)+int(incoming.cucumber_seeds)+int(incoming.strawberry_seeds)+int(incoming.tomato_seeds)+int(incoming.pumpkin_seeds)+int(incoming.onion_seeds)+int(incoming.radish_seeds),int(incoming.wheat_seeds)+int(incoming.wheat),int(incoming.feed)+int(incoming.pig_medicine)+int(incoming.poultry_medicine)+int(incoming.cow_medicine)+int(incoming.sheep_medicine)]
	var shipments := [int(outgoing.carrots)+int(outgoing.potatoes)+int(outgoing.cabbages)+int(outgoing.cucumbers)+int(outgoing.strawberries)+int(outgoing.tomatoes)+int(outgoing.pumpkins)+int(outgoing.onions)+int(outgoing.radishes),int(farm.shipping_eggs),int(outgoing.wheat)+int(outgoing.flour)+int(outgoing.milk)+int(outgoing.wool),int(outgoing.truffles)]
	# Fruit uses the existing produce crate, not a separate shipment.
	if farm.profile==farm.HILLS:
		for fruit in farm.OrchardState.FRUITS: shipments[0]+=int(outgoing[fruit])
	var visual_state: Array[int]=[]
	for amount in deliveries+shipments: visual_state.append(mini(3,ceili(float(amount)/6.0)))
	if visual_state!=trade_display_state:
		trade_display_state=visual_state
		delivery_display.visible=deliveries[0]+deliveries[1]+deliveries[2]>0
		delivery_flag.rotation.z=0 if delivery_display.visible else -PI*.5
		shipment_display.visible=shipments[0]+shipments[1]+shipments[2]+shipments[3]>0
		for i in range(delivery_groups.size()):
			var count := mini(3,ceili(float(deliveries[i])/6.0))
			for j in range(delivery_groups[i].get_child_count()):
				delivery_groups[i].get_child(j).visible=j<count
		for i in range(shipment_groups.size()):
			var count := mini(3,ceili(float(shipments[i])/6.0))
			for j in range(shipment_groups[i].get_child_count()):
				shipment_groups[i].get_child(j).visible=j<count

func rebuild_pig_pen() -> void:
	pig_trough_state.clear()
	care_scene.last_phase=-1
	if is_instance_valid(pig_pen_root):
		pig_pen_root.hide()
		pig_pen_root.queue_free()
	for obstacle in pig_pen_obstacles:
		nearby_origin=Vector2.INF
		obstacles.erase(obstacle)
	pig_pen_obstacles.clear()
	clear_pig_feed_visit()
	build_pig_pen()
	for model in pigs:
		model.until=0.0

func build_pig_pen() -> void:
	pig_nav_dirty=true
	pig_wall_blocks.clear()
	var start_obstacles := obstacles.size()
	var level: int=farm.pig_pen_level
	pig_pen_depth=PIG_PEN_HALF_DEPTH+1.6*float(level-1) if farm.pen_built else 2.0
	pig_pen_width=(PIG_PEN_HALF_WIDTH+.45 if level>1 else PIG_PEN_HALF_WIDTH) if farm.pen_built else 1.75
	pig_pen_center=PIG_PEN_ORIGIN+Vector3(0,0,1.6*float(level-1))
	pig_feed_at=PIG_FEED_AT if farm.pen_built else PIG_PEN_ORIGIN+Vector3(-1.12,0,.15)
	pig_water_at=PIG_WATER_AT if farm.pen_built else PIG_PEN_ORIGIN+Vector3(1.12,0,.15)
	var pen := group(self,pig_pen_center)
	pig_pen_root=pen
	pen.name="PermanentPigPen" if farm.pen_built else ("StarterPigPen" if farm.profile==farm.HILLS else "TemporaryAniaPen")
	var width := pig_pen_width
	var depth := pig_pen_depth
	if farm.pen_built:
		box(pen,Vector3(0,.013,0),Vector3(width*2,.04,depth*2),"#b9a17c")
	else:
		ball(pen,Vector3(0,.013,0),Vector3(2.6,.035,3.0),"#a99b6d")
	# Fences surround the expanded yard, leaving a generous central entrance.
	var side_segments := ceili(depth*2/.65)
	var back_segments := ceili(width*2/.65)
	var gate := .95 if farm.pen_built else .70
	for side in [-1,1]:
		var x := float(side)*width
		for i in range(side_segments+1):
			var post := box(pen,Vector3(x,.30,-depth+2*depth*float(i)/float(side_segments)),Vector3(.12,.60 if farm.pen_built else .49+.07*float(i%3),.12),"#815b3b" if farm.pen_built else "#896b47")
			if not farm.pen_built: post.rotation.z=.06*sin(float(i+side))
		for y in [.19,.43] if farm.pen_built else [.17,.34]:
			box(pen,Vector3(x,y,0),Vector3(.095,.12 if farm.pen_built else .075,depth*2),"#b48a58" if farm.pen_built else "#a58b5e")
		obstacle_box(Vector2(pig_pen_center.x+x,pig_pen_center.z),Vector2(.065,depth))
		var front_length := width-gate
		var front_center := float(side)*(width+gate)*.5
		for y in [.19,.43]:
			box(pen,Vector3(front_center,y,depth),Vector3(front_length,.12,.095),"#b48a58")
		var n := ceili(front_length/.65)
		for j in range(n+1):
			var post_x := float(side)*(gate+front_length*float(j)/float(n))
			box(pen,Vector3(post_x,.30,depth),Vector3(.12,.60,.12),"#815b3b")
		obstacle_box(Vector2(pig_pen_center.x+front_center,pig_pen_center.z+depth),Vector2(front_length*.5,.065))
	for i in range(back_segments+1):
		box(pen,Vector3(-width+2*width*float(i)/float(back_segments),.30,-depth),Vector3(.12,.60,.12),"#815b3b")
	for y in [.19,.43]:
		box(pen,Vector3(0,y,-depth),Vector3(width*2,.12,.095),"#b48a58")
	obstacle_box(Vector2(pig_pen_center.x,pig_pen_center.z-depth),Vector2(width,.065))
	# Additional open shelters extend down the western edge as the yard expands.
	if farm.pen_built:
		build_pig_shelter(pen,Vector3(0,0,-depth+1.10),4.8,2.0)
	else:
		build_temporary_shelter(pen,Vector3(0,0,-depth+.65))
	for i in range(level-1):
		build_pig_shelter(pen,Vector3(-2.0,0,14.1+float(i)*3.2-pig_pen_center.z),2.8,3.0)
	# Rebuild the access route with the pen so it never ends behind a moved fence.
	var access := group(pen,-pig_pen_center)
	access.name="PigAccessPath"
	var gate_z := pig_pen_center.z+depth
	var approach_z := gate_z+1.1
	var access_points := PackedVector2Array([Vector2(.15,14.4)])
	if level>1:
		access_points.append(Vector2(.16,approach_z-1.0))
	access_points.append(Vector2(-.45,approach_z))
	access_points.append(Vector2(-2.2,approach_z+.04))
	access_points.append(Vector2(-3.8,approach_z))
	access_points.append(Vector2(-3.8,gate_z))
	build_dirt_path(access,access_points,1.18,.026,215,Color("#daaa6b"),Color("#a6bb58"))
	build_dirt_path(pen,PackedVector2Array([Vector2(0,depth+.03),Vector2(0,depth-.5),Vector2(.08,depth-1.25)]),1.10,.042,216,Color("#daaa6b"),Color("#cbb088"))
	var ledger_at: Vector2=farm.pig_pen_position()
	management_ledger(pen,Vector3(ledger_at.x-pig_pen_center.x,0,ledger_at.y-pig_pen_center.z),true)
	obstacle_box(ledger_at,Vector2(.27,.23))
	# Feed and drinking troughs, distinct from the chicken stations.
	var feeder := group(pen,pig_feed_at-pig_pen_center)
	var water := group(pen,pig_water_at-pig_pen_center)
	for at in [pig_feed_at,pig_water_at]:
		obstacle_box(Vector2(at.x,at.z),Vector2(.365,.23))
		pig_wall_blocks.append(Rect2(Vector2(at.x-.365,at.z-.23),Vector2(.73,.46)))
	for trough in [feeder,water]:
		box(trough,Vector3(0,.11,0),Vector3(.73,.22,.46),"#94683e")
		box(trough,Vector3(0,.227,0),Vector3(.62,.018,.35),"#62472f")
	pig_feed_mesh=box(feeder,Vector3(0,.246,0),Vector3(.58,.025,.31),"#d9b16b")
	pig_water_mesh=box(water,Vector3(0,.246,0),Vector3(.58,.025,.31),"#75b7c8")
	pig_hopper_fill=null
	if int(farm.pig_feeder_level)>1:
		var tall := .85 if int(farm.pig_feeder_level)==2 else 1.30
		var hopper := group(feeder,Vector3(0,0,-.55))
		obstacle_box(Vector2(PIG_FEED_AT.x,PIG_FEED_AT.z-.55),Vector2(.44,.31))
		pig_wall_blocks.append(Rect2(Vector2(PIG_FEED_AT.x-.44,PIG_FEED_AT.z-.86),Vector2(.88,.62)))
		box(hopper,Vector3(0,tall*.5,0),Vector3(.88,tall,.62),"#b48a58")
		box(hopper,Vector3(0,tall+.04,0),Vector3(.98,.12,.72),"#775539")
		box(hopper,Vector3(0,tall*.52,.32),Vector3(.37,tall*.75,.04),"#5d482e")
		pig_hopper_fill=box(hopper,Vector3(0,tall*.15,.35),Vector3(.29,tall*.60,.035),"#e0be76")
	pig_mud_at=PIG_MUD_AT+Vector3(0,0,1.5*float(level-1))
	if farm.pen_built:
		lodgings.mud=group(pen,pig_mud_at-pig_pen_center)
		lodgings.ice=ball(pen,pig_mud_at-pig_pen_center+Vector3(0,.045,0),Vector3(1.85+.22*level,.06,1.42+.2*level),"#c1d6dc")
		lodgings.ice.hide()
		ball(lodgings.mud,Vector3(0,.034,0),Vector3(1.85+.22*level,.045,1.42+.2*level),"#74513c")
		ball(lodgings.mud,Vector3(.12,.060,.08),Vector3(1.10,.021,.85),"#906b4d")
	# Low oak-root foraging patch (kept inside the pen).
	pig_search_at=pig_pen_center+Vector3(1.8,0,-.55)
	var forage := group(pen,pig_search_at-pig_pen_center)
	forage.visible=bool(farm.pen_built)
	if farm.pen_built: pig_wall_blocks.append(Rect2(Vector2(pig_search_at.x-.13,pig_search_at.z-.48),Vector2(.26,.26)))
	ball(forage,Vector3(0,.02,0),Vector3(1.18,.04,.95),"#89724f")
	cylinder(forage,Vector3(0,.21,-.35),Vector3(.26,.42,.26),"#906748")
	for j in range(4):
		var angle := float(j)*TAU/4
		rod(forage,Vector3(0,.10,-.35),Vector3(sin(angle)*.43,.04,cos(angle)*.43-.35),.055,"#795437")
	# Collectible displays, not waste management.
	var goods := group(pen,Vector3(.0,0,depth-.85))
	pig_product_display=group(goods,Vector3(-.68,0,0))
	ball(pig_product_display,Vector3(0,.10,0),Vector3(.34,.20,.27),"#906341")
	ball(pig_product_display,Vector3(.05,.20,0),Vector3(.24,.17,.19),"#b18c59")
	pig_truffle_display=group(goods,Vector3(.68,0,0))
	for j in range(3):
		ball(pig_truffle_display,Vector3(-.13+.13*j,.09,0),Vector3(.14,.14,.12),"#665044")
	for i in range(start_obstacles,obstacles.size()):
		pig_pen_obstacles.append(obstacles[i])

func build_temporary_shelter(pen: Node3D,at: Vector3) -> void:
	# A low improvised lean-to, four rough posts, salvaged planks and straw.
	var shelter := group(pen,at)
	shelter.name="StarterLeanTo" if farm.profile==farm.HILLS else "AniaLeanTo"
	var width := 1.52
	var depth := 1.05
	for x in [-.67,.67]:
		for z in [-.43,.43]:
			box(shelter,Vector3(x,.43,z),Vector3(.10,.86,.10),"#785839")
	for k in range(3):
		box(shelter,Vector3(0,.18+float(k)*.19,-.46),Vector3(width,.16,.09),"#a48153" if k%2==0 else "#bd9b68")
		for side in [-1,1]:
			box(shelter,Vector3(float(side)*.70,.17+float(k)*.19,-.20),Vector3(.075,.16,.55),"#a48153")
	if farm.profile==farm.HILLS:
		build_turf_roof(shelter,width,depth,0.0)
		for side in [-1,1]:
			box(shelter,Vector3(.67*side,.92,0),Vector3(.12,.27,1.14),"#785839")
	else:
		for k in range(5):
			var plank := box(shelter,Vector3(-.69+float(k)*.345,.90,0),Vector3(.32,.08,1.32),"#a88857" if k%2==0 else "#c1a06d")
			plank.rotation_degrees.x=-14
			add_snow_cap(plank)
	for k in range(8):
		var straw := box(shelter,Vector3(-.51+float(k)*.14,.045,.02),Vector3(.14,.035,.80),"#d9b675")
		straw.rotation.y=sin(float(k))*.24
	var center := Vector2(pig_pen_center.x+at.x,pig_pen_center.z+at.z)
	pig_wall_blocks.append(Rect2(center+Vector2(-width*.5,-depth*.5),Vector2(width,.10)))
	for side in [-1,1]:
		pig_wall_blocks.append(Rect2(center+Vector2(float(side)*.70-.05,-depth*.5),Vector2(.10,.70)))
	obstacle_box(center,Vector2(width*.5,depth*.5))

func build_turf_roof(shelter: Node3D,width: float,depth: float,rise: float) -> void:
	var canopy:=group(shelter,Vector3(0,rise,0))
	canopy.scale=Vector3((width+.22)/1.74,1,(depth+.38)/1.43)
	HillsGarden.new().shelter(canopy)
	var turf: MultiMeshInstance3D=canopy.get_node("TurfCanopy")
	var snow:=MultiMeshInstance3D.new()
	snow.name="WinterTurf"
	snow.multimesh=turf.multimesh
	snow.material_override=material("#f3f7f7")
	snow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.position.y=.055
	snow.visible=SeasonSystem.season(farm.day)==3
	canopy.add_child(snow)
	snow_caps.append(snow)

func build_pig_shelter(pen: Node3D,at: Vector3,width: float,depth: float) -> void:
	var shelter := group(pen,at)
	box(shelter,Vector3(0,.06,0),Vector3(width,.12,depth),"#c9ac68")
	box(shelter,Vector3(0,.89,-depth*.47),Vector3(width,1.78,.12),"#af8050")
	for side in [-1,1]:
		box(shelter,Vector3(float(side)*(width*.5-.06),.89,0),Vector3(.12,1.78,depth),"#af8050")
		box(shelter,Vector3(float(side)*(width*.5-.06),.89,depth*.44),Vector3(.15,1.78,.15),"#785135")
	if farm.profile==farm.HILLS:
		build_turf_roof(shelter,width,depth,.77)
	else:
		var roof := box(shelter,Vector3(0,1.88,0),Vector3(width+.3,.17,depth+.29),"#9c6443")
		roof.rotation_degrees.x=-9
		add_snow_cap(roof)
	var count := ceili(width/.27)
	for i in range(count):
		var straw := box(shelter,Vector3(-width*.45+float(i)*width*.9/float(count),.13,.06),Vector3(.18,.04,depth*.75),"#dabb76")
		straw.rotation.y=sin(float(i))*.3
	# Animals may enter the open shelter; only the side/back walls block them.
	var center := Vector2(pig_pen_center.x+at.x,pig_pen_center.z+at.z)
	for side in [-1,1]:
		pig_wall_blocks.append(Rect2(center+Vector2(float(side)*(width*.5-.06)-.06,-depth*.5),Vector2(.12,depth)))
	pig_wall_blocks.append(Rect2(center+Vector2(-width*.5,-depth*.5),Vector2(width,.12)))
	obstacle_box(center,Vector2(width*.5,depth*.5))

func build_pig(index: int) -> Dictionary:
	var root := group(self,pig_pen_center+Vector3(-1.25+float(index%3)*1.25,0,clampf(.55+float(index/3)*.65,-pig_pen_depth+.7,pig_pen_depth-.7)))
	var body := group(root,Vector3(0,.31,0))
	var coat: int=farm.pig_data[index].coat
	if farm.profile==farm.HILLS:
		return preload("res://Art/Mangalitsa.gd").new().build(self,root,body,coat)
	var base_color: String=["#e7aaa5","#e2bea1","#8d7773","#dab6aa"][coat]
	var highlight_color: String=["#efbbb3","#ebd0b4","#ad9590","#e8c6b8"][coat]
	ball(body,Vector3(0,.04,-.04),Vector3(.62,.60,.84),base_color)
	ball(body,Vector3(0,.12,-.20),Vector3(.52,.46,.54),highlight_color)
	if coat==3 and farm.profile!=farm.HILLS:
		ball(body,Vector3(.23,.13,-.13),Vector3(.13,.25,.30),"#715c55")
		ball(body,Vector3(-.19,.18,.11),Vector3(.17,.18,.23),"#715c55")
	var head := group(body,Vector3(0,.06,.36))
	ball(head,Vector3(0,.02,0),Vector3(.44,.44,.44),highlight_color)
	ball(head,Vector3(0,-.045,.22),Vector3(.32,.23,.19),"#d78d91")
	for side in [-1,1]:
		var k := float(side)
		ball(head,Vector3(k*.066,-.04,.302),Vector3(.037,.045,.018),"#905761")
		ball(head,Vector3(k*.16,.10,.138),Vector3(.063,.071,.036),"#50372e")
		ball(head,Vector3(k*.16-.010,.12,.157),Vector3(.018,.021,.014),"#fff3df")
		ball(head,Vector3(k*.185,.018,.145),Vector3(.082,.045,.023),"#ed999c")
		var ear := cone(head,Vector3(k*.14,.25,-.035),Vector3(.14,.28,.13),"#db969b")
		ear.rotation_degrees.z=-k*28
	# The bow belongs to this animal's identity, never to its name or list index.
	if farm.profile!=farm.HILLS and bool(farm.pig_data[index].get("special_ania",false)):
		var ribbon := group(head,Vector3(.155,.265,.085))
		ribbon.name="AniaRibbon"
		ribbon.rotation_degrees=Vector3(-18,0,-12)
		for side in [-1,1]:
			var k := float(side)
			var loop := ball(ribbon,Vector3(k*.115,0,0),Vector3(.24,.145,.09),"#f23e9c")
			loop.rotation_degrees.z=k*18
			var fold := ball(ribbon,Vector3(k*.068,-.006,.038),Vector3(.10,.075,.026),"#ce237c")
			fold.rotation_degrees.z=k*18
			var end := box(ribbon,Vector3(k*.052,-.105,0),Vector3(.065,.17,.045),"#ec479d")
			end.rotation_degrees.z=k*26
		ball(ribbon,Vector3(0,0,.037),Vector3(.105,.105,.10),"#ff7dc4")
	var feet: Array[Node3D]=[]
	for x in [-.17,.17]:
		for z in [-.24,.23]:
			var foot := group(root,Vector3(x,.24,z))
			box(foot,Vector3(0,-.075,0),Vector3(.105,.18,.115),"#df9f9b")
			box(foot,Vector3(0,-.18,.014),Vector3(.11,.065,.13),"#855b52")
			feet.append(foot)
	var tail := group(body,Vector3(0,.19,-.43))
	for i in range(7):
		var a := float(i)*TAU/7
		var b := float(i+1)*TAU/7
		rod(tail,Vector3(cos(a)*.075,sin(a)*.075,-float(i)*.013),Vector3(cos(b)*.075,sin(b)*.075,-float(i+1)*.013),.018,"#d98f91")
	return {"root":root,"body":body,"head":head,"feet":feet,"tail":tail,"state":"idle","until":0.0,"target":root.position}

func remove_pig(index: int) -> void:
	if index<0 or index>=pigs.size(): return
	clear_pig_feed_visit()
	var model: Dictionary=pigs[index]
	pigs.remove_at(index)
	var root: Node3D=model.root
	root.hide()
	root.queue_free()

func clear_pig_feed_visit() -> void:
	pig_visitor=-1
	pig_eat_elapsed=0.0

func pig_walk(model: Dictionary,target: Vector3,speed: float,delta: float) -> bool:
	var root: Node3D=model.root
	var planar := Vector3(root.position.x,0,root.position.z)
	var difference := target-planar
	if difference.length()<.05:
		root.position=target
		return true
	var step := animal_step(root,target,speed,delta,true)
	var heading_step := step-planar
	if heading_step.length()>.001: root.rotation.y=lerp_angle(root.rotation.y,atan2(heading_step.x,heading_step.z),minf(1.0,delta*8))
	root.position=step
	for j in range(4):
		model.feet[j].rotation.x=sin(float(farm.clock)*12.0+float(j%2)*PI+float(j/2)*PI)*.43
	return root.position.distance_to(target)<.05

func pig_sleep_position(index: int) -> Vector3:
	if not farm.pen_built: return pig_pen_center+Vector3(0,0,-pig_pen_depth+.90)
	# Positions use the same dimensions as the shelters, with room for adult bodies.
	if index<4:
		return pig_pen_center+Vector3(-1.65+float(index)*1.10,0,-pig_pen_depth+1.23)
	var shelter_index := mini(int(farm.pig_pen_level)-2,int((index-4)/6))
	var slot := (index-4)%6
	return Vector3(pig_pen_center.x-2.0+(-.52 if slot%2==0 else .52),0,14.1+float(maxi(0,shelter_index))*3.2+(-.50+float(slot/2)*.85))

func update_pigs(elapsed: float) -> void:
	var frozen:=visual_season==3
	if farm.pen_built and is_instance_valid(lodgings.mud):
		lodgings.ice.visible=frozen
		lodgings.mud.visible=not frozen
		var size:=1.22 if visual_season==2 and farm.weather==WeatherSystem.RAINY else (1.09 if visual_season==0 else 1.0)
		lodgings.mud.scale=Vector3(size,1,size)
	while pigs.size()<farm.pig_data.size():
		pigs.append(build_pig(pigs.size()))
	while pigs.size()>farm.pig_data.size():
		remove_pig(pigs.size()-1)
	var trough_state: Array[int]=[int(farm.pig_feed_reserve),int(farm.pig_watered),int(farm.manure_ready>0),int(farm.truffles_ready>0),int(farm.pig_feeder_capacity()),int(farm.pig_feeder_level)]
	if trough_state!=pig_trough_state:
		pig_trough_state=trough_state
		pig_feed_mesh.visible=int(farm.pig_feed_reserve)>0
		if farm.profile==farm.LEGACY: pig_water_mesh.visible=bool(farm.pig_watered)
		pig_product_display.visible=int(farm.manure_ready)>0
		pig_truffle_display.visible=int(farm.truffles_ready)>0
		if is_instance_valid(pig_hopper_fill):
			var fill := float(farm.pig_feed_reserve)/float(farm.pig_feeder_capacity())
			pig_hopper_fill.visible=fill>0
			pig_hopper_fill.scale.y=(.51 if int(farm.pig_feeder_level)==2 else .78)*maxf(.02,fill)
			pig_hopper_fill.position.y=(.85 if int(farm.pig_feeder_level)==2 else 1.30)*(.15+.3*fill)
	if pig_visitor<0: pig_visitor=int(farm.next_hungry_pig())
	for i in range(pigs.size()):
		var model: Dictionary=pigs[i]
		var root: Node3D=model.root
		var body: Node3D=model.body
		var head: Node3D=model.head
		var record: Dictionary=farm.pig_data[i]
		var delta:=elapsed if i==pig_visitor else pasture_step(model,record.id,elapsed)
		if delta<0: continue
		if i==pig_visitor: model.pending_step=0.0
		var growth: int=record.growth
		var appearance:int=growth
		if model.get("appearance",-1)!=appearance:
			model.appearance=appearance
			var maturity:=clampf(float(growth)/float(farm.PIG_GROWTH),0,1)
			root.scale=Vector3.ONE*lerpf(1.0,1.6,maturity)
			if farm.profile==farm.HILLS:
				head.scale=Vector3.ONE*lerpf(1.16,1.0,maturity)
		if model.has("dirt"):
			var fade:=clampf((float(model.clean_at)-float(farm.clock))/5,0,1)
			model.dirt.visible=fade>0
			model.dirt.scale=Vector3.ONE*maxf(.001,fade)
		if frozen and model.state=="mud": model.state="rest"
		if int(record.pregnancy)>0:
			body.scale=Vector3(1.12,1.04,1.0)
		else:
			body.scale=Vector3.ONE
		farm.play_pig_voice(root.position,growth<int(farm.PIG_GROWTH))
		body.position.y=.31
		body.rotation=Vector3.ZERO
		head.rotation=Vector3.ZERO
		root.rotation.z=0
		for foot in model.feet: foot.rotation.x=0
		model.tail.rotation.z=sin(float(farm.clock)*5.0+float(i))*.18
		if i==pig_visitor:
			var approach := pig_feed_at+Vector3(0,0,.57+.15*float(growth)/float(farm.PIG_GROWTH))
			if pig_walk(model,approach,1.15,delta):
				root.rotation.y=PI
				head.rotation.x=.25+.45*absf(sin(float(farm.clock)*9.0))
				pig_eat_elapsed+=delta
				if pig_eat_elapsed>=1.15:
					farm.finish_pig_feed(i)
					clear_pig_feed_visit()
			continue
		if lodgings.active and lodgings.sheltered(farm,3,record.id,visual_season):
			var rest:bool=farm.day_elapsed>=farm.EVENING_AT or lodgings.napping(farm.clock,record.id,farm.animal_is_sick(record))
			if rest:
				body.position.y=.19
				head.rotation.x=.15
				for foot in model.feet: foot.rotation.x=.75
			continue
		if is_called(3,i):
			pig_walk(model,call_destination(3),1.65,delta)
			continue
		if float(farm.day_elapsed)>=float(farm.EVENING_AT):
			var bed := pig_sleep_position(i)
			if pig_walk(model,bed,.95,delta):
				root.position.y=.12 if farm.pen_built else .04
				root.rotation.y=0.0
				body.position.y=.19
				head.rotation.x=.15
				root.rotation.z=.18 if i%2==0 else -.18
				for foot in model.feet: foot.rotation.x=.75
			continue
		var now: float=farm.clock
		if farm.profile!=farm.LEGACY and not farm.animal_is_sick(record):
			var need:=Care.need(now,record.id,record.fed,farm.pig_watered)
			if need>=0:
				if pig_walk(model,(pig_feed_at if need==0 else pig_water_at)+Vector3(0,0,.7),.76,delta):
					root.rotation.y=PI
					head.rotation.x=Reactions.request_pitch(need,now)
				continue
		if now>=float(model.until):
			var choice := behavior_rng.randf()
			if farm.animal_is_sick(record): choice=.62 if choice<.75 else .1
			model.state="walk" if choice<.31 else ("root" if choice<.53 else ("rest" if choice<.70 else ("mud" if not frozen and choice<(.94 if visual_season==1 else .84) else ("play" if growth<int(farm.PIG_GROWTH) else "social"))))
			model.until=now+behavior_rng.randf_range(3.0,7.0)
			if not farm.pen_built and model.state in ["root","mud","social"]: model.state="walk"
			model.target=pig_pen_center+Vector3(behavior_rng.randf_range(-minf(1.4,pig_pen_width-.55),minf(2.35,pig_pen_width-.55)),0,behavior_rng.randf_range(-pig_pen_depth+1.45 if not farm.pen_built else -pig_pen_depth+2.2,pig_pen_depth-.7))
		# Piglets recognize their actual mother by persistent id.
		if growth<int(farm.PIG_GROWTH) and int(record.mother_id)>=0 and str(model.state)=="walk":
			for j in range(pigs.size()):
				if int(farm.pig_data[j].id)==int(record.mother_id):
					var mother: Node3D=pigs[j].root
					if mother.position.distance_to(root.position)>1.0:
						var target := mother.position+Vector3(.5*float(i%2),0,.65)
						target.x=clampf(target.x,pig_pen_center.x-2.35,pig_pen_center.x+2.35)
						target.z=clampf(target.z,pig_pen_center.z-pig_pen_depth+.7,pig_pen_center.z+pig_pen_depth-.7)
						pig_walk(model,target,1.0,delta)
						model.state="follow"
					break
		match str(model.state):
			"follow":
				model.state="walk"
			"play":
				var target: Vector3=model.target
				pig_walk(model,target,1.45,delta)
				body.position.y=.31+absf(sin(now*10))*.07
			"social":
				var other := (i+1)%pigs.size()
				# A sow sometimes walks over to one of her own young and nuzzles it.
				if not bool(record.male) and growth>=int(farm.PIG_GROWTH):
					for j in range(pigs.size()):
						if int(farm.pig_data[j].mother_id)==int(record.id) and int(farm.pig_data[j].growth)<int(farm.PIG_GROWTH):
							other=j
							break
				if other!=i:
					var companion: Node3D=pigs[other].root
					var near := companion.position+Vector3(.85,0,0)
					near.x=clampf(near.x,pig_pen_center.x-2.35,pig_pen_center.x+2.35)
					near.z=clampf(near.z,pig_pen_center.z-pig_pen_depth+.7,pig_pen_center.z+pig_pen_depth-.7)
					if pig_walk(model,near,.70,delta):
						body.position.y=.20
						head.rotation.x=.24+.12*sin(now*5)
			"walk":
				var target: Vector3=model.target
				pig_walk(model,target,.45 if farm.animal_is_sick(record) else .85,delta)
			"root":
				if pig_walk(model,pig_search_at+Vector3(0,0,.55),.85,delta):
					head.rotation.x=.45+.24*sin(now*7)
					head.rotation.y=.18*sin(now*5)
			"rest":
				body.position.y=.19
				for foot in model.feet: foot.rotation.x=.70
			"mud":
				if pig_walk(model,pig_mud_at,.95,delta):
					if not model.has("dirt"):
						model.dirt=group(body,Vector3(0,-.055,0))
						for s in [-1,1]:
							ball(model.dirt,Vector3(.24*s,0,.03),Vector3(.16,.18,.32),"#79513c")
					model.clean_at=now+14
					body.position.y=.19
					root.rotation.z=.52*sin(now*4)
					body.position.y=.19+.04*absf(sin(now*4))
					head.rotation.x=.18
			_:
				head.rotation.y=.10*sin(now*2)
				if farm.profile!=farm.LEGACY and not record.sick: Reactions.glance(root,head,farmer.position)

func build_chicken(i: int) -> void:
	var ch := group(self,Vector3(7.25+float(i%4)*.68,0,9.65+floorf(float(i)/4.0)*.62))
	if farm.profile==farm.HILLS:
		hills_stock.waterfowl(self,ch,0)
		chickens.append(ch)
		return
	var body := group(ch)
	var head := group(body,Vector3(0,.43,.16))
	var wings: Array[Node3D]=[]
	var feet: Array[Node3D]=[]
	var main_color := "#f0e2cc" if i%2==0 else "#bd7e49"
	var head_color := "#f6ead1" if i%2==0 else "#d29760"
	var wing_color := "#e8d2b2" if i%2==0 else "#a9663c"
	ball(body,Vector3(0,.23,0),Vector3(.39,.39,.47),main_color)
	ball(head,Vector3.ZERO,Vector3(.25,.25,.25),head_color)
	for k in range(3):
		ball(head,Vector3(0,.14,-.03+k*.055),Vector3(.055,.058,.06),"#c54b39")
	var beak := cone(head,Vector3(0,-.01,.15),Vector3(.11,.15,.11),"#edb448")
	beak.rotation_degrees.x=90
	for side in [-1,1]:
		var k := float(side)
		ball(head,Vector3(k*.108,.03,.06),Vector3(.055,.058,.050),"#49362b")
		ball(head,Vector3(k*.123,.045,.078),Vector3(.016,.017,.015),"#fff4dc")
		var wing := group(body,Vector3(k*.14,.25,.04))
		ball(wing,Vector3(k*.03,-.02,-.06),Vector3(.11,.24,.31),wing_color)
		wings.append(wing)
		var foot := group(ch,Vector3(k*.08,.14,0))
		rod(foot,Vector3.ZERO,Vector3(0,-.115,.03),.023,"#cf943e")
		feet.append(foot)
	ball(body,Vector3(0,.29,-.21),Vector3(.18,.15,.13),main_color)
	ch.set_meta("rig",{"body":body,"head":head,"wings":wings,"legs":feet})
	chickens.append(ch)

func build_rooster() -> void:
	var rooster := group(self,Vector3(9.8,0,8.6))
	if farm.profile==farm.HILLS:
		rooster_models.append(hills_stock.waterfowl(self,rooster,2))
		return
	var rooster_wings: Array[Node3D] = []
	var rooster_legs: Array[Node3D] = []
	rooster.scale=Vector3.ONE*1.25
	var rooster_body := group(rooster)
	ball(rooster_body,Vector3(0,.30,-.02),Vector3(.37,.40,.48),"#a35b33")
	ball(rooster_body,Vector3(0,.39,.09),Vector3(.32,.43,.30),"#d89342")
	ball(rooster_body,Vector3(0,.46,.12),Vector3(.27,.40,.28),"#edbd5c")
	for i in range(5):
		var x := (float(i)-2.0)*.065
		var plumage := "#315c50" if i%2==0 else "#293e58"
		var feather := ball(rooster_body,Vector3(x,.48+float(2-absi(i-2))*.07,-.24),Vector3(.095,.49,.13),plumage)
		feather.rotation_degrees.x=-35
		var tip := ball(rooster_body,Vector3(x,.60+float(2-absi(i-2))*.07,-.39),Vector3(.082,.27,.12),plumage)
		tip.rotation_degrees.x=35
	var rooster_head := group(rooster_body,Vector3(0,.64,.19))
	ball(rooster_head,Vector3.ZERO,Vector3(.26,.26,.27),"#e3a34d")
	for i in range(4):
		ball(rooster_head,Vector3(0,.16+sin(float(i)*PI/3.0)*.035,-.09+i*.06),Vector3(.083,.16,.085),"#c94b39")
	ball(rooster_head,Vector3(0,-.11,.12),Vector3(.12,.15,.09),"#b84434")
	var upper := cone(rooster_head,Vector3(0,-.015,.15),Vector3(.12,.17,.11),"#e8b44e")
	upper.rotation_degrees.x=90
	var rooster_beak := group(rooster_head,Vector3(0,-.045,.10))
	var lower := cone(rooster_beak,Vector3(0,-.015,.065),Vector3(.10,.14,.08),"#d89b3c")
	lower.rotation_degrees.x=90
	for side in [-1,1]:
		var k := float(side)
		ball(rooster_head,Vector3(k*.116,.035,.063),Vector3(.054,.055,.045),"#3f3026")
		ball(rooster_head,Vector3(k*.126,.048,.081),Vector3(.015,.016,.012),"#fff4dc")
		var wing := group(rooster_body,Vector3(k*.15,.35,.04))
		ball(wing,Vector3(k*.04,-.035,-.04),Vector3(.13,.25,.34),"#b56e39")
		ball(wing,Vector3(k*.065,-.075,-.14),Vector3(.075,.17,.23),"#425949")
		rooster_wings.append(wing)
		var leg := group(rooster,Vector3(k*.09,.20,0))
		rod(leg,Vector3.ZERO,Vector3(0,-.17,.025),.021,"#d4a044")
		for toe in [-1,0,1]:
			rod(leg,Vector3(0,-.17,.025),Vector3(float(toe)*.04,-.18,.105),.012,"#d4a044")
		rooster_legs.append(leg)
	var rig := {"root":rooster,"body":rooster_body,"head":rooster_head,"beak":rooster_beak,"wings":rooster_wings,"legs":rooster_legs}
	rooster.set_meta("rig",rig)
	rooster_models.append(rig)

func remove_hen(index: int) -> void:
	if index>=0 and index<chickens.size():
		var hen: Node3D=chickens[index]
		chickens.remove_at(index)
		hen.hide()
		hen.queue_free()

func remove_chick(index: int) -> void:
	if index>=0 and index<chicks.size():
		var chick: Node3D=chicks[index]
		chicks.remove_at(index)
		chick.hide()
		chick.queue_free()

func build_chick() -> Node3D:
	var chick := group(self)
	if farm.profile==farm.HILLS:
		hills_stock.waterfowl(self,chick,1)
		return chick
	var body := group(chick)
	var head := group(body,Vector3(0,.26,.08))
	var wings: Array[Node3D]=[]
	var feet: Array[Node3D]=[]
	ball(body,Vector3(0,.12,0),Vector3(.22,.23,.26),"#f4ca64")
	ball(head,Vector3.ZERO,Vector3(.21,.21,.21),"#ffe18a")
	ball(head,Vector3(0,.105,-.045),Vector3(.065,.08,.07),"#f6d174")
	var beak := cone(head,Vector3(0,-.01,.12),Vector3(.075,.09,.07),"#d58d3d")
	beak.rotation_degrees.x=90
	for side in [-1,1]:
		var k := float(side)
		ball(head,Vector3(k*.085,.03,.065),Vector3(.046,.048,.036),"#4c382a")
		ball(head,Vector3(k*.095,.043,.080),Vector3(.013,.014,.010),"#fff4dc")
		var wing := group(body,Vector3(k*.08,.14,.015))
		ball(wing,Vector3(k*.02,-.01,-.035),Vector3(.065,.10,.15),"#edb94e")
		wings.append(wing)
		var foot := group(chick,Vector3(k*.045,.055,0))
		rod(foot,Vector3.ZERO,Vector3(0,-.043,.035),.012,"#d4a044")
		feet.append(foot)
	chick.set_meta("rig",{"body":body,"head":head,"wings":wings,"legs":feet})
	return chick

func build_bed(uv: Vector2) -> void:
	var bed := group(self,Vector3(uv.x+.5,.025,uv.y+.5))
	var soil := box(bed,Vector3(0,.055,0),Vector3(.94,.14,.94),"#a37349")
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color("#b17c4d")
	mat.albedo_texture=earth_texture
	mat.uv1_scale=Vector3(2,2,1)
	mat.roughness=1
	soil.material_override=mat
	soil_materials.append(mat)
	for k in range(3):
		ball(bed,Vector3(-.29+k*.29,.131,0),Vector3(.21,.105,.87),"#8b5e3a")
	beds.append(bed)
	plants.append(group(bed,Vector3(0,.14,0)))
	bed_state.append(-1)
	var rough := group(bed)
	rough.name="UnpreparedSoil"
	for k in range(7):
		var angle := float(k)*2.39996
		var pos := Vector3(cos(angle)*.31,.124,sin(angle)*.31)
		ball(rough,pos,Vector3(.18,.065,.13),"#927650" if k%2==0 else "#c5ac83")
	batch_static(rough,rough.get_children())

func refresh_all_beds() -> void:
	for i in range(beds.size()): sync_bed(i)

const BED_CODES := {"":0,"carrot":1,"wheat":2,"potato":3,"cabbage":4,"cucumber":5,"strawberry":6,"tomato":7,"pumpkin":8,"onion":9,"radish":10}

func sync_bed(i: int) -> void:
	var data: Dictionary=farm.plots[i]
	var age: int=data.age
	var wet: bool=data.wet
	var crop: String=str(data.get("crop","carrot"))
	var fertilized: bool=data.get("fertilized",false)
	var prepared: bool=not farm.progression or bool(data.get("prepared",false))
	var debris: int=int(data.get("debris",0)) if farm.progression else 0
	var hardness: int=int(data.get("hardness",1))
	var crop_code: int = BED_CODES.get(crop,-1)
	var partner: int = int(data.get("crop_partner",-1))
	var key := (age+1) | (int(wet)<<5) | (crop_code<<6) | (int(fertilized)<<10) | (int(prepared)<<11) | (debris<<12) | (hardness<<14) | (int(data.get("harvest_count",0))<<16) | ((partner+1)<<19)
	if key==bed_state[i]:
		return
	bed_state[i]=key
	beds[i].visible=true
	soil_materials[i].albedo_color=Color("#483024" if fertilized else "#61422d") if wet else (Color("#986b44") if fertilized else (Color("#b98a57") if prepared else Color("#b49a72")))
	for j in range(1,4):
		beds[i].get_child(j).visible=prepared
	beds[i].get_node("UnpreparedSoil").visible=not prepared
	var root: Node3D=plants[i]
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	if age<0:
		match debris:
			1:
				for k in range(5):
					rod(root,Vector3(-.25+k*.11,0,0),Vector3(-.23+k*.11,.23,.09),.025,"#547d3f")
			2:
				var wood:=MeshInstance3D.new()
				wood.name="FallenBranch" if hardness==1 else "RootedStump"
				wood.mesh=field_wood.model(hardness)
				wood.rotation.y=float(i)*2.39996
				root.add_child(wood)
			3:
				var scale_factor := 1.0+float(hardness-1)*.52
				ball(root,Vector3(.03,.12*scale_factor,0),Vector3(.43,.29,.37)*scale_factor,"#858b80")
		return
	if crop in ["onion","radish"]:
		var onion:=crop=="onion"
		var stage:=clampf(float(age)/farm.crop_days(crop),0,1)
		var radius:=.07+.19*stage
		for side in [-1,1]:
			var base:=Vector3(.19*side,0,.09*side)
			var neck:=base+Vector3.UP*radius*.55
			if stage>=.25:
				var skin:="#edac49" if onion else "#db345c"
				ball(root,base+Vector3.UP*radius*.12,Vector3(radius,radius*(.85 if onion else 1.15),radius),skin)
			for k in [-1,0,1]:
				var leaf:=Vector3(k*.11,.08+.26*stage-absf(k)*.04,k*.06*side)
				if onion: rod(root,neck,neck+leaf,.021,"#508e42")
				else:
					var blade:=ball(root,neck+leaf*.44,Vector3(.095,leaf.y,.08),"#6aa83d")
					blade.rotation.z=-k*.55
		batch_static(root,root.get_children())
		return
	if crop=="pumpkin":
		# Draw the plant only from the lower-index cell; both beds retain their soil.
		if partner<0 or partner>=farm.plots.size() or i>partner: return
		var delta: Vector2 = farm.plots[partner].uv-data.uv
		var span := Vector3(delta.x,0,delta.y)
		var across := Vector3(-delta.y,0,delta.x)
		var growth: float = clampf(float(age)/14.0,0.0,1.0)
		var length: float = .12+growth*.88
		rod(root,Vector3.ZERO,span*length+Vector3(0,.045,0),.025,"#557a37")
		for k in range(2+floori(growth*6.0)):
			var along: float = float(k)/7.0*length
			var side: float = -1.0 if k%2==0 else 1.0
			var at := span*along+across*side*(.04+.20*growth)+Vector3(0,.055,0)
			var width: float = .10+.29*growth
			var leaf := ball(root,at,Vector3(width,.075,width*.77),"#729b45" if k%2==0 else "#4f873f")
			leaf.rotation.y=float(k)*.8
		if age>=8:
			var size: float = .12+.40*clampf(float(age-8)/6.0,0.0,1.0)
			var count: int = 2 if fertilized and age>=14 else 1
			for k in range(count):
				var at := span*(.37+float(k)*.55)+across*.08+Vector3(0,size*.38,0)
				var color: String = "#e69934" if age>=14 else "#9ea74b"
				for lobe in range(6):
					var angle: float = float(lobe)*TAU/6.0
					ball(root,at+Vector3(cos(angle)*size*.12,0,sin(angle)*size*.12),Vector3(size*.73,size*.69,size*.73),color if lobe%2==0 else ("#d18428" if age>=14 else "#879b41"))
				rod(root,at+Vector3(0,size*.30,0),at+Vector3(.02,size*.43,0),.045,"#58743b")
		batch_static(root,root.get_children())
		return
	if crop in ["cucumber","strawberry","tomato"]:
		var days: int = farm.crop_days(crop)
		var count: int = int(data.get("harvest_count",0))
		var growth: float = 1.0 if count>0 else clampf(float(age)/float(days),0.0,1.0)
		var fruit: float = 0.0
		var regrow: int = 4 if crop=="strawberry" else 3
		if count>0:
			fruit=clampf(float(age-(days-regrow))/float(regrow),0.0,1.0)
		else:
			fruit=clampf((growth-.62)/.38,0.0,1.0)
		var ripe: bool = age>=days
		if crop=="strawberry":
			var h: float = .08+.22*growth
			for x in [-.23,.23]:
				for z in [-.23,.23]:
					var at := Vector3(x,0,z)
					for k in range(3):
						var angle: float = k*TAU/3.0
						var leaf := ball(root,at+Vector3(cos(angle)*h*.44,h*.65,sin(angle)*h*.44),Vector3(h*.75,.04,h*.55),"#78ad50" if k%2==0 else "#4b8b46")
						leaf.rotation.y=angle
					if fruit>0.0:
						var berry_size: float = .035+.095*fruit
						cone(root,at+Vector3(.06,h*.42,.10),Vector3(berry_size,berry_size*1.35,berry_size),"#dc493b" if ripe else "#acd080").rotation_degrees.z=180
		else:
			var h: float = .09+.63*growth
			if growth>.22:
				rod(root,Vector3(-.25,0,0),Vector3(-.25,.78,0),.035,"#9c7850")
				if crop=="cucumber":
					rod(root,Vector3(.25,0,0),Vector3(.25,.78,0),.035,"#9c7850")
					for k in range(3):
						var y: float = .25+float(k)*.22
						rod(root,Vector3(-.25,y,0),Vector3(.25,y,0),.025,"#b58e5e")
			rod(root,Vector3.ZERO,Vector3(0,h,0),.028,"#4c873c")
			for k in range(5):
				var side: float = -1.0 if k%2==0 else 1.0
				var y: float = h*(.30+float(k)*.14)
				var leaf := ball(root,Vector3(side*h*.20,y,.035),Vector3(h*.46,.055,h*.27),"#6da54b" if k%2==0 else "#498741")
				leaf.rotation_degrees.z=side*20.0
			if fruit>0.0:
				for k in range(3):
					var side: float = -1.0 if k%2==0 else 1.0
					var at := Vector3(side*.15,h*(.42+float(k)*.17),.10)
					var size: float = .035+.105*fruit
					if crop=="cucumber":
						ball(root,at,Vector3(size*.70,size*1.9,size*.72),"#5d9d3e" if ripe else "#a5c66f")
					else:
						ball(root,at,Vector3(size,size*.89,size),"#d94c3e" if ripe else "#a5bc64")
		batch_static(root,root.get_children())
		return
	if crop in ["potato","cabbage"]:
		var progress: float = clampf(float(age)/float(farm.crop_days(crop)),0.0,1.0)
		var ripe: bool = age>=farm.crop_days(crop)
		var vigor: float = 1.15 if fertilized else 1.0
		if crop=="potato":
			for x in [-.22,.22]:
				for z in [-.22,.22]:
					var at := Vector3(x,0,z)
					var height: float = (.08+.26*progress)*vigor
					rod(root,at,at+Vector3(0,height,0),.021,"#517741")
					for k in range(5):
						var angle: float = k*TAU/5.0
						var leaf := ball(root,at+Vector3(cos(angle)*height*.6,height*.8,sin(angle)*height*.6),Vector3(height*.8,.055,height*.5),"#7eaa55" if not ripe else "#b1a953")
						leaf.rotation.y=angle
					if ripe: ball(root,at+Vector3(0,.035,0),Vector3(.09,.07,.07),"#c69a5e")
		else:
			var width: float = (.10+.55*progress)*vigor
			for k in range(8):
				var angle: float = k*TAU/8.0
				var leaf := ball(root,Vector3(cos(angle)*width*.29,width*.14,sin(angle)*width*.29),Vector3(width*.65,width*.17,width*.43),"#538747" if k%2==0 else "#75a85d")
				leaf.rotation.y=-angle
			if progress>.3:
				ball(root,Vector3(0,width*.33,0),Vector3(width*.71,width*.65,width*.71),"#a1c77b" if ripe else "#84ad64")
		batch_static(root,root.get_children())
		return
	if crop=="wheat":
		for x in [-.30,0.0,.30]:
			for z in [-.30,0.0,.30]:
				var at := Vector3(x,0,z)
				var progress := clampf(float(age)/float(farm.WHEAT_GROWTH),0,1)
				var h := .11+progress*.43
				var stalk_color := "#c49b4c" if age>=farm.WHEAT_GROWTH else ("#9da451" if age>=7 else "#6c9b43")
				rod(root,at,at+Vector3(0,h,0),.014,stalk_color)
				for k in range(2):
					var side := 1.0 if k==0 else -1.0
					var leaf := ball(root,at+Vector3(side*.035,h*.43+float(k)*.04,0),Vector3(.045,h*.43,.027),stalk_color)
					leaf.rotation_degrees.z=-side*45
				if age>=5:
					var head_color := "#e6b951" if age>=farm.WHEAT_GROWTH else ("#cab65c" if age>=7 else "#a5ba55")
					for k in range(3):
						for side in [-1,1]:
							var kernel := ball(root,at+Vector3(float(side)*.023,h-.045+float(k)*.038,0),Vector3(.052,.085,.054),head_color)
							kernel.rotation_degrees.z=-float(side)*28
		batch_static(root,root.get_children())
		return
	for x in [-.24,.24]:
		for z in [-.24,.24]:
			var at := Vector3(x,0,z)
			var progress := clampf(float(age)/float(farm.CARROT_GROWTH),0,1)
			var vigor := 1.32 if fertilized else 1.0
			var h := (.09+progress*.21)*vigor
			rod(root,at,at+Vector3(0,h,0),.025,"#467c42")
			for k in range(3):
				var a := k*TAU/3
				var leaf := ball(root,at+Vector3(cos(a)*h*.38,h,sin(a)*h*.38),Vector3(.12*vigor,h*1.03,.095*vigor),"#a0cc4f" if k%2==0 else "#68a943")
				leaf.rotation_degrees=Vector3(sin(a)*35,0,-cos(a)*35)
			if age>=4:
				var size := (.072+progress*.080)*vigor
				cone(root,at+Vector3(0,.025,0),Vector3(size,.19*vigor,size),"#f3983c").rotation_degrees.z=180
	batch_static(root,root.get_children())

var halfling:=preload("res://Art/Halfling.gd").new()

func dress_human_farmer(model: Node3D) -> void:
	model.name="HumanFarmer"
	model.scale=Vector3(1.055,1.54,1.075)
	# Raise the waist inside the animated rig so walking and bending keep their pivots.
	var body: Node3D=model.get_node("FarmerTorso")
	for part in body.get_children():
		part.position.y+=.16
		if part.name.begins_with("Sleeve"):
			part.position.x*=1.225
			part.position.y+=.04
			# Move tool sockets with the hands without enlarging the tools.
			for item in part.get_children():
				item.position.y*=1.14
				if item is MeshInstance3D: item.scale*=Vector3(1.23,1.14,1.14)
			var side:=signf(part.position.x)
			ball(body,Vector3(side*.25,.745,0),Vector3(.208,.164,.198),"#ead7ad").name="Shoulder%d" % int(side)
	cylinder(body,Vector3(0,.866,0),Vector3(.20,.17,.19),"#e3ae83")
	var head: Node3D=body.get_node("FarmerHead")
	head.scale=Vector3(.87,.64,.87)
	head.position.y+=.022
	ball(head,Vector3(0,.16,-.09),Vector3(.68,.42,.55),"#70432e")
	for side in [-1,1]:
		var k:=float(side)
		ball(head,Vector3(k*.24,.18,.10),Vector3(.18,.26,.23),"#70432e")
		var ear:Node3D=head.get_node("Ear%d" % side)
		ear.position.x=k*.313
		ear.scale=Vector3(.10,.125,.11)
		ear.rotation.z=0
		var leg:Node3D=model.get_node("Leg%d" % side)
		leg.position=Vector3(k*.105,.47,0)
		var trousers:Node3D=leg.get_node("Trousers")
		trousers.position.y=-.175
		trousers.scale=Vector3(.165,.43,.18)
		box(leg,Vector3(0,-.35,0),Vector3(.178,.20,.195),"#835637")
		var boot:=ball(leg,Vector3(0,-.40,.065),Vector3(.20,.14,.30),"#573b2d")
		boot.name="Boot"

func human_base(parent:Node3D) -> Node3D:
	var model:=group(parent)
	var body:=group(model)
	body.name="FarmerTorso"
	ball(body,Vector3(0,.46,0),Vector3(.49,.48,.35),"#ead9b5").name="Chest"
	ball(body,Vector3(0,.45,-.04),Vector3(.47,.43,.34),"#54764a")
	for side in [-1,1]:
		ball(body,Vector3(float(side)*.13,.46,.11),Vector3(.20,.41,.13),"#527748" if side<0 else "#42643d")
	box(body,Vector3(0,.32,.11),Vector3(.42,.075,.09),"#785133")
	box(body,Vector3(0,.32,.17),Vector3(.09,.075,.035),"#e6bb6c")
	for i in range(3):
		ball(body,Vector3(0,.39+i*.065,.19),Vector3(.04,.04,.03),"#b08a55")
	ball(body,Vector3(.25,.34,-.03),Vector3(.18,.21,.20),"#aa7646")
	var head := group(body,Vector3(0,.91,0))
	head.name="FarmerHead"
	ball(head,Vector3.ZERO,Vector3(.64,.62,.58),"#edbc91")
	for side in [-1,1]:
		var k := float(side)
		var ear := ball(head,Vector3(k*.34,-.015,0),Vector3(.19,.12,.15),"#e4ad85")
		ear.name="Ear%d" % side
		ear.rotation_degrees.z=k*22
		ball(head,Vector3(k*.116,-.005,.268),Vector3(.118,.15,.045),"#fff5dc")
		ball(head,Vector3(k*.116,-.005,.291),Vector3(.078,.106,.028),"#4c382a")
		ball(head,Vector3(k*.116-.017,.028,.306),Vector3(.026,.034,.014),"#ffffff")
		ball(head,Vector3(k*.19,-.095,.252),Vector3(.11,.065,.028),"#e5a08c")
	ball(head,Vector3(0,-.075,.288),Vector3(.082,.066,.075),"#e3a97a")
	ball(head,Vector3(0,-.15,.266),Vector3(.10,.028,.024),"#a2674c")
	box(body,Vector3(0,.60,.16),Vector3(.30,.09,.08),"#d6a858")
	for side in [-1,1]:
		var k := float(side)
		var leg := group(model,Vector3(k*.12,.31,0))
		leg.name="Leg%d" % side
		ball(leg,Vector3(0,-.11,0),Vector3(.17,.29,.19),"#75583d").name="Trousers"
		var arm := group(body,Vector3(k*.25,.55,0))
		arm.name="Sleeve%d" % side
		ball(arm,Vector3(0,-.095,0),Vector3(.15,.25,.16),"#ead7ad")
		ball(arm,Vector3(0,-.22,.025),Vector3(.13,.14,.13),"#e3ae83")
	return model

func build_farmer() -> void:
	farmer=human_base(self) if farm.profile==farm.HUMAN else halfling.build(self,self)
	torso=farmer.get_node("FarmerTorso")
	for side in [-1,1]:
		legs.append(farmer.get_node("Leg%d" % side))
		arms.append(torso.get_node("Sleeve%d" % side))
	# Hand-held tools, hidden unless performing their matching action.
	var hand: Node3D=arms[1]
	var bag := group(hand,Vector3(0,-.24,.10))
	ball(bag,Vector3.ZERO,Vector3(.17,.22,.16),"#a87a49")
	box(bag,Vector3(0,.065,0),Vector3(.15,.035,.14),"#e0bc83")
	tools.append(bag)
	var can := group(hand,Vector3(0,-.25,.16))
	ball(can,Vector3.ZERO,Vector3(.26,.24,.25),"#719da8")
	rod(can,Vector3(0,.025,.08),Vector3(0,.12,.30),.045,"#628a96")
	ball(can,Vector3(0,.12,.31),Vector3(.11,.08,.09),"#c5d5cf")
	rod(can,Vector3(0,.09,-.07),Vector3(0,.16,-.16),.022,"#547d89")
	rod(can,Vector3(0,.16,-.16),Vector3(0,-.06,-.16),.022,"#547d89")
	tools.append(can)
	var carrot := group(hand,Vector3(0,-.24,.12))
	cone(carrot,Vector3(0,-.08,0),Vector3(.13,.26,.13),"#ed913e").rotation_degrees.z=180
	for i in range(3):
		rod(carrot,Vector3(0,.03,0),Vector3((i-1)*.07,.15,0),.018,"#6fa449")
	var sickle := group(hand,Vector3(0,-.22,.13))
	rod(sickle,Vector3(0,.08,0),Vector3(0,-.24,0),.035,"#936b42")
	for k in range(7):
		var a := -PI*.5+float(k)*PI/7.0
		var b := -PI*.5+float(k+1)*PI/7.0
		rod(sickle,Vector3(cos(a)*.16,-.25+sin(a)*.16,.025),Vector3(cos(b)*.16,-.25+sin(b)*.16,.025),.038,"#b5c3bb")
	tools.append(sickle)
	# Indices 3/4 are fertilizer and pet, which have no work animation.
	tools.append(group(hand))
	tools.append(group(hand))
	for k in range(3):
		var tool := group(hand,Vector3(0,-.19,.15))
		rod(tool,Vector3(0,.14,0),Vector3(0,-.55,0),.026,"#936b42")
		if k==0: box(tool,Vector3(0,-.55,.09),Vector3(.22,.055,.23),"#77827b")
		elif k==1: box(tool,Vector3(.08,-.51,0),Vector3(.23,.18,.045),"#77827b")
		else: rod(tool,Vector3(-.23,-.52,0),Vector3(.23,-.52,0),.039,"#77827b")
		tools.append(tool)
	tools.append(carrot)
	for tool in tools:
		tool.hide()
	if farm.profile==farm.HUMAN: dress_human_farmer(farmer)
	for i in range(12):
		var drop := ball(self,Vector3.ZERO,Vector3(.055,.105,.055),"#a8e1f4")
		drop.hide()
		droplets.append(drop)
	for i in range(7):
		var seed_node := ball(self,Vector3.ZERO,Vector3(.055,.05,.055),"#e4c078")
		seed_node.hide()
		seeds_fx.append(seed_node)

func reset_bird_pose(bird: Node3D) -> void:
	var rot:=bird.rotation
	if rot.x!=0.0 or rot.z!=0.0: bird.rotation=Vector3(0,rot.y,0)
	var rig: Dictionary=bird.get_meta("rig",{})
	if rig.is_empty(): return
	var body: Node3D=rig.body
	var head: Node3D=rig.head
	body.position.y=0
	body.rotation=Vector3.ZERO
	head.rotation=Vector3.ZERO
	for wing in rig.wings:
		if wing.rotation!=Vector3.ZERO: wing.rotation=Vector3.ZERO
	for leg in rig.legs:
		if leg.rotation!=Vector3.ZERO: leg.rotation=Vector3.ZERO
	if rig.has("beak"):
		rig.beak.rotation.x=0

func set_bird_state(bird: Node3D,state: String,duration: float,target: Vector3=Vector3.ZERO) -> void:
	bird.set_meta("state",state)
	bird.set_meta("state_start",float(farm.clock))
	bird.set_meta("state_end",float(farm.clock)+duration)
	bird.set_meta("state_target",target)

func release_nest(bird: Node3D) -> void:
	if nest_visitor==bird:
		nest_visitor=null

func walk_bird(bird: Node3D,target: Vector3,speed: float,delta: float) -> bool:
	var planar := Vector3(bird.position.x,0,bird.position.z)
	var difference := target-planar
	if difference.length()<.06:
		bird.position=target
		return true
	var step := animal_step(bird,target,speed,delta,false)
	var heading_step := step-planar
	if heading_step.length()>.001: bird.rotation.y=lerp_angle(bird.rotation.y,atan2(heading_step.x,heading_step.z),minf(1.0,delta*10))
	bird.position=step+Vector3(0,absf(sin(float(farm.clock)*19))* .022,0)
	var rig: Dictionary=bird.get_meta("rig")
	for j in range(2):
		rig.legs[j].rotation.x=sin(float(farm.clock)*19+float(j)*PI)*.38
	return step.distance_to(target)<.06

func yard_target(kind: int,index: int) -> Vector3:
	var level: int=farm.coop_level
	var x := behavior_rng.randf_range(6.7,10.05+float(level-1)*1.12)
	var z := behavior_rng.randf_range(9.55,10.95+float(level-1)*1.55)
	return Vector3(x,0,z)

func select_behavior(bird: Node3D,kind: int,index: int) -> void:
	var choice := behavior_rng.randf()
	if kind==1 and not chickens.is_empty() and choice<.52:
		set_bird_state(bird,"follow",behavior_rng.randf_range(3.0,7.0))
	elif choice<.24:
		set_bird_state(bird,"walk",behavior_rng.randf_range(2.5,5.0),yard_target(kind,index))
	elif choice<.39:
		set_bird_state(bird,"peck",behavior_rng.randf_range(1.6,3.8))
	elif choice<.50:
		set_bird_state(bird,"scratch",behavior_rng.randf_range(2.0,3.8))
	elif choice<.64:
		set_bird_state(bird,"preen",behavior_rng.randf_range(2.2,4.0))
	elif choice<.75:
		set_bird_state(bird,"rest",behavior_rng.randf_range(3.0,7.0))
	elif choice<.85 and kind!=1:
		var dust := Vector3(7.5+behavior_rng.randf_range(-.27,.27),0,10.45+behavior_rng.randf_range(-.18,.18))
		set_bird_state(bird,"dust_walk",5.0,dust)
	elif choice<.93:
		set_bird_state(bird,"flap",1.3)
	else:
		set_bird_state(bird,"idle",behavior_rng.randf_range(1.4,4.5))

func update_natural_bird(bird: Node3D,kind: int,index: int,delta: float) -> void:
	var now: float=farm.clock
	var state: String=bird.get_meta("state","idle")
	var end: float=bird.get_meta("state_end",0.0)
	var entry := Vector3(8.1,0,8.48)
	var rig: Dictionary=bird.get_meta("rig")
	var body: Node3D=rig.body
	var head: Node3D=rig.head
	reset_bird_pose(bird)
	if kind==0:
		var slot: int=farm.hen_brooding_slot(index)
		if slot>=0:
			release_nest(bird)
			bird.show()
			bird.position=brooding_position(slot)
			body.position.y=-.065
			head.rotation.x=.18
			return
	# Day change wakes birds immediately; no animation can delay sleep.
	if int(bird.get_meta("behavior_day",0))!=int(farm.day):
		release_nest(bird)
		if not bird.visible:
			bird.position=entry
			bird.remove_meta("nav_end")
		bird.show()
		bird.set_meta("behavior_day",int(farm.day))
		set_bird_state(bird,"walk",4.0,yard_target(kind,index))
		state="walk"
		end=now+4.0
	if is_called(kind,index):
		release_nest(bird)
		bird.show()
		set_bird_state(bird,"idle",.4)
		walk_bird(bird,call_destination(kind),1.85,delta)
		return
	if kind==2 and farm.profile!=farm.HILLS and now<float(farm.crow_until):
		bird.show()
		body.position.y=.045
		head.rotation.x=-.5
		rig.beak.rotation.x=sin(now*23)*.23+.24
		for j in range(2):
			rig.wings[j].rotation.z=(1.0 if j==0 else -1.0)*(.65+.45*sin(now*19))
		return
	if float(farm.day_elapsed)>=float(farm.EVENING_AT):
		release_nest(bird)
		if state=="sleep":
			bird.hide()
			return
		if state!="return":
			set_bird_state(bird,"return",30.0,entry)
		if walk_bird(bird,entry,1.3,delta):
			set_bird_state(bird,"sleep",999999.0)
			bird.hide()
		return
	bird.show()
	# A hen which has eaten and drunk may lay once per day in the nest.
	if is_instance_valid(nest_visitor) and (nest_visitor.is_queued_for_deletion() or not nest_visitor.visible):
		nest_visitor=null
	if kind==0 and not is_instance_valid(nest_visitor) and bool(farm.hen_can_lay(index)) and float(farm.day_elapsed)>4.0:
		nest_visitor=bird
		set_bird_state(bird,"nest_walk",12.0,Vector3(8.1,0,9.18))
		state="nest_walk"
		end=now+12.0
	if state=="nest_walk":
		if walk_bird(bird,Vector3(8.1,0,9.18),1.25,delta):
			set_bird_state(bird,"nest_lay",2.0)
		elif now>end:
			release_nest(bird)
			set_bird_state(bird,"idle",1.0)
		return
	if state=="nest_lay":
		body.position.y=-.065
		head.rotation.x=.18
		if now>=end:
			release_nest(bird)
			set_bird_state(bird,"walk",4.0,yard_target(kind,index))
		return
	if lodgings.active:
		var record:Dictionary=farm.bird_record(kind,index)
		if lodgings.sheltered(farm,kind,record.id,visual_season):
			if lodgings.napping(now,record.id,farm.animal_is_sick(record)):
				body.position.y=-.065
				head.rotation.x=.18
			return
	if farm.profile!=farm.LEGACY and state!="rest":
		var member:Dictionary=farm.hen_data[index] if kind==0 else (farm.chick_data[index] if kind==1 else farm.rooster_data[index])
		var fed_today:bool=index<(farm.fed if kind==0 else (farm.fed_chicks if kind==1 else farm.fed_roosters))
		var need:=Care.need(now,member.id,fed_today,farm.watered)
		if need>=0 and not member.get("sick",false):
			if walk_bird(bird,Vector3(7 if need==0 else 9.8,0,9.86),.92,delta):
				bird.rotation.y=PI
				head.rotation.x=Reactions.request_pitch(need,now)
			return
	if now>=end or state=="sleep" or state=="return":
		if farm.animal_is_sick(farm.bird_record(kind,index)) and behavior_rng.randf()<.75:
			set_bird_state(bird,"rest",behavior_rng.randf_range(3.0,7.0))
		else: select_behavior(bird,kind,index)
		state=str(bird.get_meta("state"))
	var elapsed := now-float(bird.get_meta("state_start",now))
	match state:
		"walk":
			var target: Vector3=bird.get_meta("state_target")
			if walk_bird(bird,target,(1.05 if kind!=1 else .85)*(.55 if farm.animal_is_sick(farm.bird_record(kind,index)) else 1.0),delta):
				set_bird_state(bird,"idle",behavior_rng.randf_range(1.0,2.0))
		"follow":
			if chickens.is_empty():
				set_bird_state(bird,"idle",1.0)
			else:
				var hen: Node3D=chickens[index%chickens.size()]
				var target := Vector3(hen.position.x+(.25 if index%2==0 else -.25),0,hen.position.z+.46)
				if bird.position.distance_to(target)>.15:
					walk_bird(bird,target,.95,delta)
		"peck":
			head.rotation.x=.15+.85*pow(maxf(0.0,sin(elapsed*TAU*2.7)),2)
			body.rotation.x=.12
		"scratch":
			body.rotation.x=.08*sin(elapsed*12)
			for j in range(2):
				rig.legs[j].rotation.x=.65*maxf(0.0,sin(elapsed*12+float(j)*PI))
			head.rotation.x=.28
		"preen":
			head.rotation.y=.85*sin(elapsed*3.5)
			head.rotation.x=.65+.22*sin(elapsed*8)
			rig.wings[0].rotation.z=.20
			rig.wings[1].rotation.z=-.20
		"rest":
			body.position.y=-.055 if kind!=1 else -.028
			head.rotation.x=.18
			for foot in rig.legs: foot.rotation.x=.65
		"dust_walk":
			var target: Vector3=bird.get_meta("state_target")
			if walk_bird(bird,target,1.1,delta):
				set_bird_state(bird,"dust",3.7)
		"dust":
			bird.rotation.z=.38*sin(elapsed*5.0)
			body.position.y=-.05
			for j in range(2):
				rig.wings[j].rotation.z=(1.0 if j==0 else -1.0)*(.42+.30*sin(elapsed*13))
				rig.legs[j].rotation.x=.42*sin(elapsed*10+float(j)*PI)
		"flap":
			for j in range(2):
				rig.wings[j].rotation.z=(1.0 if j==0 else -1.0)*(.65+.52*sin(elapsed*19))
			body.position.y=absf(sin(elapsed*19))*.05
		_:
			head.rotation.y=.12*sin(now*2.5+index)
			if farm.profile!=farm.LEGACY and not farm.bird_record(kind,index).sick: Reactions.glance(bird,head,farmer.position)
	# One quiet sound at a time for the whole flock.
	if kind!=2 and state!="rest" and behavior_rng.randf()<delta*.24:
		if farm.profile!=farm.HILLS: farm.play_flock_voice(bird.position,kind==1)

func care_owns(kind: int,index: int) -> bool:
	return care_kind==kind and care_index==index

func care_bird() -> Node3D:
	match care_kind:
		0:
			if care_index>=0 and care_index<chickens.size():
				return chickens[care_index]
		1:
			if care_index>=0 and care_index<chicks.size():
				return chicks[care_index]
		2:
			if care_index>=0 and care_index<rooster_models.size():
				return rooster_models[care_index].root
	return null

func clear_care_visit() -> void:
	care_kind=-1
	care_index=-1
	care_task=-1
	care_phase=0
	care_elapsed=0.0

func update_bird_care(delta: float) -> void:
	if delta<=0:
		return
	if care_kind<0:
		var visit: Vector3i=farm.next_care_visit()
		if visit.x<0:
			return
		care_kind=visit.x
		care_index=visit.y
		care_task=visit.z
		care_phase=0
		care_elapsed=0.0
	if care_kind==0 and int(farm.hen_brooding_slot(care_index))>=0:
		farm.finish_care_visit(care_kind,care_index,care_task)
		clear_care_visit()
		return
	var bird := care_bird()
	if not is_instance_valid(bird):
		clear_care_visit()
		return
	if outing.members.has(bird): return
	if not bird.visible:
		bird.position=Vector3(8.1,0,8.48)
		bird.remove_meta("nav_end")
		bird.show()
	release_nest(bird)
	set_bird_state(bird,"idle",1.0)
	reset_bird_pose(bird)
	var station := Vector3(7,0,9.25)
	var reach := .40 if care_kind==1 else (.62 if care_kind==2 else .49)
	var approach := station+Vector3(0,0,reach)
	var exit_at := station+Vector3(.78,0,reach+.43)
	var dt := minf(delta,.05)
	var speed := 1.65 if care_kind==1 else 2.25
	care_elapsed+=dt
	if care_phase==0 or care_phase==2:
		var destination := approach if care_phase==0 else exit_at
		var planar := Vector3(bird.position.x,0,bird.position.z)
		var heading := destination-planar
		if heading.length()>.02:
			bird.rotation.y=lerp_angle(bird.rotation.y,atan2(heading.x,heading.z),minf(1,dt*12))
		planar=animal_step(bird,destination,speed,dt,false)
		bird.position=planar+Vector3(0,absf(sin(care_elapsed*19))*.035,0)
		bird.rotation.x=0
		if planar.distance_to(destination)<.025:
			bird.position=destination
			care_elapsed=0
			if care_phase==2:
				clear_care_visit()
			else:
				care_phase=1
		return
	bird.position=approach
	bird.rotation.y=PI
	var rig: Dictionary=bird.get_meta("rig")
	rig.head.rotation.x=.15+.85*pow(maxf(0.0,sin(care_elapsed*TAU*3.4)),2)
	bird.rotation.x=.16+.18*sin(care_elapsed*TAU*3.4)
	if care_elapsed>=.95:
		reset_bird_pose(bird)
		farm.finish_care_visit(care_kind,care_index,care_task)
		care_phase=2
		care_elapsed=0.0

func construction_position(kind: int) -> Vector3:
	match kind:
		1: return Vector3(8.1,0,8.04)
		2: return PIG_PEN_ORIGIN+Vector3(-1.0,0,-1.2)
		3: return Vector3(farm.STATIONS[0].x,0,farm.STATIONS[0].y-.5)
		4: return Vector3(.35,0,2.4)
		5: return Vector3(9.2+float(farm.coop_level-1)*1.12,0,7.35)
		6: return PIG_PEN_ORIGIN+Vector3(-2.2,0,-float(pig_pen_depth)+.7)
		7: return Vector3(6.2,0,8.35)
		8: return pig_feed_at+Vector3(-.4,0,-.8)
		9: return Vector3(farm.CELLAR_POSITION.x,0,farm.CELLAR_POSITION.y-1.10)
		10,11: return Vector3(farm.COW_SITE.x-2,0,farm.COW_SITE.y-2)
		12,13: return Vector3(farm.SHEEP_SITE.x-2,0,farm.SHEEP_SITE.y-2)
		14: return farm.Orchard.CREW
	return Vector3.ZERO

func build_dwarf(parent: Node3D,index: int) -> Dictionary:
	var root := group(parent)
	root.name="DwarfBuilder%d" % (index+1)
	var body := group(root)
	ball(body,Vector3(0,.66,0),Vector3(.66,.62,.47),"#6b777d" if index==0 else "#95674a").name="Chest"
	box(body,Vector3(0,.53,.24),Vector3(.48,.35,.10),"#805637")
	box(body,Vector3(0,.42,.25),Vector3(.58,.095,.095),"#4c3a2b")
	box(body,Vector3(0,.42,.31),Vector3(.12,.10,.045),"#d9b469")
	ball(body,Vector3(0,1.15,0),Vector3(.58,.57,.53),"#e2af83")
	var beard_color := "#8a482f" if index==0 else "#b8aa91"
	ball(body,Vector3(0,.95,.25),Vector3(.43,.48,.26),beard_color)
	for j in [-1,0,1]:
		ball(body,Vector3(float(j)*.11,.82,.29),Vector3(.17,.27,.15),beard_color)
	for side in [-1,1]:
		ball(body,Vector3(float(side)*.12,1.19,.247),Vector3(.066,.081,.037),"#3b2b24")
		ball(body,Vector3(float(side)*.23,1.14,.11),Vector3(.15,.16,.13),"#d8a37a")
	ball(body,Vector3(0,1.10,.28),Vector3(.13,.12,.12),"#d6a177")
	ball(body,Vector3(0,1.43,0),Vector3(.66,.41,.58),"#b9a36a")
	box(body,Vector3(0,1.32,.08),Vector3(.69,.09,.55),"#806a40")
	root.scale=Vector3(1.26,1.12,1.17)
	var feet: Array[Node3D]=[]
	for side in [-1,1]:
		var leg := group(root,Vector3(float(side)*.17,.37,0))
		ball(leg,Vector3(0,-.11,0),Vector3(.24,.34,.23),"#554838")
		box(leg,Vector3(0,-.27,.09),Vector3(.26,.17,.38),"#664b35")
		feet.append(leg)
	var left := group(body,Vector3(-.34,.83,0))
	var right := group(body,Vector3(.34,.83,0))
	for arm in [left,right]:
		ball(arm,Vector3(0,-.14,0),Vector3(.23,.36,.23),"#c4a477")
		ball(arm,Vector3(0,-.32,.02),Vector3(.18,.18,.18),"#e0aa7d")
	var tool := group(right,Vector3(0,-.33,.04))
	rod(tool,Vector3(0,0,-.05),Vector3(0,0,.37),.038,"#795335")
	box(tool,Vector3(0,0,.38),Vector3(.29,.16,.14),"#737a77")
	return {"root":root,"body":body,"left":left,"right":right,"legs":feet}

func build_construction_site(kind: int) -> Dictionary:
	var root := group(self,construction_position(kind))
	root.name="ConstructionSite%d" % kind
	var materials := group(root)
	var side := 1.0 if kind in [2,6,8,9] else -1.0
	for k in range(3):
		box(materials,Vector3(side*.92,.08+float(k)*.12,-.56),Vector3(.92,.10,.32),"#b48a57")
	for k in range(3):
		ball(materials,Vector3(side*.62+float(k%2)*.24,.10,-.18-float(k/2)*.23),Vector3(.25,.22,.24),"#9c9b8a")
	for x in [-.24,.24]:
		rod(materials,Vector3(side*1.25+x,0,.35),Vector3(side*1.25,.78,.35),.045,"#92683e")
	rod(materials,Vector3(side*1.54,.40,.35),Vector3(side*.96,.40,.35),.04,"#b58a54")
	var crew: Array[Dictionary]=[]
	for i in range(2):
		crew.append(build_dwarf(root,i))
	return {"root":root,"crew":crew,"side":side,"greeting_day":-1,"greeting":Vector3.ZERO}

# Interpolate by distance so workers do not accelerate between road waypoints.
func crew_route(points: Array[Vector3],progress: float) -> Vector3:
	var distance := 0.0
	for i in range(points.size()-1): distance+=points[i].distance_to(points[i+1])
	var remaining := clampf(progress,0.0,1.0)*distance
	for i in range(points.size()-1):
		var length := points[i].distance_to(points[i+1])
		if length>.0001 and remaining<=length: return points[i].lerp(points[i+1],remaining/length)
		remaining-=length
	return points[-1]

func update_construction_crews() -> void:
	if construction_sites.is_empty() and farm.construction_jobs.is_empty(): return
	var active := {}
	for job in farm.construction_jobs:
		if int(farm.day)<int(job.start_day): continue
		var kind: int=int(job.kind)
		active[kind]=true
		if not construction_sites.has(kind): construction_sites[kind]=build_construction_site(kind)
		var site: Dictionary=construction_sites[kind]
		var crew: Array=site.crew
		var side: float=site.side
		var origin: Vector3=site.root.position
		var elapsed: float=farm.day_elapsed
		var first_day: bool=int(farm.day)==int(job.start_day)
		if int(site.greeting_day)!=int(farm.day):
			site.greeting_day=int(farm.day)
			var player_at: Vector2=farm.player
			site.greeting=Vector3(clampf(player_at.x+1.4,-7.0,28.0),0,clampf(player_at.y+.8,-7.0,29.0))
		for i in range(crew.size()):
			var dwarf: Dictionary=crew[i]
			var root: Node3D=dwarf.root
			var body: Node3D=dwarf.body
			var left: Node3D=dwarf.left
			var right: Node3D=dwarf.right
			var lane := float(i)*.78
			var entry := Vector3(29.5,0,MARKET_ROAD_Z+lane)
			var greeting: Vector3=site.greeting+Vector3(0,0,lane)
			var work_at := origin+Vector3(side*.85,0,-.8+float(i)*1.58)
			var road := Vector3(work_at.x,0,MARKET_ROAD_Z+lane)
			var greet_road := Vector3(greeting.x,0,MARKET_ROAD_Z+lane)
			var position := work_at
			var direction := Vector3(-side,0,0)
			var walking := false
			var waving := false
			var working := false
			root.visible=elapsed<float(farm.EVENING_AT)+24.0
			if first_day and elapsed<10.0:
				var route: Array[Vector3]=[entry,greet_road,greeting]
				position=crew_route(route,elapsed/10.0)
				direction=crew_route(route,(elapsed+.15)/10.0)-position
				walking=true
			elif first_day and elapsed<12.5:
				position=greeting
				direction=Vector3(farm.player.x,0,farm.player.y)-position
				waving=true
			elif elapsed<(26.0 if first_day else 16.0):
				var route: Array[Vector3]=[]
				if first_day: route.assign([greeting,greet_road,road,work_at])
				else: route.assign([entry,road,work_at])
				var progress := (elapsed-12.5)/13.5 if first_day else elapsed/16.0
				position=crew_route(route,progress)
				direction=crew_route(route,progress+.01)-position
				walking=true
			elif elapsed<float(farm.EVENING_AT):
				var phase := fmod(elapsed+float(i)*4.0,12.0)
				working=phase<8.5
			elif root.visible:
				var route: Array[Vector3]=[work_at,road,entry]
				var progress := (elapsed-float(farm.EVENING_AT))/24.0
				position=crew_route(route,progress)
				direction=crew_route(route,progress+.01)-position
				walking=true
			root.position=position-origin
			if direction.length_squared()>.0001: root.rotation.y=atan2(direction.x,direction.z)
			var stride := sin(float(farm.clock)*10.0+float(i))*0.5 if walking else 0.0
			for j in range(2): dwarf.legs[j].rotation.x=stride*(1 if j==0 else -1)
			body.position.y=absf(stride)*.04
			body.rotation.x=.12*sin(float(farm.clock)*7.0+float(i)) if working else 0.0
			left.rotation.x=-1.85 if waving else (-.45 if working else stride)
			left.rotation.z=-.42+sin(float(farm.clock)*8.0)*.35 if waving else 0.0
			right.rotation.x=-1.35+sin(float(farm.clock)*7.0+float(i))*.85 if working else -stride
	for kind in construction_sites.keys():
		if not active.has(kind):
			var old: Node3D=construction_sites[kind].root
			old.hide()
			old.queue_free()
			construction_sites.erase(kind)

const DAWN_DURATION:=55.0
var lighting_state := Vector4(-1,-1,-1,-1)

func update_lighting() -> void:
	var elapsed: float=farm.day_elapsed
	# Between morning and dusk there is no need to re-submit identical light uniforms.
	var state := Vector4(visual_season,farm.weather,minf(elapsed,DAWN_DURATION),clampf(elapsed-farm.EVENING_AT,0,farm.NIGHT_AT-farm.EVENING_AT))
	if farm.inside_home: state=Vector4(-2,0,0,0)
	if state==lighting_state: return
	lighting_state=state
	if farm.inside_home:
		daylight.light_energy=.72
		daylight.light_color=Color("#ffe5bd")
		farm_environment.background_color=Color("#493a2d")
		farm_environment.ambient_light_color=Color("#fff0d6")
		farm_environment.ambient_light_energy=.82
		return
	var morning := smoothstep(0.0,DAWN_DURATION,elapsed)
	var dusk := clampf((float(farm.day_elapsed)-float(farm.EVENING_AT))/(farm.NIGHT_AT-farm.EVENING_AT),0.0,1.0)
	var weather: int=int(farm.weather)
	var overcast: bool=weather not in [WeatherSystem.SUNNY,WeatherSystem.HOT]
	var light_factor: float=1.0 if not overcast else (.66 if weather==WeatherSystem.RAINY else .80)
	var light_color: Color=SEASON_LIGHT[visual_season]
	var sky_color: Color=SEASON_SKY[visual_season]
	if overcast:
		light_color=light_color.lerp(Color("#c5d4e5"),.50)
		sky_color=sky_color.lerp(Color("#899eaf" if weather==WeatherSystem.RAINY else "#b8c5d1"),.65)
	daylight.light_energy=lerpf(lerpf(.66,1.12,morning)*light_factor,.16,dusk)
	daylight.light_color=Color("#e2b693").lerp(light_color,morning).lerp(Color("#9eb6e9"),dusk)
	farm_environment.ambient_light_energy=lerpf(lerpf(.34,.78,morning)*(.90 if overcast else 1.0),.44,dusk)
	farm_environment.ambient_light_color=Color("#c1cee4").lerp(Color("#fff1df"),morning).lerp(Color("#c3d5eb"),.35 if overcast else 0.0).lerp(Color("#abc2ee"),dusk)
	farm_environment.background_color=Color("#8d9daf").lerp(sky_color,morning).lerp(Color("#354d75"),dusk)
	if is_instance_valid(window_material):
		window_material.emission_energy_multiplier=lerpf(.12,.85,dusk)

var previous_work_active := true

var field_pony
var seated:=false

func update_mount() -> void:
	if not farm.riding and seated:
		for i in 2:
			legs[i].rotation.z=0.0
			legs[i].position.x=(-1 if i==0 else 1)*.115
		seated=false
	if farm.inside_home or (not farm.riding and not farm.pony_at.is_finite()):
		if field_pony!=null: field_pony.root.hide()
		return
	if field_pony==null:
		field_pony=preload("res://Art/HillsPony.gd").new()
		field_pony.build(self,self,Vector3.ZERO,true)
	if farm.saddle: field_pony.saddle_up(self)
	var mount:Node3D=field_pony.root
	mount.show()
	var pos:Vector2=farm.player if farm.riding else farm.pony_at
	var moving:bool=farm.riding and farm.walking
	var phase:float=farm.walk_phase*.52
	var bounce:=.045*absf(sin(phase)) if moving else 0.0
	mount.position=Vector3(pos.x,ground_height(pos)+bounce,pos.y)
	mount.rotation.y=heading if farm.riding else atan2(farm.player.x-pos.x,farm.player.y-pos.y)
	field_pony.update(farm.PonyCare.GROWTH,farm.clock)
	field_pony.gait(phase,moving)
	if not farm.riding: return
	seated=true
	farmer.position=mount.position+mount.basis*Vector3(0,.74,-.105)
	torso.rotation.x=.13
	for i in 2:
		var side:=float(i*2-1)
		legs[i].position.x=.215*side
		legs[i].rotation=Vector3(-.58,0,.52*side)
		arms[i].rotation=Vector3(-1.03,0,.1*side)

func update_scene(delta: float) -> void:
	if not is_instance_valid(farmer):
		return
	update_season_visuals()
	cosmetic_frame=(cosmetic_frame+1)%4
	var uv: Vector2=farm.player
	if farm.profile==farm.HILLS: lodgings.restore(self)
	if farm.animal_room>=0:
		if is_instance_valid(home): home.hide()
		farmer.position=HomeInterior.ORIGIN+Vector3(farm.home_position.x,0,farm.home_position.y)
	elif farm.inside_home:
		if not is_instance_valid(home):
			home=HomeInterior.new()
			add_child(home)
			home.setup(self)
		home.show()
		var local: Vector2=farm.home_position
		farmer.position=HomeInterior.ORIGIN+Vector3(local.x,0,local.y)
	else:
		if is_instance_valid(home): home.hide()
		farmer.position=Vector3(uv.x,ground_height(uv),uv.y)
	var face: Vector2=farm.facing
	var direction := face.normalized()
	if direction.length()>.01:
		var goal := atan2(direction.x,direction.y)
		heading=lerp_angle(heading,goal,1-exp(-16*maxf(delta,.016)))
		farmer.rotation.y=heading
	var walking: bool=farm.walking
	var phase: float=farm.walk_phase
	var stride := sin(phase)*.64 if walking else 0.0
	var work: int=farm.work_tool
	var active: bool=farm.work_index>=0
	var progress := clampf(float(farm.work_elapsed)/float(farm.work_duration),0,1) if active else 0.0
	var bend := sin(progress*PI) if active else 0.0
	torso.position.y=absf(stride)*.08 if walking else sin(float(farm.clock)*2)*.009
	torso.rotation.x=0
	if active:
		torso.rotation.x=bend*(.30 if work==1 else .65)
		torso.position.y=-bend*.09
	for i in range(2):
		var sign_dir := 1.0 if i==0 else -1.0
		legs[i].rotation.x=stride*sign_dir
		arms[i].rotation.x=-stride*sign_dir*.85
		arms[i].rotation.z=sign_dir*.12
	if active:
		arms[1].rotation.x=-bend*(1.15 if work==1 else 1.45)
		arms[0].rotation.x=-bend*.36
		if work==2:
			arms[1].rotation.x=-sin(progress*PI)*1.6
			arms[1].rotation.z=.12+.65*sin(progress*TAU)
		elif work==farm.HARVEST_MODE:
			arms[1].rotation.x=-bend*1.65
			arms[0].rotation.x=-bend*.9
	if farm.riding or field_pony!=null or farm.pony_at.is_finite(): update_mount()
	if active or previous_work_active:
		for i in range(tools.size()):
			tools[i].visible=active and work==i and farm.orchard_work_slot.is_empty() and (i!=farm.HARVEST_MODE or progress>.62)
		var bed_at := farmer.position
		if active:
			if not farm.orchard_work_slot.is_empty():
				var fruit_at:Vector2=farm.orchard_work_slot.position
				bed_at=Vector3(fruit_at.x,.7,fruit_at.y)
			elif farm.work_index<farm.plots.size():
				var bed_uv: Vector2=farm.plots[farm.work_index].uv
				bed_at=Vector3(bed_uv.x+.5,.19,bed_uv.y+.5)
		for i in range(droplets.size()):
			var drop: Node3D=droplets[i]
			drop.visible=active and work==1 and progress>.22
			if drop.visible:
				var t := fmod(progress*2.7+i*.071,1.0)
				var dest := bed_at+Vector3(cos(i*2.4)*.27,0,sin(i*2.4)*.27)
				drop.position=(farmer.position+Vector3(direction.x*.30,.65,direction.y*.30)).lerp(dest,t)+Vector3(0,sin(t*PI)*.20,0)
		for i in range(seeds_fx.size()):
			var seed_node: Node3D=seeds_fx[i]
			var t := clampf((progress-.25)*1.6-i*.04,0,1)
			seed_node.visible=active and work==0 and t>0 and t<1
			if seed_node.visible:
				var dest := bed_at+Vector3(cos(i*2.4)*.23,0,sin(i*2.4)*.23)
				seed_node.position=(farmer.position+Vector3(0,.55,0)).lerp(dest,t)+Vector3(0,sin(t*PI)*.30,0)
	previous_work_active=active
	while chickens.size()<int(farm.hens):
		build_chicken(chickens.size())
	while chickens.size()>int(farm.hens):
		remove_hen(chickens.size()-1)
	while rooster_models.size()<int(farm.rooster_count):
		build_rooster()
	while rooster_models.size()>int(farm.rooster_count):
		var model: Dictionary=rooster_models.pop_back()
		var old_rooster: Node3D=model.root
		old_rooster.hide()
		old_rooster.queue_free()
	while chicks.size()<farm.chick_ages.size():
		var chick := build_chick()
		chick.position=Vector3(8.7,0,10.4)
		chicks.append(chick)
	while chicks.size()>farm.chick_ages.size():
		var old: Node3D=chicks.pop_back()
		old.queue_free()
	if pond_guests:
		winter_pond.update(self)
		var was_empty:=outing.members.is_empty()
		outing.update(self,delta)
		if was_empty!=outing.members.is_empty():
			for guest in pond_guests.birds+pond_guests.ducklings: guest.visible=visual_season!=3 and outing.members.is_empty()
	update_bird_care(delta)
	for i in range(chickens.size()):
		if not care_owns(0,i) and not outing.members.has(chickens[i]):
			update_natural_bird(chickens[i],0,i,delta)
	for i in range(rooster_models.size()):
		if not care_owns(2,i) and not outing.members.has(rooster_models[i].root):
			update_natural_bird(rooster_models[i].root,2,i,delta)
	for i in range(chicks.size()):
		chicks[i].scale=Vector3.ONE
		if not care_owns(1,i) and not outing.members.has(chicks[i]):
			update_natural_bird(chicks[i],1,i,delta)
	update_pigs(delta)
	if pond_guests and farm.clock>=next_pond_frame:
		# Use absolute time so returning to the pond never replays missed frames.
		var near_pond:=uv.distance_squared_to(Vector2(2.1,9.3))<121.0
		if near_pond or camera.is_position_in_frustum(Vector3(2.1,.4,9.3)):
			pond_guests.animate(farm.clock)
			next_pond_frame=farm.clock+.032
		else:
			next_pond_frame=farm.clock+.15
	update_cow_models(delta)
	update_sheep_models(delta)
	if farm.profile==farm.HILLS: lodgings.display(self)
	if farm.profile!=farm.LEGACY and farm.clock<farm.pet_until: Reactions.affection(self)
	# Gentle morning light, then normal daylight and cosmetic dusk.
	update_lighting()
	for i in range(pond_ripples.size()):
		var wave := .70+.13*sin(float(farm.clock)*1.25+float(i)*PI)
		pond_ripples[i].scale=Vector3(wave,.035,wave)
	# Skip duck-house displays until construction finishes.
	if farm.profile!=farm.HILLS or farm.coop_built:
		# Only occupied slots need inspection. An upgraded house can have
		# sixty display meshes even when there are no eggs.
		var count:=mini(eggs_display.size(),int(farm.nest_eggs)+farm.incubating.size())
		if egg_visual_state.size()!=eggs_display.size():
			egg_visual_state.resize(eggs_display.size())
			egg_visual_state.fill(-2)
		for i in maxi(count,previous_egg_count):
			var quality: int=int(farm.visible_egg_quality(i)) if i<count else -1
			var fertile:bool=quality>=0 and pond_guests!=null and (i>=farm.nest_records.size() or farm.nest_records[i].fertile)
			var code:=quality+4 if fertile else quality
			if egg_visual_state[i]==code: continue
			egg_visual_state[i]=code
			eggs_display[i].visible=quality>=0
			if quality>=0:
				eggs_display[i].scale=Vector3(.13,.19,.13)*float(farm.EGG_SCALES[quality])
				if pond_guests: eggs_display[i].material_override=material("#78d8c8" if fertile else "#fff0d6")
		previous_egg_count=count
		var trough_state: Array[int]=[int(farm.watered),int(farm.stored_feed),int(farm.feeder_capacity()),int(farm.feeder_level)]
		if trough_state!=poultry_trough_state:
			poultry_trough_state=trough_state
			if farm.profile==farm.LEGACY: water_surface.visible=bool(farm.watered)
			grain_display.visible=int(farm.stored_feed)>0
			var fill := float(farm.stored_feed)/maxf(1.0,float(farm.feeder_capacity()))
			grain_display.scale.y=clampf(fill*2,.24,1.0)
			if is_instance_valid(reserve_grain):
				reserve_grain.visible=fill>0
				var height := .68 if int(farm.feeder_level)==2 else 1.02
				reserve_grain.scale.y=height*.56*fill
				reserve_grain.position.y=height*.22+height*.28*fill
	update_trade_displays()
	update_construction_crews()
	if farm.profile!=farm.LEGACY:
		care_scene.update(self)
		if not gestures.action.is_empty(): gestures.update(self)
		if manure_piles.has(4): manure_piles[4].visible=farm.cow_manure_ready>0
		if manure_piles.has(5): manure_piles[5].visible=farm.sheep_manure_ready>0
	if not farm.inside_home:
		var low_detail: bool=farm.graphics_quality==0 and delta>0.0
		var clock_phase: float=farm.clock*.9
		var farmer_at:=farmer.position
		for i in range(cosmetic_frame if low_detail else 0,tree_crowns.size(),4 if low_detail else 1):
			if low_detail or delta<=0.0 or cosmetic_frame==i%4 or crown_origins[i].distance_squared_to(farmer_at)<144.0:
				tree_crowns[i].rotation.z=sin(clock_phase+i)*.012
	# Tool actions sync affected beds, dawn and explicit world refreshes sync all.
	if delta<=0.0: refresh_all_beds()
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := viewport_size.x/maxf(viewport_size.y,1.0)
	var base_size := 13.0 if aspect<1.0 else 12.6
	if aspect<.68:
		base_size=12.0
	var view := clampi(int(farm.camera_mode),0,CAMERA_OFFSETS.size()-1)
	var desired_offset: Vector3=CAMERA_OFFSETS[view]
	var desired_size := base_size*float(CAMERA_ZOOMS[view])
	var focus := Vector3(uv.x,.4+farmer.position.y,uv.y)
	if farm.welcome_step!=0 and farm.day==farm.PonyCare.ARRIVAL:
		focus=Vector3(2.3,.45,MARKET_ROAD_Z)
	if farm.inside_home:
		desired_offset=Vector3(0,12,10)
		desired_size=8.3 if aspect<1.0 else 8.7
		focus=farmer.position+Vector3(0,.35,0)
		if farm.home_edit:
			var rect: Rect2=farm.HomeLayout.rect_of(farm.home_selected,farm.home_candidate)
			var center:=rect.get_center()
			focus=HomeInterior.ORIGIN+Vector3(center.x,.15,center.y+.55)
			desired_offset=Vector3(0,15,7)
			desired_size=7.6 if aspect<1.0 else 8.3
	var blend := 1-exp(-7*maxf(delta,.016))
	# Smoothly change camera orientation, pitch and zoom.
	if not camera_initialized:
		active_camera_offset=desired_offset
		camera.size=desired_size
		camera.position=focus+active_camera_offset
		camera_initialized=true
	else:
		active_camera_offset=active_camera_offset.lerp(desired_offset,blend)
		camera.size=lerpf(camera.size,desired_size,blend)
		camera.position=camera.position.lerp(focus+active_camera_offset,blend)
	camera.look_at(camera.position-active_camera_offset,Vector3.UP)

func screen_move_direction(move: Vector2) -> Vector2:
	# Compensate for foreshortening when moving diagonally with a low or high camera.
	# At the original pitch this retains the original steering exactly.
	var classic_sine := 15.0/Vector3(13,15,13).length()
	var pitch_sine := active_camera_offset.y/maxf(.001,active_camera_offset.length())
	var slope := maxf(.18,(24.0/39.0)*pitch_sine/classic_sine)
	var down := Vector2(active_camera_offset.x,active_camera_offset.z).normalized()
	var right := Vector2(down.y,-down.x)
	return (right*move.x+down*(move.y/slope)).normalized()

func screen_to_grid(pt: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(pt)
	var ray := camera.project_ray_normal(pt)
	if absf(ray.y)<.00001:
		return Vector2(-1,-1)
	var hit := origin+ray*((.10-origin.y)/ray.y)
	return Vector2(hit.x,hit.z)

func grid_to_screen(uv: Vector2) -> Vector2:
	return camera.unproject_position(Vector3(uv.x,ground_height(uv)+.15,uv.y))

func build_cowshed() -> void:
	var at: Vector2=farm.COW_SITE
	var barn := group(self,Vector3(at.x,0,at.y))
	barn.name="Cowshed"
	var width := 5.8+float(farm.cow_level-1)*1.0
	box(barn,Vector3(0,.035,0),Vector3(width,.07,6.6),"#b9a778")
	box(barn,Vector3(0,.83,-2.15),Vector3(width-.3,1.66,1.9),"#bb9469")
	box(barn,Vector3(0,.8,-1.17),Vector3(width-.45,1.55,.14),"#8c6544")
	for x in [-1.6,1.6]:
		box(barn,Vector3(x,.75,-1.06),Vector3(.8,1.15,.12),"#533f2e")
	var roof := box(barn,Vector3(0,1.93,-2.15),Vector3(width+.1,.30,2.38),"#78935b")
	add_snow_cap(roof)
	for k in range(8):
		var x := -width*.5+float(k)*width/7.0
		if absf(x)<.8: continue
		rod(barn,Vector3(x,0,3.2),Vector3(x,.75,3.2),.075,"#89613f")
	for side in [-1,1]:
		var x := float(side)*width*.5
		for k in range(5):
			var z := -3.2+float(k)*1.6
			rod(barn,Vector3(x,0,z),Vector3(x,.72,z),.075,"#89613f")
		for height in [.25,.60]:
			rod(barn,Vector3(x,height,-3.2),Vector3(x,height,3.2),.05,"#a77e51")
			rod(barn,Vector3(x,height,3.2),Vector3(float(side)*.8,height,3.2),.05,"#a77e51")
		obstacle_box(at+Vector2(x,0),Vector2(.10,3.2))
		obstacle_box(at+Vector2(float(side)*(width*.25+.4),3.2),Vector2(width*.25-.4,.10))
	obstacle_box(at+Vector2(0,-2.15),Vector2(width*.5,1.05))
	management_ledger(self,Vector3(farm.COW_LEDGER_AT.x,0,farm.COW_LEDGER_AT.y),true,"cow")
	box(barn,Vector3(-width*.5+.65,.23,1.9),Vector3(.9,.42,1.0),"#9c7248")
	box(barn,Vector3(width*.5-.65,.23,1.9),Vector3(.9,.42,1.0),"#8c8f89")
	if farm.profile!=farm.LEGACY:
		care_scene.herd_troughs(self,barn,4,width)
		farm.Products.pile(self,barn,4)
	lantern(barn,Vector3(0,1.38,-1.05))
	batch_static(barn,barn.get_children())

func build_cow_model(record: Dictionary) -> Dictionary:
	if farm.profile==farm.HILLS: return hills_stock.herd(self,record,true)
	var root := group(self)
	root.name="Cattle%d" % int(record.id)
	var body := group(root)
	ball(body,Vector3(0,.94,0),Vector3(1.05,.92,1.62),"#f3e6cf")
	ball(body,Vector3(-.44,1.03,-.20),Vector3(.29,.64,.65),"#79533b")
	ball(body,Vector3(.43,.88,.40),Vector3(.25,.55,.57),"#79533b")
	var legs: Array[Node3D]=[]
	for x in [-.35,.35]:
		for z in [-.55,.55]:
			var leg := group(body,Vector3(x,.68,z))
			rod(leg,Vector3.ZERO,Vector3(0,-.55,0),.095,"#b58e6b")
			box(leg,Vector3(0,-.60,.025),Vector3(.22,.15,.25),"#493b30")
			legs.append(leg)
	var head := group(body,Vector3(0,1.17,.77))
	ball(head,Vector3.ZERO,Vector3(.65,.62,.62),"#eadbc2")
	ball(head,Vector3(0,-.17,.29),Vector3(.59,.32,.32),"#d5a28d")
	for side in [-1,1]:
		var s := float(side)
		ball(head,Vector3(s*.36,.13,0),Vector3(.32,.16,.22),"#926445")
		ball(head,Vector3(s*.24,.06,.22),Vector3(.12,.13,.06),"#392d24")
		ball(head,Vector3(s*.13,-.17,.43),Vector3(.08,.07,.04),"#81574c")
		if bool(record.male):
			rod(head,Vector3(s*.21,.22,-.04),Vector3(s*.43,.49,-.05),.06,"#dac49b")
			rod(head,Vector3(s*.43,.49,-.05),Vector3(s*.49,.56,.05),.038,"#ebd9b3")
	var udder := ball(body,Vector3(0,.54,-.48),Vector3(.46,.29,.45),"#d5a08c")
	udder.visible=false
	var tail := group(body,Vector3(0,1.02,-.79))
	rod(tail,Vector3.ZERO,Vector3(0,-.56,-.11),.04,"#b69270")
	ball(tail,Vector3(0,-.57,-.11),Vector3(.13,.21,.15),"#79533b")
	batch_static(head,head.get_children())
	return {"root":root,"body":body,"legs":legs,"head":head,"udder":udder,"tail":tail,"gait":0.0,"gait_blend":0.0,"grazing":0.0,"head_pitch":0.0}

func herd_wander_target(center: Vector3,index: int,count: int,half_width: float,phase: float,max_columns: int) -> Vector3:
	# Spread animals across the available yard instead of a common circular route.
	var columns := mini(max_columns,maxi(1,count))
	var rows := maxi(1,ceili(float(count)/float(columns)))
	var x := lerpf(-half_width,half_width,float(index%columns+.5)/float(columns))
	var z := lerpf(-.55,2.7,float(index/columns+.5)/float(rows))
	return center+Vector3(clampf(x+cos(phase)*.34,-half_width,half_width),0,clampf(z+sin(phase)*.30,-.75,2.8))

# A four-beat lateral-sequence walk: left hind, left fore, right hind,
# right fore. Each foot stays low in stance and rises only in swing.
# The same phase is driven by actual distance, not absolute game time.
static func herd_foot_pose(cycle: float,leg: int,amplitude: float,lift: float) -> Vector2:
	var phase: float=fposmod(cycle+float(leg)*.25,1.0)
	const STANCE := .64
	if phase<STANCE:
		return Vector2(lerpf(-amplitude,amplitude,phase/STANCE),0.0)
	var u: float=(phase-STANCE)/(1.0-STANCE)
	return Vector2(lerpf(amplitude,-amplitude,smoothstep(0.0,1.0,u)),sin(u*PI)*lift)

func herd_animate(model: Dictionary,target: Vector3,speed: float,delta: float,allowed: bool,called: bool,id: int,is_cow: bool,sick:=false,need:=-1) -> void:
	var clock:float=farm.clock
	var profile:int=farm.profile
	var resting:=0.0
	if profile==farm.HILLS:
		var nap:bool=not called and (farm.day_elapsed>=farm.EVENING_AT or lodgings.napping(clock,id,sick))
		if nap: allowed=false
		resting=move_toward(float(model.get("rest",0)),1.0 if nap else 0.0,delta*2)
		model.rest=resting
	var root: Node3D=model.root
	var before: Vector3=root.position
	var motion: Vector3=target-before
	var distance: float=motion.length()
	if allowed and distance>.10 and delta>0.0:
		var heading: float=atan2(motion.x,motion.z)
		root.rotation.y=rotate_toward(root.rotation.y,heading,delta*(3.8 if is_cow else 5.0))
		var error: float=absf(angle_difference(root.rotation.y,heading))
		# Turn before advancing, avoiding the sideways skating of the old gait.
		if error<.55:
			var taper: float=clampf(distance/.30,.25,1.0)
			root.position=root.position.move_toward(target,delta*speed*taper*cos(error))
	var moved: float=before.distance_to(root.position)
	var step_length: float=(.64 if is_cow else .46)*root.scale.x
	model.gait=fposmod(float(model.gait)+moved/maxf(.05,step_length),1.0)
	var desired: float=clampf(moved/maxf(.001,delta*speed),0.0,1.0) if delta>0.0 else 0.0
	model.gait_blend=move_toward(float(model.gait_blend),desired,delta*5.0)
	# Rest/graze in staggered intervals, without changing feed/water counters.
	var rest_phase: float=fposmod(clock+float(id)*1.71,11.0)
	var graze: bool=allowed and not called and moved<.0005 and rest_phase>4.0 and rest_phase<8.5
	model.grazing=move_toward(float(model.grazing),1.0 if graze else 0.0,delta*1.5)
	var blend: float=model.gait_blend
	var cycle: float=model.gait
	var pitch: float=float(model.grazing)*(.42 if is_cow else .48)+sin(cycle*TAU)*.045*blend
	model.head_pitch=move_toward(float(model.head_pitch),pitch,delta*2.4)
	if root.position.distance_squared_to(farmer.position)>=196.0 and cosmetic_frame!=id%4 and delta>0.0: return
	var body: Node3D=model.body
	# Standing legs retain their last neutral pose. Always refresh after a
	# step, a change in resting height, or an explicit scene refresh.
	if blend!=0.0 or delta<=0.0 or model.get("posed_rest",-1.0)!=resting:
		model.posed_rest=resting if blend==0.0 else -1.0
		var bob: float=(.012 if is_cow else .017)*sin(cycle*TAU*2.0)*blend
		body.position.y=bob-resting*(.29 if is_cow else .18)
		var hip: float=.68 if is_cow else .45
		var length: float=.675 if is_cow else .43
		for j in range(4):
			var leg: Node3D=model.legs[j]
			var pose: Vector2=herd_foot_pose(cycle,j,.26 if is_cow else .31,.065 if is_cow else .060)
			var swing: float=lerpf(pose.x*blend,.96,resting)
			leg.rotation.x=swing
			# Compensate for the shortened vertical leg during rotation, and for
			# body bob, so planted hooves do not bounce in the air.
			leg.position.y=hip-body.position.y-length*(1.0-cos(swing))+pose.y*blend
	var head: Node3D=model.head
	head.rotation.x=float(model.head_pitch)+sin(clock*3.0+id)*.025*float(model.grazing)
	head.rotation.y=sin(clock*.75+id)*.10*(1.0-blend)*(1.0-float(model.grazing))
	if allowed and not called and not sick and resting<.1 and profile!=farm.LEGACY:
		if need>=0 and distance<=.10:
			var facing:=PI*.5 if need==1 else -PI*.5
			root.rotation.y=rotate_toward(root.rotation.y,facing,delta*4)
			head.rotation.x=Reactions.request_pitch(need,clock)
		elif need<0 and blend<.2 and model.grazing<.1:
			Reactions.glance(root,head,farmer.position)
	var tail: Node3D=model.tail
	tail.rotation.z=sin(clock*1.8+id)*(.10+.07*blend)

# Offscreen pasture motion uses accumulated simulation time. Never defer a
# call, a shelter transition, a first pose or a synchronous world refresh.
func pasture_step(model:Dictionary,id:int,elapsed:float) -> float:
	var pending:float=model.get("pending_step",0.0)
	if elapsed>0 and elapsed<.05 and cosmetic_frame!=id%4 and farm.called_id!=id and not lodgings.active and model.has("pending_step"):
		var at:Vector3=model.root.position
		if at.distance_squared_to(farmer.position)>144 and not camera.is_position_in_frustum(at):
			model.pending_step=pending+elapsed
			return -1
	model.pending_step=0.0
	return pending+elapsed if elapsed>0 else 0.0

func update_cow_models(elapsed: float) -> void:
	if farm.cow_data.is_empty() and cow_models.is_empty(): return
	var days:int=farm.LivestockRules.SPECIES[farm.dairy_species].growth
	var records: Array=farm.cow_data
	var count:=records.size()
	var at:Vector2=farm.COW_SITE
	var center:=Vector3(at.x,0,at.y)
	var half_width:=(5.8+float(farm.cow_level-1))*.5-.7
	var hills:bool=farm.profile==farm.HILLS
	var legacy:bool=farm.profile==farm.LEGACY
	var clock:float=farm.clock
	var daytime:bool=farm.day_elapsed<farm.EVENING_AT
	var watered:bool=farm.cow_watered
	var active := {}
	for i in range(count):
		var record: Dictionary=records[i]
		var id: int=record.id
		active[id]=true
		if not cow_models.has(id):
			cow_models[id]=build_cow_model(record)
			var new_root: Node3D=cow_models[id].root
			new_root.position=center+Vector3(-1.5+float(i%4),0,-.3+float(i/4)*1.0)
		var model: Dictionary=cow_models[id]
		var root: Node3D=model.root
		var delta:=pasture_step(model,id,elapsed)
		if delta<0: continue
		var grown: bool=int(record.growth)>=days
		if hills: root.position.y=0.0
		var appearance:int=int(record.growth)*2+int(record.male)
		if model.get("appearance",-1)!=appearance:
			model.appearance=appearance
			root.scale=Vector3.ONE*lerpf(.53,1.0,minf(1.0,float(record.growth)/days))*(1.12 if grown and bool(record.male) else 1.0)
			if hills:
				var maturity:=clampf(float(record.growth)/days,0,1)
				model.head.scale=Vector3.ONE*lerpf(1.23,1.0,maturity)
				model.horns.scale=Vector3(1,.26,.26).lerp(Vector3.ONE*(1.12 if record.male else .75),maturity)
				if model.has("beard"): model.beard.visible=grown
			model.udder.visible=grown and not bool(record.male)
		if lodgings.active and lodgings.sheltered(farm,4,id,visual_season):
			if farm.animal_room==4:
				herd_animate(model,model.root.position,0,delta,false,false,id,true,bool(record.get("sick",false)))
			continue
		var phase := floorf((clock+float(id)*1.71)/8.5)*2.399+float(id)*2.399
		var target := herd_wander_target(center,i,count,half_width,phase,4)
		var need:=-1
		if not legacy and not record.sick:
			need=Care.need(clock,id,record.fed,watered)
			if need>=0:
				var station:=Care.point(farm,4,need==1)
				target=Vector3(station.x+(1.12 if need==0 else -1.12),0,station.y)
		var called: bool=is_called(4,i)
		if called:
			var call: Vector2=farm.call_target
			target=Vector3(clampf(call.x,at.x-2.2,at.x+2.2),0,clampf(call.y,at.y-.8,at.y+3.0))
		var allowed: bool=daytime or called
		herd_animate(model,target,.32 if bool(record.get("sick",false)) else .66,delta,allowed,called,id,true,bool(record.get("sick",false)),need)
		if hills:
			var hop:=0.0
			if not grown and allowed and not record.get("sick",false) and model.gait_blend>.3:
				var t:=fposmod(clock+id*1.71,4.2)/.42
				if t<1: hop=.64*t*(1.0-t)
			root.position.y=hop
	for id in cow_models.keys():
		if not active.has(id):
			var root: Node3D=cow_models[id].root
			root.hide()
			root.queue_free()
			cow_models.erase(id)

func build_sheep_barn() -> void:
	var at: Vector2=farm.SHEEP_SITE
	var barn := group(self,Vector3(at.x,0,at.y))
	barn.name="SheepBarn"
	var width := 6.4+float(farm.sheep_level-1)*1.0
	box(barn,Vector3(0,.035,0),Vector3(width,.07,6.6),"#b9a778")
	box(barn,Vector3(0,.83,-2.15),Vector3(width-.3,1.66,1.9),"#bb9469")
	box(barn,Vector3(0,.8,-1.17),Vector3(width-.45,1.55,.14),"#8c6544")
	for x in [-1.6,1.6]:
		box(barn,Vector3(x,.75,-1.06),Vector3(.8,1.15,.12),"#533f2e")
	var roof := box(barn,Vector3(0,1.93,-2.15),Vector3(width+.1,.30,2.38),"#8b744f")
	add_snow_cap(roof)
	for k in range(8):
		var x := -width*.5+float(k)*width/7.0
		if absf(x)<.8: continue
		rod(barn,Vector3(x,0,3.2),Vector3(x,.75,3.2),.075,"#89613f")
	for side in [-1,1]:
		var x := float(side)*width*.5
		for k in range(5):
			var z := -3.2+float(k)*1.6
			rod(barn,Vector3(x,0,z),Vector3(x,.72,z),.075,"#89613f")
		for height in [.25,.60]:
			rod(barn,Vector3(x,height,-3.2),Vector3(x,height,3.2),.05,"#a77e51")
			rod(barn,Vector3(x,height,3.2),Vector3(float(side)*.8,height,3.2),.05,"#a77e51")
		obstacle_box(at+Vector2(x,0),Vector2(.10,3.2))
		obstacle_box(at+Vector2(float(side)*(width*.25+.4),3.2),Vector2(width*.25-.4,.10))
	obstacle_box(at+Vector2(0,-2.15),Vector2(width*.5,1.05))
	management_ledger(self,Vector3(farm.SHEEP_LEDGER_AT.x,0,farm.SHEEP_LEDGER_AT.y),true,"sheep")
	box(barn,Vector3(-width*.5+.65,.23,1.9),Vector3(.9,.42,1.0),"#9c7248")
	box(barn,Vector3(width*.5-.65,.23,1.9),Vector3(.9,.42,1.0),"#8c8f89")
	if farm.profile!=farm.LEGACY:
		care_scene.herd_troughs(self,barn,5,width)
		farm.Products.pile(self,barn,5)
	lantern(barn,Vector3(0,1.38,-1.05))
	batch_static(barn,barn.get_children())

func build_sheep_model(record: Dictionary) -> Dictionary:
	if farm.profile==farm.HILLS: return hills_stock.herd(self,record,false)
	var root := group(self)
	root.name="Sheep%d" % int(record.id)
	var body := group(root)
	ball(body,Vector3(0,.66,0),Vector3(.65,.63,1.05),"#c3b39a")
	var fleece := group(body,Vector3(0,.72,0))
	for x in [-.24,0.0,.24]:
		for z in [-.36,0.0,.36]:
			ball(fleece,Vector3(x,.08,z),Vector3(.48,.52,.52),"#efe4cf" if x==0.0 else "#ded0b7")
	ball(fleece,Vector3(0,.29,0),Vector3(.70,.40,.96),"#f3ead7")
	var legs: Array[Node3D]=[]
	for x in [-.23,.23]:
		for z in [-.34,.34]:
			var leg := group(body,Vector3(x,.45,z))
			rod(leg,Vector3.ZERO,Vector3(0,-.35,0),.057,"#a9947a")
			box(leg,Vector3(0,-.38,.02),Vector3(.15,.10,.17),"#52473b")
			legs.append(leg)
	var head := group(body,Vector3(0,.85,.53))
	ball(head,Vector3.ZERO,Vector3(.43,.48,.42),"#9c8970")
	ball(head,Vector3(0,.18,-.03),Vector3(.43,.26,.38),"#ede1c9")
	ball(head,Vector3(0,-.12,.16),Vector3(.34,.24,.25),"#ae9a80")
	for side in [-1,1]:
		var s := float(side)
		ball(head,Vector3(s*.23,.08,0),Vector3(.29,.11,.14),"#aa9478")
		ball(head,Vector3(s*.16,.04,.16),Vector3(.08,.09,.04),"#342d26")
		if bool(record.male):
			var previous := Vector3(s*.16,.19,-.03)
			for k in range(1,9):
				var angle := float(k)*TAU/9.0
				var radius := .18*(1.0-float(k)*.065)
				var point := Vector3(s*(.29+radius*sin(angle)),.18+radius*cos(angle),-.03)
				rod(head,previous,point,.045,"#b29160")
				previous=point
	var tail := ball(body,Vector3(0,.60,-.54),Vector3(.19,.21,.23),"#ded0b7")
	batch_static(fleece,fleece.get_children())
	batch_static(head,head.get_children())
	return {"root":root,"body":body,"legs":legs,"head":head,"fleece":fleece,"tail":tail,"gait":0.0,"gait_blend":0.0,"grazing":0.0,"head_pitch":0.0}

func update_sheep_models(elapsed: float) -> void:
	if farm.sheep_data.is_empty() and sheep_models.is_empty(): return
	var records: Array=farm.sheep_data
	var count:=records.size()
	var at:Vector2=farm.SHEEP_SITE
	var center:=Vector3(at.x,0,at.y)
	var half_width:=(6.4+float(farm.sheep_level-1))*.5-.6
	var hills:bool=farm.profile==farm.HILLS
	var legacy:bool=farm.profile==farm.LEGACY
	var clock:float=farm.clock
	var daytime:bool=farm.day_elapsed<farm.EVENING_AT
	var watered:bool=farm.sheep_watered
	var active := {}
	for i in range(count):
		var record: Dictionary=records[i]
		var id: int=record.id
		active[id]=true
		if not sheep_models.has(id):
			sheep_models[id]=build_sheep_model(record)
			var new_root: Node3D=sheep_models[id].root
			new_root.position=center+Vector3(-1.9+float(i%5)*.8,0,-.2+float(i/5)*.65)
		var model: Dictionary=sheep_models[id]
		var root: Node3D=model.root
		var delta:=pasture_step(model,id,elapsed)
		if delta<0: continue
		var grown: bool=int(record.growth)>=6
		var appearance:int=(int(record.growth)*2+int(record.male))*4+int(record.wool_days)
		if model.get("appearance",-1)!=appearance:
			model.appearance=appearance
			if not hills: root.scale=Vector3.ONE*lerpf(.52,1.0,float(record.growth)/6.0)*(1.08 if grown and bool(record.male) else 1.0)
			var stage: int=int(record.wool_days)
			if hills:
				root.scale=Vector3.ONE*lerpf(.57,1.0,float(record.growth)/6.0)
				model.head.scale=Vector3.ONE*lerpf(1.15,1.0,float(record.growth)/6.0)
				if model.has("horns"): model.horns.visible=grown
				model.fleece.scale=Vector3.ONE*lerpf(.91,1.0,stage/3.0)
			else:
				model.fleece.visible=stage>0
				model.fleece.scale=Vector3.ONE*[.40,.63,.82,1.0][stage]
		if lodgings.active and lodgings.sheltered(farm,5,id,visual_season):
			if farm.animal_room==5:
				herd_animate(model,model.root.position,0,delta,false,false,id,false,bool(record.get("sick",false)))
			continue
		var phase := floorf((clock+float(id)*1.37)/7.0)*2.399+float(id)*2.399
		var target := herd_wander_target(center,i,count,half_width,phase,6)
		var need:=-1
		if not legacy and not record.sick:
			need=Care.need(clock,id,record.fed,watered)
			if need>=0:
				var station:=Care.point(farm,5,need==1)
				target=Vector3(station.x+(1.12 if need==0 else -1.12),0,station.y)
		var called: bool=is_called(5,i)
		if called:
			var call: Vector2=farm.call_target
			target=Vector3(clampf(call.x,at.x-2.4,at.x+2.4),0,clampf(call.y,at.y-.8,at.y+3.0))
		var allowed: bool=daytime or called
		herd_animate(model,target,.32 if bool(record.get("sick",false)) else .72,delta,allowed,called,id,false,bool(record.get("sick",false)),need)
	for id in sheep_models.keys():
		if not active.has(id):
			var root: Node3D=sheep_models[id].root
			root.hide()
			root.queue_free()
			sheep_models.erase(id)

# Temporary farm-side workshop. Move the anchor to a village when that map exists.
func build_carpenter() -> void:
	var at: Vector2=farm.CARPENTER_POSITION
	var stall:=group(self,Vector3(at.x,0,at.y))
	stall.name="HalflingCarpenter"
	# Halfling proportions and bare feet match the farmer, not the dwarf builders.
	var npc:=group(stall)
	ball(npc,Vector3(0,.52,0),Vector3(.51,.52,.36),"#d8bd95")
	ball(npc,Vector3(0,.49,.11),Vector3(.39,.42,.23),"#996d48")
	box(npc,Vector3(0,.64,.19),Vector3(.29,.11,.08),"#b58a54")
	halfling.head(npc,Vector3(0,.978,0))
	for side in [-1,1]:
		var k:=float(side)
		ball(npc,Vector3(k*.13,.20,0),Vector3(.18,.32,.20),"#795136")
		halfling.bare_foot(npc,Vector3(k*.15,.065,.09),k)
		rod(npc,Vector3(k*.24,.65,.0),Vector3(k*.31,.40,.12),.065,"#d8bd95")
		ball(npc,Vector3(k*.31,.40,.12),Vector3(.14,.14,.13),"#e6b98c")
	box(npc,Vector3(0,.34,.21),Vector3(.36,.055,.04),"#795136")
	obstacle_box(at,Vector2(.33,.25))
	# Keep the approach from the west clear. Workshop sits east of the NPC.
	var bench:=group(stall,Vector3(1.0,0,-.12))
	box(bench,Vector3(0,.65,0),Vector3(1.03,.12,.58),"#b88754")
	for x in [-.42,.42]:
		for z in [-.19,.19]:
			box(bench,Vector3(x,.30,z),Vector3(.11,.60,.11),"#936b42")
	box(bench,Vector3(0,.22,0),Vector3(.93,.08,.42),"#a27447")
	for i in range(3):
		box(bench,Vector3(-.18,.74+i*.05,-.10),Vector3(.61,.05,.22),"#c89b68")
	rod(bench,Vector3(.22,.74,.15),Vector3(.43,.74,.15),.025,"#936b42")
	box(bench,Vector3(.43,.74,.15),Vector3(.10,.10,.20),"#737d78")
	obstacle_box(at+Vector2(1.0,-.12),Vector2(.53,.30))
	var sign_post:=group(stall,Vector3(.75,0,-.72))
	box(sign_post,Vector3(0,.68,0),Vector3(.10,1.36,.10),"#795136")
	box(sign_post,Vector3(0,1.24,0),Vector3(.85,.32,.09),"#a27447")
	box(sign_post,Vector3(0,1.24,.052),Vector3(.75,.24,.02),"#e3bf89")
	var sign_text:=Label3D.new()
	sign_text.text="Carpenter"
	sign_text.font_size=40
	sign_text.pixel_size=.0035
	sign_text.modulate=Color("#65462e")
	sign_text.outline_size=0
	sign_text.position=Vector3(0,1.24,.072)
	sign_post.add_child(sign_text)
	obstacle_box(at+Vector2(.75,-.72),Vector2(.08,.08))
