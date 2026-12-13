extends RefCounted

const GROWTH := preload("res://Systems/SeasonSystem.gd").DAYS_PER_SEASON
const COAT := "#b76840"
const MANE := "#593831"
const SOCK := "#fff0ce"
var root: Node3D
var head: Node3D
var tail: Node3D
var loved_until := -1.0
var age_day := -1

func build(w,parent:Node3D,at:Vector3) -> void:
	root=w.group(parent,at+Vector3.UP*.075)
	root.name="HillsPony"
	root.rotation.y=-.42
	w.ball(root,Vector3(0,.64,-.09),Vector3(.68,.68,1.1),COAT)
	w.ball(root,Vector3(0,.78,.26),Vector3(.48,.75,.49),"#be7349").rotation.x=.38
	for side in [-1,1]:
		for z in [-.39,.24]:
			var foot:=Vector3(.195*side,0,z)
			w.cylinder(root,foot+Vector3.UP*.32,Vector3(.168,.48,.176),COAT)
			w.cylinder(root,foot+Vector3.UP*.16,Vector3(.17,.14,.18),SOCK)
			w.ball(root,foot+Vector3(0,.067,.025),Vector3(.196,.14,.23),"#483737")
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
		var growth:=clampf(float(day-1)/GROWTH,0,1)
		root.scale=Vector3.ONE*lerpf(.65,1.0,growth)
		head.scale=Vector3.ONE*lerpf(1.13,1.0,growth)
	var affection:=clampf((loved_until-clock)/2.0,0,1)
	head.rotation.x=.066*sin(clock*1.7)+.42*sin(affection*TAU)
	tail.rotation.z=(.19+.52*affection)*sin(clock*3.2)
