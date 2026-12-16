extends RefCounted
const WorldFrameState=preload("res://Art/WorldFrameState.gd")
# Poultry poses, state transitions and care animation.
# Retains the existing seeded behavior stream and simulation callbacks.

const Care=preload("res://Systems/WaterCare.gd")
const Reactions=preload("res://Systems/HerdReactions.gd")
const AnimalNavigation=preload("res://Art/AnimalNavigation.gd")

static func reset_bird_pose(world: WorldFrameState, bird: Node3D) -> void:
	var rot:=bird.rotation
	if rot.x!=0.0 or rot.z!=0.0: bird.rotation=Vector3(0,rot.y,0)
	var rig: Dictionary=bird.get_meta("rig",{})
	if rig.is_empty(): return
	var body: Node3D=rig.body
	var head: Node3D=rig.head
	body.position.y=0
	body.rotation=Vector3.ZERO
	head.rotation=Vector3.ZERO
	for wing in rig.wings:
		if wing.rotation!=Vector3.ZERO: wing.rotation=Vector3.ZERO
	for leg in rig.legs:
		if leg.rotation!=Vector3.ZERO: leg.rotation=Vector3.ZERO
	if rig.has("beak"):
		rig.beak.rotation.x=0

static func set_bird_state(world: WorldFrameState, bird: Node3D,state: String,duration: float,target: Vector3=Vector3.ZERO) -> void:
	var farm:Node=world.farm
	bird.set_meta("state",state)
	bird.set_meta("state_start",float(farm.clock))
	bird.set_meta("state_end",float(farm.clock)+duration)
	bird.set_meta("state_target",target)

static func release_nest(world: WorldFrameState, bird: Node3D) -> void:
	if world.nest_visitor==bird:
		world.nest_visitor=null

static func walk_bird(world: WorldFrameState, bird: Node3D,target: Vector3,speed: float,delta: float) -> bool:
	var farm:Node=world.farm
	var planar := Vector3(bird.position.x,0,bird.position.z)
	var difference := target-planar
	if difference.length()<.06:
		bird.position=target
		return true
	var step: Vector3 = AnimalNavigation.animal_step(world,bird,target,speed,delta,false)
	var heading_step := step-planar
	if heading_step.length()>.001: bird.rotation.y=lerp_angle(bird.rotation.y,atan2(heading_step.x,heading_step.z),minf(1.0,delta*10))
	bird.position=step+Vector3(0,absf(sin(float(farm.clock)*19))* .022,0)
	var rig: Dictionary=bird.get_meta("rig")
	for j in range(2):
		rig.legs[j].rotation.x=sin(float(farm.clock)*19+float(j)*PI)*.38
	return step.distance_to(target)<.06

static func yard_target(world: WorldFrameState, kind: int,index: int) -> Vector3:
	var farm:Node=world.farm
	var level: int=farm.coop_level
	var x: float = world.behavior_rng.randf_range(6.7,10.05+float(level-1)*1.12)
	var z: float = world.behavior_rng.randf_range(9.55,10.95+float(level-1)*1.55)
	return Vector3(x,0,z)

static func select_behavior(world: WorldFrameState, bird: Node3D,kind: int,index: int) -> void:
	var choice: float = world.behavior_rng.randf()
	if kind==1 and not world.chickens.is_empty() and choice<.52:
		set_bird_state(world,bird,"follow",world.behavior_rng.randf_range(3.0,7.0))
	elif choice<.24:
		set_bird_state(world,bird,"walk",world.behavior_rng.randf_range(2.5,5.0),yard_target(world,kind,index))
	elif choice<.39:
		set_bird_state(world,bird,"peck",world.behavior_rng.randf_range(1.6,3.8))
	elif choice<.50:
		set_bird_state(world,bird,"scratch",world.behavior_rng.randf_range(2.0,3.8))
	elif choice<.64:
		set_bird_state(world,bird,"preen",world.behavior_rng.randf_range(2.2,4.0))
	elif choice<.75:
		set_bird_state(world,bird,"rest",world.behavior_rng.randf_range(3.0,7.0))
	elif choice<.85 and kind!=1:
		var dust: Vector3 = Vector3(7.5+world.behavior_rng.randf_range(-.27,.27),0,10.45+world.behavior_rng.randf_range(-.18,.18))
		set_bird_state(world,bird,"dust_walk",5.0,dust)
	elif choice<.93:
		set_bird_state(world,bird,"flap",1.3)
	else:
		set_bird_state(world,bird,"idle",world.behavior_rng.randf_range(1.4,4.5))

