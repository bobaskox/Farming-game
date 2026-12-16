extends RefCounted
# Livestock geometry and rigs. All live animal lists and animation state belong to the world.
# Retain the same species-specific builders, meshes, metadata and identity-based details.

static func build_pig(world: Node3D, index: int) -> Dictionary:
	var root: Node3D = world.group(world,world.pig_pen_center+Vector3(-1.25+float(index%3)*1.25,0,clampf(.55+float(index/3)*.65,-world.pig_pen_depth+.7,world.pig_pen_depth-.7)))
	var body: Node3D = world.group(root,Vector3(0,.31,0))
	var coat: int=world.farm.pig_data[index].coat
	if world.farm.profile==world.farm.HILLS:
		return preload("res://Art/Mangalitsa.gd").new().build(world,root,body,coat)
	var base_color: String=["#e7aaa5","#e2bea1","#8d7773","#dab6aa"][coat]
	var highlight_color: String=["#efbbb3","#ebd0b4","#ad9590","#e8c6b8"][coat]
	world.ball(body,Vector3(0,.04,-.04),Vector3(.62,.60,.84),base_color)
	world.ball(body,Vector3(0,.12,-.20),Vector3(.52,.46,.54),highlight_color)
	if coat==3 and world.farm.profile!=world.farm.HILLS:
		world.ball(body,Vector3(.23,.13,-.13),Vector3(.13,.25,.30),"#715c55")
		world.ball(body,Vector3(-.19,.18,.11),Vector3(.17,.18,.23),"#715c55")
	var head: Node3D = world.group(body,Vector3(0,.06,.36))
	world.ball(head,Vector3(0,.02,0),Vector3(.44,.44,.44),highlight_color)
	world.ball(head,Vector3(0,-.045,.22),Vector3(.32,.23,.19),"#d78d91")
	for side in [-1,1]:
		var k := float(side)
		world.ball(head,Vector3(k*.066,-.04,.302),Vector3(.037,.045,.018),"#905761")
		world.ball(head,Vector3(k*.16,.10,.138),Vector3(.063,.071,.036),"#50372e")
		world.ball(head,Vector3(k*.16-.010,.12,.157),Vector3(.018,.021,.014),"#fff3df")
		world.ball(head,Vector3(k*.185,.018,.145),Vector3(.082,.045,.023),"#ed999c")
		var ear: MeshInstance3D = world.cone(head,Vector3(k*.14,.25,-.035),Vector3(.14,.28,.13),"#db969b")
		ear.rotation_degrees.z=-k*28
	# The bow belongs to this animal's identity, never to its name or list index.
	if world.farm.profile!=world.farm.HILLS and bool(world.farm.pig_data[index].get("special_ania",false)):
		var ribbon: Node3D = world.group(head,Vector3(.155,.265,.085))
		ribbon.name="AniaRibbon"
		ribbon.rotation_degrees=Vector3(-18,0,-12)
		for side in [-1,1]:
			var k := float(side)
			var loop: MeshInstance3D = world.ball(ribbon,Vector3(k*.115,0,0),Vector3(.24,.145,.09),"#f23e9c")
			loop.rotation_degrees.z=k*18
			var fold: MeshInstance3D = world.ball(ribbon,Vector3(k*.068,-.006,.038),Vector3(.10,.075,.026),"#ce237c")
			fold.rotation_degrees.z=k*18
			var end: MeshInstance3D = world.box(ribbon,Vector3(k*.052,-.105,0),Vector3(.065,.17,.045),"#ec479d")
			end.rotation_degrees.z=k*26
		world.ball(ribbon,Vector3(0,0,.037),Vector3(.105,.105,.10),"#ff7dc4")
	var feet: Array[Node3D]=[]
	for x in [-.17,.17]:
		for z in [-.24,.23]:
			var foot: Node3D = world.group(root,Vector3(x,.24,z))
			world.box(foot,Vector3(0,-.075,0),Vector3(.105,.18,.115),"#df9f9b")
			world.box(foot,Vector3(0,-.18,.014),Vector3(.11,.065,.13),"#855b52")
			feet.append(foot)
	var tail: Node3D = world.group(body,Vector3(0,.19,-.43))
	for i in range(7):
		var a := float(i)*TAU/7
		var b := float(i+1)*TAU/7
		world.rod(tail,Vector3(cos(a)*.075,sin(a)*.075,-float(i)*.013),Vector3(cos(b)*.075,sin(b)*.075,-float(i+1)*.013),.018,"#d98f91")
	return {"root":root,"body":body,"head":head,"feet":feet,"tail":tail,"state":"idle","until":0.0,"target":root.position}

