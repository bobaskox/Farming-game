extends RefCounted
# Prototype grid, independent of visuals. One cell = half a world unit.
const Motion = preload("res://Systems/GroundMotion.gd")
const CELL := .5
const GRID_MIN := -4.0
const GRID_COUNT := 16
const RADIUS := .23
const SPAWN := Vector2(0,2.85)
const EXIT := Vector2(0,3.55)
const BED_ACCESS := Vector2(-2.7,-1.7)
const ACCESS_POINTS := [SPAWN,EXIT,BED_ACCESS,Vector2(-2,.65),Vector2(-2,-.65),Vector2(2,.65),Vector2(2,-.65)]
# One source of truth for both rendering and saved-layout validation.
const WALLS := [
	[Vector2(0,-4),Vector2(8.22,.22),1.7],
	[Vector2(-4,0),Vector2(.22,8),.68],
	[Vector2(4,0),Vector2(.22,8),.68],
	[Vector2(-2.4,4),Vector2(3.2,.22),.35],
	[Vector2(2.4,4),Vector2(3.2,.22),.35],
	[Vector2(0,-2),Vector2(.20,4),1.05],
	[Vector2(-3.35,0),Vector2(1.3,.20),.85],
	[Vector2(0,0),Vector2(2.65,.20),.85],
	[Vector2(3.35,0),Vector2(1.3,.20),.85]
]
const FIXTURES := {
	"bed":[Vector2(-2.7,-3.0),Vector2(1.35,1.65)],
	"kitchen":[Vector2(2,-3.5),Vector2(3.4,.65)],
	"hearth":[Vector2(-3.3,1.45),Vector2(1.05,1.15)]
}
const STARTER_IDS := ["wardrobe","chair","side_table"]
const SHOP_IDS := ["dresser","nightstand","bookshelf","stool","crate","plant"]
const IDS := STARTER_IDS + SHOP_IDS
const DEFS := {
	"wardrobe":{"name":"Wardrobe","size":Vector2i(3,2),"room":"Bedroom"},
	"chair":{"name":"Armchair","size":Vector2i(3,3),"room":"Living Room"},
	"side_table":{"name":"Plant table","size":Vector2i(2,2),"room":"Living Room"},
	"dresser":{"name":"Dresser","size":Vector2i(2,2),"room":"Bedroom","price":80},
	"nightstand":{"name":"Nightstand","size":Vector2i(1,1),"room":"Bedroom","price":35},
	"bookshelf":{"name":"Bookshelf","size":Vector2i(2,2),"room":"Living Room","price":100},
	"stool":{"name":"Wooden stool","size":Vector2i(1,1),"room":"Kitchen","price":25},
	"crate":{"name":"Wooden chest","size":Vector2i(2,1),"room":"Kitchen","price":45},
	"plant":{"name":"Potted plant","size":Vector2i(1,1),"room":"Living Room","price":30}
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
	for i in range(EXTRA_ROOMS.size()):
		if EXTRA_ROOMS[i]==room:
			return Rect2(-3.75 if i%2==0 else 1.0,4.25+float(floori(float(i)/2.0))*4.0,2.75,3.5)
	match room:
		"Bedroom": return Rect2(-3.75,-3.75,3.5,3.5)
		"Kitchen": return Rect2(.25,-3.75,3.5,3.5)
		_: return Rect2(-3.75,.25,7.5,3.5)

static func solid_rect(o: Dictionary) -> Rect2:
	var center: Vector2=o.center
	var half: Vector2=o.half
	return Rect2(center-half,half*2)

static func free_at(at: Vector2, solids: Array, level: int=1) -> bool:
	if not Rect2(-3.65,-3.65,7.3,7.3+4.0*float(level-1)).has_point(at): return false
	for o in solids:
		if Motion.obstacle_clearance(at,o,RADIUS)<0.0: return false
	return true

static func collision_list(fixed: Array, layout: Dictionary) -> Array:
	var result:=fixed.duplicate()
	for id in owned_ids(layout):
		result.append(obstacle(id,layout[id]))
	return result

# A quarter-unit flood fill checks access through actual walking geometry.
# Require the entrance, bed, both doorways and player's current position
# to remain in a single connected component.
static func connected(solids: Array, player: Vector2, anchors: Array, level: int=1) -> bool:
	const STEP := .25
	var start:=Vector2i((player/STEP).round())
	if not free_at(player,solids,level): return false
	var todo: Array[Vector2i]=[]
	var seen: Dictionary={}
	for x in range(-1,2):
		for z in range(-1,2):
			var c:=start+Vector2i(x,z)
			var p:=Vector2(c)*STEP
			if player.distance_to(p)>.36 or not free_at(p,solids,level): continue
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
			if not free_at(p,solids,level) or not free_at((point+p)*.5,solids,level): continue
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

static func reason(id: String, pose: Dictionary, layout: Dictionary, fixed: Array, player: Vector2, anchors: Array, check_routes: bool=true, level: int=1) -> String:
	if not DEFS.has(id) or not pose.get("cell") is Vector2i or not pose.get("rotation") is int: return "Unknown furniture"
	if int(pose.rotation)<0 or int(pose.rotation)>3: return "Invalid rotation"
	var rect:=rect_of(id,pose)
	var fits:=false
	for room in room_names(level):
		if room_rect(room).encloses(rect): fits=true
	if not fits: return "Keep furniture inside a room"
	# Doorway approaches and exit must remain clear even if another route exists.
	for point in anchors:
		if rect.grow(.35).has_point(Vector2(point)): return "Keep doors and bed access clear"
	if rect.grow(RADIUS).has_point(player): return "Move away from the halfling"
	for o in fixed:
		if rect.intersects(solid_rect(o)): return "Blocked by a wall or fixed furniture"
	for other in owned_ids(layout):
		if other!=id and rect.intersects(rect_of(other,layout[other])): return "Another piece of furniture is here"
	if not check_routes: return ""
	var proposed:=layout.duplicate(true)
	proposed[id]=pose.duplicate(true)
	if not connected(collision_list(fixed,proposed),player,anchors,level): return "Keep all rooms and the exit reachable"
	return ""

static func fixed_obstacles(level: int=1) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	for wall in walls_for_level(level):
		result.append({"center":wall[0],"half":wall[1]*.5,"ellipse":false,"delivery":false})
	for id in FIXTURES:
		var fixture: Array=FIXTURES[id]
		result.append({"center":fixture[0],"half":fixture[1]*.5,"ellipse":false,"delivery":false})
	for fixture in extra_fixtures(level):
		result.append({"center":fixture.center,"half":fixture.size*.5,"ellipse":false,"delivery":false})
	return result

# Last two successful floor plans per level cover the current and previous
# save during furniture edits. Only geometry is reusable, never file validity.
static var _verified_plans := {}

# Strict schema check before accessing any untrusted saved coordinates.
static func valid_layout(value: Variant, level: int=1) -> bool:
	if level<1 or level>4: return false
	if not value is Dictionary or value.size()<STARTER_IDS.size() or value.size()>IDS.size(): return false
	for id in STARTER_IDS:
		if not value.has(id): return false
	for id in value:
		if id not in IDS: return false
		var pose: Variant=value.get(id)
		if not pose is Dictionary or pose.size()!=2: return false
		if not pose.get("cell") is Vector2i or not pose.get("rotation") is int: return false
		var cell: Vector2i=pose.cell
		if cell.x<0 or cell.y<0 or cell.x>=GRID_COUNT or cell.y>=grid_depth(level): return false
		if int(pose.rotation)<0 or int(pose.rotation)>3: return false
	var plans: Array=_verified_plans.get(level,[])
	for plan in plans:
		if plan==value: return true
	var fixed:=fixed_obstacles(level)
	var anchors:=access_points(level)
	for id in owned_ids(value):
		if not reason(id,value[id],value,fixed,SPAWN,anchors,false,level).is_empty(): return false
	if not connected(collision_list(fixed,value),SPAWN,anchors,level): return false
	# Editing a nested pose in place must invalidate the match.
	plans.append(value.duplicate(true))
	if plans.size()>2: plans.pop_front()
	_verified_plans[level]=plans
	return true

static func owned_ids(layout: Dictionary) -> Array[String]:
	var result: Array[String]=[]
	for id in IDS:
		if layout.has(id): result.append(id)
	return result

# A purchased piece appears immediately in a safe free cell. No hidden stock,
# delivery queue, backpack space or time advance is involved.
static func find_purchase_pose(id: String, layout: Dictionary, level: int=1) -> Dictionary:
	if id not in SHOP_IDS or layout.has(id): return {}
	var fixed:=fixed_obstacles(level)
	var rooms: Array=[DEFS[id].room]
	for room in room_names(level):
		if room not in rooms: rooms.append(room)
	for room in rooms:
		var bounds:=room_rect(room)
		for rotation in [0,1]:
			for z in range(grid_depth(level)):
				for x in range(GRID_COUNT):
					var pose: Dictionary={"cell":Vector2i(x,z),"rotation":rotation}
					if not bounds.encloses(rect_of(id,pose)): continue
					if not reason(id,pose,layout,fixed,SPAWN,access_points(level),false,level).is_empty(): continue
					var proposed:=layout.duplicate(true)
					proposed[id]=pose
					if connected(collision_list(fixed,proposed),SPAWN,access_points(level),level): return pose
	return {}

# Each upgrade connects two rooms through the reserved starter entrance.
# A clear central passage means no previously legal furniture must be moved.
const EXTRA_ROOMS := ["Pantry","Dining Room","Study","Bathroom","Guest Room","Trophy Room"]

static func grid_depth(level: int) -> int:
	return GRID_COUNT+8*(clampi(level,1,4)-1)

static func room_names(level: int) -> Array:
	var result: Array=["Bedroom","Kitchen","Living Room"]
	result.append_array(EXTRA_ROOMS.slice(0,2*(clampi(level,1,4)-1)))
	return result

static func room_at(at: Vector2, level: int) -> String:
	if at.y<=4.0 or level<=1: return "Living Room" if at.y>=0 else ("Bedroom" if at.x<0 else "Kitchen")
	if absf(at.x)<.85: return "Hall"
	var index:=2*clampi(floori((at.y-4.0)/4.0),0,maxi(0,level-2))+(1 if at.x>0 else 0)
	return EXTRA_ROOMS[index]

static func walls_for_level(level: int) -> Array:
	var result: Array=WALLS.duplicate(true)
	if level<=1: return result
	for wing in range(level-1):
		var z:=4.0+4.0*float(wing)
		for side in [-1,1]:
			var x:=float(side)
			result.append([Vector2(x*4.0,z+2),Vector2(.22,4),.68])
			# Side rooms open into a shared central corridor.
			result.append([Vector2(x*.85,z+.55),Vector2(.20,1.10),.85])
			result.append([Vector2(x*.85,z+3.45),Vector2(.20,1.10),.85])
			result.append([Vector2(x*2.425,z+4),Vector2(3.15,.22),.35])
	result.append([Vector2(0,4.0+4.0*float(level-1)),Vector2(1.7,.22),.35])
	return result

static func access_points(level: int) -> Array:
	var result: Array=ACCESS_POINTS.duplicate()
	for wing in range(clampi(level,1,4)-1):
		var z:=6.0+4.0*float(wing)
		result.append(Vector2(0,z))
		for side in [-1,1]:
			result.append(Vector2(float(side)*1.25,z))
	return result

# Built-in functional/decorative fittings, not purchased furniture.
static func extra_fixtures(level: int) -> Array:
	var result: Array=[]
	for i in range(2*(clampi(level,1,4)-1)):
		var z:=4.0+4.0*float(floori(float(i)/2.0))+1.0
		result.append({"id":EXTRA_ROOMS[i],"center":Vector2(-2.6 if i%2==0 else 2.6,z),"size":Vector2(1.30,1.10)})
	return result
