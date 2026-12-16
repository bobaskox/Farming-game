extends RefCounted
# Coordinates the existing daily services. All persistent fields remain on Farm.
# The order of care, production, growth, weather, trade and saves is deliberate.

static func next_day(farm: Node) -> void:
	if farm.riding or farm.welcome_step!=0: return
	if farm.merchant_pending:
		farm.notice="Wait for the merchant to arrive before sleeping."
		return
	if farm.work_index>=0:
		return
	# Capture changes since the last autosave before advancing the calendar.
	farm.save_progress()
	farm.use_finger=farm.NO_USE_FINGER
	farm.settle_pending_care()
	if farm.feeder_level==1:
		# Basic bowl cannot hold overnight reserves; return unused grain.
		farm.return_feed(farm.stored_feed)
		farm.stored_feed=0
	# Produce from yesterday's care before ageing, births and new-day feeding.
	if farm.profile!=farm.LEGACY: farm.Care.dawn(farm)
	var pairs: Dictionary =farm.Natural.plan(farm)
	var first_egg: int =farm.nest_records.size()
	farm.dawn_production=true
	for i in range(farm.hens):
		farm.lay_hen_egg(i)
	var trade_today: bool = farm.pending_order_value()>0 or farm.shipment_value()>0 or farm.animal_sale_value()>0
	farm.update_pigs_at_dawn()
	farm.update_cows_at_dawn()
	farm.update_sheep_at_dawn()
	farm.dawn_production=false
	farm.pony_at=Vector2.INF
	farm.PonyCare.dawn(farm.pony_state)
	farm.day+=1
	var orchard_changed: bool =farm.OrchardState.dawn(farm)
	farm.pond_open_day=0
	farm.Natural.finish(farm,pairs)
	farm.merchant_day=farm.day if trade_today else 0
	farm.merchant_pending=trade_today
	if farm.profile==farm.HILLS and not farm.sandbox_mode and farm.day==farm.PonyCare.ARRIVAL and farm.pony_state.is_empty():
		farm.pony_cart=trade_today
		farm.merchant_day=farm.day
		farm.welcome_step=farm.Welcome.ARRIVING
		farm.inside_home=false
		farm.animal_room=-1
		farm.reset_home_controls()
		farm.scene_3d.camera_initialized=false
	farm.feed_cows_from_reserve()
	farm.feed_sheep_from_reserve()
	farm.day_elapsed=0.0
	farm.Production.finish_for_sleep(farm)
	var completed_build: bool = farm.advance_construction()
	farm.fertile_laid_today=false
	farm.CropSystem.advance_day(farm)
	var expired_crops: int = farm.CropSystem.expire_for_season(farm,farm.day-1)
	farm.regrow_weeds()
	farm.weather=farm.WeatherSystem.roll_for_day(farm.day)
	if farm.profile==farm.LEGACY and farm.weather==farm.WeatherSystem.HOT: farm.weather=farm.WeatherSystem.SUNNY
	farm.CropSystem.apply_rain(farm,false)
	orchard_changed=farm.OrchardState.rain(farm) or orchard_changed
	if is_instance_valid(farm.scene_3d): farm.scene_3d.refresh_all_beds()
	for i in range(farm.hens):
		farm.daily_bird_update(farm.hen_data[i],i<farm.fed and i<farm.drunk_hens)
		farm.advance_health(farm.hen_data[i],farm.hen_brooding_slot(i)>=0)
	for i in range(farm.rooster_count):
		farm.daily_bird_update(farm.rooster_data[i],i<farm.fed_roosters and i<farm.drunk_roosters)
		farm.advance_health(farm.rooster_data[i],false)
	for i in range(farm.chick_data.size()):
		farm.daily_bird_update(farm.chick_data[i],i<farm.fed_chicks and i<farm.drunk_chicks)
		farm.advance_health(farm.chick_data[i],false)
	farm.pet_fx=-1
	var stalled: bool = farm.chick_ages.size()>0 and mini(farm.fed_chicks,farm.drunk_chicks)<farm.chick_ages.size()
	for i in range(farm.chick_ages.size()-1,-1,-1):
		if i>=farm.fed_chicks or i>=farm.drunk_chicks:
			continue
		farm.chick_ages[i]+=1
		if farm.chick_ages[i]>=farm.LivestockRules.POULTRY.growth:
			var male: bool=farm.chick_male[i]
			var grown: Dictionary=farm.chick_data[i]
			farm.chick_data.remove_at(i)
			farm.chick_ages.remove_at(i)
			farm.chick_male.remove_at(i)
			farm.scene_3d.remove_chick(i)
			if not bool(grown.custom_name):
				grown.name="%s %d" % [farm.stock_label("Rooster" if male else "Hen"),int(grown.id)]
			if male:
				farm.rooster_count+=1
				farm.rooster_data.append(grown)
			else:
				farm.hens+=1
				farm.hen_data.append(grown)
	for i in range(farm.incubating.size()-1,-1,-1):
		var parent: int = farm.hen_index_by_id(farm.incubating_hen_ids[i])
		if parent>=0 and parent>=farm.fed: continue
		farm.incubating[i]-=1
		if farm.incubating[i]<=0:
			var mother_id: int =farm.incubating_hen_ids[i]
			farm.chick_male.append(farm.incubating_male[i])
			farm.incubating.remove_at(i)
			farm.incubating_hen_ids.remove_at(i)
			farm.incubating_male.remove_at(i)
			farm.incubation_quality.remove_at(i)
			farm.chick_ages.append(0)
			farm.chick_data.append(farm.new_bird("Chick",0))
			if farm.profile==farm.HILLS and mother_id>0: farm.chick_data.back().mother_id=mother_id
	if farm.profile!=farm.LEGACY and farm.nest_records.size()>first_egg: farm.Natural.brood(farm,first_egg,randf())
	farm.pair_signals=farm.Natural.signals(farm)
	farm.fed=0
	farm.fed_chicks=0
	farm.fed_roosters=0
	farm.drunk_hens=0
	farm.drunk_chicks=0
	farm.drunk_roosters=0
	farm.feeding_requested=false
	farm.watered=false
	farm.notice=""
	if stalled:
		farm.notice="Some chicks need feed and water to grow."
	if not farm.pig_birth_notice.is_empty(): farm.notice=farm.pig_birth_notice
	if not farm.cow_news.is_empty(): farm.notice=farm.cow_news
	if not farm.sheep_news.is_empty(): farm.notice=farm.sheep_news
	if farm.SeasonSystem.season_day(farm.day)==1:
		farm.notice=farm.SeasonSystem.season_name(farm.day)+" has begun."+((" %d crops withered." % expired_crops) if expired_crops>0 else "")
	elif farm.weather==farm.WeatherSystem.HOT and farm.notice.is_empty():
		farm.notice="Hot day! Animals need twice as much water."
	elif farm.weather==farm.WeatherSystem.RAINY and farm.notice.is_empty():
		farm.notice="Rainy morning! Your crops are watered."
	# New arrivals are counted before the daily automatic feeder queue starts.
	farm.feeding_requested=farm.stored_feed>0 and farm.flock_size()>0
	if farm.rooster_count>0 and farm.profile!=farm.HILLS:
		farm.crow_until=farm.clock+2.2
		if is_instance_valid(farm.crow_audio):
			farm.crow_audio.play()
	if farm.welcome_step!=0: farm.update_camera()
	if completed_build: farm.rebuild_world()
	elif is_instance_valid(farm.scene_3d):
		farm.scene_3d.update_construction_crews()
		if orchard_changed: preload("res://Art/OrchardGround.gd").refresh_plants(farm.scene_3d)
	farm.save_progress()