static func build_chicken(world: Node3D, i: int) -> void:
	var ch: Node3D = world.group(world,Vector3(7.25+float(i%4)*.68,0,9.65+floorf(float(i)/4.0)*.62))
	if world.farm.profile==world.farm.HILLS:
		world.hills_stock.waterfowl(world,ch,0)
		world.chickens.append(ch)
		return
	var body: Node3D = world.group(ch)
	var head: Node3D = world.group(body,Vector3(0,.43,.16))
	var wings: Array[Node3D]=[]
	var feet: Array[Node3D]=[]
	var main_color := "#f0e2cc" if i%2==0 else "#bd7e49"
	var head_color := "#f6ead1" if i%2==0 else "#d29760"
	var wing_color := "#e8d2b2" if i%2==0 else "#a9663c"
	world.ball(body,Vector3(0,.23,0),Vector3(.39,.39,.47),main_color)
	world.ball(head,Vector3.ZERO,Vector3(.25,.25,.25),head_color)
	for k in range(3):
		world.ball(head,Vector3(0,.14,-.03+k*.055),Vector3(.055,.058,.06),"#c54b39")
	var beak: MeshInstance3D = world.cone(head,Vector3(0,-.01,.15),Vector3(.11,.15,.11),"#edb448")
	beak.rotation_degrees.x=90
	for side in [-1,1]:
		var k := float(side)
		world.ball(head,Vector3(k*.108,.03,.06),Vector3(.055,.058,.050),"#49362b")
		world.ball(head,Vector3(k*.123,.045,.078),Vector3(.016,.017,.015),"#fff4dc")
		var wing: Node3D = world.group(body,Vector3(k*.14,.25,.04))
		world.ball(wing,Vector3(k*.03,-.02,-.06),Vector3(.11,.24,.31),wing_color)
		wings.append(wing)
		var foot: Node3D = world.group(ch,Vector3(k*.08,.14,0))
		world.rod(foot,Vector3.ZERO,Vector3(0,-.115,.03),.023,"#cf943e")
		feet.append(foot)
	world.ball(body,Vector3(0,.29,-.21),Vector3(.18,.15,.13),main_color)
	ch.set_meta("rig",{"body":body,"head":head,"wings":wings,"legs":feet})
	world.chickens.append(ch)

static func build_rooster(world: Node3D) -> void:
	var rooster: Node3D = world.group(world,Vector3(9.8,0,8.6))
	if world.farm.profile==world.farm.HILLS:
		world.rooster_models.append(world.hills_stock.waterfowl(world,rooster,2))
		return
	var rooster_wings: Array[Node3D] = []
	var rooster_legs: Array[Node3D] = []
	rooster.scale=Vector3.ONE*1.25
	var rooster_body: Node3D = world.group(rooster)
	world.ball(rooster_body,Vector3(0,.30,-.02),Vector3(.37,.40,.48),"#a35b33")
	world.ball(rooster_body,Vector3(0,.39,.09),Vector3(.32,.43,.30),"#d89342")
	world.ball(rooster_body,Vector3(0,.46,.12),Vector3(.27,.40,.28),"#edbd5c")
	for i in range(5):
		var x := (float(i)-2.0)*.065
		var plumage := "#315c50" if i%2==0 else "#293e58"
		var feather: MeshInstance3D = world.ball(rooster_body,Vector3(x,.48+float(2-absi(i-2))*.07,-.24),Vector3(.095,.49,.13),plumage)
		feather.rotation_degrees.x=-35
		var tip: MeshInstance3D = world.ball(rooster_body,Vector3(x,.60+float(2-absi(i-2))*.07,-.39),Vector3(.082,.27,.12),plumage)
		tip.rotation_degrees.x=35
	var rooster_head: Node3D = world.group(rooster_body,Vector3(0,.64,.19))
	world.ball(rooster_head,Vector3.ZERO,Vector3(.26,.26,.27),"#e3a34d")
	for i in range(4):
		world.ball(rooster_head,Vector3(0,.16+sin(float(i)*PI/3.0)*.035,-.09+i*.06),Vector3(.083,.16,.085),"#c94b39")
	world.ball(rooster_head,Vector3(0,-.11,.12),Vector3(.12,.15,.09),"#b84434")
	var upper: MeshInstance3D = world.cone(rooster_head,Vector3(0,-.015,.15),Vector3(.12,.17,.11),"#e8b44e")
	upper.rotation_degrees.x=90
	var rooster_beak: Node3D = world.group(rooster_head,Vector3(0,-.045,.10))
	var lower: MeshInstance3D = world.cone(rooster_beak,Vector3(0,-.015,.065),Vector3(.10,.14,.08),"#d89b3c")
	lower.rotation_degrees.x=90
	for side in [-1,1]:
		var k := float(side)
		world.ball(rooster_head,Vector3(k*.116,.035,.063),Vector3(.054,.055,.045),"#3f3026")
		world.ball(rooster_head,Vector3(k*.126,.048,.081),Vector3(.015,.016,.012),"#fff4dc")
		var wing: Node3D = world.group(rooster_body,Vector3(k*.15,.35,.04))
		world.ball(wing,Vector3(k*.04,-.035,-.04),Vector3(.13,.25,.34),"#b56e39")
		world.ball(wing,Vector3(k*.065,-.075,-.14),Vector3(.075,.17,.23),"#425949")
		rooster_wings.append(wing)
		var leg: Node3D = world.group(rooster,Vector3(k*.09,.20,0))
		world.rod(leg,Vector3.ZERO,Vector3(0,-.17,.025),.021,"#d4a044")
		for toe in [-1,0,1]:
			world.rod(leg,Vector3(0,-.17,.025),Vector3(float(toe)*.04,-.18,.105),.012,"#d4a044")
		rooster_legs.append(leg)
	var rig := {"root":rooster,"body":rooster_body,"head":rooster_head,"beak":rooster_beak,"wings":rooster_wings,"legs":rooster_legs}
	rooster.set_meta("rig",rig)
	world.rooster_models.append(rig)

