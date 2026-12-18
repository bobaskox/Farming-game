extends RefCounted
# Exterior buildings, livestock enclosures and their static fittings.
# World owns the actual nodes, materials, obstacle lists and mutable state.

static func lantern(world: Node3D, parent: Node3D,at: Vector3,merge_into_home:=false) -> void:
	var lamp: Node3D = world.group(parent,at)
	lamp.name="HalflingLantern"
	world.rod(lamp,Vector3(0,.19,-.12),Vector3(0,.19,0),.018,"#765439")
	world.rod(lamp,Vector3(0,.19,0),Vector3(0,.08,0),.016,"#765439")
	world.box(lamp,Vector3(0,-.045,0),Vector3(.17,.23,.17),"#ffd58c")
	for x in [-.09,.09]:
		for z in [-.09,.09]:
			world.box(lamp,Vector3(x,-.045,z),Vector3(.024,.27,.024),"#795136")
	world.box(lamp,Vector3(0,-.18,0),Vector3(.22,.04,.22),"#795136")
	world.cone(lamp,Vector3(0,.10,0),Vector3(.27,.12,.27),"#795136")
	if merge_into_home:
		for part in lamp.get_children(): part.reparent(parent,true)
	else:
		world.batch_static(lamp,lamp.get_children())

static func decorate_burrow(world: Node3D, home: Node3D) -> void:
	var trim: Node3D = world.group(home)
	trim.name="CarvedDoorArch"
	# Individually colored stone blocks following the curve of the round entrance.
	for k in range(11):
		var a := PI*float(k)/10.0
		var stone: MeshInstance3D = world.box(trim,Vector3(cos(a)*.59,.58+sin(a)*.59,1.74),Vector3(.17,.17,.15),["#c9ac85","#d8bd95","#bba07b"][k%3])
		stone.rotation.z=a-PI*.5
	for side in [-1,1]:
		var x := float(side)*.60
		for k in range(2):
			world.box(trim,Vector3(x,.23+float(k)*.17,1.72),Vector3(.15,.16,.13),"#c9ac85")
	lantern(world,home,Vector3(-1.43,.88,1.52),world.farm.profile==world.farm.HILLS)
	lantern(world,home,Vector3(1.43,.88,1.52),world.farm.profile==world.farm.HILLS)
	# Roof vegetation hugs the hill; leaves and flowers are static batched detail.
	var roof: Node3D = world.group(home)
	roof.name="LivingRoof"
	for k in range(18):
		var a := float(k)*2.39996
		var radius := .25+float(k%5)*.11
		var x := cos(a)*1.80*radius
		var z := sin(a)*1.60*radius-.08
		var y := .80+1.125*sqrt(maxf(.04,1.0-pow(x/1.85,2)-pow((z+.08)/1.675,2)))
		for j in range(3):
			var leaf: MeshInstance3D = world.ball(roof,Vector3(x+float(j-1)*.075,y+.025,z),Vector3(.12,.09,.19),["#81b64f","#a6cf63","#6c9f43"][j])
			leaf.rotation.y=a+float(j)*.7
		if k%4==0: world.meadow_flower(roof,Vector3(x,y,z),"#fff0d6",.11)
	world.batch_static(roof,roof.get_children())
	world.batch_static(trim,trim.get_children())
	# Low pots stay alongside the facade, not in the approach to the door.
	for side in [-1,1]:
		var planter: Node3D = world.group(home,Vector3(float(side)*1.40,0,1.43))
		world.cylinder(planter,Vector3(0,.10,0),Vector3(.29,.20,.29),"#b8754e")
		world.cylinder(planter,Vector3(0,.20,0),Vector3(.31,.06,.31),"#d69d68")
		for k in range(3):
			world.meadow_flower(planter,Vector3(float(k-1)*.07,.22,0),"#c1a0e3",.16+float(k%2)*.07)
		world.batch_static(planter,planter.get_children())

static func build_cellar(world: Node3D) -> void:
	var at: Vector2=world.farm.CELLAR_POSITION
	var cellar: Node3D = world.group(world,Vector3(at.x,0,at.y-1.10))
	cellar.name="RootCellar"
	world.obstacle_ellipse(Vector2(at.x,at.y-1.10),Vector2(1.05,.95))
	world.ball(cellar,Vector3(0,.39,-.08),Vector3(2.30,1.52,2.0),"#719648")
	world.ball(cellar,Vector3(0,.53,-.12),Vector3(2.14,1.42,1.87),"#a3c16b")
	world.box(cellar,Vector3(0,.47,.66),Vector3(1.28,.94,.33),"#b9a17c")
	world.box(cellar,Vector3(0,.43,.85),Vector3(.80,.86,.14),"#795136")
	for k in range(4):
		world.box(cellar,Vector3(-.285+float(k)*.19,.43,.94),Vector3(.17,.79,.055),"#b88754")
	for height in [.19,.66]:
		world.box(cellar,Vector3(0,height,.99),Vector3(.79,.07,.07),"#60452f")
	world.ball(cellar,Vector3(.25,.45,1.02),Vector3(.075,.075,.075),"#e6bb6c")
	for k in range(9):
		var angle := float(k)*PI/8.0
		var stone: MeshInstance3D = world.box(cellar,Vector3(cos(angle)*.57,.48+sin(angle)*.52,.83),Vector3(.17,.18,.19),"#c9ac85")
		stone.rotation.z=angle-PI*.5
	lantern(world,cellar,Vector3(.80,.77,.71))
	for k in range(3):
		world.ball(cellar,Vector3(0,.05,1.14+float(k)*.28),Vector3(.85,.13,.28),"#c9b797")
	world.batch_static(cellar,cellar.get_children())

