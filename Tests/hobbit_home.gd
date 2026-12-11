extends SceneTree
const Home = preload("res://Art/HobbitHome.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value:
		failures+=1
		push_error("HOME_TEST: "+message)

func walk_segment(home: Node3D,start: Vector2,goal: Vector2) -> Vector2:
	var pos := start
	for i in range(160):
		var difference := goal-pos
		if difference.length()<.015: break
		pos=home.move_local(pos,difference.limit_length(.065))
	return pos

func run() -> void:
	var farm = load("res://Farm.tscn").instantiate()
	root.add_child(farm)
	farm.set_process(false)
	var before: Dictionary=farm.snapshot_state()
	farm.player=Vector2(2.3,4.65)
	farm.target=farm.player
	farm.open_menu(2)
	farm.menu_action(Home.HOME_ACTION)
	check(farm.inside_home and is_instance_valid(farm.scene_3d.home),"Enter via the original Home menu")
	if not farm.inside_home or not is_instance_valid(farm.scene_3d.home):
		farm.free()
		quit(1)
		return
	var home: Node3D=farm.scene_3d.home
	check(farm.home_position==Home.SPAWN and farm.player==farm.HOME_RETURN,"Safe exterior anchor and interior spawn")
	check(farm.day==before.day and farm.gold==before.gold and farm.pig_data==before.pig_data and farm.plots==before.plots,"Entry must not advance the farm")
	check(farm.scene_3d.farmer.position.distance_to(Home.ORIGIN+Vector3(Home.SPAWN.x,0,Home.SPAWN.y))<.01,"Same farmer rendered indoors")
	var pos := walk_segment(home,Home.SPAWN,Vector2(-2,1.0))
	pos=walk_segment(home,pos,Vector2(-2,-1.0))
	check(pos.distance_to(Vector2(-2,-1.0))<.1,"Bedroom doorway passable")
	pos=walk_segment(home,pos,Home.BED_ACCESS)
	check(pos.distance_to(Home.BED_ACCESS)<.1,"Bed accessible")
	var blocked := walk_segment(home,pos,Vector2(-2.7,-3.0))
	check(blocked.y>-2.0,"Bed blocks motion")
	pos=walk_segment(home,Vector2(0,1.2),Vector2(0,-1.0))
	check(pos.y>.2,"Partition blocks walking through the wall")
	pos=walk_segment(home,Vector2(2,1.0),Vector2(2,-1.5))
	check(pos.distance_to(Vector2(2,-1.5))<.1,"Kitchen doorway passable")
	var bounds := walk_segment(home,Vector2(0,2.85),Vector2(0,6.0))
	check(bounds.y<3.7,"Cannot leave the floor except via interaction")
	var saved: Dictionary=farm.snapshot_state()
	check(farm.validate_state(saved) and saved.player==farm.HOME_RETURN,"Indoor save uses compatible outdoor position")
	farm.home_position=Home.BED_ACCESS
	farm.interact_or_pet()
	check(farm.menu==2,"Bed opens the existing sleep menu")
	farm.merchant_pending=false
	farm.menu_action(30)
	check(farm.day==before.day+1,"Bed advances the day through existing production logic exactly once")
	farm.home_position=Home.EXIT
	farm.interact_or_pet()
	check(not farm.inside_home and farm.player==farm.HOME_RETURN,"Exit returns safely to farm")
	check(not farm.scene_3d.home.visible,"Interior hidden after exit")
	farm.open_menu(2)
	farm.menu_action(Home.HOME_ACTION)
	check(farm.inside_home,"Can re-enter")
	check(farm.restore_state(saved) and not farm.inside_home and farm.player==farm.HOME_RETURN,"Reload returns outdoors without altering old save schema")
	farm.free()
	if failures==0: print("HOBBIT_HOME PASS")
	quit(0 if failures==0 else 1)
