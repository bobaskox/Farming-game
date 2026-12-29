extends SceneTree
# Headless CPU measurements. File writes use isolated benchmark paths.
func _initialize() -> void:
	call_deferred("run")

func measure(label: String, action: Callable, count: int) -> void:
	for i in range(10): action.call(i)
	var times: Array[float]=[]
	for trial in range(7):
		var start:=Time.get_ticks_usec()
		for i in range(count): action.call(i)
		times.append(float(Time.get_ticks_usec()-start)/count)
	times.sort()
	print("METRIC ",label," ",times[3])

func run() -> void:
	var f=load("res://Farm.tscn").instantiate()
	root.add_child(f)
	f.set_process(false)
	f.save_enabled=false
	# The same headless workloads must not allocate actual audio playback devices.
	if is_instance_valid(f.crow_audio) or is_instance_valid(f.pig_audio) or is_instance_valid(f.flock_audio):
		push_error("Unexpected audio player in headless benchmark")
		quit(1)
		return
	# Identical quantiles for the old and new pig distributions on both maps.
	# Confirm that increasing twin frequency does not change housing requirements.
	if f.LivestockRules.SPECIES.pig.birth_reserve!=2:
		push_error("Expected two reserved pig places")
		quit(1)
		return
	var litter:=[0,0]
	measure("pig_litters",func(_i):
		var singles:=0
		var twins:=0
		for j in 100:
			match f.LivestockRules.birth_count("pig",(j+.5)/100.0):
				1: singles+=1
				2: twins+=1
		litter[0]=singles
		litter[1]=twins,50)
	var expected:=roundi(100.0*f.LivestockRules.SPECIES.pig.birth_weights[0])
	if litter!=[expected,100-expected]:
		push_error("Pig litter distribution does not match configured weights")
		quit(1)
		return
	# The candidate enables the real fixed playback pool on the dummy driver
	# during the same headless paths that were silent in the released version.
	# Normal/full walk, rain/snow and pet thus include scheduled soundscape mix/effects.
	var has_soundscape:bool=f.get_script().get_script_constant_map().has("FarmSoundscape")
	if has_soundscape:
		f.soundscape=f.FarmSoundscape.new()
		f.soundscape.setup(f)
	for full in [false,true]:
		var tag: String="full" if full else "normal"
		f.sandbox_mode=full
		if f.has_method("set_profile"): f.set_profile(f.HUMAN)
		var path: String="user://ci-%s-%d-%d.save" % [tag,OS.get_process_id(),Time.get_ticks_usec()]
		f.save_path=path
		f.start_new_session()
		# Preserve the explicitly isolated benchmark path across new-session setup.
		if f.save_path!=path or f.profile!=f.HUMAN:
			push_error("Session changed isolated benchmark save path")
			quit(1)
			return
		if not f.session_active or (full and f.gold!=f.FullFarm.Gold):
			push_error("Missing benchmark fixture")
			quit(1)
			return
		f.joy=Vector2.RIGHT
		measure(tag+"_walk",func(i):
			if i%50==0: f.player=Vector2(4,6.65)
			f._process(1.0/60.0),100)
		if has_soundscape and (not f.soundscape.music.playing or not f.soundscape.ambience.playing):
			push_error("Soundscape missing during walking benchmark")
			quit(1)
			return
		f.joy=Vector2.ZERO
		measure(tag+"_menu",func(_i):
			f.open_menu(f.PIG_PEN_MENU)
			f.close_menu(false),100)
		# Compare the complete trip through the counter with direct legacy access.
		var service=f.get_script().get_script_constant_map().get("MILL_SERVICE",-1)
		var unlocked: bool=f.mill_built
		f.mill_built=true
		measure(tag+"_milling",func(_i):
			if service>=0:
				f.open_menu(0)
				f.menu_action(service)
			else: f.open_menu(f.MILL_MENU)
			f.scene_3d.update_scene(.016),40)
		# Opening the service must still work with empty cattle/sheep pens.
		if not full and (not f.scene_3d.cow_models.is_empty() or not f.scene_3d.sheep_models.is_empty()):
			push_error("Unexpected animal models in unbuilt pens")
			quit(1)
			return
		if f.menu!=f.MILL_MENU or f.scene_3d.has_node("HandQuern") and service>=0:
			push_error("Milling service unavailable or obsolete model present")
			quit(1)
			return
		f.close_menu(false)
		f.mill_built=unlocked
		# Time repeated writes including live checks of the first backup.
		var saves: Array[int]=[]
		for i in range(21):
			f.day_elapsed+=.1
			var start:=Time.get_ticks_usec()
			var ok: bool=f.write_save(path)
			saves.append(Time.get_ticks_usec()-start)
			if not ok:
				push_error("Save benchmark failed")
				quit(1)
				return
		if not FileAccess.file_exists(path+".bak") or f.read_single_save(path+".bak").is_empty():
			push_error("Missing or unusable benchmark backup")
			quit(1)
			return
		saves.sort()
		print("METRIC ",tag,"_save ",saves[10])
		# Current and reference formats must both retain the full orchard pair.
		var written:Dictionary=f.SaveSystem.read_payload(path)
		if written.get("schema")!=f.SAVE_SCHEMA or not written.state.has("orchard_level") or not written.state.has("orchard_plants"):
			push_error("Save benchmark lost orchard fields")
			quit(1)
			return
		if f.read_single_save(path)!=f.snapshot_state():
			push_error("Benchmark round trip failed")
			quit(1)
			return
		for suffix in ["",".bak",".bak2",".bak3",".tmp"]:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	# One watered dawn on 24 single-harvest beds plus quotes for both crops.
	# The reference build uses its two established root crops.
	var roots_added:bool=f.CropCatalog.has_crop("onion")
	var roots=["onion","radish"] if roots_added else ["potato","carrot"]
	var beds_before=f.plots.duplicate(true)
	var quote=[0]
	for i in f.plots.size(): f.plots[i].crop=roots[i%2]
	measure("root_dawn",func(_i):
		for bed in f.plots:
			bed.age=f.crop_days(bed.crop)-1
			bed.wet=true
		f.CropSystem.advance_day(f)
		quote[0]=0
		for crop in roots:
			var rules=f.CropCatalog.rules(crop)
			quote[0]+=f.crop_sale_price(rules.product_key)*f.CropCatalog.harvest_amount(crop,true),100)
	if quote[0]!=(42 if roots_added else 73):
		push_error("Unexpected spring root harvest quote")
		quit(1)
		return
	for bed in f.plots:
		if bed.age!=f.crop_days(bed.crop) or bed.wet:
			push_error("Root crop dawn failed")
			quit(1)
			return
	f.plots.assign(beds_before)
	# Deliberately exceed the sandbox's typical occupancy, up to each pen limit.
	for i in range(f.flock_size(),f.coop_capacity()):
		f.hen_data.append(f.new_bird("Hen",f.LivestockRules.POULTRY.growth))
	f.hens=f.hen_data.size()
	for i in range(f.pig_data.size(),f.pig_capacity()): f.pig_data.append(f.new_pig())
	for i in range(f.cow_data.size(),f.cow_capacity()): f.cow_data.append(f.new_cow(false,true))
	for i in range(f.sheep_data.size(),f.sheep_capacity()): f.sheep_data.append(f.new_sheep(false,true))
	for bed in f.plots:
		bed.crop="carrot"
		bed.age=3
	f.scene_3d.update_scene(0.0)
	f.player=Vector2(8,10)
	for weather in [f.WeatherSystem.RAINY,f.WeatherSystem.SNOWY]:
		f.weather=weather
		measure("rain" if weather==f.WeatherSystem.RAINY else "snow",func(_i): f._process(.016),80)
		if has_soundscape and f.soundscape.current_kind!=(f.soundscape.RAIN if weather==f.WeatherSystem.RAINY else f.soundscape.WINTER):
			push_error("Soundscape weather transition did not complete")
			quit(1)
			return
	measure("pet",func(_i):
		f.hen_data[0].petted=false
		f.call_next_animal(3)
		f.scene_3d.animal_node(0,0).position=Vector3(8.35,0,10)
		f.pet_animal(0,0)
		f.hud_care_left(),50)
	var expected_pending=0
	for group in [3,f.PIG_PEN_MENU,f.COW_LEDGER,f.SHEEP_LEDGER]:
		expected_pending+=f.daily_check_entries(group,false).size()
	if f.hud_care_left()!=expected_pending:
		push_error("HUD mismatch after petting")
		quit(1)
		return
	if not f.hen_data[0].petted:
		push_error("Pet benchmark did not complete")
		quit(1)
		return
	if has_soundscape:
		if f.soundscape.effect.stream!=f.soundscape.Effects.care:
			push_error("Pet effect missing from benchmark")
			quit(1)
			return
		f.soundscape.shutdown()
		for player in [f.soundscape.music,f.soundscape.ambience,f.soundscape.effect]:
			f.remove_child(player)
			player.queue_free()
		f.soundscape=null
	# Time both map starts separately from scene updates. The previous release
	# uses its original farm when multiple profiles are not yet available.
	var herd_fixture:Dictionary={}
	var dawn_fixture:Dictionary={}
	for profile_id in [1,2]:
		if f.has_method("set_profile"): f.set_profile(profile_id)
		f.save_path="user://profile-bench-%d.save" % Time.get_ticks_usec()
		var start:=Time.get_ticks_usec()
		f.start_new_session()
		var duration:=Time.get_ticks_usec()-start
		if duration>8000000 or not f.validate_state(f.snapshot_state()):
			push_error("Farm setup invalid or too slow")
			quit(1)
			return
		print("PROFILE START ",profile_id," us=",duration)
		if profile_id==1:
			herd_fixture=f.snapshot_state()
		elif not f.has_method("stock_label"):
			# The previous sandbox removed these 16 animals. Supply matching
			# live actors from its own full human fixture after save validation.
			# This benchmark never writes this synthetic scene to disk.
			for key in ["hen_data","rooster_data","chick_data","chick_ages","chick_male","nest_records","cow_data","sheep_data","hens","rooster_count","fed","drunk_hens","fed_roosters","drunk_roosters","fed_chicks","drunk_chicks","stored_feed","cow_level","sheep_level","cow_feed_reserve","sheep_feed_reserve","cow_manure_ready","sheep_manure_ready","nest_eggs","fertile_eggs","coop_built","watered","cow_watered","sheep_watered","coop_level","feeder_level","cow_feeder_level","sheep_feeder_level"]:
				if herd_fixture[key] is Array: f.get(key).assign(herd_fixture[key].duplicate(true))
				else: f.set(key,herd_fixture[key])
			f.rebuild_world()
		if f.flock_size()!=8 or f.cow_data.size()!=4 or f.sheep_data.size()!=4:
			push_error("Full livestock fixture incomplete")
			quit(1)
			return
		# Compare the same water and market area, including the animated ripples.
		var pond=f.scene_3d.pond_surface
		var triangles:int=pond.mesh.get_faces().size()/3
		# Both releases must retain the textured path and pond collision.
		var paths:Node3D=f.scene_3d.get_node("FarmPaths")
		if not f.scene_3d.has_node("Cowshed") or not f.scene_3d.has_node("SheepBarn") or not is_instance_valid(f.scene_3d.pig_pen_root):
			push_error("Farm building modules lost full herd structures")
			quit(1)
			return
		if paths.get_child_count()<12 or f.scene_3d.can_step(Vector2(2.1,7.0),Vector2(2.1,8.55)):
			push_error("Landscape route geometry or pond collision changed")
			quit(1)
			return
		print("POND triangles=",triangles)
		if triangles<1 or triangles>650 or f.scene_3d.pond_ripples.size()!=2:
			push_error("Invalid pond geometry")
			quit(1)
			return
		if profile_id==2: dawn_fixture=f.snapshot_state()
		var spawn:Vector2=f.player
		# Verify cached navigation still matches the current animal enclosure.
		var nav:AStarGrid2D=f.scene_3d.animal_nav(false)
		if nav.region.size.x<=0 or nav.region.size.y<=0 or f.scene_3d.animal_nav(false)!=nav:
			push_error("Animal navigation cache unavailable")
			quit(1)
			return
		# The market route traverses the painted paths on both releases. Keep
		# its timed workload identical; verify that no meshes or textures are
		# regenerated during movement, outside the measurement.
		var market_path_root:Node3D=f.scene_3d.get_node("FarmPaths")
		var market_path_assets:Dictionary=f.scene_3d.shared_assets()
		# Both releases must retain the four small, shared baked materials.
		# The watercolor wash must not allocate larger or animated textures.
		for wash_key in ["grass","wood","earth","roof"]:
			var wash_texture:ImageTexture=market_path_assets[wash_key]
			if wash_texture.get_size()!=Vector2(64,64):
				push_error("Unexpected baked material texture dimensions")
				quit(1)
				return
		# Both versions use the same material objects throughout the timed walk.
		var wash_ground_material:StandardMaterial3D=f.scene_3d.material("#91b963")
		var wash_ground_uv:Vector3=wash_ground_material.uv1_scale
		# The candidate benchmark is also run against the previous released project.
		# Only that older implementation lacks the baked meadow; both still walk
		# precisely the same route with identical timing and performance limits.
		var expects_meadow:bool=f.scene_3d.FarmLandscape.get_script_constant_map().has("MEADOW_CELLS")
		var painted_meadow:MeshInstance3D=f.scene_3d.get_node_or_null("PaintedMeadow")
		var meadow_mesh:Mesh=null
		if expects_meadow:
			if not is_instance_valid(painted_meadow):
				push_error("Painted meadow missing from new landscape")
				quit(1)
				return
			meadow_mesh=painted_meadow.mesh
			if meadow_mesh==null or meadow_mesh.get_surface_count()!=1 or meadow_mesh.surface_get_array_len(0)>1089 or not wash_ground_material.vertex_color_use_as_albedo:
				push_error("Painted meadow geometry budget or material exceeded")
				quit(1)
				return
		elif painted_meadow!=null:
			push_error("Unexpected painted meadow in legacy landscape")
			quit(1)
			return
		var market_path_ribbons:Dictionary={}
		var market_path_vertices:=0
		for market_path_part in market_path_root.get_children():
			if not market_path_part is MeshInstance3D or market_path_part.mesh.get_surface_count()!=1:
				push_error("Market path must be a single static mesh per ribbon or detail layer")
				quit(1)
				return
			market_path_vertices+=market_path_part.mesh.surface_get_array_len(0)
			if market_path_part.material_override.albedo_texture==market_path_assets.earth:
				market_path_ribbons[market_path_part]=market_path_part.mesh
		if market_path_ribbons.is_empty() or market_path_root.get_child_count()>16 or market_path_vertices>26000:
			push_error("Market route missing painted paths or exceeding its mesh budget")
			quit(1)
			return
		var market_path_count:int=market_path_root.get_child_count()
		var waypost:Node3D=f.scene_3d.get_node_or_null("HillsWaypost")
		measure("market_human" if profile_id==1 else "market_hills",func(i):
			f.player=Vector2(4.5,6.6+i*.05)
			f._process(.016),60)
		if not is_instance_valid(market_path_root) or market_path_root.get_child_count()!=market_path_count or f.scene_3d.shared_assets().grass!=market_path_assets.grass or f.scene_3d.shared_assets().earth!=market_path_assets.earth:
			push_error("Landscape rebuilt during market movement")
			quit(1)
			return
		if waypost!=f.scene_3d.get_node_or_null("HillsWaypost"):
			push_error("Waypost rebuilt during market movement")
			quit(1)
			return
		for wash_key in ["grass","wood","earth","roof"]:
			if f.scene_3d.shared_assets()[wash_key]!=market_path_assets[wash_key]:
				push_error("Baked material texture replaced during movement")
				quit(1)
				return
		if f.scene_3d.material("#91b963")!=wash_ground_material or wash_ground_material.uv1_scale!=wash_ground_uv or wash_ground_material.albedo_texture!=market_path_assets.grass:
			push_error("Ground paint material changed during movement")
			quit(1)
			return
		if expects_meadow and (not is_instance_valid(painted_meadow) or painted_meadow.mesh!=meadow_mesh or painted_meadow.material_override!=wash_ground_material):
			push_error("Painted meadow rebuilt during market walk")
			quit(1)
			return
		for market_path_part in market_path_ribbons:
			if not is_instance_valid(market_path_part) or market_path_part.mesh!=market_path_ribbons[market_path_part] or market_path_part.material_override.albedo_texture!=market_path_assets.earth:
				push_error("Painted path mesh or texture not reused")
				quit(1)
				return
		if f.stock.get("trade_revision")!=null and f.scene_3d.last_trade_revision!=f.stock.trade_revision:
			push_error("Stale market display")
			quit(1)
			return
		if f.scene_3d.chickens.size()!=f.hens or f.scene_3d.rooster_models.size()!=f.rooster_count or f.scene_3d.chicks.size()!=f.chick_ages.size():
			push_error("Market route lost poultry models")
			quit(1)
			return
		if f.scene_3d.cow_models.size()!=f.cow_data.size() or f.scene_3d.sheep_models.size()!=f.sheep_data.size():
			push_error("Market route lost herd models")
			quit(1)
			return
		if f.player.y<9.5 or not pond.is_visible_in_tree():
			push_error("Market route incomplete")
			quit(1)
			return
		if profile_id==2:
			# Open the same shipping stall through the ordinary interaction. The old
			# game requires the player on foot; the new game allows a saddled rider.
			var mounted:bool=f.Riding.get_script_constant_map().has("SHIPPING_REACH")
			var previous_pony:Dictionary=f.pony_state
			var previous_saddle:bool=f.saddle
			if mounted:
				f.pony_state=f.PonyCare.new_pony()
				f.pony_state.growth=f.PonyCare.GROWTH
				f.saddle=true
			f.player=f.station_position(1)+Vector2(0,1.05)
			measure("hills_shipping_visit",func(_i):
				f.close_menu(false)
				f.riding=mounted
				f.interact_or_pet(),70)
			if f.menu!=1 or f.riding!=mounted:
				push_error("Shipping visit did not open the stall")
				quit(1)
				return
			f.riding=false
			f.pony_state=previous_pony
			f.saddle=previous_saddle
			f.close_menu(false)
		f.player=spawn
		if profile_id==2:
			# Walk along the pond on both revisions, including visible guest animation.
			var duck=pond.get_parent().get_node_or_null("Duck0")
			var initial:Vector3=duck.position if duck else Vector3.ZERO
			var young=pond.get_parent().get_node_or_null("Duckling0")
			var hatchling_start:Vector3=young.position if young else Vector3.ZERO
			measure("pond_walk",func(i):
				f.player=Vector2(3.65,7.8+i*.05)
				f._process(.016),60)
			if (young and young.position.distance_to(hatchling_start)<.1) or f.player.y<10.7 or (duck and duck.position.distance_to(initial)<.1):
				push_error("Pond route or duck animation stalled")
				quit(1)
				return
			f.player=spawn
			# Check the same breeding eligibility across both generations.
			measure("goat_pair",func(_i):
				for index in f.cow_data.size():
					f.cow_breed_ready(index)
				f.TradeSystem.item_order_price(f,17)
				f.crop_sale_price("milk"),100)
			var regional=f.get("dairy_species")=="goat"
			if f.TradeSystem.item_order_price(f,17)!=(200 if regional else 500) or f.crop_sale_price("milk")!=(14 if regional else 20):
				push_error("Incorrect dairy price")
				quit(1)
				return
			if not f.cow_breed_ready(0) or f.cow_breed_ready(1):
				push_error("Goat pairing failed")
				quit(1)
				return
			measure("hills_herds",func(i):
				f.player=Vector2(20,11+i*.22)
				f._process(.016),60)
			if f.scene_3d.cow_models.size()!=4 or f.scene_3d.sheep_models.size()!=4 or f.scene_3d.chickens.size()!=4:
				push_error("Missing livestock rigs")
				quit(1)
				return
			f.player=spawn
			# Bound the new short coat as well as timing the herd walk above.
			for goat in f.scene_3d.cow_models.values():
				if not goat.body.has_node("GuardHair"): continue
				var parts=goat.root.find_children("*","MeshInstance3D",true,false)
				var faces:=0
				for part in parts: faces+=part.mesh.get_faces().size()/3
				if faces<1 or faces>4800 or parts.size()>10:
					push_error("Goat mesh budget exceeded")
					quit(1)
					return
			var avatar=f.scene_3d.get_node("RaceShowcase").models.Halfling
			var actor_faces:=0
			for piece in avatar.find_children("*","MeshInstance3D",true,false):
				if piece.is_visible_in_tree(): actor_faces+=piece.mesh.get_faces().size()/3
			print("HALFLING triangles (single meshes) ",actor_faces)
			if avatar.name=="HalflingFarmer" and (actor_faces<=0 or actor_faces>9000 or avatar.find_children("*","GeometryInstance3D",true,false).size()!=7):
				push_error("Unexpected halfling complexity")
				quit(1)
				return
			measure("halfling_stride",func(i):
				f.joy=Vector2.RIGHT if i%20<10 else Vector2.LEFT
				f._process(.016),60)
			if not f.walking or f.scene_3d.legs[0].rotation.x*f.scene_3d.legs[1].rotation.x>=0:
				push_error("Halfling walk cycle missing")
				quit(1)
				return
			f.joy=Vector2.ZERO
			f.player=spawn
			var animal=f.scene_3d.pigs[0]
			if animal.head.has_node("PigFace"):
				var pieces=animal.root.find_children("*","MeshInstance3D",true,false)
				var pig_triangles:=0
				for piece in pieces:
					pig_triangles+=piece.mesh.get_faces().size()/3
				print("MANGALITSA pig_triangles ",pig_triangles)
				if pieces.size()!=7 or pig_triangles<=0 or pig_triangles>7000:
					push_error("Unexpected Mangalitsa complexity")
					quit(1)
					return
			var start_pos:Vector3=animal.root.position
			var motion={"distance":0.0}
			measure("mangalitsa_walk",func(i):
				animal.state="walk"
				animal.until=f.clock+2
				animal.target=start_pos+Vector3(.5 if i%30<15 else -.5,0,0)
				var before:Vector3=animal.root.position
				f._process(.016)
				motion.distance+=before.distance_to(animal.root.position),60)
			if motion.distance<.1:
				push_error("Mangalitsa did not walk")
				quit(1)
				return
			# Compare the visible geometry nodes under the same home in both releases.
			var house=f.scene_3d.find_child("HalflingBurrow",true,false)
			var geometry:int=house.find_children("*","GeometryInstance3D",true,false).size()
			print("HILLS HOME geometry nodes=",geometry)
			if geometry<1 or (house.has_node("BurrowGarden") and geometry>70):
				push_error("Unexpected Hills home geometry count")
				quit(1)
				return
		if profile_id==1:
			# Include the comparison plaza in the same human-profile frame budget.
			var lineup=f.scene_3d.get_node("RaceShowcase").models
			if lineup.size()!=8 or lineup.Human.scale!=f.scene_3d.farmer.scale:
				push_error("Missing or inconsistent race display")
				quit(1)
				return
			# Bound the static orc geometry, including the repeated arm details.
			var orc_nodes:int=lineup.Orc.find_children("*","GeometryInstance3D",true,false).size()
			print("ORC geometry nodes=",orc_nodes)
			if orc_nodes<1 or orc_nodes>32:
				push_error("Unexpected orc render complexity")
				quit(1)
				return
			# Animate the playable human rig in both releases, including direction changes.
			measure("human_stride",func(i):
				f.joy=Vector2.RIGHT if i%20<10 else Vector2.LEFT
				f._process(.016),60)
			if not f.walking or f.scene_3d.legs[0].rotation.x*f.scene_3d.legs[1].rotation.x>=0:
				push_error("Human walk animation missing")
				quit(1)
				return
			f.joy=Vector2.ZERO
		measure("human_tick" if profile_id==1 else "hills_tick",func(_i): f._process(.016),60)
		if profile_id!=1:
			# Same full rainy herd simulation on both revisions. Visit the goat
			# barn on builds with interiors and verify actual occupancy.
			var previous=f.weather
			f.weather=f.WeatherSystem.RAINY
			f.player=Vector2(18.4,11.65)
			if f.scene_3d.get("lodgings")!=null: f.interact_or_pet()
			measure("shelter_rain",func(_i): f._process(.016),60)
			if f.scene_3d.get("lodgings")!=null:
				if f.animal_room!=4 or f.scene_3d.lodgings.residents.size()!=4:
					push_error("Missing sheltered goats")
					quit(1)
					return
				f.leave_home()
			# Same rainy farm inside the stable, previously empty.
			var lodging=f.scene_3d.lodgings
			f.player=lodging.DOOR
			f.interact_or_pet()
			f.home_position=Vector2(0,.4)
			f.interact_or_pet()
			measure("stable_visit",func(_i): f._process(.016),60)
			if f.animal_room!=6 or (lodging.get_script().get_script_constant_map().has("Pony") and not lodging.room.has_node("HillsPony")):
				push_error("Missing stable or pony")
				quit(1)
				return
			f.leave_home()
			f.weather=previous
			f.update_camera()
	# Identical north slope route and dawn lighting interval on both releases.
	f.day_elapsed=0
	measure("ridge_dawn",func(i):
		f.player=Vector2(1,-3.5-float(i%31)*.1)
		f._process(.016),62)
	if f.day_elapsed<=0 or (f.scene_3d.has_method("ground_height") and f.scene_3d.farmer.position.y<1.2):
		push_error("Dawn ascent incomplete")
		quit(1)
		return
	# The camera and daylight must remain valid during the measured dawn ascent.
	# Both releases execute the same route; the candidate only changes state access.
	if not f.scene_3d.camera.position.is_finite() or f.scene_3d.camera.size<=0 or f.scene_3d.daylight.light_energy<=0:
		push_error("Dawn camera or lighting invalid")
		quit(1)
		return
	# Traverse all three slopes at the same coordinates on both versions.
	measure("ridge_crossing",func(i):
		f.player=Vector2(-7.5+i*.25,-6.0)
		f._process(.016),65)
	if f.scene_3d.farmer.position.y<1.0 or not is_equal_approx(f.scene_3d.farmer.position.y,f.scene_3d.ground_height(f.player)):
		push_error("Eastern slope crossing incomplete")
		quit(1)
		return
	# Identical clear day beside the pond. Older builds animate only visitors.
	f.weather=f.WeatherSystem.SUNNY
	f.player=Vector2(3.9,8.6)
	f.day_elapsed=10
	f.feeding_requested=false
	var live=f.scene_3d.get("outing")
	for i in 260: f._process(.05)
	measure("duck_swim",func(_i): f._process(.016),45)
	if live and (not live.swimming or live.members.is_empty()):
		push_error("No swimming farm duck")
		quit(1)
		return
	# Both builds transfer a real egg per iteration, with disk writes disabled.
	f.player=Vector2(8.1,9.5)
	f.mode=0
	f.interact_or_pet()
	if f.animal_room!=0:
		push_error("Duck house unavailable")
		quit(1)
		return
	f.home_position=Vector2(-1.6,1)
	var old_count=f.egg_stock[0]
	var old_total=f.eggs
	var sample={"quality":0,"fertile":false,"hen_id":f.hen_data[0].id}
	measure("duck_pickup",func(_i):
		f.egg_stock[0]=old_count
		f.eggs=old_total
		f.nest_records.assign([sample])
		f.fertile_eggs=0
		f.nest_eggs=1
		f.collect_eggs()
		f.scene_3d.update_scene(.016),35)
	if f.egg_stock[0]!=old_count+1 or f.nest_eggs!=0:
		push_error("Duck pickup failed")
		quit(1)
		return
	# Same full Hills evening, calendar advance and first morning frames.
	# Restore records in place so each repetition starts with eligible pairs
	# without allocating a new world. Exercise the real random dawn rolls.
	f.leave_home()
	f.illness_rolls_enabled=false
	var events:=[0,0]
	measure("family_dawn",func(_i):
		for key in f.SAVE_FIELDS:
			var v=dawn_fixture[key]
			if v is Array or v is Dictionary: v=v.duplicate(true)
			if key in f.SAVE_ARRAY_FIELDS: f.get(key).assign(v)
			else: f.set(key,v)
		f.next_day()
		for j in 4: f._process(.016)
		if f.get("pair_signals")!=null:
			events[0]+=f.pair_signals.size()
			events[1]+=f.incubating.size(),25)
	# The same real dawn workload also measures the extracted DayCycle facade.
	if f.dawn_production or f.day_elapsed>=1.0:
		push_error("Daily transition did not finish its dawn phase")
		quit(1)
		return
	if f.day!=dawn_fixture.day+1 or (f.get("pair_signals")!=null and (events[0]<=events[1] or events[1]==0)):
		push_error("Missing daily pregnancies or new broods")
		quit(1)
		return
	# Full herd: fill four shared troughs, stock one feeder, then simulate
	# a thirsty herd. Previous build performs the same care via its menus.
	# Give both builds a real desktop area for the deferred family HUD draw.
	# Headless Godot otherwise starts at 64x64, smaller than both HUD bars.
	root.size=Vector2i(1366,768)
	var care=f.scene_3d.get("care_scene")
	f.close_menu()
	f.mode=0
	f.weather=f.WeatherSystem.SUNNY
	var expected_left:=0
	if care and f.get("bucket_level")!=null:
		var units:int=f.flock_size()+f.pig_data.size()+f.cow_data.size()+f.sheep_data.size()
		expected_left=posmod(-units,care.capacity(f))
	measure("well_round",func(_i):
		f.watered=false
		f.pig_watered=false
		f.cow_watered=false
		f.sheep_watered=false
		f.cow_feed_reserve=0
		f.feed=30
		if care:
			f.player=care.WELL+Vector2(0,-1.05)
			f.interact_or_pet()
			for k in care.KINDS:
				for trip in 24:
					if f.bucket_water==0:
						f.player=care.WELL+Vector2(0,-1.05)
						f.interact_or_pet()
					f.player=care.point(f,k,true)+Vector2(0,.76 if k<4 else -.93)
					f.interact_or_pet()
					if f.get(care.WATER[k]): break
			f.player=care.point(f,4,false)+Vector2(0,-.93)
			f.interact_or_pet()
		else:
			for action in [60,100,1331,1431,1330]:
				f.open_menu({60:5,100:f.PIG_WATER_MENU,1331:f.COW_LEDGER,1431:f.SHEEP_LEDGER,1330:f.COW_LEDGER}[action])
				f.menu_action(action)
				f.close_menu(false)
		f.scene_3d.update_scene(.016),30)
	if not f.watered or not f.pig_watered or not f.cow_watered or not f.sheep_watered or f.feed>=30 or (care and f.bucket_water!=expected_left):
		push_error("Incomplete well round")
		quit(1)
		return
	f.cow_watered=false
	f.sheep_watered=false
	f.pig_watered=false
	f.watered=false
	f.day_elapsed=30
	measure("thirsty_herd",func(_i): f._process(.016),50)
	if f.day_elapsed<=30 or f.cow_watered or f.sheep_watered or f.pig_watered or f.watered:
		push_error("Water was automatically replenished")
		quit(1)
		return
	# Same full pen round as the old product commands, including the scene refresh.
	var direct=f.has_method("collect_nearby")
	var world=f.scene_3d
	measure("stock_pickup",func(_i):
		f.milk=0
		f.wool=0
		f.stock.locations.bag.manure=0
		f.manure_ready=1
		f.cow_data[0].milk_ready=1
		f.sheep_data[0].wool_days=3
		var nodes=[world.pig_product_display,world.animal_node(4,0),world.animal_node(5,0)]
		for j in nodes.size():
			var p=nodes[j].global_position
			f.player=Vector2(p.x,p.z)
			if direct: f.collect_nearby()
			else:
				f.open_menu([f.PIG_PRODUCTS_MENU,f.COW_MENU_BASE,f.SHEEP_MENU_BASE][j])
				f.menu_action([136,1334,1434][j])
				f.close_menu(false)
			world.update_scene(.016),30)
	if f.milk!=1 or f.wool<1 or f.bag_count("manure")!=1:
		push_error("Incomplete product round")
		quit(1)
		return
	# Build the same four lists and care summaries on both releases.
	f.daily_care_unlocked=true
	var journal=[0]
	var pending_count:=[0]
	measure("journal",func(_i):
		# Include the uncached HUD total on both versions.
		f.invalidate_care_counts()
		pending_count[0]=f.hud_care_left()
		journal[0]=0
		for pen in [3,f.PIG_PEN_MENU,f.COW_LEDGER,f.SHEEP_LEDGER]:
			var animals=f.LivestockPanel.animal_rows(f,pen,0)
			for row in animals:
				var entry=f.LivestockPanel.entry_for(row.id)
				if row.text.contains("Trust ") and not f.care_line(entry.x,entry.y).is_empty(): journal[0]+=1,50)
	if f.FarmMenus.get_script_method_list().any(func(m): return m.name=="journal_lines"):
		var lines=f.FarmMenus.journal_lines(f)
		if not lines[0].contains("To do: %d "%pending_count[0]) or lines.size()!=1+journal[0]+int(not f.pony_state.is_empty()):
			push_error("Journal summary inconsistent")
			quit(1)
			return
	if journal[0]!=f.flock_size()+f.pig_data.size()+f.cow_data.size()+f.sheep_data.size():
		push_error("Missing journal records")
		quit(1)
		return
	# Compare the same snowy shoreline, with one shovel action on the new build.
	f.day=91
	f.day_elapsed=5
	f.weather=f.WeatherSystem.SNOWY
	f.player=Vector2(2.1,6.81)
	f.update_camera()
	var ice=f.scene_3d.get("winter_pond")
	if ice: f.interact_or_pet()
	# Both builds render the same thaw. Check the additional draw on supported builds.
	var can_draw:bool=ice!=null and ice.has_method("at_bank")
	if can_draw:
		f.bucket_water=0
		f.interact_or_pet()
		if f.bucket_water!=f.Care.capacity(f) or f.scene_3d.gestures.action!="draw":
			push_error("Missing pond refill or animation")
			quit(1)
			return
	measure("winter_pond",func(_i): f._process(.016),45)
	if f.day_elapsed<=5 or (ice and (f.pond_open_day!=91 or ice.sheet.visible or not ice.rim.visible)):
		push_error("Winter pond did not open")
		quit(1)
		return
	# Same full herd and repeated close-range pet with the pose at half a second.
	var pig=f.scene_3d.pigs[0].root
	var pet_record=f.pig_data[0]
	f.day=1
	f.pond_open_day=0
	f.weather=f.WeatherSystem.SUNNY
	f.day_elapsed=30
	f.update_camera()
	measure("herd_response",func(_i):
		f.player=Vector2(pig.position.x,pig.position.z)
		pet_record.petted=false
		f.pet_animal(3,0)
		f.clock+=.5
		f.scene_3d.update_scene(.016),40)
	if not pet_record.petted or f.pet_kind!=3 or f.pet_until<=f.clock:
		push_error("Missing pet response")
		quit(1)
		return
	# Both versions perform a real refill and render a frame mid-pour.
	f.mode=0
	f.player=f.Care.point(f,3,false)+Vector2(0,.76)
	measure("feed_gesture",func(_i):
		f.feed=30
		f.pig_feed_reserve=0
		f.interact_or_pet()
		f.clock+=.4
		f.scene_3d.update_scene(.016),40)
	var motion=f.scene_3d.get("gestures")
	if f.feed>=30 or f.pig_feed_reserve==0 or (motion and (motion.action!="feed" or not motion.props.feed.visible)):
		push_error("Missing refill or gesture")
		quit(1)
		return
	# Resolve four pen tab sets and fit the same product text in a narrow panel.
	var resolved=[0]
	measure("pen_icons",func(_i):
		resolved[0]=0
		for panel in [3,f.PIG_PEN_MENU,f.COW_LEDGER,f.SHEEP_LEDGER]:
			f.menu=panel
			for action in [241,242,243,244,-44]:
				if f.icon_textures.has(f.menu_action_icon(action)): resolved[0]+=1
			f.menu_wrap("Feed in bag: 12   |   Fertilizer: 3",235,16)
		f.menu=-1,60)
	if f.LivestockPanel.get_script_constant_map().has("LEVELS"):
		for k in [0,3,4,5]:
			if f.LivestockPanel.supply(f,k,true).limit!=f.Care.demand(f,k):
				push_error("Inconsistent water display")
				quit(1)
				return
	if resolved[0]!=20:
		push_error("Missing livestock tab glyph")
		quit(1)
		return
	# Navigate to Animals and update the same full farm via keyboard or touch.
	var nav=f.get("menu_keys")
	var right=InputEventKey.new()
	right.physical_keycode=KEY_RIGHT
	right.pressed=true
	var enter=InputEventKey.new()
	enter.physical_keycode=KEY_ENTER
	enter.pressed=true
	var escape := InputEventKey.new()
	escape.physical_keycode=KEY_ESCAPE
	escape.pressed=true
	var back_ok := [true]
	measure("menu_navigation",func(_i):
		f.open_menu(f.TITLE_MENU)
		f.menu_buttons.append({"action":240,"rect":Rect2(18,56,284,44)})
		f._input(enter)
		back_ok[0]=back_ok[0] and f.menu<0
		f.open_menu(f.ORDER_SEEDS_MENU)
		f.shop_panel.sync(Rect2(18,96,284,430),.9)
		back_ok[0]=back_ok[0] and not f.shop_panel.rows.is_empty()
		var back_rect := Rect2(10,6,44,44)
		f.menu_buttons.append({"action":87,"rect":back_rect,"back":true})
		f.FarmInput.modal_begin(f,back_rect.get_center(),0)
		f.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		# Older builds receive a cancellation from the OS. The new build also
		# handles interruption without that release event.
		f.FarmInput.modal_end(f,back_rect.get_center(),0,true)
		if nav:
			f._input(escape)
		else:
			f.FarmInput.press(f,Vector2(32,28),0)
		back_ok[0]=back_ok[0] and f.menu==0
		f.open_menu(3)
		for j in 4:
			f.menu_buttons.append({"action":241+j,"rect":Rect2(j*80,50,78,35)})
		if nav:
			nav.focus(f,f.menu_buttons[0])
			f._input(right)
			f._input(enter)
		else:
			f.FarmInput.press(f,Vector2(110,65),0)
		f.scene_3d.update_scene(.016),40)
	if not back_ok[0] or f.husbandry_tab!=1:
		push_error("Menu navigation did not go back to orders or reach Animals")
		quit(1)
		return
	# Validate the actual ordinary Hills start on both revisions without changing
	# the matched full-herd timing workloads above. The previous release had
	# a single starter pig; the new release has a mature duck pair.
	f.sandbox_mode=false
	f.set_profile(f.HILLS)
	f.save_path="user://starter-bench-%d.save" % Time.get_ticks_usec()
	f.start_new_session()
	if not f.validate_state(f.snapshot_state()) or f.gold!=20 or f.day!=1:
		push_error("Invalid normal Hills starter")
		quit(1)
		return
	# Measure the same approach, dialogue and supply hand-off on both releases.
	measure("starter_welcome",func(_i):
		f.welcome_step=f.Welcome.ARRIVING
		f.day_elapsed=f.MERCHANT_ARRIVAL-.06
		for key in ["seeds","radish_seeds","wheat_seeds","feed"]: f.stock.put(f,"bag",key,0)
		f._process(.04)
		f._process(.04)
		f._process(.016)
		for step in 2: f.advance_welcome(),20)
	if f.in_welcome() or f.seeds+f.radish_seeds+f.wheat_seeds!=12:
		push_error("Welcome did not grant the seed pack once")
		quit(1)
		return
	if f.SeasonSystem.DAYS_PER_SEASON==28 and (f.feed!=14 or f.NIGHT_AT!=300.0 or f.SeasonSystem.year(113)!=2):
		push_error("Unexpected Hills supplies or calendar")
		quit(1)
		return
	var starter_size:int=f.flock_size()+f.pig_data.size()
	if starter_size not in [1,2] or (starter_size==2 and (f.hens!=1 or f.rooster_count!=1 or not f.coop_built or not f.pig_data.is_empty())):
		push_error("Unexpected Hills starter stock")
		quit(1)
		return
	if f.get("pony_state") is Dictionary and not f.pony_state.is_empty():
		push_error("Pony must not be present on day one")
		quit(1)
		return
	if f.get("riding")==true or f.get("saddle")==true:
		push_error("Unexpected day-one rider or equipment")
		quit(1)
		return
	print("HILLS STARTER birds=",f.flock_size()," pigs=",f.pig_data.size())
	# Compare the same walking route through the reserved terrain. In the
	# reference release it is decorative ground; the candidate has 34 slots.
	if f.get("orchard_level")!=null:
		f.orchard_level=3
		f.rebuild_world()
	# Verify the extracted interaction facade without changing the paired route workload.
	if f.get_script().get_script_constant_map().has("Interactions"):
		f.player=f.OrchardState.BOOK_AT
		if f.resolve_use_target()!=f.Interactions.resolve_use_target(f) or f.resolve_use_target().x!=f.OrchardState.BOOK:
			push_error("Interaction facade lost orchard book target")
			quit(1)
			return
	# The candidate keeps the same shared texture dimensions as the reference.
	var terrain_texture:ImageTexture=f.scene_3d.shared_assets().grass
	measure("orchard_access",func(i):
		if i%60==0: f.player=Vector2(23.3,5.8)
		f.player=f.scene_3d.move_on_ground(f.player,Vector2(0,-.18))
		f.scene_3d.update_scene(.016),60)
	if terrain_texture.get_size()!=Vector2(64,64) or f.scene_3d.shared_assets().grass!=terrain_texture:
		push_error("Terrain texture not reused during movement")
		quit(1)
		return
	if f.player.y>-4.7:
		push_error("Orchard access route blocked")
		quit(1)
		return
	# New-only workload: 34 mature plants and real book/task computation.
	if f.get("orchard_level")!=null:
		f.orchard_plants.clear()
		f.day=155
		for slot in f.Orchard.slots(3):
			var spec:Dictionary=f.Orchard.rules(slot.species)
			var record:Dictionary=f.OrchardState.Lifecycle.perennial_state()
			record.ordered_day=1
			record.delivered_day=2
			record.age=spec.growth_days
			record.fruit_progress=spec.fruit_days if 1 in spec.fruit_seasons else 0
			f.orchard_plants[slot.id]=record
		f.rebuild_world()
		measure("orchard_book",func(_i): f.OrchardState.book_lines(f),100)
		measure("orchard_tasks",func(_i): f.OrchardState.tasks(f),100)
		# Both new timings are mandatory for candidates with an Orchard Book.
		if f.OrchardState.book_lines(f).size()!=37 or f.OrchardState.tasks(f).y<=0:
			push_error("Missing mature orchard workload")
			quit(1)
			return
	print("RELEASE BENCH PASS")
	f.queue_free()
	await process_frame
	quit()
