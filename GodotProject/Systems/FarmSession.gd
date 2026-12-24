extends RefCounted
# Profile selection and session lifecycle. Persistent state stays on Farm.
# Retain the same path rules, compatibility checks, recovery and rollback order.

static func preference_path(farm: Node) -> String:
	return farm.slot_prefix+("-sandbox" if farm.sandbox_mode else "")+"-selection.cfg"

static func slot_path(farm: Node, id: int) -> String:
	var base: String =farm.slot_prefix+("-full-farm" if farm.sandbox_mode else "")
	return base+[".save","-human.save","-hills.save"][id]

static func slot_exists(farm: Node, id: int) -> bool:
	for suffix in [""]+farm.SaveSystem.BACKUPS:
		if FileAccess.file_exists(farm.slot_path(id)+suffix): return true
	return false

static func set_profile(farm: Node, id: int) -> void:
	farm.profile=id
	farm.ACTIVE_MAP=farm.MAP_IDS[id]
	farm.ACTIVE_RACE=farm.RACE_IDS[id]
	farm.save_path=farm.slot_path(id)
	var positions: Array[Vector2] =farm.GreenhillMap.plot_positions()
	for i in range(positions.size()):
		# The hills have a separate northern kitchen garden, preserving plot indices.
		farm.initial_state.plots[i].uv=positions[i]+(Vector2(-11,-6) if id==farm.HILLS else Vector2.ZERO)

static func remember_profile(farm: Node) -> void:
	if not farm.save_enabled or farm.save_path!=farm.slot_path(farm.profile): return
	var cfg:=ConfigFile.new()
	var path: String=farm.preference_path()
	cfg.load(path)
	cfg.set_value("farm","last",farm.profile)
	if cfg.save(path)!=OK: farm.notice="Farm open. Could not remember selection."

static func remember_settings(farm: Node) -> void:
	if not farm.save_enabled: return
	var cfg:=ConfigFile.new()
	var path: String=farm.preference_path()
	cfg.load(path)
	cfg.set_value("settings","graphics_quality",farm.graphics_quality)
	cfg.set_value("settings","sound_level",farm.sound_level)
	if cfg.save(path)!=OK: farm.notice="Could not save your settings."

static func restore_profile(farm: Node, data: Dictionary) -> bool:
	# Presentation settings belong to the current game, across farm profiles.
	# The original fields stay supported in old saves.
	if farm.save_enabled:
		data.graphics_quality=farm.graphics_quality
		data.sound_level=farm.sound_level
	return farm.restore_state(data)

static func select_farm(farm: Node, id: int) -> void:
	if farm.menu!=farm.FARMS_MENU or id not in [farm.LEGACY,farm.HUMAN,farm.HILLS]: return
	if id==farm.LEGACY and not farm.slot_exists(id): return
	if farm.work_index>=0: return
	if farm.session_active and farm.profile==id:
		farm.close_menu(false)
		return
	if farm.session_active and farm.save_enabled and not farm.write_save(farm.save_path):
		farm.farm_error="Could not save this farm. Switch cancelled."
		return
	var previous: int =farm.profile
	var previous_block: String =farm.save_blocked
	var previous_status: String =farm.save_status
	var previous_available: bool =farm.save_available
	var previous_session: bool =farm.session_active
	farm.set_profile(id)
	var exists: bool =farm.slot_exists(id)
	var loaded: Dictionary =farm.read_save(farm.save_path)
	if exists and loaded.is_empty():
		farm.set_profile(previous)
		farm.save_blocked=previous_block
		farm.farm_error="Cannot read this farm. Its save is preserved."
		return
	farm.session_active=false
	farm.save_available=exists
	farm.save_status=""
	if exists:
		if restore_profile(farm,loaded):
			farm.session_active=true
			farm.reset_save_history=false
			farm.close_menu(false)
			if farm.read_single_save(farm.save_path).is_empty(): farm.save_progress()
			farm.notice="Welcome back!"
	else: farm.start_new_session()
	if not farm.session_active:
		farm.set_profile(previous)
		farm.save_blocked=previous_block
		farm.save_status=previous_status
		farm.save_available=previous_available
		farm.session_active=previous_session
		farm.farm_error="Farm unavailable. Previous farm retained."
		return
	farm.invalidate_care_counts()
	farm.farm_error=""
	if exists: farm.remember_profile()

