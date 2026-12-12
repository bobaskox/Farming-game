extends SceneTree
var failures:=0
func check(ok: bool,message: String) -> void:
	if not ok:
		failures+=1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var farm=load("res://Farm.tscn").instantiate()
	root.add_child(farm)
	farm.set_process(false)
	farm.save_enabled=false
	var normal: String="user://full-farm-regression-normal.save"
	var sandbox: String="user://full-farm-regression-sandbox.save"
	for path in [normal,sandbox]:
		for suffix in ["",".tmp",".bak",".bak2",".bak3"]:
			if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	check(farm.SAVE_PATH!=farm.SANDBOX_SAVE_PATH,"Separate production save paths")
	farm.save_path=normal
	farm.start_new_session()
	check(farm.gold==20 and not farm.coop_built and farm.pig_data.size()==1,"Normal starting game unchanged")
	check(farm.write_save(normal),"Write normal test save")
	var original: Dictionary=farm.read_single_save(normal)
	farm.sandbox_mode=true
	farm.save_path=sandbox
	farm.start_new_session()
	check(farm.gold==farm.FullFarm.Gold,"Sandbox starting gold")
	for operation in farm.Buildings.OPERATIONS.values():
		var expected= true if bool(operation.boolean) else int(operation.min_level)+operation.prices.size()
		check(farm.get(operation.field)==expected,"Max building: "+str(operation.field))
	for key in farm.TOOL_KEYS: check(farm.get(key)==3,"Max tool: "+key)
	check(farm.daily_care_unlocked and farm.milk_pail and farm.shears and farm.bag_level==4 and farm.land_level==2,"All equipment and expansion unlocked")
	check(farm.home_layout.size()==farm.HomeLayout.IDS.size(),"All furniture present")
	check(farm.pig_data.size()==5 and farm.cow_data.size()==4 and farm.sheep_data.size()==4 and farm.flock_size()==8,"All types represented")
	check(farm.pig_data[0].protected and farm.pig_data[0].name=="Ania","Ania remains protected")
	check(farm.bag_used()<=farm.bag_capacity(),"Inventory fits")
	check(farm.validate_state(farm.snapshot_state()),"Sandbox snapshot valid")
	check(farm.write_save(sandbox),"Save sandbox")
	var saved: Dictionary=farm.read_single_save(sandbox)
	check(not saved.is_empty() and saved.get("gold")==farm.FullFarm.Gold,"Reload sandbox")
	check(farm.read_single_save(normal)==original,"Normal save unchanged")
	if not saved.is_empty():
		check(farm.restore_state(saved),"Restore sandbox")
		farm.gold-=10
		check(farm.write_save(sandbox),"Save sandbox progression")
		farm.continue_session()
		check(farm.gold==farm.FullFarm.Gold-10,"Continue does not refill sandbox")
	for path in [normal,sandbox]:
		for suffix in ["",".tmp",".bak",".bak2",".bak3"]:
			if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	farm.queue_free()
	await process_frame
	print("FULL_FARM ", "PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
