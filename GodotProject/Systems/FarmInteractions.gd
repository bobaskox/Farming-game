extends RefCounted
# Stateless interaction service. Keep selection priority and radii identical.

static func resolve_use_target(farm: Node) -> Vector2i:
	var player:Vector2=farm.player
	var scene_3d:Node3D=farm.scene_3d
	if farm.inside_home: return Vector2i(-1,-1)
	if farm.profile==farm.HILLS and farm.orchard_level>0:
		if farm.OrchardState.near_book(farm): return Vector2i(farm.OrchardState.BOOK,-1)
		if not farm.OrchardState.near(farm).is_empty(): return Vector2i(farm.OrchardState.MENU,-1)
	if player.distance_to(farm.CARPENTER_POSITION)<1.10: return Vector2i(farm.CARPENTER_MENU,-1)
	# Use the nearest eligible crop, while keeping existing object interaction radii.
	var nearest_station := -1
	var nearest_plot: int = farm.nearest_work_plot()
	var distance: float = farm.PLOT_USE_RANGE+.0001
	if nearest_plot>=0:
		distance=player.distance_to(Vector2(farm.plots[nearest_plot].uv)+Vector2(.5,.5))
	for i in range(farm.STATIONS.size()):
		if i>=3 and not farm.coop_built: continue
		var d := player.distance_to(farm.station_position(i))
		if d<distance and d<1.10:
			distance=d
			nearest_station=i
			nearest_plot=-1
	var cellar_distance := player.distance_to(farm.CELLAR_POSITION)
	if farm.cellar_built and cellar_distance<distance and cellar_distance<1.10:
		distance=cellar_distance
		nearest_station=farm.CELLAR_MENU
		nearest_plot=-1
	var birds: Array=scene_3d.chickens
	for i in range(mini(farm.hens,birds.size())):
		var bird: Node3D=birds[i]
		if not bird.visible: continue
		var d := player.distance_to(Vector2(bird.position.x,bird.position.z))
		if d<distance and d<.85:
			distance=d
			nearest_station=7+i
			nearest_plot=-1
	var young: Array=scene_3d.chicks
	for i in range(mini(farm.chick_ages.size(),young.size())):
		var bird: Node3D=young[i]
		if not bird.visible: continue
		var d := player.distance_to(Vector2(bird.position.x,bird.position.z))
		if d<distance and d<.65:
			distance=d
			nearest_station=farm.CHICK_MENU_BASE+i
			nearest_plot=-1
	for i in range(mini(farm.rooster_count,scene_3d.rooster_models.size())):
		var bird: Node3D=scene_3d.rooster_models[i].root
		if not bird.visible: continue
		var d := player.distance_to(Vector2(bird.position.x,bird.position.z))
		if d<distance and d<.85:
			distance=d
			nearest_station=farm.ROOSTER_MENU_BASE+i
			nearest_plot=-1
	for station in [Vector2i(farm.PIG_FEED_MENU,0),Vector2i(farm.PIG_WATER_MENU,1)]:
		var at: Vector2=scene_3d.pig_trough_position(station.y)
		var d := player.distance_to(at)
		if d<distance and d<1.10:
			distance=d
			nearest_station=station.x
			nearest_plot=-1
	var pen_distance := player.distance_to(farm.pig_pen_position())
	if pen_distance<distance and pen_distance<1.10:
		distance=pen_distance
		nearest_station=farm.PIG_PEN_MENU
		nearest_plot=-1
	for i in range(mini(farm.pig_data.size(),scene_3d.pigs.size())):
		var pig: Node3D=scene_3d.pigs[i].root
		var d := player.distance_to(Vector2(pig.position.x,pig.position.z))
		if d<distance and d<.95:
			distance=d
			nearest_station=farm.PIG_MENU_BASE+i
			nearest_plot=-1
	if farm.cow_level>0:
		var ledger_distance := player.distance_to(farm.COW_LEDGER_AT)
		if ledger_distance<.78: return Vector2i(farm.COW_LEDGER,-1)
		if ledger_distance<distance and ledger_distance<1.10:
			distance=ledger_distance
			nearest_station=farm.COW_LEDGER
			nearest_plot=-1
		for i in range(farm.cow_data.size()):
			var cow_node: Node3D=scene_3d.animal_node(farm.COW_KIND,i)
			if not is_instance_valid(cow_node): continue
			var d := player.distance_to(Vector2(cow_node.position.x,cow_node.position.z))
			if d<distance and d<1.1:
				distance=d
				nearest_station=farm.COW_MENU_BASE+i
				nearest_plot=-1
	if farm.sheep_level>0:
		var ledger_distance := player.distance_to(farm.SHEEP_LEDGER_AT)
		if ledger_distance<.78: return Vector2i(farm.SHEEP_LEDGER,-1)
		if ledger_distance<distance and ledger_distance<1.10:
			distance=ledger_distance
			nearest_station=farm.SHEEP_LEDGER
			nearest_plot=-1
		for i in range(farm.sheep_data.size()):
			var sheep_node: Node3D=scene_3d.animal_node(farm.SHEEP_KIND,i)
			if not is_instance_valid(sheep_node): continue
			var d := player.distance_to(Vector2(sheep_node.position.x,sheep_node.position.z))
			if d<distance and d<1.1:
				distance=d
				nearest_station=farm.SHEEP_MENU_BASE+i
				nearest_plot=-1
	# A sign or trough remains usable even with animals gathering nearby.
	for station in [3,4,5]:
		if farm.coop_built and player.distance_to(farm.station_position(station))<.48: return Vector2i(station,-1)
	if farm.coop_built and player.distance_to(farm.coop_ledger_position())<.78: return Vector2i(3,-1)
	if pen_distance<.78: return Vector2i(farm.PIG_PEN_MENU,-1)
	for k in range(2):
		if player.distance_to(scene_3d.pig_trough_position(k))<.48: return Vector2i(farm.PIG_FEED_MENU if k==0 else farm.PIG_WATER_MENU,-1)
	return Vector2i(nearest_station,nearest_plot)