static func build_cottage(world: Node3D) -> void:
	var house: Node3D = world.group(world,Vector3(2.3,0,2.2))
	house.name="HumanCottage"
	for i in range(world.farm.house_level):
		var x: float=0.0 if i==0 else -1.60-float(i)*1.32
		var width: float=3.10 if i==0 else 1.32
		var height: float=2.04 if i==0 else 1.66
		var depth: float=3.18 if i==0 else 2.66
		world.obstacle_box(Vector2(2.3+x,2.2),Vector2(width*.5,depth*.5))
		world.box(house,Vector3(x,height*.5,0),Vector3(width,height,depth),"wall_plaster")
		for side in [-1,1]:
			var k:=float(side)
			var roof: MeshInstance3D = world.box(house,Vector3(x,height+.37,k*depth*.25),Vector3(width+.24,.14,depth*.64),"#a45d40" if side==1 else "#854830")
			roof.rotation_degrees.x=k*27
			world.add_snow_cap(roof)
			world.box(house,Vector3(x+k*(width*.5-.05),height*.5,depth*.5),Vector3(.1,height,.12),"#795136")
		world.box(house,Vector3(x,height-.07,depth*.5),Vector3(width,.15,.13),"#795136")
		for dx in ([-.96,.96] if i==0 else [0.0]):
			var at:=Vector3(x+dx,1.02,depth*.5)
			world.box(house,at,Vector3(.71,.81,.14),"#795136")
			world.box(house,at+Vector3(0,0,.08),Vector3(.58,.68,.04),"#ffd58c")
			world.box(house,at+Vector3(0,0,.12),Vector3(.05,.70,.04),"#795136")
			world.box(house,at+Vector3(0,0,.12),Vector3(.60,.05,.04),"#795136")
	world.box(house,Vector3(0,.92,1.62),Vector3(.96,1.84,.12),"#69492e")
	world.box(house,Vector3(0,.87,1.70),Vector3(.79,1.74,.07),"#557d4b")
	world.ball(house,Vector3(.28,.91,1.77),Vector3(.09,.09,.09),"#ebc16b")
	world.box(house,Vector3(.9,2.52,-.54),Vector3(.42,1.32,.42),"#997660")
	world.box(house,Vector3(.9,3.18,-.54),Vector3(.53,.13,.53),"#795136")
	world.batch_static(house,house.get_children())

static func build_house(world: Node3D) -> void:
	if world.farm.profile==world.farm.HUMAN:
		build_cottage(world)
		return
	var home: Node3D = world.group(world,Vector3(2.3,0,2.2))
	home.name="HalflingBurrow"
	world.obstacle_ellipse(Vector2(2.3,2.2),Vector2(1.86,1.61))
	world.obstacle_ellipse(Vector2(2.3,3.55),Vector2(1.40,.43))
	world.ball(home,Vector3(0,.62,0),Vector3(3.9,2.5,3.4),"#719648")
	world.ball(home,Vector3(0,.80,-.08),Vector3(3.7,2.25,3.35),"#a3c16b")
	# The front wall and round timber door face the camera.
	world.ball(home,Vector3(0,.75,1.16),Vector3(3.0,1.65,.86),"#b38758")
	world.ball(home,Vector3(0,.75,1.43),Vector3(2.81,1.49,.48),"wall_plaster")
	var door: MeshInstance3D = world.cylinder(home,Vector3(0,.58,1.70),Vector3(1.05,.14,1.05),"#69492e")
	door.rotation_degrees.x=90
	var green: MeshInstance3D = world.cylinder(home,Vector3(0,.58,1.79),Vector3(.88,.09,.88),"#557d4b")
	green.rotation_degrees.x=90
	for i in range(-2,3):
		var x := i*.15
		var h := sqrt(.40*.40-x*x)
		world.rod(home,Vector3(x,.58-h,1.85),Vector3(x,.58+h,1.85),.012,"#41623e")
	if world.farm.profile==world.farm.HILLS:
		world.ball(home,Vector3(.21,.62,1.895),Vector3(.09,.09,.11),"#ebad45")
	else:
		world.ball(home,Vector3(.23,.58,1.89),Vector3(.11,.11,.08),"#ebc16b")
	for side in [-1,1]:
		var x := float(side)*.92
		var rim: MeshInstance3D = world.cylinder(home,Vector3(x,.85,1.62),Vector3(.59,.13,.59),"#795136")
		rim.rotation_degrees.x=90
		var window: MeshInstance3D = world.cylinder(home,Vector3(x,.85,1.70),Vector3(.46,.08,.46),"#ffd58c")
		window.rotation_degrees.x=90
		world.box(home,Vector3(x,.85,1.76),Vector3(.43,.035,.035),"#98663f")
		world.box(home,Vector3(x,.85,1.76),Vector3(.035,.43,.035),"#98663f")
		world.box(home,Vector3(x,.48,1.65),Vector3(.65,.19,.30),"#a27447")
		for i in range(4):
			world.ball(home,Vector3(x-.22+i*.14,.63,1.67),Vector3(.18,.16,.17),"#739b4f")
			world.ball(home,Vector3(x-.22+i*.14,.72,1.67),Vector3(.10,.09,.10),"#e79aa4" if i%2==0 else "#f2cd72")
	world.box(home,Vector3(.83,1.71,-.25),Vector3(.36,.90,.38),"#a79680")
	for i in range(3):
		world.box(home,Vector3(.83,1.4+i*.23,-.25),Vector3(.38,.025,.40),"#837563")
	world.box(home,Vector3(.83,2.18,-.25),Vector3(.49,.15,.49),"#d0bea5")
	for i in range(3):
		world.ball(home,Vector3(0,.055,1.98+i*.29),Vector3(.95+i*.08,.16,.28),"#c9b797")
	for i in range(6):
		var x := -1.35+i*.21
		var log: MeshInstance3D = world.cylinder(home,Vector3(x,.12,.95),Vector3(.17,.55,.17),"#986944")
		log.rotation_degrees.x=90
	decorate_burrow(world,home)
	if world.farm.profile==world.farm.HILLS:
		var garden:=preload("res://Art/HillsGarden.gd").new()
		garden.burrow(home)
		var vines: Node3D = world.group(home)
		vines.name="SpringVines"
		vines.visible=world.SeasonSystem.season(world.farm.day)<2
		world.seasonal_flowers.append(vines)
		garden.blossoms(vines)
	# The same round front door stays in place. New rooms extend west and back
	# beneath a continuous grassy hillside instead of adding floors.
	for k in range(1,int(world.farm.house_level)):
		var x := -1.55-float(k)*1.32
		var wing: Node3D = world.group(home,Vector3(x,0,-.18))
		wing.name="BurrowWing%d" % k
		world.obstacle_ellipse(Vector2(2.3+x,2.02),Vector2(1.25,1.58))
		world.ball(wing,Vector3(.38,.63,-.17),Vector3(3.0,2.35,3.55),"#719648")
		world.ball(wing,Vector3(.38,.83,-.25),Vector3(2.94,2.11,3.45),"#a3c16b")
		world.ball(wing,Vector3(.24,.74,1.17),Vector3(1.89,1.46,.65),"#b38758")
		world.ball(wing,Vector3(.24,.74,1.40),Vector3(1.73,1.31,.32),"wall_plaster")
		var rim: MeshInstance3D = world.cylinder(wing,Vector3(.24,.79,1.57),Vector3(.75,.13,.75),"#795136")
		rim.rotation_degrees.x=90
		var pane: MeshInstance3D = world.cylinder(wing,Vector3(.24,.79,1.65),Vector3(.60,.07,.60),"#ffd58c")
		pane.rotation_degrees.x=90
		world.box(wing,Vector3(.24,.79,1.70),Vector3(.56,.035,.035),"#98663f")
		world.box(wing,Vector3(.24,.79,1.70),Vector3(.035,.56,.035),"#98663f")
		world.box(wing,Vector3(.24,.36,1.57),Vector3(.83,.20,.31),"#a27447")
		for j in range(5):
			world.ball(wing,Vector3(-.09+j*.16,.58,1.58),Vector3(.16,.18,.15),"#7eaa55")
			world.ball(wing,Vector3(-.09+j*.16,.67,1.58),Vector3(.12,.10,.10),"#e79aa4" if j%2==0 else "#f2cd72")
		for j in range(4):
			world.ball(wing,Vector3(-.38+j*.43,.045,2.04),Vector3(.38,.07,.27),"#c9b797")
		lantern(world,wing,Vector3(.86,.95,1.40),world.farm.profile==world.farm.HILLS)
		world.flower_patch(wing,Vector3(-.43,.03,1.75),3,610+k)
		if k>=2:
			world.box(wing,Vector3(.75,1.70,-.35),Vector3(.32,.85,.35),"#a79680")
			world.box(wing,Vector3(.75,2.15,-.35),Vector3(.44,.12,.43),"#d0bea5")
		if k==3:
			for j in range(5):
				world.box(wing,Vector3(-.7+j*.32,.24,2.48),Vector3(.07,.46,.07),"#997348")
			world.box(wing,Vector3(-.06,.22,2.48),Vector3(1.42,.09,.08),"#b58a54")
			world.box(wing,Vector3(-.06,.42,2.48),Vector3(1.42,.09,.08),"#b58a54")
			world.obstacle_box(Vector2(2.3+x-.06,2.02+2.48),Vector2(.71,.05))

		if world.farm.profile==world.farm.HILLS:
			# Group identical materials across extensions. Keep seasonal clusters independent.
			for part in wing.get_children():
				if part is MeshInstance3D: part.reparent(home,true)
	if world.farm.profile==world.farm.HILLS: world.batch_static(home,home.get_children())

