extends Node3D
const SeasonSystem = preload("res://Systems/SeasonSystem.gd")
const WeatherSystem = preload("res://Systems/WeatherSystem.gd")
const GroundMotion = preload("res://Systems/GroundMotion.gd")
const NatureVisuals = preload("res://Art/NatureVisuals.gd")
const FarmLandscape = preload("res://Art/FarmLandscape.gd")
const FarmBuildings = preload("res://Art/FarmBuildings.gd")
const ConstructionVisuals = preload("res://Art/ConstructionVisuals.gd")
const LivestockModels = preload("res://Art/LivestockModels.gd")
const AnimalNavigation = preload("res://Art/AnimalNavigation.gd")
const BirdBehavior = preload("res://Art/BirdBehavior.gd")
const HerdAnimation = preload("res://Art/HerdAnimation.gd")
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
	FarmLandscape.path_vertex(self,surface,point,height,color)

func path_mesh(parent: Node3D,surface: SurfaceTool,node_name: String) -> void:
	FarmLandscape.path_mesh(self,parent,surface,node_name)

func build_dirt_path(parent: Node3D,points: PackedVector2Array,width: float,height: float,seed_value: int,soil: Color,verge: Color) -> void:
	FarmLandscape.build_dirt_path(self,parent,points,width,height,seed_value,soil,verge)

func build_ground() -> void:
	FarmLandscape.build_ground(self)

# A tiny daisy cluster with sculpted petals; no separate physics or scripts.
func meadow_flower(parent: Node3D,at: Vector3,tone: String,height: float=.20) -> void:
	FarmLandscape.meadow_flower(self,parent,at,tone,height)

func flower_patch(parent: Node3D,at: Vector3,count: int,seed_value: int) -> void:
	FarmLandscape.flower_patch(self,parent,at,count,seed_value)

func lantern(parent: Node3D,at: Vector3,merge_into_home:=false) -> void:
	FarmBuildings.lantern(self,parent,at,merge_into_home)

func decorate_burrow(home: Node3D) -> void:
	FarmBuildings.decorate_burrow(self,home)

func build_cellar() -> void:
	FarmBuildings.build_cellar(self)

func build_cottage() -> void:
	FarmBuildings.build_cottage(self)

func build_house() -> void:
	FarmBuildings.build_house(self)

func build_pond() -> void:
	FarmLandscape.build_pond(self)

func build_tree(at: Vector3) -> void:
	FarmLandscape.build_tree(self,at)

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
	FarmBuildings.rebuild_coop(self)

# A low halfling-sized management lectern with an open farm ledger.
func management_ledger(parent: Node3D,at: Vector3,pig: bool,animal_icon: String="") -> Node3D:
	return FarmBuildings.management_ledger(self,parent,at,pig,animal_icon)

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
	return AnimalNavigation.build_animal_nav(self,pig)

func nearest_nav_cell(nav: AStarGrid2D,at: Vector2) -> Vector2i:
	return AnimalNavigation.nearest_nav_cell(self,nav,at)

func animal_nav(pig: bool) -> AStarGrid2D:
	return AnimalNavigation.animal_nav(self,pig)

func animal_step(root: Node3D,target: Vector3,speed: float,delta: float,pig: bool) -> Vector3:
	return AnimalNavigation.animal_step(self,root,target,speed,delta,pig)

func call_destination(kind: int) -> Vector3:
	return AnimalNavigation.call_destination(self,kind)

func is_called(kind: int,index: int) -> bool:
	return AnimalNavigation.is_called(self,kind,index)

# Tile courses are children of the sloped roof mesh and inherit its angle.
func cozy_roof_tiles(roof: MeshInstance3D) -> void:
	FarmBuildings.cozy_roof_tiles(self,roof)

func build_coop() -> void:
	FarmBuildings.build_coop(self)

func brooding_position(slot: int) -> Vector3:
	return Vector3(8.1,.13,8.85) if slot==0 else Vector3(10.55+float((slot-1)%2)*.7,.13,8.85+floorf(float(slot-1)/2.0)*.66)

func rebuild_nests() -> void:
	FarmBuildings.rebuild_nests(self)

func rebuild_feeder() -> void:
	FarmBuildings.rebuild_feeder(self)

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
	FarmBuildings.rebuild_pig_pen(self)

func build_pig_pen() -> void:
	FarmBuildings.build_pig_pen(self)

func build_temporary_shelter(pen: Node3D,at: Vector3) -> void:
	FarmBuildings.build_temporary_shelter(self,pen,at)

func build_turf_roof(shelter: Node3D,width: float,depth: float,rise: float) -> void:
	FarmBuildings.build_turf_roof(self,shelter,width,depth,rise)

