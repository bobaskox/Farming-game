extends RefCounted
# Deterministic outdoor geometry: paths, terrain, flowers, trees and pond.
# World owns shared meshes, materials, nodes, collision and animation lists.

static func path_vertex(world: Node3D, surface: SurfaceTool,point: Vector2,height: float,color: Color) -> void:
	surface.set_normal(Vector3.UP)
	surface.set_color(color)
	# Continuous world-space UVs, no seams at path segment joins.
	surface.set_uv(point/2.8)
	surface.add_vertex(Vector3(point.x,height,point.y))

static func path_mesh(world: Node3D, parent: Node3D,surface: SurfaceTool,node_name: String) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name=node_name
	instance.mesh=surface.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	if node_name!="PathFlecks": mat.albedo_texture=world.earth_texture
	mat.roughness=1.0
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	instance.material_override=mat
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance

static func build_dirt_path(world: Node3D, parent: Node3D,points: PackedVector2Array,width: float,height: float,seed_value: int,soil: Color,verge: Color,wheel_ruts: bool=false) -> MeshInstance3D:
	if points.size()<2: return null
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
	var ochre := soil.lerp(Color("#b98050"),.65)
	var dust := soil.lightened(.23)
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
			# Soft mossy shoulders, warm worn center, gently shaded transitions.
			var color := verge.lerp(soil,.16).lightened(tone+.035) if j==0 or j==4 else soil.lightened(.07+tone) if j==2 else soil.darkened(.035-tone)
			# Larger ochre and terracotta washes, following the path instead of a repeating tile.
			var pool:=sin(center.x*.91+sin(center.y*.77))+cos(center.y*1.14+across*1.2)
			if j>0 and j<4:
				color=color.lerp(ochre,smoothstep(.0,1.45,pool)*.42)
				color=color.lerp(dust,smoothstep(.0,1.45,-pool)*.48)
				if wheel_ruts and j!=2: color=color.darkened(.21)
			colors.append(color)
		if i>0:
			for j in range(4):
				path_vertex(world,surface,previous[j],height,previous_colors[j])
				path_vertex(world,surface,row[j],height,colors[j])
				path_vertex(world,surface,row[j+1],height,colors[j+1])
				path_vertex(world,surface,previous[j],height,previous_colors[j])
				path_vertex(world,surface,row[j+1],height,colors[j+1])
				path_vertex(world,surface,previous[j+1],height,previous_colors[j+1])
		previous=row
		previous_colors=colors
		if i>1 and i<samples.size()-2 and i%2==0:
			# Small irregular ochre and stone-colored flecks, all in one mesh.
			var at := center+lateral*half_width*random.randf_range(-.78,.78)
			var radius := random.randf_range(.022,.069)
			if i%6==0 and width>.8 and not wheel_ruts:
				# Irregular warm-grey flagstones, oriented along the trail. Same mesh budget.
				var stone:=center+lateral*half_width*.28*sin(float(i)*1.7)
				var phase:=float(i)*.73
				var size:=minf(width*.25,.27)
				var stone_color:=Color("#b9a58b").lerp(Color("#d6c6a9"),.5+.5*sin(phase))
				var border_color:=stone_color.darkened(.14)
				for k in 7:
					var a:=TAU*k/7.0+phase
					var b:=TAU*(k+1)/7.0+phase
					var p:Vector2=(tangent*cos(a)*size+lateral*sin(a)*size*.68)*(1.0+.11*sin(float(k)*2.4+phase))
					var q:Vector2=(tangent*cos(b)*size+lateral*sin(b)*size*.68)*(1.0+.11*sin(float((k+1)%7)*2.4+phase))
					path_vertex(world,scatter,stone,height+.030,stone_color.lightened(.12))
					path_vertex(world,scatter,stone+p,height+.018,stone_color)
					path_vertex(world,scatter,stone+q,height+.018,stone_color)
					for edge in [p,q,q*1.15,p,q*1.15,p*1.15]:
						path_vertex(world,scatter,stone+edge,height+(.018 if edge==p or edge==q else .002),border_color)
			var tint := soil.darkened(random.randf_range(.12,.25)) if i%4==0 else soil.lightened(random.randf_range(.12,.28))
			for j in range(5):
				var angle := float(j)*TAU/5.0
				var next_angle := float(j+1)*TAU/5.0
				path_vertex(world,scatter,at,height+.001,tint)
				path_vertex(world,scatter,at+Vector2(cos(angle),sin(angle)*.65)*radius,height+.001,tint)
				path_vertex(world,scatter,at+Vector2(cos(next_angle),sin(next_angle)*.65)*radius,height+.001,tint)
			flecks+=1
	var ribbon := path_mesh(world,parent,surface,"DirtRibbon")
	if flecks>0: path_mesh(world,parent,scatter,"PathFlecks")
	return ribbon

