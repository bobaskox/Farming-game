extends SceneTree
const Home = preload("res://Art/HalflingHome.gd")
const Furniture = preload("res://Systems/HomeLayout.gd")
const UI = preload("res://UI/FarmLayout.gd")
const Save = preload("res://Systems/SaveSystem.gd")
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
	# Grid editing uses a draft, never updates committed collision or inventory early.
	var initial_layout: Dictionary=farm.home_layout.duplicate(true)
	for id in Furniture.owned_ids(initial_layout):
		check(Furniture.reason(id,initial_layout[id],initial_layout,home.obstacles,Home.SPAWN,Home.ACCESS_POINTS).is_empty(),"Initial valid layout: "+id)
	var original_wardrobe: Dictionary=initial_layout.wardrobe
	farm.press(UI.decorate_rect(farm.screen,farm.ui).get_center(),0)
	check(farm.home_edit and farm.home_selected=="wardrobe" and home.edit_grid.visible,"Touch enters decorate mode")
	farm.home_edit_command("rotate")
	check(Furniture.size_of("wardrobe",farm.home_candidate)==Vector2i(2,3),"Rotation swaps rectangular footprint")
	check(farm.home_layout==initial_layout,"Preview does not commit")
	farm.home_edit_command("cancel")
	check(not farm.home_edit and farm.home_layout==initial_layout and not home.edit_grid.visible,"Cancel restores original layout")
	farm.begin_home_edit()
	farm.home_candidate={"cell":Vector2i(0,0),"rotation":0}
	farm.home_edit_command("place")
	check(farm.home_edit and not farm.home_edit_error.is_empty() and farm.home_layout==initial_layout,"Out-of-bounds placement cannot commit")
	farm.home_edit_command("next")
	check(farm.home_selected=="chair" and farm.home_candidate==initial_layout.chair,"Switching pieces discards invalid draft")
	farm.home_candidate={"cell":Vector2i(13,9),"rotation":0}
	farm.home_edit_command("place")
	check(farm.home_edit and not farm.home_edit_error.is_empty() and farm.home_layout==initial_layout,"Overlapping furniture cannot commit")
	farm.home_candidate={"cell":Vector2i(6,12),"rotation":0}
	farm.home_edit_command("place")
	check(farm.home_edit and not farm.home_edit_error.is_empty(),"Cannot block player or entrance")
	farm.home_edit_command("next")
	check(farm.home_selected=="side_table","Select next furniture")
	farm.home_candidate={"cell":Vector2i(9,3),"rotation":0}
	farm.home_edit_command("place")
	check(not farm.home_edit and farm.home_layout.side_table.cell==Vector2i(9,3),"Move side table from living room to kitchen")
	check(farm.home_layout.size()==initial_layout.size() and farm.home_layout.wardrobe==original_wardrobe,"Placement does not duplicate or delete furniture")
	check(home.furniture_nodes.side_table.position.is_equal_approx(Vector3(1,0,-2)),"Rendered position matches committed grid")
	var blocked_table:=walk_segment(home,Vector2(1,-.8),Vector2(1,-2))
	check(blocked_table.y>-1.6,"Moved furniture updates collision")
	check(farm.finger==-99 and farm.joy==Vector2.ZERO,"Controls released after placement")
	for dimensions in [Vector2(320,568),Vector2(420,800),Vector2(800,420)]:
		var scale:=clampf(minf(dimensions.x/420.0,dimensions.y/520.0),.72,1.6)
		var rects:=UI.home_edit_rects(dimensions,scale)
		for key in rects:
			check(Rect2(Vector2.ZERO,dimensions).encloses(rects[key]) and rects[key].size.y>=28,"Touch button fits: "+key)
			for other in rects:
				if key!=other: check(not rects[key].intersects(rects[other]),"No overlapping touch controls")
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
	check(farm.restore_state(saved) and not farm.inside_home and farm.player==farm.HOME_RETURN,"Reload returns outdoors safely")
	check(farm.home_layout==saved.home_layout and farm.home_layout.side_table.cell==Vector2i(9,3),"Committed layout survives restore")
	test_home_save(farm,saved)
	test_carpenter(farm,saved)
	test_expansion(farm,saved)
	test_race_showcase(farm,saved)
	test_livestock_ui(farm,saved)

	farm.free()
	if failures==0: print("HALFLING_HOME PASS")
	quit(0 if failures==0 else 1)