func build_pig_shelter(pen: Node3D,at: Vector3,width: float,depth: float) -> void:
	FarmBuildings.build_pig_shelter(self,pen,at,width,depth)

func build_pig(index: int) -> Dictionary:
	return LivestockModels.build_pig(self,index)

func remove_pig(index: int) -> void:
	HerdAnimation.remove_pig(self,index)

func clear_pig_feed_visit() -> void:
	HerdAnimation.clear_pig_feed_visit(self)

func pig_walk(model: Dictionary,target: Vector3,speed: float,delta: float) -> bool:
	return HerdAnimation.pig_walk(self,model,target,speed,delta)

func pig_sleep_position(index: int) -> Vector3:
	return HerdAnimation.pig_sleep_position(self,index)

func update_pigs(elapsed: float) -> void:
	HerdAnimation.update_pigs(self,elapsed)

func build_chicken(i: int) -> void:
	LivestockModels.build_chicken(self,i)

func build_rooster() -> void:
	LivestockModels.build_rooster(self)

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
	return LivestockModels.build_chick(self)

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
	BirdBehavior.reset_bird_pose(self,bird)

func set_bird_state(bird: Node3D,state: String,duration: float,target: Vector3=Vector3.ZERO) -> void:
	BirdBehavior.set_bird_state(self,bird,state,duration,target)

func release_nest(bird: Node3D) -> void:
	BirdBehavior.release_nest(self,bird)

func walk_bird(bird: Node3D,target: Vector3,speed: float,delta: float) -> bool:
	return BirdBehavior.walk_bird(self,bird,target,speed,delta)

func yard_target(kind: int,index: int) -> Vector3:
	return BirdBehavior.yard_target(self,kind,index)

func select_behavior(bird: Node3D,kind: int,index: int) -> void:
	BirdBehavior.select_behavior(self,bird,kind,index)

func update_natural_bird(bird: Node3D,kind: int,index: int,delta: float) -> void:
	BirdBehavior.update_natural_bird(self,bird,kind,index,delta)

func care_owns(kind: int,index: int) -> bool:
	return BirdBehavior.care_owns(self,kind,index)

func care_bird() -> Node3D:
	return BirdBehavior.care_bird(self)

func clear_care_visit() -> void:
	BirdBehavior.clear_care_visit(self)

func update_bird_care(delta: float) -> void:
	BirdBehavior.update_bird_care(self,delta)

func construction_position(kind: int) -> Vector3:
	return ConstructionVisuals.construction_position(self,kind)

func build_dwarf(parent: Node3D,index: int) -> Dictionary:
	return ConstructionVisuals.build_dwarf(self,parent,index)

func build_construction_site(kind: int) -> Dictionary:
	return ConstructionVisuals.build_construction_site(self,kind)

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
	FarmBuildings.build_cowshed(self)

func build_cow_model(record: Dictionary) -> Dictionary:
	return LivestockModels.build_cow_model(self,record)

func herd_wander_target(center: Vector3,index: int,count: int,half_width: float,phase: float,max_columns: int) -> Vector3:
	return HerdAnimation.herd_wander_target(self,center,index,count,half_width,phase,max_columns)

# A four-beat lateral-sequence walk: left hind, left fore, right hind,
# right fore. Each foot stays low in stance and rises only in swing.
# The same phase is driven by actual distance, not absolute game time.
static func herd_foot_pose(cycle: float,leg: int,amplitude: float,lift: float) -> Vector2:
	return HerdAnimation.herd_foot_pose(cycle,leg,amplitude,lift)

func herd_animate(model: Dictionary,target: Vector3,speed: float,delta: float,allowed: bool,called: bool,id: int,is_cow: bool,sick:=false,need:=-1) -> void:
	HerdAnimation.herd_animate(self,model,target,speed,delta,allowed,called,id,is_cow,sick,need)

# Offscreen pasture motion uses accumulated simulation time. Never defer a
# call, a shelter transition, a first pose or a synchronous world refresh.
func pasture_step(model:Dictionary,id:int,elapsed:float) -> float:
	return HerdAnimation.pasture_step(self,model,id,elapsed)

func update_cow_models(elapsed: float) -> void:
	HerdAnimation.update_cow_models(self,elapsed)

func build_sheep_barn() -> void:
	FarmBuildings.build_sheep_barn(self)

func build_sheep_model(record: Dictionary) -> Dictionary:
	return LivestockModels.build_sheep_model(self,record)

func update_sheep_models(elapsed: float) -> void:
	HerdAnimation.update_sheep_models(self,elapsed)

# Temporary farm-side workshop. Move the anchor to a village when that map exists.
func build_carpenter() -> void:
	FarmBuildings.build_carpenter(self)

