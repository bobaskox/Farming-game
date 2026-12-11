extends SceneTree
var failures:=0
func check(condition: bool,label: String) -> void:
	if not condition:
		failures+=1
		push_error(label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var farm=load("res://Farm.tscn").instantiate()
	root.add_child(farm)
	# Freeze the gameplay clock while checking a purely visual rebuild.
	farm.set_process(false)
	var world=farm.scene_3d
	for role in ["tree","rock","grass","flower"]:
		check(world.nature.scenes.has(role),"Imported model missing: "+role)
		check(int(world.nature.placed_counts.get(role,0))>0,"Model not placed: "+role)
	var first: Dictionary=world.nature.placed_counts.duplicate()
	var old_obstacles: Array=world.obstacles.duplicate(true)
	var before: Dictionary=farm.snapshot_state()
	farm.rebuild_world()
	await process_frame
	await process_frame
	world=farm.scene_3d
	check(world.nature.placed_counts==first,"Preview placements deterministic")
	check(world.obstacles==old_obstacles,"Decoration rebuild preserves obstacle geometry")
	var after: Dictionary=farm.snapshot_state()
	for key in before:
		check(after.get(key)==before[key],"Preview rebuild preserves gameplay field: "+str(key))
	for day in [1,31,61,91,121]:
		farm.day=day
		world.update_season_visuals()
		check(world.visual_season==((day-1)/30)%4,"Season refresh")
		for record in world.nature.seasonal_materials.values():
			check(record.material.albedo_color==record.base*world.nature.TINTS[world.visual_season],"Imported season material refresh")
	print("NATURE_PREVIEW ", "PASS" if failures==0 else "FAIL", " models=",first)
	farm.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
