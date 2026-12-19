extends RefCounted

const POND:=7
const WELL:=Vector2(4.85,8.15)
const UNITS_PER_LEVEL:=4
const WATER:=["watered","","","pig_watered","cow_watered","sheep_watered"]
const FEED:=["stored_feed","","","pig_feed_reserve","cow_feed_reserve","sheep_feed_reserve"]
const KINDS:=[0,3,4,5]
const COLORS:=["#66c6dd","#79bfc2","#91b7a3","#a5aa83","#91815d"]
var surfaces:Dictionary={}
var grain:Dictionary={}
var bucket:Node3D
var last_phase:=-1
var last_flags:=-1
var last_room:=-2
var last_grain:=-1

static func capacity(f) -> int:
	return UNITS_PER_LEVEL*f.bucket_level

static func ration(f) -> int:
	return 2 if f.weather==f.WeatherSystem.HOT else 1

static func demand(f,k:int) -> int:
	var count:int=f.flock_size() if k==0 else f.animal_records(k).size()
	return count*ration(f)

static func daily_demand(f) -> int:
	var units:=0 if f.pony_state.is_empty() else ration(f)
	for k in KINDS:
		if available(f,k): units+=demand(f,k)
	return units

static func duck_status(f,drink:bool) -> String:
	if f.flock_size()==0: return "Empty duck house"
	if drink:
		if f.watered: return "Fresh water"
		if f.poured[0]>0: return "%d/%d water"%[f.poured[0],demand(f,0)]
		return "Change water" if f.water_times[0]==-1.0 else "Needs water"
	if f.total_fed()>=f.flock_size(): return "Fed today"
	return "Feed in trough" if f.stored_feed>0 else "Needs feed"

static func available(f,k:int) -> bool:
	match k:
		0: return f.coop_built
		3: return f.pen_built or f.profile!=f.HILLS or not f.pig_data.is_empty()
		4: return f.cow_level>0
		5: return f.sheep_level>0
	return false

static func point(f,k:int,drink:bool) -> Vector2:
	if k==0: return f.station_position(5 if drink else 4)
	if k==3: return f.scene_3d.pig_trough_position(int(drink))
	var center:Vector2=f.COW_SITE if k==4 else f.SHEEP_SITE
	var width:float=5.8+f.cow_level-1 if k==4 else 6.4+f.sheep_level-1
	return center+Vector2((width*.5-.65)*(1 if drink else -1),1.9)

static func nearby(f) -> Vector2i:
	if f.profile==f.LEGACY: return Vector2i(-1,-1)
	if f.inside_home:
		var room:int=f.animal_room
		if room in KINDS:
			for side in [-1,1]:
				if f.home_position.distance_to(Vector2(3*side,2.86))<1.32: return Vector2i(room,int(side>0))
		return Vector2i(-1,-1)
	var p:Vector2=f.player
	if p.distance_squared_to(WELL)<1.36*1.36: return Vector2i(6,1)
	if f.profile==f.HILLS and f.scene_3d.winter_pond.at_bank(f): return Vector2i(POND,1)
	# Pens occupy separate map regions at every construction level.
	var k:=3 if p.x<1 else (0 if p.x<13 else (4 if p.y<18 else 5))
	if available(f,k):
		var water_side:bool=p.x>(-3.8 if k==3 else (8.4 if k==0 else 20.0))
		var reach:=1.26 if k>=4 else 1.06
		if p.distance_squared_to(point(f,k,water_side))<reach*reach: return Vector2i(k,int(water_side))
	return Vector2i(-1,-1)

static func use(f,carrots:=false) -> bool:
	if f.menu>=0 or f.work_index>=0: return false
	var at:=nearby(f)
	if at.x<0: return false
	var before:=0
	if at.y==0: before=f.carrots if carrots else f.feed
	if carrots:
		if at!=Vector2i(3,0): return false
		f.feed_pig_carrots()
	elif at.x==6 or at.x==POND:
		if at.x==POND:
			if f.riding or f.scene_3d.winter_pond.frozen(f): return false
			if f.bucket_water==capacity(f):
				f.notice="Bucket already full."
				return true
		f.bucket_water=capacity(f)
		f.notice="Bucket full: %d | %d per animal"%[f.bucket_water,ration(f)]
	elif at.y==1:
		if f.get(WATER[at.x]):
			f.notice="Water already changed today."
			return true
		var total:=demand(f,at.x)
		if total==0:
			f.notice="No animals here."
			return true
		if f.bucket_water==0:
			f.notice="Fill your bucket at the well or pond." if f.profile==f.HILLS else "Draw water at the well."
			return true
		var prior:int=f.poured[at.x]
		var amount:=mini(f.bucket_water,total-prior)
		var filled:=prior+amount
		f.bucket_water-=amount
		f.poured[at.x]=0 if filled==total else filled
		f.notice="Water %d/%d | Bucket %d/%d"%[filled,total,f.bucket_water,capacity(f)]
		# Completion changes the watered flag. Only the first partial pour
		# needs an explicit refresh while that flag is still false.
		if filled<total:
			if prior==0: f.scene_3d.care_scene.last_phase=-1
		else:
			f.water_times[at.x]=f.day_elapsed
			f.set(WATER[at.x],true)
			if at.x==0:
				f.drunk_hens=f.hens
				f.drunk_chicks=f.chick_ages.size()
				f.drunk_roosters=f.rooster_count
				if f.profile==f.HILLS:
					f.scene_3d.duck_water_until=f.clock+f.scene_3d.Reactions.WATER_RESPONSE
	else:
		match at.x:
			0: f.refill_feeder()
			3: f.refill_pigs()
			4: f.cow_refill()
			5: f.sheep_refill()
	if at.y==1 or before>(f.carrots if carrots else f.feed):
		var target:=WELL
		if f.animal_room>=0: target=Vector2(3 if at.y==1 else -3,2.86)
		elif at.x==POND: target=f.scene_3d.winter_pond.BANK
		elif at.x!=6: target=point(f,at.x,at.y==1)
		f.scene_3d.gestures.play(f,"draw" if at.x in [6,POND] else ("water" if at.y==1 else "feed"),target)
	f.save_progress()
	return true

