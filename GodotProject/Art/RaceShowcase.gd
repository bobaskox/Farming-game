extends Node3D
# Temporary visual review only. No NPC state, economy, or save fields.
const IDS := ["Halfling","Dwarf","Elf","Human","Panshu","Fennari","Orc","Tanuro"]
const ORIGIN := Vector2(9.8,21.8)
const ROWS := [20.0,23.5]
const COLUMNS := [6.4,8.7,11.0,13.3]
var world: Node3D
var models: Dictionary={}

func setup(source: Node3D) -> void:
	world=source
	name="RaceShowcase"
	# Two rows, same floor height and facing. Leave a walkable central aisle.
	world.box(self,Vector3(9.85,.004,21.75),Vector3(9.1,.035,6.1),"#c9ac85")
	for i in range(IDS.size()):
		var id: String=IDS[i]
		var at:=Vector2(COLUMNS[i%4],ROWS[floori(float(i)/4.0)])
		world.cylinder(self,Vector3(at.x,.028,at.y),Vector3(1.46,.055,1.46),"#b88754")
		world.cylinder(self,Vector3(at.x,.057,at.y),Vector3(1.34,.015,1.34),"#e3bf89")
		var pedestal: Node3D=world.group(self,Vector3(at.x,.067,at.y))
		pedestal.name=id
		var model: Node3D
		if id in ["Halfling","Human"]:
			# Copy the base rig before the active farm applies its outfit.
			model=world.farmer.duplicate(0)
			pedestal.add_child(model)
			model.position=Vector3.ZERO
			model.rotation=Vector3.ZERO
			if id=="Human":
				world.dress_human_farmer(model)
				# The pedestal never uses the player's tools or hidden halfling parts.
				for child in model.find_children("*","Node3D",true,false):
					if is_instance_valid(child) and not child.visible: child.free()
		elif id=="Dwarf":
			# Actual construction crew model.
			var dwarf: Dictionary=world.build_dwarf(pedestal,0)
			model=dwarf.root
		else:
			model=build_prototype(pedestal,id)
		models[id]=model
		pedestal.set_meta("race_id",id)
		pedestal.set_meta("prototype",id not in ["Halfling","Dwarf","Human"])
		world.obstacle_ellipse(at,Vector2(.44,.40))
		var lift:=.30 if id=="Orc" else 0.0
		label(pedestal,id,Vector3(0,2.70+lift,0),42,.0065)
		label(pedestal,"In-game model" if id in ["Halfling","Dwarf","Human"] else "Prototype",Vector3(0,2.46+lift,0),27,.005)
	# Signs face the straight camera; separate from models.
	build_sign(Vector3(9.85,0,24.95),"RACE SHOWCASE","8 races | Visual prototypes")
	build_sign(Vector3(13.45,0,17.65),"RACE SHOWCASE","South-west")
	world.obstacle_box(Vector2(9.85,24.95),Vector2(.12,.12))
	world.obstacle_box(Vector2(13.45,17.65),Vector2(.12,.12))

func label(parent: Node3D, words: String, at: Vector3, size: int, pixel: float) -> void:
	var text:=Label3D.new()
	text.text=words
	text.font_size=size
	text.pixel_size=pixel
	text.modulate=Color("#fff2cf")
	text.outline_modulate=Color("#513a28")
	text.outline_size=8
	text.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	text.position=at
	parent.add_child(text)

func build_sign(at: Vector3, heading: String, sub: String) -> void:
	var board: Node3D=world.group(self,at)
	world.box(board,Vector3(0,.66,0),Vector3(.13,1.32,.13),"#795136")
	world.box(board,Vector3(0,1.18,0),Vector3(2.4,.53,.13),"#936b42")
	world.box(board,Vector3(0,1.18,.075),Vector3(2.28,.43,.04),"#b88754")
	label(board,heading,Vector3(0,1.27,.12),40,.004)
	label(board,sub,Vector3(0,1.08,.12),28,.0036)