static func update_natural_bird(world: WorldFrameState, bird: Node3D,kind: int,index: int,delta: float) -> void:
	var scene:Node3D=world
	var farm:Node=world.farm
	var now: float=farm.clock
	var state: String=bird.get_meta("state","idle")
	var end: float=bird.get_meta("state_end",0.0)
	var entry := Vector3(8.1,0,8.48)
	var rig: Dictionary=bird.get_meta("rig")
	var body: Node3D=rig.body
	var head: Node3D=rig.head
	reset_bird_pose(world,bird)
	if kind==0:
		var slot: int=farm.hen_brooding_slot(index)
		if slot>=0:
			release_nest(world,bird)
			bird.show()
			bird.position=scene.brooding_position(slot)
			body.position.y=-.065
			head.rotation.x=.18
			return
	# Day change wakes birds immediately; no animation can delay sleep.
	if int(bird.get_meta("behavior_day",0))!=int(farm.day):
		release_nest(world,bird)
		if not bird.visible:
			bird.position=entry
			bird.remove_meta("nav_end")
		bird.show()
		bird.set_meta("behavior_day",int(farm.day))
		set_bird_state(world,bird,"walk",4.0,yard_target(world,kind,index))
		state="walk"
		end=now+4.0
	if AnimalNavigation.is_called(world,kind,index):
		release_nest(world,bird)
		bird.show()
		set_bird_state(world,bird,"idle",.4)
		walk_bird(world,bird,AnimalNavigation.call_destination(world,kind),1.85,delta)
		return
	if kind==2 and farm.profile!=farm.HILLS and now<float(farm.crow_until):
		bird.show()
		body.position.y=.045
		head.rotation.x=-.5
		rig.beak.rotation.x=sin(now*23)*.23+.24
		for j in range(2):
			rig.wings[j].rotation.z=(1.0 if j==0 else -1.0)*(.65+.45*sin(now*19))
		return
	if float(farm.day_elapsed)>=float(farm.EVENING_AT):
		release_nest(world,bird)
		if state=="sleep":
			bird.hide()
			return
		if state!="return":
			set_bird_state(world,bird,"return",30.0,entry)
		if walk_bird(world,bird,entry,1.3,delta):
			set_bird_state(world,bird,"sleep",999999.0)
			bird.hide()
		return
	bird.show()
	# A hen which has eaten and drunk may lay once per day in the nest.
	if is_instance_valid(world.nest_visitor) and (world.nest_visitor.is_queued_for_deletion() or not world.nest_visitor.visible):
		world.nest_visitor=null
	if kind==0 and not is_instance_valid(world.nest_visitor) and bool(farm.hen_can_lay(index)) and float(farm.day_elapsed)>4.0:
		world.nest_visitor=bird
		set_bird_state(world,bird,"nest_walk",12.0,Vector3(8.1,0,9.18))
		state="nest_walk"
		end=now+12.0
	if state=="nest_walk":
		if walk_bird(world,bird,Vector3(8.1,0,9.18),1.25,delta):
			set_bird_state(world,bird,"nest_lay",2.0)
		elif now>end:
			release_nest(world,bird)
			set_bird_state(world,bird,"idle",1.0)
		return
	if state=="nest_lay":
		body.position.y=-.065
		head.rotation.x=.18
		if now>=end:
			release_nest(world,bird)
			set_bird_state(world,bird,"walk",4.0,yard_target(world,kind,index))
		return
	if world.lodgings.active:
		var record:Dictionary=farm.bird_record(kind,index)
		if world.lodgings.sheltered(farm,kind,record.id,world.visual_season):
			if world.lodgings.napping(now,record.id,farm.animal_is_sick(record)):
				body.position.y=-.065
				head.rotation.x=.18
			return
	if farm.profile!=farm.LEGACY and state!="rest":
		var member:Dictionary=farm.hen_data[index] if kind==0 else (farm.chick_data[index] if kind==1 else farm.rooster_data[index])
		var fed_today:bool=index<(farm.fed if kind==0 else (farm.fed_chicks if kind==1 else farm.fed_roosters))
		var need: int = Care.need(now,member.id,fed_today,farm.watered)
		if need>=0 and not member.get("sick",false):
			if walk_bird(world,bird,Vector3(7 if need==0 else 9.8,0,9.86),.92,delta):
				bird.rotation.y=PI
				head.rotation.x=Reactions.request_pitch(need,now)
			return
	if now>=end or state=="sleep" or state=="return":
		if farm.animal_is_sick(farm.bird_record(kind,index)) and world.behavior_rng.randf()<.75:
			set_bird_state(world,bird,"rest",world.behavior_rng.randf_range(3.0,7.0))
		else: select_behavior(world,bird,kind,index)
		state=str(bird.get_meta("state"))
	var elapsed := now-float(bird.get_meta("state_start",now))
	match state:
		"walk":
			var target: Vector3=bird.get_meta("state_target")
			if walk_bird(world,bird,target,(1.05 if kind!=1 else .85)*(.55 if farm.animal_is_sick(farm.bird_record(kind,index)) else 1.0),delta):
				set_bird_state(world,bird,"idle",world.behavior_rng.randf_range(1.0,2.0))
		"follow":
			if world.chickens.is_empty():
				set_bird_state(world,bird,"idle",1.0)
			else:
				var hen: Node3D=world.chickens[index%world.chickens.size()]
				var target := Vector3(hen.position.x+(.25 if index%2==0 else -.25),0,hen.position.z+.46)
				if bird.position.distance_to(target)>.15:
					walk_bird(world,bird,target,.95,delta)
		"peck":
			head.rotation.x=.15+.85*pow(maxf(0.0,sin(elapsed*TAU*2.7)),2)
			body.rotation.x=.12
		"scratch":
			body.rotation.x=.08*sin(elapsed*12)
			for j in range(2):
				rig.legs[j].rotation.x=.65*maxf(0.0,sin(elapsed*12+float(j)*PI))
			head.rotation.x=.28
		"preen":
			head.rotation.y=.85*sin(elapsed*3.5)
			head.rotation.x=.65+.22*sin(elapsed*8)
			rig.wings[0].rotation.z=.20
			rig.wings[1].rotation.z=-.20
		"rest":
			body.position.y=-.055 if kind!=1 else -.028
			head.rotation.x=.18
			for foot in rig.legs: foot.rotation.x=.65
		"dust_walk":
			var target: Vector3=bird.get_meta("state_target")
			if walk_bird(world,bird,target,1.1,delta):
				set_bird_state(world,bird,"dust",3.7)
		"dust":
			bird.rotation.z=.38*sin(elapsed*5.0)
			body.position.y=-.05
			for j in range(2):
				rig.wings[j].rotation.z=(1.0 if j==0 else -1.0)*(.42+.30*sin(elapsed*13))
				rig.legs[j].rotation.x=.42*sin(elapsed*10+float(j)*PI)
		"flap":
			for j in range(2):
				rig.wings[j].rotation.z=(1.0 if j==0 else -1.0)*(.65+.52*sin(elapsed*19))
			body.position.y=absf(sin(elapsed*19))*.05
		_:
			head.rotation.y=.12*sin(now*2.5+index)
			if farm.profile!=farm.LEGACY and not farm.bird_record(kind,index).sick: Reactions.glance(bird,head,world.farmer.position)
	# One quiet sound at a time for the whole flock.
	if kind!=2 and state!="rest" and world.behavior_rng.randf()<delta*.24:
		if farm.profile!=farm.HILLS: farm.play_flock_voice(bird.position,kind==1)

