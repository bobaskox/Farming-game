extends SceneTree

const Content = preload("res://Core/ContentRegistry.gd")
const BasePack = preload("res://Content/Halfling/Pack.gd")
const Map = preload("res://Content/Halfling/GreenhillMap.gd")
const Save = preload("res://Systems/SaveSystem.gd")

const Registry = preload("res://Core/ItemRegistry.gd")
const Items = preload("res://Content/Halfling/Items.gd")
const Crops = preload("res://Systems/CropCatalog.gd")
const Trade = preload("res://Systems/TradeSystem.gd")
const Plants = preload("res://Systems/PlantLifecycle.gd")
const Orchard = preload("res://Content/Halfling/Orchard.gd")
const Animals = preload("res://LivestockRules.gd")
const Buildings = preload("res://Content/Halfling/Buildings.gd")
const BuildingRules = preload("res://Systems/BuildingRules.gd")
const Construction = preload("res://Systems/ConstructionSystem.gd")
const Recipes = preload("res://Content/Halfling/Recipes.gd")
const Production = preload("res://Systems/ProductionSystem.gd")
const ProductionRules = preload("res://Systems/ProductionRules.gd")
const Tasks = preload("res://Systems/TaskRules.gd")
const Layout = preload("res://UI/FarmLayout.gd")
const Motion = preload("res://Systems/GroundMotion.gd")

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	# Validate production definitions and exercise test-only species/lifecycle.
	for key in Crops.CROPS:
		check(Plants.valid_annual(Crops.CROPS[key]),"Valid annual: "+key)
	var annual: Dictionary = Crops.CROPS.cucumber.duplicate(true)
	check(Plants.advance_annual(annual,0,false)==0 and Plants.advance_annual(annual,0,true)==1,"Annual water requirement")
	check(Plants.annual_after_harvest(annual,1)==7 and Plants.annual_after_harvest(annual,5)==-1,"Annual regrowth and final harvest")
	var perennial := {"growth_days":2,"growth_seasons":[0,1,2],"fruit_seasons":[1,2],"fruit_days":2,"regrowth_days":1,"max_harvests":2,"water_young":true,"yield":3,"fertilized_yield":5,"fertilizer_cost":1}
	check(Plants.valid_perennial(perennial),"Valid test-only perennial")
	var plant := Plants.perennial_state()
	Plants.advance_perennial(perennial,plant,0,0,false)
	check(plant.age==0,"Dry juvenile pauses")
	plant.wet=true
	Plants.advance_perennial(perennial,plant,2,3,false)
	plant.wet=true
	Plants.advance_perennial(perennial,plant,3,3,false)
	check(plant.age==1,"Winter preserves juvenile growth")
	Plants.advance_perennial(perennial,plant,3,0,true)
	plant.wet=true
	Plants.advance_perennial(perennial,plant,0,1,false)
	check(plant.age==2 and plant.fruit_progress==0,"Maturity independent of fruit growth")
	Plants.advance_perennial(perennial,plant,1,1,false)
	Plants.advance_perennial(perennial,plant,1,2,false)
	check(Plants.perennial_yield(perennial,plant,2)==3,"Fruit crosses consecutive eligible seasons")
	plant.fertilized=true
	check(Plants.harvest_perennial(perennial,plant,2,4)==0 and plant.harvest_count==0,"Full bag retains fruit")
	check(Plants.harvest_perennial(perennial,plant,2,5)==5 and Plants.harvest_perennial(perennial,plant,2,5)==0,"Harvest cannot duplicate fruit")
	Plants.advance_perennial(perennial,plant,2,2,false)
	check(Plants.harvest_perennial(perennial,plant,2,5)==5,"Perennial regrowth")
	Plants.advance_perennial(perennial,plant,2,3,false)
	Plants.advance_perennial(perennial,plant,3,0,true)
	check(plant.age==2 and plant.harvest_count==0 and not plant.fertilized,"Annual reset retains mature plant")
	var planting_cost:=0
	var annual_manure:=0
	var yield_normal:=0
	var yield_fertilized:=0
	for slot in Orchard.slots(3):
		var rules:Dictionary=Orchard.rules(slot.species)
		check(Plants.valid_perennial(rules),"Valid orchard species "+slot.species)
		planting_cost+=int(rules.price)
		annual_manure+=int(rules.fertilizer_cost)
		yield_normal+=int(rules.yield)*int(rules.max_harvests)
		yield_fertilized+=int(rules.fertilized_yield)*int(rules.max_harvests)
	check(planting_cost==3680 and annual_manure==82 and yield_normal==504 and yield_fertilized==768,"Approved full orchard economics")
	var revenue:Vector4i=Vector4i.ZERO
	for slot in Orchard.slots(3):
		var rules:Dictionary=Orchard.rules(slot.species)
		var harvest_price:int=rules.season_prices[rules.fruit_seasons[0]]
		var winter_price:int=rules.season_prices[3]
		revenue+=Vector4i(rules.yield*rules.max_harvests*harvest_price,rules.fertilized_yield*rules.max_harvests*harvest_price,rules.yield*rules.max_harvests*winter_price,rules.fertilized_yield*rules.max_harvests*winter_price)
	check(revenue==Vector4i(3128,4776,5496,8388),"Approved mature orchard gross revenue")
	# Three complete 28-day-season years for all seven already mature species.
	var seasons=preload("res://Systems/SeasonSystem.gd")
	for species in Orchard.TREES+Orchard.BUSHES:
		var spec:=Orchard.rules(species)
		var mature:=Plants.perennial_state()
		mature.age=spec.growth_days
		var harvests:=0
		for day in range(1,337):
			if seasons.season_day(day)==1 and seasons.season(day)==0: mature.fertilized=true
			var season:int=seasons.season(day)
			var amount:int=Plants.perennial_yield(spec,mature,season)
			if amount>0:
				check(amount==spec.fertilized_yield,"Fertilized "+species+" yield")
				check(Plants.harvest_perennial(spec,mature,season,amount-1)==0,"Atomic harvest "+species)
				check(Plants.harvest_perennial(spec,mature,season,amount)==amount,"Collect "+species)
				harvests+=1
			Plants.advance_perennial(spec,mature,season,seasons.season(day+1),seasons.year(day+1)!=seasons.year(day))
		check(harvests==3*spec.max_harvests,"Three-year harvest limits "+species)
		check(mature.harvest_count==0 and not mature.fertilized,"Spring reset "+species)
	var plum:=Orchard.rules("plum")
	var crossing:=Plants.perennial_state()
	crossing.age=plum.growth_days
	crossing.fruit_progress=plum.fruit_days-1
	Plants.advance_perennial(plum,crossing,1,2,false)
	check(Plants.perennial_yield(plum,crossing,2)==plum.yield,"Plum ripens across summer-autumn")
	Plants.advance_perennial(plum,crossing,2,3,false)
	check(crossing.fruit_progress==0 and crossing.age==plum.growth_days,"Unpicked fruit expires, tree survives")
	for key in Animals.SPECIES:
		check(Animals.valid_mammal(Animals.SPECIES[key]),"Valid mammal: "+key)
	check(Animals.birth_count("pig",.29)==1 and Animals.birth_count("pig",.30)==2 and Animals.birth_count("sheep",.69)==1 and Animals.birth_count("sheep",.70)==2,"Accepted birth distributions")
	var mammal: Dictionary = Animals.SPECIES.sheep.duplicate(true)
	mammal.growth=4
	mammal.birth_reserve=3
	mammal.birth_weights=[.2,.3,.5]
	check(Animals.valid_mammal(mammal),"Test-only species definition")
	check(Animals.growth_for(mammal,{"growth":3},true)==4 and Animals.growth_for(mammal,{"growth":3},false)==3,"Generic mammal care growth")
	check(Animals.ration_for(mammal,{"growth":4,"pregnancy":2,"feed_credit":1})==1 and Animals.birth_count_for(mammal,.9)==3,"Generic ration and litter")
	# Independently assert every base construction price, duration, level and site.
	var expected := [
		[1,"coop_built",0,[60],[2],1],[2,"pen_built",0,[100],[2],2],[3,"mill_built",0,[45],[1],3],
		[4,"house_level",1,[500,1500,3000],[2,3,5],4],[5,"coop_level",1,[200,500,1000],[2,3,4],1],
		[6,"pig_pen_level",1,[300,700,1400],[2,3,4],2],[7,"feeder_level",1,[100,250],[1,1],1],
		[8,"pig_feeder_level",1,[150,350],[1,1],2],[9,"cellar_built",0,[90],[2],9],
		[10,"cow_level",0,[1500,2500,4000],[3,4,5],10],[11,"cow_feeder_level",1,[150,350],[1,1],10],
		[12,"sheep_level",0,[1000,1800,3000],[3,4,5],12],[13,"sheep_feeder_level",1,[150,350],[1,1],12],[14,"orchard_level",0,[300,600,1000],[2,3,4],14]
	]
	check(Buildings.OPERATIONS.size()==14,"All existing construction operations")
	var seen_builds: Dictionary={}
	var seen_actions: Dictionary={}
	for row in expected:
		var spec: Dictionary=Buildings.OPERATIONS[row[0]]
		check(BuildingRules.valid_definition(spec) and spec.field==row[1] and spec.site==row[5],"Definition and site "+str(row[0]))
		check(not seen_builds.has(spec.id) and not seen_actions.has(spec.action),"Unique building and action ID")
		seen_builds[spec.id]=true
		seen_actions[spec.action]=true
		var building_state: Dictionary={"day":5}
		for key in spec.requires: building_state[key]=spec.requires[key]
		for i in range(row[3].size()):
			var level: int=int(row[2])+i
			building_state[spec.field]=bool(level) if spec.boolean else level
			check(BuildingRules.quote(spec,building_state)==Vector2i(row[3][i],row[4][i]),"Original quote "+str(row[0])+"/"+str(level))
			check(BuildingRules.next_value(spec,building_state)==(true if spec.boolean else level+1),"Completion state")
			check(Construction.valid_saved_job(building_state,{"kind":row[0],"remaining":row[4][i],"start_day":6}),"Valid saved construction")
		building_state[spec.field]=true if spec.boolean else int(row[2])+row[3].size()
		check(BuildingRules.quote(spec,building_state)==Vector2i.ZERO,"No further upgrade")
		for key in spec.requires:
			building_state[spec.field]=false if spec.boolean else row[2]
			building_state[key]=0
			check(BuildingRules.quote(spec,building_state)==Vector2i.ZERO,"Prerequisite blocks build")
	var workshop := {"id":"fixture:workshop","site":99,"field":"workshop_level","boolean":false,"min_level":0,"prices":[300,600],"days":[2,4],"requires":{"house_level":2},"action":9999}
	check(BuildingRules.valid_definition(workshop),"Test-only workshop definition")
	check(BuildingRules.quote(workshop,{"workshop_level":0,"house_level":1})==Vector2i.ZERO,"Workshop locked")
	check(BuildingRules.quote(workshop,{"workshop_level":1,"house_level":2})==Vector2i(600,4),"Generic workshop level")
	# Render and input share the historic pixel geometry at phone and desktop sizes.
	for viewport in [Vector2(420,800),Vector2(960,650),Vector2(800,420)]:
		var scale: float=clampf(minf(viewport.x/420.0,viewport.y/520.0),0.72,1.6)
		check(Layout.camera_rect(viewport,scale)==Rect2(Vector2(viewport.x-116*scale,58*scale),Vector2(108,34)*scale),"View hit geometry")
		check(not Layout.pause_rect(viewport,scale).intersects(Layout.camera_rect(viewport,scale)),"Pause and camera hit geometry separated")
		check(not Layout.joystick_zone(viewport,scale).has_point(Layout.use_center(viewport,scale)) or not Layout.landscape(viewport),"Landscape Use outside joystick")
		check(Layout.joystick_zone(viewport,scale).position.x>=viewport.x*.5,"Joystick starts on right")
		check(is_equal_approx(Layout.joystick_zone(viewport,scale).position.y,viewport.y*2.0/3.0),"Joystick starts in bottom third")
		check(Layout.bottom_tool_y(viewport,scale)==viewport.y-56*scale,"Toolbar priority geometry")
	var obstacles: Array=[{"center":Vector2(2,2),"half":Vector2(.5,.5),"ellipse":false,"delivery":false}]
	var no_delivery: Callable=func(): return 0
	check(not Motion.can_step(obstacles,Vector2(1,2),Vector2(1.7,2),.23,no_delivery),"Blocked wall")
	check(Motion.can_step(obstacles,Vector2(1.7,2),Vector2(1.5,2),.23,no_delivery),"Escape from obstacle")
	var stop_at: Vector2=Motion.move_on_ground(obstacles,Vector2(1,2),Vector2(2,0),.23,-8,30,no_delivery)
	check(stop_at.x<1.5 and stop_at.x>1.0,"Substeps prevent tunneling")
	obstacles[0].delivery=true
	check(Motion.can_step(obstacles,Vector2(1,2),Vector2(1.7,2),.23,no_delivery),"Empty delivery spot is traversable")
	# Verify dependency ordering and ownership without installing a playable DLC.
	var content := Content.new()
	var dlc := {"id":"fixture","version":1,"free":false,"dependencies":["halfling"],"maps":["fixture:valley"],"races":["fixture:farmer"]}
	check(content.register_batch([dlc,BasePack.manifest()])=="" and content.load_order==["halfling","fixture"],"Dependency order")
	check(content.accessible("halfling") and not content.accessible("fixture"),"Installed is not owned")
	content.owned.append("fixture")
	check(content.accessible("fixture"),"Explicit ownership")
	var missing := {"id":"missing_test","version":1,"free":true,"dependencies":["absent"],"maps":[],"races":[]}
	check(content.register_batch([missing])!="" and not content.packs.has("missing_test"),"Missing dependency atomic rejection")
	var cycle_a := {"id":"cycle_a","version":1,"free":true,"dependencies":["cycle_b"],"maps":[],"races":[]}
	var cycle_b := {"id":"cycle_b","version":1,"free":true,"dependencies":["cycle_a"],"maps":[],"races":[]}
	check(content.register_batch([cycle_a,cycle_b])!="" and not content.packs.has("cycle_a"),"Cycle atomic rejection")
	check(content.compatibility_error({"map":"fixture:valley","race":"fixture:farmer","packs":{"fixture":1,"halfling":1}},Map.ID,Map.RACE_ID)!="","Unimplemented map is never loaded")
	var positions := Map.plot_positions()
	check(positions.size()==24 and positions[0]==Vector2(5,3) and positions[11]==Vector2(8,5) and positions[12]==Vector2(10,3) and positions[23]==Vector2(13,5),"Stable base plot indices")
	var registry := Registry.new()
	check(registry.register("halfling", Items.definitions(), Crops.CROPS) == "", "Register base items")
	check(registry.bag_keys.size() == 44 and registry.items.size() == 51, "All carried items and equipment")
	for crop in Crops.CROPS.values():
		check(registry.by_key.has(crop.product_key) and registry.by_key.has(crop.seed_key), "Catalog references")
	for kind in Recipes.MILL:
		check(ProductionRules.valid_definition(Recipes.MILL[kind],registry),"Valid quern recipe")
	check(ProductionRules.duration(Recipes.MILL[0],3)==4.5 and ProductionRules.duration(Recipes.MILL[1],2)==4.0,"Original grinding durations")
	var reserved: Array=[]
	check(Tasks.reserve(reserved,"site:1",2),"First crew")
	check(not Tasks.reserve(reserved,"site:1",2),"No duplicate target")
	check(Tasks.reserve(reserved,"site:3",2) and not Tasks.reserve(reserved,"site:9",2),"Crew limit")
	check(Tasks.remaining_after_dawn(2,5,5)==2 and Tasks.remaining_after_dawn(2,5,6)==1,"Full work days preserved")
	var sample := {"key":"sample","name":"Sample","category":"metal","icon":"stone","stack":7,"stores":["bag"]}
	check(registry.register("fixture", [sample, sample], {}) != "" and registry.items.size() == 51, "Atomic duplicate rejection")
	check(registry.register("fixture", [sample], {}) == "" and registry.items.has("fixture:sample"), "Namespaced extension")
	sample.crop = "absent"
	check(registry.register("invalid", [sample], {}) != "", "Reject broken crop reference")
	check(registry.price("carrots", 3, true) == 9 and registry.price("carrots", 3) == 8, "Winter spread")
	var farm = load("res://Farm.tscn").instantiate()
	root.add_child(farm)
	var legacy_path := ProjectSettings.globalize_path("res://../Tests/fixtures/alpha-0.22.9.save")
	var old: Dictionary = farm.read_single_save(legacy_path)
	check(not old.is_empty() and farm.restore_state(old), "Load actual Alpha 0.22.9 binary fixture")
	check(farm.gold == 4121 and farm.cellar_carrots == 17 and farm.egg_stock[2] == 3 and farm.delivered_feed == 9, "Legacy assets survive")
	check(farm.mill_pending == 3 and farm.mill_queue.size() == 1 and farm.construction_jobs.size() == 1, "Legacy jobs survive")
	var path := "user://architecture-fixture.save"
	check(farm.write_save(path), "Persist migrated state")
	var restored: Dictionary = farm.read_single_save(path)
	var original: Dictionary = farm.snapshot_state()
	check(restored == original and farm.restore_state(restored), "Exact legacy snapshot after disk round trip")
	var f := FileAccess.open(path,FileAccess.READ)
	var payload: Dictionary = f.get_var(false)
	f.close()
	check(payload.schema == farm.SAVE_SCHEMA and payload.content.map==Map.ID and payload.content.race==Map.RACE_ID and payload.content.packs=={"halfling":1} and not payload.state.has("cellar_carrots") and payload.state.stores.cellar["halfling:carrots"] == 17, "Store canonical IDs once")
	var legacy_pack: Dictionary=payload.duplicate(true)
	legacy_pack.content={"map":Save.LEGACY_PACK+":greenhill","race":Save.LEGACY_PACK+":"+Save.LEGACY_PACK,"packs":{Save.LEGACY_PACK:1}}
	for store in legacy_pack.state.stores.values():
		for id in store.keys():
			store[id.replace("halfling:",Save.LEGACY_PACK+":")]=store[id]
			store.erase(id)
	var legacy_file:=FileAccess.open(path+".old",FileAccess.WRITE)
	legacy_file.store_var(legacy_pack,false)
	legacy_file.close()
	check(farm.read_single_save(path+".old")==original,"Pre-rename pack retains map, inventory and farm")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".old"))
	# Finish both jobs from the real migrated fixture without charging wheat again.
	var wheat_before: int=farm.wheat
	var feed_expected: int=farm.mill_ready
	var flour_expected: int=farm.mill_flour_ready
	var active_recipe: Dictionary=Recipes.MILL[farm.mill_kind]
	feed_expected+=farm.mill_pending*int(active_recipe.outputs.get("feed",0))
	flour_expected+=farm.mill_pending*int(active_recipe.outputs.get("flour",0))
	for job in farm.mill_queue:
		var recipe: Dictionary=Recipes.MILL[job.kind]
		feed_expected+=int(job.count)*int(recipe.outputs.get("feed",0))
		flour_expected+=int(job.count)*int(recipe.outputs.get("flour",0))
	Production.finish_for_sleep(farm)
	check(farm.mill_pending==0 and farm.mill_queue.is_empty() and farm.wheat==wheat_before and farm.mill_ready==feed_expected and farm.mill_flour_ready==flour_expected,"Restored production completes once without paying twice")
	Production.finish_for_sleep(farm)
	check(farm.mill_ready==feed_expected and farm.mill_flour_ready==flour_expected,"No repeated output")
	check(farm.restore_state(original),"Restore original scenario after production test")
	# Generic multi-input fixture uses real stock, but adds no playable recipe.
	var fixture_recipe := {"id":"fixture:mix","station":"fixture:station","inputs":{"wheat":2,"carrots":1},"outputs":{"flour":1},"output_store":"mill","base_seconds":1.0,"batch_seconds":1.0}
	farm.stock.put(farm,"bag","wheat",5)
	farm.stock.put(farm,"bag","carrots",0)
	check(ProductionRules.reserve_inputs(farm,fixture_recipe,2)==0 and farm.wheat==5,"Missing second input cannot consume first")
	farm.stock.put(farm,"bag","carrots",1)
	check(ProductionRules.reserve_inputs(farm,fixture_recipe,2)==1 and farm.wheat==3 and farm.carrots==0,"Atomic multi-input reservation")
	check(farm.restore_state(original),"Restore stock after isolated recipe test")
	sample.erase("crop")
	sample.stores = ["bag","cellar"]
	check(farm.content_registry.register_batch([dlc])=="","Install fixture manifest")
	farm.content_registry.owned.append("fixture")
	check(farm.item_registry.register("fixture",[sample],{}) == "", "Install isolated test item")
	farm.stock.configure(farm.item_registry)
	farm.stock.put(farm,"cellar","fixture:sample",80)
	check(farm.stock.transfer(farm,"cellar","bag","fixture:sample",4) == 4, "Move extension stock")
	check(farm.stock.transfer(farm,"bag","bag","fixture:sample",9) == 0, "Reject self transfer")
	check(farm.stock.transfer(farm,"bag","pantry","fixture:sample",9) == 0, "Reject wrong warehouse")
	check(farm.write_save(path), "Write extension stock")
	farm.stock.put(farm,"bag","fixture:sample",0)
	check(farm.restore_state(farm.read_save(path)) and farm.bag_count("fixture:sample") == 4, "Restore registered extension stock")
	# A missing pack must block fallback and preserve primary AND backup bytes.
	var primary_bytes:=FileAccess.get_file_as_bytes(path)
	var backup_bytes:=FileAccess.get_file_as_bytes(path+".bak")
	farm.content_registry.owned.erase("fixture")
	check(farm.read_save(path).is_empty() and not Save.refresh_block(farm,path).is_empty(),"Unavailable DLC blocks fallback")
	check(not farm.write_save(path),"Unavailable DLC blocks overwrite")
	check(FileAccess.get_file_as_bytes(path)==primary_bytes and FileAccess.get_file_as_bytes(path+".bak")==backup_bytes,"Both save copies unchanged")
	farm.content_registry.owned.append("fixture")
	check(not farm.read_save(path).is_empty(),"Reinstated content restores access")
	# Migrate a real schema-22 payload, preserving all quantities.
	var old22: Dictionary=Save.read_payload(path)
	old22.erase("content")
	old22.schema=22
	var old22_path: String=path+".v22"
	var old22_file:=FileAccess.open(old22_path,FileAccess.WRITE)
	old22_file.store_var(old22,false)
	old22_file.close()
	check(farm.read_single_save(old22_path)==farm.read_single_save(path),"Schema 22 compatibility")
	farm.content_registry.owned.erase("fixture")
	check(farm.read_save(old22_path).is_empty() and not farm.write_save(old22_path),"Schema 22 unavailable items protected")
	farm.content_registry.owned.append("fixture")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(old22_path))
	# Unsupported future saves, including a protected backup, must survive byte for byte.
	var protected_path: String=path+".protect"
	var future: Dictionary=Save.read_payload(path)
	future.schema=farm.SAVE_SCHEMA+1
	var future_file:=FileAccess.open(protected_path+".bak",FileAccess.WRITE)
	future_file.store_var(future,false)
	future_file.close()
	var good_file:=FileAccess.open(protected_path,FileAccess.WRITE)
	good_file.store_var(Save.read_payload(path),false)
	good_file.close()
	var protected_primary:=FileAccess.get_file_as_bytes(protected_path)
	var protected_backup:=FileAccess.get_file_as_bytes(protected_path+".bak")
	var previous_path: String=farm.save_path
	var previous_session: bool=farm.session_active
	farm.save_path=protected_path
	farm.session_active=false
	var protected_gold: int=farm.gold
	check(farm.read_save(protected_path).is_empty() and not farm.save_blocked.is_empty(),"Newer backup protects whole save slot")
	farm.start_new_session()
	check(not farm.session_active and farm.gold==protected_gold,"Protected save prevents new session")
	check(not farm.write_save(protected_path),"Protected backup prevents overwrite")
	check(FileAccess.get_file_as_bytes(protected_path)==protected_primary and FileAccess.get_file_as_bytes(protected_path+".bak")==protected_backup,"Future backup and primary bytes survive")
	farm.save_path=previous_path
	farm.session_active=previous_session
	farm.save_blocked=""
	# A malformed warehouse must be rejected cleanly, not cause an iteration error.
	var bad: Dictionary=Save.read_payload(path)
	bad.state.stores.bag=42
	var bad_file:=FileAccess.open(protected_path,FileAccess.WRITE)
	bad_file.store_var(bad,false)
	bad_file.close()
	var valid_backup:=FileAccess.open(protected_path+".bak",FileAccess.WRITE)
	valid_backup.store_var(Save.read_payload(path),false)
	valid_backup.close()
	check(farm.read_single_save(protected_path).is_empty(),"Reject malformed warehouse")
	check(farm.read_save(protected_path)==farm.read_single_save(path),"Recover valid backup from malformed warehouse")
	bad=Save.read_payload(path)
	bad.schema={"invalid":true}
	bad_file=FileAccess.open(protected_path,FileAccess.WRITE)
	bad_file.store_var(bad,false)
	bad_file.close()
	check(farm.read_single_save(protected_path).is_empty() and not farm.read_save(protected_path).is_empty(),"Reject malformed schema type and recover backup")
	# Shop cards mirror existing partial-fill orders and never change state on scroll.
	farm.open_menu(farm.ORDER_SEEDS_MENU)
	farm.gold=43
	farm.merchant_pending=false
	farm.quantity=99
	var shop=preload("res://UI/ShopCards.gd")
	var q: Vector2i=shop.quote(farm,"seeds")
	check(q.x==mini(99,farm.gold/q.y),"Card quote matches affordable quantity")
	check(shop.entries(farm).size()==Trade.SEED_MENU.size(),"One card per seed")
	var before_scroll: Dictionary=farm.snapshot_state()
	farm.shop_panel.sync(Rect2(10,100,500,140),1.0)
	check(farm.shop_panel.max_offset>0.0,"Long shop clips and scrolls")
	farm.shop_panel.scroll_to(55)
	check(is_equal_approx(farm.shop_panel.offset,55.0),"Continuous pixel scroll")
	check(farm.snapshot_state()==before_scroll,"Scrolling changes no farm data")
	var old_gold: int=farm.gold
	var old_ordered: int=farm.stock.amount(farm,"orders","seeds")
	farm.menu_action(10)
	check(farm.gold==old_gold-q.x*q.y and farm.stock.amount(farm,"orders","seeds")==old_ordered+q.x,"Card quote matches existing transaction")
	farm.close_menu()
	check(not farm.shop_panel.visible,"Shop hides on close")
	# Undo the partial purchase so later catalog tests start with the original budget and orders.
	farm.cancel_order(0, q.x)
	check(farm.gold == old_gold and farm.stock.amount(farm, "orders", "seeds") == old_ordered, "Cancelling the card purchase restores gold and seed orders")
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(protected_path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(protected_path+suffix))
	# Compare catalog prices with every legacy item order index.
	farm.day = 1
	farm.merchant_pending = false
	for kind in Trade.ITEM_ORDER_KEYS:
		check(Trade.item_order_price(farm,kind) == farm.ORDER_PRICES[kind], "Base order price %d" % kind)
	var before_gold: int = farm.gold
	var before_order: int = farm.stock.amount(farm,"orders","seeds")
	check(Trade.place_item_order(farm,"seeds",3) == 3, "Catalog order")
	check(farm.gold == before_gold-6 and farm.stock.amount(farm,"orders","seeds") == before_order+3, "Order reserves money once")
	farm.cancel_order(0,2)
	check(farm.gold == before_gold-2 and farm.stock.amount(farm,"orders","seeds") == before_order+1, "Partial refund")
	var sale_fixture := {"key":"sale","name":"Sale fixture","category":"crop","icon":"stone","stack":20,"stores":["bag","shipment"],"sell":7,"season_prices":[7,8,9,10]}
	check(farm.item_registry.register("fixture",[sale_fixture],{}) == "", "Register isolated sale item")
	farm.stock.configure(farm.item_registry)
	farm.stock.put(farm,"bag","fixture:sale",3)
	var before_quote: int = farm.shipment_value()
	check(Trade.pack_product(farm,"fixture:sale",2) == 2, "Generic packing")
	check(farm.shipment_value() == before_quote+14, "Registry shipment valuation")
	farm.day = 29
	farm.merchant_pending = true
	check(farm.shipment_value() == before_quote+14, "Shipment quote across season boundary")
	check(Trade.pack_product(farm,"fixture:sale",1) == 0 and Trade.place_item_order(farm,"seeds",1) == 0, "Closed merchant blocks mutations")
	farm.merchant_pending = false
	# Existing menu actions use the same registry prices, not duplicated constants.
	farm.day = 1
	farm.item_registry.by_key["seeds"].buy = 4
	var menu_gold: int = farm.gold
	var menu_order: int = farm.ordered_seeds
	farm.open_menu(farm.ORDER_SEEDS_MENU)
	farm.quantity = 2
	farm.menu_action(10)
	check(farm.gold == menu_gold-8 and farm.ordered_seeds == menu_order+2, "Menu uses registry purchase price")
	farm.cancel_order(0,2)
	check(farm.gold == menu_gold and farm.ordered_seeds == menu_order, "Menu order refund uses registry price")
	farm.item_registry.by_key["seeds"].buy = 2
	# Empty the bag for deterministic delivery and egg grade tests.
	for key in farm.item_registry.bag_keys:
		farm.stock.put(farm,"bag",key,0)
	for key in Trade.delivery_keys(farm):
		farm.stock.put(farm,"deliveries",key,0)
	farm.stock.put(farm,"deliveries","wheat",7)
	farm.collect_delivery()
	farm.collect_delivery()
	check(farm.wheat == 7 and farm.delivery_item_count() == 0, "Repeated delivery cannot duplicate stock")
	farm.stock.put(farm,"bag","egg_2",4)
	var prior_grade: int = farm.egg_shipping[2]
	var prior_eggs: int = farm.shipping_eggs
	farm.pack_all_eggs()
	check(farm.eggs == 0 and farm.egg_shipping[2] == prior_grade+4 and farm.shipping_eggs == prior_eggs+4, "Pack all preserves grades and totals")
	farm.pack_all_eggs()
	check(farm.shipping_eggs == prior_eggs+4, "Repeated egg packing cannot duplicate stock")
	# Exercise the real _input dispatch route, not only direct press helpers.
	farm.close_menu()
	farm.screen=Vector2(420,800)
	farm.ui=1.0
	farm.work_index=-1
	farm.finger=-99
	farm.joy=Vector2.ZERO
	var touch:=InputEventScreenTouch.new()
	touch.index=17
	touch.position=Vector2(260,600)
	touch.pressed=true
	farm._input(touch)
	check(farm.finger==17 and farm.joy_origin==touch.position,"Touch starts floating joystick")
	var drag:=InputEventScreenDrag.new()
	drag.index=17
	drag.position=Vector2(297,600)
	farm._input(drag)
	check(farm.joy.distance_to(Vector2.RIGHT)<.001,"Touch drag drives joystick")
	touch.pressed=false
	farm._input(touch)
	check(farm.finger==-99 and farm.joy==Vector2.ZERO,"Touch release stops movement")
	var old_camera: int=farm.camera_mode
	touch.position=farm.camera_button_rect().get_center()
	touch.pressed=true
	farm._input(touch)
	check(farm.camera_mode==(old_camera+1)%farm.CAMERA_NAMES.size() and farm.finger==-99,"Touch camera button never starts joystick")
	touch.pressed=false
	farm._input(touch)
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	farm.queue_free()
	# Exercise real menu, sleep and recovery paths in a separate save slot.
	var slot := "user://daily-history-test.save"
	var daily = load("res://Farm.tscn").instantiate()
	root.add_child(daily)
	daily.save_path=slot
	daily.save_enabled=true
	daily.start_new_session()
	for d in range(1,6):
		daily.gold=100+d
		daily.next_day()
	check(daily.day==6,"Five sleeps advance to day six")
	for i in range(3):
		var copy: Dictionary=daily.read_single_save(slot+Save.BACKUPS[i])
		check(copy.get("day")==5-i and copy.get("gold")==105-i,"Archive last changes on day %d" % (5-i))
	var previous := FileAccess.get_file_as_bytes(slot+".bak")
	daily.save_tick=2.0
	daily.continue_session()
	check(daily.save_tick==2.0,"Continue leaves a healthy save untouched")
	daily.gold=555
	daily.save_progress()
	daily.save_progress()
	check(FileAccess.get_file_as_bytes(slot+".bak")==previous,"Continue and autosaves preserve yesterday")
	for suffix in ["",".bak",".bak2"]:
		var damaged := FileAccess.open(slot+suffix,FileAccess.WRITE)
		damaged.store_var({})
		damaged.close()
		var history_day: int=5-["",".bak",".bak2"].find(suffix)
		check(daily.read_save(slot).get("day")==history_day,"Recover newest intact day %d" % history_day)
	daily.continue_session()
	check(daily.day==3 and daily.read_single_save(slot).get("gold")==103,"Restore primary from third backup")
	daily.start_new_session()
	check(daily.read_save(slot).get("day")==1,"New game starts fresh")
	for suffix in Save.BACKUPS:
		check(not FileAccess.file_exists(slot+suffix),"New game clears old history "+suffix)
	# Compare the fast broad phase to full collision checks, including sliding.
	var world=daily.scene_3d
	var delivery:=Callable(daily,"delivery_item_count")
	var rng:=RandomNumberGenerator.new()
	rng.seed=341
	for obstacle in world.obstacles:
		for trial in range(10):
			var at: Vector2=obstacle.center+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.1,2.1)
			var motion:=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.02,1.2)
			var reference:=Motion.move_on_ground(world.obstacles,at,motion,world.PLAYER_RADIUS,daily.MAP_MIN,daily.MAP_MAX,delivery)
			check(world.move_on_ground(at,motion).is_equal_approx(reference),"Nearby collision filter preserves motion")
	world.set_quality(0)
	check(world.sphere_mesh.radial_segments==12 and not world.daylight.shadow_enabled,"Low mode reduces geometry and shadows")
	world.set_quality(1)
	check(world.sphere_mesh.radial_segments==16 and world.sphere_mesh.rings==9 and world.cylinder_mesh.radial_segments==20 and world.daylight.shadow_enabled,"Standard restores mesh detail")
	var old_player: Vector2=daily.player
	var old_mode: int=daily.mode
	for tool in [daily.HOE_MODE,daily.AXE_MODE,daily.PICK_MODE,0,1,2,daily.HARVEST_MODE]:
		daily.mode=tool
		for plot in daily.plots:
			daily.player=plot.uv+Vector2(.6,.4)
			var target_plot := -1
			var best: float=daily.PLOT_USE_RANGE+.0001
			for i in range(daily.plots.size()):
				if not daily.plot_can_use(i,tool): continue
				var distance: float=daily.player.distance_to(daily.plots[i].uv+Vector2(.5,.5))
				if distance<best:
					best=distance
					target_plot=i
			check(daily.nearest_work_plot()==target_plot,"Nearest eligible plot matches exhaustive search")
	daily.player=old_player
	daily.mode=old_mode
	daily.gold=0
	daily.seeds=0
	daily.wheat_seeds=0
	daily.day=29
	daily.cabbage_seeds=1
	daily.delivered_cabbage_seeds=1
	check(daily.recovery_available(),"Summer cabbage seeds cannot block relief")
	daily.delivered_wheat_seeds=1
	check(not daily.recovery_available(),"Usable deliveries block relief")
	daily.delivered_wheat_seeds=0
	daily.request_recovery()
	check(daily.seeds==3 and daily.gold==0,"Summer relief provides plantable seeds")
	daily.day=78
	check(daily.menu_action_icon(237)=="carrot_seed","Seed relief icon during planting season")
	check(not daily.recovery_available(),"Carrots still mature on final autumn morning")
	daily.day=79
	check(daily.menu_action_icon(237)=="coin","Coin relief icon before winter")
	daily.plots[0].crop="carrot"
	daily.plots[0].age=1
	check(not daily.recovery_available(),"Existing crop can still mature")
	daily.plots[0].age=0
	check(daily.recovery_available(),"Doomed seedlings do not block aid")
	daily.plots[0].age=-1
	daily.plots[0].crop=""
	daily.request_recovery()
	check(daily.gold==6 and daily.seeds==3,"Late autumn grants coins instead of unusable seeds")
	daily.gold=0
	daily.day=85
	daily.save_progress()
	daily.relief_day=0
	daily.continue_session()
	check(daily.relief_day==79 and not daily.recovery_available(),"Winter grant limit survives reload")
	daily.day=113
	check(not daily.recovery_available(),"Spring seeds become usable again")
	daily.day=197
	daily.carrots=1
	check(not daily.recovery_available(),"Sellable produce blocks winter grant")
	daily.carrots=0
	daily.open_menu(0)
	daily.menu_action(237)
	check(daily.gold==6 and daily.relief_day==197,"New winter allows a new trading post grant")
	for suffix in ["",".tmp",".bak",".bak2",".bak3"]:
		if FileAccess.file_exists(slot+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	daily.queue_free()
	await process_frame
	var menu_test=load(get_script().resource_path.get_base_dir().path_join("menu_layout.gd"))
	await menu_test.run(self)
	print("ARCHITECTURE ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
