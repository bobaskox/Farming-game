extends RefCounted

# Only pose existing joints. Hunger, thirst and affection remain simulation state.
const WATER_RESPONSE:=.8

static func duck_water(w,remaining:float) -> void:
	if w.farm.inside_home: return
	var bird:Node3D
	if not w.chickens.is_empty(): bird=w.chickens[0]
	elif not w.rooster_models.is_empty(): bird=w.rooster_models[0].root
	elif not w.chicks.is_empty(): bird=w.chicks[0]
	if not is_instance_valid(bird) or not bird.visible: return
	var rig:Dictionary=bird.get_meta("rig",{})
	if rig.is_empty(): return
	var amount:=sin(PI*clampf(remaining/WATER_RESPONSE,0.0,1.0))
	rig.head.rotation.x=lerpf(rig.head.rotation.x,.68,amount)

static func request_pitch(need:int,t:float) -> float:
	if need==0:
		# Two short nudges, followed by a pause.
		var beat:=fposmod(t,1.8)
		return .13+.42*sin(PI*fposmod(beat,.37)/.37) if beat<.74 else .13
	# Lower the muzzle, then look up from the empty water bowl.
	return .16+.36*cos(t*2.7)

static func glance(root:Node3D,head:Node3D,player:Vector3) -> void:
	var v:=player-root.position
	var d:=v.length_squared()
	if d<.04 or d>=6.25: return
	var yaw:=angle_difference(root.rotation.y,atan2(v.x,v.z))
	if absf(yaw)>1.95: return
	var blend:=(1.0-smoothstep(1.7,2.5,sqrt(d)))*(1.0-smoothstep(1.35,1.95,absf(yaw)))
	head.rotation.y=lerpf(head.rotation.y,clampf(yaw,-.66,.66),blend)
	head.rotation.x=lerpf(head.rotation.x,-.14,blend)

static func affection(w) -> void:
	var f=w.farm
	var k:int=f.pet_kind
	var i:int=f.pet_fx
	if i<0 or f.clock>=f.pet_until: return
	var records:Array=f.animal_records(k)
	if i>=records.size() or records[i].id!=f.pet_actor_id: return
	var root:Node3D=w.animal_node(k,i)
	if not is_instance_valid(root) or not root.visible: return
	var t:float=2.0+f.clock-f.pet_until
	var amount:=smoothstep(0,.24,t)*(1.0-smoothstep(1.15,2.0,t))
	var sick:bool=f.animal_is_sick(records[i])
	if sick: amount*=.35
	var model:Dictionary
	if k<3: model=root.get_meta("rig",{})
	elif k==3: model=w.pigs[i]
	elif k==4: model=w.cow_models[f.pet_actor_id]
	else: model=w.sheep_models[f.pet_actor_id]
	if model.is_empty(): return
	var head:Node3D=model.head
	head.rotation.x=lerpf(head.rotation.x,-.29+.09*cos(t*7),amount)
	head.rotation.y=lerpf(head.rotation.y,.28*sin(t*5),amount)
	if sick: return
	if k<3:
		for j in 2:
			var wing:Node3D=model.wings[j]
			wing.rotation.z=lerpf(wing.rotation.z,(1 if j==0 else -1)*(.35+.25*sin(18*t)),amount)
	else:
		var tail:Node3D=model.tail
		tail.rotation.z=lerpf(tail.rotation.z,.52*sin(t*(17 if k==3 else 11)),amount)