const Paint=preload("res://Art/Painterly.gd")
static var meadow_meshes: Dictionary={}
const MEADOW_CELLS:=32

static func painted_meadow(extent:float,center:float) -> ArrayMesh:
	# The old flat box top becomes one indexed colour-washed surface.
	# Same footprint and height; no physics, new draw calls or screen filter.
	var key:=Vector2(extent,center)
	if meadow_meshes.has(key): return meadow_meshes[key]
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var side:=MEADOW_CELLS+1
	for z in side:
		for x in side:
			var p:=Vector2.ONE*(center-extent*.5)+Vector2(x,z)*extent/MEADOW_CELLS
			vertices.append(Vector3(p.x,-.01,p.y))
			normals.append(Vector3.UP)
			colors.append(Paint.meadow_tint(p))
			uv.append(p/38.0)
			if x<MEADOW_CELLS and z<MEADOW_CELLS:
				var i:=z*side+x
				indices.append_array(PackedInt32Array([i,i+1,i+side,i+side+1,i+side,i+1]))
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	meadow_meshes[key]=mesh
	return mesh

static func build_farm_paths(world: Node3D, hills: bool) -> void:
	var paths: Node3D = world.group(world)
	paths.name="FarmPaths"
	var soil := Color("#efd2a3") if hills else Color("#c59b72")
	var verge := Color("#a7bc7c") if hills else Color("#abb17c")
	# Both cart roads retain the same centerline as the merchant and crews.
	var road := PackedVector2Array()
	for x in [-10,-7,-4,-1,2,5,8,11,14,17,20,23,26,29,32]:
		road.append(Vector2(x,world.MARKET_ROAD_Z))
	build_dirt_path(world,paths,road,1.56 if hills else 1.82,.012,210,soil,verge,not hills).name="MarketRoad"
	# A worn apron joins the cellar steps and both counters.
	build_dirt_path(world,paths,PackedVector2Array([Vector2(-5.65,5.42),Vector2(-3.32,5.5),Vector2(-1.32,5.46),Vector2(.58,5.45),Vector2(2.45,5.16)]),1.52,.014,216,soil,verge)
	var farm_walk := PackedVector2Array([
		Vector2(4.5,.1),Vector2(4.5,2.4),Vector2(4.5,5.05),Vector2(4.5,6.68),
		Vector2(4.5,9),Vector2(4.5,12),Vector2(4.5,13.6),Vector2(4.1,14.4),Vector2(.15,14.4)])
	var meadow_walk := PackedVector2Array([
		Vector2(14.55,6.5),Vector2(14.55,10),Vector2(14.55,13.8),Vector2(14.55,17.5),
		Vector2(14.55,22),Vector2(14.55,26),Vector2(14.55,29.8)])
	if hills:
		farm_walk=PackedVector2Array([
			Vector2(4.5,.1),Vector2(4.72,2.4),Vector2(4.35,5.05),Vector2(4.5,6.68),
			Vector2(4.76,8.6),Vector2(4.2,11.2),Vector2(4.48,13.55),Vector2(4,14.4),
			Vector2(2.05,14.55),Vector2(.15,14.4)])
		meadow_walk=PackedVector2Array([
			Vector2(14.55,6.5),Vector2(14.85,10),Vector2(14.2,13.8),Vector2(14.55,17.5),
			Vector2(14.12,22),Vector2(14.92,26),Vector2(14.55,29.8)])
		var kitchen_garden := PackedVector2Array([
			Vector2(-1.5,-3.3),Vector2(-1.3,-1.9),Vector2(-2.27,.1),Vector2(-3.68,.7),
			Vector2(-4.48,2.4),Vector2(-4.18,4.0),Vector2(-4.45,5.55)])
		build_dirt_path(world,paths,kitchen_garden,.89,.025,492,soil,verge).name="KitchenGardenWalk"
	build_dirt_path(world,paths,farm_walk,1.16 if hills else 1.38,.016,211,soil,verge)
	# Short branch to the front door and an approach to the model showcase.
	var house_walk := PackedVector2Array([Vector2(2.3,4.05),Vector2(2.45,4.65),Vector2(3.35,5.05),Vector2(4.45,5.05)])
	build_dirt_path(world,paths,house_walk,1.08 if hills else 1.18,.019,212,soil,verge)
	build_dirt_path(world,paths,PackedVector2Array([Vector2(14.55,17.5),Vector2(12.5,17.9),Vector2(10.0,18.75),Vector2(9.85,21.75)]),1.20,.023,215,soil,verge)
	build_dirt_path(world,paths,meadow_walk,1.12 if hills else 1.32,.022,213,soil,verge).name="MeadowWalk"
	build_dirt_path(world,paths,PackedVector2Array([Vector2(14.55,17.5),Vector2(16.5,17.7),Vector2(20.3,17.32),Vector2(25,17.6),Vector2(29.8,17.5)]),1.18,.025,214,soil,verge)