static func management_ledger(world: Node3D, parent: Node3D,at: Vector3,pig: bool,animal_icon: String="") -> Node3D:
	var stand: Node3D = world.group(parent,at)
	stand.name="PigLedger" if pig else "CoopLedger"
	var wood := "#936c43" if pig else "#ad8051"
	var dark := "#715035"
	world.box(stand,Vector3(0,.045,0),Vector3(.52,.09,.43),dark)
	for x in [-.17,.17]:
		world.box(stand,Vector3(x,.34,0),Vector3(.095,.60,.115),wood)
		world.box(stand,Vector3(x,.12,.02),Vector3(.16,.10,.31),dark)
	world.box(stand,Vector3(0,.27,0),Vector3(.38,.09,.10),dark)
	var desk: Node3D = world.group(stand,Vector3(0,.67,0))
	desk.rotation_degrees.x=18
	world.box(desk,Vector3.ZERO,Vector3(.64,.095,.47),wood)
	world.box(desk,Vector3(0,.057,.218),Vector3(.65,.045,.045),dark)
	var book: Node3D = world.group(desk,Vector3(0,.065,-.015))
	book.name="OpenBook"
	world.box(book,Vector3(0,.007,0),Vector3(.49,.042,.32),"#654c37" if pig else "#526c48")
	for side in [-1,1]:
		var k := float(side)
		var page: Node3D = world.group(book,Vector3(k*.117,.045,0))
		page.rotation_degrees.z=-k*7
		world.box(page,Vector3.ZERO,Vector3(.229,.035,.287),"#f2dfb6")
		world.box(page,Vector3(0,.021,0),Vector3(.224,.007,.277),"#fff0ce")
		for line in range(5):
			var length := .150 if line<4 else .095
			world.box(page,Vector3(-.018,.027,-.085+float(line)*.040),Vector3(length,.003,.008),"#a99372")
		for line in range(3):
			world.box(page,Vector3(.116,-.005,-.075+float(line)*.07),Vector3(.004,.012,.06),"#c9b18a")
	world.box(book,Vector3(0,.045,0),Vector3(.018,.026,.29),"#cfb58c")
	world.box(book,Vector3(.017,.041,.148),Vector3(.024,.012,.10),"#ad5849")
	# Small inkwell and quill beside the ledger.
	world.cylinder(desk,Vector3(.265,.088,-.13),Vector3(.072,.065,.072),"#48564c")
	world.rod(desk,Vector3(.265,.10,-.13),Vector3(.295,.26,-.17),.009,"#ac8c63")
	var feather: MeshInstance3D = world.ball(desk,Vector3(.295,.242,-.17),Vector3(.050,.13,.025),"#e5d4ad")
	feather.rotation_degrees.z=-12
	# Wooden plaque with the actual animal icon; no "Coop" lettering.
	world.box(stand,Vector3(0,.42,.09),Vector3(.39,.30,.055),dark)
	world.box(stand,Vector3(0,.42,.125),Vector3(.32,.23,.018),"#d8b98a")
	var emblem := Sprite3D.new()
	emblem.name="AnimalEmblem"
	emblem.texture=world.farm.icon_textures.get(animal_icon if not animal_icon.is_empty() else ("pig" if pig else "hen"))
	emblem.pixel_size=.0035
	emblem.position=Vector3(0,.42,.139)
	emblem.shaded=false
	stand.add_child(emblem)
	world.batch_static(stand,stand.get_children())
	return stand

static func cozy_roof_tiles(world: Node3D, roof: MeshInstance3D) -> void:
	for k in range(4):
		var z := -.375+float(k)*.25
		world.box(roof,Vector3(0,.60,z),Vector3(.98,.24,.055),"#d4895f")
	for side in [-1,1]:
		world.box(roof,Vector3(float(side)*.47,.56,0),Vector3(.06,.32,1.02),"#8c4c35")
	world.batch_static(roof,roof.get_children())
	world.add_snow_cap(roof,.88)

static func rebuild_coop(world: Node3D) -> void:
	world.egg_visual_state.clear()
	world.poultry_trough_state.clear()
	world.care_scene.last_phase=-1
	world.replace_group(world.coop_root)
	world.remove_poultry_obstacles(world.coop_obstacles)
	world.remove_poultry_obstacles(world.coop_fence_obstacles)
	build_coop(world)
	rebuild_nests(world)

