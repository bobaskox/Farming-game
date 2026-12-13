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
	var painter:=preload("res://Art/HillsGoat.gd").new() if goat else null
	for x in [-1,1]:
		for z in [-1,1]:
			var leg:Node3D=world.group(body,Vector3(.231*x,.68,.365*z) if goat else Vector3(.15*x,.45,.185*z))
			if goat:
				painter.part(leg,"Hoof",pattern)
			else:
				world.rod(leg,Vector3.ZERO,Vector3(0,-.382,0),.074,"#ffdab1")
				world.ball(leg,Vector3(0,-.395,.014),Vector3(.164,.11,.182),"#583832")
			legs.append(leg)
	if not goat:
		rig.fleece=part(body,"Pasture",coat)
		rig.face=part(head,"CurlyHead",coat)
		if record.male: rig.horns=part(head,"Horns",0)
		return rig
	painter.part(body,"GuardHair",pattern)
	painter.part(head,"GoatFace",pattern)
	painter.part(tail,"Tail",pattern)
	rig.horns=painter.part(head,"Horns",0)
	rig.horns.position.y=.173
	if record.male: rig.beard=painter.part(head,"Beard",pattern)
	rig.udder=world.ball(body,Vector3(0,.465,-.24),Vector3(.28,.225,.33),"#f3bf98")
	return rig