static func build_chick(world: Node3D) -> Node3D:
	var chick: Node3D = world.group(world)
	if world.farm.profile==world.farm.HILLS:
		world.hills_stock.waterfowl(world,chick,1)
		return chick
	var body: Node3D = world.group(chick)
	var head: Node3D = world.group(body,Vector3(0,.26,.08))
	var wings: Array[Node3D]=[]
	var feet: Array[Node3D]=[]
	world.ball(body,Vector3(0,.12,0),Vector3(.22,.23,.26),"#f4ca64")
	world.ball(head,Vector3.ZERO,Vector3(.21,.21,.21),"#ffe18a")
	world.ball(head,Vector3(0,.105,-.045),Vector3(.065,.08,.07),"#f6d174")
	var beak: MeshInstance3D = world.cone(head,Vector3(0,-.01,.12),Vector3(.075,.09,.07),"#d58d3d")
	beak.rotation_degrees.x=90
	for side in [-1,1]:
		var k := float(side)
		world.ball(head,Vector3(k*.085,.03,.065),Vector3(.046,.048,.036),"#4c382a")
		world.ball(head,Vector3(k*.095,.043,.080),Vector3(.013,.014,.010),"#fff4dc")
		var wing: Node3D = world.group(body,Vector3(k*.08,.14,.015))
		world.ball(wing,Vector3(k*.02,-.01,-.035),Vector3(.065,.10,.15),"#edb94e")
		wings.append(wing)
		var foot: Node3D = world.group(chick,Vector3(k*.045,.055,0))
		world.rod(foot,Vector3.ZERO,Vector3(0,-.043,.035),.012,"#d4a044")
		feet.append(foot)
	chick.set_meta("rig",{"body":body,"head":head,"wings":wings,"legs":feet})
	return chick

