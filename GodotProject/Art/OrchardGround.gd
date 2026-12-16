extends RefCounted
const Orchard=preload("res://Content/Halfling/Orchard.gd")
# Fence segments share one static mesh/material batch. The south opening
# connects to the market road and stays open at every expansion level.
static func fence(w,root:Node3D,a:Vector2,b:Vector2) -> void:
	var center:Vector2=(a+b)*.5
	var length:float=a.distance_to(b)
	var horizontal:bool=is_equal_approx(a.y,b.y)
	for h in [.26,.54]:
		w.box(root,Vector3(center.x,h,center.y),Vector3(length,.10,.10) if horizontal else Vector3(.10,.10,length),"#b48a58")
	for i in range(ceili(length/1.5)+1):
		var p:Vector2=a.lerp(b,float(i)/ceili(length/1.5))
		w.box(root,Vector3(p.x,.36,p.y),Vector3(.14,.72,.14),"#896b47")
	w.obstacle_box(center,Vector2(length*.5,.08) if horizontal else Vector2(.08,length*.5))

static func build(w,level:int) -> void:
	if level<1: return
	var root:Node3D=w.group(w)
	root.name="OrchardGround"
	var b:Rect2=Orchard.BOUNDS
	var lo:Vector2=b.position
	var hi:Vector2=b.end
	var entry:Vector2=Orchard.ENTRY
	fence(w,root,lo,Vector2(hi.x,lo.y))
	fence(w,root,lo,Vector2(lo.x,hi.y))
	fence(w,root,Vector2(hi.x,lo.y),hi)
	fence(w,root,Vector2(lo.x,hi.y),entry-Vector2(1.0,0))
	fence(w,root,entry+Vector2(1.0,0),hi)
	w.box(root,Vector3(entry.x,.018,entry.y+.82),Vector3(1.34,.025,1.64),"#daaa6b")
	for slot in Orchard.slots(level):
		var p:Vector2=slot.position
		var disk:Node3D=w.group(root,Vector3(p.x,0,p.y))
		disk.name=slot.id.replace(":","_")
		var at:=Vector3(p.x,0,p.y)
		w.cylinder(root,at+Vector3(0,.028,0),Vector3(1.24,.05,1.24),"#9c7350")
		w.cylinder(root,at+Vector3(0,.057,0),Vector3(.96,.025,.96),"#c69b69")
		w.box(root,at+Vector3(.58,.21,.38),Vector3(.10,.42,.10),"#805637")
		w.box(root,at+Vector3(.58,.40,.38),Vector3(.38,.18,.09),"#d9b469")
	w.batch_static(root,root.get_children())

# Only rebuild the small plant layer on a purchase or delivery, never per frame.
static func refresh_plants(w) -> void:
	var previous:Node3D=w.get_node_or_null("OrchardPlants")
	if is_instance_valid(previous):
		w.remove_child(previous)
		previous.queue_free()
	if w.farm.orchard_level<1 or w.farm.orchard_plants.is_empty(): return
	var root:Node3D=w.group(w)
	root.name="OrchardPlants"
	for slot in Orchard.slots(w.farm.orchard_level):
		var record:Dictionary=w.farm.orchard_plants.get(slot.id,{})
		if record.is_empty(): continue
		var at:=Vector3(slot.position.x,0,slot.position.y)
		if record.delivered_day==0:
			w.box(root,at+Vector3(0,.35,0),Vector3(.09,.70,.09),"#805637")
			w.box(root,at+Vector3(0,.60,0),Vector3(.32,.23,.12),"#d9b469")
		else:
			w.cylinder(root,at+Vector3(0,.29,0),Vector3(.09,.56,.09),"#805637")
			w.ball(root,at+Vector3(-.12,.42,0),Vector3(.30,.16,.20),"#88a85b")
			w.ball(root,at+Vector3(.12,.56,0),Vector3(.30,.17,.22),"#719548")
	w.batch_static(root,root.get_children())