# Shared chibi proportions; actual body sizes differ instead of stretching
# one model uniformly. Original meshes/materials, no external assets.
func build_prototype(parent: Node3D,id: String) -> Node3D:
	var root: Node3D=world.group(parent)
	root.name=id+"Prototype"
	var skin: String="#ebba91"
	var hair: String="#795136"
	var tunic: String="#758e58"
	var pants: String="#71513a"
	var accent: String="#d8b576"
	var width: float=.52
	var head_width: float=.60
	var head_y: float=1.30
	var shoulder: float=.92
	var leg_height: float=.55
	var body_height: float=.70
	var animal: bool=id in ["Panshu","Fennari","Tanuro"]
	match id:
		"Elf":
			skin="#f1ceab"
			hair="#d8b56b"
			tunic="#63865b"
			pants="#6c7151"
			accent="#e4d7a4"
			width=.46
			head_width=.53
			head_y=1.83
			shoulder=1.40
			leg_height=.95
			body_height=.87
		"Orc":
			skin="#85a65c"
			hair="#4c382d"
			tunic="#8e6549"
			pants="#5d4b3b"
			accent="#d7c6a9"
			width=.94
			head_width=.73
			head_y=1.95
			shoulder=1.50
			leg_height=.84
			body_height=1.00
		"Panshu":
			skin="#303739"
			tunic="#658b65"
			pants="#3c4843"
			accent="#dfb76d"
			width=.73
			head_width=.75
			head_y=1.22
			shoulder=.85
			leg_height=.39
			body_height=.74
		"Fennari":
			skin="#dba16a"
			tunic="#ac7044"
			pants="#967054"
			accent="#eed6a1"
			width=.47
			head_width=.57
			head_y=1.20
			shoulder=.86
			leg_height=.49
			body_height=.65
		"Tanuro":
			skin="#a98c73"
			tunic="#687c69"
			pants="#6b5546"
			accent="#c8b487"
			width=.60
			head_width=.64
			head_y=1.15
			shoulder=.80
			leg_height=.43
			body_height=.62
	# Legs and shoes, short hands. No animation skeleton needed for this review.
	for side in [-1,1]:
		var k:=float(side)
		world.ball(root,Vector3(k*width*.23,leg_height*.48,0),Vector3(width*.37,leg_height,.24),pants)
		world.ball(root,Vector3(k*width*.24,.09,.07),Vector3(width*.40,.18,.33),skin if animal else "#72513b")
	var body_y:=shoulder-body_height*.28
	world.ball(root,Vector3(0,body_y,0),Vector3(width,body_height,.40 if id!="Orc" else .50),tunic).name="Chest"
	for side in [-1,1]:
		var k:=float(side)
		if id=="Orc":
			# Rounded deltoids, exposed upper arms and leather cuffs.
			world.ball(root,Vector3(k*.43,1.48,0),Vector3(.42,.39,.45),"#73482f")
			world.ball(root,Vector3(k*.524,1.306,.015),Vector3(.317,.45,.36),skin)
			world.ball(root,Vector3(k*.555,1.08,.063),Vector3(.287,.34,.334),skin)
			world.cylinder(root,Vector3(k*.552,1.014,.078),Vector3(.292,.146,.342),"#573724")
			world.cylinder(root,Vector3(k*.552,1.076,.078),Vector3(.30,.035,.35),"#d7a752")
			world.ball(root,Vector3(k*.546,.879,.11),Vector3(.249,.266,.284),skin)
			world.ball(root,Vector3(k*.451,.904,.184),Vector3(.11,.14,.12),skin)
			continue
		var arm_x:=k*width*.57
		world.rod(root,Vector3(arm_x,shoulder,0),Vector3(arm_x+k*.07,body_y-.19,.06),.075,tunic)
		world.ball(root,Vector3(arm_x+k*.07,body_y-.21,.06),Vector3(.145,.16,.14),skin)
	var front:=.30 if id=="Orc" else .235
	world.box(root,Vector3(0,leg_height+.06,front-.065),Vector3(width*.87,.095,.13),"#735039")
	world.box(root,Vector3(0,leg_height+.06,front+.015),Vector3(.115,.10,.045),accent)
	for side in [-1,1]:
		world.rod(root,Vector3(float(side)*width*.28,shoulder+.08,front-.075),Vector3(0,shoulder-.19,front),.035,accent)
	world.rod(root,Vector3(0,shoulder-.18,front-.01),Vector3(0,leg_height+.13,front),.018,accent)
	var head: Node3D=world.group(root,Vector3(0,head_y,0))
	if animal: animal_head(root,head,id,head_width,skin,accent)
	else: humanoid_head(root,head,id,head_width,skin,hair,accent)
	# Batch repeating static meshes on each parent to keep draw calls modest.
	world.batch_static(head,head.get_children(),true)
	world.batch_static(root,root.get_children(),true)
	return root