static func build_hills_waypost(world: Node3D) -> void:
	var post:Node3D=world.group(world,Vector3(3.43,0,5.52))
	post.name="HillsWaypost"
	var planks:Array=[world.box(post,Vector3(0,.82,0),Vector3(.13,1.64,.13),"#795136")]
	var destinations:=["← Shipping","Well ↘","Duck house →"]
	for i in destinations.size():
		var height:=1.52-float(i)*.27
		planks.append(world.box(post,Vector3(0,height,0),Vector3(1.63,.24,.10),"#936b42"))
		var label:=Label3D.new()
		label.text=destinations[i]
		label.position=Vector3(0,height,.065)
		label.font_size=40
		label.pixel_size=.0047
		label.modulate=Color("#fff2cf")
		label.outline_modulate=Color("#513a28")
		label.outline_size=5
		post.add_child(label)
	world.batch_static(post,planks)

static func build_ground(world: Node3D) -> void:
	var hills: bool=world.farm.profile==world.farm.HILLS
	var flowers: Node3D = world.group(world)
	flowers.name="SeasonalMeadowFlowers"
	flowers.visible=world.SeasonSystem.season(world.farm.day)<2
	world.seasonal_flowers.append(flowers)
	if hills: world.HillsGarden.new().meadow(flowers)
	var extent: float=world.farm.MAP_SIZE
	var center: float=(float(world.farm.MAP_MIN)+float(world.farm.MAP_MAX))*.5
	world.box(world,Vector3(center,-.32,center),Vector3(extent+18,.55,extent+18),"#789f59")
	var meadow:MeshInstance3D=world.mesh(world,painted_meadow(extent,center),Vector3.ZERO,Vector3.ONE,"#91b963")
	meadow.name="PaintedMeadow"
	meadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	build_farm_paths(world,hills)
	if hills:
		build_hills_waypost(world)
		world.terrain=world.Terrain.new()
		var ridge: MeshInstance3D =world.mesh(world,world.terrain.build(),Vector3.ZERO,Vector3.ONE,"#91b963")
		ridge.name="WalkableRidge"
	for i in range(60):
		var x: float = world.rng.randf_range(-7.6,29.6)
		var z: float = world.rng.randf_range(-7.6,29.6)
		if absf(z-world.MARKET_ROAD_Z)<.75 or (x<2 and z>4.35 and z<6): continue
		if world.farm.profile==world.farm.HILLS and x<3 and z>=-3.5 and z<.5: continue
		if x>=0 and x<=22 and z>=0 and z<=22:
			continue
		if absf(x-world.PIG_PEN_ORIGIN.x)<4.2 and absf(z-world.PIG_PEN_ORIGIN.z)<4.1:
			continue
		var floor_y: float =world.ground_height(Vector2(x,z))
		if i%3==0:
			if world.nature.place(world,"grass",Vector3(x,floor_y,z),.40,.23,float(i)*2.39996)==null:
				world.ball(world,Vector3(x,floor_y+.065,z),Vector3(.28,.11,.21),"#80aa56")
		else: world.ball(world,Vector3(x,floor_y+.065,z),Vector3(.28,.11,.21),"#80aa56")
		if i%3==0:
			if world.nature.place(flowers,"flower",Vector3(x,floor_y,z),.24,.25,float(i)*2.39996)==null:
				world.ball(flowers,Vector3(x,floor_y+.15,z),Vector3(.13,.11,.13),"#f3d37e" if i%2==0 else "#e5a1b0")
	for at in [Vector3(-5.6,0,-4.8),Vector3(-2.8,0,-5.7),Vector3(7.5,0,-4.5),Vector3(23.7,0,3.8),Vector3(26.0,0,10.7),Vector3(25.0,0,23.5),Vector3(17.5,0,26.8),Vector3(5.0,0,27.0),Vector3(-6.5,0,26.0)]:
		build_tree(world,at+Vector3.UP*world.ground_height(Vector2(at.x,at.z)))
	# Low orchard away from the hens.
	for i in range(7):
		build_tree(world,Vector3(16.2+float(i%4)*2.1,0,1.3+float(i/4)*2.0))
	for i in range(45):
		var x: float = world.rng.randf_range(11.3,21.7)
		var z: float = world.rng.randf_range(8.0,21.7)
		if absf(x-14.55)<.7 or absf(z-17.5)<.7:
			continue
		world.ball(world,Vector3(x,.065,z),Vector3(.28,.11,.21),"#80aa56")
		if i%3==0:
			world.ball(flowers,Vector3(x,.15,z),Vector3(.13,.11,.13),"#f3d37e" if i%2==0 else "#e5a1b0")
	# Small flowers and grass along the existing paths, clear of the crops.
	for i in range(12):
		var x: float = 3.1+float(i)*.63
		var side := -1.0 if i%2==0 else 1.0
		var z: float = world.MARKET_ROAD_Z+side*.96
		if x>4.65 and side<0: continue
		if x>6.0 and side>0: continue
		var at := Vector3(x,.022,z)
		world.ball(world,at+Vector3(0,.028,0),Vector3(.13,.065,.09),"#a69b83")
		if i%3==0:
			world.rod(flowers,at,at+Vector3(.12,.16,0),.014,"#4f813d")
			world.ball(flowers,at+Vector3(.12,.17,0),Vector3(.105,.075,.105),"#f3d37e" if i%2==0 else "#e5a1b0")
	for i in range(90):
		var x: float = world.rng.randf_range(.15,10.8)
		var z: float = world.rng.randf_range(.15,10.8)
		if x<1.6 and z>4.3 and z<6: continue
		if (x>4.65 and x<14.3 and z>2.65 and z<6.9) or (x>6 and z>7) or absf(z-world.MARKET_ROAD_Z)<.87 or absf(x-4.5)<.6:
			continue
		if Vector2(x,z).distance_to(Vector2(2.4,2.4))<2.1 or Vector2(x,z).distance_to(Vector2(2.2,7.3))<1.6:
			continue
		var at := Vector3(x,.065,z)
		if i%4==0:
			world.rod(flowers,at,at+Vector3(.03,.16,0),.018,"#4f813d")
			world.ball(flowers,at+Vector3(.03,.19,0),Vector3(.15,.09,.15),"#f3d37e" if i%2==0 else "#e5a1b0")
		else:
			world.ball(world,at,Vector3(.18,.09,.11),"#759e4f")
	# Curated low flower clumps away from roads, buildings and crop beds.
	for at in [Vector3(.45,.02,3.8),Vector3(.40,.02,4.2),Vector3(1.56,.02,4.52),Vector3(3.24,.02,5.85),Vector3(1.12,.02,9.20),Vector3(2.10,.02,10.6),Vector3(4.0,.02,1.6),Vector3(5.15,.02,2.25),Vector3(14.05,.02,2.2),Vector3(15.85,.02,5.1),Vector3(-4.52,.02,4.91),Vector3(-1.55,.02,7.0)]:
		flower_patch(world,world,at,3,int(absf(at.x*101.0+at.z*97.0)))
	world.batch_static(flowers,flowers.get_children())
	# Distant, low hills are behind the farm, never above the chickens.
	for i in range(15):
		var x: float = -10.0+i*2.7
		world.ball(world,Vector3(x,-.45,-11.1),Vector3(4.2,2.6,4.0),"#86ae69")
	for i in range(15):
		var z: float = -10.0+i*2.7
		if absf(z-world.MARKET_ROAD_Z)<2.8: continue
		world.ball(world,Vector3(-11.1,-.55,z),Vector3(4,2.3,4),"#8eb473")

