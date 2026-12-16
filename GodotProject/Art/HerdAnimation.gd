extends RefCounted
const WorldFrameState=preload("res://Art/WorldFrameState.gd")
# Pig, cattle and sheep behavior and animation; visual state belongs to the world.
# Retain distance throttling, motion, care callbacks and stable animal identity.

const Care=preload("res://Systems/WaterCare.gd")
const Reactions=preload("res://Systems/HerdReactions.gd")
const WeatherSystem=preload("res://Systems/WeatherSystem.gd")
const AnimalNavigation=preload("res://Art/AnimalNavigation.gd")

static func remove_pig(world: WorldFrameState, index: int) -> void:
	if index<0 or index>=world.pigs.size(): return
	clear_pig_feed_visit(world)
	var model: Dictionary=world.pigs[index]
	world.pigs.remove_at(index)
	var root: Node3D=model.root
	root.hide()
	root.queue_free()

static func clear_pig_feed_visit(world: WorldFrameState) -> void:
	world.pig_visitor=-1
	world.pig_eat_elapsed=0.0

static func pig_walk(world: WorldFrameState, model: Dictionary,target: Vector3,speed: float,delta: float) -> bool:
	var farm:Node=world.farm
	var root: Node3D=model.root
	var planar := Vector3(root.position.x,0,root.position.z)
	var difference := target-planar
	if difference.length()<.05:
		root.position=target
		return true
	var step: Vector3 = AnimalNavigation.animal_step(world,root,target,speed,delta,true)
	var heading_step := step-planar
	if heading_step.length()>.001: root.rotation.y=lerp_angle(root.rotation.y,atan2(heading_step.x,heading_step.z),minf(1.0,delta*8))
	root.position=step
	for j in range(4):
		model.feet[j].rotation.x=sin(float(farm.clock)*12.0+float(j%2)*PI+float(j/2)*PI)*.43
	return root.position.distance_to(target)<.05

static func pig_sleep_position(world: WorldFrameState, index: int) -> Vector3:
	var farm:Node=world.farm
	if not farm.pen_built: return world.pig_pen_center+Vector3(0,0,-world.pig_pen_depth+.90)
	# Positions use the same dimensions as the shelters, with room for adult bodies.
	if index<4:
		return world.pig_pen_center+Vector3(-1.65+float(index)*1.10,0,-world.pig_pen_depth+1.23)
	var shelter_index := mini(int(farm.pig_pen_level)-2,int((index-4)/6))
	var slot := (index-4)%6
	return Vector3(world.pig_pen_center.x-2.0+(-.52 if slot%2==0 else .52),0,14.1+float(maxi(0,shelter_index))*3.2+(-.50+float(slot/2)*.85))