static func build_coop(world: Node3D) -> void:
	world.chicken_nav_dirty=true
	world.coop_root=world.group(world,Vector3(8.1,0,7.55))
	var coop: Node3D = world.group(world.coop_root,Vector3(0,0,.49))
	coop.scale.z=.64
	if not world.farm.coop_built: return
	world.poultry_obstacle(Vector2(8.1,8.04),Vector2(.65,.352),world.coop_obstacles)
	world.poultry_obstacle(Vector2(8.1,8.65),Vector2(.24,.28),world.coop_obstacles)
	for x in [-.46,.46]:
		for z in [-.32,.32]:
			world.box(coop,Vector3(x,.22,z),Vector3(.11,.44,.11),"#765036")
	world.box(coop,Vector3(0,.77,0),Vector3(1.25,.86,1.05),"#c79a65")
	for i in range(5):
		world.box(coop,Vector3(0,.42+i*.16,.54),Vector3(1.24,.025,.035),"#9b7048")
	for side in [-1,1]:
		var roof: MeshInstance3D = world.box(coop,Vector3(float(side)*.35,1.37,0),Vector3(.91,.13,1.29),"#a45d40" if side<0 else "#854830")
		roof.rotation_degrees.z=-float(side)*29
		cozy_roof_tiles(world,roof)
	world.box(coop,Vector3(0,1.59,0),Vector3(.12,.12,1.32),"#78432e")
	world.ball(coop,Vector3(0,.65,.55),Vector3(.48,.60,.05),"#503b2a")
	var ramp: MeshInstance3D = world.box(coop,Vector3(0,.22,.96),Vector3(.47,.08,.89),"#bd965f")
	ramp.rotation_degrees.x=26
	for i in range(4):
		world.box(coop,Vector3(0,.08+i*.09,1.33-i*.18),Vector3(.46,.045,.045),"#8b643d")
	# Additional wooden bays extend east without blocking the original entrance.
	for i in range(1,int(world.farm.coop_level)):
		var x := float(i)*1.12
		world.box(coop,Vector3(x,.66,0),Vector3(1.15,1.12,1.05),"#c79a65")
		for j in range(5):
			world.box(coop,Vector3(x,.22+j*.19,.54),Vector3(1.12,.025,.035),"#9b7048")
		for side in [-1,1]:
			var roof: MeshInstance3D = world.box(coop,Vector3(x+float(side)*.30,1.37,0),Vector3(.78,.13,1.29),"#a45d40" if side<0 else "#854830")
			roof.rotation_degrees.z=-float(side)*29
			cozy_roof_tiles(world,roof)
		world.box(coop,Vector3(x,1.59,0),Vector3(.12,.12,1.32),"#78432e")
		world.box(coop,Vector3(x,.81,.56),Vector3(.36,.34,.06),"#795136")
		world.box(coop,Vector3(x,.81,.60),Vector3(.27,.25,.04),"#dfbc77")
		world.poultry_obstacle(Vector2(8.1+x,8.04),Vector2(.58,.352),world.coop_obstacles)
	world.batch_static(coop,coop.get_children())
	coop=world.coop_root
	# Enlarged open-front yard; a clear walking route remains between stations.
	var right := 2.4+float(int(world.farm.coop_level)-1)*1.12
	var depth: float = 3.9+float(int(world.farm.coop_level)-1)*1.55
	var left := -1.95
	var width := right-left
	for i in range(ceili(width/.65)+1):
		var x := left+width*float(i)/float(ceili(width/.65))
		world.box(coop,Vector3(x,.27,-.10),Vector3(.09,.54,.09),"#997348")
	for y in [.23,.42]:
		world.box(coop,Vector3((right+left)*.5,y,-.10),Vector3(width,.085,.08),"#b58a54")
	for side in [-1,1]:
		var x := left if side<0 else right
		for i in range(ceili(depth/.7)+1):
			if world.farm.profile==world.farm.HILLS and side<0 and absf(float(i)*depth/float(ceili(depth/.7))-2.63)<.45: continue
			world.box(coop,Vector3(x,.22,float(i)*depth/float(ceili(depth/.7))),Vector3(.09,.44,.09),"#997348")
		if world.farm.profile==world.farm.HILLS and side<0:
			for span in [Vector2(-.10,2.18),Vector2(3.08,depth)]:
				world.box(coop,Vector3(x,.22,(span.x+span.y)*.5),Vector3(.08,.08,span.y-span.x),"#b58a54")
			continue
		world.box(coop,Vector3(x,.22,(depth-.10)*.5),Vector3(.08,.08,depth+.10),"#b58a54")
	# Solid player fence segments. The gate is clear on every level.
	world.poultry_obstacle(Vector2(8.1+(left+right)*.5,7.45),Vector2(width*.5,.065),world.coop_fence_obstacles)
	for x in [left,right]:
		world.poultry_obstacle(Vector2(8.1+x,7.55+(depth-.10)*.5),Vector2(.065,(depth+.10)*.5),world.coop_fence_obstacles)
	# Front rails with a broad entrance; leave the feeder and water inside.
	for side in [-1,1]:
		var outer := left if side<0 else right
		var inner := -.75 if side<0 else .75
		var length := absf(outer-inner)
		world.poultry_obstacle(Vector2(8.1+(outer+inner)*.5,7.55+depth),Vector2(length*.5,.065),world.coop_fence_obstacles)
		for y in [.21,.40]:
			world.box(coop,Vector3((outer+inner)*.5,y,depth),Vector3(length,.08,.08),"#b58a54")
		for x in [outer,inner]:
			world.box(coop,Vector3(x,.27,depth),Vector3(.10,.54,.10),"#997348")
	var ledger_at: Vector2=world.farm.coop_ledger_position()
	management_ledger(world,coop,Vector3(ledger_at.x-8.1,0,ledger_at.y-7.55),false)
	world.poultry_obstacle(ledger_at,Vector2(.27,.23),world.coop_fence_obstacles)
	world.batch_static(coop,coop.get_children())

static func rebuild_nests(world: Node3D) -> void:
	world.egg_visual_state.clear()
	world.replace_group(world.nest_root)
	world.nest_root=world.group(world)
	world.eggs_display.clear()
	for i in range(int(world.farm.incubation_capacity())):
		var at := Vector3(8.1,0,8.85) if i==0 else Vector3(10.55+float((i-1)%2)*.7,0,8.85+floorf(float(i-1)/2.0)*.66)
		var nest: Node3D = world.group(world.nest_root,at)
		world.ball(nest,Vector3(0,.07,0),Vector3(.67,.14,.56),"#d3ae6b")
		world.ball(nest,Vector3(0,.13,0),Vector3(.51,.10,.41),"#9c793f")
		for j in range(6):
			var a := j*TAU/6
			world.eggs_display.append(world.ball(nest,Vector3(cos(a)*.15,.22,sin(a)*.13),Vector3(.13,.19,.13),"#fff0d6"))

	world.previous_egg_count=world.eggs_display.size()

