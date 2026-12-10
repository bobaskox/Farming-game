extends RefCounted
# Collision geometry and ground movement independent of 3D rendering.

static func obstacle_clearance(pt: Vector2,obstacle: Dictionary,radius: float) -> float:
	var center: Vector2=obstacle.center
	var half: Vector2=obstacle.half
	var local := (pt-center).abs()
	if obstacle.ellipse:
		var expanded := half+Vector2.ONE*radius
		return ((local/expanded).length()-1.0)*minf(expanded.x,expanded.y)
	var d := local-half
	var outside := Vector2(maxf(d.x,0.0),maxf(d.y,0.0)).length()
	return outside+minf(maxf(d.x,d.y),0.0)-radius

static func can_step(obstacles: Array,from: Vector2,to: Vector2,radius: float,delivery_count: Callable) -> bool:
	for obstacle in obstacles:
		var center: Vector2=obstacle.center
		var half: Vector2=obstacle.half
		var separation := (to-center).abs()
		if separation.x>half.x+radius or separation.y>half.y+radius: continue
		if obstacle.delivery and int(delivery_count.call())==0: continue
		var clearance := obstacle_clearance(to,obstacle,radius)
		if clearance<0.0:
			# Allow escape if a parcel appears under the character.
			if clearance<=obstacle_clearance(from,obstacle,radius)+.00001:
				return false
	return true

static func move_on_ground(obstacles: Array,from: Vector2,motion: Vector2,radius: float,map_min: float,map_max: float,delivery_count: Callable) -> Vector2:
	# Small steps prevent tunneling; independent axes allow wall sliding.
	var count := maxi(1,ceili(motion.length()/.055))
	var step := motion/float(count)
	var pos := from
	var low := map_min+radius
	var limit := map_max-radius
	for i in range(count):
		var dest := (pos+step).clamp(Vector2.ONE*low,Vector2.ONE*limit)
		if can_step(obstacles,pos,dest,radius,delivery_count):
			pos=dest
			continue
		var x_step := Vector2(dest.x,pos.y)
		if can_step(obstacles,pos,x_step,radius,delivery_count):
			pos=x_step
		var y_step := Vector2(pos.x,dest.y)
		if can_step(obstacles,pos,y_step,radius,delivery_count):
			pos=y_step
	return pos