static func care_owns(world: WorldFrameState, kind: int,index: int) -> bool:
	return world.care_kind==kind and world.care_index==index

static func care_bird(world: WorldFrameState) -> Node3D:
	match world.care_kind:
		0:
			if world.care_index>=0 and world.care_index<world.chickens.size():
				return world.chickens[world.care_index]
		1:
			if world.care_index>=0 and world.care_index<world.chicks.size():
				return world.chicks[world.care_index]
		2:
			if world.care_index>=0 and world.care_index<world.rooster_models.size():
				return world.rooster_models[world.care_index].root
	return null

static func clear_care_visit(world: WorldFrameState) -> void:
	world.care_kind=-1
	world.care_index=-1
	world.care_task=-1
	world.care_phase=0
	world.care_elapsed=0.0

static func update_bird_care(world: WorldFrameState, delta: float) -> void:
	var farm:Node=world.farm
	if delta<=0:
		return
	if world.care_kind<0:
		var visit: Vector3i=farm.next_care_visit()
		if visit.x<0:
			return
		world.care_kind=visit.x
		world.care_index=visit.y
		world.care_task=visit.z
		world.care_phase=0
		world.care_elapsed=0.0
	if world.care_kind==0 and int(farm.hen_brooding_slot(world.care_index))>=0:
		farm.finish_care_visit(world.care_kind,world.care_index,world.care_task)
		clear_care_visit(world)
		return
	var bird: Node3D = care_bird(world)
	if not is_instance_valid(bird):
		clear_care_visit(world)
		return
	if world.outing.members.has(bird): return
	if not bird.visible:
		bird.position=Vector3(8.1,0,8.48)
		bird.remove_meta("nav_end")
		bird.show()
	release_nest(world,bird)
	set_bird_state(world,bird,"idle",1.0)
	reset_bird_pose(world,bird)
	var station := Vector3(7,0,9.25)
	var reach := .40 if world.care_kind==1 else (.62 if world.care_kind==2 else .49)
	var approach: Vector3 = station+Vector3(0,0,reach)
	var exit_at := station+Vector3(.78,0,reach+.43)
	var dt := minf(delta,.05)
	var speed := 1.65 if world.care_kind==1 else 2.25
	world.care_elapsed+=dt
	if world.care_phase==0 or world.care_phase==2:
		var destination := approach if world.care_phase==0 else exit_at
		var planar := Vector3(bird.position.x,0,bird.position.z)
		var heading := destination-planar
		if heading.length()>.02:
			bird.rotation.y=lerp_angle(bird.rotation.y,atan2(heading.x,heading.z),minf(1,dt*12))
		planar=AnimalNavigation.animal_step(world,bird,destination,speed,dt,false)
		bird.position=planar+Vector3(0,absf(sin(world.care_elapsed*19))*.035,0)
		bird.rotation.x=0
		if planar.distance_to(destination)<.025:
			bird.position=destination
			world.care_elapsed=0
			if world.care_phase==2:
				clear_care_visit(world)
			else:
				world.care_phase=1
		return
	bird.position=approach
	bird.rotation.y=PI
	var rig: Dictionary=bird.get_meta("rig")
	rig.head.rotation.x=.15+.85*pow(maxf(0.0,sin(world.care_elapsed*TAU*3.4)),2)
	bird.rotation.x=.16+.18*sin(world.care_elapsed*TAU*3.4)
	if world.care_elapsed>=.95:
		reset_bird_pose(world,bird)
		farm.finish_care_visit(world.care_kind,world.care_index,world.care_task)
		world.care_phase=2
		world.care_elapsed=0.0