func eyes(head: Node3D,width: float,z: float) -> void:
	for side in [-1,1]:
		var x:=float(side)*width*.18
		world.ball(head,Vector3(x,.025,z),Vector3(.105,.135,.045),"#fff5dc")
		world.ball(head,Vector3(x,.025,z+.023),Vector3(.074,.10,.030),"#49362b")
		world.ball(head,Vector3(x-.016,.055,z+.038),Vector3(.024,.028,.012),"#fff9e9")

func humanoid_head(root: Node3D,head: Node3D,id: String,w: float,skin: String,hair: String,accent: String) -> void:
	world.ball(head,Vector3.ZERO,Vector3(w,.60,.55),skin)
	world.ball(head,Vector3(0,.15,-.10),Vector3(w*1.03,.44,.49),hair)
	for i in range(7):
		var a:=float(i)*TAU/7.0
		world.ball(head,Vector3(cos(a)*w*.34,.23,sin(a)*.16-.05),Vector3(.19,.17,.18),hair)
	for side in [-1,1]:
		var k:=float(side)
		var ear: MeshInstance3D=world.ball(head,Vector3(k*w*.51,.02,0),Vector3(.31,.12,.14) if id=="Elf" else Vector3(.19,.14,.14),skin)
		ear.rotation_degrees.z=k*25
		if id=="Elf":
			world.ball(head,Vector3(k*w*.41,-.22,-.13),Vector3(.20,.68,.26),hair)
			world.ball(head,Vector3(k*w*.51,-.015,.09),Vector3(.06,.06,.045),accent)
		if id=="Orc":
			var tusk: MeshInstance3D=world.cone(head,Vector3(k*.15,-.16,.27),Vector3(.10,.19,.10),"#f4e3bf")
			tusk.rotation_degrees.z=-k*12
			world.rod(head,Vector3(k*.07,.13,.25),Vector3(k*.22,.16,.23),.038,hair)
	eyes(head,w,.257)
	world.ball(head,Vector3(0,-.075,.284),Vector3(.12,.09,.10) if id=="Orc" else Vector3(.08,.07,.07),skin)
	world.ball(head,Vector3(0,-.17,.264),Vector3(.15,.03,.025),"#75604c")
	if id=="Elf":
		world.ball(head,Vector3(-.19,.25,.19),Vector3(.13,.09,.07),"#f2dfad")
		world.ball(head,Vector3(-.27,.20,.18),Vector3(.09,.13,.07),"#84a25c")
	elif id=="Orc":
		world.ball(head,Vector3(0,.15,-.34),Vector3(.23,.41,.25),hair)
		world.rod(root,Vector3(-.37,1.53,-.08),Vector3(.37,1.53,-.08),.12,accent)