func write_payload(path: String,payload: Dictionary) -> void:
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:
		check(false,"Open fixture file")
		return
	file.store_var(payload,false)
	file.close()

func clean_path(path: String) -> void:
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func test_home_save(farm: Node, saved: Dictionary) -> void:
	var path: String="user://halfling-home-regression.save"
	clean_path(path)
	var plan:=Furniture.defaults()
	check(Furniture.valid_layout(plan),"Default layout validates without a rendered home")
	var first_id: String=Furniture.STARTER_IDS[0]
	var second_id: String=Furniture.STARTER_IDS[1]
	plan[first_id].cell=plan[second_id].cell
	check(not Furniture.valid_layout(plan),"In-place overlap invalidates previously verified furniture")
	plan=Furniture.defaults()
	plan[first_id].rotation=float(plan[first_id].rotation)
	check(not Furniture.valid_layout(plan),"Cached layout still rejects malformed rotation types")
	check(farm.restore_state(saved),"Restore committed fixture")
	farm.open_menu(2)
	farm.menu_action(Home.HOME_ACTION)
	farm.begin_home_edit()
	farm.home_candidate={"cell":Vector2i(0,0),"rotation":3}
	farm.refresh_home_edit()
	check(not farm.home_edit_error.is_empty(),"Draft deliberately invalid")
	check(farm.write_save(path),"Saving while decorating keeps last committed layout")
	var payload: Dictionary=Save.read_payload(path)
	check(payload.schema==farm.SAVE_SCHEMA and payload.schema==25 and payload.state.home_layout==saved.home_layout,"Current schema 25 persists committed layout only")
	check(not payload.state.has("home_candidate") and not payload.state.has("home_edit"),"Draft is never serialized")
	var loaded: Dictionary=farm.read_single_save(path)
	check(loaded==saved,"Exact disk round trip retains farm data and furniture")
	check(farm.restore_state(loaded) and not farm.home_edit and not farm.inside_home,"Restore cancels draft and returns outdoors")
	farm.open_menu(2)
	farm.menu_action(Home.HOME_ACTION)
	check(farm.scene_3d.home.furniture_nodes.side_table.position.is_equal_approx(Vector3(1,0,-2)),"Re-entry renders saved placement")
	farm.rebuild_world()
	check(farm.home_layout==saved.home_layout and farm.scene_3d.home.furniture_nodes.side_table.position.is_equal_approx(Vector3(1,0,-2)),"World rebuild preserves furniture")
	farm.leave_home()
	# Exact schema 23 shape without any home fields.
	var older:=payload.duplicate(true)
	older.schema=23
	older.state.erase("home_layout")
	write_payload(path+".v23",older)
	var migrated: Dictionary=farm.read_single_save(path+".v23")
	var expected:=saved.duplicate(true)
	expected.home_layout=Furniture.defaults()
	check(migrated==expected,"Schema 23 migration adds starter furnishings and changes no other state")
	check(farm.restore_state(migrated) and farm.write_save(path+".v23"),"Migrated save writes current schema")
	check(Save.read_payload(path+".v23").schema==farm.SAVE_SCHEMA,"Migrated home saved with current schema")
	check(farm.read_single_save(path+".v23")==expected,"Starter furniture granted exactly once")
	# Invalid geometry, types and missing data must never overwrite a good backup.
	write_payload(path+".bak",payload)
	for invalid in [null,{},{"wardrobe":{}},saved.home_layout.duplicate(true)]:
		var broken:=payload.duplicate(true)
		broken.state.home_layout=invalid
		if invalid is Dictionary and invalid.has("chair"):
			broken.state.home_layout.chair.cell=Vector2i(0,0)
		write_payload(path,broken)
		check(farm.read_single_save(path).is_empty(),"Reject invalid furniture data")
		check(farm.read_save(path)==saved,"Recover intact backup")
	var unknown:=payload.duplicate(true)
	unknown.state.home_layout["future_sofa"]={"cell":Vector2i(2,2),"rotation":0}
	write_payload(path,unknown)
	var original_bytes:=FileAccess.get_file_as_bytes(path)
	var backup_bytes:=FileAccess.get_file_as_bytes(path+".bak")
	check(farm.read_save(path).is_empty(),"Unknown furniture protects save rather than discarding possessions")
	check(not farm.write_save(path),"Protected furniture prevents overwrite")
	check(FileAccess.get_file_as_bytes(path)==original_bytes and FileAccess.get_file_as_bytes(path+".bak")==backup_bytes,"Protected save copies unchanged")
	clean_path(path)
	clean_path(path+".v23")