static func meadow_flower(world: Node3D, parent: Node3D,at: Vector3,tone: String,height: float=.20) -> void:
	world.rod(parent,at,at+Vector3(.025,height,0),.014,"#538744")
	world.ball(parent,at+Vector3(-.055,height*.42,0),Vector3(.13,.045,.065),"#7cad49").rotation_degrees.z=-30
	var center := at+Vector3(.025,height,0)
	for k in range(5):
		var angle := float(k)*TAU/5.0
		world.ball(parent,center+Vector3(cos(angle)*.052,0,sin(angle)*.052),Vector3(.085,.045,.085),tone)
	world.ball(parent,center+Vector3(0,.026,0),Vector3(.074,.05,.074),"#efc45c")

static func flower_patch(world: Node3D, parent: Node3D,at: Vector3,count: int,seed_value: int) -> void:
	var patch: Node3D = world.group(parent,at)
	patch.name="Wildflowers"
	patch.visible=world.SeasonSystem.season(world.farm.day)<2
	world.seasonal_flowers.append(patch)
	var random := RandomNumberGenerator.new()
	random.seed=seed_value
	for k in range(count):
		var pos := Vector3(random.randf_range(-.24,.24),0,random.randf_range(-.17,.17))
		var tone: String=["#fff0d6","#f2bbd4","#c1a0e3"][k%3]
		var height: float=random.randf_range(.13,.25)
		if world.nature.place(patch,"flower",pos,.22,height,float(k)*2.39996)==null:
			meadow_flower(world,patch,pos,tone,height)
	world.batch_static(patch,patch.get_children())

