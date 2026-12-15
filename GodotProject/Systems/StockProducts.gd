extends RefCounted

const ITEMS=["manure_ready","truffles_ready","cow_manure_ready","sheep_manure_ready"]

static func pile(w,barn,kind:int):
	var root=w.group(barn,Vector3(-1.06,.08,2.54))
	w.manure_piles[kind]=root
	w.ball(root,Vector3(0,.08,0),Vector3(.51,.19,.38),"#795034")
	w.ball(root,Vector3(-.06,.18,0),Vector3(.31,.18,.27),"#986642")
	w.rod(root,Vector3(-.17,.17,0),Vector3(.1,.24,.1),.018,"#e2bc73")

static func ground(f) -> bool:
	var w=f.scene_3d
	var nearest:float=.98
	var slot:=-1
	var nodes=[w.pig_product_display,w.pig_truffle_display,w.manure_piles.get(4),w.manure_piles.get(5)]
	for i in nodes.size():
		if not is_instance_valid(nodes[i]) or f.get(ITEMS[i])<=0: continue
		var p:Vector3=nodes[i].global_position
		var d:float=f.player.distance_to(Vector2(p.x,p.z))
		if d<nearest:
			nearest=d
			slot=i
	if slot<0: return false
	var item:="truffles" if slot==1 else "manure"
	var n:=mini(f.get(ITEMS[slot]),f.bag_room(item))
	if n<=0:
		f.notice="Backpack full."
		return true
	f.stock.locations.bag[item]+=n
	f.set(ITEMS[slot],f.get(ITEMS[slot])-n)
	nodes[slot].visible=f.get(ITEMS[slot])>0
	var place:Vector3=nodes[slot].global_position
	w.gestures.play(f,"pickup",Vector2(place.x,place.z))
	f.notice="Collected %d %s." % [n,"truffles" if slot==1 else "fertilizer"]
	f.save_progress()
	return true

static func ready(f,target:Vector2i) -> bool:
	if target.x not in [4,5]: return false
	var r:Dictionary=f.animal_records(target.x)[target.y]
	if f.animal_is_sick(r): return false
	if target.x==4: return not r.male and r.milk_ready>0 and f.LivestockRules.adult(f.dairy_species,r)
	return r.wool_days>=f.LivestockRules.SPECIES.sheep.wool_days and f.LivestockRules.adult("sheep",r)

static func nearest(f) -> Vector2i:
	var result:=Vector2i(-1,-1)
	var distance:float=f.PET_RANGE
	for kind in [4,5]:
		for i in f.animal_records(kind).size():
			var node:Node3D=f.scene_3d.animal_node(kind,i)
			if not is_instance_valid(node) or not node.visible: continue
			var d:float=f.player.distance_to(Vector2(node.position.x,node.position.z))
			if d<=distance:
				distance=d
				result=Vector2i(kind,i)
	return result

static func use(f) -> bool:
	if f.profile==f.LEGACY or f.menu>=0 or f.work_index>=0 or f.home_edit: return false
	if f.inside_home and f.animal_room<0: return false
	if not f.inside_home and ground(f): return true
	var target:Vector2i=f.scene_3d.lodgings.nearest(f) if f.inside_home else nearest(f)
	if not ready(f,target): return false
	var before:int=f.milk if target.x==4 else f.wool
	if target.x==4: f.collect_cow_milk(target.y)
	else: f.shear_sheep(target.y)
	if before<(f.milk if target.x==4 else f.wool):
		f.gesture_at_animal("milk" if target.x==4 else "fleece",target.x,target.y)
	return true
