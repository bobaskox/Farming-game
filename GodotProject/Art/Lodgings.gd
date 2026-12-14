extends RefCounted

const STABLE := 6
const SITE := Vector2(11.25,2.7)
const DOOR := SITE+Vector2(0,1.9)
const SPAWN := Vector2(0,2.95)
const TITLES := ["Duck house","","","Mangalitsa shelter","Goat barn","Curlyling barn","Pony stable"]
const WATER := ["watered","","","pig_watered","cow_watered","sheep_watered"]
const FEED := ["stored_feed","","","pig_feed_reserve","cow_feed_reserve","sheep_feed_reserve"]
const WOOD := "#825039"
const HAY := "#ebbd63"
const Pony=preload("res://Art/HillsPony.gd")
const STALL:=Vector2(0,-.8)
var pony: Pony
var room: Node3D
var feed: Node3D
var water: Node3D
var back := -4.0
var residents := []
var temporary := []
var hidden := {}
var last_period := -1
var active := false
var mud: Node3D
var ice: Node3D
var eggs: Array[Node3D]=[]
const BASKET:=Vector2(-1.6,1)
const BROOD:=Vector2(1.6,1)

func stable(w) -> void:
	var barn=w.group(w,Vector3(SITE.x,w.ground_height(SITE),SITE.y))
	barn.name="PonyStable"
	w.obstacle_box(SITE,Vector2(1.82,1.25))
	w.box(barn,Vector3(0,.09,0),Vector3(3.65,.18,2.55),"#ad9074")
	w.box(barn,Vector3(0,1,-1.15),Vector3(3.5,2,.15),WOOD)
	for side in [-1,1]:
		w.box(barn,Vector3(1.66*side,1,0),Vector3(.17,2,2.4),WOOD)
		for i in 7:
			w.box(barn,Vector3(1.28*side,.29+i*.24,1.12),Vector3(.87,.225,.13),"#be804c")
		for x in [.82,1.74]:
			w.box(barn,Vector3(x*side,1,1.19),Vector3(.15,2,.19),WOOD)
		w.ball(barn,Vector3(.99*side,1.61,1.36),Vector3(.19,.28,.19),"#ffcc6d")
		w.ball(barn,Vector3(.92*side,.31,-.34),Vector3(1.16,.41,1.3),HAY)
	w.box(barn,Vector3(0,1.82,1.21),Vector3(3.72,.34,.23),WOOD)
	# Brass horseshoe over the lintel.
	for i in 11:
		var a:=i*.4-.43
		w.ball(barn,Vector3(.18*cos(a),1.9-.18*sin(a),1.36),Vector3(.092,.092,.065),HAY)
	w.ball(barn,Vector3(0,.024,1.95),Vector3(2,.05,1.9),"#ceab79")
	w.batch_static(barn,barn.get_children())
	w.build_turf_roof(barn,3.8,2.65,.94)

func entrance(f) -> int:
	if f.profile!=f.HILLS: return -1
	var p:Vector2=f.player
	if p.distance_to(DOOR)<1: return STABLE
	if f.coop_built and p.distance_to(Vector2(8.1,9.25))<.88: return 0
	if f.pen_built and p.distance_to(Vector2(-3.8,10.33))<1.05: return 3
	for side in [-1,1]:
		var offset:=Vector2(side*1.6,-.55)
		if f.cow_level>0 and p.distance_to(f.COW_SITE+offset)<1: return 4
		if f.sheep_level>0 and p.distance_to(f.SHEEP_SITE+offset)<1: return 5
	return -1