static func dawn(f) -> void:
	f.bucket_water=0
	f.poured.fill(0)
	for k in KINDS:
		if f.get(WATER[k]): f.water_times[k]=-1.0

static func phase(f,k:int) -> int:
	# -2 is an unused trough, -1 is yesterday's water.
	if f.poured[k]>0: return 0
	if not f.get(WATER[k]): return 4 if f.water_times[k]==-1.0 else -1
	var age:float=f.day_elapsed-maxf(f.water_times[k],0)
	return clampi(int(age*4.0/f.EVENING_AT),0,3)

func well(w) -> void:
	var base:Node3D=w.group(w,Vector3(WELL.x,w.ground_height(WELL),WELL.y))
	base.name="FarmWell"
	w.obstacle_ellipse(WELL,Vector2(.59,.59))
	for layer in 2:
		for i in 12:
			var a:float=(i+layer*.5)*TAU/12
			var stone=w.box(base,Vector3(.5*sin(a),.12+layer*.23,.5*cos(a)),Vector3(.262,.22,.18),["#aa9884","#c7b59d","#b8a896"][(i+layer)%3])
			stone.rotation.y=a
	w.cylinder(base,Vector3(0,.37,0),Vector3(.9,.05,.9),COLORS[0])
	for side in [-1,1]:
		w.box(base,Vector3(side*.53,.92,0),Vector3(.11,1.3,.12),"#885330")
		var roof=w.box(base,Vector3(0,1.59,side*.33),Vector3(1.58,.13,.8),"#638257")
		roof.rotation.x=side*.51
		w.add_snow_cap(roof)
	w.rod(base,Vector3(-.69,1.14,0),Vector3(.77,1.14,0),.064,"#905a37")
	w.rod(base,Vector3(.73,1.15,0),Vector3(.73,.88,0),.038,"#60371f")
	w.rod(base,Vector3(0,1.15,0),Vector3(0,.69,0),.018,"#d4b481")
	w.cylinder(base,Vector3(0,.63,0),Vector3(.32,.23,.32),"#c98747")
	w.batch_static(base,base.get_children())
	bucket=w.group(w.farmer,Vector3(.44,.38,.16))
	w.cylinder(bucket,Vector3.ZERO,Vector3(.31,.28,.31),"#a5693a")
	w.cylinder(bucket,Vector3(0,.14,0),Vector3(.27,.025,.27),COLORS[0])
	for y in [-.09,.09]: w.cylinder(bucket,Vector3(0,y,0),Vector3(.32,.032,.32),"#594537")
	bucket.hide()

func herd_troughs(w,barn,k:int,width:float) -> void:
	last_phase=-1
	last_grain=-1
	var offset:=width*.5-.65
	for side in [-1,1]:
		var p:=Vector3(side*offset,.45,1.9)
		w.obstacle_box(point(w.farm,k,side==1),Vector2(.45,.5))
		w.box(barn,p,Vector3(.82,.035,.92),"#573929")
		if side==1: surfaces[k]=w.box(barn,p+Vector3.UP*.03,Vector3(.75,.03,.85),COLORS[0])
		else: grain[k]=w.ball(barn,p+Vector3.UP*.025,Vector3(.76,.19,.85),"#e5b752")

func update(w) -> void:
	var f=w.farm
	if not w.gestures.pouring and bucket.visible!=(f.bucket_water>0): bucket.visible=f.bucket_water>0
	var stocked:=int(f.cow_feed_reserve>0)+2*int(f.sheep_feed_reserve>0)
	if stocked!=last_grain:
		last_grain=stocked
		for k in grain: grain[k].visible=f.get(FEED[k])>0
	var flags:int=(f.day<<4)+int(f.watered)+2*int(f.pig_watered)+4*int(f.cow_watered)+8*int(f.sheep_watered)
	var step:=int(f.day_elapsed)
	if step==last_phase and flags==last_flags and last_room==f.animal_room: return
	last_phase=step
	last_flags=flags
	last_room=f.animal_room
	for k in KINDS:
		if not available(f,k): continue
		var surface:Node3D=w.water_surface if k==0 else (w.pig_water_mesh if k==3 else surfaces.get(k))
		var grade:=phase(f,k)
		if is_instance_valid(surface):
			surface.visible=grade>=0
			if grade>=0: surface.material_override=w.material(COLORS[grade])
		if k==f.animal_room and is_instance_valid(w.lodgings.water):
			w.lodgings.water.visible=grade>=0
			if grade>=0: w.lodgings.water.material_override=w.material(COLORS[grade])

# Stagger visits so the whole herd does not crowd a single trough.
static func need(t:float,id:int,fed:bool,watered:bool) -> int:
	if fed and watered: return -1
	var tick:=t+id*9.0
	if fmod(tick,36.0)>=9: return -1
	if fed: return 1
	if watered: return 0
	return int(tick/36.0)%2
