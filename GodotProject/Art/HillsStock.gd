extends "res://Art/PondGuests.gd"

# Share pond geometry but split moving parts at the neck for feeding and care.
func waterfowl(world,root:Node3D,kind:int) -> Dictionary:
	var baby:=kind==1
	var id:=int(kind==2)
	root.name=["Duck","Duckling","Drake"][kind]
	var body:Node3D=world.group(root)
	var height:=.121 if baby else .212
	var torso:=part(body,"Down" if baby else "DuckBody",id)
	torso.position.y=height
	var neck:=Vector3(0,.058,.045) if baby else Vector3(0,.141,.129)
	var head:Node3D=world.group(body,neck+Vector3.UP*height)
	part(head,"DownHead" if baby else "DuckHead",id).position=-neck
	var legs: Array[Node3D]=[]
	var wings: Array[Node3D]=[]
	var size:=.55 if baby else 1.0
	for side in [-1,1]:
		var foot:Node3D=world.group(root,Vector3(.072*side,.138,0)*size)
		world.rod(foot,Vector3.ZERO,Vector3(0,-.106,0)*size,.02*size,"#ef9834")
		world.ball(foot,Vector3(0,-.11,.034)*size,Vector3(.106,.054,.15)*size,"#ef9834")
		legs.append(foot)
		var wing:Node3D=world.group(body,Vector3(.136*side,height+.05*size,0))
		world.ball(wing,Vector3(.022*side,-.043,-.055)*size,Vector3(.061,.105,.214)*size,"#ffdf67" if baby else ("#496785" if id else "#fff2cc"))
		wings.append(wing)
	var rig:={"root":root,"body":body,"head":head,"beak":world.group(head),"wings":wings,"legs":legs}
	root.set_meta("rig",rig)
	return rig

func herd(world,record:Dictionary,goat:bool) -> Dictionary:
	var root:Node3D=world.group(world)
	root.name=("Goat" if goat else "Curlyling")+str(record.id)
	var body:Node3D=world.group(root)
	var legs:Array[Node3D]=[]
	var head:Node3D=world.group(body,Vector3(0,1.08,.54) if goat else Vector3(0,.736,.336))
	var tail:Node3D=world.group(body,Vector3(0,.95,-.57) if goat else Vector3(0,.54,-.38))
	var rig:={"root":root,"body":body,"legs":legs,"head":head,"tail":tail,"gait":0.0,"gait_blend":0.0,"grazing":0.0,"head_pitch":0.0}
	var coat:=int(record.id)%2
	var pattern:=int(record.id)%5
	var cream:String=["#ffe7bc","#cb885b","#875236","#393339","#fff2d6"][pattern] if goat else "#ffdab1"
	for x in [-1,1]:
		for z in [-1,1]:
			var leg:Node3D=world.group(body,Vector3(.231*x,.68,.365*z) if goat else Vector3(.15*x,.45,.185*z))
			var length:=.68 if goat else .45
			world.rod(leg,Vector3.ZERO,Vector3(0,-length+.068,0),.074,cream if goat else "#ffdab1")
			world.ball(leg,Vector3(0,-length+.055,.014),Vector3(.164,.11,.182),"#583832")
			legs.append(leg)
	if not goat:
		rig.fleece=part(body,"Pasture",coat)
		rig.face=part(head,"CurlyHead",coat)
		if record.male: rig.horns=part(head,"Horns",0)
		return rig
	world.ball(body,Vector3(0,.765,0),Vector3(.71,.71,1.24),cream)
	if pattern==4:
		for side in [-1,1]:
			world.ball(body,Vector3(side*.275,.80,side*.13),Vector3(.20,.44,.47),"#6d4332")
			world.ball(body,Vector3(side*.28,.69,-side*.26),Vector3(.10,.19,.18),"#6d4332")
	rig.horns=world.group(head,Vector3(0,.173,0))
	world.rod(body,Vector3(0,.78,.32),head.position,.21,cream)
	world.ball(tail,Vector3(0,.05,-.036),Vector3(.18,.26,.18),"#fff0cc")
	world.ball(head,Vector3.ZERO,Vector3(.54,.55,.51),cream)
	world.ball(head,Vector3(0,-.11,.21),Vector3(.34,.26,.32),"#fff0ce")
	world.ball(head,Vector3(0,-.095,.36),Vector3(.127,.081,.055),"#563b36")
	for side in [-1,1]:
		world.ball(head,Vector3(.15*side,.042,.20),Vector3(.092,.10,.079),"#34231f")
		world.ball(head,Vector3(.146*side,.058,.235),Vector3.ONE*.025,"#ffffff")
		world.ball(head,Vector3(.287*side,.043,-.024),Vector3(.24,.124,.116),cream).rotation.z=side*.28
		var base:=Vector3(.137*side,0,0)
		var bend:=base+Vector3(.036*side,.18,-.045)
		world.rod(rig.horns,base,bend,.055,"#815635")
		var tip:Node3D=world.cone(rig.horns,bend+Vector3(0,.054,-.082),Vector3(.11,.23,.11),"#c59255")
		tip.rotation.x=-.99
	if record.male:
		rig.beard=world.ball(head,Vector3(0,-.27,.204),Vector3(.13,.21,.128),"#80502d")
	rig.udder=world.ball(body,Vector3(0,.465,-.24),Vector3(.28,.225,.33),"#f3bf98")
	world.batch_static(head,head.get_children())
	return rig