func animal_head(root: Node3D,head: Node3D,id: String,w: float,skin: String,accent: String) -> void:
	if id=="Panshu":
		world.ball(head,Vector3.ZERO,Vector3(w,.65,.59),"#f1e8d6")
		for side in [-1,1]:
			var k:=float(side)
			world.ball(head,Vector3(k*.28,.26,-.04),Vector3(.24,.24,.21),"#303739")
			var patch: MeshInstance3D=world.ball(head,Vector3(k*.16,.015,.25),Vector3(.24,.25,.08),"#303739")
			patch.rotation_degrees.z=-k*23
		eyes(head,w,.294)
		world.ball(head,Vector3(0,-.11,.29),Vector3(.28,.21,.15),"#f1e8d6")
		world.ball(head,Vector3(0,-.075,.375),Vector3(.12,.075,.05),"#303739")
		world.ball(head,Vector3(0,-.17,.36),Vector3(.13,.025,.02),"#303739")
		world.ball(root,Vector3(0,.43,-.23),Vector3(.18,.18,.17),"#f1e8d6")
		var hat: Node3D=world.group(head,Vector3(0,.36,-.03))
		world.cone(hat,Vector3(0,.10,0),Vector3(.92,.24,.84),"#d8b576")
		world.cylinder(hat,Vector3(0,-.01,0),Vector3(.94,.045,.85),"#c29b57")
		return
	world.ball(head,Vector3.ZERO,Vector3(w,.56,.52),skin)
	var fox:=id=="Fennari"
	var mask_color: String="#665247"
	for side in [-1,1]:
		var k:=float(side)
		if fox:
			var ear: MeshInstance3D=world.cone(head,Vector3(k*.25,.31,-.025),Vector3(.26,.58,.21),"#dba16a")
			ear.rotation_degrees.z=-k*21
			var inner: MeshInstance3D=world.cone(head,Vector3(k*.25,.33,.06),Vector3(.15,.40,.10),"#e7bfaa")
			inner.rotation_degrees.z=-k*21
			world.ball(head,Vector3(k*.16,-.13,.205),Vector3(.28,.20,.17),"#f4dfbb")
		else:
			world.ball(head,Vector3(k*.26,.23,-.025),Vector3(.23,.24,.18),"#806a54")
			world.ball(head,Vector3(k*.26,.23,.06),Vector3(.13,.14,.04),"#d4b29a")
			world.ball(head,Vector3(k*.15,.018,.225),Vector3(.28,.22,.11),mask_color)
	eyes(head,w,.275)
	world.ball(head,Vector3(0,-.115,.275),Vector3(.30,.21,.28 if fox else .19),"#f1d9b3")
	world.ball(head,Vector3(0,-.077,.419 if fox else .375),Vector3(.12,.08,.08),"#46382e")
	world.ball(head,Vector3(0,-.175,.39 if fox else .36),Vector3(.105,.025,.022),"#665247")
	# Tails intentionally distinct: a long fennec brush and short tanuki tail.
	var tail: Node3D=world.group(root,Vector3(.15,.42,-.19))
	if fox:
		world.ball(tail,Vector3(.20,.03,-.23),Vector3(.30,.32,.61),"#dba16a").rotation_degrees.y=-27
		world.ball(tail,Vector3(.37,.06,-.44),Vector3(.28,.29,.27),"#f1d9b3")
		world.rod(root,Vector3(-.23,.99,.14),Vector3(.23,.99,.14),.075,accent)
	else:
		world.ball(tail,Vector3(.13,.03,-.22),Vector3(.36,.35,.55),"#806a54").rotation_degrees.y=-20
		world.ball(tail,Vector3(.23,.04,-.40),Vector3(.30,.30,.23),"#665247")
		world.ball(head,Vector3(0,.30,-.03),Vector3(.36,.08,.28),"#83975e")
		world.ball(head,Vector3(.12,.35,-.04),Vector3(.27,.055,.12),"#9bb46e").rotation_degrees.y=28