static func update_pigs(world: WorldFrameState, elapsed: float) -> void:
	var scene:Node3D=world
	var farm:Node=world.farm
	var frozen: bool = world.visual_season==3
	if farm.pen_built and is_instance_valid(world.lodgings.mud):
		world.lodgings.ice.visible=frozen
		world.lodgings.mud.visible=not frozen
		var size:=1.22 if world.visual_season==2 and farm.weather==WeatherSystem.RAINY else (1.09 if world.visual_season==0 else 1.0)
		world.lodgings.mud.scale=Vector3(size,1,size)
	while world.pigs.size()<farm.pig_data.size():
		world.pigs.append(scene.build_pig(world.pigs.size()))
	while world.pigs.size()>farm.pig_data.size():
		remove_pig(world,world.pigs.size()-1)
	var trough_state: Array[int]=[int(farm.pig_feed_reserve),int(farm.pig_watered),int(farm.manure_ready>0),int(farm.truffles_ready>0),int(farm.pig_feeder_capacity()),int(farm.pig_feeder_level)]
	if trough_state!=world.pig_trough_state:
		world.pig_trough_state=trough_state
		world.pig_feed_mesh.visible=int(farm.pig_feed_reserve)>0
		if farm.profile==farm.LEGACY: world.pig_water_mesh.visible=bool(farm.pig_watered)
		world.pig_product_display.visible=int(farm.manure_ready)>0
		world.pig_truffle_display.visible=int(farm.truffles_ready)>0
		if is_instance_valid(world.pig_hopper_fill):
			var fill := float(farm.pig_feed_reserve)/float(farm.pig_feeder_capacity())
			world.pig_hopper_fill.visible=fill>0
			world.pig_hopper_fill.scale.y=(.51 if int(farm.pig_feeder_level)==2 else .78)*maxf(.02,fill)
			world.pig_hopper_fill.position.y=(.85 if int(farm.pig_feeder_level)==2 else 1.30)*(.15+.3*fill)
	if world.pig_visitor<0: world.pig_visitor=int(farm.next_hungry_pig())
	for i in range(world.pigs.size()):
		var model: Dictionary=world.pigs[i]
		var root: Node3D=model.root
		var body: Node3D=model.body
		var head: Node3D=model.head
		var record: Dictionary=farm.pig_data[i]
		var delta: float = elapsed if i==world.pig_visitor else pasture_step(world,model,record.id,elapsed)
		if delta<0: continue
		if i==world.pig_visitor: model.pending_step=0.0
		var growth: int=record.growth
		var appearance:int=growth
		if model.get("appearance",-1)!=appearance:
			model.appearance=appearance
			var maturity:=clampf(float(growth)/float(farm.PIG_GROWTH),0,1)
			root.scale=Vector3.ONE*lerpf(1.0,1.6,maturity)
			if farm.profile==farm.HILLS:
				head.scale=Vector3.ONE*lerpf(1.16,1.0,maturity)
		if model.has("dirt"):
			var fade:=clampf((float(model.clean_at)-float(farm.clock))/5,0,1)
			model.dirt.visible=fade>0
			model.dirt.scale=Vector3.ONE*maxf(.001,fade)
		if frozen and model.state=="mud": model.state="rest"
		if int(record.pregnancy)>0:
			body.scale=Vector3(1.12,1.04,1.0)
		else:
			body.scale=Vector3.ONE
		farm.play_pig_voice(root.position,growth<int(farm.PIG_GROWTH))
		body.position.y=.31
		body.rotation=Vector3.ZERO
		head.rotation=Vector3.ZERO
		root.rotation.z=0
		for foot in model.feet: foot.rotation.x=0
		model.tail.rotation.z=sin(float(farm.clock)*5.0+float(i))*.18
		if i==world.pig_visitor:
			var approach: Vector3 = world.pig_feed_at+Vector3(0,0,.57+.15*float(growth)/float(farm.PIG_GROWTH))
			if pig_walk(world,model,approach,1.15,delta):
				root.rotation.y=PI
				head.rotation.x=.25+.45*absf(sin(float(farm.clock)*9.0))
				world.pig_eat_elapsed+=delta
				if world.pig_eat_elapsed>=1.15:
					farm.finish_pig_feed(i)
					clear_pig_feed_visit(world)
			continue
		if world.lodgings.active and world.lodgings.sheltered(farm,3,record.id,world.visual_season):
			var rest:bool=farm.day_elapsed>=farm.EVENING_AT or world.lodgings.napping(farm.clock,record.id,farm.animal_is_sick(record))
			if rest:
				body.position.y=.19
				head.rotation.x=.15
				for foot in model.feet: foot.rotation.x=.75
			continue
		if AnimalNavigation.is_called(world,3,i):
			pig_walk(world,model,AnimalNavigation.call_destination(world,3),1.65,delta)
			continue
		if float(farm.day_elapsed)>=float(farm.EVENING_AT):
			var bed: Vector3 = pig_sleep_position(world,i)
			if pig_walk(world,model,bed,.95,delta):
				root.position.y=.12 if farm.pen_built else .04
				root.rotation.y=0.0
				body.position.y=.19
				head.rotation.x=.15
				root.rotation.z=.18 if i%2==0 else -.18
				for foot in model.feet: foot.rotation.x=.75
			continue
		var now: float=farm.clock
		if farm.profile!=farm.LEGACY and not farm.animal_is_sick(record):
			var need: int = Care.need(now,record.id,record.fed,farm.pig_watered)
			if need>=0:
				if pig_walk(world,model,(world.pig_feed_at if need==0 else world.pig_water_at)+Vector3(0,0,.7),.76,delta):
					root.rotation.y=PI
					head.rotation.x=Reactions.request_pitch(need,now)
				continue
		if now>=float(model.until):
			var choice: float = world.behavior_rng.randf()
			if farm.animal_is_sick(record): choice=.62 if choice<.75 else .1
			model.state="walk" if choice<.31 else ("root" if choice<.53 else ("rest" if choice<.70 else ("mud" if not frozen and choice<(.94 if world.visual_season==1 else .84) else ("play" if growth<int(farm.PIG_GROWTH) else "social"))))
			model.until=now+world.behavior_rng.randf_range(3.0,7.0)
			if not farm.pen_built and model.state in ["root","mud","social"]: model.state="walk"
			model.target=world.pig_pen_center+Vector3(world.behavior_rng.randf_range(-minf(1.4,world.pig_pen_width-.55),minf(2.35,world.pig_pen_width-.55)),0,world.behavior_rng.randf_range(-world.pig_pen_depth+1.45 if not farm.pen_built else -world.pig_pen_depth+2.2,world.pig_pen_depth-.7))
		# Piglets recognize their actual mother by persistent id.
		if growth<int(farm.PIG_GROWTH) and int(record.mother_id)>=0 and str(model.state)=="walk":
			for j in range(world.pigs.size()):
				if int(farm.pig_data[j].id)==int(record.mother_id):
					var mother: Node3D=world.pigs[j].root
					if mother.position.distance_to(root.position)>1.0:
						var target := mother.position+Vector3(.5*float(i%2),0,.65)
						target.x=clampf(target.x,world.pig_pen_center.x-2.35,world.pig_pen_center.x+2.35)
						target.z=clampf(target.z,world.pig_pen_center.z-world.pig_pen_depth+.7,world.pig_pen_center.z+world.pig_pen_depth-.7)
						pig_walk(world,model,target,1.0,delta)
						model.state="follow"
					break
		match str(model.state):
			"follow":
				model.state="walk"
			"play":
				var target: Vector3=model.target
				pig_walk(world,model,target,1.45,delta)
				body.position.y=.31+absf(sin(now*10))*.07
			"social":
				var other: int = (i+1)%world.pigs.size()
				# A sow sometimes walks over to one of her own young and nuzzles it.
				if not bool(record.male) and growth>=int(farm.PIG_GROWTH):
					for j in range(world.pigs.size()):
						if int(farm.pig_data[j].mother_id)==int(record.id) and int(farm.pig_data[j].growth)<int(farm.PIG_GROWTH):
							other=j
							break
				if other!=i:
					var companion: Node3D=world.pigs[other].root
					var near := companion.position+Vector3(.85,0,0)
					near.x=clampf(near.x,world.pig_pen_center.x-2.35,world.pig_pen_center.x+2.35)
					near.z=clampf(near.z,world.pig_pen_center.z-world.pig_pen_depth+.7,world.pig_pen_center.z+world.pig_pen_depth-.7)
					if pig_walk(world,model,near,.70,delta):
						body.position.y=.20
						head.rotation.x=.24+.12*sin(now*5)
			"walk":
				var target: Vector3=model.target
				pig_walk(world,model,target,.45 if farm.animal_is_sick(record) else .85,delta)
			"root":
				if pig_walk(world,model,world.pig_search_at+Vector3(0,0,.55),.85,delta):
					head.rotation.x=.45+.24*sin(now*7)
					head.rotation.y=.18*sin(now*5)
			"rest":
				body.position.y=.19
				for foot in model.feet: foot.rotation.x=.70
			"mud":
				if pig_walk(world,model,world.pig_mud_at,.95,delta):
					if not model.has("dirt"):
						model.dirt=scene.group(body,Vector3(0,-.055,0))
						for s in [-1,1]:
							scene.ball(model.dirt,Vector3(.24*s,0,.03),Vector3(.16,.18,.32),"#79513c")
					model.clean_at=now+14
					body.position.y=.19
					root.rotation.z=.52*sin(now*4)
					body.position.y=.19+.04*absf(sin(now*4))
					head.rotation.x=.18
			_:
				head.rotation.y=.10*sin(now*2)
				if farm.profile!=farm.LEGACY and not record.sick: Reactions.glance(root,head,world.farmer.position)

