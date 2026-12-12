extends SceneTree
# Opt-in CPU benchmark. No rendering, waits or disk writes in timed sections.
func _initialize() -> void:
	call_deferred("run")

func measure(label: String, action: Callable, iterations: int=400) -> void:
	for i in range(20): action.call(i)
	var samples: Array[float]=[]
	for trial in range(7):
		var start := Time.get_ticks_usec()
		for i in range(iterations): action.call(i)
		samples.append(float(Time.get_ticks_usec()-start)/iterations)
	samples.sort()
	print("BENCH ",label," median_us=",snappedf(samples[3],0.01))

func run() -> void:
	var f=load("res://Farm.tscn").instantiate()
	root.add_child(f)
	f.set_process(false)
	f.save_enabled=false
	var world=f.scene_3d
	print("BENCH obstacles=",world.obstacles.size()," plots=",f.plots.size())
	measure("trade",func(_i): world.update_trade_displays())
	measure("move",func(i): world.move_on_ground(Vector2(4.0+(i%100)*0.04,5.0),Vector2(.065,.02)))
	measure("scene",func(_i): f.clock+=0.016; world.update_scene(0.016))
	f.start_new_session()
	f.mode=f.HOE_MODE
	measure("target",func(_i): f.resolve_use_target())
	f.joy=Vector2.RIGHT
	measure("walk_tick",func(i):
		if i%50==0: f.player=Vector2(4,5)
		f._process(1.0/60.0))
	f.graphics_quality=0
	f.apply_settings()
	measure("low_walk_tick",func(i):
		if i%50==0: f.player=Vector2(4,5)
		f._process(1.0/60.0))
	f.queue_free()
	await process_frame
	quit()