static func build_cow_model(world: Node3D, record: Dictionary) -> Dictionary:
	if world.farm.profile==world.farm.HILLS: return world.hills_stock.herd(world,record,true)
	var root: Node3D = world.group(world)
	root.name="Cattle%d" % int(record.id)
	var body: Node3D = world.group(root)
	world.ball(body,Vector3(0,.94,0),Vector3(1.05,.92,1.62),"#f3e6cf")
	world.ball(body,Vector3(-.44,1.03,-.20),Vector3(.29,.64,.65),"#79533b")
	world.ball(body,Vector3(.43,.88,.40),Vector3(.25,.55,.57),"#79533b")
	var legs: Array[Node3D]=[]
	for x in [-.35,.35]:
		for z in [-.55,.55]:
			var leg: Node3D = world.group(body,Vector3(x,.68,z))
			world.rod(leg,Vector3.ZERO,Vector3(0,-.55,0),.095,"#b58e6b")
			world.box(leg,Vector3(0,-.60,.025),Vector3(.22,.15,.25),"#493b30")
			legs.append(leg)
	var head: Node3D = world.group(body,Vector3(0,1.17,.77))
	world.ball(head,Vector3.ZERO,Vector3(.65,.62,.62),"#eadbc2")
	world.ball(head,Vector3(0,-.17,.29),Vector3(.59,.32,.32),"#d5a28d")
	for side in [-1,1]:
		var s := float(side)
		world.ball(head,Vector3(s*.36,.13,0),Vector3(.32,.16,.22),"#926445")
		world.ball(head,Vector3(s*.24,.06,.22),Vector3(.12,.13,.06),"#392d24")
		world.ball(head,Vector3(s*.13,-.17,.43),Vector3(.08,.07,.04),"#81574c")
		if bool(record.male):
			world.rod(head,Vector3(s*.21,.22,-.04),Vector3(s*.43,.49,-.05),.06,"#dac49b")
			world.rod(head,Vector3(s*.43,.49,-.05),Vector3(s*.49,.56,.05),.038,"#ebd9b3")
	var udder: MeshInstance3D = world.ball(body,Vector3(0,.54,-.48),Vector3(.46,.29,.45),"#d5a08c")
	udder.visible=false
	var tail: Node3D = world.group(body,Vector3(0,1.02,-.79))
	world.rod(tail,Vector3.ZERO,Vector3(0,-.56,-.11),.04,"#b69270")
	world.ball(tail,Vector3(0,-.57,-.11),Vector3(.13,.21,.15),"#79533b")
	world.batch_static(head,head.get_children())
	return {"root":root,"body":body,"legs":legs,"head":head,"udder":udder,"tail":tail,"gait":0.0,"gait_blend":0.0,"grazing":0.0,"head_pitch":0.0}

static func build_sheep_model(world: Node3D, record: Dictionary) -> Dictionary:
	if world.farm.profile==world.farm.HILLS: return world.hills_stock.herd(world,record,false)
	var root: Node3D = world.group(world)
	root.name="Sheep%d" % int(record.id)
	var body: Node3D = world.group(root)
	world.ball(body,Vector3(0,.66,0),Vector3(.65,.63,1.05),"#c3b39a")
	var fleece: Node3D = world.group(body,Vector3(0,.72,0))
	for x in [-.24,0.0,.24]:
		for z in [-.36,0.0,.36]:
			world.ball(fleece,Vector3(x,.08,z),Vector3(.48,.52,.52),"#efe4cf" if x==0.0 else "#ded0b7")
	world.ball(fleece,Vector3(0,.29,0),Vector3(.70,.40,.96),"#f3ead7")
	var legs: Array[Node3D]=[]
	for x in [-.23,.23]:
		for z in [-.34,.34]:
			var leg: Node3D = world.group(body,Vector3(x,.45,z))
			world.rod(leg,Vector3.ZERO,Vector3(0,-.35,0),.057,"#a9947a")
			world.box(leg,Vector3(0,-.38,.02),Vector3(.15,.10,.17),"#52473b")
			legs.append(leg)
	var head: Node3D = world.group(body,Vector3(0,.85,.53))
	world.ball(head,Vector3.ZERO,Vector3(.43,.48,.42),"#9c8970")
	world.ball(head,Vector3(0,.18,-.03),Vector3(.43,.26,.38),"#ede1c9")
	world.ball(head,Vector3(0,-.12,.16),Vector3(.34,.24,.25),"#ae9a80")
	for side in [-1,1]:
		var s := float(side)
		world.ball(head,Vector3(s*.23,.08,0),Vector3(.29,.11,.14),"#aa9478")
		world.ball(head,Vector3(s*.16,.04,.16),Vector3(.08,.09,.04),"#342d26")
		if bool(record.male):
			var previous := Vector3(s*.16,.19,-.03)
			for k in range(1,9):
				var angle := float(k)*TAU/9.0
				var radius := .18*(1.0-float(k)*.065)
				var point := Vector3(s*(.29+radius*sin(angle)),.18+radius*cos(angle),-.03)
				world.rod(head,previous,point,.045,"#b29160")
				previous=point
	var tail: MeshInstance3D = world.ball(body,Vector3(0,.60,-.54),Vector3(.19,.21,.23),"#ded0b7")
	world.batch_static(fleece,fleece.get_children())
	world.batch_static(head,head.get_children())
	return {"root":root,"body":body,"legs":legs,"head":head,"fleece":fleece,"tail":tail,"gait":0.0,"gait_blend":0.0,"grazing":0.0,"head_pitch":0.0}