static func herd_wander_target(world: WorldFrameState, center: Vector3,index: int,count: int,half_width: float,phase: float,max_columns: int) -> Vector3:
	# Spread animals across the available yard instead of a common circular route.
	var columns := mini(max_columns,maxi(1,count))
	var rows := maxi(1,ceili(float(count)/float(columns)))
	var x := lerpf(-half_width,half_width,float(index%columns+.5)/float(columns))
	var z := lerpf(-.55,2.7,float(index/columns+.5)/float(rows))
	return center+Vector3(clampf(x+cos(phase)*.34,-half_width,half_width),0,clampf(z+sin(phase)*.30,-.75,2.8))

static func herd_foot_pose(cycle: float,leg: int,amplitude: float,lift: float) -> Vector2:
	var phase: float=fposmod(cycle+float(leg)*.25,1.0)
	const STANCE := .64
	if phase<STANCE:
		return Vector2(lerpf(-amplitude,amplitude,phase/STANCE),0.0)
	var u: float=(phase-STANCE)/(1.0-STANCE)
	return Vector2(lerpf(amplitude,-amplitude,smoothstep(0.0,1.0,u)),sin(u*PI)*lift)

static func herd_animate(world: WorldFrameState, model: Dictionary,target: Vector3,speed: float,delta: float,allowed: bool,called: bool,id: int,is_cow: bool,sick:=false,need:=-1) -> void:
	var farm:Node=world.farm
	var clock:float=farm.clock
	var profile:int=farm.profile
	var resting:=0.0
	if profile==farm.HILLS:
		var nap:bool=not called and (farm.day_elapsed>=farm.EVENING_AT or world.lodgings.napping(clock,id,sick))
		if nap: allowed=false
		resting=move_toward(float(model.get("rest",0)),1.0 if nap else 0.0,delta*2)
		model.rest=resting
	var root: Node3D=model.root
	var before: Vector3=root.position
	var motion: Vector3=target-before
	var distance: float=motion.length()
	if allowed and distance>.10 and delta>0.0:
		var heading: float=atan2(motion.x,motion.z)
		root.rotation.y=rotate_toward(root.rotation.y,heading,delta*(3.8 if is_cow else 5.0))
		var error: float=absf(angle_difference(root.rotation.y,heading))
		# Turn before advancing, avoiding the sideways skating of the old gait.
		if error<.55:
			var taper: float=clampf(distance/.30,.25,1.0)
			root.position=root.position.move_toward(target,delta*speed*taper*cos(error))
	var moved: float=before.distance_to(root.position)
	var step_length: float=(.64 if is_cow else .46)*root.scale.x
	model.gait=fposmod(float(model.gait)+moved/maxf(.05,step_length),1.0)
	var desired: float=clampf(moved/maxf(.001,delta*speed),0.0,1.0) if delta>0.0 else 0.0
	model.gait_blend=move_toward(float(model.gait_blend),desired,delta*5.0)
	# Rest/graze in staggered intervals, without changing feed/water counters.
	var rest_phase: float=fposmod(clock+float(id)*1.71,11.0)
	var graze: bool=allowed and not called and moved<.0005 and rest_phase>4.0 and rest_phase<8.5
	model.grazing=move_toward(float(model.grazing),1.0 if graze else 0.0,delta*1.5)
	var blend: float=model.gait_blend
	var cycle: float=model.gait
	var pitch: float=float(model.grazing)*(.42 if is_cow else .48)+sin(cycle*TAU)*.045*blend
	model.head_pitch=move_toward(float(model.head_pitch),pitch,delta*2.4)
	if root.position.distance_squared_to(world.farmer.position)>=196.0 and world.cosmetic_frame!=id%4 and delta>0.0: return
	var body: Node3D=model.body
	# Standing legs retain their last neutral pose. Always refresh after a
	# step, a change in resting height, or an explicit scene refresh.
	if blend!=0.0 or delta<=0.0 or model.get("posed_rest",-1.0)!=resting:
		model.posed_rest=resting if blend==0.0 else -1.0
		var bob: float=(.012 if is_cow else .017)*sin(cycle*TAU*2.0)*blend
		body.position.y=bob-resting*(.29 if is_cow else .18)
		var hip: float=.68 if is_cow else .45
		var length: float=.675 if is_cow else .43
		for j in range(4):
			var leg: Node3D=model.legs[j]
			var pose: Vector2=herd_foot_pose(cycle,j,.26 if is_cow else .31,.065 if is_cow else .060)
			var swing: float=lerpf(pose.x*blend,.96,resting)
			leg.rotation.x=swing
			# Compensate for the shortened vertical leg during rotation, and for
			# body bob, so planted hooves do not bounce in the air.
			leg.position.y=hip-body.position.y-length*(1.0-cos(swing))+pose.y*blend
	var head: Node3D=model.head
	head.rotation.x=float(model.head_pitch)+sin(clock*3.0+id)*.025*float(model.grazing)
	head.rotation.y=sin(clock*.75+id)*.10*(1.0-blend)*(1.0-float(model.grazing))
	if allowed and not called and not sick and resting<.1 and profile!=farm.LEGACY:
		if need>=0 and distance<=.10:
			var facing:=PI*.5 if need==1 else -PI*.5
			root.rotation.y=rotate_toward(root.rotation.y,facing,delta*4)
			head.rotation.x=Reactions.request_pitch(need,clock)
		elif need<0 and blend<.2 and model.grazing<.1:
			Reactions.glance(root,head,world.farmer.position)
	var tail: Node3D=model.tail
	tail.rotation.z=sin(clock*1.8+id)*(.10+.07*blend)