static func rebuild_feeder(world: Node3D) -> void:
	world.poultry_trough_state.clear()
	world.chicken_nav_dirty=true
	world.replace_group(world.feeder_root)
	world.remove_poultry_obstacles(world.feeder_obstacles)
	world.feeder_root=world.group(world,Vector3(7,0,9.25))
	var feeder: Node3D = world.feeder_root
	feeder.visible=bool(world.farm.coop_built)
	world.cylinder(feeder,Vector3(0,.08,0),Vector3(.52,.16,.52),"#ad7446")
	world.cylinder(feeder,Vector3(0,.17,0),Vector3(.42,.035,.42),"#72502f")
	world.grain_display=world.group(feeder,Vector3(0,.20,0))
	for i in range(7):
		var a := i*2.4
		world.ball(world.grain_display,Vector3(cos(a)*.13,.01,sin(a)*.13),Vector3(.065,.04,.055),"#eed08a")
	world.reserve_grain=null
	if int(world.farm.feeder_level)>1:
		var height := .68 if int(world.farm.feeder_level)==2 else 1.02
		var width: float = .48 if int(world.farm.feeder_level)==2 else .65
		var hopper: Node3D = world.group(feeder,Vector3(0,0,-.43))
		world.box(hopper,Vector3(0,height*.5,0),Vector3(width,height,.38),"#b88d5a")
		for side in [-1,1]:
			world.box(hopper,Vector3(float(side)*width*.47,height*.5,0),Vector3(.05,height+.04,.42),"#805637")
		world.box(hopper,Vector3(0,height+.035,0),Vector3(width+.12,.10,.50),"#8c5938")
		world.box(hopper,Vector3(0,height*.53,.205),Vector3(width*.58,height*.62,.026),"#624d37")
		world.reserve_grain=world.box(hopper,Vector3(0,height*.22,.224),Vector3(width*.51,height*.56,.027),"#e4be71")
		# Raised hopper body is solid; bowl and front access stay walkable.
		world.poultry_obstacle(Vector2(7,8.82),Vector2(width*.5,.21),world.feeder_obstacles)

static func rebuild_pig_pen(world: Node3D) -> void:
	world.pig_trough_state.clear()
	world.care_scene.last_phase=-1
	if is_instance_valid(world.pig_pen_root):
		world.pig_pen_root.hide()
		world.pig_pen_root.queue_free()
	for obstacle in world.pig_pen_obstacles:
		world.nearby_origin=Vector2.INF
		world.obstacles.erase(obstacle)
	world.pig_pen_obstacles.clear()
	world.clear_pig_feed_visit()
	build_pig_pen(world)
	for model in world.pigs:
		model.until=0.0