static func build_pond(world: Node3D) -> void:
	var pond: Node3D = world.group(world,Vector3(2.1,0,8.55))
	world.obstacle_ellipse(Vector2(2.1,8.55),Vector2(1.36,1.06))
	world.ball(pond,Vector3(0,.035,0),Vector3(2.65,.18,2.05),"#a9b191")
	if world.farm.profile==world.farm.HILLS: world.HillsGarden.new().bank(pond)
	if world.farm.profile==world.farm.HILLS:
		world.pond_guests=world.PondGuests.new()
		world.pond_guests.setup(world,pond)
	world.pond_surface=MeshInstance3D.new()
	world.pond_surface.name="TurquoisePond"
	world.pond_surface.mesh=world.Storybook.pool()
	world.pond_surface.scale=Vector3(1.225,1,.93)
	var water:=StandardMaterial3D.new()
	water.vertex_color_use_as_albedo=true
	water.roughness=.49
	world.pond_surface.material_override=water
	world.pond_surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pond.add_child(world.pond_surface)
	for i in range(12):
		var a := i*TAU/12
		if world.farm.profile==world.farm.HILLS and i==0: continue
		if world.nature.place(pond,"rock",Vector3(cos(a)*1.25,.005,sin(a)*.95),.32,.23,a)==null:
			world.ball(pond,Vector3(cos(a)*1.25,.12,sin(a)*.95),Vector3(.32,.23,.27),"#c8bea5")
	var lilies: Node3D =world.group(pond)
	lilies.name="WaterLilies"
	for i in range(4):
		var x: float = -.65+i*.38
		if world.pond_guests: x=(float(i)-1.5)*.24
		var z: float = sin(i*2.4)*(.12 if world.pond_guests else .42)
		world.ball(lilies,Vector3(x,.18,z),Vector3(.34,.035,.27),"#78a94e")
		if i%2==0:
			world.ball(lilies,Vector3(x,.24,z),Vector3(.15,.13,.15),"#edb0c9")
	# Delicate pink and ivory water lilies with a small, animated surface ripple.
	for point in [Vector3(-.48,.182,-.22),Vector3(.52,.182,.26)]:
		if world.pond_guests: point*=Vector3(.43,1,.46)
		for k in range(6):
			var angle := float(k)*TAU/6.0
			var petal: MeshInstance3D = world.ball(lilies,point+Vector3(cos(angle)*.078,.045,sin(angle)*.078),Vector3(.13,.065,.09),"#fff0e3" if k%2==0 else "#efb0c9")
			petal.rotation.y=-angle
		world.ball(lilies,point+Vector3(0,.083,0),Vector3(.10,.055,.10),"#f3d37e")
	world.batch_static(lilies,lilies.get_children())
	if world.pond_guests: world.winter_pond.build(world,pond,lilies)
	var ripple_mesh := TorusMesh.new()
	ripple_mesh.inner_radius=.43
	ripple_mesh.outer_radius=.48
	ripple_mesh.rings=16
	ripple_mesh.ring_segments=6
	for i in range(2):
		var ripple: MeshInstance3D = world.mesh(pond,ripple_mesh,Vector3(.28-float(i)*.55,.169,-.12+float(i)*.25),Vector3(.72,.035,.72),"#99d6d4")
		ripple.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.pond_ripples.append(ripple)
	for i in range(6):
		var at := Vector3(-1.05+i*.13,.09,-.68)
		world.rod(pond,at,at+Vector3(.05,.4,0),.025,"#668b45")

