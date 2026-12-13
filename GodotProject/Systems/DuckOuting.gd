extends RefCounted

# One family per outing on the small pond. The yard navmesh stops at GATE.
const GATE:=Vector3(6.6,0,10.18)
const BANK:=Vector3(3.54,0,8.55)
const ENTRY:=Vector3(2.94,.075,8.55)
var members:Dictionary={}
var leader:=-1
var last_slot:=-1
var returning:=false
var swim_time:=0.0
var swimming:=false
var retry:=0.0
var gate_delay:=0.0
var next_rank:=0

func eligible(w,k:int,i:int) -> bool:
	var f=w.farm
	var record:Dictionary=f.bird_record(k,i)
	if w.visual_season==3 and w.lodgings.sheltered(f,k,record.id,3): return false
	if f.animal_is_sick(record) or record.get("for_sale",false) or w.is_called(k,i) or w.care_owns(k,i): return false
	if k==0 and (f.hen_brooding_slot(i)>=0 or f.hen_can_lay(i) or w.animal_node(k,i)==w.nest_visitor): return false
	return true

func join_trip(w,k:int,i:int) -> void:
	var bird:Node3D=w.animal_node(k,i)
	members[bird]={"id":w.farm.bird_record(k,i).id,"kind":k,"index":i,"rank":members.size(),"stage":0}
	w.set_bird_state(bird,"idle",1.0)

func start(w,slot:int) -> void:
	var f=w.farm
	for n in f.hens:
		var i:int=(n+slot)%f.hens
		if not eligible(w,0,i): continue
		leader=f.hen_data[i].id
		join_trip(w,0,i)
		# Purchased birds and older saves have no recorded mother.
		for known in [true,false]:
			for j in f.chick_data.size():
				var parent:int=f.chick_data[j].get("mother_id",-1)
				if (parent==leader if known else parent<0 or f.hen_index_by_id(parent)<0) and eligible(w,1,j):
					join_trip(w,1,j)
					if members.size()==3: return
		break
	if members.size()<2:
		for i in f.rooster_count:
			if eligible(w,2,i):
				join_trip(w,2,i)
				if leader<0: leader=f.rooster_data[i].id
				break

func update(w,dt:float) -> void:
	var f=w.farm
	var t:float=f.day_elapsed
	var slot:int=f.day*3+int(t/46)
	var closed:bool=(w.visual_season==3 and f.pond_open_day!=f.day) or f.weather==f.WeatherSystem.RAINY or t>=f.EVENING_AT or not f.coop_built
	if members.is_empty():
		if closed or slot==last_slot or t<9 or fmod(t,46)>22 or f.clock<retry: return
		retry=f.clock+.65
		start(w,slot)
		if members.is_empty(): return
		last_slot=slot
		gate_delay=0
		next_rank=0
		returning=false
		swimming=false
		swim_time=0
	gate_delay=maxf(0,gate_delay-dt)
	var ready:=true
	if closed or slot!=last_slot or fmod(t,46)>35: returning=true
	for bird in members.keys():
		var m:Dictionary=members[bird]
		var records:Array=f.animal_records(m.kind)
		if not is_instance_valid(bird) or m.index>=records.size() or records[m.index].id!=m.id or w.animal_node(m.kind,m.index)!=bird:
			members.erase(bird)
			returning=true
			continue
		if not eligible(w,m.kind,m.index): returning=true
		if m.stage<3: ready=false
	if ready and not returning:
		swimming=true
		swim_time+=dt
	if returning: swimming=false
	for bird in members.keys():
		advance(w,bird,members[bird],dt)
	if members.is_empty(): leader=-1

func advance(w,bird:Node3D,m:Dictionary,dt:float) -> void:
	w.reset_bird_pose(bird)
	var rank:int=m.rank
	var stage:int=m.stage
	if stage==0:
		if returning:
			members.erase(bird)
		elif rank!=next_rank or gate_delay>0:
			w.walk_bird(bird,GATE+Vector3(.58*rank,0,0),1.42,dt)
		elif w.walk_bird(bird,GATE,1.42,dt):
			gate_delay=.44
			next_rank+=1
			m.stage=1
		return
	var angle:float=swim_time*.78-rank*1.22
	var afloat:=Vector3(2.1+.84*cos(angle),.073+.008*sin(angle*5),8.55+.62*sin(angle))
	var target:Vector3
	if returning:
		target=GATE if stage==1 else (BANK if stage==2 else ENTRY)
	elif stage==1: target=BANK
	elif stage==2: target=ENTRY
	else: target=afloat
	var diff:=target-bird.position
	var speed:=1.52 if stage!=3 else 1.1
	bird.position=bird.position.move_toward(target,speed*dt)
	if diff.length_squared()>.000001:
		bird.rotation.y=lerp_angle(bird.rotation.y,atan2(diff.x,diff.z),minf(dt*12,1))
	if stage==3:
		bird.rotation.z=.05*sin(angle*4)
	else:
		var rig:Dictionary=bird.get_meta("rig")
		for i in 2: rig.legs[i].rotation.x=sin(float(w.farm.clock)*19+i*PI)*.38
	if bird.position.distance_to(target)<.025:
		if returning:
			m.stage-=1
			if m.stage==0: members.erase(bird)
		elif stage<3: m.stage+=1