static func build_pig_pen(world: Node3D) -> void:
	world.pig_nav_dirty=true
	world.pig_wall_blocks.clear()
	var start_obstacles: int = world.obstacles.size()
	var level: int=world.farm.pig_pen_level
	world.pig_pen_depth=world.PIG_PEN_HALF_DEPTH+1.6*float(level-1) if world.farm.pen_built else 2.0
	world.pig_pen_width=(world.PIG_PEN_HALF_WIDTH+.45 if level>1 else world.PIG_PEN_HALF_WIDTH) if world.farm.pen_built else 1.75
	world.pig_pen_center=world.PIG_PEN_ORIGIN+Vector3(0,0,1.6*float(level-1))
	world.pig_feed_at=world.PIG_FEED_AT if world.farm.pen_built else world.PIG_PEN_ORIGIN+Vector3(-1.12,0,.15)
	world.pig_water_at=world.PIG_WATER_AT if world.farm.pen_built else world.PIG_PEN_ORIGIN+Vector3(1.12,0,.15)
	var pen: Node3D = world.group(world,world.pig_pen_center)
	world.pig_pen_root=pen
	pen.name="PermanentPigPen" if world.farm.pen_built else ("StarterPigPen" if world.farm.profile==world.farm.HILLS else "TemporaryAniaPen")
	var width: float = world.pig_pen_width
	var depth: float = world.pig_pen_depth
	if world.farm.pen_built:
		world.box(pen,Vector3(0,.013,0),Vector3(width*2,.04,depth*2),"#b9a17c")
	else:
		world.ball(pen,Vector3(0,.013,0),Vector3(2.6,.035,3.0),"#a99b6d")
	# Fences surround the expanded yard, leaving a generous central entrance.
	var side_segments := ceili(depth*2/.65)
	var back_segments := ceili(width*2/.65)
	var gate := .95 if world.farm.pen_built else .70
	for side in [-1,1]:
		var x := float(side)*width
		for i in range(side_segments+1):
			var post: MeshInstance3D = world.box(pen,Vector3(x,.30,-depth+2*depth*float(i)/float(side_segments)),Vector3(.12,.60 if world.farm.pen_built else .49+.07*float(i%3),.12),"#815b3b" if world.farm.pen_built else "#896b47")
			if not world.farm.pen_built: post.rotation.z=.06*sin(float(i+side))
		for y in [.19,.43] if world.farm.pen_built else [.17,.34]:
			world.box(pen,Vector3(x,y,0),Vector3(.095,.12 if world.farm.pen_built else .075,depth*2),"#b48a58" if world.farm.pen_built else "#a58b5e")
		world.obstacle_box(Vector2(world.pig_pen_center.x+x,world.pig_pen_center.z),Vector2(.065,depth))
		var front_length := width-gate
		var front_center := float(side)*(width+gate)*.5
		for y in [.19,.43]:
			world.box(pen,Vector3(front_center,y,depth),Vector3(front_length,.12,.095),"#b48a58")
		var n := ceili(front_length/.65)
		for j in range(n+1):
			var post_x := float(side)*(gate+front_length*float(j)/float(n))
			world.box(pen,Vector3(post_x,.30,depth),Vector3(.12,.60,.12),"#815b3b")
		world.obstacle_box(Vector2(world.pig_pen_center.x+front_center,world.pig_pen_center.z+depth),Vector2(front_length*.5,.065))
	for i in range(back_segments+1):
		world.box(pen,Vector3(-width+2*width*float(i)/float(back_segments),.30,-depth),Vector3(.12,.60,.12),"#815b3b")
	for y in [.19,.43]:
		world.box(pen,Vector3(0,y,-depth),Vector3(width*2,.12,.095),"#b48a58")
	world.obstacle_box(Vector2(world.pig_pen_center.x,world.pig_pen_center.z-depth),Vector2(width,.065))
	# Additional open shelters extend down the western edge as the yard expands.
	if world.farm.pen_built:
		build_pig_shelter(world,pen,Vector3(0,0,-depth+1.10),4.8,2.0)
	else:
		build_temporary_shelter(world,pen,Vector3(0,0,-depth+.65))
	for i in range(level-1):
		build_pig_shelter(world,pen,Vector3(-2.0,0,14.1+float(i)*3.2-world.pig_pen_center.z),2.8,3.0)
	# Rebuild the access route with the pen so it never ends behind a moved fence.
	var access: Node3D = world.group(pen,-world.pig_pen_center)
	access.name="PigAccessPath"
	var gate_z: float = world.pig_pen_center.z+depth
	var approach_z := gate_z+1.1
	var access_points := PackedVector2Array([Vector2(.15,14.4)])
	if level>1:
		access_points.append(Vector2(.16,approach_z-1.0))
	access_points.append(Vector2(-.45,approach_z))
	access_points.append(Vector2(-2.2,approach_z+.04))
	access_points.append(Vector2(-3.8,approach_z))
	access_points.append(Vector2(-3.8,gate_z))
	world.build_dirt_path(access,access_points,1.18,.026,215,Color("#daaa6b"),Color("#a6bb58"))
	world.build_dirt_path(pen,PackedVector2Array([Vector2(0,depth+.03),Vector2(0,depth-.5),Vector2(.08,depth-1.25)]),1.10,.042,216,Color("#daaa6b"),Color("#cbb088"))
	var ledger_at: Vector2=world.farm.pig_pen_position()
	management_ledger(world,pen,Vector3(ledger_at.x-world.pig_pen_center.x,0,ledger_at.y-world.pig_pen_center.z),true)
	world.obstacle_box(ledger_at,Vector2(.27,.23))
	# Feed and drinking troughs, distinct from the chicken stations.
	var feeder: Node3D = world.group(pen,world.pig_feed_at-world.pig_pen_center)
	var water: Node3D = world.group(pen,world.pig_water_at-world.pig_pen_center)
	for at in [world.pig_feed_at,world.pig_water_at]:
		world.obstacle_box(Vector2(at.x,at.z),Vector2(.365,.23))
		world.pig_wall_blocks.append(Rect2(Vector2(at.x-.365,at.z-.23),Vector2(.73,.46)))
	for trough in [feeder,water]:
		world.box(trough,Vector3(0,.11,0),Vector3(.73,.22,.46),"#94683e")
		world.box(trough,Vector3(0,.227,0),Vector3(.62,.018,.35),"#62472f")
	world.pig_feed_mesh=world.box(feeder,Vector3(0,.246,0),Vector3(.58,.025,.31),"#d9b16b")
	world.pig_water_mesh=world.box(water,Vector3(0,.246,0),Vector3(.58,.025,.31),"#75b7c8")
	world.pig_hopper_fill=null
	if int(world.farm.pig_feeder_level)>1:
		var tall := .85 if int(world.farm.pig_feeder_level)==2 else 1.30
		var hopper: Node3D = world.group(feeder,Vector3(0,0,-.55))
		world.obstacle_box(Vector2(world.PIG_FEED_AT.x,world.PIG_FEED_AT.z-.55),Vector2(.44,.31))
		world.pig_wall_blocks.append(Rect2(Vector2(world.PIG_FEED_AT.x-.44,world.PIG_FEED_AT.z-.86),Vector2(.88,.62)))
		world.box(hopper,Vector3(0,tall*.5,0),Vector3(.88,tall,.62),"#b48a58")
		world.box(hopper,Vector3(0,tall+.04,0),Vector3(.98,.12,.72),"#775539")
		world.box(hopper,Vector3(0,tall*.52,.32),Vector3(.37,tall*.75,.04),"#5d482e")
		world.pig_hopper_fill=world.box(hopper,Vector3(0,tall*.15,.35),Vector3(.29,tall*.60,.035),"#e0be76")
	world.pig_mud_at=world.PIG_MUD_AT+Vector3(0,0,1.5*float(level-1))
	if world.farm.pen_built:
		world.lodgings.mud=world.group(pen,world.pig_mud_at-world.pig_pen_center)
		world.lodgings.ice=world.ball(pen,world.pig_mud_at-world.pig_pen_center+Vector3(0,.045,0),Vector3(1.85+.22*level,.06,1.42+.2*level),"#c1d6dc")
		world.lodgings.ice.hide()
		world.ball(world.lodgings.mud,Vector3(0,.034,0),Vector3(1.85+.22*level,.045,1.42+.2*level),"#74513c")
		world.ball(world.lodgings.mud,Vector3(.12,.060,.08),Vector3(1.10,.021,.85),"#906b4d")
	# Low oak-root foraging patch (kept inside the pen).
	world.pig_search_at=world.pig_pen_center+Vector3(1.8,0,-.55)
	var forage: Node3D = world.group(pen,world.pig_search_at-world.pig_pen_center)
	forage.visible=bool(world.farm.pen_built)
	if world.farm.pen_built: world.pig_wall_blocks.append(Rect2(Vector2(world.pig_search_at.x-.13,world.pig_search_at.z-.48),Vector2(.26,.26)))
	world.ball(forage,Vector3(0,.02,0),Vector3(1.18,.04,.95),"#89724f")
	world.cylinder(forage,Vector3(0,.21,-.35),Vector3(.26,.42,.26),"#906748")
	for j in range(4):
		var angle := float(j)*TAU/4
		world.rod(forage,Vector3(0,.10,-.35),Vector3(sin(angle)*.43,.04,cos(angle)*.43-.35),.055,"#795437")
	# Collectible displays, not waste management.
	var goods: Node3D = world.group(pen,Vector3(.0,0,depth-.85))
	world.pig_product_display=world.group(goods,Vector3(-.68,0,0))
	world.ball(world.pig_product_display,Vector3(0,.10,0),Vector3(.34,.20,.27),"#906341")
	world.ball(world.pig_product_display,Vector3(.05,.20,0),Vector3(.24,.17,.19),"#b18c59")
	world.pig_truffle_display=world.group(goods,Vector3(.68,0,0))
	for j in range(3):
		world.ball(world.pig_truffle_display,Vector3(-.13+.13*j,.09,0),Vector3(.14,.14,.12),"#665044")
	for i in range(start_obstacles,world.obstacles.size()):
		world.pig_pen_obstacles.append(world.obstacles[i])

