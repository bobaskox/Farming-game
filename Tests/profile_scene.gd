extends SceneTree
# Diagnostic only. Runs against temporary instrumented copies, never player saves.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for scenario in ["human_normal","human_full","hills_full"]:
		var f=load("res://Farm.tscn").instantiate()
		root.add_child(f)
		f.set_process(false)
		f.save_enabled=false
		f.sandbox_mode=scenario!="human_normal"
		f.set_profile(f.HILLS if scenario=="hills_full" else f.HUMAN)
		f.save_path="user://diagnostic-"+scenario+".save"
		f.start_new_session()
		if not f.session_active:
			push_error("Diagnostic session unavailable")
			quit(1)
			return
		if f.in_welcome(): f.advance_welcome(true)
		f.close_menu(false)
		f.day_elapsed=80.0
		f.weather=f.WeatherSystem.SUNNY
		f.clock=80.0
		f.scene_3d.behavior_rng.seed=123456
		f.player=Vector2(4,6.65)
		f.joy=Vector2.RIGHT
		for i in 180:
			if i%50==0: f.player=Vector2(4,6.65)
			f._process(.016)
		f.scene_3d.probe_totals.fill(0)
		f.scene_3d.probe_frames=0
		var start:=Time.get_ticks_usec()
		for i in 1200:
			if i%50==0: f.player=Vector2(4,6.65)
			f._process(.016)
		var total:=Time.get_ticks_usec()-start
		var frames:int=f.scene_3d.probe_frames
		if frames!=1200 or not f.validate_state(f.snapshot_state()):
			push_error("Diagnostic scenario invalid")
			quit(1)
			return
		var phases:Array[float]=[]
		for value in f.scene_3d.probe_totals: phases.append(float(value)/frames)
		print("PROFILE ",JSON.stringify({"scenario":scenario,"frames":frames,"frame_us":float(total)/frames,"phase_us":phases}))
		f.queue_free()
		await process_frame
	quit(0)
