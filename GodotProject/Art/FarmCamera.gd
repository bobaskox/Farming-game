extends RefCounted
const WorldFrameState=preload("res://Art/WorldFrameState.gd")
# Camera tracking, zoom, projections and screen-relative movement.
# Camera mode and smoothing state remain on the world.

const HomeInterior=preload("res://Art/HalflingHome.gd")

static func screen_move_direction(world: WorldFrameState, move: Vector2) -> Vector2:
	# Compensate for foreshortening when moving diagonally with a low or high camera.
	# At the original pitch this retains the original steering exactly.
	var classic_sine := 15.0/Vector3(13,15,13).length()
	var pitch_sine:float=world.active_camera_offset.y/maxf(.001,world.active_camera_offset.length())
	var slope := maxf(.18,(24.0/39.0)*pitch_sine/classic_sine)
	var down := Vector2(world.active_camera_offset.x,world.active_camera_offset.z).normalized()
	var right := Vector2(down.y,-down.x)
	return (right*move.x+down*(move.y/slope)).normalized()

static func screen_to_grid(world: WorldFrameState, pt: Vector2) -> Vector2:
	var origin:Vector3=world.camera.project_ray_origin(pt)
	var ray:Vector3=world.camera.project_ray_normal(pt)
	if absf(ray.y)<.00001:
		return Vector2(-1,-1)
	var hit := origin+ray*((.10-origin.y)/ray.y)
	return Vector2(hit.x,hit.z)

static func grid_to_screen(world: WorldFrameState, uv: Vector2) -> Vector2:
	return world.camera.unproject_position(Vector3(uv.x,world.ground_height(uv)+.15,uv.y))

static func setup(world: WorldFrameState) -> void:
	world.camera=Camera3D.new()
	world.add_child(world.camera)
	world.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	world.camera.size=12.8
	world.camera.current=true
	world.camera.near=.1
	world.camera.far=80

static func update_tracking(world: WorldFrameState, uv: Vector2, delta: float) -> void:
	var farm:Node=world.farm
	var camera:Camera3D=world.camera
	var viewport_size := world.get_viewport().get_visible_rect().size
	var aspect := viewport_size.x/maxf(viewport_size.y,1.0)
	var base_size := 13.0 if aspect<1.0 else 12.6
	if aspect<.68:
		base_size=12.0
	var view := clampi(int(farm.camera_mode),0,WorldFrameState.CAMERA_OFFSETS.size()-1)
	var desired_offset: Vector3=WorldFrameState.CAMERA_OFFSETS[view]
	var desired_size:float=base_size*float(WorldFrameState.CAMERA_ZOOMS[view])
	var focus := Vector3(uv.x,.4+world.farmer.position.y,uv.y)
	if farm.welcome_step!=0 and farm.day==farm.PonyCare.ARRIVAL:
		focus=Vector3(2.3,.45,WorldFrameState.MARKET_ROAD_Z)
	if farm.inside_home:
		desired_offset=Vector3(0,12,10)
		desired_size=8.3 if aspect<1.0 else 8.7
		focus=world.farmer.position+Vector3(0,.35,0)
		if farm.home_edit:
			var rect: Rect2=farm.HomeLayout.rect_of(farm.home_selected,farm.home_candidate)
			var center:=rect.get_center()
			focus=HomeInterior.ORIGIN+Vector3(center.x,.15,center.y+.55)
			desired_offset=Vector3(0,15,7)
			desired_size=7.6 if aspect<1.0 else 8.3
	var blend := 1-exp(-7*maxf(delta,.016))
	# Smoothly change camera orientation, pitch and zoom.
	if not world.camera_initialized:
		world.active_camera_offset=desired_offset
		camera.size=desired_size
		camera.position=focus+world.active_camera_offset
		world.camera_initialized=true
	else:
		world.active_camera_offset=world.active_camera_offset.lerp(desired_offset,blend)
		camera.size=lerpf(camera.size,desired_size,blend)
		camera.position=camera.position.lerp(focus+world.active_camera_offset,blend)
	camera.look_at(camera.position-world.active_camera_offset,Vector3.UP)