static func use_nearby(farm: Node) -> void:
	if farm.menu>=0 or farm.work_index>=0: return
	var chosen: Vector2i = farm.resolve_use_target()
	if chosen.x==farm.OrchardState.MENU:
		var slot: Dictionary =farm.OrchardState.near(farm)
		var plant:Dictionary=farm.orchard_plants.get(slot.get("id",""),{})
		if farm.OrchardState.can_remove(farm,slot):
			farm.open_menu(farm.OrchardState.REMOVE_MENU)
			return
		if not plant.is_empty() and plant.delivered_day>0 and farm.mode==farm.HARVEST_MODE:
			farm.OrchardState.start_harvest(farm,slot)
			return
		if not plant.is_empty() and plant.delivered_day>0 and farm.mode in [1,3]:
			farm.use_finger=farm.NO_USE_FINGER
			if farm.mode==1:
				if farm.OrchardState.water(farm,slot)==0: farm.notice="This plant does not need water."
			elif not farm.OrchardState.fertilize(farm,slot): farm.notice="Cannot fertilize this plant now."
			return
	if chosen.x>=0:
		farm.open_menu(chosen.x)
	elif chosen.y>=0:
		farm.pending=-1
		farm.start_work(chosen.y,farm.mode)
	else:
		farm.use_finger=farm.NO_USE_FINGER
		farm.notice="This crop cannot be planted in "+farm.SeasonSystem.season_name(farm.day)+"." if farm.mode==0 and not farm.CropCatalog.in_season(farm.selected_crop,farm.SeasonSystem.season(farm.day)) else ("Backpack is full. Store or sell items first." if farm.bag_used()>=farm.bag_capacity() and farm.mode in [2,farm.HARVEST_MODE] else "No suitable plot or object nearby.")

static func hills_action(farm: Node,station_id: int) -> String:
	if farm.profile!=farm.HILLS or farm.inside_home or farm.menu>=0 or farm.work_index>=0: return ""
	if farm.riding: return "Ship produce" if farm.Riding.at_shipping(farm) else "Dismount"
	var care:Vector2i=farm.Care.nearby(farm)
	if care.x==farm.Care.POND and farm.scene_3d.winter_pond.frozen(farm): return "Break ice"
	if farm.mode==farm.PET_MODE and (care.x>=0 or station_id in [0,1,3]) and farm.nearest_pet_target().x>=0: return "Pet"
	if care.x in [6,farm.Care.POND]: return "Refill bucket"
	if care.x>=0: return "Fill water" if care.y==1 else "Add feed"
	match station_id:
		0: return "Trading post"
		1: return "Ship produce"
		3: return "Duck ledger"
	return ""

static func interact_or_pet(farm: Node) -> void:
	if farm.riding:
		if farm.Riding.at_shipping(farm): farm.open_menu(1)
		else: farm.Riding.toggle(farm)
		return
	if farm.menu>=0 or farm.work_index>=0 or farm.home_edit: return
	if farm.animal_room>=0:
		farm.scene_3d.lodgings.use(farm)
		return
	if farm.inside_home:
		match farm.HalflingHome.action_at(farm.home_position,farm.house_level):
			"Leave home": farm.leave_home()
			"Sleep": farm.open_menu(2)
			"Pantry": farm.open_menu(farm.PANTRY_MENU)
			_: farm.notice="Explore your home. Approach the bed or front door."
		return
	if farm.profile==farm.HILLS and farm.scene_3d.winter_pond.use(farm): return
	if farm.profile!=farm.LEGACY and (farm.mode!=farm.PET_MODE or farm.nearest_pet_target().x<0) and farm.Care.use(farm): return
	var door:int=farm.scene_3d.lodgings.entrance(farm)
	if door>=0 and (farm.mode!=farm.PET_MODE or farm.nearest_pet_target().x<0):
		farm.called_id=-1
		farm.pony_at=Vector2.INF
		farm.animal_room=door
		farm.inside_home=true
		farm.home_position=farm.scene_3d.lodgings.SPAWN
		farm.pet_call_parent=-1
		farm.reset_home_controls()
		farm.close_menu()
		farm.scene_3d.camera_initialized=false
		farm.update_camera()
		farm.notice=""
		return
	if farm.mode!=farm.PET_MODE and farm.collect_nearby(): return
	if farm.player.distance_to(farm.CARPENTER_POSITION)<1.10:
		farm.open_menu(farm.CARPENTER_MENU)
		return
	if farm.mode==farm.PET_MODE:
		farm.use_finger=farm.NO_USE_FINGER
		var called: int = farm.called_pet_index()
		var pet: Vector2i = Vector2i(farm.call_kind,called) if called>=0 else farm.nearest_pet_target()
		if pet.x>=0:
			farm.pet_animal(pet.x,pet.y)
		else:
			var nearby: Vector2i = farm.nearest_pet_target(false)
			if nearby.x>=0:
				farm.notice="Nearby animals have already been petted today."
			else:
				# Keep management books, troughs, trade and other stations usable.
				var chosen: Vector2i = farm.resolve_use_target()
				if chosen.x>=0: farm.open_menu(chosen.x)
				else: farm.notice="Move closer to an animal to pet it."
		return
	var index: int = farm.called_pet_index()
	if index>=0: farm.pet_animal(farm.call_kind,index)
	else: farm.use_nearby()

