extends RefCounted

const GROWTH := preload("res://Systems/PonyCare.gd").GROWTH
const COAT := "#b76840"
const MANE := "#593831"
const SOCK := "#fff0ce"
var root: Node3D
var head: Node3D
var tail: Node3D
var tack:Node3D
var feet:Array[Node3D]=[]
var loved_until := -1.0
var age_day := -1

func build(w,parent:Node3D,at:Vector3,mobile:=false) -> void:
	root=w.group(parent,at+Vector3.UP*.075)
	root.name="HillsPony"
	root.rotation.y=-.42
	w.ball(root,Vector3(0,.64,-.09),Vector3(.68,.68,1.1),COAT)
	w.ball(root,Vector3(0,.78,.26),Vector3(.48,.75,.49),"#be7349").rotation.x=.38
	for side in [-1,1]:
		for z in [-.39,.24]:
			var foot:=Vector3(.195*side,0,z)
			var limb:=root
			if mobile:
				limb=w.group(root,foot+Vector3.UP*.52)
				feet.append(limb)
				foot=Vector3.DOWN*.52
			w.cylinder(limb,foot+Vector3.UP*.32,Vector3(.168,.48,.176),COAT)
			w.cylinder(limb,foot+Vector3.UP*.16,Vector3(.17,.14,.18),SOCK)
			w.ball(limb,foot+Vector3(0,.067,.025),Vector3(.196,.14,.23),"#483737")
			if mobile: w.batch_static(limb,limb.get_children())
	for i in 5:
		w.ball(root,Vector3(.085,1.17-.066*i,.19-.065*i),Vector3(.32,.33,.24),MANE)
	head=w.group(root,Vector3(0,1.09,.39))
	w.ball(head,Vector3(0,.045,.08),Vector3(.51,.52,.56),"#c77d52")
	w.ball(head,Vector3(0,-.116,.305),Vector3(.435,.31,.375),"#e5ad87")
	w.ball(head,Vector3(0,.09,.34),Vector3(.11,.28,.065),SOCK)
	for side in [-1,1]:
		w.cone(head,Vector3(.166*side,.327,.019),Vector3(.14,.29,.145),COAT).rotation.z=-.23*side
		w.ball(head,Vector3(.192*side,.071,.244),Vector3(.087,.119,.091),"#2c2026")
		w.ball(head,Vector3(.201*side,.094,.278),Vector3.ONE*.033,SOCK)
		w.ball(head,Vector3(.105*side,-.11,.469),Vector3(.051,.062,.032),"#75483d")
	for i in 4:
		w.ball(head,Vector3(-.122+.077*i,.226,.208),Vector3(.147,.22+.027*i,.26),MANE).rotation.z=-.45
	tail=w.group(root,Vector3(0,.824,-.55))
	w.ball(tail,Vector3(0,-.266,-.12),Vector3(.253,.691,.245),MANE).rotation.x=.36
	w.batch_static(root,root.get_children())
	w.batch_static(head,head.get_children())

func update(day:int,clock:float) -> void:
	if age_day!=day:
		age_day=day
		var growth:=clampf(float(day)/GROWTH,0,1)
		root.scale=Vector3.ONE*lerpf(.65,1.0,growth)
		head.scale=Vector3.ONE*lerpf(1.13,1.0,growth)
	var affection:=clampf((loved_until-clock)/2.0,0,1)
	head.rotation.x=.066*sin(clock*1.7)+.42*sin(affection*TAU)
	tail.rotation.z=(.19+.52*affection)*sin(clock*3.2)

func saddle_up(w) -> void:
	if tack!=null: return
	tack=w.group(root)
	tack.name="Saddle"
	w.ball(tack,Vector3(0,.91,-.09),Vector3(.72,.23,.64),"#284f48")
	w.ball(tack,Vector3(0,1.005,-.09),Vector3(.55,.16,.52),"#6c3925")
	for side in [-1,1]:
		w.ball(tack,Vector3(0,1.065,-.09+side*.206),Vector3(.48,.16,.13),"#985a2e")
		w.rod(tack,Vector3(side*.25,.99,-.09),Vector3(side*.36,.56,-.04),.038,"#6c3925")
		w.box(tack,Vector3(side*.36,.61,-.04),Vector3(.1,.07,.095),"#e4b85e")
	w.batch_static(tack,tack.get_children())

func gait(phase:float,moving:bool) -> void:
	for i in feet.size():
		var stride:=phase+(PI if i==1 or i==2 else 0.0)
		feet[i].rotation.x=sin(stride)*.46 if moving else 0.0
		feet[i].position.y=.52+(.065*maxf(0,cos(stride)) if moving else 0.0)
