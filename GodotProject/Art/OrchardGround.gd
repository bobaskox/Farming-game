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
	# The book stands beside the entry rather than blocking its walking lane.
	var book_at:=Vector3(22.0,0,4.35)
	w.box(root,book_at+Vector3(0,.35,0),Vector3(.14,.70,.14),"#805637")
	w.box(root,book_at+Vector3(0,.72,0),Vector3(.52,.09,.38),"#795a3c")
	w.box(root,book_at+Vector3(0,.79,0),Vector3(.43,.055,.30),"#f3e5b9")
	w.box(root,book_at+Vector3(0,.83,0),Vector3(.024,.012,.27),"#997e51")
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

# Only rebuild the small plant layer when care, growth or season changes, never per frame.
const Seasons=preload("res://Systems/SeasonSystem.gd")
const Models=preload("res://Art/OrchardModels.gd")
static func refresh_plants(w) -> void:
	var previous:Node3D=w.get_node_or_null("OrchardPlants")
	var season:=Seasons.season(w.farm.day)
	var slots:=Orchard.slots(w.farm.orchard_level)
	var keys:=PackedStringArray()
	for slot in slots:
		var record:Dictionary=w.farm.orchard_plants.get(slot.id,{})
		if not record.is_empty(): keys.append(Models.visual_key(slot,record,season))
	var signature:String="|".join(keys)
	if is_instance_valid(previous):
		if previous.get_meta("visual_signature","")==signature: return
		w.remove_child(previous)
		previous.queue_free()
	if keys.is_empty(): return
	var root:Node3D=w.group(w)
	root.name="OrchardPlants"
	root.set_meta("visual_signature",signature)
	for slot in slots:
		var record:Dictionary=w.farm.orchard_plants.get(slot.id,{})
		if not record.is_empty(): Models.draw(w,root,slot,record,season)
	w.batch_static(root,root.get_children(),true)
