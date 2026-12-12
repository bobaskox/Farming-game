extends SceneTree
# Opt-in local benchmark. Uses separate temporary files, never a playable save.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var farm=load("res://Farm.tscn").instantiate()
	root.add_child(farm)
	farm.set_process(false)
	farm.save_enabled=false
	for full in [false,true]:
		farm.sandbox_mode=full
		var path: String="user://save-benchmark-%d-%d.save" % [OS.get_process_id(),Time.get_ticks_usec()]
		farm.save_path=path
		farm.start_new_session()
		var samples: Array[int]=[]
		for i in range(600):
			farm._process(.016)
			if i%30!=0: continue
			var start:=Time.get_ticks_usec()
			var saved: bool=farm.write_save(path)
			samples.append(Time.get_ticks_usec()-start)
			if not saved:
				push_error("Benchmark save failed")
				quit(1)
				return
		samples.sort()
		print("SAVE BENCH full=",full," median_us=",(samples[9]+samples[10])*.5," p95_us=",samples[18])
		for suffix in ["",".bak",".bak2",".bak3",".tmp"]:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	farm.queue_free()
	await process_frame
	quit()