static func build_tree(world: Node3D, at: Vector3) -> void:
	if world.farm.profile==world.farm.HILLS and world.farm.orchard_level>0 and world.farm.Orchard.BOUNDS.has_point(Vector2(at.x,at.z)): return
	var root: Node3D = world.group(world,at)
	world.obstacle_ellipse(Vector2(at.x,at.z),Vector2(.16,.16))
	# Keep the decorative orchard, its fruit and animations unchanged.
	if not (at.x>=16.0 and at.x<24.0 and at.z<5.0):
		var imported: Node3D =world.nature.place(root,"tree",Vector3.ZERO,2.1,2.6,at.x*2.39996+at.z)
		if imported!=null:
			world.tree_crowns.append(imported)
			world.crown_origins.append(imported.global_position)
			return
	world.cylinder(root,Vector3(0,.67,0),Vector3(.29,1.34,.29),"#805637")
	world.rod(root,Vector3(0,.65,0),Vector3(.45,1.42,.12),.10,"#916943")
	world.rod(root,Vector3(0,.75,0),Vector3(-.43,1.42,-.15),.085,"#916943")
	var crown: Node3D = world.group(root,Vector3(0,1.35,0))
	var fruit_group: Node3D = world.group(crown)
	fruit_group.visible=world.SeasonSystem.season(world.farm.day)<2
	world.seasonal_flowers.append(fruit_group)
	world.ball(crown,Vector3(-.37,.10,0),Vector3(1.35,1.30,1.35),"tree_dark")
	world.ball(crown,Vector3(.38,.14,.12),Vector3(1.35,1.34,1.27),"tree_mid")
	world.ball(crown,Vector3(0,.57,-.15),Vector3(1.40,1.35,1.35),"tree_light")
	world.ball(crown,Vector3(.08,.14,.42),Vector3(1.21,.97,1.05),"tree_tip")
	world.ball(crown,Vector3(-.12,.37,-.48),Vector3(1.10,1.18,1.15),"tree_tip")
	for i in range(5):
		var a := float(i)*2.4
		var tuft: MeshInstance3D = world.ball(crown,Vector3(cos(a)*.54,.48+sin(a*2.0)*.15,sin(a)*.54),Vector3(.47,.32,.49),"tree_bright" if i%2==0 else "tree_tip")
		tuft.rotation.y=a
		if at.x>=16.0 and at.x<24.0 and at.z<5.0:
			world.ball(fruit_group,Vector3(cos(a)*.79,.21+sin(a)*.21,sin(a)*.78),Vector3(.218,.213,.212),"#e34e2e")
	for k in range(3):
		var a := float(k)*TAU/3.0
		world.rod(root,Vector3(0,.14,0),Vector3(cos(a)*.31,.04,sin(a)*.31),.075,"#916943")
	for piece in crown.get_children():
		if piece is MeshInstance3D: piece.mesh=world.Storybook.canopy()
	crown.name="OrchardCrown"
	world.batch_static(fruit_group,fruit_group.get_children())
	world.batch_static(crown,crown.get_children())
	world.tree_crowns.append(crown)
	world.crown_origins.append(crown.global_position)