func test_carpenter(farm: Node, saved: Dictionary) -> void:
	check(farm.restore_state(saved),"Restore furniture shop fixture")
	check(is_instance_valid(farm.scene_3d.get_node_or_null("HalflingCarpenter")),"Halfling carpenter and workshop exist on map")
	farm.close_menu()
	farm.player=Vector2(4.85,1.65)
	farm.target=farm.player
	farm.gold=1000
	var before: Dictionary=farm.snapshot_state()
	check(farm.resolve_use_target().x==farm.CARPENTER_MENU,"Carpenter is reachable from path")
	farm.press(farm.use_center(),0)
	check(farm.menu==farm.CARPENTER_MENU,"Touch USE opens carpenter catalogue")
	var spent:=0
	var bought: Array[String]=[]
	for i in range(Furniture.SHOP_IDS.size()):
		var id: String=Furniture.SHOP_IDS[i]
		var pose: Dictionary=Furniture.find_purchase_pose(id,farm.home_layout)
		if pose.is_empty(): continue
		farm.menu_action(farm.CARPENTER_BUY_BASE+i)
		check(farm.home_layout.has(id),"Immediate placement of "+id)
		if farm.home_layout.has(id):
			bought.append(id)
			spent+=int(Furniture.DEFS[id].price)
			check(Furniture.valid_layout(farm.home_layout),"Safe placement for "+id)
		var gold_after: int=farm.gold
		farm.menu_action(farm.CARPENTER_BUY_BASE+i)
		check(farm.gold==gold_after,"Repeated click cannot buy same piece twice")
	check(bought.size()>=4,"At least four new models fit in starter home")
	check(farm.gold==1000-spent and farm.day==before.day and farm.pig_data==before.pig_data,"Only furniture purchase gold changes")
	check(farm.snapshot_state().extra_stock==before.extra_stock,"No backpack or warehouse change")
	var purchased: Dictionary=farm.snapshot_state()
	farm.close_menu()
	farm.player=farm.HOME_RETURN
	farm.open_menu(2)
	farm.menu_action(Home.HOME_ACTION)
	check(farm.inside_home,"Return home after shopping")
	for id in bought:
		check(farm.scene_3d.home.furniture_nodes.has(id),"Purchased model appears indoors: "+id)
		if farm.scene_3d.home.furniture_nodes.has(id):
			var node: Node3D=farm.scene_3d.home.furniture_nodes[id]
			check(node.visible,"Purchased furniture is visible")
	farm.begin_home_edit()
	var selected: Array[String]=[]
	for i in range(farm.home_layout.size()):
		selected.append(farm.home_selected)
		farm.home_edit_command("next")
	for id in bought:
		check(id in selected,"Purchased furniture can be decorated: "+id)
	farm.home_edit_command("cancel")
	var path: String="user://halfling-carpenter-regression.save"
	clean_path(path)
	check(farm.write_save(path),"Write purchased furniture")
	var read: Dictionary=farm.read_single_save(path)
	check(read.get("home_layout")==purchased.home_layout and read.get("gold")==purchased.gold,"Purchase persists across disk round trip")
	check(farm.restore_state(read),"Restore purchased items")
	clean_path(path)
	# Cannot pay without enough gold, or interact remotely.
	check(farm.restore_state(saved),"Restore original inventory")
	farm.player=Vector2(4.85,1.65)
	farm.open_menu(farm.CARPENTER_MENU)
	farm.gold=0
	var original: Dictionary=farm.home_layout.duplicate(true)
	check(not farm.buy_furniture(Furniture.SHOP_IDS[0]) and farm.gold==0 and farm.home_layout==original,"Insufficient funds is atomic")
	farm.gold=1000
	farm.player=Vector2(4.5,6.8)
	check(not farm.buy_furniture(Furniture.SHOP_IDS[0]) and farm.gold==1000 and farm.home_layout==original,"Remote purchase is blocked")
	farm.close_menu()