static func start_new_session(farm: Node) -> void:
	if farm.save_enabled and farm.save_path==farm.slot_path(farm.profile):
		if farm.profile==farm.LEGACY or not farm.save_blocked.is_empty(): return
		if farm.slot_exists(farm.profile) and farm.menu!=farm.NEW_GAME_MENU: return
	if not farm.SaveSystem.refresh_block(farm,farm.save_path).is_empty():
		farm.notice=farm.save_blocked
		return
	var fresh: Dictionary = farm.initial_state.duplicate(true)
	fresh.progression=true
	fresh.coop_built=false
	fresh.pen_built=false
	fresh.mill_built=false
	fresh.land_level=0
	fresh.seeds=6
	fresh.wheat_seeds=6
	fresh.feed=10*farm.PIG_RATION
	fresh.hens=0
	fresh.rooster_count=0
	for key in ["hen_data","rooster_data","chick_data","chick_ages","chick_male"]: fresh[key].clear()
	fresh.pig_data.resize(1)
	if farm.profile==farm.HILLS:
		fresh.player=Vector2(2.3,5.25)
		if farm.sandbox_mode:
			# Preserve the existing full-farm population and performance fixture.
			var starter: Dictionary=fresh.pig_data[0]
			starter.special_ania=false
			starter.protected=false
			starter.custom_name=false
			starter.name="Mangalitsa %d" % int(starter.id)
		else:
			# Only new Hills games: a mature breeding pair with a ready duck house.
			fresh.welcome_step=farm.Welcome.ARRIVING
			fresh.merchant_day=1
			for key in farm.STARTER_GIFT: fresh[key]=0
			fresh.selected_crop="radish"
			fresh.pig_data.clear()
			fresh.coop_built=true
			var previous_id: int=farm.next_bird_id
			farm.next_bird_id=fresh.next_bird_id
			fresh.hen_data.append(farm.new_bird("Hen",farm.LivestockRules.POULTRY.growth))
			fresh.rooster_data.append(farm.new_bird("Rooster",farm.LivestockRules.POULTRY.growth))
			fresh.next_bird_id=farm.next_bird_id
			farm.next_bird_id=previous_id
			fresh.hens=1
			fresh.rooster_count=1
	if not fresh.pig_data.is_empty():
		fresh.pig_data[0].growth=3
		fresh.pig_data[0].age=3
	fresh.mode=farm.HOE_MODE
	for i in range(fresh.plots.size()):
		fresh.plots[i].prepared=false
		fresh.plots[i].debris=(0 if i<6 else 1+(i%3)) if i<farm.STARTER_PLOTS else 2+i%2
		fresh.plots[i].hardness=1 if i<farm.STARTER_PLOTS else (2 if i<18 else 3)
		fresh.plots[i].vacant_days=0
	fresh.graphics_quality=farm.graphics_quality
	fresh.sound_level=farm.sound_level
	if farm.sandbox_mode and farm.profile==farm.HILLS: fresh.pony_state=farm.PonyCare.new_pony()
	if farm.sandbox_mode and not farm.FullFarm.populate(farm,fresh):
		farm.notice="Sandbox setup failed. Existing save preserved."
		return
	if not farm.restore_state(fresh): return
	farm.invalidate_care_counts()
	farm.reset_save_history=farm.save_enabled
	farm.session_active=true
	farm.close_menu()
	# Bootstrap a verified backup after the initial browser write, even on pause.
	if farm.save_enabled and farm.save_available and OS.has_feature("web"): farm.first_backup_left=2.0
	farm.notice="Full Farm Sandbox - all upgrades unlocked" if farm.sandbox_mode else "Welcome to Greenhill Farm!"
	if farm.sandbox_mode:
		print("FULL_FARM_READY gold=",farm.gold," home=",farm.house_level," bag=",farm.bag_level," animals=",farm.flock_size()+farm.pig_data.size()+farm.cow_data.size()+farm.sheep_data.size())
		print("FULL_FARM_SAVE status=",farm.save_status," available=",farm.save_available," path=",farm.save_path)
	farm.remember_profile()
	print("FARM_SESSION_READY NEW")

static func continue_session(farm: Node) -> void:
	var data: Dictionary = farm.read_save(farm.save_path)
	if data.is_empty():
		farm.notice=farm.save_blocked if not farm.save_blocked.is_empty() else "No valid save found."
		farm.save_available=false
		return
	if restore_profile(farm,data):
		farm.reset_save_history=false
		farm.session_active=true
		var recovered: bool = farm.read_single_save(farm.save_path).is_empty()
		farm.close_menu(false)
		if recovered: farm.save_progress()
		farm.notice="Recovered day %d from backup." % farm.day if recovered else "Welcome back!"
		print("FARM_SESSION_READY CONTINUE")

static func initialize_selection(farm: Node) -> void:
	var preferences:=ConfigFile.new()
	if farm.save_enabled:
		var selected:int=farm.LEGACY if farm.slot_exists(farm.LEGACY) else farm.HUMAN
		if preferences.load(farm.preference_path())==OK:
			var last_id: Variant=preferences.get_value("farm","last",selected)
			if last_id is int and last_id in [farm.LEGACY,farm.HUMAN,farm.HILLS] and farm.slot_exists(last_id): selected=last_id
		farm.set_profile(selected)
		if selected==farm.HILLS:
			farm.plots.assign(farm.initial_state.plots.duplicate(true))
			farm.pig_data.clear()
			farm.hen_data.clear()
			farm.rooster_data.clear()
			farm.chick_ages.clear()
			farm.chick_data.clear()
			farm.hens=0
			farm.rooster_count=0
			farm.coop_built=false
	var saved: Dictionary=farm.read_save(farm.save_path)
	farm.save_available=not saved.is_empty()
	if farm.save_enabled:
		# Use the last farm's settings for players who have no preferences yet.
		var old_quality: int=saved.get("graphics_quality",farm.graphics_quality)
		var old_volume: int=saved.get("sound_level",farm.sound_level)
		var quality: Variant=preferences.get_value("settings","graphics_quality",old_quality)
		var volume: Variant=preferences.get_value("settings","sound_level",old_volume)
		farm.graphics_quality=quality if quality is int and quality in [0,1] else old_quality
		farm.sound_level=volume if volume is int and volume>=0 and volume<=100 else old_volume
	if farm.save_enabled and not farm.save_available and farm.slot_exists(farm.profile) and farm.save_blocked.is_empty():
		farm.save_blocked="Unreadable save preserved. Choose My Farms."
	if farm.sandbox_mode: print("SANDBOX LOAD exists=",FileAccess.file_exists(farm.save_path)," backup=",FileAccess.file_exists(farm.save_path+".bak")," valid=",farm.save_available)
	farm.session_active=not farm.save_enabled