static func build_temporary_shelter(world: Node3D, pen: Node3D,at: Vector3) -> void:
	# A low improvised lean-to, four rough posts, salvaged planks and straw.
	var shelter: Node3D = world.group(pen,at)
	shelter.name="StarterLeanTo" if world.farm.profile==world.farm.HILLS else "AniaLeanTo"
	var width := 1.52
	var depth := 1.05
	for x in [-.67,.67]:
		for z in [-.43,.43]:
			world.box(shelter,Vector3(x,.43,z),Vector3(.10,.86,.10),"#785839")
	for k in range(3):
		world.box(shelter,Vector3(0,.18+float(k)*.19,-.46),Vector3(width,.16,.09),"#a48153" if k%2==0 else "#bd9b68")
		for side in [-1,1]:
			world.box(shelter,Vector3(float(side)*.70,.17+float(k)*.19,-.20),Vector3(.075,.16,.55),"#a48153")
	if world.farm.profile==world.farm.HILLS:
		build_turf_roof(world,shelter,width,depth,0.0)
		for side in [-1,1]:
			world.box(shelter,Vector3(.67*side,.92,0),Vector3(.12,.27,1.14),"#785839")
	else:
		for k in range(5):
			var plank: MeshInstance3D = world.box(shelter,Vector3(-.69+float(k)*.345,.90,0),Vector3(.32,.08,1.32),"#a88857" if k%2==0 else "#c1a06d")
			plank.rotation_degrees.x=-14
			world.add_snow_cap(plank)
	for k in range(8):
		var straw: MeshInstance3D = world.box(shelter,Vector3(-.51+float(k)*.14,.045,.02),Vector3(.14,.035,.80),"#d9b675")
		straw.rotation.y=sin(float(k))*.24
	var center := Vector2(world.pig_pen_center.x+at.x,world.pig_pen_center.z+at.z)
	world.pig_wall_blocks.append(Rect2(center+Vector2(-width*.5,-depth*.5),Vector2(width,.10)))
	for side in [-1,1]:
		world.pig_wall_blocks.append(Rect2(center+Vector2(float(side)*.70-.05,-depth*.5),Vector2(.10,.70)))
	world.obstacle_box(center,Vector2(width*.5,depth*.5))

static func build_turf_roof(world: Node3D, shelter: Node3D,width: float,depth: float,rise: float) -> void:
	var canopy: Node3D = world.group(shelter,Vector3(0,rise,0))
	canopy.scale=Vector3((width+.22)/1.74,1,(depth+.38)/1.43)
	world.HillsGarden.new().shelter(canopy)
	var turf: MultiMeshInstance3D=canopy.get_node("TurfCanopy")
	var snow:=MultiMeshInstance3D.new()
	snow.name="WinterTurf"
	snow.multimesh=turf.multimesh
	snow.material_override=world.material("#f3f7f7")
	snow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.position.y=.055
	snow.visible=world.SeasonSystem.season(world.farm.day)==3
	canopy.add_child(snow)
	world.snow_caps.append(snow)

static func build_pig_shelter(world: Node3D, pen: Node3D,at: Vector3,width: float,depth: float) -> void:
	var shelter: Node3D = world.group(pen,at)
	world.box(shelter,Vector3(0,.06,0),Vector3(width,.12,depth),"#c9ac68")
	world.box(shelter,Vector3(0,.89,-depth*.47),Vector3(width,1.78,.12),"#af8050")
	for side in [-1,1]:
		world.box(shelter,Vector3(float(side)*(width*.5-.06),.89,0),Vector3(.12,1.78,depth),"#af8050")
		world.box(shelter,Vector3(float(side)*(width*.5-.06),.89,depth*.44),Vector3(.15,1.78,.15),"#785135")
	if world.farm.profile==world.farm.HILLS:
		build_turf_roof(world,shelter,width,depth,.77)
	else:
		var roof: MeshInstance3D = world.box(shelter,Vector3(0,1.88,0),Vector3(width+.3,.17,depth+.29),"#9c6443")
		roof.rotation_degrees.x=-9
		world.add_snow_cap(roof)
	var count := ceili(width/.27)
	for i in range(count):
		var straw: MeshInstance3D = world.box(shelter,Vector3(-width*.45+float(i)*width*.9/float(count),.13,.06),Vector3(.18,.04,depth*.75),"#dabb76")
		straw.rotation.y=sin(float(i))*.3
	# Animals may enter the open shelter; only the side/back walls block them.
	var center := Vector2(world.pig_pen_center.x+at.x,world.pig_pen_center.z+at.z)
	for side in [-1,1]:
		world.pig_wall_blocks.append(Rect2(center+Vector2(float(side)*(width*.5-.06)-.06,-depth*.5),Vector2(.12,depth)))
	world.pig_wall_blocks.append(Rect2(center+Vector2(-width*.5,-depth*.5),Vector2(width,.12)))
	world.obstacle_box(center,Vector2(width*.5,depth*.5))

static func build_cowshed(world: Node3D) -> void:
	var at: Vector2=world.farm.COW_SITE
	var barn: Node3D = world.group(world,Vector3(at.x,0,at.y))
	barn.name="Cowshed"
	var width: float = 5.8+float(world.farm.cow_level-1)*1.0
	world.box(barn,Vector3(0,.035,0),Vector3(width,.07,6.6),"#b9a778")
	world.box(barn,Vector3(0,.83,-2.15),Vector3(width-.3,1.66,1.9),"#bb9469")
	world.box(barn,Vector3(0,.8,-1.17),Vector3(width-.45,1.55,.14),"#8c6544")
	for x in [-1.6,1.6]:
		world.box(barn,Vector3(x,.75,-1.06),Vector3(.8,1.15,.12),"#533f2e")
	var roof: MeshInstance3D = world.box(barn,Vector3(0,1.93,-2.15),Vector3(width+.1,.30,2.38),"#78935b")
	world.add_snow_cap(roof)
	for k in range(8):
		var x := -width*.5+float(k)*width/7.0
		if absf(x)<.8: continue
		world.rod(barn,Vector3(x,0,3.2),Vector3(x,.75,3.2),.075,"#89613f")
	for side in [-1,1]:
		var x := float(side)*width*.5
		for k in range(5):
			var z := -3.2+float(k)*1.6
			world.rod(barn,Vector3(x,0,z),Vector3(x,.72,z),.075,"#89613f")
		for height in [.25,.60]:
			world.rod(barn,Vector3(x,height,-3.2),Vector3(x,height,3.2),.05,"#a77e51")
			world.rod(barn,Vector3(x,height,3.2),Vector3(float(side)*.8,height,3.2),.05,"#a77e51")
		world.obstacle_box(at+Vector2(x,0),Vector2(.10,3.2))
		world.obstacle_box(at+Vector2(float(side)*(width*.25+.4),3.2),Vector2(width*.25-.4,.10))
	world.obstacle_box(at+Vector2(0,-2.15),Vector2(width*.5,1.05))
	management_ledger(world,world,Vector3(world.farm.COW_LEDGER_AT.x,0,world.farm.COW_LEDGER_AT.y),true,"cow")
	world.box(barn,Vector3(-width*.5+.65,.23,1.9),Vector3(.9,.42,1.0),"#9c7248")
	world.box(barn,Vector3(width*.5-.65,.23,1.9),Vector3(.9,.42,1.0),"#8c8f89")
	if world.farm.profile!=world.farm.LEGACY:
		world.care_scene.herd_troughs(world,barn,4,width)
		world.farm.Products.pile(world,barn,4)
	lantern(world,barn,Vector3(0,1.38,-1.05))
	world.batch_static(barn,barn.get_children())