func test_expansion(farm: Node, saved: Dictionary) -> void:
	check(farm.restore_state(saved),"Restore starter expansion fixture")
	farm.gold=6000
	var original: Dictionary=farm.home_layout.duplicate(true)
	var path: String="user://halfling-expansion-regression.save"
	clean_path(path)
	for level in range(2,5):
		var quote: Vector2i=farm.build_quote(4)
		check(quote==Vector2i([500,1500,3000][level-2],[2,3,5][level-2]),"Home quote for level "+str(level))
		var gold_before: int=farm.gold
		farm.begin_build(4)
		check(farm.house_level==level-1 and farm.gold==gold_before-quote.x,"Construction charges once without premature rooms")
		var committed: Dictionary=farm.snapshot_state()
		farm.begin_build(4)
		check(farm.gold==committed.gold and farm.construction_jobs.size()==1,"Cannot buy the same construction twice")
		check(farm.write_save(path),"Save construction in progress")
		var loaded: Dictionary=farm.read_single_save(path)
		check(loaded==committed and farm.restore_state(loaded),"Resume same construction job")
		farm.player=farm.HOME_RETURN
		farm.open_menu(2)
		farm.menu_action(Home.HOME_ACTION)
		check(farm.inside_home,"Existing rooms remain usable during construction")
		check(Furniture.room_names(farm.house_level).size()==3+2*(level-2),"No premature rooms")
		for day in range(quote.y+1):
			farm.merchant_pending=false
			farm.next_day()
			if day<quote.y:
				check(farm.house_level==level-1,"Old layout remains until work finishes")
		check(farm.house_level==level and farm.construction_jobs.is_empty(),"Expansion completes after scheduled work")
		check(farm.home_layout==original,"All original furniture preserved after expansion")
		check(Furniture.room_names(level).size()==3+2*(level-1),"Correct room count at level "+str(level))
		check(Furniture.valid_layout(farm.home_layout,level),"Expanded layout connected")
		var house: Node3D=farm.scene_3d.home
		var z:=6.0+4.0*float(level-2)
		var walk:=walk_segment(house,Vector2(0,z-2.0),Vector2(0,z))
		check(walk.distance_to(Vector2(0,z))<.1,"New corridor accessible")
		for side in [-1,1]:
			var destination:=Vector2(float(side)*2.1,z)
			var entered:=walk_segment(house,walk,destination)
			check(entered.distance_to(destination)<.1,"New room accessible")
		check(farm.write_save(path),"Write expanded home")
		check(farm.restore_state(farm.read_single_save(path)) and farm.house_level==level and farm.home_layout==original,"Expansion and furniture restored from disk")
		if level==2:
			farm.player=farm.HOME_RETURN
			farm.open_menu(2)
			farm.menu_action(Home.HOME_ACTION)
			farm.home_position=Vector2(-1.6,6)
			farm.interact_or_pet()
			check(farm.menu==farm.PANTRY_MENU,"Pantry opens existing storage")
			farm.close_menu()
			farm.leave_home()
	check(farm.build_quote(4)==Vector2i.ZERO,"No upgrade beyond level four")
	farm.player=farm.HOME_RETURN
	farm.open_menu(2)
	farm.menu_action(Home.HOME_ACTION)
	farm.begin_home_edit()
	farm.home_edit_command("next")
	farm.home_edit_command("next")
	farm.home_candidate={"cell":Vector2i(12,37),"rotation":1}
	farm.home_edit_command("place")
	check(not farm.home_edit and farm.home_layout.side_table.cell==Vector2i(12,37),"Furniture can be moved into unlocked trophy room")
	check(not Furniture.valid_layout(farm.home_layout,3),"Future rooms cannot be used before unlocking")
	check(farm.write_save(path),"Save furniture in extended grid")
	var expanded: Dictionary=farm.read_single_save(path)
	check(expanded.home_layout==farm.home_layout,"Extended coordinates persist")
	check(farm.restore_state(expanded),"Restore extended coordinates")
	clean_path(path)

