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
	check_audio(farm)
	check(farm.SAVE_PATH!=farm.SANDBOX_SAVE_PATH,"Separate production save paths")
	farm.save_path=normal
	farm.start_new_session()
	check(farm.gold==20 and not farm.coop_built and farm.pig_data.size()==1,"Normal starting game unchanged")
	check_soundscape(farm)
	check(farm.write_save(normal),"Write normal test save")
	var original: Dictionary=farm.read_single_save(normal)
	farm.sandbox_mode=true
	farm.save_path=sandbox
	farm.start_new_session()
	check(farm.gold==farm.FullFarm.Gold,"Sandbox starting gold")
	check_soundscape(farm)
	for operation in farm.Buildings.OPERATIONS.values():
		var expected= true if bool(operation.boolean) else int(operation.min_level)+operation.prices.size()
		if operation.field=="orchard_level": expected=0
		check(farm.get(operation.field)==expected,"Max building: "+str(operation.field))
	for key in farm.TOOL_KEYS: check(farm.get(key)==3,"Max tool: "+key)
	check(farm.daily_care_unlocked and farm.milk_pail and farm.shears and farm.bag_level==4 and farm.land_level==2,"All equipment and expansion unlocked")
	check(farm.home_layout.size()==farm.HomeLayout.IDS.size(),"All furniture present")
	check(farm.pig_data.size()==5 and farm.cow_data.size()==4 and farm.sheep_data.size()==4 and farm.flock_size()==8,"All types represented")
	check(farm.pig_data[0].protected and farm.pig_data[0].name=="Ania","Ania remains protected")
	check(farm.bag_used()<=farm.bag_capacity(),"Inventory fits")
	for key in farm.OrchardState.FRUITS: check(farm.bag_count(key)==0,"Non-Hills sandbox has no fruit")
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
	# Use isolated files, including when switching back to a live session.
	farm.slot_prefix="user://profiles-%d" % Time.get_ticks_usec()
	for full in [false,true]:
		farm.sandbox_mode=full
		farm.session_active=false
		farm.save_enabled=true
		farm.open_menu(farm.TITLE_MENU)
		farm.menu_action(farm.FARMS_MENU)
		farm.menu_action(farm.SELECT_FARM+farm.HUMAN)
		check(farm.profile==farm.HUMAN and farm.session_active,"Open human farm")
		check(farm.scene_3d.has_node("HumanCottage") and farm.scene_3d.farmer.name=="HumanFarmer","Human home and avatar")
		check_human(farm)
		check_session_guards(farm)
		check_modular_actions(farm)
		check(farm.orchard_level==0 and farm.build_quote(farm.Orchard.KIND)==Vector2i.ZERO,"Orchard is Hills only")
		check_natural(farm,full)
		check_water(farm,full)
		check_products(farm,full)
		check_reactions(farm,full)
		check_regional_prices(farm,full)
		check_backup_refresh(farm)
		check_journal(farm,full)
		check_litters(farm)
		check(farm.scene_3d.pond_guests==null,"No Hills wildlife at the human pond")
		check(farm.scene_3d.find_child("MangalitsaCoat",true,false)==null,"No wool on human pigs")
		check(farm.pig_data[0].special_ania and farm.pig_data[0].protected and farm.pig_data[0].name=="Ania" and farm.pig_data[0].coat==0,"Human farm has original pink Ania")
		check(farm.scene_3d.find_children("AniaRibbon","",true,false).size()==1,"Ania alone wears ribbon")
		check(farm.scene_3d.find_child("BurrowGarden",true,false)==null,"No Hills trim on human farm")
		check_landscape(farm)
		farm.gold=357
		farm.open_menu(farm.FARMS_MENU)
		farm.menu_action(farm.SELECT_FARM+farm.HILLS)
		check(farm.profile==farm.HILLS and farm.session_active and farm.gold!=357,"Open separate hills farm")
		check(farm.scene_3d.find_child("AniaRibbon",true,false)==null,"No duplicate Ania on Hills")
		check(farm.coop_built and farm.flock_size()==(8 if full else 2),"Hills starts with a working duck house")
		check((farm.scene_3d.find_child("MangalitsaCoat",true,false)!=null)==full,"Mangalitsa models only for owned pigs")
		if not full:
			check_hills_start(farm)
			check_first_radish_sale(farm)
			check_pony_visit(farm)
		check(farm.plots[0].uv.x<0 and farm.scene_3d.has_node("HalflingBurrow"),"Hills field and home")
		check_halfling(farm)
		check_session_guards(farm)
		check_modular_actions(farm)
		await check_orchard(farm,full)
		if full: check_mangalitsa(farm)
		check_litters(farm)
		check_guests(farm.scene_3d)
		check_lodgings(farm,full)
		check_natural(farm,full)
		check_water(farm,full)
		check_products(farm,full)
		check_reactions(farm,full)
		check_regional_prices(farm,full)
		check_backup_refresh(farm)
		check_journal(farm,full)
		check_hills_stock(farm,full)
		check(farm.read_single_save(farm.slot_path(farm.HUMAN)).is_empty(),"Reject cross-map save")
		check_landscape(farm)
		var view=farm.scene_3d
		for label in ["WildflowerBanks","BurrowGarden","TrailingWisteria","ReedBank","TurfCanopy","SnoutSign"]:
			var part=view.find_child(label,true,false)
			check(part is MultiMeshInstance3D and part.multimesh.instance_count>0,"Batched "+label)
		var vines=view.find_child("SpringVines",true,false)
		var snow=view.find_child("WinterTurf",true,false)
		var today:int=farm.day
		for d in [1,56,57,85,113]:
			farm.day=d
			view.update_season_visuals()
			check(view.get_node("SeasonalMeadowFlowers").visible==(d<=56 or d==113),"Meadow flowers follow seasons")
			check(vines.visible==(d<=56 or d==113) and snow.visible==(d==85),"Seasonal trim day "+str(d))
		farm.day=today
		view.update_season_visuals()
		farm.gold=121
		farm.open_menu(farm.FARMS_MENU)
		farm.menu_action(farm.SELECT_FARM+farm.HUMAN)
		check(farm.profile==farm.HUMAN and farm.gold==357 and farm.pig_data[0].name=="Ania","Human progress preserved")
		farm.open_menu(farm.FARMS_MENU)
		farm.menu_action(farm.SELECT_FARM+farm.HILLS)
		check(farm.profile==farm.HILLS and farm.gold==121,"Hills progress preserved")
		var corrupt:=FileAccess.open(farm.slot_path(farm.LEGACY),FileAccess.WRITE)
		corrupt.store_var({})
		corrupt.close()
		farm.open_menu(farm.FARMS_MENU)
		farm.menu_action(farm.SELECT_FARM+farm.LEGACY)
		check(farm.profile==farm.HILLS and farm.gold==121 and not farm.farm_error.is_empty() and farm.save_path==farm.slot_path(farm.HILLS),"Corrupt target preserves active farm")
		for id in [farm.LEGACY,farm.HUMAN,farm.HILLS]:
			for suffix in ["",".tmp",".bak",".bak2",".bak3"]:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(farm.slot_path(id)+suffix))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(farm.preference_path()))
	farm.save_enabled=false
	farm.queue_free()
	await process_frame
	print("FULL_FARM ", "PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)

func check_audio(f) -> void:
	var before:Dictionary=f.snapshot_state()
	check(not is_instance_valid(f.crow_audio) and not is_instance_valid(f.flock_audio) and not is_instance_valid(f.pig_audio),"Headless farm does not allocate audio players")
	for young in [false,true]:
		var bird:AudioStreamWAV=f.make_bird_voice(young)
		var pig:AudioStreamWAV=f.make_pig_voice(young)
		check(bird.mix_rate==22050 and pig.mix_rate==22050 and bird.format==AudioStreamWAV.FORMAT_16_BITS and pig.format==AudioStreamWAV.FORMAT_16_BITS,"Voice format retained")
		check(not bird.stereo and not pig.stereo,"Mono animal voices")
		check(bird.data.size()==int(22050.0*(.38 if young else .52))*2 and pig.data.size()==int(22050.0*.62)*2,"Voice duration retained")
		check(bird.data==f.FarmAudio.make_bird_voice(young).data and pig.data==f.FarmAudio.make_pig_voice(young).data,"Deterministic voice synthesis through facade")
		for wav in [bird,pig]:
			var peak:=0
			for i in range(0,wav.data.size(),2):
				peak=maxi(peak,absi(wav.data.decode_s16(i)))
			check(peak>0 and peak<32767,"Voice audible without clipping")
	var old_pig:float=f.next_pig_sound
	var old_flock:float=f.next_flock_sound
	f.play_pig_voice(Vector3.ZERO,false)
	f.play_flock_voice(Vector3.ZERO,false)
	check(f.next_pig_sound==old_pig and f.next_flock_sound==old_flock,"No playback or cooldown change without audio players")
	check(f.snapshot_state()==before,"Audio does not mutate saved progress")
	# Even at daytime and after both cooldowns, absent players cannot consume a new cooldown.
	var old_clock:float=f.clock
	var old_elapsed:float=f.day_elapsed
	f.clock=maxf(old_pig,old_flock)+10.0
	f.day_elapsed=40.0
	f.play_pig_voice(Vector3.ZERO,false)
	f.play_flock_voice(Vector3.ZERO,false)
	check(f.next_pig_sound==old_pig and f.next_flock_sound==old_flock,"Absent players short-circuit daytime playback")
	f.clock=old_clock
	f.day_elapsed=old_elapsed

func check_soundscape(f) -> void:
	var before:Dictionary=f.snapshot_state()
	check(f.soundscape==null,"Production headless path allocates no soundscape")
	var sc=f.FarmSoundscape.new()
	f.soundscape=sc
	sc.setup(f)
	var count:int=f.get_child_count()
	sc.setup(f)
	check(f.get_child_count()==count,"Soundscape setup is idempotent, only three players")
	check(sc.UPDATE_INTERVAL>=.1 and sc.UPDATE_INTERVAL<=.15,"Audio mix cadence independent of render FPS")
	f.sound_level=100
	f.menu=-1
	f.day=1
	f.day_elapsed=0
	f.weather=f.WeatherSystem.SUNNY
	sc.tick(f,.25)
	check(sc.music.playing and sc.ambience.playing and sc.current_kind==sc.MEADOW,"Day music and birds begin")
	for i in 8: sc.tick(f,.25)
	check(sc.music.stream==sc.Music and sc.music.stream.loop and sc.ambience.stream.loop,"Both background tracks loop")
	check(sc.music.volume_db==-17.0 and sc.ambience.volume_db==-26.0,"Quiet background levels")
	var first_stream:AudioStream=sc.ambience.stream
	sc.tick(f,.25)
	check(sc.ambience.stream==first_stream and f.get_child_count()==count,"Stable daytime reuses audio resources")
	f.weather=f.WeatherSystem.RAINY
	for i in 8: sc.tick(f,.25)
	check(sc.current_kind==sc.RAIN and sc.ambience.stream==sc.Ambiences[sc.RAIN],"Rain replaces daytime birds")
	f.weather=f.WeatherSystem.SUNNY
	f.day_elapsed=f.NIGHT_AT
	for i in 8: sc.tick(f,.25)
	check(sc.current_kind==sc.NIGHT and sc.music.volume_db==-23.0,"Night ambience and softer music")
	f.day=85
	for i in 8: sc.tick(f,.25)
	check(sc.current_kind==sc.WINTER,"Winter suppresses cricket loop")
	f.inside_home=true
	for i in 8: sc.tick(f,.25)
	check(sc.ambience.volume_db==-35.0,"Indoor ambience is muffled")
	f.inside_home=false
	for stream in sc.Ambiences:
		check(stream.get_length()>=20.0,"Full length environmental loop")
	check(sc.Music.get_length()>=30.0,"Full length original music")
	for key in sc.Effects:
		check(sc.Effects[key].get_length()>=.15 and not sc.Effects[key].loop,"Finite one-shot effect")
	for tool in [0,1,2,f.HOE_MODE,f.AXE_MODE,f.PICK_MODE,f.HARVEST_MODE]:
		check(sc.Effects.has(sc.effect_key(f,tool)),"Valid tool has unique effect family")
	sc.play_effect(f,"invalid")
	check(not sc.effect.playing,"Invalid action never starts audio")
	# Actual dry crop watering produces a sound, a second invalid watering does not.
	f.day=1
	f.day_elapsed=0
	f.plots[0].crop="carrot"
	f.plots[0].age=0
	f.plots[0].wet=false
	f.plots[0].debris=0
	f.plots[0].prepared=true
	f.apply_tool(0,1)
	check(f.plots[0].wet and sc.effect.playing and sc.effect.stream==sc.Effects.water,"Watering emits the water effect")
	sc.effect.stop()
	f.apply_tool(0,1)
	check(not sc.effect.playing,"Already watered bed does not emit a second effect")
	sc.play_effect(f,"care")
	var care_stream:AudioStream=sc.effect.stream
	sc.play_effect(f,"wood")
	check(sc.effect.playing and sc.effect.stream==care_stream,"Batched effects cannot stack")
	f.sound_level=0
	sc.tick(f,.25)
	sc.play_effect(f,"care")
	check(not sc.music.playing and not sc.ambience.playing and not sc.effect.playing,"Mute stops all soundscape players")
	f.sound_level=100
	f.menu=f.TITLE_MENU
	sc.tick(f,.25)
	check(not sc.music.playing and not sc.ambience.playing,"No title autoplay")
	f.menu=-1
	f.session_active=false
	sc.tick(f,.25)
	check(not sc.music.playing and not sc.ambience.playing,"Inactive session has no audio")
	f.session_active=true
	sc.shutdown()
	for player in [sc.music,sc.ambience,sc.effect]:
		check(player.stream==null and not player.playing,"Shutdown releases streams")
		f.remove_child(player)
		player.queue_free()
	f.soundscape=null
	check(f.restore_state(before) and f.snapshot_state()==before,"Audio introduces no saved fields")
	f.menu=-1

func check_session_guards(f) -> void:
	var before:Dictionary=f.snapshot_state()
	var profile:int=f.profile
	var path:String=f.save_path
	var full:bool=f.sandbox_mode
	var world:Node=f.scene_3d
	var target:int=f.HILLS if profile==f.HUMAN else f.HUMAN
	check(path==f.FarmSession.slot_path(f,profile),"Session path facade")
	check(f.preference_path()==f.FarmSession.preference_path(f),"Selection preference facade")
	f.sandbox_mode=not full
	check(f.slot_path(profile)!=path,"Normal and sandbox slots isolated")
	f.sandbox_mode=full
	f.close_menu(false)
	f.select_farm(target)
	check(f.profile==profile and f.save_path==path,"Switch requires farm selection menu")
	f.open_menu(f.FARMS_MENU)
	f.work_index=0
	f.select_farm(target)
	check(f.profile==profile and f.save_path==path,"Switch blocked during work")
	f.work_index=-1
	f.select_farm(profile)
	check(f.menu<0 and f.scene_3d==world,"Selecting current farm does not rebuild or reset")
	f.start_new_session()
	check(f.snapshot_state()==before,"Existing save requires explicit new game confirmation")
	check(f.profile==profile and f.session_active,"Session remains active after rejected reset")

func check_modular_actions(f) -> void:
	var before:Dictionary=f.snapshot_state()
	var save_enabled:bool=f.save_enabled
	f.save_enabled=false
	f.close_menu(false)
	f.player=f.station_position(0)
	check(f.resolve_use_target()==f.Interactions.resolve_use_target(f),"Interaction facade delegates selection")
	check(f.resolve_use_target().x==0,"Merchant counter target preserved")
	f.use_nearby()
	check(f.menu==0,"Merchant opens through interaction facade")
	f.menu_action(140)
	check(f.menu==f.ORDER_SEEDS_MENU,"Menu action opens seed order")
	f.menu_action(-3)
	check(f.quantity==2,"Quantity increment through router")
	f.menu_action(-2)
	check(f.quantity==1,"Quantity decrement through router")
	f.menu_action(-1)
	check(f.menu<0,"Menu closes through router")
	f.open_menu(0)
	var mill:bool=f.mill_built
	f.menu_action(f.MILL_SERVICE)
	check(f.menu==(f.MILL_MENU if mill else 0),"Mill fast path retains unlock")
	f.close_menu(false)
	check(f.restore_state(before),"Modular interaction fixture restore")
	check_day_cycle_guards(f)
	f.save_enabled=save_enabled

func check_day_cycle_guards(f) -> void:
	var before:Dictionary=f.snapshot_state()
	var day:int=f.day
	# All three sleep blockers must leave the calendar and persistent records intact.
	f.riding=true
	f.next_day()
	check(f.day==day,"Riding blocks day change")
	f.riding=before.riding
	f.welcome_step=f.Welcome.ARRIVING
	f.next_day()
	check(f.day==day,"Welcome blocks day change")
	f.welcome_step=before.welcome_step
	f.merchant_pending=true
	f.next_day()
	check(f.day==day,"Pending merchant blocks day change")
	f.merchant_pending=before.merchant_pending
	# Isolate the work guard from the other blockers without running a day.
	f.welcome_step=0
	f.merchant_pending=false
	f.work_index=0
	f.next_day()
	check(f.day==day,"Active work blocks day change")
	f.work_index=-1
	f.welcome_step=before.welcome_step
	f.merchant_pending=before.merchant_pending
	check(f.snapshot_state()==before,"Blocked day transition leaves persisted state unchanged")

func check_orchard(f,full:bool) -> void:
	var before:Dictionary=f.snapshot_state()
	var enabled:bool=f.save_enabled
	f.save_enabled=false
	var o=f.Orchard
	check(f.orchard_level==(3 if full else 0),"Orchard starter level")
	var prior:Dictionary={}
	for level in [1,2,3]:
		var positions:Dictionary={}
		var species:Dictionary={}
		for slot in o.slots(level):
			check(not positions.has(slot.id) and not positions.values().has(slot.position),"Unique orchard position")
			positions[slot.id]=slot.position
			species[slot.species]=species.get(slot.species,0)+1
			check(o.BOUNDS.has_point(slot.position),"Slot inside reserved ground")
		check(positions.size()==[14,24,34][level-1],"Correct capacity")
		for id in prior: check(positions.get(id)==prior[id],"Stable existing slot "+id)
		for key in o.TREES: check(species[key]==level+1,"Tree section")
		for key in o.BUSHES: check(species[key]==2*level,"Bush section")
		prior=positions
	if not full:
		for level in [1,2,3]:
			var quote:Vector2i=f.build_quote(o.KIND)
			check(quote==Vector2i([300,600,1000][level-1],[2,3,4][level-1]),"Orchard quote")
			f.gold=quote.x-1
			check(not f.can_begin_build(o.KIND),"Insufficient funds")
			f.gold=quote.x
			f.open_menu(f.BUILD_MENU)
			f.menu_action(o.ACTION)
			check(f.gold==0 and f.construction_jobs.size()==1 and not f.can_begin_build(o.KIND),"One payment, reserved crew")
			var path:String="user://orchard-job-%d.save"%Time.get_ticks_usec()
			check(f.write_save(path) and f.read_single_save(path)==f.snapshot_state(),"Construction round trip")
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			f.day+=1
			check(not f.advance_construction(),"First work morning is not completed")
			f.update_camera()
			check(f.scene_3d.construction_sites.has(o.KIND),"Orchard builders")
			for d in quote.y:
				f.day+=1
				var completed:bool=f.advance_construction()
				check(completed==(d==quote.y-1),"Exact construction duration")
			check(f.orchard_level==level,"Orchard upgrade complete")
			f.rebuild_world()
			check(f.scene_3d.has_node("OrchardGround"),"Orchard ground exists")
	check(f.orchard_level==3 and f.build_quote(o.KIND)==Vector2i.ZERO,"Maximum orchard level")
	var w=f.scene_3d
	var entrance:Vector2=o.ENTRY
	check(w.move_on_ground(entrance+Vector2(0,1),Vector2(0,-2)).is_equal_approx(entrance-Vector2(0,1)),"Walk through orchard entrance")
	check(not w.move_on_ground(Vector2(17,6),Vector2(0,-2)).is_equal_approx(Vector2(17,4)),"Orchard fence blocks crossing")
	for slot in o.slots(3):
		for obstacle in w.obstacles:
			check(w.obstacle_clearance(slot.position,obstacle)>=0,"Slot accessible "+slot.id)
	# Physical slot interaction and one-time payment, including save round trips.
	f.close_menu(false)
	var slot:Dictionary=o.slots(1)[0]
	var other:Dictionary=o.slots(1)[1]
	var price:int=o.rules(slot.species).price
	f.player=slot.position
	f.gold=price-1
	f.use_nearby()
	check(f.menu==f.OrchardState.MENU,"Use at planting slot")
	f.menu_action(f.OrchardState.BUY)
	check(f.orchard_plants.is_empty() and f.gold==price-1,"Insufficient sapling funds")
	f.gold=price
	f.menu_action(f.OrchardState.BUY)
	f.menu_action(f.OrchardState.BUY)
	check(f.gold==0 and f.orchard_plants.size()==1,"Single sapling payment")
	check(f.orchard_plants[slot.id].delivered_day==0,"Ordered until dawn")
	check(f.scene_3d.has_node("OrchardPlants"),"Order marker exists")
	f.gold=price
	f.player=other.position
	f.menu_action(f.OrchardState.BUY)
	check(f.gold==price and f.orchard_plants.size()==1,"Reject stale slot action")
	f.close_menu(false)
	f.player=slot.position
	var plant_path:String="user://orchard-plant-%d.save"%Time.get_ticks_usec()
	check(f.write_save(plant_path) and f.read_single_save(plant_path)==f.snapshot_state(),"Pending plant round trip")
	check(not f.OrchardState.deliver(f),"No same day delivery")
	f.day+=1
	check(f.OrchardState.deliver(f) and not f.OrchardState.deliver(f),"Delivery exactly once")
	check(f.orchard_plants[slot.id].age==0 and f.orchard_plants[slot.id].delivered_day==f.day,"Delivery has no growth")
	check(f.write_save(plant_path) and f.read_single_save(plant_path)==f.snapshot_state(),"Delivered plant round trip")
	var bad:Dictionary=f.snapshot_state()
	bad.orchard_plants["apple:999"]=bad.orchard_plants[slot.id].duplicate(true)
	check(not f.validate_state(bad),"Reject unknown orchard plant ID")
	bad=f.snapshot_state()
	bad.orchard_plants[slot.id].delivered_day=f.day+1
	check(not f.validate_state(bad),"Reject future delivery")
	for suffix in ["",".bak",".bak2",".bak3",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(plant_path+suffix))
	# Care uses the same slot and calendar, and persists across saves.
	var care_before:Dictionary=f.snapshot_state()
	var state=f.OrchardState
	var first:Dictionary=f.orchard_plants[slot.id]
	f.day=1
	first.ordered_day=1
	f.day=2
	first.delivered_day=2
	f.weather=f.WeatherSystem.SUNNY
	f.player=slot.position
	f.mode=1
	f.watering_level=1
	f.use_nearby()
	check(first.wet,"Water with selected watering can")
	check(state.water(f,slot)==0,"No repeat watering")
	f.manure=3
	check(not state.fertilize(f,slot) and f.manure==3,"Tree fertilizer needs four")
	f.manure=5
	check(state.fertilize(f,slot) and f.manure==1 and not state.fertilize(f,slot),"Fertilizer charged once")
	f.day+=1
	state.dawn(f)
	check(first.age==1 and not first.wet and first.fertilized,"Cared day grows once")
	f.day+=1
	state.dawn(f)
	check(first.age==1,"Dry day pauses without death")
	f.weather=f.WeatherSystem.RAINY
	check(state.rain(f) and first.wet,"Rain waters saplings")
	f.day+=1
	state.dawn(f)
	check(first.age==2 and not first.wet,"Rain contributes one cared day")
	# Place adjacent trees/bushes to exercise the same tier radius as field tools.
	var neighbor:Dictionary={}
	for candidate in o.slots(3):
		if candidate.species=="pear" and str(candidate.id).ends_with(":1"): neighbor=candidate
	f.gold=500
	f.player=neighbor.position
	f.mode=0
	f.use_nearby()
	f.menu_action(state.BUY)
	f.close_menu(false)
	f.day+=1
	state.dawn(f)
	f.player=slot.position
	f.watering_level=3
	check(state.water(f,slot)==2 and f.orchard_plants[neighbor.id].wet,"Upgraded can waters adjacent orchard slots")
	# Last autumn day -> winter; then first spring resets fertilizer.
	f.day=84
	first.wet=true
	f.day=85
	state.dawn(f)
	check(first.age==3 and not first.wet and first.fertilized,"Last autumn care credited before dormancy")
	check(state.water(f,slot)==0 and not state.fertilize(f,slot),"Winter blocks care")
	f.day=112
	f.day+=1
	state.dawn(f)
	check(first.age==3 and not first.fertilized,"Winter pauses growth and spring resets fertilizer")
	check(state.valid(3,f.day,f.orchard_plants),"Plant state remains valid after annual reset")
	check(f.restore_state(care_before),"Restore purchase fixture")
	f.player=slot.position
	f.weather=f.WeatherSystem.SUNNY
	check(state.water(f,slot)>0,"Care before save")
	var care_path:String="user://orchard-care-%d.save"%Time.get_ticks_usec()
	check(f.write_save(care_path) and f.read_single_save(care_path)==f.snapshot_state(),"Watered plant round trip")
	for suffix in ["",".bak",".bak2",".bak3",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(care_path+suffix))
	check(f.restore_state(care_before),"Restore clean purchase fixture")
	# Mature apple fixture: harvest through the physical hand-work path.
	var fruit_before:Dictionary=f.snapshot_state()
	var clock_before:float=f.clock
	f.day=70
	f.day_elapsed=0.0
	f.player=slot.position
	f.mode=f.HARVEST_MODE
	f.close_menu(false)
	var apple:Dictionary=f.orchard_plants[slot.id]
	apple.ordered_day=1
	apple.delivered_day=2
	apple.age=45
	apple.wet=false
	apple.fruit_progress=10
	apple.fertilized=true
	var wood:int=f.bag_count("wood")
	f.stock.put(f,"bag","wood",f.bag_capacity()*20)
	check(state.ready(f,slot)==15 and not state.start_harvest(f,slot),"Full bag blocks whole fruit batch")
	check(apple.fruit_progress==10 and apple.harvest_count==0,"Blocked harvest retains all fruit")
	f.stock.put(f,"bag","wood",wood)
	for key in f.item_registry.bag_keys: f.stock.put(f,"bag",key,0)
	f.use_nearby()
	check(f.work_duration==.65 and not f.orchard_work_slot.is_empty(),"Hand harvest starts 0.65 second work")
	for tick in 12: f._process(.05)
	check(f.bag_count("apple")==0 and apple.harvest_count==0,"Fruit not collected early")
	for tick in 2: f._process(.05)
	check(f.bag_count("apple")==15 and apple.harvest_count==1 and apple.fruit_progress==0,"Fertilized batch collected exactly once")
	check(not state.start_harvest(f,slot) and f.bag_count("apple")==15,"No duplicate tree harvest")
	check(state.valid(3,f.day,f.orchard_plants),"Mature harvested plant state valid")
	check(f.restore_state(fruit_before),"Restore after harvest fixture")
	f.stock.put(f,"bag","apple",15)
	var fruit_path:String="user://orchard-fruit-%d.save"%Time.get_ticks_usec()
	check(f.write_save(fruit_path) and f.read_single_save(fruit_path)==f.snapshot_state(),"Fruit inventory survives disk round trip")
	for suffix in ["",".bak",".bak2",".bak3",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(fruit_path+suffix))
	check(f.restore_state(fruit_before),"Restore original inventory")
	f.clock=clock_before
	# All seven seasonal prices come from the approved orchard table.
	for species in state.FRUITS:
		var prices:Array=o.rules(species).season_prices
		for season in 4:
			check(f.item_registry.price(species,season)==prices[season],"Fruit seasonal price "+species)
	var trade_before:Dictionary=f.snapshot_state()
	f.merchant_pending=false
	f.cellar_built=true
	for key in f.stock.locations.cellar: f.stock.put(f,"cellar",key,0)
	for key in f.item_registry.bag_keys: f.stock.put(f,"bag",key,0)
	f.stock.put(f,"cellar","carrots",195)
	f.stock.put(f,"bag","apple",15)
	f.open_menu(f.CELLAR_MENU)
	f.quantity=15
	f.menu_action(state.STORE_BASE)
	check(f.cellar_total()==200 and f.bag_count("apple")==10,"Shared cellar capacity and partial deposit")
	f.menu_action(state.STORE_BASE)
	check(f.bag_count("apple")==10,"Full cellar blocks further deposit")
	f.quantity=2
	f.menu_action(state.TAKE_BASE)
	check(f.cellar_total()==198 and f.bag_count("apple")==12,"Fruit cellar withdrawal")
	f.day=84
	f.open_menu(f.SHIP_ADD_MENU)
	f.quantity=4
	var before_quote:int=f.shipment_value()
	f.menu_action(state.SHIP_BASE)
	check(f.bag_count("apple")==8 and f.shipment_value()==before_quote+24,"Pack autumn apples")
	f.scene_3d.update_trade_displays()
	check(f.scene_3d.shipment_display.visible and f.scene_3d.shipment_groups[0].get_child(0).visible,"Fruit-only shipment appears in produce crate")
	f.open_menu(f.SHIP_REMOVE_MENU)
	f.quantity=1
	f.menu_action(state.RETURN_BASE)
	check(f.bag_count("apple")==9 and f.stock.amount(f,"shipment","apple")==3,"Return fruit to backpack")
	var quoted:int=f.shipment_value()
	f.day=85
	f.merchant_pending=true
	f.legacy_shipment_quote=false
	check(f.shipment_value()==quoted,"Fruit shipment quote locked across season")
	f.menu_action(state.RETURN_BASE)
	check(f.stock.amount(f,"shipment","apple")==3,"Confirmed shipment cannot be withdrawn")
	check(f.stock.amount(f,"cellar","apple")==3,"Cellar protected from packing")
	check(f.restore_state(trade_before),"Restore trade fixture")
	f.player=slot.position
	f.mode=f.AXE_MODE
	f.close_menu(false)
	var money:int=f.gold
	var old_wood:int=f.bag_count("wood")
	f.use_nearby()
	check(f.menu==state.REMOVE_MENU and f.orchard_plants.has(slot.id),"Axe opens confirmation without removal")
	f.close_menu(false)
	check(f.orchard_plants.has(slot.id),"Cancel removal keeps plant")
	f.use_nearby()
	f.menu_action(state.REMOVE_CONFIRM)
	check(not f.orchard_plants.has(slot.id) and f.gold==money and f.bag_count("wood")==old_wood,"Confirmed removal no refund or materials")
	f.menu_action(state.REMOVE_CONFIRM)
	check(f.gold==money,"Repeat removal cannot refund")
	check(f.restore_state(trade_before),"Restore removed plant fixture")
	# All 34 mature plants exercise the real renderer and season-specific states.
	var visual_before:Dictionary=f.snapshot_state()
	var models=preload("res://Art/OrchardModels.gd")
	var ground=preload("res://Art/OrchardGround.gd")
	f.day=155
	f.orchard_plants.clear()
	for place in o.slots(3):
		var rules:Dictionary=o.rules(place.species)
		var record:Dictionary=state.Lifecycle.perennial_state()
		record.ordered_day=1
		record.delivered_day=2
		record.age=rules.growth_days
		record.fruit_progress=rules.fruit_days if 1 in rules.fruit_seasons else 0
		f.orchard_plants[place.id]=record
		check(models.growth_stage(rules,record)==3,"Mature model "+place.id)
		check(models.fruit_stage(rules,record,1)==(3 if 1 in rules.fruit_seasons else 0),"Summer fruit model "+place.id)
	ground.refresh_plants(f.scene_3d)
	var visual:Node3D=f.scene_3d.get_node("OrchardPlants")
	check(visual.get_child_count()>0 and visual.get_child_count()<100,"Full orchard batched")
	ground.refresh_plants(f.scene_3d)
	check(f.scene_3d.get_node("OrchardPlants")==visual,"No redundant orchard redraw")
	f.day=197
	ground.refresh_plants(f.scene_3d)
	check(f.scene_3d.get_node("OrchardPlants")!=visual,"Winter rebuilds models")
	for place in o.slots(3):
		check(models.fruit_stage(o.rules(place.species),f.orchard_plants[place.id],3)==0,"No winter fruit")
	check(f.restore_state(visual_before),"Restore visual fixture")
	# Read-only book and journal agree with the actual care predicates.
	var book_before:Dictionary=f.snapshot_state()
	f.player=state.BOOK_AT
	f.close_menu(false)
	f.use_nearby()
	check(f.menu==state.BOOK,"Physical orchard book interaction")
	f.close_menu(false)
	check(f.orchard_selected.is_empty(),"Close clears orchard focus")
	f.use_nearby()
	check(f.menu==state.BOOK,"Reopen book after ordinary menu reset")
	var lines:Array[String]=state.book_lines(f)
	check(lines.size()==37 and lines[0].contains("34 places"),"Book includes every fixed slot")
	f.menu_action(state.BUY)
	f.menu_action(state.REMOVE_CONFIRM)
	check(f.snapshot_state()==book_before or f.orchard_plants==book_before.orchard_plants,"Book does not mutate plants")
	f.close_menu(false)
	f.day=70
	var book_plant:Dictionary=f.orchard_plants[slot.id]
	book_plant.ordered_day=1
	book_plant.delivered_day=2
	book_plant.age=45
	book_plant.fruit_progress=10
	book_plant.wet=false
	var young:Dictionary=state.Lifecycle.perennial_state()
	young.ordered_day=1
	young.delivered_day=2
	f.orchard_plants[other.id]=young
	check(state.tasks(f)==Vector2i(1,1),"Orchard counts thirsty and ready plants")
	check(state.task_lines(f).size()==2,"Daily check lists actual orchard tasks")
	f.daily_care_unlocked=true
	f.invalidate_care_counts()
	var journal:Array[String]=f.FarmMenus.journal_lines(f)
	check(journal[0].contains("To do: %d "%f.hud_care_left()),"Orchard journal and HUD agree")
	f.day=85
	check(state.tasks(f)==Vector2i.ZERO and state.task_lines(f).is_empty(),"No winter orchard tasks")
	check(f.restore_state(book_before),"Restore book fixture")
	var invalid:Dictionary=f.snapshot_state()
	invalid.orchard_level=4
	check(not f.validate_state(invalid),"Reject invalid orchard level")
	check_orchard_save_schema(f)
	check(f.restore_state(before),"Restore original orchard fixture")
	if full: await audit_orchard(f)
	f.save_enabled=enabled

# Schema 24 predates the orchard as well as being used by the first orchard
# release. Schema 25 distinguishes current corruption from that legacy case.
func check_orchard_save_schema(f) -> void:
	var path:String="user://orchard-schema-%d.save"%Time.get_ticks_usec()
	var original:Dictionary=f.snapshot_state()
	check(f.write_save(path),"Save completed orchard")
	var payload:Dictionary=f.SaveSystem.read_payload(path)
	check(payload.schema==25 and payload.state.has("orchard_level") and payload.state.has("orchard_plants"),"Current save contains orchard fields")
	var previous:Dictionary=payload.duplicate(true)
	previous.schema=24
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_var(previous,false)
	file.close()
	check(f.read_single_save(path)==original,"Schema 24 orchard preserved")
	# The historical format with neither field is still accepted.
	previous.state.erase("orchard_level")
	previous.state.erase("orchard_plants")
	file=FileAccess.open(path,FileAccess.WRITE)
	file.store_var(previous,false)
	file.close()
	var old:Dictionary=f.read_single_save(path)
	check(not old.is_empty() and old.orchard_level==0 and old.orchard_plants.is_empty(),"Pre-orchard schema 24 defaults to locked orchard")
	# A missing single field is corruption even in schema 24.
	previous.state.orchard_level=original.orchard_level
	file=FileAccess.open(path,FileAccess.WRITE)
	file.store_var(previous,false)
	file.close()
	check(f.read_single_save(path).is_empty(),"Reject incomplete schema 24 orchard")
	file=FileAccess.open(path+".bak",FileAccess.WRITE)
	file.store_var(payload,false)
	file.close()
	var backup_bytes:=FileAccess.get_file_as_bytes(path+".bak")
	for missing in [["orchard_level"],["orchard_plants"],["orchard_level","orchard_plants"]]:
		var broken:Dictionary=payload.duplicate(true)
		for field in missing: broken.state.erase(field)
		file=FileAccess.open(path,FileAccess.WRITE)
		file.store_var(broken,false)
		file.close()
		var damaged_bytes:=FileAccess.get_file_as_bytes(path)
		check(f.read_single_save(path).is_empty(),"Reject missing current orchard fields "+str(missing))
		check(f.read_save(path)==original,"Recover intact orchard from backup")
		check(FileAccess.get_file_as_bytes(path)==damaged_bytes and FileAccess.get_file_as_bytes(path+".bak")==backup_bytes,"Read recovery preserves both files")
	check(f.snapshot_state()==original,"Read validation does not change live progress")
	check(f.write_save(path) and f.read_single_save(path)==original,"Rewrite recovered current save")
	check(FileAccess.get_file_as_bytes(path+".bak")==backup_bytes,"Corrupt primary does not replace valid backup")
	for suffix in ["",".bak",".bak2",".bak3",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

# A full three-year economy exercise on the real Hills farm and merchant.
# Initial supplies are an isolated sandbox fixture, never a normal game grant.
func audit_orchard(f) -> void:
	var before:Dictionary=f.snapshot_state()
	var clock_before:float=f.clock
	var state=f.OrchardState
	var catalog=f.Orchard
	var season_system=f.SeasonSystem
	f.close_menu(false)
	f.day=1
	f.day_elapsed=0.0
	f.gold=100000
	f.cash_due=0
	f.merchant_pending=false
	f.legacy_shipment_quote=false
	f.orchard_plants.clear()
	for place in ["bag","cellar","shipment","orders","deliveries"]:
		for key in f.stock.locations[place]: f.stock.put(f,place,key,0)
	f.stock.put(f,"bag","feed",80)
	f.stock.put(f,"bag","manure",60)
	f.cellar_built=true
	f.orchard_level=3
	var selected:Array[Dictionary]=[]
	var planted_cost:=0
	var harvested:Dictionary={}
	var sold:Dictionary={}
	var year_yield:Dictionary={}
	for slot in catalog.slots(3):
		if not str(slot.id).ends_with(":1"): continue
		selected.append(slot)
		harvested[slot.species]=0
		sold[slot.species]=0
		year_yield[slot.species]=0
		f.player=slot.position
		f.mode=0
		f.open_menu(state.MENU)
		f.menu_action(state.BUY)
		f.close_menu(false)
		planted_cost+=int(catalog.rules(slot.species).price)
	check(f.orchard_plants.size()==7 and f.gold==100000-planted_cost,"Seven real sapling purchases")
	var fertilizer_spent:=0
	var gross:=0
	var path:String="user://orchard-three-year-%d.save"%Time.get_ticks_usec()
	for elapsed in range(336):
		var season:int=season_system.season(f.day)
		f.collect_delivery()
		f.open_menu(1)
		f.menu_action(22)
		f.open_menu(f.ORDER_SUPPLIES_MENU)
		f.quantity=60
		if f.feed<20: f.menu_action(11)
		f.cow_refill()
		f.sheep_refill()
		f.refill_pigs()
		f.cow_watered=true
		f.sheep_watered=true
		f.pig_watered=true
		f.close_menu(false)
		for slot in selected:
			f.player=slot.position
			var record:Dictionary=f.orchard_plants[slot.id]
			var rules:Dictionary=catalog.rules(slot.species)
			if state.needs_water(rules,record,season): check(state.water(f,slot)>0,"Care advances orchard")
			if state.can_fertilize(f,slot):
				check(state.fertilize(f,slot),"Apply annual fertilizer")
				fertilizer_spent+=int(rules.fertilizer_cost)
			var amount:int=state.ready(f,slot)
			if amount>0:
				check(state.finish_harvest(f,slot)==amount,"Collect actual seasonal fruit batch")
				harvested[slot.species]+=amount
				year_yield[slot.species]+=amount
		f.open_menu(f.CELLAR_MENU)
		for species in state.FRUITS:
			var stock:int=f.stock.amount(f,"cellar",species)
			f.quantity=20 if season==3 else maxi(0,20-stock)
			if f.quantity>0: state.fruit_cellar(f,species,season!=3)
		f.open_menu(f.SHIP_ADD_MENU)
		f.quantity_all=true
		for i in state.FRUITS.size():
			f.menu_action(state.SHIP_BASE+i)
			var species:String=state.FRUITS[i]
			sold[species]+=f.stock.amount(f,"shipment",species)
		var quoted:int=f.shipment_value()
		var cash_before:int=f.cash_due
		var previous_day:int=f.day
		f.close_menu(false)
		f.next_day()
		check(f.day==previous_day+1,"Orchard audit advances real calendar")
		check(f.shipment_value()==quoted,"Orchard quote survives dawn")
		if f.merchant_pending:
			f.day_elapsed=f.MERCHANT_ARRIVAL
			f.settle_merchant_arrival()
			f.settle_merchant_arrival()
			f.day_elapsed=0.0
		check(f.cash_due==cash_before+quoted,"Fruit shipment settled once")
		gross+=quoted
		check(f.cellar_total()<=f.CELLAR_CAP and f.bag_used()<=f.bag_capacity(),"Orchard storage limits")
		for species in state.FRUITS:
			check(harvested[species]==sold[species]+f.bag_count(species)+f.stock.amount(f,"cellar",species),"Fruit conservation "+species)
		check(f.validate_state(f.snapshot_state()),"Orchard daily save validates")
		if elapsed%112==111:
			for species in state.FRUITS:
				var rules:Dictionary=catalog.rules(species)
				var expected:int=rules.fertilized_yield*rules.max_harvests
				if elapsed==111 and species=="cherry": expected=0
				check(year_yield[species]==expected,"Annual yield "+species)
				year_yield[species]=0
			check(f.write_save(path),"Orchard annual disk save")
			var loaded:Dictionary=f.read_save(path)
			check(not loaded.is_empty() and f.restore_state(loaded),"Orchard annual reload")
			print("ORCHARD_YEAR_AUDIT year=",season_system.year(f.day)-1," harvests=",harvested," gross=",gross)
		await process_frame
	check(f.day==337 and fertilizer_spent==57,"Three years and annual manure accounting")
	check(f.pig_data.size()>0 and f.cow_data.size()>0 and f.sheep_data.size()>0,"Livestock remains present")
	for species in state.FRUITS: check(harvested[species]>0 and harvested[species]==sold[species],"All fruits harvested and sold "+species)
	print("ORCHARD_THREE_YEAR_AUDIT days=336 harvests=",harvested," sold=",sold," gross=",gross," manure=",fertilizer_spent)
	for suffix in ["",".bak",".bak2",".bak3",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	check(f.restore_state(before),"Restore pre-audit sandbox")
	f.clock=clock_before

func check_pony_visit(f) -> void:
	var old:Dictionary=f.snapshot_state()
	var enabled:bool=f.save_enabled
	f.save_enabled=false
	var path="user://pony-%d.save"%Time.get_ticks_usec()
	for trade in [false,true]:
		check(f.restore_state(old),"Reset before visit")
		f.day=9
		if trade: f.ordered_feed=3
		f.next_day()
		check(f.day==10 and f.in_welcome() and f.merchant_pending==trade,"Day ten visit")
		f.advance_welcome()
		var w=f.scene_3d
		check(w.gift_party.visible and w.merchant_cart.visible==trade and w.gift_lead.visible,"Visit transport")
		check(f.delivered_feed==(3 if trade else 0) and not f.merchant_pending,"Trade settled once")
		check(f.write_save(path) and f.restore_state(f.read_single_save(path)),"Save mid-handover")
		f.advance_welcome(true)
		f.rename_field.text="Maple"
		f.save_bird_name()
		f.rename_dialog.hide()
		check(f.pony_state.name=="Maple" and f.feed==14 and f.pony_state.growth==0,"Named foal without a second starter gift")
		f.advance_welcome(true)
		check(f.pony_state.name=="Maple" and f.delivered_feed==(3 if trade else 0),"No duplicate visit")
		f.player=f.scene_3d.lodgings.DOOR
		f.interact_or_pet()
		f.home_position=Vector2(0,.35)
		f.weather=f.WeatherSystem.HOT
		f.bucket_water=1
		f.PonyCare.act(f,1)
		check(not f.pony_state.watered and f.bucket_water==1,"Pony needs two in heat")
		f.bucket_water=2
		var tasks=f.hud_care_left()
		for i in [0,0,1,1,2,2]: f.PonyCare.act(f,i)
		check(f.hud_care_left()==tasks,"One pony remains until brushed")
		for i in [3,3]: f.PonyCare.act(f,i)
		check(f.hud_care_left()==tasks-1,"Completed pony leaves counter once")
		check(f.feed==13 and f.bucket_water==0 and f.pony_state.trust==2,"Once daily care")
		f.leave_home()
		check(f.write_save(path) and f.restore_state(f.read_single_save(path)) and f.pony_state.brushed and f.pony_state.watered,"Daily care persists")
		f.next_day()
		check(f.pony_state.growth==1 and not f.pony_state.fed,"First dawn")
		check(f.PonyCare.pending(f.pony_state),"New day resets care")
		f.next_day()
		check(f.pony_state.growth==1 and f.pony_state.trust==0,"Missed care delays growth")
		for i in 11:
			f.pony_state.fed=true
			f.pony_state.watered=true
			f.next_day()
		check(f.day==23 and f.pony_state.growth==12,"Twelve days of care")
		f.player=f.scene_3d.lodgings.DOOR
		f.interact_or_pet()
		f.home_position=Vector2(0,.35)
		f.feed=2
		f.pony_state.trust=10
		f.PonyCare.act(f,0)
		f.PonyCare.act(f,3)
		check(f.feed==0 and f.pony_state.trust==10,"Adult ration and trust cap")
		f.leave_home()
		check_riding(f,path)
	for suffix in ["",".bak",".bak2",".bak3"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	check(f.restore_state(old),"Return from pony visit")
	f.save_enabled=enabled

func check_riding(f,path:String) -> void:
	var saved_clock:float=f.clock
	var r=f.Riding
	f.player=Vector2(2.3,5.25)
	f.pony_state.growth=11
	r.toggle(f)
	check(not f.riding and not f.pony_at.is_finite(),"Foal stays in stable")
	f.pony_state.growth=12
	f.press(r.rect(f).get_center(),0)
	r.toggle(f)
	check(not f.riding and f.pony_at.is_finite(),"Call adult but require saddle")
	f.gold=r.PRICE-1
	f.open_menu(f.TOOLS_MENU)
	f.menu_action(r.BUY)
	check(not f.saddle and f.gold==r.PRICE-1,"Cannot overspend on tack")
	f.gold=r.PRICE+7
	f.menu_action(r.BUY)
	f.menu_action(r.BUY)
	check(f.saddle and f.gold==7,"Saddle charged only once")
	f.close_menu(false)
	f.press(r.rect(f).get_center(),0)
	check(f.riding and f.scene_3d.seated and f.scene_3d.field_pony.tack!=null,"Mount saddled pony")
	var start:Vector2=f.player
	f.joy=Vector2.RIGHT
	f._process(.02)
	check(is_equal_approx(start.distance_to(f.player),r.SPEED*.02),"Mounted speed")
	f.clock=saved_clock
	f.joy=Vector2.ZERO
	var invalid:Dictionary=f.snapshot_state()
	invalid.saddle=false
	check(not f.validate_state(invalid),"Reject unsaddled rider")
	var position:Vector2=f.player
	check(f.write_save(path) and f.restore_state(f.read_single_save(path)) and f.riding and f.saddle and f.player==position and f.scene_3d.seated,"Mounted save roundtrip")
	f.enter_home()
	check(not f.inside_home,"Cannot enter on horseback")
	check(not r.at_shipping(f),"No shipping action away from the stall")
	var shipping_pos:Vector2=f.station_position(1)+Vector2(0,1.05)
	f.player=shipping_pos
	check(r.at_shipping(f) and f.Interactions.hills_action(f,1)=="Ship produce","Mounted prompt at the stall")
	f.interact_or_pet()
	check(f.menu==1 and f.riding and f.player==shipping_pos,"Keyboard action opens the stall while mounted")
	f.close_menu(false)
	var old_screen:Vector2=f.screen
	f.screen=Vector2(430,800)
	f.press(f.use_center(),3)
	f.release(3)
	check(f.menu==1 and f.riding and f.player==shipping_pos,"Touch action opens the same stall while mounted")
	f.radishes=2
	f.menu_action(145)
	f.quantity=2
	f.quantity_all=false
	f.menu_action(1665)
	check(f.riding and f.radishes==0 and f.shipment_value()==8,"Pack produce without dismounting or changing the price")
	f.screen=old_screen
	f.close_menu(false)
	f.player=position
	var w=f.scene_3d
	var barrier:int=w.obstacles.size()
	w.obstacle_box(f.player,Vector2(2,2))
	r.toggle(f)
	check(f.riding,"Cannot dismount in a blocked area")
	w.obstacles.resize(barrier)
	w.nearby_origin=Vector2.INF
	f.interact_or_pet()
	check(not f.riding and f.pony_at==position and r.clear_at(f,f.player,w.PLAYER_RADIUS) and not w.seated,"Safe dismount")
	f.player=f.station_position(2)
	f.enter_home()
	check(f.inside_home and not f.pony_at.is_finite(),"Pony returns to stable")
	f.leave_home()

func check_hills_start(f) -> void:
	var empty_start:Dictionary=f.snapshot_state()
	check(f.in_welcome() and f.feed==0 and f.seeds==0 and f.wheat_seeds==0 and f.radish_seeds==0,"No supplies before greeting")
	var world=f.scene_3d
	var enter:=InputEventKey.new()
	enter.physical_keycode=KEY_ENTER
	enter.pressed=true
	f._process(.05)
	var on_road: Vector3=world.merchant_cart.position
	var driving_clock: float=f.clock
	f._input(enter)
	check(f.welcome_step==f.Welcome.ARRIVING and world.merchant_cart.position==on_road,"Early Enter cannot teleport the merchant")
	f._process(.05)
	check(world.merchant_cart.position.x<on_road.x and f.clock>driving_clock,"Cart and visual clock keep moving after early input")
	var time_before_slow_frame: float=f.day_elapsed
	f._process(.20)
	check(is_equal_approx(f.day_elapsed-time_before_slow_frame,.20),"Arrival keeps pace through a slow frame")
	var time_before_hitch: float=f.day_elapsed
	f._process(2.0)
	check(is_equal_approx(f.day_elapsed-time_before_hitch,.25),"A long hitch cannot jump the whole arrival")

	# Check the actual final approach and the last moving pose before greeting.
	f.day_elapsed=f.MERCHANT_ARRIVAL-.52
	world.update_merchant()
	var last_x: float=world.merchant_cart.position.x
	for i in 12:
		f._process(.045)
		var x: float=world.merchant_cart.position.x
		check(x<=last_x+.001 and last_x-x<.25,"Final approach never jumps or reverses")
		last_x=x
	check(f.welcome_step==f.Welcome.GREETING and world.merchant_cart.visible,"Merchant arrived")
	check(absf(world.merchant_cart.position.x-f.player.x)<.1,"Welcome cart stops in front of the player")
	var paused: float=f.day_elapsed
	var parked: Vector3=world.merchant_cart.position
	var wave_before: float=world.merchant_wave_arm.rotation.z
	var pose_change := 0.0
	for i in 10:
		f._process(.04)
		pose_change=maxf(pose_change,absf(world.merchant_wave_arm.rotation.z-wave_before))
	check(f.day_elapsed==paused and world.merchant_cart.position==parked,"Dialogue keeps the cart parked and pauses farm time")
	check(pose_change>.05,"Merchant keeps animating while the farm clock is paused")
	for leg in world.pony_legs:
		check(is_zero_approx(leg.rotation.x),"Pony stops walking smoothly at the greeting")
	f.FarmHud.welcome_press(f,f.FarmHud.welcome_buttons(f)[1].get_center())
	f.continue_session()
	check(f.welcome_step==3 and f.feed==0,"Resume interrupted conversation")
	f.advance_welcome()
	f.advance_welcome()
	f.continue_session()
	check(not f.in_welcome() and f.feed==14,"No duplicate gift on reload")
	var before:Dictionary=f.snapshot_state()
	var enabled:bool=f.save_enabled
	f.save_enabled=false
	check(f.day==1 and f.gold==20 and f.feed==14 and f.seeds==3 and f.wheat_seeds==6 and f.radish_seeds==3 and f.selected_crop=="radish","Seven days of feed and a first radish crop")
	check(f.hens==1 and f.rooster_count==1 and f.chick_data.is_empty(),"One duck and one drake, no ducklings")
	check(f.hen_data[0].age==f.LivestockRules.POULTRY.growth and f.rooster_data[0].age==f.LivestockRules.POULTRY.growth,"Adult starter pair")
	check(f.hen_data[0].name.begins_with("Duck ") and f.rooster_data[0].name.begins_with("Drake "),"Regional starter names")
	check(f.pig_data.is_empty() and f.cow_data.is_empty() and f.sheep_data.is_empty() and not f.pen_built and f.pig_capacity()==0,"No other starter livestock")
	check(f.coop_level==1 and f.feeder_level==1 and f.reserved_places()==2 and f.validate_state(before),"Valid starter house and save")
	check(f.scene_3d.chickens.size()==1 and f.scene_3d.rooster_models.size()==1,"Both owned birds render")
	check(f.read_single_save(f.save_path)==before,"New Hills save has the starter pair")
	f.gold=1000
	f.order_pig(false,false)
	check(f.pending_pigs()==0 and f.gold==1000,"Build pig enclosure before purchase")
	check(f.restore_state(empty_start),"Restore introduction for skip test")
	f.carrots=f.bag_capacity()*int(f.item_registry.by_key.carrots.stack)
	f._process(.05)
	var skipped_at: Vector3=f.scene_3d.merchant_cart.position
	var time_at_skip: float=f.day_elapsed
	f.FarmHud.welcome_press(f,f.FarmHud.welcome_buttons(f)[1].get_center())
	check(f.scene_3d.merchant_cart.position==skipped_at and f.day_elapsed==time_at_skip,"Skipping on touch grants supplies without moving the cart")
	f._process(.05)
	check(f.scene_3d.merchant_cart.position.x<skipped_at.x,"Merchant continues down the lane after skipping")
	check(not f.in_welcome() and f.delivered_feed==14 and f.delivered_seeds==3 and f.delivered_wheat_seeds==6 and f.delivered_radish_seeds==3 and f.feed==0,"Full bag gift remains at delivery point")
	var overflow:Dictionary=f.snapshot_state()
	check(f.restore_state(overflow) and f.delivered_radish_seeds==3,"Starter radish overflow survives reload")
	f.carrots=0
	f.collect_delivery()
	f.collect_delivery()
	check(f.radish_seeds==3 and f.delivered_radish_seeds==0,"Collect overflow exactly once")
	check(f.restore_state(empty_start),"Restore introduction for partial-stack gift")
	f.carrots=(f.bag_capacity()-1)*int(f.item_registry.by_key.carrots.stack)
	var wheat_stack:int=f.item_registry.by_key.wheat_seeds.stack
	f.wheat_seeds=wheat_stack-2
	f.advance_welcome(true)
	check(f.wheat_seeds==wheat_stack and f.delivered_wheat_seeds==4 and f.delivered_radish_seeds==3,"Fill existing stack and reserve the rest without exceeding capacity")
	check(f.restore_state(before),"Restore starter")
	# Preserve the earlier Hills starter in saves without converting it into birds.
	var old:Dictionary=before.duplicate(true)
	var previous_id:int=f.next_bird_id
	var pig:Dictionary=f.new_pig()
	old.next_bird_id=f.next_bird_id
	f.next_bird_id=previous_id
	pig.male=false
	pig.growth=3
	pig.age=3
	pig.name="Mangalitsa %d" % int(pig.id)
	old.pig_data.append(pig)
	old.hen_data.clear()
	old.rooster_data.clear()
	old.hens=0
	old.rooster_count=0
	old.coop_built=false
	check(f.validate_state(old) and f.restore_state(old),"Previous pig-only Hills save remains valid")
	var path:String="user://old-hills-starter-%d.save" % Time.get_ticks_usec()
	check(f.write_save(path) and f.read_single_save(path)==old,"Old starter save round trip unchanged")
	check(f.pig_data.size()==1 and f.flock_size()==0 and f.pig_capacity()==1,"No automatic conversion of existing Hills save")
	check_mangalitsa(f)
	for suffix in ["",".tmp",".bak",".bak2",".bak3"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	check(f.restore_state(before),"Return to duck starter")
	f.save_enabled=enabled

func check_first_radish_sale(f) -> void:
	var before:Dictionary=f.snapshot_state()
	var enabled:bool=f.save_enabled
	var screen_size:Vector2=f.screen
	f.save_enabled=false
	f.apply_tool(0,f.HOE_MODE)
	f.apply_tool(0,0)
	check(f.radish_seeds==2 and f.plots[0].crop=="radish","Sow a radish from the starter gift")
	for i in 4:
		check(not f.plot_can_use(0,f.HARVEST_MODE),"Radish cannot be harvested before four watered days")
		f.apply_tool(0,1)
		f.next_day()
	check(f.day==5 and f.plot_can_use(0,f.HARVEST_MODE),"First radish is ready before the starter carrots and wheat")
	f.apply_tool(0,f.HARVEST_MODE)
	check(f.radishes==2,"Collect the first radish harvest")
	f.screen=Vector2(430,800)
	f.player=f.station_position(1)+Vector2(0,1.05)
	f.press(f.use_center(),3)
	f.release(3)
	check(f.menu==1,"Reach the shipping stall by touch")
	f.menu_action(145)
	f.quantity=2
	f.menu_action(1665)
	check(f.radishes==0 and f.shipment_value()==8,"Pack the starter crop at its spring price")
	f.close_menu(false)
	f.next_day()
	f.day_elapsed=f.MERCHANT_ARRIVAL
	f.settle_merchant_arrival()
	f.settle_merchant_arrival()
	check(f.cash_due==8 and f.shipment_value()==0,"First sale pays exactly once")
	f.screen=screen_size
	check(f.restore_state(before),"Return from first radish sale")
	f.save_enabled=enabled

func check_painterly(world) -> void:
	var painter=preload("res://Art/Painterly.gd")
	var assets:Dictionary=world.shared_assets()
	for kind in 4:
		var texture:ImageTexture=assets[["grass","wood","earth","roof"][kind]]
		check(texture.get_size()==Vector2(64,64),"Painterly texture retains original dimensions")
		var image:Image=painter.image(kind)
		check(image.has_mipmaps() and image.get_format()==Image.FORMAT_RGBA8,"Opaque mipmapped paint")
		check(image.get_data()==painter.image(kind).get_data(),"Deterministic baked paint")
		check(image.get_data()!=painter.image(kind,false).get_data(),"Watercolor wash changes the baked surface")
		var pigment_pixels:=0
		var coarse_wash:=PackedFloat32Array()
		coarse_wash.resize(64)
		var lo:=1.0
		var hi:=0.0
		var seam:=0.0
		for i in 64:
			seam+=absf(image.get_pixel(i,0).r-image.get_pixel(i,63).r)+absf(image.get_pixel(0,i).r-image.get_pixel(63,i).r)
			for j in 64:
				var c:Color=image.get_pixel(i,j)
				lo=minf(lo,c.r)
				hi=maxf(hi,c.r)
				var chroma:=maxf(c.r,maxf(c.g,c.b))-minf(c.r,minf(c.g,c.b))
				if chroma>.025: pigment_pixels+=1
				coarse_wash[(i>>3)*8+(j>>3)]+=(c.r+c.g+c.b)/192.0
				check(c.a==1.0 and chroma<=.10 and minf(c.r,minf(c.g,c.b))>=.64,"Opaque bounded watercolor pigment")
		check(pigment_pixels>512,"Watercolor has visible warm-cool variation")
		check(lo>=.64 and hi<=1.0 and hi-lo>=.14 and seam/128.0<.08,"Stronger tileable paint variation")
		# Average 8x8 blocks to test the large-scale wash rather than fine grain.
		var patch_lo:=1.0
		var patch_hi:=0.0
		for patch in coarse_wash:
			patch_lo=minf(patch_lo,patch)
			patch_hi=maxf(patch_hi,patch)
		check(patch_hi-patch_lo>=.09,"Broad watercolor contrast survives distant viewing")
	check(world.material("#91b963").albedo_texture==assets.grass and world.material("#789f59").albedo_texture==assets.grass,"Ground paint shared")
	check(world.material("#91b963").uv1_scale==Vector3(8,8,1),"Ground wash has larger patches")
	check(world.material("wall_plaster").albedo_texture==assets.earth,"Exterior wall plaster shares paint")
	check(world.material("#e3bf89").albedo_texture==null,"Unrelated pale accents keep original material")
	check(world.material("#805637").albedo_texture==assets.wood,"Wood paint shared")
	check(world.material("#a45d40").albedo_texture==assets.roof,"Roof paint shared")
	check(world.material("tree_mid").albedo_texture==assets.grass and world.material("#719747").albedo_texture==assets.grass,"Tree and orchard foliage share paint")
	check(world.material("#c84c38").albedo_texture==null,"Fruit remains untextured for readability")
	for soil in world.soil_materials: check(soil.albedo_texture==assets.earth,"Prepared soil uses shared paint")
	var paths:Node3D=world.get_node("FarmPaths")
	var painted_paths:=0
	for part in paths.get_children():
		if part is MeshInstance3D and part.material_override.albedo_texture==assets.earth:
			painted_paths+=1
			check(part.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]!=null,"Path UVs")
	check(painted_paths>0,"Painted walking paths")
	var canopy:Mesh=preload("res://Art/Storybook.gd").canopy()
	check(canopy.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]!=null,"Canopy UVs")
	var crown_colors:PackedColorArray=canopy.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	check(crown_colors.size()==canopy.surface_get_array_len(0) and world.material("tree_mid").vertex_color_use_as_albedo,"Canopies use baked pigment colours")
	var meadow:MeshInstance3D=world.get_node("PaintedMeadow")
	var arrays:Array=meadow.mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var meadow_colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	check(meadow.material_override==world.material("#91b963") and meadow.material_override.vertex_color_use_as_albedo,"Main visible ground uses macro washes")
	check(positions.size()==1089 and meadow_colors.size()==positions.size(),"Bounded single-surface painted terrain")
	var min_red:=1.0
	var max_red:=0.0
	for i in positions.size():
		var p:Vector3=positions[i]
		var expected:Color=painter.meadow_tint(Vector2(p.x,p.z))
		check(is_equal_approx(p.y,-.01) and absf(meadow_colors[i].r-expected.r)<.01,"Meadow pigment matches world coordinates and original height")
		min_red=minf(min_red,meadow_colors[i].r)
		max_red=maxf(max_red,meadow_colors[i].r)
	check(max_red-min_red>.25,"Large meadow colour variation")
	var ridge:MeshInstance3D=world.get_node_or_null("WalkableRidge")
	if ridge:
		var ridge_arrays:Array=ridge.mesh.surface_get_arrays(0)
		var ridge_positions:PackedVector3Array=ridge_arrays[Mesh.ARRAY_VERTEX]
		var ridge_colors:PackedColorArray=ridge_arrays[Mesh.ARRAY_COLOR]
		check(ridge_colors.size()==ridge_positions.size(),"Hills share meadow paint")
		for i in ridge_positions.size():
			var p:Vector3=ridge_positions[i]
			check(absf(ridge_colors[i].r-painter.meadow_tint(Vector2(p.x,p.z)).r)<.01,"Continuous paint across slope")

func check_landscape_module(world) -> void:
	var facade:=Node3D.new()
	var direct:=Node3D.new()
	var original_obstacles:int=world.obstacles.size()
	var points:=PackedVector2Array([Vector2(0,0),Vector2(1,.2),Vector2(2,1)])
	var soil:=Color("#daaa6b")
	var verge:=Color("#a6bb58")
	world.build_dirt_path(facade,points,1.3,.02,123,soil,verge)
	world.FarmLandscape.build_dirt_path(world,direct,points,1.3,.02,123,soil,verge)
	check(facade.get_child_count()==direct.get_child_count() and facade.get_child_count()==2,"Landscape facade creates ribbon and flecks")
	for i in mini(facade.get_child_count(),direct.get_child_count()):
		var first:MeshInstance3D=facade.get_child(i)
		var second:MeshInstance3D=direct.get_child(i)
		check(first.name==second.name and first.mesh.surface_get_arrays(0)==second.mesh.surface_get_arrays(0),"Deterministic path geometry and UVs")
		check(first.material_override.albedo_texture==second.material_override.albedo_texture,"Path shared paint retained")
		var arrays:Array=first.mesh.surface_get_arrays(0)
		for vertex in arrays[Mesh.ARRAY_VERTEX]: check(vertex.is_finite(),"Decorative path geometry is finite")
		check(arrays[Mesh.ARRAY_COLOR].size()==arrays[Mesh.ARRAY_VERTEX].size(),"Every path vertex has a paint color")
	check(world.obstacles.size()==original_obstacles,"Path styling does not create collision obstacles")
	facade.free()
	direct.free()

func check_regional_paths(farm) -> void:
	var world=farm.scene_3d
	var hills: bool=farm.profile==farm.HILLS
	var paths: Node3D=world.get_node("FarmPaths")
	var road: MeshInstance3D=paths.get_node("MarketRoad")
	var road_bounds:=road.mesh.get_aabb()
	check(is_equal_approx(road_bounds.get_center().z,world.MARKET_ROAD_Z),"Road stays centered under the cart")
	check(road_bounds.position.x<=-10 and road_bounds.end.x>=32,"Cart road reaches both map entrances")
	check(road_bounds.size.z>(1.9 if not hills else 1.6) and road_bounds.size.z<(2.1 if not hills else 1.8),"Regional cart road width")
	var arrays:=road.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var middle_sum:=0.0
	var middle_count:=0
	var tracks_sum:=0.0
	var tracks_count:=0
	for i in vertices.size():
		var offset:=absf(vertices[i].z-world.MARKET_ROAD_Z)
		if offset<.001:
			middle_sum+=colors[i].r
			middle_count+=1
		elif offset>.28 and offset<.52:
			tracks_sum+=colors[i].r
			tracks_count+=1
	check(middle_count>0 and tracks_count>0,"Road has a visible center and inner bands")
	if middle_count>0 and tracks_count>0:
		var middle:=middle_sum/middle_count
		var tracks:=tracks_sum/tracks_count
		check((middle>.88 and middle-tracks<.12) if hills else (middle<.84 and middle-tracks>.12),"Light Hills sand and dark human wheel tracks")
	var meadow: MeshInstance3D=paths.get_node("MeadowWalk")
	var meadow_bounds:=meadow.mesh.get_aabb()
	check(meadow_bounds.position.z<6.55 and meadow_bounds.end.z>29.7,"Meadow walk joins the road to the far field")
	check((meadow_bounds.size.x>1.8) if hills else (meadow_bounds.size.x<1.5),"Winding Hills path and straight human field path")
	check(paths.has_node("KitchenGardenWalk")==hills,"Hills garden keeps its own approach")

func check_building_modules(world) -> void:
	var f=world.farm
	check(world.has_node("HumanCottage" if f.profile==f.HUMAN else "HalflingBurrow"),"Correct exterior home after extraction")
	check(is_instance_valid(world.pig_pen_root),"Pig enclosure registered")
	check(is_instance_valid(world.coop_root) and is_instance_valid(world.feeder_root),"Poultry exterior and feeder registered")
	if f.cellar_built: check(world.has_node("RootCellar"),"Built cellar exterior retained")
	if f.cow_level>0: check(world.has_node("Cowshed"),"Built dairy exterior retained")
	if f.sheep_level>0: check(world.has_node("SheepBarn"),"Built wool exterior retained")
	for kind in range(1,15):
		check(world.construction_position(kind)==world.ConstructionVisuals.construction_position(world,kind),"Construction position facade "+str(kind))
	var obstacles_before:int=world.obstacles.size()
	var site:Dictionary=world.build_construction_site(14)
	check(site.root.position==f.Orchard.CREW and site.crew.size()==2,"Orchard construction site geometry")
	for i in site.crew.size():
		var worker:Dictionary=site.crew[i]
		check(worker.root.name=="DwarfBuilder%d"%(i+1) and worker.legs.size()==2 and is_instance_valid(worker.left) and is_instance_valid(worker.right),"Builder rig retained")
	check(world.obstacles.size()==obstacles_before,"Decorative construction site creates no collision")
	site.root.free()

func check_livestock_models(world) -> void:
	var farm=world.farm
	var saved:Dictionary=farm.snapshot_state()
	var counts:Vector3i=Vector3i(world.chickens.size(),world.chicks.size(),world.rooster_models.size())
	# These builders return a detached-from-lists chick and herd rigs; dispose
	# of the test nodes without touching live animals or their records.
	var chick:Node3D=world.build_chick()
	var direct:Node3D=world.LivestockModels.build_chick(world)
	for bird in [chick,direct]:
		var rig:Dictionary=bird.get_meta("rig")
		check(is_instance_valid(rig.body) and is_instance_valid(rig.head) and rig.wings.size()==2 and rig.legs.size()==2,"Young bird rig")
	check(model_size(chick).is_equal_approx(model_size(direct)),"Identical young bird geometry via facade")
	chick.free()
	direct.free()
	for male in [false,true]:
		var record:Dictionary={"id":999999,"male":male}
		for cattle in [true,false]:
			var model:Dictionary=world.build_cow_model(record) if cattle else world.build_sheep_model(record)
			check(model.legs.size()==4 and is_instance_valid(model.head) and is_instance_valid(model.tail),"Four-legged rig")
			check(model.has("udder" if cattle else "fleece"),"Product visual retained")
			model.root.free()
	check(Vector3i(world.chickens.size(),world.chicks.size(),world.rooster_models.size())==counts,"Model fixture leaves live poultry lists unchanged")
	check(farm.snapshot_state()==saved,"Geometry creation does not mutate saved progress")

func check_animal_animation(world) -> void:
	var farm=world.farm
	var saved:Dictionary=farm.snapshot_state()
	for pig in [false,true]:
		var cached:AStarGrid2D=world.animal_nav(pig)
		var fresh:AStarGrid2D=world.build_animal_nav(pig)
		check(cached.region==fresh.region and cached.cell_size==fresh.cell_size,"Animal navigation grid retained")
		for y in range(fresh.region.position.y,fresh.region.end.y):
			for x in range(fresh.region.position.x,fresh.region.end.x):
				var cell:=Vector2i(x,y)
				check(cached.is_point_solid(cell)==fresh.is_point_solid(cell),"Animal navigation blockers retained")
		check(world.animal_nav(pig)==cached,"Navigation cache reused")
	var bird:Node3D=world.build_chick()
	world.set_bird_state(bird,"walk",2.5,Vector3(8,0,10))
	check(bird.get_meta("state")=="walk" and is_equal_approx(float(bird.get_meta("state_end")),float(farm.clock)+2.5),"Bird state transition clock retained")
	bird.rotation=Vector3(.4,.6,.2)
	world.reset_bird_pose(bird)
	check(bird.rotation.is_equal_approx(Vector3(0,.6,0)),"Bird pose reset keeps heading")
	bird.free()
	for leg in 4:
		for cycle in [0.0,.25,.5,.75,1.0]:
			var pose:Vector2=world.herd_foot_pose(cycle,leg,.26,.065)
			check(pose.is_finite() and absf(pose.x)<=.261 and pose.y>=-.00001 and pose.y<=.0651,"Herd gait bounds")
			check(pose.is_equal_approx(world.herd_foot_pose(cycle+1.0,leg,.26,.065)),"Herd gait periodicity")
	check(farm.snapshot_state()==saved,"Navigation and pose fixture does not alter progress")

func check_camera_modes(world) -> void:
	var f=world.farm
	var saved:Dictionary=f.snapshot_state()
	var old_mode:int=f.camera_mode
	var old_initialized:bool=world.camera_initialized
	var old_offset:Vector3=world.active_camera_offset
	var old_transform:Transform3D=world.camera.transform
	var old_size:float=world.camera.size
	for view in range(world.CAMERA_OFFSETS.size()):
		f.camera_mode=view
		world.camera_initialized=false
		world.update_scene(0.0)
		check(world.active_camera_offset==world.CAMERA_OFFSETS[view] and world.camera.size>0,"Camera mode initialization "+str(view))
		for direction in [Vector2.RIGHT,Vector2.DOWN,Vector2(1,1)]:
			var movement:Vector2=world.screen_move_direction(direction)
			check(is_equal_approx(movement.length(),1.0),"Screen movement normalized")
			check(movement.is_equal_approx(-world.screen_move_direction(-direction)),"Opposite screen movement remains symmetric")
		var point:=Vector2(4.5,6.6)
		var screen:Vector2=world.grid_to_screen(point)
		var hit:Vector2=world.screen_to_grid(screen)
		check(hit.distance_to(point)<.25,"Camera projection round trip on level ground")
	f.camera_mode=old_mode
	world.camera_initialized=old_initialized
	world.active_camera_offset=old_offset
	world.camera.transform=old_transform
	world.camera.size=old_size
	check(f.snapshot_state()==saved,"Camera fixture leaves save state unchanged")

func check_landscape(farm) -> void:
	var world=farm.scene_3d
	check_painterly(world)
	check_landscape_module(world)
	check_regional_paths(farm)
	var sign:Node3D=world.get_node_or_null("HillsWaypost")
	check(is_instance_valid(sign)==(farm.profile==farm.HILLS),"Waypost belongs to Halfling Hills")
	if is_instance_valid(sign):
		var destinations:Array[String]=[]
		for label in sign.find_children("*","Label3D",false,false): destinations.append(label.text)
		check(destinations==["← Shipping","Well ↘","Duck house →"],"Waypost shows three working destinations")
	check_building_modules(world)
	check_livestock_models(world)
	check_animal_animation(world)
	check_camera_modes(world)
	var stall=world.get_node("ShippingStation")
	var front=stall.get_node("CanvasFront")
	check(front.material_override==stall.get_node("CanvasBack").material_override and front.material_override.albedo_texture.get_size()==Vector2(144,32),"Shared striped canvas")
	var cloth:=preload("res://Art/Storybook.gd").canvas_image()
	check(cloth.has_mipmaps() and cloth.get_pixel(8,16)!=cloth.get_pixel(24,16),"Striped canvas mipmaps and alternating colours")
	check(front.has_node("SeasonalSnowCap"),"Canvas accepts snow")
	check(world.pond_surface.mesh.get_surface_count()==1 and world.pond_surface.material_override.vertex_color_use_as_albedo,"Faceted pond")
	check(world.find_child("WaterLilies",true,false).get_child_count()==5,"Twenty lily parts grouped into five batches")
	var built_orchard:bool=farm.profile==farm.HILLS and farm.orchard_level>0
	check(world.find_children("OrchardCrown","Node3D",true,false).size()==(0 if built_orchard else 8),"Decorative trees replaced only in a built Hills orchard")
	check((world.find_child("WildflowerBanks",true,false)!=null)==(farm.profile==farm.HILLS),"Meadow trim isolated")
	var start:Vector2=farm.player
	var time:float=farm.day_elapsed
	var weather:int=farm.weather
	farm.weather=farm.WeatherSystem.SUNNY
	var previous:=0.0
	for tick in [0,12,25,40,55]:
		farm.day_elapsed=tick
		world.update_lighting()
		var energy:float=world.daylight.light_energy
		check(energy>previous,"Dawn light increases gradually")
		if tick==0: check(energy<.70 and world.farm_environment.ambient_light_energy<.40,"Reduced glare at dawn")
		if tick==25: check(energy<.95,"No early jump to full daylight")
		if tick==55: check(is_equal_approx(energy,1.12),"Daytime light restored")
		previous=energy
	farm.day_elapsed=time
	farm.weather=weather
	if farm.profile==farm.HUMAN:
		check(world.ground_height(Vector2(1,-6.5))==0,"Human farm stays level")
		return
	var ridge=world.get_node("WalkableRidge")
	var vertices:PackedVector3Array=ridge.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=ridge.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	for i in range(0,indices.size(),3):
		var mid:Vector3=(vertices[indices[i]]+vertices[indices[i+1]]+vertices[indices[i+2]])/3
		check(absf(world.ground_height(Vector2(mid.x,mid.z))-mid.y)<.00001,"Feet match terrain triangle")
	var summits:={Vector2(-6.5,-6):1.22,Vector2(1,-6.5):1.80,Vector2(8.5,-6.5):1.49}
	for x in range(-20,25):
		check(world.ground_height(Vector2(x*.5,-3.5))==0,"Level field approach")
	check(world.ground_height(Vector2(5,-5.5))>.50,"Rolling shoulder connects the eastern slopes")
	for peak in summits:
		check(is_equal_approx(world.ground_height(peak),summits[peak]),"Distinct summit heights")
		check(absf(world.ground_height(peak+Vector2.RIGHT*2)-world.ground_height(peak-Vector2.RIGHT*2))>.1,"Asymmetric slopes")
		farm.player=Vector2(peak.x,-3.5)
		var prev:=0.0
		for direction in [-1,1]:
			for step in roundi(absf(peak.y+3.5)*10):
				farm.player=world.move_on_ground(farm.player,Vector2(0,.1*direction))
				world.update_scene(.016)
				var h:float=world.farmer.position.y
				check(absf(h-prev)<.10 and (h-prev)*direction<=.00001,"Continuous ascent and descent")
				prev=h
			check(prev>1.2 if direction<0 else prev<.001,"Reach summit and return to flat field")
	farm.player=start
	world.update_scene(0)
	var original:Dictionary=farm.plots[7].duplicate(true)
	var bed:Dictionary=farm.plots[7]
	bed.age=-1
	bed.prepared=false
	for tier in [1,2,3]:
		bed.debris=2
		bed.hardness=tier
		world.sync_bed(7)
		var piece=world.plants[7].get_child(0)
		check(piece.name==("FallenBranch" if tier==1 else "RootedStump"),"Wood tool tier")
		check(piece.mesh.get_surface_count()==1 and piece.mesh.get_aabb().size.x<.94,"One wood mesh fits each bed")
		bed.debris=0
		world.sync_bed(7)
		check(world.plants[7].get_child_count()==0,"No leftover wood after clearing")
	farm.plots[7]=original
	world.sync_bed(7)

func model_size(model: Node3D) -> Vector3:
	var bounds:=AABB()
	for part in model.find_children("*","MeshInstance3D",true,false):
		if part.is_visible_in_tree():
			var relative:Transform3D=model.get_parent().global_transform.affine_inverse()*part.global_transform
			bounds=bounds.merge(relative*part.get_aabb())
	for part in model.find_children("*","MultiMeshInstance3D",true,false):
		if part.is_visible_in_tree():
			var relative:Transform3D=model.get_parent().global_transform.affine_inverse()*part.global_transform
			bounds=bounds.merge(relative*part.multimesh.custom_aabb)
	return bounds.size

func check_human(farm) -> void:
	var world=farm.scene_3d
	var models:Dictionary=world.get_node("RaceShowcase").models
	var human:=model_size(models.Human)
	var dwarf:=model_size(models.Dwarf)
	var elf:=model_size(models.Elf)
	var widths:Dictionary={}
	for id in models:
		var avatar:Node3D=models[id]
		var chest:MeshInstance3D=avatar.find_child("Chest",true,false)
		check(is_instance_valid(chest),"Visible chest for "+id)
		if not chest: continue
		var size:=model_size(avatar)
		widths[id]=chest.global_transform.basis.x.length()*chest.mesh.get_aabb().size.x
		print("RACE ",id," height=",size.y," chest=",widths[id])
		check(size.y>1.0 and size.y<2.35 and widths[id]>.35,"Model fits pedestal "+id)
	var orc:=model_size(models.Orc)
	for id in models:
		if id=="Orc": continue
		check(orc.y>model_size(models[id]).y+.08 and widths.Orc>widths[id]+.08,"Orc taller and broader than "+id)
	check(orc.x<1.46,"Orc fits the pedestal")
	for caption in models.Orc.get_parent().get_children():
		if caption is Label3D: check(caption.position.y>orc.y+.35,"Orc caption clears the head")
	check(widths.Human>widths.Elf*1.05 and widths.Human<widths.Elf*1.15,"Human slightly broader than elf")
	check(human.y>2.0 and human.y<elf.y-.12,"Human taller than old rig and shorter than elf")
	check(human.x<dwarf.x*.8 and human.y>dwarf.y+.06 and human.y<elf.y-.12,"Human build between dwarf and elf")
	check(world.farmer.scale==models.Human.scale,"Playable human and display use matching proportions")
	for leg in world.legs:
		var boot:Node3D=leg.get_node("Boot")
		check(absf(leg.position.y+boot.position.y-boot.scale.y*.5)<.001 and not leg.has_node("BareFoot"),"Human boot on ground")
	farm.walking=true
	farm.walk_phase=PI*.5
	world.update_scene(.016)
	check(world.legs[0].rotation.x*world.legs[1].rotation.x<0,"Human walk cycle")
	farm.walking=false
	world.update_scene(0)

func check_halfling(farm) -> void:
	var world=farm.scene_3d
	var actor:Node3D=world.farmer
	var display:Node3D=world.get_node("RaceShowcase").models.Halfling
	check(actor.name=="HalflingFarmer" and not actor.find_child("Boot",true,false),"Barefoot player")
	for path in ["FarmerTorso/Chest","FarmerTorso/FarmerHead/Face","FarmerTorso/FarmerHead/ChestnutCurls","Leg1/BareFoot","Leg-1/BareFoot","FarmerTorso/Sleeve1/RolledSleeve","FarmerTorso/Sleeve-1/RolledSleeve"]:
		var part=actor.get_node_or_null(path)
		check(part is MeshInstance3D and part.mesh==display.get_node(path).mesh,"Same model in preview and game "+path)
	for leg in world.legs:
		var foot=leg.get_node("BareFoot")
		check(absf(leg.position.y+foot.get_aabb().position.y)<.003,"Bare feet rest on terrain")
	for id in ["HalflingMerchant","HalflingCarpenter"]:
		var npc=world.find_child(id,true,false)
		if npc: check(npc.find_child("Face",true,false).mesh==actor.find_child("Face",true,false).mesh,"Shared halfling features "+id)
	var phase:float=farm.walk_phase
	farm.walking=true
	farm.walk_phase=PI*.5
	world.update_scene(.016)
	check(world.legs[0].rotation.x*world.legs[1].rotation.x<0 and world.arms[0].rotation.x*world.legs[0].rotation.x<0,"Opposing walk swing")
	farm.walking=false
	farm.walk_phase=phase
	var duration:float=farm.work_duration
	farm.work_index=0
	farm.work_duration=1.0
	for tool in [0,1,2,farm.HOE_MODE,farm.AXE_MODE,farm.PICK_MODE,farm.HARVEST_MODE]:
		farm.work_tool=tool
		farm.work_elapsed=.75
		world.update_scene(.016)
		check(world.tools[tool].visible and world.tools[tool].get_parent()==world.arms[1],"Tool follows hand "+str(tool))
	farm.work_index=-1
	farm.work_tool=-1
	farm.work_elapsed=0
	farm.work_duration=duration
	world.update_scene(.016)
	for tool in world.tools: check(not tool.visible,"Tools hidden after work")

func check_mangalitsa(farm):
	var world=farm.scene_3d
	var original=farm.pig_data[0].coat
	var age=farm.pig_data[0].growth
	farm.pig_data[0].growth=0
	world.update_pigs(0.0)
	check(world.pigs[0].head.scale.x>1.1 and world.pigs[0].root.scale.x<1.1,"Newborn Mangalitsa")
	farm.pig_data[0].growth=farm.PIG_GROWTH
	world.update_pigs(0.0)
	check(world.pigs[0].head.scale.is_equal_approx(Vector3.ONE) and world.pigs[0].root.scale.x>1.5,"Mature Mangalitsa")
	farm.pig_data[0].growth=age
	world.update_pigs(0.0)
	var clock_before=farm.clock
	var coats=[]
	for id in range(4):
		farm.pig_data[0].coat=id
		var rig=world.build_pig(0)
		var wool=rig.body.get_node("MangalitsaCoat").mesh
		check(not coats.has(wool),"Distinct fleece "+str(id))
		coats.append(wool)
		if id==original:
			check(wool==world.pigs[0].body.get_node("MangalitsaCoat").mesh,"Reuse fleece")
		check(rig.head.has_node("PigFace") and rig.tail.has_node("CurlyTail") and rig.feet.size()==4,"Complete pig rig")
		farm.clock=.1
		world.pig_walk(rig,rig.root.position+Vector3(.4,0,0),.85,.016)
		check(rig.feet[0].rotation.x*rig.feet[1].rotation.x<0,"Alternating hooves")
		rig.root.free()
	farm.pig_data[0].coat=original
	farm.clock=clock_before

func check_guests(world):
	var guests=world.pond_guests
	check(guests.heads[0].get_parent().scale.is_equal_approx(guests.heads[1].get_parent().scale),"Coat does not change size")
	check(guests.heads[1].has_node("Horns0") and not guests.heads[0].has_node("Horns0") and not guests.heads[2].has_node("Horns0"),"Only adult ram wears horns")
	check(guests.heads[2].get_parent().scale.x<.7 and guests.heads[2].scale.x>1.1,"Young proportions")
	for h in guests.heads:
		check(h.mesh.get_aabb().position.z<-.31,"Full nape fleece")
	check(guests.birds.size()==2 and guests.heads.size()==3 and guests.ducklings.size()==2,"Pond pair and Curlylings")
	for head in guests.heads:
		var p:Vector3=head.get_parent().global_position
		var center:=Vector2(p.x,p.z)
		check(not world.can_step(center+Vector2(.6,0),center),"Cannot walk through Curlyling")
	check(world.can_step(Vector2(3.61,10.6),Vector2(3.61,9.7)),"Pass east of Curlylings")
	guests.animate(0.0)
	var start:Vector3=guests.birds[0].position
	for i in 65:
		guests.animate(TAU*i/(64*.52))
		for bird in guests.birds:
			var p:Vector3=bird.position
			check(Vector2(p.x/.68,p.z/.49).length()<1.001 and p.y>.2,"Duck stays on water")
		check(guests.birds[0].position.distance_to(guests.birds[1].position)>.95,"Opposite lanes")
		for chick in guests.ducklings:
			var pos:Vector3=chick.position
			check(Vector2(pos.x/.68,pos.z/.49).length()<1.001 and pos.y>.19,"Duckling stays afloat")
			for adult in guests.birds:
				check(pos.distance_to(adult.position)>.45,"Duckling clears adults")
		check(guests.ducklings[0].position.distance_to(guests.ducklings[1].position)>.34,"Ducklings separated")
		if i==32: check(guests.birds[0].position.distance_to(start)>1,"Half lap")
	check(guests.birds[0].position.distance_to(start)<.001,"Complete loop")

func check_hills_stock(f,full:bool):
	var before=f.snapshot_state()
	f.save_enabled=false
	f.gold=100000
	if not full:
		var cash=f.gold
		f.order_pig(false,false)
		f.order_cow(2)
		f.order_sheep(2)
		check(f.gold==cash and f.reserved_places()==2 and f.pending_pigs()==0 and f.cow_pending()==0 and f.sheep_pending()==0,"No purchases without housing")
		for kind in [2,10,12]:
			check(f.can_begin_build(kind),"Hills construction "+str(kind))
			f.begin_build(kind)
			for d in 7:
				f.day+=1
				f.advance_construction()
			check(f.construction_jobs.is_empty(),"Construction completed")
		f.order_bird(0)
		f.order_cow(2)
		f.order_sheep(2)
		check(f.ordered_hens==1 and f.cow_pending()==1 and f.sheep_pending()==1,"Hills orders")
		f.next_day()
		check(f.merchant_pending and f.hens==1,"Wait for cart with starter duck")
		f.day_elapsed=f.MERCHANT_ARRIVAL
		f.settle_merchant_arrival()
		check(f.hens==2 and f.rooster_count==1 and f.cow_data.size()==1 and f.sheep_data.size()==1,"Delivery after sleep")
		f.rebuild_world()
		check_ducks(f,false)
	else:
		check_ducks(f,true)
		check(f.hens==4 and f.chick_data.size()==2 and f.rooster_count==2,"Duck family in sandbox")
		check(f.cow_data.size()==4 and f.sheep_data.size()==4,"Both herds in sandbox")
		f.start_incubation()
		check(f.incubating.size()==1,"Duck broods a fertile egg")
		var vacancies=f.cow_capacity()-f.cow_reserved_places()
		f.ordered_cows=vacancies-1
		check(not f.cow_breed_ready(0),"One goat place is insufficient")
		f.ordered_cows=vacancies-2
		check(f.cow_breed_ready(0),"Two places allow a goat pregnancy")
		f.ordered_cows=0
		f.breed_cow(0)
		check(f.cow_data[0].litter==2 and f.cow_data[0].birth_count in [1,2],"Reserve both kid places")
		var old=f.snapshot_state()
		old.cow_data[0].birth_count=3
		check(not f.validate_state(old),"No triplets")
		old.cow_data[0].erase("birth_count")
		old.cow_data[0].litter=1
		check(f.validate_state(old),"Existing single pregnancy still valid")
		for n in [1,2]:
			var trial=f.snapshot_state()
			trial.cow_data[0].birth_count=n
			trial.cow_data[0].pregnancy=1
			trial.cow_data[0].fed=true
			var prev=f.snapshot_state()
			check(f.restore_state(trial),"Restore pending goat birth")
			f.update_cows_at_dawn()
			check(f.cow_data.size()==4+n and f.cow_reserved_places()==4+n,"Release unused kidding places")
			check(f.restore_state(prev),"Restore original pregnancy")
		f.breed_sheep(0)
		check(f.cow_data[0].pregnancy>0 and f.sheep_data[0].pregnancy>0,"Hills pairs breed")
		check(not f.cow_breed_ready(0) and not f.sheep_breed_ready(0),"No overlapping pregnancies")
	if f.hens and f.cow_data.size() and f.sheep_data.size():
		f.scene_3d.update_scene(0.0)
		check(f.scene_3d.chickens[0].get_meta("rig").body.has_node("DuckBody0"),"Duck rig")
		check(f.scene_3d.animal_node(4,0).name.begins_with("Goat") and f.scene_3d.animal_node(5,0).name.begins_with("Curlyling"),"Regional herds")
		for animal in f.cow_data:
			var goat=f.scene_3d.cow_models[animal.id]
			check(goat.body.has_node("GuardHair") and goat.head.has_node("GoatFace") and not goat.has("fleece"),"Short-haired goat rig")
			check(goat.legs.size()==4 and goat.legs[0].get_node("Hoof").mesh==goat.legs[3].get_node("Hoof").mesh,"Shared hoof geometry")
			check(goat.udder.visible==(animal.growth>=6 and not animal.male),"Dairy maturity")
			if animal.male: check(goat.beard.visible==(animal.growth>=6),"Only mature bucks wear a beard")
		var mature=f.cow_data[0]
		var original_growth=mature.growth
		mature.growth=8
		f.scene_3d.update_scene(0.0)
		check(is_equal_approx(f.scene_3d.cow_models[mature.id].root.scale.x,1.12 if mature.male else 1.0),"Legacy goats retain adult scale")
		mature.growth=original_growth
		f.scene_3d.update_scene(0.0)
		var wool=f.wool
		var milk=f.milk
		f.milk_pail=true
		f.shears=true
		f.cow_data[0].milk_ready=1
		f.sheep_data[0].wool_days=3
		f.sheep_data[0].sick=true
		f.shear_sheep(0)
		check(f.wool==wool,"Sick Curlyling cannot be brushed")
		f.sheep_data[0].sick=false
		f.shear_sheep(0)
		f.collect_cow_milk(0)
		check(f.wool>wool and f.sheep_data[0].wool_days==0 and f.milk==milk+1,"Brushing and milking")
		check(f.hen_data[0].name.begins_with("Duck ") and f.cow_data[0].name.begins_with("Goat "),"Regional animal names")
		check(f.stock_label("Chicken Coop")=="Duck House" and f.stock_label("Shears")=="Brush","Regional building and tool")
		var path="user://herd-test-%d.save"%Time.get_ticks_usec()
		check(f.write_save(path) and f.read_single_save(path)==f.snapshot_state(),"Animal save round trip")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if full and not f.incubating.is_empty():
			var parent_id=f.incubating_hen_ids[0]
			var kids=f.cow_data[0].birth_count
			var count=f.sheep_data[0].birth_count
			# Isolate the original mothers. No automated rations for newly
			# mature second pairs, and no new fertile eggs in this fixture.
			f.cow_feed_reserve=0
			f.sheep_feed_reserve=0
			f.drunk_roosters=0
			for d in 8:
				f.fed=f.hens
				f.drunk_hens=f.hens
				f.cow_data[0].fed=true
				f.cow_watered=true
				f.sheep_data[0].fed=true
				f.sheep_watered=true
				f.next_day()
				if d==2: check(f.incubating.is_empty() and f.chick_data.back().name.begins_with("Duckling ") and f.chick_data.back().get("mother_id")==parent_id,"Duckling hatches")
				if d==7: check(f.sheep_data.size()==4+count and f.sheep_data.back().growth==0,"Curlyling litter")
			check(f.cow_data[0].recovery==3 and f.cow_data.size()==4+kids and f.cow_reserved_places()==4+kids and f.cow_data.back().name.begins_with("Kid "),"Kid born after eight fed days")
	check(f.restore_state(before),"Restore original Hills fixture")
	f.save_enabled=true

func check_litters(farm):
	var counts:=[0,0]
	for i in 100:
		var size:int=farm.LivestockRules.birth_count("pig",i/100.0)
		check(size in [1,2],"No invalid litter sizes")
		if size in [1,2]: counts[size-1]+=1
	check(counts==[30,70] and farm.LivestockRules.SPECIES.pig.birth_reserve==2,"Pig and Mangalitsa litter odds and capacity")

	check(farm.dairy_birth_places()==(2 if farm.profile==farm.HILLS else 1),"Separate goat and cow capacities")
	if farm.profile==farm.HILLS:
		var spec=farm.LivestockRules.GOAT_BIRTH
		check(farm.LivestockRules.birth_count_for(spec,.69999)==1 and farm.LivestockRules.birth_count_for(spec,.70)==2,"Goat twin boundary")

func check_lodgings(f,full:bool):
	var w=f.scene_3d
	var l=w.lodgings
	var old=f.snapshot_state()
	var enabled=f.save_enabled
	f.save_enabled=false
	f.close_menu()
	f.mode=0
	f.weather=f.WeatherSystem.RAINY
	f.update_camera()
	check(l.napping(4,0,false) and not l.napping(5,0,false) and l.napping(5,0,true) and not l.napping(24,0,true),"Sick herds rest longer")
	f.player=f.Care.WELL+Vector2(0,-1.05)
	f.interact_or_pet()
	check(f.bucket_water==f.Care.capacity(f),"Draw water for indoor troughs")
	check(w.has_node("PonyStable"),"Stable exists on Hills")
	for pair in [[0,Vector2(8.1,9.45)],[3,Vector2(-3.8,10.33)],[4,Vector2(18.4,11.65)],[5,Vector2(21.6,22.65)],[6,l.DOOR]]:
		var k:int=pair[0]
		f.player=pair[1]
		if not full and k not in [0,6]:
			check(l.entrance(f)==-1,"No access before construction "+str(k))
			continue
		for obstacle in w.obstacles:
			check(w.obstacle_clearance(f.player,obstacle)>=0,"Blocked entrance "+str(k)+" "+str(obstacle))
		f.interact_or_pet()
		check(f.inside_home and f.animal_room==k,"Enter "+str(k))
		if f.animal_room!=k: continue
		f.begin_home_edit()
		check(not f.home_edit and f.snapshot_state().player==pair[1],"Room never overwrites house or exterior position")
		check(is_equal_approx(l.move_local(Vector2.ZERO,Vector2(0,20)).y,3.2),"Interior boundary")
		if k!=6:
			check(l.residents.size()==(f.flock_size() if k==0 else f.animal_records(k).size()),"Rain shelter "+str(k))
			f.home_position=Vector2(-3,1.98)
			f.feed=0
			f.interact_or_pet()
			check(f.feed==0,"No feed created indoors")
			f.feed=20
			f.set(l.FEED[k],0)
			f.interact_or_pet()
			check(f.feed<20 and f.feed>=0,"Shared feed supply "+str(k))
			f.home_position=Vector2(3,1.98)
			f.set(l.WATER[k],false)
			for trip in 24:
				if f.bucket_water==0: f.bucket_water=f.Care.capacity(f)
				f.interact_or_pet()
				if f.get(l.WATER[k]): break
			check(f.get(l.WATER[k]),"Shared trough")
			if l.residents.size():
				var r=l.residents[0]
				f.home_position=r[2]
				f.mode=f.PET_MODE
				f.interact_or_pet()
				check(f.animal_records(r[0])[r[1]].petted,"Pet indoors")
				f.mode=0
				if k in [4,5]:
					var product="milk" if k==4 else "wool"
					f.set(product,0)
					f.interact_or_pet()
					check(f.get(product)>0,"Sheltered product "+product)
		if k==6 and not full:
			check(l.pony==null and not l.room.has_node("HillsPony"),"Empty starter stable")
			f.home_position=Vector2(0,.35)
			check(l.action(f)!="Pet","No invisible pony interaction")
		if k==6 and full:
			var saved_day:int=f.day
			f.day=1
			f.update_camera()
			check(l.pony!=null and l.room.has_node("HillsPony"),"One pony in stable")
			var size:float=l.pony.root.scale.x
			f.home_position=Vector2(3,0)
			f.interact_or_pet()
			check(l.pony.loved_until<0,"No distant petting")
			f.home_position=Vector2(0,.35)
			f.interact_or_pet()
			check(l.pony.loved_until>f.clock and w.gestures.action=="pet","Pet pony nearby")
			f.pony_state.growth=6
			f.day=16
			f.update_camera()
			check(l.pony.root.scale.x>size and l.pony.root.scale.x<1,"Growing foal")
			f.pony_state.growth=12
			f.day=22
			f.update_camera()
			check(l.pony.root.scale.is_equal_approx(Vector3.ONE),"Adult model at 12 days")
			check(l.move_local(Vector2.ZERO,Vector2(0,-.25)).distance_to(l.STALL)>.8,"Pony blocks walking")
			f.day=121
			f.update_camera()
			check(l.pony.root.scale.is_equal_approx(Vector3.ONE),"Adult remains small next year")
			f.day=saved_day
		f.home_position=l.SPAWN
		f.interact_or_pet()
		check(l.pony==null,"No pony outside stable")
		check(not f.inside_home and f.player==pair[1],"Return outside "+str(k))
	if full:
		f.day=91
		f.update_camera()
		check(l.ice.visible and not l.mud.visible,"Winter wallow frozen")
		f.day=1
		f.weather=f.WeatherSystem.SUNNY
		f.day_elapsed=f.EVENING_AT
		f.update_camera()
		check(not w.animal_node(3,0).visible,"Evening shelter")
		f.day_elapsed=0
		f.update_camera()
		check(w.animal_node(3,0).visible and l.mud.visible,"Morning turnout and thaw")
	f.restore_state(old)
	f.save_enabled=enabled
	f.update_camera()

func check_ducks(f,full:bool):
	var prior_clock=f.clock
	var before=f.snapshot_state()
	var w=f.scene_3d
	var l=w.lodgings
	f.close_menu()
	f.mode=0
	f.weather=f.WeatherSystem.SUNNY
	f.day_elapsed=0
	f.player=Vector2(8.1,9.5)
	f.nest_records.assign([{"quality":1,"fertile":true,"hen_id":f.hen_data[0].id},{"quality":2,"fertile":false,"hen_id":f.hen_data[0].id},{"quality":0,"fertile":false,"hen_id":f.hen_data[0].id}])
	f.fertile_eggs=1
	f.nest_eggs=3
	f.collect_eggs()
	check(f.nest_eggs==3,"No remote collection")
	f.interact_or_pet()
	check(f.animal_room==0 and l.eggs[0].visible and l.eggs[6].visible,"Separate duck nests")
	f.home_position=l.BASKET
	var old=f.egg_stock[2]
	var old_zero=f.egg_stock[0]
	var room=f.bag_room("egg_2")
	f.egg_stock[2]+=room
	f.egg_stock[0]+=f.bag_room("egg_0")
	check(f.bag_room("egg_2")==0 and f.bag_room("egg_0")==0,"Pack fixture full")
	f.interact_or_pet()
	check(f.nest_eggs==3 and w.gestures.action!="egg","Full pack leaves all eggs")
	f.egg_stock[2]=old
	f.egg_stock[0]=old_zero
	f.interact_or_pet()
	check(w.gestures.action=="egg" and f.nest_eggs==2 and f.egg_stock[2]==old+1 and f.fertile_eggs==1,"Pick one and preserve quality")
	f.interact_or_pet()
	f.interact_or_pet()
	check(f.nest_records.size()==1 and f.nest_records[0].fertile and f.fertile_eggs==1,"Repeated pickup protects hatching egg")
	f.home_position=l.BROOD
	f.interact_or_pet()
	check(f.fertile_eggs==0 and f.incubating.size()==1,"Start brooding at nest")
	f.leave_home()
	check(f.restore_state(before),"Read legacy duck records")
	f.rebuild_world()
	w=f.scene_3d
	f.day_elapsed=10
	f.weather=f.WeatherSystem.SUNNY
	f.dawn_production=false
	f.feeding_requested=false
	if full:
		for young in f.chick_data: young.mother_id=f.hen_data[(f.day*3)%f.hens].id
		var path="user://duck-family-%d.save"%Time.get_ticks_usec()
		check(f.write_save(path) and f.read_single_save(path).chick_data==f.chick_data,"Duck family save")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for i in 270:
		f.clock+=.05
		f.day_elapsed+=.05
		w.update_scene(.05)
	check(w.outing.swimming and w.outing.members.size()>0,"Own duck reaches water")
	if full: check(w.outing.members.has(w.chicks[0]) and w.outing.leader==f.chick_data[0].mother_id,"Duckling follows mother")
	for bird in w.outing.members:
		check(Vector2(bird.position.x-2.1,bird.position.z-8.55).length()<.95,"Family within pond")
	f.weather=f.WeatherSystem.RAINY
	for i in 150:
		f.clock+=.05
		f.day_elapsed+=.05
		w.update_scene(.05)
	check(w.outing.members.is_empty() and not w.chickens[0].visible,"Rain interrupts swim")
	f.weather=f.WeatherSystem.SUNNY
	f.day=91
	f.day_elapsed=12
	f.update_camera()
	check(w.outing.members.is_empty(),"No winter swimming")
	var ice=w.winter_pond
	check(ice.sheet.visible and not w.pond_surface.visible and not w.pond_guests.birds[0].visible,"Winter ice hides water and wild ducks")
	var enabled=f.save_enabled
	f.save_enabled=false
	f.player=ice.BANK+Vector2(0,-1.1)
	check(not ice.use(f) and not f.Care.use(f),"Cannot draw or break ice remotely")
	f.player=ice.BANK+Vector2(0,-.55)
	for obstacle in w.obstacles:
		check(w.obstacle_clearance(f.player,obstacle)>=0,"Shovel reachable")
	f.open_menu(f.HELP_MENU)
	check(not ice.use(f),"No shovelling from menus")
	f.close_menu()
	f.bucket_water=1
	var water=f.bucket_water
	check(not f.Care.use(f) and f.bucket_water==water,"Frozen water blocks direct refill")
	f.interact_or_pet()
	f.update_camera()
	check(f.pond_open_day==91 and not ice.sheet.visible and ice.rim.visible and w.pond_surface.visible and not ice.use(f),"Clear once per day")
	check(f.bucket_water==water,"Shovel never fills the bucket")
	var old_screen=f.screen
	var old_ui=f.ui
	for size in [Vector2(420,800),Vector2(1366,768)]:
		f.screen=size
		f.ui=1.0
		f.bucket_water=1
		f.press(f.use_center(),3)
		f.release(3)
		check(f.bucket_water==f.Care.capacity(f) and w.gestures.action=="draw","Draw at cleared bank on "+str(size))
	f.screen=old_screen
	f.ui=old_ui
	var started=w.gestures.start
	f.interact_or_pet()
	check(f.bucket_water==f.Care.capacity(f) and w.gestures.start==started,"No overfill")

	var saved_ice="user://winter-pond-%d.save"%Time.get_ticks_usec()
	check(f.write_save(saved_ice) and f.read_single_save(saved_ice).get("pond_open_day")==91 and f.read_single_save(saved_ice).get("bucket_water")==f.Care.capacity(f),"Winter pond save round trip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saved_ice))
	if full:
		for i in 224:
			f.clock+=.05
			f.day_elapsed+=.05
			w.update_scene(.05)
		check(w.outing.swimming and not ice.shovel.visible,"Farm ducks swim after clearing ice")
		for bird in w.outing.members:
			check(bird.visible and Vector2(bird.position.x-2.1,bird.position.z-8.55).length()<.95,"Visible winter swimmers")
		f.weather=f.WeatherSystem.RAINY
		for i in 180:
			f.clock+=.05
			f.day_elapsed+=.05
			w.update_scene(.05)
		check(w.outing.members.is_empty(),"Winter rain ends outing")
	f.day=92
	f.update_camera()
	f.bucket_water=0
	check(ice.sheet.visible and not w.pond_ripples[0].visible and not f.Care.use(f),"Refreeze next morning")
	f.day=121
	f.update_camera()
	check(not ice.sheet.visible and not ice.rim.visible and ice.flowers.visible and not ice.use(f),"Spring thaw")
	for level in [1,2,3]:
		f.bucket_level=level
		f.bucket_water=0
		f.interact_or_pet()
		check(f.bucket_water==4*level and f.pond_open_day!=f.day,"Spring refill without shovel")
	f.save_enabled=enabled
	f.clock=prior_clock
	check(f.restore_state(before),"Restore duck fixture")
	f.rebuild_world()

func check_natural(f,full:bool):
	var natural=f.Natural
	var before=f.snapshot_state()
	var enabled=f.save_enabled
	f.save_enabled=false
	if not full:
		for kind in [3,4,5]: check(natural.select_pair(f,kind,0).is_empty(),"No pair in starter pen")
		check(not natural.brood(f,0,0),"No brooding in starter farm")
		f.save_enabled=enabled
		return
	var pairs={}
	for kind in [3,4,5]:
		var pair=natural.select_pair(f,kind,.249)
		check(pair.size()==2 and not pair[0].male and pair[1].male,"Eligible parents "+str(kind))
		if pair.size()!=2: continue
		check(natural.select_pair(f,kind,.25).is_empty(),"Daily probability boundary")
		for field in ["sick","for_sale","fed"]:
			pair[1][field]=field!="fed"
			check(natural.select_pair(f,kind,0).is_empty(),"Exclude male "+field)
			pair[1][field]=field=="fed"
		pairs[kind]=pair
	for kind in [4,5]:
		var mother=pairs[kind][0]
		mother.recovery=1
		check(natural.select_pair(f,kind,0).is_empty(),"Respect recovery")
		mother.recovery=0
	f.cow_watered=false
	check(natural.select_pair(f,4,0).is_empty(),"No water")
	f.cow_watered=true
	f.ordered_cows=f.cow_capacity()-f.cow_data.size()-1
	check(natural.select_pair(f,4,0).is_empty()==(f.profile==f.HILLS),"Pending orders and regional reserve")
	f.ordered_cows=0
	f.day+=1
	natural.finish(f,pairs)
	check(pairs[3][0].pregnancy==5 and pairs[4][0].pregnancy==(8 if f.profile==f.HILLS else 10) and pairs[5][0].pregnancy==8,"Full gestation on conception day")
	check(f.cow_reserved_places()==4+f.dairy_birth_places() and f.sheep_reserved_places()==6 and f.pig_reserved_places()==7,"Reserve all potential offspring")
	f.cow_data[2].growth=8
	var later=natural.select_pair(f,4,0)
	check(later.size()==2 and later[0].id==f.cow_data[2].id,"Only a different mother may breed")
	natural.finish(f,{4:later})
	check(f.cow_reserved_places()==4+2*f.dairy_birth_places(),"Concurrent pregnancies reserve independently")
	check(not natural.brood(f,0,.30),"Incubation probability boundary")
	f.ordered_hens=f.coop_capacity()-f.reserved_places()
	check(not natural.brood(f,0,0),"Full coop includes orders")
	f.ordered_hens=0
	f.dawn_production=true
	var start=f.nest_records.size()
	f.lay_hen_egg(0)
	f.dawn_production=false
	check(natural.brood(f,start,.29) and f.incubating[0]==3 and f.nest_records[0].fertile,"Fresh egg only and full brooding time")
	check(not natural.brood(f,start,0),"No duplicate brood")
	var state=f.snapshot_state()
	check(f.validate_state(state) and f.restore_state(state) and f.pair_signals.size()==5,"Restore same-day family signals")
	var previous_screen=f.screen
	f.screen=Vector2(64,64)
	f.player=f.COW_SITE
	preload("res://UI/FarmHud.gd").draw_pair_signals(f)
	check(f.pair_signals[0].start<0,"Tiny window defers pair animation until visible")
	f.screen=previous_screen
	f.daily_care_unlocked=false
	check(not f.care_line(4,0).contains("Pregnant"),"Hide pregnancy until journal")
	f.daily_care_unlocked=true
	check(f.care_line(4,0).contains("Pregnant"),"Pregnancy in Daily Check")
	f.day+=1
	check(natural.signals(f).is_empty(),"No stale hearts tomorrow")
	check(f.restore_state(before) and f.pair_signals.is_empty(),"Restore older records without pairs")
	f.save_enabled=enabled

func check_water(f,full:bool):
	var before=f.snapshot_state()
	var enabled=f.save_enabled
	var w=f.scene_3d
	var c=f.Care
	f.save_enabled=false
	f.close_menu()
	f.mode=0
	if not full and f.profile==f.HILLS:
		f.weather=f.WeatherSystem.HOT
		f.watered=false
		f.player=c.point(f,0,true)+Vector2(0,.76)
		f.bucket_water=3
		var old_screen:Vector2=f.screen
		f.screen=Vector2(430,800)
		check(f.Interactions.hills_action(f,5)=="Fill water","Trough action is clear on touch")
		f.press(f.use_center(),3)
		f.release(3)
		f.screen=old_screen
		check(f.poured[0]==3 and not f.watered and f.bucket_water==0,"Hot day needs four for two ducks")
		check(c.duck_status(f,true)=="3/4 water" and w.duck_water_until<=f.clock,"No completion signal on partial watering")
		check(c.daily_demand(f)==4,"The upgrade preview counts both ducks and the hot weather ration")
		f.update_camera()
		var meter=f.LivestockPanel.supply(f,0,true)
		check(meter.amount==3 and meter.limit==4 and w.water_surface.visible,"Partial hot trough visible before herd drinks")
		var partial=f.snapshot_state()
		f.poured.fill(0)
		check(f.restore_state(partial) and f.poured[0]==3,"Restore partial water")
		f.gold=350
		f.open_menu(f.TOOLS_MENU)
		f.menu_action(f.BUCKET_UPGRADE)
		check(c.capacity(f)==4 and f.gold==350,"No bucket sale in Tools")
		f.open_menu(2)
		f.menu_action(f.SMITH_MENU)
		check(f.menu==f.SMITH_MENU,"Visit blacksmith")
		f.menu_action(f.BUCKET_UPGRADE)
		check(c.capacity(f)==8 and f.gold==250,"Second bucket")
		f.menu_action(f.BUCKET_UPGRADE)
		f.close_menu(false)
		check(c.capacity(f)==12 and f.gold==0,"Third bucket")
		f.bucket_water=12
		f.interact_or_pet()
		check(f.watered and f.bucket_water==11,"Finish without wasting water")
		var water_response:float=f.scene_3d.duck_water_until
		check(c.duck_status(f,true)=="Fresh water" and water_response>f.clock,"One reaction for a full trough")
		f.interact_or_pet()
		check(f.bucket_water==11 and f.scene_3d.duck_water_until==water_response,"A full trough does not waste water or repeat the reaction")
		check(f.LivestockPanel.supply(f,0,true).amount==4 and f.LivestockPanel.supply(f,6,true).amount==11,"Full water and bucket meters")
		f.player=c.point(f,0,false)+Vector2(0,.76)
		check(c.duck_status(f,false)=="Needs feed" and f.Interactions.hills_action(f,4)=="Add feed","Empty feeder and its touch action are visible")
		f.press(f.use_center(),3)
		f.release(3)
		check(f.stored_feed==2 and f.feed==12 and c.duck_status(f,false)=="Feed in trough","One touch fills the starter feeder")
		check(f.restore_state(before),"Restore after heat")
		w=f.scene_3d
		f.close_menu()
		f.mode=0
	check(w.has_node("FarmWell"),"Working farm well")
	if full:
		f.update_camera()
		check(w.eggs_display[0].visible and not w.eggs_display.back().visible,"Empty nest slots hidden")
		var n=f.nest_eggs
		f.nest_eggs=0
		f.update_camera()
		check(not w.eggs_display[0].visible,"Last collected egg clears cached mesh")
		f.nest_eggs=n
		f.update_camera()
		check(w.eggs_display[0].visible,"Restock nest meshes")
		var actor={"root":w.animal_node(5,0),"pending_step":.032}
		check(is_equal_approx(w.pasture_step(actor,-1,.016),.048),"Called animal receives accumulated time")
		actor.pending_step=.032
		check(w.pasture_step(actor,-1,0)==0 and actor.pending_step==0,"Refresh drops old animation time")
	f.player=c.WELL+Vector2(0,-1.05)
	for obstacle in w.obstacles:
		check(w.obstacle_clearance(f.player,obstacle)>=0,"Well access "+str(obstacle))
	f.interact_or_pet()
	f.update_camera()
	check(w.gestures.action=="draw" and f.bucket_water==c.capacity(f) and w.care_scene.bucket.visible,"Full bucket carried")
	var left=f.bucket_water
	for k in c.KINDS:
		var starter_kind:int=0 if f.profile==f.HILLS else 3
		if not full and k!=starter_kind:
			check(not c.available(f,k),"No unfinished trough")
			continue
		var field=c.WATER[k]
		f.set(field,false)
		f.player=c.point(f,k,true)+Vector2(0,.76 if k<4 else -.93)
		for obstacle in w.obstacles:
			check(w.obstacle_clearance(f.player,obstacle)>=0,"Water access "+str(k)+" "+str(obstacle))
		var saved=f.bucket_water
		f.bucket_water=0
		f.interact_or_pet()
		f.menu_action({0:60,3:100,4:1331,5:1431}[k])
		check(not f.get(field),"No free water or menu bypass")
		f.bucket_water=saved
		f.day_elapsed=80.0
		var target=f.player
		var required=c.demand(f,k)
		for trip in 24:
			if left==0:
				f.player=c.WELL+Vector2(0,-1.05)
				f.interact_or_pet()
				f.player=target
				left=c.capacity(f)
			var used=mini(left,required)
			required-=used
			left-=used
			f.interact_or_pet()
			check(f.get(field)==(required==0) and left==f.bucket_water,"Measured pour")
			if required==0: break
		f.interact_or_pet()
		check(w.gestures.action=="water" and f.get(field) and f.bucket_water==left,"One daily change per pen "+str(k))
		var old_clock=f.clock
		f.clock+=.42
		f.update_camera()
		check(w.care_scene.bucket.rotation.x>1,"Pour the bucket")
		f.clock+=.62
		f.update_camera()
		check(is_zero_approx(w.care_scene.bucket.rotation.x) and w.care_scene.bucket.visible==(left>0),"Stow or remove empty bucket")
		f.clock=old_clock
		check(c.phase(f,k)==0,"Clear water")
		f.day_elapsed=f.EVENING_AT
		check(c.phase(f,k)>0 and f.get(field),"Cloudy water remains valid today")
		f.player=c.point(f,k,false)+Vector2(0,.76 if k<4 else -.93)
		f.feed=30
		f.set(c.FEED[k],0)
		f.interact_or_pet()
		check(w.gestures.action=="feed" and f.feed<30,"Direct feeding "+str(k))
		var supply=f.LivestockPanel.supply(f,k,false)
		check(supply.amount==f.get(c.FEED[k]) and supply.limit>=supply.amount,"Actual shared feed reserve")
	f.player=c.WELL+Vector2(0,-1.05)
	f.interact_or_pet()
	f.next_day()
	var watered_kind:int=0 if f.profile==f.HILLS else 3
	check(f.bucket_water==0 and c.phase(f,watered_kind)==4 and not f.get(c.WATER[watered_kind]),"No auto water or carryover")
	f.update_camera()
	check((f.scene_3d.water_surface if watered_kind==0 else f.scene_3d.pig_water_mesh).visible,"Stale water remains visible")
	if full: check(f.cow_data[0].fed and not f.cow_watered,"Upgraded feeder supplies food only")
	check(c.need(1,0,false,false)==0 and c.need(37,0,false,false)==1 and c.need(1,0,true,true)==-1,"Separate feed and water visits")
	var path="user://well-test-%d.save"%Time.get_ticks_usec()
	check(f.write_save(path),"Save stale troughs")
	var payload=f.SaveSystem.read_payload(path)
	payload.state.erase("bucket_level")
	payload.state.erase("poured")
	payload.state.erase("bucket_water")
	payload.state.erase("pond_open_day")
	payload.state.erase("water_times")
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_var(payload)
	file.close()
	var old=f.read_single_save(path)
	check(not old.is_empty() and old.pond_open_day==0 and old.bucket_water==0 and old.water_times==f.initial_state.water_times,"Pre-well save migration")
	check(f.restore_state(old) and f.write_save(path) and f.read_single_save(path)==f.snapshot_state(),"Migrated save round trip")
	for suffix in ["",".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	check(f.restore_state(before),"Restore well fixture")
	f.save_enabled=enabled

func check_products(f,full:bool):
	var old_time=f.clock
	var before=f.snapshot_state()
	var enabled=f.save_enabled
	f.save_enabled=false
	f.close_menu()
	f.mode=0
	var w=f.scene_3d
	f.weather=f.WeatherSystem.SUNNY
	f.day_elapsed=30
	f.update_camera()
	var has_pigs:bool=not f.pig_data.is_empty()
	if has_pigs:
		f.manure_ready=2
		f.truffles_ready=1
	f.player=Vector2.ZERO
	f.menu_action(136)
	check(not f.collect_nearby() and f.manure_ready==(2 if has_pigs else 0),"No remote fertilizer")
	var key=InputEventKey.new()
	key.physical_keycode=KEY_F
	key.pressed=true
	for i in (4 if full else (2 if has_pigs else 0)):
		var node=[w.pig_product_display,w.pig_truffle_display,w.manure_piles.get(4),w.manure_piles.get(5)][i]
		var item="truffles" if i==1 else "manure"
		var amount=f.Products.ITEMS[i]
		f.set(amount,2)
		f.stock.locations.bag[item]=0
		f.stock.locations.bag[item]=f.bag_room(item)-1
		var p=node.global_position
		f.player=Vector2(p.x,p.z)
		f.update_camera()
		f._input(key)
		check(w.gestures.action=="pickup" and f.get(amount)==1 and f.bag_room(item)==0,"Partial pickup "+amount)
		f.collect_nearby()
		check(f.get(amount)==1,"No overflow "+amount)
		f.stock.locations.bag[item]=0
		f.collect_nearby()
		check(f.get(amount)==0 and not node.visible and f.bag_count(item)==1,"Empty pile "+amount)
	if full:
		var sheep=f.sheep_data[0]
		var rig=w.sheep_models[sheep.id]
		var age=sheep.growth
		sheep.growth=0
		sheep.wool_days=0
		w.update_sheep_models(0.0)
		var small=rig.root.scale.x
		var shorn=rig.fleece.scale.x
		sheep.growth=6
		sheep.wool_days=3
		w.update_sheep_models(0.0)
		check(rig.root.scale.x>small and rig.fleece.scale.x>shorn,"Growth and coat refresh on both farms")
		sheep.growth=age
		w.update_sheep_models(0.0)
		for k in [4,5]:
			var r=f.animal_records(k)[0]
			var tool="milk_pail" if k==4 else "shears"
			var item="milk" if k==4 else "wool"
			var field="milk_ready" if k==4 else "wool_days"
			r[field]=1 if k==4 else 3
			f.set(item,0)
			var p=w.animal_node(k,0).position
			f.player=Vector2(p.x,p.z)
			f.set(tool,false)
			f.collect_nearby()
			check(w.gestures.action not in ["milk","fleece"] and f.get(item)==0,"Tool required "+item)
			f.set(tool,true)
			r.sick=true
			f.collect_nearby()
			check(w.gestures.action not in ["milk","fleece"] and f.get(item)==0,"Sick animal "+item)
			r.sick=false
			f._input(key)
			var n=f.get(item)
			var pose="milk" if k==4 else "fleece"
			var prop=w.gestures.props[pose]
			f.clock+=.46
			f.update_camera()
			check(w.gestures.action==pose and prop.visible and w.torso.rotation.x>.25,"Active pose "+item)
			f.collect_nearby()
			f.player.x+=.25
			f.update_camera()
			check(not prop.visible and w.gestures.action=="" and is_zero_approx(w.torso.rotation.x),"Walking cancels gesture")
			check(n>0 and r[field]==0 and f.get(item)==n,"Collect once "+item)
	else:
		check(w.manure_piles.is_empty(),"No piles before building")
	f.clock=old_time
	check(f.restore_state(before),"Restore products fixture")
	f.save_enabled=enabled
func check_journal(f,full:bool):
	var ui=f.FarmMenus
	var hud=f.FarmHud
	check(hud.marker_in_range(Vector2.ZERO,Vector2(4.5,0)) and not hud.marker_in_range(Vector2.ZERO,Vector2(4.51,0)),"Station marker boundary")
	for icon in hud.ACTION_SYMBOLS.values(): check(f.icon_textures.has(icon),"Loaded action icon "+icon)
	for key in ui.HILLS_ICONS:
		var symbol=ui.icon_key(f,key)
		check(symbol==(ui.HILLS_ICONS[key] if f.profile==f.HILLS else key) and f.icon_textures.has(symbol),"Farm icon "+key)
	check(ui.detail_symbol(f,2,"Sale price: 10 G")=="coin","Variable detail row icon")
	var enabled=f.save_enabled
	var old_gold=f.gold
	var unlocked=f.daily_care_unlocked
	f.save_enabled=false
	f.close_menu()
	f.daily_care_unlocked=false
	check(ui.journal_lines(f).size()==1,"Locked journal hides names and tasks")
	check(f.menu_action_icon(244)=="call" and hud.call_caption(f,3)=="Call next","No journal counts before purchase")
	var key=InputEventKey.new()
	key.physical_keycode=KEY_J
	key.pressed=true
	f._input(key)
	var starter_kind:int=0 if f.profile==f.HILLS else 3
	check(f.menu<0 and f.care_line(starter_kind,0).is_empty(),"No journal before purchase")
	var pens=[3] if f.profile==f.HILLS and not full else [f.PIG_PEN_MENU]
	if full: pens.append_array([3,f.COW_LEDGER,f.SHEEP_LEDGER])
	for pen in pens:
		for row in f.LivestockPanel.animal_rows(f,pen,0):
			check(not row.text.contains("Trust "),"No trust in locked list")
	f.gold=f.DAILY_CARE_PRICE-1
	f.buy_daily_care()
	check(not f.daily_care_unlocked and f.gold==f.DAILY_CARE_PRICE-1,"Journal price boundary")
	f.gold=f.DAILY_CARE_PRICE
	f.buy_daily_care()
	f._input(key)
	check(f.gold==0 and f.menu==f.DAILY_CARE_MENU and f.care_line(starter_kind,0).contains("Fed:"),"Journal shortcut and purchase")
	check(f.menu_action_icon(244)=="book" and hud.call_caption(f,3)=="Call next (3)","Journal enables care totals")
	var pending:=0
	for pen in pens: pending+=f.daily_check_entries(pen,false).size()
	check(f.hud_care_left()==pending+int(not f.pony_state.is_empty()),"Journal counts one unfinished pony")
	var first=f.animal_records(starter_kind)[0]
	var saved=first.duplicate(true)
	first.sick=true
	first.treatment_days=0
	first.name="Hen Maple"
	f.invalidate_care_counts()
	var lines=ui.journal_lines(f)
	check(lines[1].begins_with("Hen Maple (") and lines[1].contains("Sick"),"Untreated animal first, preserve name")
	check(lines[0].contains("To do: %d "%f.hud_care_left()),"Journal matches HUD")
	if f.profile==f.HILLS: check(lines[1].contains("(Duck)"),"Regional species only")
	first.assign(saved)
	f.invalidate_care_counts()
	for pen in pens:
		for row in f.LivestockPanel.animal_rows(f,pen,0):
			check(row.text.contains("Trust "),"Journal trust visible")
	f._input(key)
	check(f.menu<0,"Close journal")
	f.daily_care_unlocked=unlocked
	f.gold=old_gold
	f.save_enabled=enabled

func check_reactions(f,full:bool):
	var before=f.snapshot_state()
	var enabled=f.save_enabled
	var start=f.clock
	f.save_enabled=false
	f.close_menu()
	f.weather=f.WeatherSystem.SUNNY
	f.day_elapsed=30
	f.update_camera()
	var w=f.scene_3d
	var reactions=w.Reactions
	check(reactions.request_pitch(0,.185)>.5 and reactions.request_pitch(1,1.15)<0,"Food nudges and raised thirsty muzzle")
	for k in ([0,1,2,3,4,5] if full else ([0,2] if f.profile==f.HILLS else [3])):
		var record=f.animal_records(k)[0]
		var root=w.animal_node(k,0)
		var model=root.get_meta("rig") if k<3 else (w.pigs[0] if k==3 else (w.cow_models[record.id] if k==4 else w.sheep_models[record.id]))
		var head=model.head
		head.rotation=Vector3.ZERO
		reactions.glance(root,head,root.position+Vector3(3,0,0))
		check(head.rotation==Vector3.ZERO,"Ignore distant farmer")
		reactions.glance(root,head,root.position+Vector3(.8,0,1).rotated(Vector3.UP,root.rotation.y))
		check(head.rotation.y>.4,"Face nearby farmer "+str(k))
		record.petted=false
		record.sick=false
		var trust=record.trust
		f.player=Vector2(root.position.x,root.position.z)
		f.pet_animal(k,0)
		check(w.gestures.action=="pet" and record.petted and f.pet_actor_id==record.id,"Pet target "+str(k))
		f.clock+=.5
		w.update_scene(.016)
		check(head.rotation.x<-.30,"Affection pose "+str(k))
		f.pet_animal(k,0)
		check(record.trust==mini(10,trust+1),"One trust gain per day")
		head.rotation=Vector3.ZERO
		f.pet_actor_id=-1
		reactions.affection(w)
		check(head.rotation==Vector3.ZERO,"Never transfer affection to another animal")
		f.pet_actor_id=record.id
		f.clock+=2
		reactions.affection(w)
		check(head.rotation==Vector3.ZERO,"Affection expires")
	f.clock=start
	f.pet_until=0
	check(f.restore_state(before),"Restore reactions fixture")
	f.save_enabled=enabled

func check_regional_prices(f,full:bool):
	var before=f.snapshot_state()
	var enabled=f.save_enabled
	f.save_enabled=false
	var expected=int(f.PonyCare.pending(f.pony_state))
	for group in [3,f.PIG_PEN_MENU,f.COW_LEDGER,f.SHEEP_LEDGER]:
		expected+=f.daily_check_entries(group,false).size()
	f.invalidate_care_counts()
	check(f.hud_care_left()==expected,"HUD matches journal on both farms")
	var detached=f.stock.pack_state(f,before)
	var decoded=f.stock.unpack_state(f,detached)
	decoded.plots[0].age=-2
	check(before.plots[0].age>=-1 and detached.plots[0].age>=-1 and not f.validate_state(decoded),"Snapshot isolation and invalid age")
	var empty=before.duplicate(true)
	empty.plots[0].merge({"age":-1,"crop":"","crop_partner":-1,"harvest_count":1},true)
	check(not f.validate_state(empty),"Reject harvest history on empty soil")
	var hills=f.profile==f.HILLS
	var prices=[90,90,200,160,25,100,100,220,180,30] if hills else [250,250,500,450,50,150,150,300,250,30]
	for i in prices.size():
		check(f.TradeSystem.item_order_price(f,15+i)==prices[i],"Regional order "+str(i))
	check(f.crop_sale_price("milk")== (14 if hills else 20) and f.crop_sale_price("wool")== (24 if hills else 30),"Regional products")
	check(f.fleece_tool_price==(80 if hills else 100),"Regional fleece tool")
	if not full:
		check(f.build_quote(10).x==(800 if hills else 1500) and f.build_quote(12).x==(700 if hills else 1000),"Regional housing")
		f.cow_level=1
		f.sheep_level=1
		f.gold=prices[2]-1
		check(not f.can_order_cow(2),"Cannot underpay")
		f.gold+=1
		f.order_cow(2)
		check(f.gold==0 and f.ordered_cows==1,"Exact dairy purchase")
		f.shipping_milk=1
		var kid=f.new_cow(false,false)
		kid.growth=6
		f.cow_data.append(kid)
		var path="user://regional-%d.save"%Time.get_ticks_usec()
		check(f.write_save(path),"Write regional fixture")
		var payload=f.SaveSystem.read_payload(path)
		payload.state.erase("old_hills_quotes")
		var file=FileAccess.open(path,FileAccess.WRITE)
		file.store_var(payload)
		file.close()
		var old=f.read_single_save(path)
		check(not old.is_empty() and f.restore_state(old),"Migrate prior quotes")
		check(f.cow_data.back().name.begins_with("Goat " if hills else "Calf "),"Legacy maturity names")
		f.gold=prices[2]
		f.order_cow(2)
		f.shipping_milk+=1
		check(f.shipment_value()==20+f.crop_sale_price("milk"),"Mixed milk prices")
		var invalid=f.snapshot_state()
		invalid.old_hills_quotes[17]=3
		check(not f.validate_state(invalid),"Reject excess refunds")
		check(f.write_save(path) and f.restore_state(f.read_single_save(path)),"Keep quotes across saves")
		f.cancel_order(17,1)
		check(f.gold==500,"Original refund")
		f.cancel_order(17,1)
		f.withdraw_shipment(8,1)
		check(f.gold==500+prices[2] and f.shipment_value()==f.crop_sale_price("milk") and f.old_hills_quotes.is_empty(),"Consume old prices once")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var young=f.new_cow(false,false)
	var species=f.dairy_species
	for day in 6:
		young.growth=f.LivestockRules.growth_after_day(species,young,true)
		if day<5: check(not f.LivestockRules.adult(species,young),"No early maturity")
	check(f.LivestockRules.adult(species,young)==hills,"Six cared days")
	var adult=f.new_cow(false,true)
	check(f.LivestockRules.ration(species,adult)==(1 if hills else 2),"Adult feed")
	adult.pregnancy=8
	check(f.LivestockRules.ration(species,adult)==(2 if hills else 4),"Pregnancy feed")
	check(f.LivestockRules.sale_price(species,adult)==(130 if hills else 350),"Regional female value")
	f.shears=false
	f.open_menu(f.TOOLS_MENU)
	f.gold=f.fleece_tool_price-1
	f.menu_action(1433)
	check(not f.shears,"Block tool below price")
	f.gold+=1
	f.menu_action(1433)
	check(f.shears and f.gold==0,"Exact tool price")
	f.close_menu()
	check(f.restore_state(before),"Restore regional fixture")
	f.save_enabled=enabled

func check_backup_refresh(f):
	var path="user://backup-check-%d.save"%Time.get_ticks_usec()
	var original=f.snapshot_state()
	check(f.write_save(path) and f.write_save(path),"Create backup fixture")
	var backup=path+".bak"
	var prior=FileAccess.get_file_as_bytes(backup)
	var primary=FileAccess.get_file_as_bytes(path)
	check(f.SaveSystem.refresh_block(f,path)=="" and f.backup_payloads.has(".bak"),"Warm backup check")
	var future=f.SaveSystem.read_payload(backup)
	future.schema=f.SAVE_SCHEMA+1
	var file=FileAccess.open(backup,FileAccess.WRITE)
	file.store_var(future,false)
	file.close()
	var changed=FileAccess.get_file_as_bytes(backup)
	check(prior.size()==changed.size() and prior!=changed,"Same-length backup replacement")
	check(not f.write_save(path) and FileAccess.get_file_as_bytes(path)==primary and FileAccess.get_file_as_bytes(backup)==changed,"Future backup blocks overwrite")
	file=FileAccess.open(backup,FileAccess.WRITE)
	file.store_buffer(prior)
	file.close()
	check(f.write_save(path) and f.snapshot_state()==original and f.read_single_save(path)==original,"Recheck restored bytes and preserve live state")
	for suffix in ["",".bak",".bak2",".bak3",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