func build(w,k:int) -> void:
	var f=w.farm
	var capacity:int=[f.coop_capacity(),0,0,f.pig_capacity(),f.cow_capacity(),f.sheep_capacity(),1][k]
	back=-maxf(3.6,ceilf(capacity/4.0)*1.78-.3)
	if k==0: back-=1.8
	room=w.group(w,w.HomeInterior.ORIGIN)
	var depth:=3.7-back
	var mid:=(3.7+back)*.5
	for i in 20:
		w.box(room,Vector3((i-9.5)*.49,-.07,mid),Vector3(.484,.14,depth),["#ba8052","#cd925f","#b77a4e"][i%3])
	for i in 8:
		w.box(room,Vector3(0,.15+i*.3,back),Vector3(9.8,.29,.16),"#aa6944")
	for x in [-4.8,-2.4,0,2.4,4.8]:
		w.box(room,Vector3(x,1.25,back+.12),Vector3(.19,2.5,.19),WOOD)
	for s in [-1,1]:
		w.box(room,Vector3(s*4.85,.54,mid),Vector3(.18,1.08,depth),WOOD)
		w.box(room,Vector3(s*2.99,.23,3.63),Vector3(3.74,.46,.17),WOOD)
		w.box(room,Vector3(s*1.2,1.4,back+.14),Vector3(1.39,1.19,.13),WOOD)
		for i in [-1,1]:
			w.box(room,Vector3(s*1.2+i*.3,1.4,back+.23),Vector3(.53,.96,.08),"#ffcf78")
		w.box(room,Vector3(3.55*s,.33,back+.56),Vector3(1.45,.66,.85),HAY)
		for x in [-.41,.41]:
			w.box(room,Vector3(3.55*s+x,.34,back+.56),Vector3(.08,.69,.88),WOOD)
	w.box(room,Vector3(0,.022,3.1),Vector3(2.2,.044,1.06),"#618775")
	for i in capacity:
		var p:=bed(i,k)
		w.ball(room,p+Vector3.UP*.03,Vector3(1.68,.105,1.47),HAY)
		w.ball(room,p+Vector3.UP*.055,Vector3(1.38,.066,1.2),"#cb9249")
	if k!=STABLE:
		for x in [-3,3]:
			w.box(room,Vector3(x,.24,2.86),Vector3(1.9,.48,.85),WOOD)
	if k==0:
		for center in [BASKET,BROOD]:
			var p:=Vector3(center.x,0,center.y)
			w.ball(room,p+Vector3.UP*.13,Vector3(1.39,.26,1.02),HAY)
			w.ball(room,p+Vector3.UP*.21,Vector3(1.16,.19,.85),"#93603d" if center==BASKET else "#387875")
			for i in 6:
				var pos:=p+Vector3((i%3-1)*.295,.45,(floorf(i/3.0)-.5)*.32)
				var holder:Node3D=w.group(room,pos)
				w.ball(holder,Vector3.ZERO,Vector3(.25,.36,.25),"#fff0d6" if center==BASKET else "#78d8c8")
				if center==BROOD:
					for side in [-1,1]:
						w.ball(holder,Vector3(.062*side,.093,.076),Vector3.ONE*.064,"#386967")
				eggs.append(holder)
	w.batch_static(room,room.get_children())
	if k==STABLE and not f.pony_state.is_empty():
		pony=Pony.new()
		pony.build(w,room,bed(0,k))
		if f.saddle and f.PonyCare.GROWTH==f.pony_state.growth: pony.saddle_up(w)
	if k!=STABLE:
		feed=w.ball(room,Vector3(-3,.5,2.86),Vector3(1.74,.2,.7),HAY)
		water=w.box(room,Vector3(3,.49,2.86),Vector3(1.72,.04,.68),"#76c9d4")

func bed(i:int,k:int) -> Vector3:
	if k==STABLE: return Vector3(STALL.x,0,STALL.y)
	return Vector3([-3.45,-1.42,1.42,3.45][i%4],0,1.03-floorf(i/4.0)*1.78-(1.8 if k==0 else 0.0))

func move_local(p:Vector2,step:Vector2) -> Vector2:
	var next:=(p+step).clamp(Vector2(-4.45,back+1.32),Vector2(4.45,3.2))
	if is_instance_valid(feed) and absf(absf(next.x)-3)<1.17 and next.y>2.19: return p
	if pony!=null:
		var offset:=next-STALL
		var radius:=.82*pony.root.scale.x
		if offset.length_squared()<radius*radius:
			return STALL+offset.normalized()*radius if offset!=Vector2.ZERO else p
	return next

# The same rigs are drawn in the room. Restore pasture coordinates before
# simulation so pathfinding and saved records never see interior coordinates.
func restore(w) -> void:
	var f=w.farm
	var all_inside:bool=f.day_elapsed>=f.EVENING_AT or f.weather==w.WeatherSystem.RAINY
	var period:= -2 if all_inside else (int(f.day_elapsed/24)%3 if w.visual_season==3 else -1)
	active=period!=-1
	# Restore visibility only on transitions. Toggling a whole rig every frame
	# sends redundant visibility changes to all of its mesh instances.
	if period!=last_period:
		for node in hidden:
			if is_instance_valid(node): node.visible=hidden[node]
		hidden.clear()
		last_period=period
	for item in temporary:
		if is_instance_valid(item[0]):
			item[0].transform=item[1]

	temporary.clear()
	residents.clear()

