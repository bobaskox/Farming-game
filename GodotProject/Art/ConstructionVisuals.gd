extends RefCounted
# Construction site placement and worker models. Job timing stays in the simulation.
# World retains animation and active site ownership.

static func construction_position(world: Node3D, kind: int) -> Vector3:
	match kind:
		1: return Vector3(8.1,0,8.04)
		2: return world.PIG_PEN_ORIGIN+Vector3(-1.0,0,-1.2)
		3: return Vector3(world.farm.STATIONS[0].x,0,world.farm.STATIONS[0].y-.5)
		4: return Vector3(.35,0,2.4)
		5: return Vector3(9.2+float(world.farm.coop_level-1)*1.12,0,7.35)
		6: return world.PIG_PEN_ORIGIN+Vector3(-2.2,0,-float(world.pig_pen_depth)+.7)
		7: return Vector3(6.2,0,8.35)
		8: return world.pig_feed_at+Vector3(-.4,0,-.8)
		9: return Vector3(world.farm.CELLAR_POSITION.x,0,world.farm.CELLAR_POSITION.y-1.10)
		10,11: return Vector3(world.farm.COW_SITE.x-2,0,world.farm.COW_SITE.y-2)
		12,13: return Vector3(world.farm.SHEEP_SITE.x-2,0,world.farm.SHEEP_SITE.y-2)
		14: return world.farm.Orchard.CREW
	return Vector3.ZERO

static func build_dwarf(world: Node3D, parent: Node3D,index: int) -> Dictionary:
	var root: Node3D = world.group(parent)
	root.name="DwarfBuilder%d" % (index+1)
	var body: Node3D = world.group(root)
	world.ball(body,Vector3(0,.66,0),Vector3(.66,.62,.47),"#6b777d" if index==0 else "#95674a").name="Chest"
	world.box(body,Vector3(0,.53,.24),Vector3(.48,.35,.10),"#805637")
	world.box(body,Vector3(0,.42,.25),Vector3(.58,.095,.095),"#4c3a2b")
	world.box(body,Vector3(0,.42,.31),Vector3(.12,.10,.045),"#d9b469")
	world.ball(body,Vector3(0,1.15,0),Vector3(.58,.57,.53),"#e2af83")
	var beard_color := "#8a482f" if index==0 else "#b8aa91"
	world.ball(body,Vector3(0,.95,.25),Vector3(.43,.48,.26),beard_color)
	for j in [-1,0,1]:
		world.ball(body,Vector3(float(j)*.11,.82,.29),Vector3(.17,.27,.15),beard_color)
	for side in [-1,1]:
		world.ball(body,Vector3(float(side)*.12,1.19,.247),Vector3(.066,.081,.037),"#3b2b24")
		world.ball(body,Vector3(float(side)*.23,1.14,.11),Vector3(.15,.16,.13),"#d8a37a")
	world.ball(body,Vector3(0,1.10,.28),Vector3(.13,.12,.12),"#d6a177")
	world.ball(body,Vector3(0,1.43,0),Vector3(.66,.41,.58),"#b9a36a")
	world.box(body,Vector3(0,1.32,.08),Vector3(.69,.09,.55),"#806a40")
	root.scale=Vector3(1.26,1.12,1.17)
	var feet: Array[Node3D]=[]
	for side in [-1,1]:
		var leg: Node3D = world.group(root,Vector3(float(side)*.17,.37,0))
		world.ball(leg,Vector3(0,-.11,0),Vector3(.24,.34,.23),"#554838")
		world.box(leg,Vector3(0,-.27,.09),Vector3(.26,.17,.38),"#664b35")
		feet.append(leg)
	var left: Node3D = world.group(body,Vector3(-.34,.83,0))
	var right: Node3D = world.group(body,Vector3(.34,.83,0))
	for arm in [left,right]:
		world.ball(arm,Vector3(0,-.14,0),Vector3(.23,.36,.23),"#c4a477")
		world.ball(arm,Vector3(0,-.32,.02),Vector3(.18,.18,.18),"#e0aa7d")
	var tool: Node3D = world.group(right,Vector3(0,-.33,.04))
	world.rod(tool,Vector3(0,0,-.05),Vector3(0,0,.37),.038,"#795335")
	world.box(tool,Vector3(0,0,.38),Vector3(.29,.16,.14),"#737a77")
	return {"root":root,"body":body,"left":left,"right":right,"legs":feet}

static func build_construction_site(world: Node3D, kind: int) -> Dictionary:
	var root: Node3D = world.group(world,construction_position(world,kind))
	root.name="ConstructionSite%d" % kind
	var materials: Node3D = world.group(root)
	var side := 1.0 if kind in [2,6,8,9] else -1.0
	for k in range(3):
		world.box(materials,Vector3(side*.92,.08+float(k)*.12,-.56),Vector3(.92,.10,.32),"#b48a57")
	for k in range(3):
		world.ball(materials,Vector3(side*.62+float(k%2)*.24,.10,-.18-float(k/2)*.23),Vector3(.25,.22,.24),"#9c9b8a")
	for x in [-.24,.24]:
		world.rod(materials,Vector3(side*1.25+x,0,.35),Vector3(side*1.25,.78,.35),.045,"#92683e")
	world.rod(materials,Vector3(side*1.54,.40,.35),Vector3(side*.96,.40,.35),.04,"#b58a54")
	var crew: Array[Dictionary]=[]
	for i in range(2):
		crew.append(build_dwarf(world,root,i))
	return {"root":root,"crew":crew,"side":side,"greeting_day":-1,"greeting":Vector3.ZERO}