static func pasture_step(world: WorldFrameState, model:Dictionary,id:int,elapsed:float) -> float:
	var farm:Node=world.farm
	var pending:float=model.get("pending_step",0.0)
	if elapsed>0 and elapsed<.05 and world.cosmetic_frame!=id%4 and farm.called_id!=id and not world.lodgings.active and model.has("pending_step"):
		var at:Vector3=model.root.position
		if at.distance_squared_to(world.farmer.position)>144 and not world.camera.is_position_in_frustum(at):
			model.pending_step=pending+elapsed
			return -1
	model.pending_step=0.0
	return pending+elapsed if elapsed>0 else 0.0

static func update_cow_models(world: WorldFrameState, elapsed: float) -> void:
	var scene:Node3D=world
	var farm:Node=world.farm
	if farm.cow_data.is_empty() and world.cow_models.is_empty(): return
	var days:int=farm.LivestockRules.SPECIES[farm.dairy_species].growth
	var records: Array=farm.cow_data
	var count:=records.size()
	var at:Vector2=farm.COW_SITE
	var center:=Vector3(at.x,0,at.y)
	var half_width:=(5.8+float(farm.cow_level-1))*.5-.7
	var hills:bool=farm.profile==farm.HILLS
	var legacy:bool=farm.profile==farm.LEGACY
	var clock:float=farm.clock
	var daytime:bool=farm.day_elapsed<farm.EVENING_AT
	var watered:bool=farm.cow_watered
	var active := {}
	for i in range(count):
		var record: Dictionary=records[i]
		var id: int=record.id
		active[id]=true
		if not world.cow_models.has(id):
			world.cow_models[id]=scene.build_cow_model(record)
			var new_root: Node3D=world.cow_models[id].root
			new_root.position=center+Vector3(-1.5+float(i%4),0,-.3+float(i/4)*1.0)
		var model: Dictionary=world.cow_models[id]
		var root: Node3D=model.root
		var delta: float = pasture_step(world,model,id,elapsed)
		if delta<0: continue
		var grown: bool=int(record.growth)>=days
		if hills: root.position.y=0.0
		var appearance:int=int(record.growth)*2+int(record.male)
		if model.get("appearance",-1)!=appearance:
			model.appearance=appearance
			root.scale=Vector3.ONE*lerpf(.53,1.0,minf(1.0,float(record.growth)/days))*(1.12 if grown and bool(record.male) else 1.0)
			if hills:
				var maturity:=clampf(float(record.growth)/days,0,1)
				model.head.scale=Vector3.ONE*lerpf(1.23,1.0,maturity)
				model.horns.scale=Vector3(1,.26,.26).lerp(Vector3.ONE*(1.12 if record.male else .75),maturity)
				if model.has("beard"): model.beard.visible=grown
			model.udder.visible=grown and not bool(record.male)
		if world.lodgings.active and world.lodgings.sheltered(farm,4,id,world.visual_season):
			if farm.animal_room==4:
				herd_animate(world,model,model.root.position,0,delta,false,false,id,true,bool(record.get("sick",false)))
			continue
		var phase := floorf((clock+float(id)*1.71)/8.5)*2.399+float(id)*2.399
		var target: Vector3 = herd_wander_target(world,center,i,count,half_width,phase,4)
		var need: int = -1
		if not legacy and not record.sick:
			need=Care.need(clock,id,record.fed,watered)
			if need>=0:
				var station:=Care.point(farm,4,need==1)
				target=Vector3(station.x+(1.12 if need==0 else -1.12),0,station.y)
		var called: bool=AnimalNavigation.is_called(world,4,i)
		if called:
			var call: Vector2=farm.call_target
			target=Vector3(clampf(call.x,at.x-2.2,at.x+2.2),0,clampf(call.y,at.y-.8,at.y+3.0))
		var allowed: bool=daytime or called
		herd_animate(world,model,target,.32 if bool(record.get("sick",false)) else .66,delta,allowed,called,id,true,bool(record.get("sick",false)),need)
		if hills:
			var hop:=0.0
			if not grown and allowed and not record.get("sick",false) and model.gait_blend>.3:
				var t:=fposmod(clock+id*1.71,4.2)/.42
				if t<1: hop=.64*t*(1.0-t)
			root.position.y=hop
	for id in world.cow_models.keys():
		if not active.has(id):
			var root: Node3D=world.cow_models[id].root
			root.hide()
			root.queue_free()
			world.cow_models.erase(id)