func sheltered(f,kind:int,id:int,season:int) -> bool:
	if f.profile!=f.HILLS or (kind==3 and not f.pen_built): return false
	if f.day_elapsed>=f.EVENING_AT or f.weather==f.WeatherSystem.RAINY: return true
	return season==3 and (id+int(f.day_elapsed/24))%3==0

func napping(clock:float,id:int,sick:bool) -> bool:
	return fposmod(clock+id*13.7,64.0)<(24.0 if sick else 5.0)

func display(w) -> void:
	var f=w.farm
	var k:int=f.animal_room
	if k<0 and is_instance_valid(room):
		room.hide()
		room.queue_free()
		room=null
		pony=null
		eggs.clear()
		feed=null
		water=null
	if k>=0 and not is_instance_valid(room): build(w,k)
	if k==STABLE and pony!=null: pony.update(f.pony_state.growth,f.clock)
	if k==0:
		for i in eggs.size():
			eggs[i].visible=i%6<(f.nest_eggs-f.fertile_eggs if i<6 else f.fertile_eggs+f.incubating.size())
	if k>=0 and k!=STABLE:
		feed.visible=f.get(FEED[k])>0
		water.visible=f.Care.phase(f,k)>=0
	if not active: return
	for kind in 6:
		var house:=0 if kind<3 else kind
		if house==3 and not f.pen_built: continue
		var stock:Array=f.animal_records(kind)
		for i in stock.size():
			if last_period>=0 and (int(stock[i].id)+last_period)%3!=0: continue
			var animal:Node3D=w.animal_node(kind,i)
			if not is_instance_valid(animal): continue
			if not hidden.has(animal): hidden[animal]=animal.visible
			if animal.visible!=(k==house): animal.visible=k==house
			if k==house:
				temporary.append([animal,animal.transform])
				var p:=bed(residents.size(),k)
				animal.position=w.HomeInterior.ORIGIN+p
				animal.rotation=Vector3(0,-signf(p.x)*.42,0)
				residents.append([kind,i,Vector2(p.x,p.z)])

func nearest(f) -> Vector2i:
	var result:=Vector2i(-1,-1)
	var distance:float=f.PET_RANGE
	for r in residents:
		var d:float=f.home_position.distance_to(r[2])
		if d<=distance:
			distance=d
			result=Vector2i(r[0],r[1])
	return result

func at_basket(f) -> bool:
	return f.animal_room==0 and f.home_position.distance_to(BASKET)<1.02

func action(f) -> String:
	var p:Vector2=f.home_position
	if at_basket(f): return "Pick up egg" if f.nest_eggs>f.fertile_eggs else "Empty nest"
	if f.animal_room==0 and p.distance_to(BROOD)<1.02:
		if f.fertile_eggs>0: return "Incubate"
		return "Brooding" if f.incubating.size()>0 else "Empty nest"
	if p.distance_to(SPAWN)<1.02: return "Leave"
	if f.animal_room==STABLE and pony!=null and p.distance_to(STALL)<1.55: return "Pet"
	if f.animal_room!=STABLE:
		if p.distance_to(Vector2(-3,2.86))<1.32: return "Add feed"
		if p.distance_to(Vector2(3,2.86))<1.32: return "Fill water"
		var target:=nearest(f)
		if f.mode!=f.PET_MODE and f.Products.ready(f,target):
			return "Milk" if target.x==4 else ("Brush" if f.profile==f.HILLS else "Shear")
		if target.x>=0: return "Pet"
	return ""

func use(f) -> void:
	var k:int=f.animal_room
	match action(f):
		"Leave": f.leave_home()
		"Pick up egg": f.collect_eggs()
		"Incubate": f.start_incubation()
		"Milk","Brush","Shear": f.collect_nearby()
		"Pet":
			if k==STABLE:
				f.PonyCare.act(f,2)
				return
			var pair:=nearest(f)
			f.pet_animal(pair.x,pair.y)
		"Add feed","Fill water": f.Care.use(f)
