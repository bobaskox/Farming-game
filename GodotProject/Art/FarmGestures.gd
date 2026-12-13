extends RefCounted

# Presentation only. Gameplay commits each transaction before starting a gesture.
const LENGTH={"milk":1.35,"fleece":1.12,"feed":.84,"water":.91,"draw":.86,"egg":.64,"pickup":.64,"pet":.82}
var action:=""
var start:=0.0
var room:=-1
var origin:=Vector2.ZERO
var direction:=Vector2.ZERO
var props:Dictionary={}
var shown:Node3D
var pouring:=false

func build(w) -> void:
	var hand:Node3D=w.arms[1]
	var brush=w.group(hand,Vector3(0,-.34,.04))
	if w.farm.profile==w.farm.HILLS:
		w.box(brush,Vector3.ZERO,Vector3(.22,.11,.08),"#925334")
		w.box(brush,Vector3(0,-.075,0),Vector3(.2,.07,.07),"#efc477")
	else:
		for side in [-1,1]:
			w.rod(brush,Vector3(side*.06,.10,0),Vector3(-side*.045,-.16,0),.021,"#adbcb6")
	var pail=w.group(w.farmer,Vector3(.19,.16,.51))
	w.cylinder(pail,Vector3.ZERO,Vector3(.33,.29,.33),"#995a33")
	for y in [-.09,.12]: w.cylinder(pail,Vector3(0,y,0),Vector3(.35,.03,.35),"#556360")
	w.cylinder(pail,Vector3(0,.15,0),Vector3(.30,.015,.30),"#fff5d7")
	var grain=w.group(hand,Vector3(0,-.34,.06))
	w.ball(grain,Vector3.ZERO,Vector3(.32,.33,.32),"#c39057")
	w.cylinder(grain,Vector3(0,.115,0),Vector3(.25,.05,.25),"#f3c561")
	var egg=w.ball(hand,Vector3(0,-.33,.06),Vector3(.14,.20,.14),"#fff3d4")
	props={"milk":pail,"fleece":brush,"feed":grain,"egg":egg}
	for prop in props.values(): prop.hide()

func play(f,key:String,at:Vector2) -> void:
	if f.profile==f.LEGACY: return
	if shown and shown!=props.get(key): shown.hide()
	shown=props.get(key)
	action=key
	start=f.clock
	room=f.animal_room
	origin=f.home_position if room>=0 else f.player
	direction=at-origin

func put_down(w) -> void:
	if not pouring: return
	var bucket:Node3D=w.care_scene.bucket
	bucket.position=Vector3(.44,.38,.16)
	bucket.rotation.x=0
	bucket.visible=w.farm.bucket_water>0
	pouring=false

func update(w) -> void:
	var f=w.farm
	var t:float=(f.clock-start)/LENGTH[action]
	var pos:Vector2=f.home_position if room>=0 else f.player
	var moved:=pos.distance_squared_to(origin)
	if t>=1 or t<0 or f.work_index>=0 or room!=f.animal_room or f.inside_home!=(room>=0) or moved>=.04:
		put_down(w)
		if shown: shown.hide()
		shown=null
		action=""
		return
	if action not in ["water","draw"]: put_down(w)
	var blend:=smoothstep(0,.23,t)*(1-smoothstep(.72,1,t))*(1-smoothstep(0,.04,moved))
	var wave:=sin(TAU*3*t)
	if direction.length_squared()>.001:
		w.farmer.rotation.y=lerp_angle(w.heading,atan2(direction.x,direction.y),blend)
	var bend:=.36
	var left:=.46
	var right:=1.15
	match action:
		"milk":
			bend=.68
			left=1.0+.21*wave
			right=1.0-.21*wave
		"fleece","pet":
			right=1.32+.31*wave
			w.arms[1].rotation.z+=.28*blend*sin(t*TAU*2)
		"feed","water","draw":
			left=1.19
			right=1.28+.32*sin(t*PI)
			w.arms[1].rotation.z+=.48*blend
			if action!="feed":
				var bucket:Node3D=w.care_scene.bucket
				pouring=true
				bucket.show()
				bucket.position=Vector3(.44,.38,.16).lerp(Vector3(.19,.63,.54),blend)
				bucket.rotation.x=blend*(.12 if action=="draw" else 1.16)
		_:
			bend=.91
			right=1.02+.53*t
	w.torso.rotation.x=bend*blend
	w.torso.position.y-=.14*blend
	w.arms[0].rotation.x=-left*blend
	w.arms[1].rotation.x=-right*blend
	if shown:
		shown.visible=t>(.43 if action=="egg" else .09) and t<.93