static func update_sheep_models(world: WorldFrameState, elapsed: float) -> void:
	var scene:Node3D=world
	var farm:Node=world.farm
	if farm.sheep_data.is_empty() and world.sheep_models.is_empty(): return
	var records: Array=farm.sheep_data
	var count:=records.size()
	var at:Vector2=farm.SHEEP_SITE
	var center:=Vector3(at.x,0,at.y)
	var half_width:=(6.4+float(farm.sheep_level-1))*.5-.6
	var hills:bool=farm.profile==farm.HILLS
	var legacy:bool=farm.profile==farm.LEGACY
	var clock:float=farm.clock
	var daytime:bool=farm.day_elapsed<farm.EVENING_AT
	var watered:bool=farm.sheep_watered
	var active := {}
	for i in range(count):
		var record: Dictionary=records[i]
		var id: int=record.id
		active[id]=true
		if not world.sheep_models.has(id):
			world.sheep_models[id]=scene.build_sheep_model(record)
			var new_root: Node3D=world.sheep_models[id].root
			new_root.position=center+Vector3(-1.9+float(i%5)*.8,0,-.2+float(i/5)*.65)
		var model: Dictionary=world.sheep_models[id]
		var root: Node3D=model.root
		var delta: float = pasture_step(world,model,id,elapsed)
		if delta<0: continue
		var grown: bool=int(record.growth)>=6
		var appearance:int=(int(record.growth)*2+int(record.male))*4+int(record.wool_days)
		if model.get("appearance",-1)!=appearance:
			model.appearance=appearance
			if not hills: root.scale=Vector3.ONE*lerpf(.52,1.0,float(record.growth)/6.0)*(1.08 if grown and bool(record.male) else 1.0)
			var stage: int=int(record.wool_days)
			if hills:
				root.scale=Vector3.ONE*lerpf(.57,1.0,float(record.growth)/6.0)
				model.head.scale=Vector3.ONE*lerpf(1.15,1.0,float(record.growth)/6.0)
				if model.has("horns"): model.horns.visible=grown
				model.fleece.scale=Vector3.ONE*lerpf(.91,1.0,stage/3.0)
			else:
				model.fleece.visible=stage>0
				model.fleece.scale=Vector3.ONE*[.40,.63,.82,1.0][stage]
		if world.lodgings.active and world.lodgings.sheltered(farm,5,id,world.visual_season):
			if farm.animal_room==5:
				herd_animate(world,model,model.root.position,0,delta,false,false,id,false,bool(record.get("sick",false)))
			continue
		var phase := floorf((clock+float(id)*1.37)/7.0)*2.399+float(id)*2.399
		var target: Vector3 = herd_wander_target(world,center,i,count,half_width,phase,6)
		var need: int = -1
		if not legacy and not record.sick:
			need=Care.need(clock,id,record.fed,watered)
			if need>=0:
				var station:=Care.point(farm,5,need==1)
				target=Vector3(station.x+(1.12 if need==0 else -1.12),0,station.y)
		var called: bool=AnimalNavigation.is_called(world,5,i)
		if called:
			var call: Vector2=farm.call_target
			target=Vector3(clampf(call.x,at.x-2.4,at.x+2.4),0,clampf(call.y,at.y-.8,at.y+3.0))
		var allowed: bool=daytime or called
		herd_animate(world,model,target,.32 if bool(record.get("sick",false)) else .72,delta,allowed,called,id,false,bool(record.get("sick",false)),need)
	for id in world.sheep_models.keys():
		if not active.has(id):
			var root: Node3D=world.sheep_models[id].root
			root.hide()
			root.queue_free()
			world.sheep_models.erase(id)

