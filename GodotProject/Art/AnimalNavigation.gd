extends RefCounted
const WorldFrameState=preload("res://Art/WorldFrameState.gd")
# AStar grids and animal paths; caches and collision state stay in the scene.

const NAV_STEP:=.25

static func build_animal_nav(world: WorldFrameState, pig: bool) -> AStarGrid2D:
	var farm:Node=world.farm
	var nav := AStarGrid2D.new()
	var lower: Vector2
	var upper: Vector2
	var blockers: Array[Rect2]=[]
	if pig:
		lower=Vector2(world.pig_pen_center.x-world.pig_pen_width+.3,world.pig_pen_center.z-world.pig_pen_depth+.3)
		upper=Vector2(world.pig_pen_center.x+world.pig_pen_width-.3,world.pig_pen_center.z+world.pig_pen_depth-.3)
		blockers.assign(world.pig_wall_blocks)
	else:
		lower=Vector2(6.45,7.05)
		upper=Vector2(10.2+float(farm.coop_level-1)*1.12,11.15+float(farm.coop_level-1)*1.55)
		for i in range(int(farm.coop_level)):
			blockers.append(Rect2(Vector2(8.1+float(i)*1.12-.60,7.0),Vector2(1.20,1.08)))
		blockers.append(Rect2(Vector2(6.74,8.99),Vector2(.52,.52)))
		blockers.append(Rect2(Vector2(9.435,9.035),Vector2(.73,.43)))
		if int(farm.feeder_level)>1:
			blockers.append(Rect2(Vector2(6.67,8.61),Vector2(.66,.42)))
	var first := Vector2i(ceili(lower.x/NAV_STEP),ceili(lower.y/NAV_STEP))
	var last := Vector2i(floori(upper.x/NAV_STEP),floori(upper.y/NAV_STEP))
	nav.region=Rect2i(first,last-first+Vector2i.ONE)
	nav.cell_size=Vector2.ONE*NAV_STEP
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var id := Vector2i(x,y)
			var pos := Vector2(id)*NAV_STEP
			for rect in blockers:
				if rect.grow(.13 if pig else .07).has_point(pos):
					nav.set_point_solid(id,true)
					break
	return nav

static func nearest_nav_cell(world: WorldFrameState, nav: AStarGrid2D,at: Vector2) -> Vector2i:
	var rounded := Vector2i(roundi(at.x/NAV_STEP),roundi(at.y/NAV_STEP))
	var first := nav.region.position
	var last := nav.region.end-Vector2i.ONE
	rounded=rounded.clamp(first,last)
	if not nav.is_point_solid(rounded): return rounded
	var best := rounded
	var best_distance := INF
	for y in range(maxi(first.y,rounded.y-5),mini(last.y,rounded.y+5)+1):
		for x in range(maxi(first.x,rounded.x-5),mini(last.x,rounded.x+5)+1):
			var id := Vector2i(x,y)
			if nav.is_point_solid(id): continue
			var distance := (Vector2(id)*NAV_STEP).distance_squared_to(at)
			if distance<best_distance:
				best_distance=distance
				best=id
	return best

static func animal_nav(world: WorldFrameState, pig: bool) -> AStarGrid2D:
	if pig:
		if world.pig_nav_dirty or world.pig_nav==null:
			world.pig_nav=build_animal_nav(world,true)
			world.pig_nav_dirty=false
		return world.pig_nav
	if world.chicken_nav_dirty or world.chicken_nav==null:
		world.chicken_nav=build_animal_nav(world,false)
		world.chicken_nav_dirty=false
	return world.chicken_nav

static func animal_step(world: WorldFrameState, root: Node3D,target: Vector3,speed: float,delta: float,pig: bool) -> Vector3:
	var planar := Vector3(root.position.x,0,root.position.z)
	var nav: AStarGrid2D = animal_nav(world,pig)
	var start: Vector2i = nearest_nav_cell(world,nav,Vector2(planar.x,planar.z))
	var end: Vector2i = nearest_nav_cell(world,nav,Vector2(target.x,target.z))
	var cached_end: Vector2i=root.get_meta("nav_end",Vector2i(999,999))
	var cached_nav: int=root.get_meta("nav_grid",0)
	var path: Array=root.get_meta("nav_path",[])
	if cached_end!=end or cached_nav!=nav.get_instance_id():
		path.assign(nav.get_id_path(start,end))
		root.set_meta("nav_reachable",start==end or not path.is_empty())
		root.set_meta("nav_end",end)
		root.set_meta("nav_grid",nav.get_instance_id())
	# Move to the first safe waypoint; drop waypoints only after arrival.
	while not path.is_empty():
		var cell: Vector2i=path[0]
		var waypoint := Vector3(float(cell.x)*NAV_STEP,0,float(cell.y)*NAV_STEP)
		if planar.distance_to(waypoint)>.045:
			root.set_meta("nav_path",path)
			return planar.move_toward(waypoint,speed*delta)
		path.pop_front()
	root.set_meta("nav_path",path)
	# Exact interaction positions are retained if their nearest cell is usable.
	if not bool(root.get_meta("nav_reachable",false)): return planar
	var end_pos := Vector3(float(end.x)*NAV_STEP,0,float(end.y)*NAV_STEP)
	var dest := target if target.distance_to(end_pos)<.23 else end_pos
	return planar.move_toward(dest,speed*delta)

static func call_destination(world: WorldFrameState, kind: int) -> Vector3:
	var farm:Node=world.farm
	var at: Vector2=farm.player
	if kind==3:
		at.x=clampf(at.x,world.pig_pen_center.x-world.pig_pen_width+.50,world.pig_pen_center.x+world.pig_pen_width-.50)
		at.y=clampf(at.y,world.pig_pen_center.z-world.pig_pen_depth+(1.45 if not farm.pen_built else 1.9),world.pig_pen_center.z+world.pig_pen_depth-.50)
	else:
		at.x=clampf(at.x,6.65,10.05+float(farm.coop_level-1)*1.12)
		at.y=clampf(at.y,9.0,10.95+float(farm.coop_level-1)*1.55)
	var toward: Vector2=farm.player-at
	if toward.length()<.45:
		at.y+=.40 if kind==3 and at.y<world.pig_pen_center.z+world.pig_pen_depth-1.0 else (-.40 if kind==3 else .40)
	if kind==3:
		at.y=clampf(at.y,world.pig_pen_center.z-world.pig_pen_depth+(1.45 if not farm.pen_built else 1.9),world.pig_pen_center.z+world.pig_pen_depth-.50)
	else:
		at.y=clampf(at.y,9.0,10.95+float(farm.coop_level-1)*1.55)
	var nav: AStarGrid2D = animal_nav(world,kind==3)
	var id: Vector2i = nearest_nav_cell(world,nav,at)
	return Vector3(float(id.x)*NAV_STEP,0,float(id.y)*NAV_STEP)

static func is_called(world: WorldFrameState, kind: int,index: int) -> bool:
	var farm:Node=world.farm
	if int(farm.called_id)<0 or int(farm.call_kind)!=kind or float(farm.clock)>float(farm.call_until): return false
	var record: Dictionary=farm.bird_record(kind,index)
	return not record.is_empty() and int(record.id)==int(farm.called_id)

