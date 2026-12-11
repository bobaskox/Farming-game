extends RefCounted
# Prototype grid, independent of visuals. One cell = half a world unit.
const Motion = preload("res://Systems/GroundMotion.gd")
const CELL := .5
const GRID_MIN := -4.0
const GRID_COUNT := 16
const RADIUS := .23
const IDS := ["wardrobe","chair","side_table"]
const DEFS := {
	"wardrobe":{"name":"Wardrobe","size":Vector2i(3,2),"room":"Bedroom"},
	"chair":{"name":"Armchair","size":Vector2i(3,3),"room":"Living Room"},
	"side_table":{"name":"Plant table","size":Vector2i(2,2),"room":"Living Room"}
}
# Initial coordinates use local top-left cells. Footprints conservatively enclose the models.
static func defaults() -> Dictionary:
	return {
		"wardrobe":{"cell":Vector2i(4,1),"rotation":0},
		"chair":{"cell":Vector2i(12,11),"rotation":0},
		"side_table":{"cell":Vector2i(13,9),"rotation":0}
	}

static func size_of(id: String, pose: Dictionary) -> Vector2i:
	var size: Vector2i=DEFS[id].size
	return Vector2i(size.y,size.x) if int(pose.rotation)%2==1 else size

static func rect_of(id: String, pose: Dictionary) -> Rect2:
	var size:=Vector2(size_of(id,pose))*CELL
	return Rect2(Vector2(pose.cell)*CELL+Vector2.ONE*GRID_MIN,size)

static func obstacle(id: String, pose: Dictionary) -> Dictionary:
	var rect:=rect_of(id,pose)
	return {"center":rect.get_center(),"half":rect.size*.5,"ellipse":false,"delivery":false}

static func room_rect(room: String) -> Rect2:
	match room:
		"Bedroom": return Rect2(-3.75,-3.75,3.5,3.5)
		"Kitchen": return Rect2(.25,-3.75,3.5,3.5)
		_: return Rect2(-3.75,.25,7.5,3.5)

static func solid_rect(o: Dictionary) -> Rect2:
	var center: Vector2=o.center
	var half: Vector2=o.half
	return Rect2(center-half,half*2)

static func free_at(at: Vector2, solids: Array) -> bool:
	if not Rect2(-3.65,-3.65,7.3,7.3).has_point(at): return false
	for o in solids:
		if Motion.obstacle_clearance(at,o,RADIUS)<0.0: return false
	return true

static func collision_list(fixed: Array, layout: Dictionary) -> Array:
	var result:=fixed.duplicate()
	for id in IDS:
		result.append(obstacle(id,layout[id]))
	return result

# A quarter-unit flood fill checks access through actual walking geometry.
# Require the entrance, bed, both doorways and player's current position
# to remain in a single connected component.
static func connected(solids: Array, player: Vector2, anchors: Array) -> bool:
	const STEP := .25
	var start:=Vector2i((player/STEP).round())
	if not free_at(player,solids): return false
	var todo: Array[Vector2i]=[]
	var seen: Dictionary={}
	for x in range(-1,2):
		for z in range(-1,2):
			var c:=start+Vector2i(x,z)
			var p:=Vector2(c)*STEP
			if player.distance_to(p)>.36 or not free_at(p,solids): continue
			if not Motion.can_step(solids,player,p,RADIUS,func(): return 1): continue
			seen[c]=true
			todo.append(c)
	var index:=0
	while index<todo.size():
		var c:=todo[index]
		index+=1
		var point:=Vector2(c)*STEP
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n: Vector2i=c+delta
			if seen.has(n): continue
			var p:=Vector2(n)*STEP
			if not free_at(p,solids) or not free_at((point+p)*.5,solids): continue
			seen[n]=true
			todo.append(n)
	for anchor in anchors:
		var reached:=false
		for c in seen:
			if (Vector2(c)*STEP).distance_to(Vector2(anchor))<=.36:
				reached=true
				break
		if not reached: return false
	return true

static func reason(id: String, pose: Dictionary, layout: Dictionary, fixed: Array, player: Vector2, anchors: Array) -> String:
	if not DEFS.has(id) or not pose.get("cell") is Vector2i or not pose.get("rotation") is int: return "Unknown furniture"
	if int(pose.rotation)<0 or int(pose.rotation)>3: return "Invalid rotation"
	var rect:=rect_of(id,pose)
	var fits:=false
	for room in ["Bedroom","Kitchen","Living Room"]:
		if room_rect(room).encloses(rect): fits=true
	if not fits: return "Keep furniture inside a room"
	# Doorway approaches and exit must remain clear even if another route exists.
	for point in anchors:
		if rect.grow(.35).has_point(Vector2(point)): return "Keep doors and bed access clear"
	if rect.grow(RADIUS).has_point(player): return "Move away from the hobbit"
	for o in fixed:
		if rect.intersects(solid_rect(o)): return "Blocked by a wall or fixed furniture"
	for other in IDS:
		if other!=id and rect.intersects(rect_of(other,layout[other])): return "Another piece of furniture is here"
	var proposed:=layout.duplicate(true)
	proposed[id]=pose.duplicate(true)
	if not connected(collision_list(fixed,proposed),player,anchors): return "Keep all rooms and the exit reachable"
	return ""