static func build_sheep_barn(world: Node3D) -> void:
	var at: Vector2=world.farm.SHEEP_SITE
	var barn: Node3D = world.group(world,Vector3(at.x,0,at.y))
	barn.name="SheepBarn"
	var width: float = 6.4+float(world.farm.sheep_level-1)*1.0
	world.box(barn,Vector3(0,.035,0),Vector3(width,.07,6.6),"#b9a778")
	world.box(barn,Vector3(0,.83,-2.15),Vector3(width-.3,1.66,1.9),"#bb9469")
	world.box(barn,Vector3(0,.8,-1.17),Vector3(width-.45,1.55,.14),"#8c6544")
	for x in [-1.6,1.6]:
		world.box(barn,Vector3(x,.75,-1.06),Vector3(.8,1.15,.12),"#533f2e")
	var roof: MeshInstance3D = world.box(barn,Vector3(0,1.93,-2.15),Vector3(width+.1,.30,2.38),"#8b744f")
	world.add_snow_cap(roof)
	for k in range(8):
		var x := -width*.5+float(k)*width/7.0
		if absf(x)<.8: continue
		world.rod(barn,Vector3(x,0,3.2),Vector3(x,.75,3.2),.075,"#89613f")
	for side in [-1,1]:
		var x := float(side)*width*.5
		for k in range(5):
			var z := -3.2+float(k)*1.6
			world.rod(barn,Vector3(x,0,z),Vector3(x,.72,z),.075,"#89613f")
		for height in [.25,.60]:
			world.rod(barn,Vector3(x,height,-3.2),Vector3(x,height,3.2),.05,"#a77e51")
			world.rod(barn,Vector3(x,height,3.2),Vector3(float(side)*.8,height,3.2),.05,"#a77e51")
		world.obstacle_box(at+Vector2(x,0),Vector2(.10,3.2))
		world.obstacle_box(at+Vector2(float(side)*(width*.25+.4),3.2),Vector2(width*.25-.4,.10))
	world.obstacle_box(at+Vector2(0,-2.15),Vector2(width*.5,1.05))
	management_ledger(world,world,Vector3(world.farm.SHEEP_LEDGER_AT.x,0,world.farm.SHEEP_LEDGER_AT.y),true,"sheep")
	world.box(barn,Vector3(-width*.5+.65,.23,1.9),Vector3(.9,.42,1.0),"#9c7248")
	world.box(barn,Vector3(width*.5-.65,.23,1.9),Vector3(.9,.42,1.0),"#8c8f89")
	if world.farm.profile!=world.farm.LEGACY:
		world.care_scene.herd_troughs(world,barn,5,width)
		world.farm.Products.pile(world,barn,5)
	lantern(world,barn,Vector3(0,1.38,-1.05))
	world.batch_static(barn,barn.get_children())

static func build_carpenter(world: Node3D) -> void:
	var at: Vector2=world.farm.CARPENTER_POSITION
	var stall: Node3D = world.group(world,Vector3(at.x,0,at.y))
	stall.name="HalflingCarpenter"
	# Halfling proportions and bare feet match the farmer, not the dwarf builders.
	var npc: Node3D = world.group(stall)
	world.ball(npc,Vector3(0,.52,0),Vector3(.51,.52,.36),"#d8bd95")
	world.ball(npc,Vector3(0,.49,.11),Vector3(.39,.42,.23),"#996d48")
	world.box(npc,Vector3(0,.64,.19),Vector3(.29,.11,.08),"#b58a54")
	world.halfling.head(npc,Vector3(0,.978,0))
	for side in [-1,1]:
		var k:=float(side)
		world.ball(npc,Vector3(k*.13,.20,0),Vector3(.18,.32,.20),"#795136")
		world.halfling.bare_foot(npc,Vector3(k*.15,.065,.09),k)
		world.rod(npc,Vector3(k*.24,.65,.0),Vector3(k*.31,.40,.12),.065,"#d8bd95")
		world.ball(npc,Vector3(k*.31,.40,.12),Vector3(.14,.14,.13),"#e6b98c")
	world.box(npc,Vector3(0,.34,.21),Vector3(.36,.055,.04),"#795136")
	world.obstacle_box(at,Vector2(.33,.25))
	# Keep the approach from the west clear. Workshop sits east of the NPC.
	var bench: Node3D = world.group(stall,Vector3(1.0,0,-.12))
	world.box(bench,Vector3(0,.65,0),Vector3(1.03,.12,.58),"#b88754")
	for x in [-.42,.42]:
		for z in [-.19,.19]:
			world.box(bench,Vector3(x,.30,z),Vector3(.11,.60,.11),"#936b42")
	world.box(bench,Vector3(0,.22,0),Vector3(.93,.08,.42),"#a27447")
	for i in range(3):
		world.box(bench,Vector3(-.18,.74+i*.05,-.10),Vector3(.61,.05,.22),"#c89b68")
	world.rod(bench,Vector3(.22,.74,.15),Vector3(.43,.74,.15),.025,"#936b42")
	world.box(bench,Vector3(.43,.74,.15),Vector3(.10,.10,.20),"#737d78")
	world.obstacle_box(at+Vector2(1.0,-.12),Vector2(.53,.30))
	var sign_post: Node3D = world.group(stall,Vector3(.75,0,-.72))
	world.box(sign_post,Vector3(0,.68,0),Vector3(.10,1.36,.10),"#795136")
	world.box(sign_post,Vector3(0,1.24,0),Vector3(.85,.32,.09),"#a27447")
	world.box(sign_post,Vector3(0,1.24,.052),Vector3(.75,.24,.02),"#e3bf89")
	var sign_text:=Label3D.new()
	sign_text.text="Carpenter"
	sign_text.font_size=40
	sign_text.pixel_size=.0035
	sign_text.modulate=Color("#65462e")
	sign_text.outline_size=0
	sign_text.position=Vector3(0,1.24,.072)
	sign_post.add_child(sign_text)
	world.obstacle_box(at+Vector2(.75,-.72),Vector2(.08,.08))