func test_race_showcase(farm: Node, saved: Dictionary) -> void:
	check(farm.restore_state(saved),"Restore showcase fixture")
	var before: Dictionary=farm.snapshot_state()
	var display: Node3D=farm.scene_3d.get_node_or_null("RaceShowcase")
	check(is_instance_valid(display),"Race showcase exists")
	if not is_instance_valid(display): return
	check(display.models.size()==8,"All eight races represented")
	for id in ["Halfling","Dwarf","Elf","Human","Panshu","Fennari","Orc","Tanuro"]:
		check(display.models.has(id),"Race model "+id)
		var pedestal: Node3D=display.get_node_or_null(id)
		check(is_instance_valid(pedestal),"Named display "+id)
		if not is_instance_valid(pedestal): continue
		check(pedestal.get_meta("prototype")== (id not in ["Halfling","Dwarf","Human"]),"Actual models distinguished from prototypes")
		var labels:=0
		for child in pedestal.get_children():
			if child is Label3D: labels+=1
		check(labels==2,"Readable race and status labels")
	# Walking through the central aisle remains possible.
	var pos:=Vector2(9.85,21.75)
	for i in range(40):
		pos=farm.scene_3d.move_on_ground(pos,Vector2(.065,0))
	check(pos.x>12.2,"Showcase central aisle is unobstructed")
	check(farm.snapshot_state()==before,"Showcase has no save or economic effects")
	farm.rebuild_world()
	check(is_instance_valid(farm.scene_3d.get_node_or_null("RaceShowcase")),"Showcase survives farm construction rebuild")
	check(farm.snapshot_state()==before,"World rebuild leaves saved data unchanged")

func test_livestock_ui(farm: Node, saved: Dictionary) -> void:
	check(farm.restore_state(saved),"Restore UI fixture")
	var before: Dictionary=farm.snapshot_state()
	var panel=preload("res://UI/LivestockPanel.gd")
	for parent in [3,farm.PIG_PEN_MENU,farm.COW_LEDGER,farm.SHEEP_LEDGER]:
		var all: Array=panel.entries(farm,parent,0)
		var total:=0
		for k in range(1,4): total+=panel.entries(farm,parent,k).size()
		check(total==all.size(),"Livestock filters partition actual animals")
		check(panel.count_labels(farm,parent).size()==4,"Four filters including zero counts")
		var count: Vector4i=panel.counts(farm,parent)
		check(count.x==all.size() and count.y>=count.x,"Actual and reserved animals kept separate")
		farm.open_menu(parent)
		farm.menu_action(242)
		check(farm.livestock_filter==0,"All selected on first open")
		farm.menu_action(panel.FILTER_BASE-1)
		check(farm.livestock_filter==1,"Select young animals")
		farm.menu_action(panel.FILTER_BASE)
		if not all.is_empty():
			var first: Vector2i=all[0]
			farm.menu_action(panel.action_for(first))
			check(farm.bird_kind()==first.x and farm.bird_index()==first.y,"Filtered card opens existing details")
			farm.menu_action(1580 if first.x>=4 else 1581)
			check(farm.menu==parent and farm.husbandry_tab==1 and farm.livestock_filter==0,"Back preserves livestock navigation")
		farm.menu_action(panel.UPGRADES_ACTION)
		check(farm.husbandry_tab==panel.UPGRADE_TAB,"All barns have upgrades tab")
		farm.close_menu()
	check(farm.snapshot_state()==before,"Presentation navigation changes no gameplay or save fields")
	# Classification independent of sex for young animals, then adult categories.
	for kind in [3,4,5]:
		var species: String=["pig","cow","sheep"][kind-3]
		var growth: int=int(farm.LivestockRules.SPECIES[species].growth)
		check(panel.category(farm,kind,{"growth":growth-1,"male":false})==1,"Young female")
		check(panel.category(farm,kind,{"growth":growth-1,"male":true})==1,"Young male")
		check(panel.category(farm,kind,{"growth":growth,"male":false})==2,"Adult female")
		check(panel.category(farm,kind,{"growth":growth,"male":true})==3,"Adult male")
