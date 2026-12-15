extends SceneTree
var failures: int = 0

func _initialize() -> void:
    call_deferred("run_test")

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func advance_day(farm) -> void:
    farm.next_day()
    # Established regression fixtures assume dry weather; isolate random rain.
    if farm.weather==2:
        for bed in farm.plots: bed.wet=false
    farm.weather=0
    if farm.merchant_pending:
        farm.day_elapsed=farm.MERCHANT_ARRIVAL
        farm.settle_merchant_arrival()
        farm.day_elapsed=0.0

# Established mechanics fixtures fast-forward only construction, not animal/crop time.
func finish_fixture_builds(farm) -> void:
    for job in farm.construction_jobs:
        job.start_day=farm.day-1
        job.remaining=1
    if farm.advance_construction(): farm.rebuild_world()

func reference_can_step(world,from: Vector2,to: Vector2) -> bool:
    for obstacle in world.obstacles:
        if obstacle.delivery and int(world.farm.delivery_item_count())==0: continue
        var clearance: float=world.obstacle_clearance(to,obstacle)
        if clearance<0.0 and clearance<=world.obstacle_clearance(from,obstacle)+.00001: return false
    return true

func run_test() -> void:
    var farm = load("res://Farm.tscn").instantiate()
    root.add_child(farm)
    farm.gold = 100
    check(farm.flock_size() == 7 and farm.reserved_places() == 7, "Initial flock")
    farm.order_bird(1)
    check(farm.gold == 91 and farm.ordered_chicks == 1 and farm.reserved_places() == 8, "Chick purchase and reserved slot")
    farm.order_bird(0)
    check(farm.gold == 91 and farm.ordered_hens == 0, "Reject order when full")
    farm.open_menu(farm.SELL_HENS)
    farm.sell_bird(1)
    check(farm.gold==91 and farm.hens==4 and farm.animal_sale_value()==24, "Hen sale waits for dawn")
    farm.sell_bird(1)
    check(farm.animal_sale_count()==0 and farm.hens==4, "Cancel pending hen sale")
    farm.open_menu(farm.SELL_ROOSTERS)
    farm.sell_bird(0)
    check(farm.rooster_count==1 and not farm.has_available_rooster(), "Listed rooster cannot fertilize eggs")
    farm.sell_bird(0)
    check(not farm.has_available_rooster() and farm.gold==91, "Cancel rooster sale; uncared rooster cannot fertilize")
    farm.open_menu(5)
    farm.menu_action(60)
    check(farm.total_drunk() == farm.flock_size() and farm.next_care_visit().x == -1, "Instant watering without animation")
    farm.feed = 2
    farm.menu_action(50)
    check(farm.next_care_visit() == Vector3i(0,0,0), "Feeding queue begins with hungry hen")
    farm.finish_care_visit(0,0,0)
    advance_day(farm)
    check(farm.day == 2 and farm.feed == 0 and farm.nest_eggs == 2, "Sleep settles remaining feed exactly once")
    check(farm.hens == 4 and farm.chick_ages.size() == 3 and farm.rooster_count == 1 and farm.reserved_places() == 8, "All purchased birds arrive at dawn")
    check(farm.pending_birds() == 0 and farm.total_drunk() == 0 and farm.total_fed() == 0, "Daily care reset")
    check(farm.hen_data.size() == farm.hens and farm.chick_data.size() == farm.chick_ages.size() and farm.rooster_data.size() == farm.rooster_count, "Individual bird records match flock")
    check(farm.egg_quality(3,0.0)==0 and farm.egg_quality(4,0.0)==1 and farm.egg_quality(7,0.0)==2 and farm.egg_quality(10,.329)==3 and farm.egg_quality(10,.33)==2, "All egg tiers and 33 percent boundary")
    farm.menu_action(40)
    check(farm.egg_stock[0]==2 and farm.eggs==2, "Collect graded eggs")
    farm.open_menu(farm.SHIP_EGGS_MENU)
    farm.quantity=2
    farm.menu_action(90)
    check(farm.egg_stock[0]==0 and farm.egg_shipping[0]==2 and farm.egg_value(farm.egg_shipping)==8, "Ship by quality")
    farm.hen_data[0].trust=7
    farm.hen_data[1].trust=4
    farm.hen_data[2].trust=10
    farm.chick_data[0].trust=5
    farm.chick_data[0].name="Pip"
    farm.chick_data[0].custom_name=true
    farm.chick_ages[0]=5
    farm.chick_male[0]=true
    farm.feed=8
    farm.menu_action(60)
    farm.menu_action(50)
    advance_day(farm)
    check(farm.cash_due==8 and farm.egg_shipping[0]==0, "Graded shipment cash at dawn")
    check(farm.nest_records.size()==4 and farm.nest_records[0].quality==2 and farm.nest_records[1].quality==1 and farm.nest_records[2].quality>=2, "Egg quality follows individual trust")
    check(farm.hen_data[0].trust==7 and farm.hen_data[0].lifetime_eggs>=1, "No trust loss for missing petting")
    check(farm.rooster_data[-1].name=="Pip" and farm.rooster_data[-1].trust==5, "Growing bird preserves name and trust")
    farm.open_menu(farm.ROOSTER_MENU_BASE)
    var before_trust: int=farm.rooster_data[0].trust
    var rooster_at: Vector3=farm.scene_3d.rooster_models[0].root.position
    farm.player=Vector2(rooster_at.x,rooster_at.z)
    farm.menu_action(70)
    check(farm.rooster_data[0].trust==before_trust+1 and farm.rooster_data[0].petted, "Pet rooster")
    farm.open_menu(farm.CHICK_MENU_BASE)
    var chick_at: Vector3=farm.scene_3d.chicks[0].position
    farm.player=Vector2(chick_at.x,chick_at.z)
    farm.menu_action(70)
    check(farm.chick_data[0].petted, "Pet chick")
    advance_day(farm)
    check(farm.hen_data[0].trust==5 and farm.rooster_data[0].trust==maxi(0,before_trust-1) and not farm.rooster_data[0].petted, "Missing feed or water reduces trust once")
    var sample_counts: Array[int]=[1,1,1,1]
    check(farm.egg_value(sample_counts)==23, "All quality prices")
    farm.open_menu(farm.ROOSTER_MENU_BASE)
    farm.open_rename()
    farm.rename_field.text="Bert"
    farm.save_bird_name()
    farm.rename_dialog.hide()
    check(farm.rooster_data[0].name=="Bert", "Rename selected individual")
    await process_frame
    farm.open_menu(farm.SHIP_EGGS_MENU)
    await process_frame
    farm.open_menu(6)
    await process_frame
    check(farm.coop_capacity()==8 and farm.incubation_capacity()==1 and farm.feeder_capacity()==8, "Initial infrastructure")
    farm.gold=0
    farm.upgrade_feeder()
    finish_fixture_builds(farm)
    farm.upgrade_coop()
    finish_fixture_builds(farm)
    check(farm.coop_level==1 and farm.feeder_level==1, "Cannot upgrade without gold")
    farm.gold=3000
    farm.upgrade_coop()
    finish_fixture_builds(farm)
    check(farm.coop_capacity()==16 and farm.incubation_capacity()==3 and farm.gold==2800, "Coop level II")
    check(farm.scene_3d.coop_obstacles.size()==3 and farm.scene_3d.eggs_display.size()==18, "Expanded building collisions and nests")
    farm.upgrade_coop()
    finish_fixture_builds(farm)
    check(farm.coop_capacity()==24 and farm.incubation_capacity()==6 and farm.gold==2300, "Coop level III")
    farm.upgrade_coop()
    finish_fixture_builds(farm)
    check(farm.coop_capacity()==36 and farm.incubation_capacity()==10 and farm.gold==1300, "Coop level IV")
    farm.upgrade_coop()
    finish_fixture_builds(farm)
    check(farm.gold==1300 and farm.coop_level==4, "Maximum coop level")
    farm.upgrade_feeder()
    finish_fixture_builds(farm)
    check(farm.feeder_capacity()==24 and farm.gold==1200, "Feeder level II")
    farm.feed=30
    farm.menu_action(50)
    check(farm.stored_feed==24 and farm.feed==6 and farm.refill_amount()==0, "Fill reservoir without overflow")
    for expected in [16,8,0]:
        farm.menu_action(60)
        advance_day(farm)
        check(farm.stored_feed==expected and farm.feed==6, "Automatic daily reserve use")
        check(farm.feeding_requested==(expected>0), "Automatic next-day feeding queue")
    farm.upgrade_feeder()
    finish_fixture_builds(farm)
    check(farm.feeder_capacity()==56 and farm.gold==950, "Feeder level III")
    farm.feed=60
    farm.menu_action(50)
    check(farm.stored_feed==56 and farm.feed==4, "Maximum hopper refill")
    advance_day(farm)
    check(farm.stored_feed==48 and farm.feed==4, "Large hopper persists across dawn")
    farm.open_menu(3)
    await process_frame
    farm.open_menu(4)
    await process_frame
    farm.queue_free()
    await process_frame
    var behavior_farm = load("res://Farm.tscn").instantiate()
    root.add_child(behavior_farm)
    var world = behavior_farm.scene_3d
    behavior_farm.menu_action(60)
    behavior_farm.menu_action(50)
    behavior_farm.settle_pending_care()
    behavior_farm.day_elapsed=10.0
    for i in range(440):
        behavior_farm.clock+=.05
        world.update_scene(.05)
    check(behavior_farm.nest_eggs==0 and behavior_farm.fertile_eggs==0, "No eggs before dawn")
    check(not behavior_farm.lay_hen_egg(0), "Cannot lay twice in a day")
    behavior_farm.menu_action(40)
    check(not behavior_farm.lay_hen_egg(0) and behavior_farm.nest_eggs==0, "Collecting eggs cannot allow another egg")
    behavior_farm.day_elapsed=behavior_farm.EVENING_AT+1
    for i in range(200):
        behavior_farm.clock+=.05
        world.update_scene(.05)
    check(not world.chickens[0].visible and not world.chicks[0].visible and not world.rooster_models[0].root.visible, "Flock returns to coop at dusk")
    advance_day(behavior_farm)
    world.update_scene(.05)
    check(behavior_farm.day==2 and behavior_farm.day_elapsed==0 and world.chickens[0].visible and behavior_farm.nest_eggs==4 and behavior_farm.fertile_eggs==1, "Morning eggs from yesterday care")
    behavior_farm.collect_eggs()
    behavior_farm.feed=1
    behavior_farm.day_elapsed=behavior_farm.NIGHT_AT+1
    for i in range(200):
        behavior_farm.clock+=.05
        world.update_scene(.05)
    behavior_farm.menu_action(50)
    for i in range(160):
        behavior_farm.clock+=.05
        world.update_scene(.05)
    check(behavior_farm.total_fed()==1 and behavior_farm.stored_feed==0, "Night care overrides sleeping without blocking")
    advance_day(behavior_farm)
    check(behavior_farm.day==3 and behavior_farm.nest_eggs==0, "Missing water still prevents eggs")
    behavior_farm.queue_free()
    await process_frame
    var crop_farm = load("res://Farm.tscn").instantiate()
    root.add_child(crop_farm)
    crop_farm.gold=20
    check(crop_farm.wheat_seeds==12 and crop_farm.feed==100 and crop_farm.plots.size()==24 and crop_farm.scene_3d.beds.size()==24,"Expanded starter field and supplies")
    crop_farm.wheat_seeds=0
    crop_farm.open_menu(0)
    crop_farm.quantity=3
    crop_farm.menu_action(13)
    check(crop_farm.gold==11 and crop_farm.ordered_wheat_seeds==3 and crop_farm.wheat_seeds==0, "Wheat seed purchase")
    advance_day(crop_farm)
    crop_farm.menu_action(12)
    check(crop_farm.wheat_seeds==3 and crop_farm.delivered_wheat_seeds==0, "Wheat delivery")
    crop_farm.open_menu(crop_farm.SOW_MENU)
    crop_farm.menu_action(97)
    crop_farm.apply_tool(0,0)
    check(crop_farm.plots[0].crop=="wheat" and crop_farm.wheat_seeds==2 and crop_farm.seeds==12, "Wheat seed selection and consumption")
    crop_farm.apply_tool(0,0)
    check(crop_farm.wheat_seeds==2, "Occupied plot cannot consume seed")
    crop_farm.menu_action(96)
    crop_farm.apply_tool(1,0)
    crop_farm.manure=2
    crop_farm.fertilize_plot(0)
    crop_farm.apply_tool(0,1)
    check(not crop_farm.plots[0].wet and crop_farm.manure==2 and not crop_farm.plot_can_use(0,1) and not crop_farm.plot_can_use(0,3),"Wheat rejects water and fertilizer")
    crop_farm.fertilize_plot(1)
    crop_farm.fertilize_plot(1)
    check(crop_farm.manure==1 and crop_farm.plots[1].fertilized,"Carrot fertilizer once per cycle")
    crop_farm.apply_tool(2,0)
    crop_farm.scene_3d.sync_bed(1)
    crop_farm.scene_3d.sync_bed(2)
    var fertilized_dry: Color=crop_farm.scene_3d.soil_materials[1].albedo_color
    var normal_dry: Color=crop_farm.scene_3d.soil_materials[2].albedo_color
    crop_farm.apply_tool(1,1)
    crop_farm.apply_tool(2,1)
    crop_farm.scene_3d.sync_bed(1)
    crop_farm.scene_3d.sync_bed(2)
    var fertilized_wet: Color=crop_farm.scene_3d.soil_materials[1].albedo_color
    var normal_wet: Color=crop_farm.scene_3d.soil_materials[2].albedo_color
    check(fertilized_wet!=normal_wet and fertilized_wet.get_luminance()<fertilized_dry.get_luminance() and normal_wet.get_luminance()<normal_dry.get_luminance(),"Wet and fertilized soil remain distinguishable")
    for i in range(5):
        crop_farm.apply_tool(1,1)
        crop_farm.apply_tool(2,1)
        advance_day(crop_farm)
    check(crop_farm.plots[0].age==5 and crop_farm.plots[1].age==5 and crop_farm.plots[2].age==5,"Five nights, no accelerated carrot growth")
    crop_farm.apply_tool(1,crop_farm.HARVEST_MODE)
    crop_farm.apply_tool(0,2)
    check(crop_farm.carrots==0 and crop_farm.wheat==0,"Immature harvest rejected")
    advance_day(crop_farm)
    check(crop_farm.plots[0].age==6 and crop_farm.plots[1].age==5 and crop_farm.plots[1].fertilized,"Dry carrots stall, wheat grows without water, fertilizer persists")
    crop_farm.apply_tool(1,1)
    crop_farm.apply_tool(2,1)
    advance_day(crop_farm)
    check(crop_farm.plots[0].age==7 and crop_farm.plots[1].age==6 and crop_farm.plots[2].age==6,"Carrots mature after six watered nights")
    crop_farm.apply_tool(1,crop_farm.HARVEST_MODE)
    check(crop_farm.carrots==5 and crop_farm.plots[1].age==-1 and not crop_farm.plots[1].fertilized,"Fertilized harvest yields five and clears flag")
    crop_farm.apply_tool(2,crop_farm.HARVEST_MODE)
    check(crop_farm.carrots==8,"Unfertilized carrot harvest yields three")
    advance_day(crop_farm)
    crop_farm.scene_3d.update_scene(.05)
    check(crop_farm.plots[0].age==8 and crop_farm.scene_3d.plants[0].get_child_count()>0,"Mature wheat visual after eight nights")
    crop_farm.apply_tool(0,2)
    check(crop_farm.wheat==8 and crop_farm.plots[0].age==-1,"Harvest eight wheat")
    crop_farm.apply_tool(0,2)
    check(crop_farm.wheat==8,"No repeated harvest")
    crop_farm.close_menu()
    crop_farm.player=Vector2(.58,4.92)
    crop_farm.use_nearby()
    check(crop_farm.menu!=crop_farm.MILL_MENU,"No invisible mill interaction")
    crop_farm.player=crop_farm.STATIONS[0]+Vector2(0,.7)
    crop_farm.use_nearby()
    check(crop_farm.menu==0,"Order counter reachable")
    crop_farm.menu_action(crop_farm.MILL_SERVICE)
    check(crop_farm.menu==crop_farm.MILL_MENU,"Milling at order counter")
    var old_feed: int=crop_farm.feed
    crop_farm.quantity=7
    crop_farm.menu_action(95)
    crop_farm.finish_mill()
    crop_farm.collect_mill_feed()
    check(crop_farm.wheat==1 and crop_farm.feed==old_feed+14, "Grind wheat at two portions per unit")
    crop_farm.open_menu(1)
    crop_farm.menu_action(23)
    check(crop_farm.wheat==0 and crop_farm.shipping_wheat==1, "Ship wheat")
    advance_day(crop_farm)
    check(crop_farm.cash_due==2 and crop_farm.shipping_wheat==0, "Wheat sale credited once")
    crop_farm.menu_action(95)
    check(crop_farm.feed==old_feed+14, "No free feed from empty mill")
    crop_farm.open_menu(6)
    await process_frame
    crop_farm.open_menu(0)
    await process_frame
    crop_farm.open_menu(crop_farm.MILL_MENU)
    await process_frame
    check(crop_farm.STATION_NAMES[3]=="Chicken Coop", "Chicken Coop label")
    check(crop_farm.icon_textures.has("carrot_seed") and crop_farm.icon_textures.has("wheat_seed") and crop_farm.icon_textures.has("feed_sack") and crop_farm.icon_textures.has("wheat") and crop_farm.icon_textures.has("sunset"), "New SVG icons loaded")
    check(crop_farm.icon_textures["wheat_seed"] != crop_farm.icon_textures["wheat"], "Seed bag and crop have separate textures")
    check(not crop_farm.scene_3d.has_node("HandQuern"),"No hand quern model")
    var clear_path: Vector2=crop_farm.scene_3d.move_on_ground(Vector2(4.45,8.1),Vector2(0,2.8))
    check(clear_path.distance_to(Vector2(4.45,10.9))<.05,"Path past quern is unobstructed")
    var crossing: Vector2=crop_farm.scene_3d.move_on_ground(Vector2(.58,6.22),Vector2(0,-1.3))
    check(crossing.distance_to(Vector2(.58,4.92))<.05,"No invisible quern collision")
    crop_farm.close_menu()
    crop_farm.day_elapsed=0
    crop_farm.scene_3d.update_scene(.05)
    var day_energy: float=crop_farm.scene_3d.daylight.light_energy
    crop_farm.day_elapsed=crop_farm.NIGHT_AT+1
    crop_farm.scene_3d.update_scene(.05)
    check(crop_farm.day_phase()=="Night" and crop_farm.scene_3d.daylight.light_energy<day_energy*.25, "Visible night lighting")
    await process_frame
    advance_day(crop_farm)
    crop_farm.scene_3d.update_scene(.05)
    check(crop_farm.day_phase()=="Daylight" and is_equal_approx(crop_farm.scene_3d.daylight.light_energy,day_energy), "Morning restores daylight")
    crop_farm.queue_free()
    await process_frame
    var pig_farm = load("res://Farm.tscn").instantiate()
    root.add_child(pig_farm)
    check(pig_farm.pig_data.size()==2 and pig_farm.scene_3d.pigs.size()==2, "Two starter piglets and models")
    check(pig_farm.pig_data[0].special_ania and not pig_farm.pig_data[1].special_ania and not pig_farm.pig_data[1].protected, "Only Ania has special identity")
    check(pig_farm.scene_3d.pigs[0].head.has_node("AniaRibbon") and not pig_farm.scene_3d.pigs[1].head.has_node("AniaRibbon"), "Only Ania has a pink ribbon")
    check(pig_farm.flock_size()==7 and pig_farm.reserved_places()==7, "Pig pen independent from coop")
    check(pig_farm.pig_data[0].name=="Ania" and not pig_farm.pig_data[0].male and pig_farm.pig_data[0].protected, "Ania is a protected female")
    check(pig_farm.scene_3d.pigs[0].root.scale.x>=1.0, "Larger starter piglet")
    var initial_gold: int=pig_farm.gold
    pig_farm.sell_pig(0)
    check(pig_farm.pig_data.size()==2 and pig_farm.gold==initial_gold, "Cannot sell Ania")
    pig_farm.open_menu(pig_farm.PIG_MENU_BASE)
    pig_farm.open_rename()
    check(not pig_farm.rename_dialog.visible, "Cannot open rename dialog for Ania")
    pig_farm.rename_bird=pig_farm.pig_data[0]
    pig_farm.rename_field.text="Other"
    pig_farm.save_bird_name()
    check(pig_farm.pig_data[0].name=="Ania", "Direct rename guard")
    pig_farm.gold=100
    pig_farm.order_pig()
    pig_farm.order_pig()
    pig_farm.order_pig()
    pig_farm.order_pig()
    check(pig_farm.ordered_pigs==2 and pig_farm.gold==40, "Reserve pig capacity and charge exactly once")
    advance_day(pig_farm)
    pig_farm.scene_3d.update_scene(.05)
    check(pig_farm.pig_data.size()==4 and pig_farm.ordered_pigs==0 and pig_farm.scene_3d.pigs.size()==4, "Piglets delivered next day")
    for i in range(1,4):
        check(not pig_farm.pig_data[i].special_ania and not pig_farm.scene_3d.pigs[i].head.has_node("AniaRibbon"), "Ordinary and purchased pigs never have bows")
    pig_farm.close_menu()
    pig_farm.player=pig_farm.pig_pen_position()+Vector2(0,.58)
    pig_farm.use_nearby()
    check(pig_farm.menu==pig_farm.PIG_PEN_MENU, "Pig pen management reachable at new ledger")
    check(pig_farm.MAP_SIZE==38 and pig_farm.MAP_MIN==-8 and pig_farm.MAP_MAX==30, "Expanded map dimensions")
    check(pig_farm.scene_3d.PIG_PEN_HALF_WIDTH==3.2 and pig_farm.scene_3d.PIG_PEN_HALF_DEPTH==2.8 and pig_farm.scene_3d.PIG_PEN_ORIGIN.x<0, "Larger pig enclosure on left")
    var gate_start: Vector2=pig_farm.PIG_PEN_POSITION+Vector2(0,1.0)
    var gate_end: Vector2=pig_farm.scene_3d.move_on_ground(gate_start,Vector2(0,-1.7))
    check(gate_end.distance_to(gate_start+Vector2(0,-1.7))<.1, "New pig pen gate passable")
    var fence_start: Vector2=pig_farm.PIG_PEN_POSITION+Vector2(2.0,1.0)
    var fence_end: Vector2=pig_farm.scene_3d.move_on_ground(fence_start,Vector2(0,-1.7))
    check(fence_end.y>13.3, "Expanded front fence blocks passage")
    var west: Vector2=pig_farm.scene_3d.move_on_ground(Vector2(-7.0,20),Vector2(-3,0))
    var east: Vector2=pig_farm.scene_3d.move_on_ground(Vector2(28.0,20),Vector2(4,0))
    check(is_equal_approx(west.x,-7.77) and is_equal_approx(east.x,29.77), "New map limits")
    pig_farm.feed=9
    pig_farm.menu_action(99)
    check(pig_farm.pig_feed_reserve==4 and pig_farm.feed==5 and pig_farm.stored_feed==0, "Separate pig feed reserve")
    pig_farm.menu_action(99)
    check(pig_farm.feed==5 and pig_farm.pig_feed_reserve==4, "No overfill")
    pig_farm.menu_action(100)
    pig_farm.open_menu(pig_farm.PIG_MENU_BASE)
    var pig_at: Vector3=pig_farm.scene_3d.pigs[0].root.position
    pig_farm.player=Vector2(pig_at.x,pig_at.z)
    pig_farm.menu_action(70)
    check(pig_farm.pig_data[0].trust==1, "Pet piglet")
    advance_day(pig_farm)
    check(pig_farm.pig_data[0].growth==1 and pig_farm.pig_data[0].trust==1 and pig_farm.feed==5, "Sleep settles pig care without waiting")
    pig_farm.feed=8
    pig_farm.refill_pigs()
    advance_day(pig_farm)
    check(pig_farm.pig_data[0].growth==1 and pig_farm.pig_data[0].trust==0, "Missing water stalls growth and reduces trust")
    for i in range(5):
        pig_farm.feed=8
        pig_farm.refill_pigs()
        pig_farm.menu_action(100)
        advance_day(pig_farm)
    check(pig_farm.pig_data[0].growth==6 and pig_farm.pig_sale_price(0)==75, "Adult after six cared days")
    pig_farm.open_menu(pig_farm.SELL_PIGS_MENU)
    pig_farm.menu_action(110)
    check(pig_farm.pig_data.size()==4 and pig_farm.gold==40 and pig_farm.pig_data[0].name=="Ania", "Ania remains protected after growth")
    pig_farm.scene_3d.update_scene(.05)
    check(is_equal_approx(pig_farm.scene_3d.pigs[0].root.scale.x,1.6), "Larger adult pig")
    check(pig_farm.scene_3d.pigs[0].head.has_node("AniaRibbon"), "Ania keeps ribbon after growth")
    pig_farm.menu_action(111)
    check(pig_farm.pig_data.size()==4 and pig_farm.gold==40 and pig_farm.animal_sale_value()==75, "Adult pig waits for pickup")
    advance_day(pig_farm)
    check(pig_farm.pig_data.size()==3 and pig_farm.cash_due==75 and pig_farm.scene_3d.pigs.size()==3 and pig_farm.pig_data[0].name=="Ania", "Adult pig removed and credited at dawn")
    pig_farm.menu_action(22)
    pig_farm.pig_data[1].name="Ania"
    pig_farm.scene_3d.update_scene(.05)
    check(not pig_farm.scene_3d.pigs[1].head.has_node("AniaRibbon"), "Renaming another pig Ania never gives a ribbon")
    pig_farm.open_menu(pig_farm.PIG_MENU_BASE)
    await process_frame
    pig_farm.open_menu(pig_farm.PIG_PEN_MENU)
    await process_frame
    pig_farm.open_menu(pig_farm.SELL_PIGS_MENU)
    await process_frame
    pig_farm.close_menu()
    check(pig_farm.camera_mode==1 and pig_farm.CAMERA_NAMES[pig_farm.camera_mode]=="Straight", "Default camera is Straight")
    check(absf(pig_farm.scene_3d.active_camera_offset.x)<.001, "Straight is active immediately at startup")
    pig_farm.camera_mode=0
    for i in range(40):
        pig_farm.scene_3d.update_scene(.05)
    check(pig_farm.camera_mode==0, "Classic comparison available")
    var classic_size: float=pig_farm.scene_3d.camera.size
    var classic_pitch: float=pig_farm.scene_3d.active_camera_offset.normalized().y
    var old_diagonal: Vector2=Vector2(1.0/39+1.0/24,1.0/24-1.0/39).normalized()
    check(pig_farm.scene_3d.screen_move_direction(Vector2(1,1)).distance_to(old_diagonal)<.001, "Original Classic controls preserved")
    # Use realistic touch geometry instead of the tiny headless viewport.
    pig_farm.screen=Vector2(420,800)
    pig_farm.ui=1.0
    var view_button: Vector2=pig_farm.camera_button_rect().get_center()
    pig_farm.press(view_button,-1)
    check(pig_farm.camera_mode==1 and pig_farm.finger==-99, "View button switches without starting joystick")
    for i in range(40):
        pig_farm.scene_3d.update_scene(.05)
    check(pig_farm.CAMERA_NAMES[1]=="Straight" and absf(pig_farm.scene_3d.active_camera_offset.x)<.001, "Straight view aligns with map axes")
    check(absf(pig_farm.scene_3d.camera.size-classic_size*.90)<.01 and absf(pig_farm.scene_3d.active_camera_offset.normalized().y-classic_pitch)<.001, "Straight retains Classic pitch with ten percent closer zoom")
    check(pig_farm.scene_3d.screen_move_direction(Vector2.RIGHT).distance_to(Vector2.RIGHT)<.001, "Straight right movement follows world x")
    check(pig_farm.scene_3d.screen_move_direction(Vector2.UP).distance_to(Vector2.UP)<.001, "Straight up movement follows negative world z")
    pig_farm.press(view_button,-1)
    for i in range(40):
        pig_farm.scene_3d.update_scene(.05)
    check(pig_farm.camera_mode==2 and pig_farm.scene_3d.camera.size<classic_size*.80 and pig_farm.scene_3d.active_camera_offset.normalized().y<classic_pitch*.75, "Closer view lowers pitch and zooms in")
    check(pig_farm.scene_3d.screen_move_direction(Vector2.RIGHT).distance_to(Vector2(1,-1).normalized())<.001, "Camera screen-right orientation")
    pig_farm.press(view_button,-1)
    for i in range(35):
        pig_farm.scene_3d.update_scene(.05)
    check(pig_farm.camera_mode==3 and pig_farm.scene_3d.active_camera_offset.normalized().y>.9 and pig_farm.scene_3d.camera.size>classic_size*1.1, "Top view raises pitch and zooms out")
    pig_farm.press(view_button,-1)
    for i in range(35):
        pig_farm.scene_3d.update_scene(.05)
    check(pig_farm.camera_mode==0 and absf(pig_farm.scene_3d.camera.size-classic_size)<.01, "Cycle back to Classic")
    await process_frame
    pig_farm.queue_free()
    await process_frame
    var breeding_farm = load("res://Farm.tscn").instantiate()
    root.add_child(breeding_farm)
    breeding_farm.pig_data[0].growth=6
    breeding_farm.pig_data[1].growth=6
    breeding_farm.pig_data[1].male=true
    check(not breeding_farm.sow_ready(0), "Unfed adults cannot breed")
    breeding_farm.pig_data[0].fed=true
    breeding_farm.pig_data[1].fed=true
    check(not breeding_farm.sow_ready(0), "Unwatered adults cannot breed")
    breeding_farm.pig_watered=true
    check(breeding_farm.sow_ready(0), "Cared adult sow and boar can breed")
    breeding_farm.pig_data[1].sick=true
    check(not breeding_farm.sow_ready(0) and "Boar sick" in load("res://LivestockRules.gd").breeding_blockers("pig",breeding_farm.pig_data,0,true,2,2),"Sick boar blocks breeding with reason")
    breeding_farm.pig_data[1].sick=false
    breeding_farm.pig_data[1].fed=false
    check(not breeding_farm.sow_ready(0),"Unfed boar blocks breeding")
    breeding_farm.pig_data[1].fed=true
    breeding_farm.breed_pig(0)
    breeding_farm.pig_data[0].birth_count=2
    check(breeding_farm.pig_data[0].litter==2 and breeding_farm.pig_data[0].pregnancy==5 and breeding_farm.pig_reserved_places()==4, "Reserve both birth places at conception")
    breeding_farm.gold=3000
    breeding_farm.order_pig()
    check(breeding_farm.ordered_pigs==0 and breeding_farm.gold==3000, "Reserved births block ordering")
    breeding_farm.breed_pig(0)
    check(breeding_farm.pig_data[0].pregnancy==5 and breeding_farm.pig_data[0].litter==2, "No duplicate pregnancy")
    advance_day(breeding_farm)
    check(breeding_farm.pig_data[0].pregnancy==5,"Unfed pregnancy pauses")
    check(breeding_farm.pig_ration(0)==4,"Pregnant sow needs four portions")
    for i in range(4):
        breeding_farm.pig_feed_reserve=6
        advance_day(breeding_farm)
    check(breeding_farm.pig_data.size()==2 and breeding_farm.pig_data[0].pregnancy==1, "Five fed days gestation")
    breeding_farm.pig_feed_reserve=6
    advance_day(breeding_farm)
    breeding_farm.scene_3d.update_scene(.05)
    check(breeding_farm.pig_data.size()==4 and breeding_farm.pig_data[0].recovery==3 and breeding_farm.pig_data[0].lifetime_piglets==2, "Two births and three day recovery")
    for i in range(2,4):
        check(breeding_farm.pig_data[i].mother_id==breeding_farm.pig_data[0].id and not breeding_farm.pig_data[i].special_ania and not breeding_farm.scene_3d.pigs[i].head.has_node("AniaRibbon"), "Mother identity without inheriting special ribbon")
    breeding_farm.upgrade_pig_pen()
    finish_fixture_builds(breeding_farm)
    check(breeding_farm.pig_capacity()==8 and breeding_farm.gold==2700 and is_equal_approx(breeding_farm.scene_3d.pig_pen_depth,4.4) and is_equal_approx(breeding_farm.scene_3d.pig_pen_width,3.65), "Physical pen expansion")
    check(not breeding_farm.sow_ready(0), "Recovery prevents immediate breeding")
    breeding_farm.upgrade_pig_feeder()
    finish_fixture_builds(breeding_farm)
    check(breeding_farm.pig_feeder_capacity()==48 and breeding_farm.gold==2550, "Pig feeder upgrade")
    breeding_farm.feed=50
    breeding_farm.refill_pigs()
    check(breeding_farm.pig_feed_reserve==48 and breeding_farm.feed==2, "Pig feeder fills to capacity")
    for i in range(3):
        breeding_farm.pig_watered=true
        advance_day(breeding_farm)
    check(breeding_farm.pig_feed_reserve==30 and breeding_farm.pig_data[0].recovery==0 and not breeding_farm.sow_ready(0), "Stored feed consumed daily and recovery ends; new day needs care")
    breeding_farm.carrots=3
    breeding_farm.feed_pig_carrots()
    check(breeding_farm.carrots==0 and breeding_farm.pig_feed_reserve==36, "Carrots convert to pig rations")
    check(breeding_farm.manure_ready==7, "Cared adults produce fertilizer")
    breeding_farm.menu_action(136)
    check(breeding_farm.manure==7 and breeding_farm.manure_ready==0, "Collect fertilizer once")
    breeding_farm.apply_tool(0,0)
    breeding_farm.fertilize_plot(0)
    breeding_farm.fertilize_plot(0)
    check(breeding_farm.manure==6 and breeding_farm.plots[0].fertilized, "Fertilizer applied once")
    breeding_farm.apply_tool(0,1)
    advance_day(breeding_farm)
    check(breeding_farm.plots[0].age==1 and breeding_farm.plots[0].fertilized, "Fertilizer persists and does not accelerate growth")
    for trust in [0,3,4,7,10]:
        breeding_farm.pig_data[0].trust=trust
        check(breeding_farm.pig_sale_price(0)==75,"Adult pig fixed sale price")
    check(breeding_farm.pig_sale_price(2)==18,"Piglet fixed sale price")
    breeding_farm.pig_data[0].trust=4
    breeding_farm.pig_data[0].fed=true
    breeding_farm.pig_watered=true
    check(not breeding_farm.search_pig_truffle(0),"No daytime truffle production")
    breeding_farm.dawn_production=true
    breeding_farm.search_pig_truffle(0)
    var found: int=breeding_farm.truffles_ready
    check(breeding_farm.pig_data[0].truffle_day==breeding_farm.day and not breeding_farm.search_pig_truffle(0) and breeding_farm.truffles_ready==found, "One daily search roll")
    breeding_farm.dawn_production=false
    breeding_farm.truffles_ready=2
    breeding_farm.menu_action(137)
    breeding_farm.quantity=2
    breeding_farm.menu_action(138)
    advance_day(breeding_farm)
    check(breeding_farm.cash_due==40 and breeding_farm.shipping_truffles==0, "Truffle shipment proceeds")
    breeding_farm.upgrade_pig_pen()
    finish_fixture_builds(breeding_farm)
    breeding_farm.upgrade_pig_pen()
    finish_fixture_builds(breeding_farm)
    breeding_farm.upgrade_pig_feeder()
    finish_fixture_builds(breeding_farm)
    check(breeding_farm.pig_capacity()==20 and breeding_farm.pig_feeder_capacity()==112 and is_equal_approx(breeding_farm.scene_3d.pig_pen_depth,7.6), "Maximum enclosure and feeder")
    var paths: Node3D=breeding_farm.scene_3d.get_node("FarmPaths")
    check(paths.get_child_count()==14, "Seven continuous dirt paths including the market and showcase and their batched detail meshes")
    for route in paths.get_children():
        check(route is MeshInstance3D and route.mesh.get_surface_count()==1 and route.mesh.get_faces().size()>0, "Path geometry generated")
    var access: Node3D=breeding_farm.scene_3d.pig_pen_root.get_node("PigAccessPath")
    var access_mesh: MeshInstance3D=access.get_node("DirtRibbon")
    var access_bounds: AABB=access_mesh.mesh.get_aabb()
    check(access_bounds.end.z>20.5 and access_bounds.position.z<14.5, "Expanded pen access follows new gate")
    check(breeding_farm.scene_3d.move_on_ground(Vector2(4.5,12),Vector2(0,1.5)).distance_to(Vector2(4.5,13.5))<.01, "Paths do not block movement")
    for m in [breeding_farm.PIG_PEN_MENU,breeding_farm.PIG_BREED_MENU,breeding_farm.PIG_FEED_MENU,breeding_farm.PIG_PRODUCTS_MENU,breeding_farm.SELL_PIGS_MENU,breeding_farm.PIG_MENU_BASE,6,1]:
        breeding_farm.open_menu(m)
        await process_frame
    breeding_farm.queue_free()
    await process_frame
    var field_farm = load("res://Farm.tscn").instantiate()
    root.add_child(field_farm)
    field_farm.player=Vector2(7.5,7.15)
    field_farm.mode=0
    var reachable: int=field_farm.nearest_work_plot()
    check(reachable>=0 and field_farm.player.distance_to(Vector2(field_farm.plots[reachable].uv)+Vector2(.5,.5))>1.45, "Sow from outside previous reach")
    var start_seeds: int=field_farm.seeds
    var use_pt: Vector2=field_farm.use_center()
    field_farm.press(use_pt,7)
    for i in range(90):
        field_farm._process(.05)
    check(field_farm.seeds==start_seeds-3 and field_farm.nearest_work_plot()==-1 and field_farm.work_index==-1, "Holding USE plants only three nearby beds, no movement")
    check(field_farm.player==Vector2(7.5,7.15), "No need to stand on plot")
    field_farm.release(7)
    field_farm.mode=1
    var first_water: int=field_farm.nearest_work_plot()
    field_farm.press(use_pt,8)
    field_farm.release(8)
    for i in range(40):
        field_farm._process(.05)
    check(field_farm.plots[first_water].wet and field_farm.work_index==-1, "Releasing USE completes exactly current work")
    var next_water: int=field_farm.nearest_work_plot()
    check(next_water>=0 and next_water!=first_water, "Water target skips previously watered beds")
    field_farm.press(use_pt,9)
    for i in range(70):
        field_farm._process(.05)
    field_farm.release(9)
    var wet_count := 0
    for bed in field_farm.plots:
        if bed.wet: wet_count+=1
    check(wet_count==3 and field_farm.nearest_work_plot()==-1, "Hold USE waters each growing bed once")
    field_farm.mode=field_farm.HARVEST_MODE
    check(field_farm.nearest_work_plot()==-1, "Immature crops not selected for harvest")
    for bed in field_farm.plots:
        if bed.age>=0: bed.age=field_farm.CARROT_GROWTH
    field_farm.press(use_pt,10)
    for i in range(85):
        field_farm._process(.05)
    field_farm.release(10)
    check(field_farm.carrots==9 and field_farm.work_index==-1, "Repeat harvesting only eligible nearby crops")
    field_farm.player=Vector2(25,25)
    field_farm.mode=0
    check(field_farm.nearest_work_plot()==-1, "No remote work")
    for counter in [0,1]:
        var station: Vector2=field_farm.station_position(counter)
        var approach := Vector2(station.x,field_farm.scene_3d.MARKET_ROAD_Z)
        field_farm.player=field_farm.scene_3d.move_on_ground(approach,station+Vector2(0,.82)-approach)
        check(field_farm.resolve_use_target().x==counter,"Market counter accessible from road")
    field_farm.player=field_farm.STATIONS[0]
    field_farm.press(use_pt,11)
    check(field_farm.menu==0 and field_farm.use_finger==field_farm.NO_USE_FINGER, "Stations still open without repeat")
    field_farm.release(11)
    field_farm.queue_free()
    await process_frame
    var trade_farm = load("res://Farm.tscn").instantiate()
    root.add_child(trade_farm)
    trade_farm.gold=300
    trade_farm.open_menu(trade_farm.ORDER_SEEDS_MENU)
    trade_farm.quantity=3
    trade_farm.menu_action(10)
    trade_farm.menu_action(13)
    trade_farm.menu_action(11)
    trade_farm.order_pig()
    trade_farm.order_bird(0)
    check(trade_farm.pending_order_value()==81 and trade_farm.gold==219, "Order summary matches payment")
    trade_farm.open_menu(trade_farm.ORDER_CANCEL_MENU)
    trade_farm.quantity=99
    trade_farm.menu_action(170)
    trade_farm.menu_action(176)
    check(trade_farm.ordered_seeds==0 and trade_farm.ordered_pigs==0 and trade_farm.gold==255 and trade_farm.pending_order_value()==45, "Refund and release reserved pig space")
    trade_farm.menu_action(176)
    check(trade_farm.gold==255, "Cannot refund twice")
    trade_farm.carrots=12
    trade_farm.wheat=8
    trade_farm.truffles=2
    trade_farm.egg_stock[2]=5
    trade_farm.eggs=5
    trade_farm.quantity=12
    trade_farm.menu_action(20)
    trade_farm.menu_action(23)
    trade_farm.menu_action(138)
    trade_farm.menu_action(92)
    check(trade_farm.shipment_value()==146, "All four goods and graded eggs valued")
    trade_farm.scene_3d.update_trade_displays()
    var crates=trade_farm.scene_3d
    var unchanged=crates.last_trade_revision
    var packed_carrots=trade_farm.shipping_carrots
    crates.update_trade_displays()
    check(crates.last_trade_revision==unchanged,"No trade changes during a redraw")
    trade_farm.stock.put(trade_farm,"shipment","carrots",0)
    crates.update_trade_displays()
    check(not crates.shipment_groups[0].get_child(0).visible,"Storage writes refresh the shipment")
    trade_farm.shipping_carrots=packed_carrots
    crates.update_trade_displays()
    check(crates.shipment_groups[0].get_child(0).visible,"Legacy item access refreshes shipment")
    for category in trade_farm.scene_3d.shipment_groups:
        check(category.get_child(0).visible, "Packed product category displayed")
    check(trade_farm.scene_3d.shipment_groups[0].get_child(1).visible and not trade_farm.scene_3d.shipment_groups[0].get_child(2).visible, "Shipment count changes crate visuals")
    trade_farm.withdraw_shipment(0,2)
    trade_farm.withdraw_shipment(5,2)
    check(trade_farm.carrots==2 and trade_farm.egg_stock[2]==2 and trade_farm.eggs==2 and trade_farm.shipment_value()==124, "Withdraw product and preserve egg grade")
    trade_farm.next_day()
    trade_farm.scene_3d.update_trade_displays()
    check(trade_farm.merchant_pending and trade_farm.cash_due==0 and trade_farm.delivered_wheat_seeds==0 and trade_farm.hens==4,"No new earnings or arrivals before cart stops")
    check(trade_farm.validate_state(trade_farm.snapshot_state()),"Pending merchant save validates")
    trade_farm.day_elapsed=8.0
    trade_farm.settle_merchant_arrival()
    trade_farm.settle_merchant_arrival()
    trade_farm.scene_3d.update_trade_displays()
    check(trade_farm.cash_due==124 and trade_farm.shipment_value()==0 and trade_farm.pending_order_value()==0, "Cart arrival settles trade once")
    check(trade_farm.delivered_wheat_seeds==3 and trade_farm.delivered_feed==3 and trade_farm.hens==5, "Remaining supplies and animal arrive")
    check(trade_farm.scene_3d.delivery_display.visible and trade_farm.scene_3d.merchant_cart.visible, "Morning merchant and delivered goods visible")
    check(trade_farm.scene_3d.merchant_cart.find_child("MiniaturePony",true,false)!=null and trade_farm.scene_3d.merchant_cart.find_child("HalflingMerchant",true,false)!=null and trade_farm.scene_3d.merchant_wheels.size()==4, "Open cart driver and pony built")
    var team: Node3D=trade_farm.scene_3d.merchant_cart
    var stop_x: float=(trade_farm.station_position(0).x+trade_farm.station_position(1).x)*.5
    var visit_time: float=trade_farm.day_elapsed
    var last_x := INF
    var clear_route := true
    var cart_parts := team.find_children("*","MeshInstance3D",true,false)
    var driver := team.find_child("HalflingMerchant",true,false) as Node3D
    check(driver.global_basis.get_scale().y>1.0 and driver.find_child("ChestnutCurls",true,false)!=null,"Full-sized seated Halfling merchant")
    var min_edge := INF
    var max_edge := -INF
    for tick in range(160):
        trade_farm.day_elapsed=tick*.1
        trade_farm.scene_3d.update_merchant()
        for part in cart_parts:
            var bounds: AABB=part.global_transform*part.get_aabb()
            min_edge=minf(min_edge,bounds.position.z)
            max_edge=maxf(max_edge,bounds.end.z)
        clear_route=clear_route and team.position.x<=last_x and max_edge<7.385 and min_edge>=6.0 and is_equal_approx(team.rotation.y,-PI*.5)
        if tick>=80 and tick<=110: clear_route=clear_route and is_equal_approx(team.position.x,stop_x)
        last_x=team.position.x
    print("CART CLEARANCE ",min_edge," to ",max_edge)
    check(clear_route and last_x<trade_farm.MAP_MIN,"Whole cart clears coop and fields, stops at market and exits west")
    trade_farm.day_elapsed=visit_time
    trade_farm.scene_3d.update_merchant()
    trade_farm.menu_action(12)
    trade_farm.menu_action(22)
    trade_farm.scene_3d.update_trade_displays()
    check(trade_farm.gold==379 and not trade_farm.scene_3d.delivery_display.visible and trade_farm.scene_3d.merchant_cart.visible, "Collect after merchant stops")
    trade_farm.day_elapsed=21.0
    trade_farm.scene_3d.update_trade_displays()
    check(not trade_farm.scene_3d.merchant_cart.visible, "Merchant leaves after cosmetic visit")
    for m in [0,1,trade_farm.ORDER_SEEDS_MENU,trade_farm.ORDER_SUPPLIES_MENU,trade_farm.ORDER_DELIVERIES_MENU,trade_farm.ORDER_SUMMARY_MENU,trade_farm.ORDER_CANCEL_MENU,trade_farm.SHIP_ADD_MENU,trade_farm.SHIP_REMOVE_MENU,trade_farm.SHIP_REMOVE_EGGS_MENU]:
        trade_farm.open_menu(m)
        await process_frame
    trade_farm.queue_free()
    await process_frame
    var livestock = load("res://Farm.tscn").instantiate()
    root.add_child(livestock)
    livestock.gold=100
    livestock.open_menu(3)
    livestock.menu_action(150)
    check(livestock.menu==4,"Coop feeder via main menu")
    livestock.menu_action(153)
    livestock.menu_action(151)
    livestock.menu_action(60)
    check(livestock.watered,"Coop water via main menu")
    livestock.close_menu()
    livestock.player=livestock.scene_3d.pig_trough_position(0)
    livestock.use_nearby()
    check(livestock.menu==livestock.PIG_FEED_MENU,"Direct pig feeder interaction")
    livestock.close_menu()
    livestock.player=livestock.scene_3d.pig_trough_position(1)
    livestock.use_nearby()
    check(livestock.menu==livestock.PIG_WATER_MENU,"Direct pig water interaction")
    livestock.menu_action(100)
    check(livestock.pig_watered,"Pig water filled directly")
    livestock.open_menu(3)
    livestock.menu_action(154)
    livestock.menu_action(156)
    livestock.menu_action(190)
    check(livestock.bird_kind()==0 and livestock.bird_index()==0,"Individual animal via list")
    livestock.player=Vector2(8.1,10.6)
    livestock.scene_3d.chickens[0].position=Vector3(10,0,9.6)
    livestock.menu_action(161)
    check(livestock.called_id==livestock.hen_data[0].id and livestock.menu==-1,"Call selected hen")
    for i in range(100):
        livestock.scene_3d.update_scene(.05)
    var hen_at: Vector3=livestock.scene_3d.chickens[0].position
    check(livestock.player.distance_to(Vector2(hen_at.x,hen_at.z))<1.3,"Called hen walks into petting range")
    livestock.open_menu(7)
    livestock.menu_action(70)
    check(livestock.hen_data[0].petted and livestock.hen_data[0].trust==1,"Pet after call")
    livestock.open_menu(livestock.SELL_HENS)
    livestock.sell_bird(0)
    livestock.open_menu(livestock.SELL_CHICKS)
    livestock.sell_bird(0)
    livestock.open_menu(livestock.SELL_ROOSTERS)
    livestock.sell_bird(0)
    livestock.sell_pig(1)
    check(livestock.animal_sale_count()==4 and livestock.animal_sale_value()==71 and livestock.gold==100,"All animal types use deferred sale")
    advance_day(livestock)
    check(livestock.hens==3 and livestock.chick_data.size()==1 and livestock.rooster_count==0 and livestock.pig_data.size()==1 and livestock.cash_due==71,"All listed animals leave at dawn")
    advance_day(livestock)
    check(livestock.cash_due==71,"No duplicate animal payouts")
    livestock.menu_action(22)
    check(livestock.gold==171 and livestock.cash_due==0,"Collect animal sale proceeds at shipping")
    for m in [3,4,5,livestock.PIG_PEN_MENU,livestock.PIG_WATER_MENU,livestock.ANIMAL_GROUP_MENU,livestock.ANIMAL_LIST_MENU,livestock.COOP_PRODUCTS_MENU,livestock.SELL_HENS,livestock.SELL_PIGS_MENU,livestock.ORDER_SEEDS_MENU,livestock.ORDER_BIRDS]:
        livestock.open_menu(m)
        await process_frame
    livestock.queue_free()
    await process_frame
    var menu_farm = load("res://Farm.tscn").instantiate()
    root.add_child(menu_farm)
    menu_farm.open_menu(menu_farm.PIG_PEN_MENU)
    await process_frame
    check(menu_farm.menu_ui>=.9 and menu_farm.menu_content_pages>=1,"Independent larger menu scale")
    menu_farm.open_menu(6)
    await process_frame
    check(menu_farm.menu_content_pages>=1,"Inventory uses readable paginated cells")
    menu_farm.menu_content_pages=3
    menu_farm.menu_action(-5)
    check(menu_farm.menu_content_page==1,"Menu next page")
    menu_farm.menu_action(-4)
    check(menu_farm.menu_content_page==0,"Menu previous page")
    menu_farm.open_menu(0)
    check(menu_farm.menu_content_page==0,"New menu resets content pagination")
    menu_farm.open_menu(menu_farm.TOOLS_MENU)
    await process_frame
    var has_tool_back := false
    for button in menu_farm.menu_buttons:
        if int(button.action)==778: has_tool_back=true
    check(has_tool_back,"Tools back button stays visible")
    menu_farm.menu_action(778)
    check(menu_farm.menu==2,"Tools back returns to home")
    menu_farm.carrots=125
    menu_farm.wheat=105
    menu_farm.truffles=3
    menu_farm.open_menu(menu_farm.SHIP_ADD_MENU)
    await process_frame
    var has_all := false
    for button in menu_farm.menu_buttons:
        if int(button.action)==-6: has_all=true
    check(has_all,"Shipping has All quantity button")
    menu_farm.menu_action(-6)
    menu_farm.menu_action(20)
    menu_farm.menu_action(23)
    menu_farm.menu_action(138)
    check(menu_farm.carrots==0 and menu_farm.wheat==0 and menu_farm.truffles==0 and menu_farm.shipping_carrots==125 and menu_farm.shipping_wheat==105 and menu_farm.shipping_truffles==3,"All ships selected product even beyond 99")
    menu_farm.open_menu(menu_farm.SHIP_EGGS_MENU)
    check(not menu_farm.quantity_all,"New menu resets All")
    menu_farm.egg_stock[0]=110
    menu_farm.egg_stock[3]=3
    menu_farm.eggs=113
    menu_farm.menu_action(-6)
    menu_farm.menu_action(90)
    check(menu_farm.egg_stock[0]==0 and menu_farm.egg_shipping[0]==110 and menu_farm.egg_shipping[3]==3 and menu_farm.eggs==0,"All ships all egg grades")
    menu_farm.menu_action(-3)
    check(not menu_farm.quantity_all and menu_farm.quantity==2,"Plus exits All mode")
    menu_farm.queue_free()
    await process_frame
    var audit = load("res://Farm.tscn").instantiate()
    root.add_child(audit)
    var path := "user://greenhill-audit-test.save"
    for suffix in ["",".bak",".tmp"]:
        if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
    audit.gold=123
    audit.camera_mode=2
    audit.player=Vector2(7.5,7.15)
    audit.pig_data[1].name="Pip"
    audit.pig_data[1].custom_name=true
    audit.hen_data[0].trust=6
    audit.apply_tool(0,0)
    audit.apply_tool(0,1)
    audit.ordered_feed=3
    audit.egg_stock[1]=2
    audit.eggs=2
    audit.toggle_animal_sale(2,0)
    check(audit.validate_state(audit.snapshot_state()),"Live save state passes validation")
    check(audit.write_save(path),"Write local versioned save")
    audit.gold=222
    check(audit.write_save(path),"Replace save with backup")
    var saved: Dictionary=audit.read_save(path)
    check(not saved.is_empty() and saved.get("gold")==222,"Read latest save")
    audit.gold=0
    audit.camera_mode=0
    audit.player=Vector2.ZERO
    check(audit.restore_state(saved),"Load save and rebuild world")
    check(audit.gold==222 and audit.camera_mode==2 and audit.player==Vector2(7.5,7.15) and audit.pig_data[1].name=="Pip" and audit.hen_data[0].trust==6 and audit.plots[0].wet and audit.ordered_feed==3 and audit.egg_stock[1]==2 and audit.animal_sale_value()==23,"Save preserves economy, crop, animals, camera, pending trade and player position")
    var corrupt := FileAccess.open(path,FileAccess.WRITE)
    corrupt.store_var({"schema":999},false)
    corrupt.close()
    var backup: Dictionary=audit.read_save(path)
    check(not backup.is_empty() and backup.get("gold")==123,"Reject unknown schema and recover backup")
    check(audit.restore_state(backup),"Restore fallback after corruption")
    audit.gold=333
    check(audit.write_save(path),"Write after backup recovery")
    check(audit.read_single_save(path+".bak").get("gold")==123,"Recovery preserves good backup")
    check(audit.read_single_save(path).get("gold")==333,"Recovered primary valid")
    var broken: Dictionary=saved.duplicate(true)
    broken.gold=-1
    check(not audit.validate_state(broken),"Reject invalid money")
    for suffix in ["",".bak",".tmp"]:
        if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
    var legacy: Dictionary=saved.duplicate(true)
    legacy.plots.resize(12)
    legacy.plots[0].age=2
    legacy.plots[0].crop="carrot"
    legacy.plots[0].fertilized=true
    legacy.plots[1].age=2
    legacy.plots[1].crop="wheat"
    legacy.plots[1].wet=true
    legacy.plots[1].fertilized=true
    legacy.feed=8
    legacy.wheat_seeds=1
    var migrated: Dictionary=audit.migrate_legacy_state(legacy)
    check(audit.validate_state(migrated) and migrated.plots.size()==24,"Old 12-plot save migrates to 24 plots")
    check(migrated.plots[0].age==6 and migrated.plots[0].fertilized and migrated.plots[1].age==5 and not migrated.plots[1].wet and not migrated.plots[1].fertilized,"Legacy crop maturity and fertilizer migrated")
    check(migrated.gold==222 and migrated.feed==100 and migrated.wheat_seeds==13 and migrated.manure==int(legacy.manure)+1,"Migration preserves money and grants one-time supplies")
    var legacy_file := FileAccess.open(path,FileAccess.WRITE)
    legacy_file.store_var({"schema":1,"state":legacy},false)
    legacy_file.close()
    var loaded_legacy: Dictionary=audit.read_save(path)
    check(not loaded_legacy.is_empty() and loaded_legacy.plots.size()==24,"Read schema 1 save through migration")
    check(audit.restore_state(loaded_legacy) and audit.write_save(path),"Write migrated schema 2 save")
    var reloaded: Dictionary=audit.read_save(path)
    check(reloaded.feed==100 and reloaded.wheat_seeds==13,"No duplicate supply grant on reload")
    for suffix in ["",".bak",".tmp"]:
        if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
    audit.start_new_session()
    check(audit.day==1 and audit.gold==20 and audit.seeds==6 and audit.wheat_seeds==6 and audit.feed==20 and audit.pig_data.size()==1 and audit.pig_data[0].name=="Ania" and audit.pig_data[0].growth==3 and audit.flock_size()==0,"New session starts with only young Ania and six of each seed")
    check(audit.progression and not audit.coop_built and not audit.pen_built and not audit.mill_built and audit.land_level==0 and audit.house_level==1 and audit.mode==audit.HOE_MODE,"New farm has no purchased buildings or extra land")
    check(audit.validate_state(audit.snapshot_state()),"Fresh progression save validates")
    check(audit.bag_capacity()==12 and audit.bag_used()==3 and audit.bag_room("feed")==180,"Backpack starts with 12 slots and 20 per stack")
    var bag_fixture: Dictionary=audit.snapshot_state()
    audit.feed=200
    check(audit.bag_used()==12 and audit.bag_room("carrots")==0,"Full bag rejects new item stack")
    audit.delivered_seeds=100
    audit.collect_delivery()
    check(audit.seeds==20 and audit.delivered_seeds==86,"Partial collection leaves excess in delivery")
    audit.plots[0].prepared=true
    audit.plots[0].crop="carrot"
    audit.plots[0].age=audit.CARROT_GROWTH
    audit.apply_tool(0,audit.HARVEST_MODE)
    check(audit.plots[0].age==audit.CARROT_GROWTH and audit.carrots==0,"Full backpack preserves ripe crop")
    audit.gold=1000
    audit.upgrade_bag()
    check(audit.bag_capacity()==24 and audit.gold==900,"Bag upgrade adds slots")
    audit.apply_tool(0,audit.HARVEST_MODE)
    check(audit.carrots==3,"Harvest after gaining space")
    audit.begin_build(9)
    check(audit.construction_kind==9 and audit.gold==810,"Cellar construction quote")
    advance_day(audit)
    advance_day(audit)
    advance_day(audit)
    check(audit.cellar_built and audit.scene_3d.find_child("RootCellar",true,false)!=null,"Cellar built with physical model")
    audit.quantity=3
    audit.cellar_move(0,true)
    check(audit.carrots==0 and audit.cellar_carrots==3,"Cellar separates stock")
    audit.menu_action(20)
    check(audit.shipping_carrots==0 and audit.cellar_carrots==3,"Stored crops cannot be shipped")
    audit.cellar_move(0,false)
    check(audit.carrots==3 and audit.cellar_carrots==0,"Cellar withdrawal restores produce")
    check(audit.validate_state(audit.snapshot_state()),"Cellar and bag save validates")
    check(audit.restore_state(bag_fixture),"Restore fresh farm after storage regression")
    audit.screen=Vector2(420,800)
    audit.ui=1.0
    audit.press(Vector2(35,775),-1)
    check(audit.menu==audit.SOW_MENU and audit.mode==audit.HOE_MODE,"Seed slot opens seed menu without changing selected tool")
    audit.close_menu()
    audit.press(Vector2(175,775),-1)
    check(audit.menu==audit.FIELD_TOOLS_MENU,"Third toolbar slot opens field tool selector")
    audit.menu_action(779)
    check(audit.mode==2 and audit.menu==-1 and audit.names[2]=="Sickle","Sickle selects harvest mode with English tool name")
    audit.press(Vector2(175,775),-1)
    audit.menu_action(775)
    check(audit.mode==audit.AXE_MODE and audit.menu==-1,"Axe selected from third slot")
    var key_three := InputEventKey.new()
    key_three.physical_keycode=KEY_3
    key_three.pressed=true
    audit._input(key_three)
    check(audit.menu==audit.FIELD_TOOLS_MENU and audit.mode==audit.AXE_MODE,"Keyboard 3 uses same tool menu")
    audit.menu_action(776)
    check(audit.mode==audit.PICK_MODE and audit.menu==-1,"Pickaxe selected")
    audit.press(Vector2(175,775),-1)
    audit.menu_action(774)
    check(audit.mode==audit.HOE_MODE and audit.menu==-1,"Hoe selected from third slot")
    audit.press(Vector2(35,775),-1)
    audit.menu_action(97)
    check(audit.mode==0 and audit.selected_crop=="wheat","Seed slot still selects wheat")
    audit.press(Vector2(35,775),-1)
    audit.menu_action(96)
    check(audit.mode==0 and audit.selected_crop=="carrot","Seed slot still selects carrots")
    audit.mode=audit.HOE_MODE
    check(audit.scene_3d.grass_texture.get_width()==64 and audit.scene_3d.wood_texture.get_width()==64 and audit.scene_3d.earth_texture.get_width()==64 and audit.scene_3d.roof_texture.get_width()==64,"Cozy procedural surface textures initialized")
    check(audit.scene_3d.find_child("CarvedDoorArch",true,false)!=null and audit.scene_3d.find_child("LivingRoof",true,false)!=null and audit.scene_3d.find_child("HalflingLantern",true,false)!=null,"Burrow retains round entrance with cozy decor")
    check(audit.scene_3d.farmer.find_child("ChestnutCurls",true,false)!=null and audit.scene_3d.farmer.find_child("BareFoot",true,false)!=null and audit.scene_3d.farmer.find_child("StrawHat",true,false)==null and audit.scene_3d.pigs[0].root.find_child("AniaRibbon",true,false)!=null,"Halfling curls, bare feet and Ania bow")
    check(audit.scene_3d.pond_ripples.size()==2 and is_instance_valid(audit.scene_3d.window_material),"Pond ripples and warm windows")
    check(audit.scene_3d.sphere_mesh.radial_segments==16,"Soft stylized meshes initialized")
    check(audit.scene_3d.pig_pen_root.name=="TemporaryAniaPen" and audit.scene_3d.pig_pen_root.has_node("AniaLeanTo"),"New farm has improvised lean-to")
    check(audit.scene_3d.pig_pen_width==1.75 and audit.scene_3d.pig_pen_depth==2.0,"Temporary enclosure is physically smaller")
    var starter_gate: Vector2=audit.scene_3d.move_on_ground(Vector2(-3.8,13.4),Vector2(0,-1.7))
    check(starter_gate.distance_to(Vector2(-3.8,11.7))<.05,"Temporary pen gate accessible")
    var starter_wall: Vector2=audit.scene_3d.move_on_ground(Vector2(-6.2,11.6),Vector2(1.7,0))
    check(starter_wall.x< -5.55,"Temporary pen fence solid")
    var feed_at: Vector2=audit.scene_3d.pig_trough_position(0)
    var water_at: Vector2=audit.scene_3d.pig_trough_position(1)
    check(absf(feed_at.x+3.8)<1.75 and absf(water_at.x+3.8)<1.75,"Both troughs inside small pen")
    audit.player=Vector2(-3.8,12.95)
    var called_at: Vector3=audit.scene_3d.call_destination(3)
    check(Vector2(called_at.x,called_at.z).distance_to(audit.player)<1.3,"Ania can come to the temporary entrance")
    check(not audit.search_pig_truffle(0),"Temporary pen has no truffle site")
    for action in [761,762,763,764,765,766,767,768,769,770,771,772,773,774,775,776,777,778,780,781,782,783,784,785,786,787,241,242,243,244,235,236,239,90,91,92,93]:
        check(audit.icon_textures.has(audit.menu_action_icon(action)),"Action has loaded icon %d" % action)
    check(audit.menu_action_icon(774)!=audit.menu_action_icon(775) and audit.menu_action_icon(775)!=audit.menu_action_icon(776),"Distinct field tool icons")
    check(audit.menu_action_icon(90)!=audit.menu_action_icon(93),"Distinct egg quality icons")
    audit.player=audit.initial_state.player
    check(audit.coop_capacity()==0 and audit.pig_capacity()==1 and audit.scene_3d.beds[6].visible,"Locked buildings unavailable, land visible")
    audit.apply_tool(0,0)
    check(audit.plots[0].age==-1 and audit.seeds==6,"Cannot sow unprepared soil")
    audit.apply_tool(0,audit.HOE_MODE)
    audit.apply_tool(0,0)
    check(audit.plots[0].age==0 and audit.seeds==5,"Hoe then sow")
    audit.plots[0].age=6
    check(not audit.plot_can_use(0,2) and audit.plot_can_use(0,audit.HARVEST_MODE),"Sickle rejects carrots, Harvest accepts mature carrots")
    audit.apply_tool(0,2)
    check(audit.plots[0].age==6,"Sickle cannot pull carrots")
    audit.press(Vector2(175,775),-1)
    audit.menu_action(788)
    check(audit.mode==audit.HARVEST_MODE and audit.menu==-1,"Harvest selected from tool menu")
    check(audit.validate_state(audit.snapshot_state()),"Harvest tool mode saves")
    audit.apply_tool(0,audit.HARVEST_MODE)
    check(audit.plots[0].age==-1 and not audit.plots[0].prepared and not audit.plot_can_use(0,0),"Harvest requires hoe again before sowing")
    audit.scene_3d.sync_bed(0)
    check(audit.scene_3d.soil_materials[0].albedo_color==Color("#b49a72") and audit.scene_3d.beds[0].get_node("UnpreparedSoil").visible,"Unprepared soil distinct from grass")
    audit.apply_tool(0,audit.HOE_MODE)
    audit.scene_3d.sync_bed(0)
    check(not audit.scene_3d.beds[0].get_node("UnpreparedSoil").visible,"Hoe removes rough soil clods")
    audit.selected_crop="wheat"
    audit.apply_tool(0,0)
    audit.plots[0].age=audit.WHEAT_GROWTH
    check(audit.plot_can_use(0,2) and not audit.plot_can_use(0,audit.HARVEST_MODE),"Wheat requires Sickle")
    audit.apply_tool(0,audit.HARVEST_MODE)
    check(audit.plots[0].age==audit.WHEAT_GROWTH,"Harvest cannot cut wheat")
    audit.apply_tool(0,2)
    check(audit.plots[0].age==-1,"Sickle cuts wheat")
    audit.selected_crop="carrot"
    audit.gold=2000
    check(audit.scene_3d.beds[11].visible and audit.scene_3d.beds[23].visible,"All plots visible without land purchase")
    check(audit.plots[6].debris==1 and audit.plots[12].hardness==2 and audit.plots[18].hardness==3,"Twelve starter plots and higher tier obstacles")
    audit.apply_tool(6,audit.HOE_MODE)
    check(audit.fiber==1 and audit.plots[6].debris==0 and not audit.plots[6].prepared,"Weed clearing yields fiber before hoeing")
    audit.apply_tool(6,audit.HOE_MODE)
    check(audit.plots[6].prepared,"Second hoe prepares soil")
    audit.apply_tool(12,audit.AXE_MODE)
    check(audit.plots[12].debris==2,"Tier one axe cannot clear stump")
    audit.open_menu(audit.TOOLS_MENU)
    audit.menu_action(audit.TOOL_UPGRADE_BASE+3)
    check(audit.axe_level==2 and audit.pick_level==1 and audit.hoe_level==1 and audit.gold==1850,"Individual upgrade only costs its own price")
    audit.close_menu()
    audit.apply_tool(12,audit.AXE_MODE)
    check(audit.wood==4 and audit.plots[12].debris==0,"Tier two axe yields wood")
    audit.apply_tool(18,audit.AXE_MODE)
    check(audit.plots[18].debris==2,"Tier three obstacle remains")
    audit.upgrade_tool(4)
    audit.apply_tool(13,audit.PICK_MODE)
    check(audit.stone==4 and audit.plots[13].debris==0,"Pickaxe yields stone")
    audit.upgrade_tool(3)
    audit.apply_tool(18,audit.AXE_MODE)
    check(audit.wood==10 and audit.plots[18].debris==0,"Tier three axe clears large stump")
    var tool_fixture: Dictionary=audit.snapshot_state()
    audit.upgrade_tool(0)
    audit.plots[0].prepared=false
    audit.plots[1].prepared=false
    audit.plots[0].debris=0
    audit.plots[1].debris=0
    audit.apply_work_batch(0,audit.HOE_MODE)
    check(audit.plots[0].prepared and audit.plots[1].prepared,"Tier two hoe works two nearby beds")
    audit.plots[0].vacant_days=2
    audit.day=20
    audit.regrow_weeds()
    check(audit.plots[0].debris==1 and not audit.plots[0].prepared,"Vacant plot regrows weeds")
    check(audit.restore_state(tool_fixture),"Restore resource and tool fixture")
    var prior: Dictionary=tool_fixture.duplicate(true)
    for key in audit.TOOL_KEYS: prior.erase(key)
    for key in ["wood","stone","fiber"]: prior.erase(key)
    prior.tool_level=2
    prior.land_level=0
    var upgraded: Dictionary=audit.migrate_field_access(audit.add_progression_defaults(prior))
    check(audit.validate_state(upgraded) and upgraded.axe_level==2 and upgraded.watering_level==2 and upgraded.plots[18].hardness==3,"Migrate old shared upgrades and land access")
    audit.gold=2000
    audit.begin_build(1)
    check(not audit.coop_built and audit.construction_days==2,"Construction not instant")
    var construction_save: Dictionary=audit.snapshot_state()
    check(audit.validate_state(construction_save) and audit.restore_state(construction_save),"Construction survives save and load")
    advance_day(audit)
    check(not audit.coop_built and audit.construction_days==2,"Coop work starts next day")
    check(audit.scene_3d.construction_sites.has(1),"Active crew visible")
    advance_day(audit)
    check(not audit.coop_built and audit.construction_days==1,"Coop still under construction")
    advance_day(audit)
    check(audit.coop_built and audit.coop_capacity()==8 and audit.flock_size()==0,"Empty coop completed after two days")
    audit.begin_build(4)
    advance_day(audit)
    advance_day(audit)
    advance_day(audit)
    check(audit.house_level==2 and audit.scene_3d.find_child("BurrowWing1",true,false)!=null,"Burrow expands sideways after two days")
    audit.quantity=2
    audit.pantry_move(0,true)
    check(audit.pantry_carrots==2,"Pantry accepts produce")
    audit.pantry_move(0,false)
    check(audit.pantry_carrots==0,"Pantry withdrawal")
    audit.begin_build(3)
    advance_day(audit)
    check(not audit.mill_built,"One-day quern has a full working day")
    audit.open_menu(0)
    audit.menu_action(audit.MILL_SERVICE)
    check(audit.menu==0,"Unfinished service stays locked")
    audit.close_menu(false)
    advance_day(audit)
    audit.wheat=3
    var feed_before: int=audit.feed
    audit.mill_feed(3)
    check(audit.mill_pending==3 and audit.feed==feed_before,"Grinding is delayed")
    audit.finish_mill()
    check(audit.feed==feed_before and audit.mill_ready==6 and audit.mill_pending==0,"Grinding stores output at quern")
    audit.collect_mill_feed()
    check(audit.feed==feed_before+6 and audit.mill_ready==0,"Manual collection delivers once")
    audit.begin_build(2)
    advance_day(audit)
    advance_day(audit)
    advance_day(audit)
    check(audit.pen_built and audit.pig_capacity()==4 and audit.scene_3d.pig_pen_width==3.2 and audit.scene_3d.pig_pen_root.name=="PermanentPigPen","Permanent enclosure replaces temporary pen")
    check(audit.pig_data.size()==1 and audit.pig_data[0].name=="Ania","Construction preserves Ania")
    check(audit.validate_state(audit.snapshot_state()),"Progression state validates after upgrades")
    check(audit.restore_state(audit.initial_state.duplicate(true)),"Restore established farm fixture for legacy regression")
    audit.gold=0
    audit.seeds=0
    audit.wheat_seeds=0
    check(audit.recovery_available(),"Emergency seeds when all income options exhausted")
    audit.request_recovery()
    check(audit.seeds==3 and not audit.recovery_available(),"Recovery is limited and cannot be repeatedly claimed")
    audit.request_recovery()
    check(audit.seeds==3,"No duplicate recovery seeds")
    advance_day(audit)
    audit.scene_3d.update_trade_displays()
    check(not audit.scene_3d.merchant_cart.visible,"No merchant when no trade")
    var stopped: Vector2=audit.scene_3d.move_on_ground(Vector2(5.65,10.2),Vector2(1.0,0))
    check(stopped.x<6.0,"Chicken side fence blocks the farmer")
    var gate_walk: Vector2=audit.scene_3d.move_on_ground(Vector2(8.1,12.0),Vector2(0,-1.0))
    check(gate_walk.distance_to(Vector2(8.1,11.0))<.05,"Chicken gate stays open")
    audit.open_menu(3)
    audit.menu_action(242)
    check(audit.husbandry_tab==1,"Livestock Animals tab")
    audit.menu_action(243)
    check(audit.husbandry_tab==2,"Livestock Products tab")
    audit.graphics_quality=0
    audit.apply_settings()
    check(not audit.scene_3d.daylight.shadow_enabled,"Low graphics setting disables shadows")
    audit.graphics_quality=1
    audit.apply_settings()
    check(audit.scene_3d.daylight.shadow_enabled,"Standard graphics restores shadows")
    audit.queue_free()
    await process_frame
    var ledger_farm = load("res://Farm.tscn").instantiate()
    root.add_child(ledger_farm)
    ledger_farm.gold=10000
    for level in range(1,5):
        var coop_book: Node3D=ledger_farm.scene_3d.coop_root.get_node("CoopLedger")
        var pig_book: Node3D=ledger_farm.scene_3d.pig_pen_root.get_node("PigLedger")
        check(coop_book.has_node("AnimalEmblem") and coop_book.find_child("OpenBook",true,false)!=null,"Chicken ledger with open book and emblem")
        check(pig_book.has_node("AnimalEmblem") and pig_book.find_child("OpenBook",true,false)!=null,"Pig ledger with open book and emblem")
        check(Vector2(coop_book.global_position.x,coop_book.global_position.z).distance_to(ledger_farm.coop_ledger_position())<.01,"Coop ledger matches interaction point")
        check(Vector2(pig_book.global_position.x,pig_book.global_position.z).distance_to(ledger_farm.pig_pen_position())<.01,"Pig ledger matches interaction point")
        ledger_farm.player=ledger_farm.coop_ledger_position()+Vector2(0,.58)
        ledger_farm.use_nearby()
        check(ledger_farm.menu==3,"Coop ledger opens management")
        ledger_farm.close_menu()
        ledger_farm.player=ledger_farm.pig_pen_position()+Vector2(0,.58)
        ledger_farm.use_nearby()
        check(ledger_farm.menu==ledger_farm.PIG_PEN_MENU,"Pig ledger opens management")
        ledger_farm.close_menu()
        var gate_z: float=11.45+1.55*float(level-1)
        var walk: Vector2=ledger_farm.scene_3d.move_on_ground(Vector2(8.1,gate_z+.9),Vector2(0,-1.7))
        check(walk.distance_to(Vector2(8.1,gate_z-.8))<.05,"Ledger does not block coop entrance")
        var pig_gate_z: float=13.3+3.2*float(level-1)
        var pig_walk: Vector2=ledger_farm.scene_3d.move_on_ground(Vector2(-3.8,pig_gate_z+.9),Vector2(0,-1.7))
        check(pig_walk.distance_to(Vector2(-3.8,pig_gate_z-.8))<.05,"Ledger does not block pig entrance")
        for at in [ledger_farm.coop_ledger_position(),ledger_farm.pig_pen_position()]:
            var approach: Vector2=at+Vector2(0,.58)
            var reached: Vector2=ledger_farm.scene_3d.move_on_ground(at+Vector2(0,1.58),Vector2(0,-1.0))
            check(reached.distance_to(approach)<.05,"Ledger reachable from outside enclosure")
        if level<4:
            ledger_farm.upgrade_coop()
            finish_fixture_builds(ledger_farm)
            ledger_farm.upgrade_pig_pen()
            finish_fixture_builds(ledger_farm)
    ledger_farm.queue_free()
    await process_frame
    var pet_farm = load("res://Farm.tscn").instantiate()
    root.add_child(pet_farm)
    # Headless DisplayServer has no real phone viewport. Test touch geometry explicitly.
    pet_farm.screen=Vector2(420,800)
    pet_farm.ui=1.0
    var pet_slot := Vector2(pet_farm.screen.x*4.5/6.0,pet_farm.screen.y-20)
    pet_farm.press(pet_slot,5)
    check(pet_farm.mode==pet_farm.PET_MODE and pet_farm.menu==-1,"Pet toolbar selection does not open a menu")
    pet_farm.player=Vector2(8,10)
    for kind in range(4):
        for index in range(pet_farm.animal_records(kind).size()):
            var node: Node3D=pet_farm.scene_3d.animal_node(kind,index)
            node.position=Vector3(10,0,10)
    pet_farm.scene_3d.animal_node(0,0).position=Vector3(8.2,0,10)
    pet_farm.scene_3d.animal_node(0,1).position=Vector3(8.5,0,10)
    pet_farm.press(pet_farm.use_center(),6)
    check(pet_farm.hen_data[0].petted and pet_farm.hen_data[0].trust==1 and pet_farm.menu==-1 and pet_farm.mode==pet_farm.PET_MODE,"Pet closest hen directly without a menu")
    pet_farm.press(pet_farm.use_center(),7)
    check(pet_farm.hen_data[1].petted and pet_farm.hen_data[1].trust==1,"Skip already petted animals")
    pet_farm.press(pet_farm.use_center(),8)
    check(pet_farm.hen_data[0].trust==1 and pet_farm.hen_data[1].trust==1,"No duplicate affection or trust in one day")
    pet_farm.scene_3d.animal_node(1,0).position=Vector3(8.25,0,10)
    pet_farm.scene_3d.animal_node(2,0).position=Vector3(8.45,0,10)
    pet_farm.interact_or_pet()
    pet_farm.interact_or_pet()
    check(pet_farm.chick_data[0].petted and pet_farm.rooster_data[0].petted,"Pet chicks and roosters directly")
    pet_farm.player=Vector2(25,25)
    pet_farm.interact_or_pet()
    check(not pet_farm.pig_data[0].petted,"No remote petting")
    pet_farm.player=Vector2(-3.8,11)
    pet_farm.scene_3d.animal_node(3,0).position=Vector3(-3.5,0,11)
    pet_farm.interact_or_pet()
    check(pet_farm.pig_data[0].petted and pet_farm.pig_data[0].trust==1,"Pet Ania directly")
    check(pet_farm.validate_state(pet_farm.snapshot_state()),"Pet tool is valid in a saved game")
    pet_farm.press(Vector2(pet_farm.screen.x*5.5/6.0,pet_farm.screen.y-20),9)
    check(pet_farm.menu==6,"Backpack remains last toolbar slot")
    pet_farm.close_menu()
    check(pet_farm.petting_entries(3,true).size()==4 and pet_farm.petting_entries(3,false).size()==3,"Daily poultry list partitions all birds")
    check(pet_farm.daily_check_entries(3,true).is_empty(),"Petting alone is not full care")
    check(pet_farm.petting_entries(pet_farm.PIG_PEN_MENU,true).size()==1 and pet_farm.petting_entries(pet_farm.PIG_PEN_MENU,false).size()==1,"Daily pig list partitions both pigs")
    pet_farm.open_menu(3)
    pet_farm.menu_action(244)
    check(pet_farm.husbandry_tab==pet_farm.PET_LIST_TAB,"Daily petting tab")
    root.size=Vector2i(420,800)
    await process_frame
    await process_frame
    var menu_call_found := false
    for item in pet_farm.menu_buttons:
        if int(item.action)==pet_farm.PET_CALL_NEXT: menu_call_found=true
    check(menu_call_found,"Call next visible on first petting page")
    pet_farm.menu_action(pet_farm.PET_CALL_BASE+2)
    check(pet_farm.called_id==pet_farm.hen_data[2].id and pet_farm.menu==-1 and pet_farm.mode==pet_farm.PET_MODE,"Call selected unpetted hen")
    check(pet_farm.hud_pets_left(3)==3,"Cached pet count before call")
    pet_farm.hud_care_left()
    pet_farm.call_next_animal(3)
    check(pet_farm.hud_care_count>=0,"HUD call does not trigger a save")
    check(pet_farm.called_id==pet_farm.hen_data[2].id,"Call next keeps outstanding animal")
    pet_farm.player=Vector2(8,10)
    pet_farm.scene_3d.animal_node(0,2).position=Vector3(8.7,0,10)
    pet_farm.interact_or_pet()
    check(pet_farm.hen_data[2].petted and pet_farm.called_id==-1 and pet_farm.petting_entries(3,true).size()==5,"Called animal gets petted and moves to completed list")
    check(pet_farm.hud_care_count==-1 and pet_farm.hud_pets_left(3)==2,"Pet updates both HUD counters immediately")
    pet_farm.press(pet_farm.call_next_rect().get_center(),10)
    check(pet_farm.called_id==pet_farm.hen_data[3].id,"Call next HUD button selects remaining hen")
    pet_farm.open_menu(pet_farm.PIG_PEN_MENU)
    pet_farm.menu_action(244)
    pet_farm.menu_action(pet_farm.PET_CALL_BASE+3*64+1)
    check(pet_farm.called_id==pet_farm.pig_data[1].id and pet_farm.pet_call_parent==pet_farm.PIG_PEN_MENU,"Call unpetted pig from list")
    advance_day(pet_farm)
    check(pet_farm.petting_entries(3,true).is_empty() and pet_farm.petting_entries(pet_farm.PIG_PEN_MENU,true).is_empty(),"Petting lists reset at dawn")
    pet_farm.queue_free()
    await process_frame
    var animal_farm = load("res://Farm.tscn").instantiate()
    root.add_child(animal_farm)
    animal_farm.gold=1000
    animal_farm.order_pig(false,true)
    animal_farm.order_pig(true,true)
    animal_farm.order_bird(1,true)
    check(animal_farm.pending_order_value()==249,"Sex-specific orders and adult prices")
    advance_day(animal_farm)
    check(animal_farm.pig_data[-2].growth==animal_farm.PIG_GROWTH and not animal_farm.pig_data[-2].male and animal_farm.pig_data[-1].male and animal_farm.pig_data[-1].trust==0 and animal_farm.chick_male[-1],"Adult sexes, zero trust and male chick delivery")
    animal_farm.upgrade_coop()
    finish_fixture_builds(animal_farm)
    animal_farm.fed=animal_farm.hens
    animal_farm.drunk_hens=animal_farm.hens
    animal_farm.fed_roosters=animal_farm.rooster_count
    animal_farm.drunk_roosters=animal_farm.rooster_count
    check(not animal_farm.lay_hen_egg(0),"No daytime laying")
    advance_day(animal_farm)
    animal_farm.start_incubation()
    check(animal_farm.hen_brooding_slot(0)==0 and not animal_farm.hen_can_lay(0),"Mother owns incubation")
    animal_farm.collect_eggs()
    check(animal_farm.incubating.size()==1,"Collect eggs cannot remove incubation")
    animal_farm.fed=0
    advance_day(animal_farm)
    check(animal_farm.incubating[0]==3,"Unfed incubation pauses")
    for i in range(3):
        animal_farm.fed=animal_farm.hens
        advance_day(animal_farm)
    check(animal_farm.incubating.is_empty() and animal_farm.hen_brooding_slot(0)<0,"Three fed days hatch and release hen")
    check(animal_farm.validate_state(animal_farm.snapshot_state()),"Animal schema validates")
    animal_farm.queue_free()
    await process_frame
    var health_farm = load("res://Farm.tscn").instantiate()
    root.add_child(health_farm)
    health_farm.gold=300
    health_farm.open_menu(2)
    health_farm.menu_action(808)
    health_farm.menu_action(808)
    check(health_farm.daily_care_unlocked and health_farm.gold==200,"Daily Care purchased once")
    health_farm.close_menu()
    health_farm.press(health_farm.daily_care_rect().get_center(),0)
    check(health_farm.menu==health_farm.DAILY_CARE_MENU,"Daily Care opens from HUD")
    health_farm.menu_action(811)
    health_farm.close_menu()
    var hen: Dictionary=health_farm.hen_data[0]
    var pig: Dictionary=health_farm.pig_data[0]
    health_farm.advance_health(hen,false,0.0)
    health_farm.advance_health(pig,false,0.0)
    health_farm.fed=health_farm.hens
    health_farm.drunk_hens=health_farm.hens
    check(health_farm.animal_is_sick(hen) and not health_farm.hen_can_lay(0),"Sick hen cannot lay")
    check(not health_farm.sow_ready(0) and not health_farm.search_pig_truffle(0),"Sick pig blocked")
    health_farm.advance_health(hen,false,1.0)
    check(health_farm.animal_is_sick(hen),"No spontaneous cure")
    health_farm.open_menu(health_farm.ORDER_SUPPLIES_MENU)
    health_farm.menu_action(809)
    health_farm.menu_action(810)
    check(health_farm.pending_order_value()==45 and health_farm.gold==155,"Separate medicine orders")
    health_farm.cancel_order(12,1)
    check(health_farm.gold==170 and health_farm.ordered_poultry_medicine==0,"Medicine refund")
    health_farm.menu_action(810)
    advance_day(health_farm)
    health_farm.collect_delivery()
    check(health_farm.pig_medicine==1 and health_farm.poultry_medicine==1,"Medicine delivered to bag")
    check(health_farm.treat_animal(0,0) and health_farm.poultry_medicine==0 and health_farm.pig_medicine==1,"Correct species medicine")
    check(not health_farm.treat_animal(0,0),"No duplicate treatment")
    health_farm.advance_health(hen,false,1.0)
    check(health_farm.animal_is_sick(hen) and hen.treatment_days==1,"One day healing")
    health_farm.advance_health(hen,false,1.0)
    check(not health_farm.animal_is_sick(hen),"Recovered after two days")
    health_farm.advance_health(hen,true,0.0)
    check(not health_farm.animal_is_sick(hen),"Immune animals cannot get sick")
    check(health_farm.validate_state(health_farm.snapshot_state()),"Health save validates")
    health_farm.queue_free()
    await process_frame
    var mill_farm = load("res://Farm.tscn").instantiate()
    root.add_child(mill_farm)
    mill_farm.wheat=5
    var initial_feed: int=mill_farm.feed
    mill_farm.queue_mill(0,2)
    mill_farm.queue_mill(1,3)
    check(mill_farm.wheat==0 and mill_farm.mill_pending==2 and mill_farm.mill_queue.size()==1,"Queue reserves wheat once")
    var mill_state: Dictionary=mill_farm.snapshot_state()
    check(mill_farm.validate_state(mill_state) and mill_farm.restore_state(mill_state),"Queued mill survives save")
    mill_farm.finish_mill()
    check(mill_farm.mill_ready==4 and mill_farm.feed==initial_feed and mill_farm.mill_kind==1 and mill_farm.mill_pending==3,"Feed stored and next recipe starts")
    mill_farm.finish_mill()
    check(mill_farm.mill_flour_ready==3 and mill_farm.flour==0,"Flour waits at quern")
    mill_farm.collect_mill_flour()
    check(mill_farm.flour==3 and mill_farm.mill_flour_ready==0,"Collect flour manually")
    mill_farm.open_menu(mill_farm.SHIP_ADD_MENU)
    mill_farm.quantity_all=true
    mill_farm.menu_action(817)
    check(mill_farm.shipping_flour==3 and mill_farm.flour==0 and mill_farm.shipment_value()==9,"Sell all flour")
    mill_farm.gold=100
    mill_farm.open_menu(mill_farm.ORDER_PRODUCE_MENU)
    mill_farm.quantity=2
    mill_farm.menu_action(813)
    mill_farm.menu_action(814)
    check(mill_farm.pending_order_value()==20 and mill_farm.gold==80,"Produce price and order total")
    advance_day(mill_farm)
    check(mill_farm.delivered_carrots==2 and mill_farm.delivered_wheat==2 and mill_farm.cash_due==9,"Produce and flour settlement")
    mill_farm.toggle_animal_sale(0,0)
    check(mill_farm.animal_sale_value()==24,"Hen reserved for shipment")
    mill_farm.open_menu(mill_farm.SHIP_SUMMARY_MENU)
    mill_farm.menu_action(mill_farm.CANCEL_ANIMAL_SALE_BASE)
    mill_farm.menu_action(mill_farm.CANCEL_ANIMAL_SALE_BASE)
    check(mill_farm.animal_sale_value()==0 and mill_farm.hens==4,"Cancel sale from summary without double toggle")
    mill_farm.queue_free()
    await process_frame
    var build_farm = load("res://Farm.tscn").instantiate()
    root.add_child(build_farm)
    build_farm.start_new_session()
    build_farm.gold=1000
    build_farm.begin_build(1)
    build_farm.begin_build(3)
    build_farm.begin_build(2)
    build_farm.begin_build(1)
    check(build_farm.construction_jobs.size()==2 and build_farm.gold==895 and not build_farm.coop_built and not build_farm.mill_built,"Two paid projects, reject third and duplicate")
    check(build_farm.scene_3d.construction_sites.is_empty(),"No workers on order day")
    var ordered_state: Dictionary=build_farm.snapshot_state()
    check(build_farm.validate_state(ordered_state) and build_farm.restore_state(ordered_state),"Two scheduled builds survive save")
    advance_day(build_farm)
    build_farm.scene_3d.update_scene(.05)
    check(build_farm.construction_jobs.size()==2 and build_farm.scene_3d.construction_sites.size()==2 and not build_farm.mill_built,"Both crews work the next day")
    for site in build_farm.scene_3d.construction_sites.values():
        check(site.crew.size()==2 and site.root.visible,"Two dwarf builders per project")
    var working_state: Dictionary=build_farm.snapshot_state()
    check(build_farm.restore_state(working_state) and build_farm.scene_3d.construction_sites.size()==2,"Active crews restored")
    build_farm.day_elapsed=0.0
    build_farm.scene_3d.update_construction_crews()
    var crew_site: Dictionary=build_farm.scene_3d.construction_sites[1]
    var worker: Node3D=crew_site.crew[0].root
    check(worker.global_position.x>28.0,"Workers arrive from road")
    build_farm.day_elapsed=11.0
    build_farm.scene_3d.update_construction_crews()
    check(worker.global_position.distance_to(Vector3(build_farm.player.x,0,build_farm.player.y))<3.0 and crew_site.crew[0].left.rotation.x<-1.5,"First day workers greet player")
    build_farm.day_elapsed=30.0
    build_farm.scene_3d.update_construction_crews()
    check(worker.global_position.distance_to(crew_site.root.position)<3.0,"Workers reach construction")
    build_farm.day_elapsed=build_farm.NIGHT_AT
    build_farm.scene_3d.update_construction_crews()
    check(not worker.visible,"Workers leave after evening")
    build_farm.day_elapsed=0.0
    advance_day(build_farm)
    check(build_farm.mill_built and not build_farm.coop_built and build_farm.construction_jobs.size()==1,"Quern ready day three, coop still active")
    advance_day(build_farm)
    check(build_farm.coop_built and build_farm.construction_jobs.is_empty() and build_farm.scene_3d.construction_sites.is_empty(),"Coop ready day four")
    build_farm.begin_build(5)
    build_farm.begin_build(7)
    check(build_farm.construction_jobs.size()==1 and build_farm.coop_capacity()==8,"Coop works during upgrade and same-site conflict blocked")
    var legacy_build: Dictionary=build_farm.snapshot_state()
    legacy_build.erase("construction_jobs")
    var migrated_build: Dictionary=build_farm.add_progression_defaults(legacy_build)
    check(build_farm.validate_state(migrated_build) and migrated_build.construction_jobs.size()==1,"Legacy paid construction migrated")
    build_farm.queue_free()
    await process_frame
    var rules = load("res://LivestockRules.gd")
    var young := {"growth":0,"male":false,"pregnancy":0,"fed":true,"trust":10,"sick":true}
    var adult := {"growth":8,"male":false,"pregnancy":0,"fed":true,"trust":0,"sick":false}
    check(rules.ration("pig",young)==1 and rules.ration("cow",young)==1 and rules.ration("sheep",young)==1,"Young mammal rations")
    check(rules.growth_after_day("cow",young,true)==1 and rules.growth_after_day("cow",young,false)==0,"Sick calves grow with care")
    check(rules.ration("cow",adult)==2 and rules.ration("sheep",adult)==1,"Adult rations")
    check(rules.sale_price("cow",adult)==350 and rules.sale_price("sheep",adult)==220,"Fixed female prices")
    adult.male=true
    adult.trust=10
    check(rules.sale_price("cow",adult)==300 and rules.sale_price("sheep",adult)==180,"Fixed male prices")
    adult.male=false
    adult.pregnancy=10
    adult.litter=1
    check(rules.ration("cow",adult)==4 and rules.ration("sheep",adult)==2 and rules.reserved_places([adult],1)==3,"Pregnancy ration and capacity")
    check(rules.production_allowed("cow",adult,true) and not rules.production_allowed("cow",adult,false),"Water and health gate production")
    check(rules.yield_for_trust(0)==1 and rules.yield_for_trust(4)==1 and rules.yield_for_trust(5)==2 and rules.yield_for_trust(9)==2 and rules.yield_for_trust(10)==3,"Production trust tiers")
    var ration_farm = load("res://Farm.tscn").instantiate()
    root.add_child(ration_farm)
    ration_farm.start_new_session()
    ration_farm.feed=1
    ration_farm.refill_pigs()
    check(ration_farm.pig_feed_reserve==1 and ration_farm.finish_pig_feed(0) and ration_farm.pig_data[0].fed,"Single portion feeds one piglet")
    ration_farm.queue_free()
    await process_frame
    var cow_farm = load("res://Farm.tscn").instantiate()
    root.add_child(cow_farm)
    cow_farm.start_new_session()
    cow_farm.gold=6000
    check(cow_farm.cow_capacity()==0 and not cow_farm.can_order_cow(2),"Cattle require cowshed")
    cow_farm.begin_build(10)
    check(cow_farm.gold==4500,"Cowshed price")
    for i in range(4): advance_day(cow_farm)
    check(cow_farm.cow_capacity()==4,"Cowshed three full work days")
    cow_farm.order_cow(2)
    cow_farm.order_cow(3)
    advance_day(cow_farm)
    check(cow_farm.cow_data.size()==2 and cow_farm.cow_data[0].trust==0,"Cattle arrive with zero trust")
    cow_farm.feed=10
    cow_farm.cow_refill()
    cow_farm.cow_watered=true
    check(cow_farm.feed==6 and cow_farm.cow_breed_ready(0),"Cared cow and bull")
    cow_farm.cow_watered=false
    check(not cow_farm.cow_breed_ready(0),"Thirst blocks cow breeding")
    cow_farm.cow_watered=true
    cow_farm.cow_data[1].fed=false
    check(not cow_farm.cow_breed_ready(0),"Hungry bull blocks breeding")
    cow_farm.cow_data[1].fed=true
    advance_day(cow_farm)
    check(cow_farm.cow_data[0].milk_ready==1 and cow_farm.cow_manure_ready==4,"Milk and common fertilizer")
    cow_farm.collect_cow_milk(0)
    check(cow_farm.milk==0,"Pail required")
    cow_farm.open_menu(cow_farm.TOOLS_MENU)
    cow_farm.menu_action(1333)
    cow_farm.collect_cow_milk(0)
    check(cow_farm.milk_pail and cow_farm.milk==1 and cow_farm.cow_data[0].milk_ready==0,"Reusable pail")
    cow_farm.cow_data[0].trust=10
    cow_farm.feed=20
    cow_farm.cow_refill()
    cow_farm.cow_watered=true
    cow_farm.breed_cow(0)
    check(cow_farm.cow_reserved_places()==3 and cow_farm.cow_data[0].pregnancy==10,"Reserve calf")
    cow_farm.cow_refill()
    advance_day(cow_farm)
    check(cow_farm.cow_data[0].pregnancy==9 and cow_farm.cow_data[0].milk_ready==3,"Fed pregnant cow produces milk")
    advance_day(cow_farm)
    check(cow_farm.cow_data[0].pregnancy==9 and cow_farm.cow_data[0].milk_ready==0,"Hunger pauses pregnancy and clears stale milk")
    var cow_save: Dictionary=cow_farm.snapshot_state()
    check(cow_farm.validate_state(cow_save) and cow_farm.restore_state(cow_save),"Cattle save roundtrip")
    cow_farm.scene_3d.update_scene(.05)
    check(is_instance_valid(cow_farm.scene_3d.animal_node(4,0)),"Cattle model available")
    check(cow_farm.petting_entries(cow_farm.COW_LEDGER,false).size()==2,"Cow-only petting list")
    cow_farm.gold=500
    cow_farm.order_cow(0)
    cow_farm.order_cow(1)
    check(cow_farm.cow_pending()==1 and cow_farm.cow_reserved_places()==4,"Reserved calf blocks extra order")
    cow_farm.cancel_order(15,1)
    check(cow_farm.gold==500 and cow_farm.cow_reserved_places()==3,"Cancel cattle order refunds")
    cow_farm.cow_data[0].pregnancy=1
    cow_farm.feed=10
    cow_farm.cow_refill()
    cow_farm.cow_watered=true
    advance_day(cow_farm)
    check(cow_farm.cow_data.size()==3 and cow_farm.cow_data[0].recovery==5 and cow_farm.cow_reserved_places()==3,"Calf born and recovery starts")
    cow_farm.advance_health(cow_farm.cow_data[2],false,0.0)
    cow_farm.feed=10
    cow_farm.cow_refill()
    cow_farm.cow_watered=true
    advance_day(cow_farm)
    check(cow_farm.cow_data[2].growth==1 and cow_farm.animal_is_sick(cow_farm.cow_data[2]),"Sick calf grows with food and water")
    cow_farm.cow_medicine=1
    check(cow_farm.treat_animal(4,2) and cow_farm.cow_medicine==0,"Cattle medicine consumed")
    cow_farm.advance_health(cow_farm.cow_data[2],false,1.0)
    check(cow_farm.animal_is_sick(cow_farm.cow_data[2]),"First healing day")
    cow_farm.advance_health(cow_farm.cow_data[2],false,1.0)
    check(not cow_farm.animal_is_sick(cow_farm.cow_data[2]),"Second healing day")
    cow_farm.milk=3
    cow_farm.open_menu(cow_farm.SHIP_ADD_MENU)
    cow_farm.quantity_all=true
    cow_farm.menu_action(1335)
    check(cow_farm.milk==0 and cow_farm.shipping_milk==3 and cow_farm.shipment_value()==60,"Milk shipping")
    cow_farm.toggle_animal_sale(4,1)
    check(cow_farm.animal_sale_value()==300,"Fixed bull sale price")
    advance_day(cow_farm)
    check(cow_farm.cash_due==360 and cow_farm.cow_data.size()==2 and cow_farm.shipping_milk==0,"Merchant settles milk and bull once")
    cow_farm.queue_free()
    await process_frame
    var sheep_farm = load("res://Farm.tscn").instantiate()
    root.add_child(sheep_farm)
    sheep_farm.start_new_session()
    sheep_farm.gold=6000
    check(not sheep_farm.can_order_sheep(2),"Sheep require barn")
    sheep_farm.begin_build(12)
    check(sheep_farm.gold==5000,"Barn price")
    for i in range(4): advance_day(sheep_farm)
    check(sheep_farm.sheep_capacity()==6,"Barn full working days")
    sheep_farm.order_sheep(2)
    sheep_farm.order_sheep(3)
    advance_day(sheep_farm)
    check(sheep_farm.sheep_data.size()==2 and sheep_farm.sheep_data[0].wool_days==3 and sheep_farm.sheep_data[1].wool_days==3,"Adult sheep and ram arrive with fleece")
    sheep_farm.shear_sheep(0)
    check(sheep_farm.wool==0,"Shears required")
    sheep_farm.open_menu(sheep_farm.TOOLS_MENU)
    sheep_farm.menu_action(1433)
    sheep_farm.shear_sheep(0)
    sheep_farm.shear_sheep(0)
    check(sheep_farm.wool==1 and sheep_farm.sheep_data[0].wool_days==0,"Shear once")
    for i in range(3):
        sheep_farm.feed=10
        sheep_farm.sheep_refill()
        sheep_farm.sheep_watered=true
        advance_day(sheep_farm)
        check(sheep_farm.sheep_data[0].wool_days==i+1,"Fleece grows with daily care")
    sheep_farm.sheep_data[0].trust=10
    sheep_farm.advance_health(sheep_farm.sheep_data[0],false,0.0)
    sheep_farm.shear_sheep(0)
    check(sheep_farm.wool==1 and sheep_farm.sheep_data[0].wool_days==3,"Sick sheep cannot be shorn")
    sheep_farm.sheep_medicine=1
    check(sheep_farm.treat_animal(5,0),"Species treatment")
    for i in range(2): advance_day(sheep_farm)
    sheep_farm.sheep_data[0].trust=10
    sheep_farm.shear_sheep(0)
    check(sheep_farm.wool==4,"Full trust yields three wool")
    sheep_farm.feed=10
    sheep_farm.sheep_refill()
    sheep_farm.sheep_watered=true
    sheep_farm.sheep_watered=false
    check(not sheep_farm.sheep_breed_ready(0),"Thirst blocks sheep breeding")
    sheep_farm.sheep_watered=true
    sheep_farm.breed_sheep(0)
    check(sheep_farm.sheep_data[0].pregnancy==8 and sheep_farm.sheep_data[0].litter in [1,2],"Pregnancy and litter reserved")
    sheep_farm.sheep_data[0].litter=2
    sheep_farm.sheep_data[0].birth_count=2
    sheep_farm.sheep_data[0].pregnancy=1
    sheep_farm.sheep_refill()
    var sheep_save: Dictionary=sheep_farm.snapshot_state()
    check(sheep_farm.validate_state(sheep_save) and sheep_farm.restore_state(sheep_save),"Sheep save roundtrip")
    advance_day(sheep_farm)
    check(sheep_farm.sheep_data.size()==4 and sheep_farm.sheep_data[0].recovery==3,"Twins and recovery")
    sheep_farm.scene_3d.update_scene(.05)
    check(is_instance_valid(sheep_farm.scene_3d.animal_node(5,0)),"Sheep scene model")
    sheep_farm.open_menu(sheep_farm.SHIP_ADD_MENU)
    sheep_farm.quantity_all=true
    sheep_farm.menu_action(1435)
    sheep_farm.toggle_animal_sale(5,1)
    check(sheep_farm.shipment_value()==120 and sheep_farm.animal_sale_value()==180,"Wool and ram sale")
    advance_day(sheep_farm)
    check(sheep_farm.cash_due==300 and sheep_farm.sheep_data.size()==3,"Merchant settles sheep and wool")
    sheep_farm.queue_free()
    await process_frame
    var mixed = load("res://Farm.tscn").instantiate()
    root.add_child(mixed)
    mixed.start_new_session()
    mixed.gold=10000
    mixed.carrots=1
    mixed.feed=0
    check(mixed.pig_carrot_amount()==1,"Single hungry piglet can eat carrot")
    mixed.feed_pig_carrots()
    check(mixed.finish_pig_feed(0) and mixed.pig_feed_reserve==1 and mixed.carrots==0,"Carrot produces two portions, one consumed")
    mixed.pig_watered=true
    advance_day(mixed)
    check(mixed.feed==1 and mixed.pig_feed_reserve==0,"Unused carrot portion returned without loss")
    mixed.cow_level=3
    mixed.sheep_level=3
    mixed.coop_built=true
    mixed.pen_built=true
    mixed.cow_feeder_level=3
    mixed.sheep_feeder_level=3
    for i in range(12): mixed.cow_data.append(mixed.new_cow(i%2==1,true))
    for i in range(18): mixed.sheep_data.append(mixed.new_sheep(i%2==1,true))
    mixed.hen_data.append(mixed.new_bird("Hen",6))
    mixed.hens=1
    mixed.rooster_data.append(mixed.new_bird("Rooster",6))
    mixed.rooster_count=1
    mixed.rebuild_world()
    check(mixed.scene_3d.cow_models.size()==12 and mixed.scene_3d.sheep_models.size()==18,"Maximum new herds render all models")
    # A full stride has staggered footfalls and ground contact during stance.
    var gait_test_herd_world=mixed.scene_3d
    var gait_test_foot_lift:=0
    var gait_test_feet: Array[Vector2]=[]
    for gait_test_j in range(4):
        var gait_test_pose: Vector2=gait_test_herd_world.herd_foot_pose(.10,gait_test_j,.26,.065)
        gait_test_feet.append(gait_test_pose)
        if gait_test_pose.y>.001: gait_test_foot_lift+=1
    check(gait_test_foot_lift>0 and gait_test_foot_lift<4 and gait_test_feet[0]!=gait_test_feet[1] and gait_test_feet[0]!=gait_test_feet[2],"Four-beat herd gait, not synchronized pairs")
    var gait_test_herd_before: Dictionary=mixed.snapshot_state()
    for gait_test_species_index in range(2):
        var gait_test_model: Dictionary=gait_test_herd_world.cow_models.values()[0] if gait_test_species_index==0 else gait_test_herd_world.sheep_models.values()[0]
        var gait_test_animal_root: Node3D=gait_test_model.root
        var gait_test_start: Vector3=gait_test_animal_root.position
        var gait_test_target: Vector3=gait_test_start+Vector3(0,0,.7)
        gait_test_animal_root.rotation.y=0.0
        for gait_test_tick in range(30): gait_test_herd_world.herd_animate(gait_test_model,gait_test_target,.66,.033,true,false,0,gait_test_species_index==0)
        check(gait_test_animal_root.position.distance_to(gait_test_start)>.2 and float(gait_test_model.gait)>0.0,"Herd stride advances with actual travel")
        var gait_test_stopped: Vector3=gait_test_animal_root.position
        for gait_test_tick in range(15): gait_test_herd_world.herd_animate(gait_test_model,gait_test_stopped,.66,.033,false,false,0,gait_test_species_index==0)
        check(gait_test_animal_root.position==gait_test_stopped and is_zero_approx(float(gait_test_model.gait_blend)),"Herd settles to standing gait_test_pose")
    check(mixed.snapshot_state()==gait_test_herd_before,"Herd animation does not change farm state")
    check(mixed.validate_state(mixed.snapshot_state()),"Mixed species save validates")
    mixed.cow_feed_reserve=48
    mixed.sheep_feed_reserve=36
    mixed.feed_cows_from_reserve()
    mixed.feed_sheep_from_reserve()
    mixed.cow_watered=true
    mixed.sheep_watered=true
    mixed.fed=1
    mixed.drunk_hens=1
    check(not mixed.has_available_rooster(),"Uncared rooster is infertile")
    check(not mixed.lay_hen_egg(0) and mixed.nest_eggs==0,"No daytime laying")
    mixed.fed_roosters=1
    mixed.drunk_roosters=1
    check(mixed.has_available_rooster(),"Cared rooster can fertilize")
    mixed.pig_watered=true
    advance_day(mixed)
    check(mixed.cow_manure_ready==24 and mixed.sheep_manure_ready==18 and mixed.nest_eggs==1,"All species production remains independent")
    check(mixed.cow_feed_reserve==0 and mixed.sheep_feed_reserve==0 and mixed.cow_data[0].fed and mixed.sheep_data[0].fed,"Independent automatic feeder reserves")
    check(mixed.cow_data[0].milk_ready==1 and mixed.cow_data[1].milk_ready==0,"Only female cattle produce milk")
    check(mixed.fertile_eggs==1,"Cared rooster fertilizes at dawn")
    var valid_mixed: Dictionary=mixed.snapshot_state()
    var audit_path := "user://mixed_audit.save"
    check(mixed.write_save(audit_path),"Write complete mixed save")
    mixed.sheep_feed_reserve=999
    check(not mixed.write_save(audit_path),"Invalid feeder state cannot overwrite save")
    check(mixed.read_save(audit_path)==valid_mixed,"Valid save survives rejected write")
    check(mixed.restore_state(valid_mixed),"Restore mixed farm")
    mixed.daily_care_unlocked=true
    mixed.screen=Vector2(420,800)
    mixed.ui=1.0
    mixed.open_menu(mixed.DAILY_CARE_MENU)
    mixed.menu_action(1433)
    check(not mixed.shears,"Daily Care cannot purchase or mutate")
    mixed.open_menu(mixed.SHIP_SUMMARY_MENU)
    mixed.toggle_animal_sale(5,1)
    mixed.menu_action(mixed.CANCEL_ANIMAL_SALE_BASE+5*64+1)
    check(not bool(mixed.sheep_data[1].get("for_sale",false)),"Cancel ram sale through shared summary")
    mixed.close_menu()
    # Open second cow, sell first. Menu retains the identity across index shift.
    mixed.cow_data[0].pregnancy=0
    mixed.toggle_animal_sale(4,0)
    mixed.open_menu(mixed.COW_MENU_BASE+1)
    var selected_id: int=mixed.cow_data[1].id
    mixed.cow_feed_reserve=48
    mixed.next_day()
    check(mixed.merchant_pending and not bool(mixed.cow_data[0].fed) and mixed.cow_feed_reserve==48,"No morning feed before sale")
    mixed.day_elapsed=mixed.MERCHANT_ARRIVAL
    mixed.settle_merchant_arrival()
    check(mixed.bird_index()==0 and int(mixed.bird_record(4,0).id)==selected_id,"Open menu follows stable animal identity")
    check(mixed.cow_feed_reserve==26 and mixed.cow_data.size()==11,"Only remaining cattle fed")
    mixed.close_menu()
    mixed.wood=240
    mixed.sheep_medicine=22
    var chest_before: int=mixed.bag_used()
    mixed.open_menu(2)
    mixed.menu_action(1500)
    mixed.quantity_all=true
    mixed.menu_action(1510)
    mixed.menu_action(1517)
    check(mixed.wood==0 and mixed.sheep_medicine==0 and mixed.resource_chest.wood==240 and mixed.resource_chest.sheep_medicine==22 and mixed.bag_used()<chest_before,"Resource chest frees bag without loss")
    var chest_state: Dictionary=mixed.snapshot_state()
    check(mixed.restore_state(chest_state),"Resource chest saves")
    mixed.open_menu(mixed.RESOURCE_CHEST_MENU)
    mixed.quantity=1
    mixed.menu_action(1518)
    check(mixed.wood==1 and mixed.resource_chest.wood==239 and chest_state.resource_chest.wood==240,"Withdraw with no save aliasing")
    var old_chest: Dictionary=mixed.snapshot_state()
    old_chest.erase("resource_chest")
    check(mixed.validate_state(mixed.add_progression_defaults(old_chest)),"Schema 12 chest migration")
    mixed.open_menu(mixed.ORDER_BIRDS)
    mixed.menu_action(1533)
    check(mixed.order_animal_group==3,"Sheep order category")
    mixed.menu_action(1534)
    check(mixed.order_animal_group==-1,"Return to species selection")
    mixed.open_menu(mixed.COW_LEDGER)
    mixed.menu_action(242)
    check(mixed.husbandry_tab==1,"Cattle animal tab")
    mixed.menu_action(244)
    check(mixed.husbandry_tab==mixed.PET_LIST_TAB,"Cattle petting tab")
    mixed.open_menu(mixed.SHEEP_LEDGER)
    mixed.menu_action(243)
    check(mixed.husbandry_tab==2,"Sheep products tab")
    mixed.close_menu()
    var inventory_system = load("res://Systems/InventorySystem.gd")
    var construction_system = load("res://Systems/ConstructionSystem.gd")
    var animal_system = load("res://Systems/AnimalSystem.gd")
    var crop_system = load("res://Systems/CropSystem.gd")
    var trade_system = load("res://Systems/TradeSystem.gd")
    var save_system = load("res://Systems/SaveSystem.gd")
    check(inventory_system.bag_used(mixed)==mixed.bag_used(),"Inventory service shares live farm")
    check(construction_system.build_quote(mixed,10)==mixed.build_quote(10),"Construction service quote")
    check(animal_system.cow_capacity(mixed)==mixed.cow_capacity(),"Animal service capacity")
    check(crop_system.crop_days(mixed,"wheat")==mixed.WHEAT_GROWTH,"Crop service maturity")
    var crop_catalog = load("res://Systems/CropCatalog.gd")
    check(crop_catalog.CROPS.size()==10 and crop_catalog.has_crop("pumpkin"),"Ten crops including pumpkin")
    var roots=load("res://Farm.tscn").instantiate()
    root.add_child(roots)
    roots.save_enabled=false
    roots.start_new_session()
    roots.gold=100
    roots.open_menu(roots.ORDER_SEEDS_MENU)
    roots.quantity=3
    for id in [1662,1663]: roots.menu_action(id)
    check(roots.gold==82 and roots.pending_order_value()==18,"Onion and radish seed quotes")
    roots.open_menu(roots.ORDER_CANCEL_MENU)
    roots.quantity=1
    for id in [201,202]: roots.menu_action(id)
    check(roots.gold==88 and roots.pending_order_value()==12,"Refund both root orders")
    advance_day(roots)
    roots.collect_delivery()
    check(roots.onion_seeds==2 and roots.radish_seeds==2,"Root seed delivery")
    roots.manure=2
    for i in 4:
        roots.plots[i].merge({"age":-1,"crop":"","prepared":true,"debris":0},true)
        roots.open_menu(roots.SOW_MENU)
        roots.menu_action(1660+i%2)
        roots.day=57 if i%2==0 else 29
        check(not roots.plot_can_use(i,0),"Wrong season blocked")
        roots.day=29 if i%2==0 else 57
        check(roots.plot_can_use(i,0),"Second growing season allowed")
        roots.day=2
        roots.apply_tool(i,0)
        if i>=2: roots.fertilize_plot(i)
    crop_system.advance_day(roots)
    check(roots.plots[0].age==0 and roots.plots[1].age==0 and roots.manure==0,"Dry roots stall and fertilizer consumed")
    var root_path="user://root-crops-%d.save"%Time.get_ticks_usec()
    for d in 8:
        for i in 4:
            if roots.plot_can_use(i,1): roots.apply_tool(i,1)
        crop_system.advance_day(roots)
        if d==2:
            check(roots.write_save(root_path) and roots.restore_state(roots.read_single_save(root_path)),"Mid-growth save")
            check(not roots.plot_can_use(1,roots.HARVEST_MODE),"Radish cannot be harvested early")
        if d==3:
            check(roots.plots[1].age==4 and not roots.plot_can_use(0,roots.HARVEST_MODE),"Radish ready before onion")
            for i in [1,3]: roots.apply_tool(i,roots.HARVEST_MODE)
    for i in [0,2]: roots.apply_tool(i,roots.HARVEST_MODE)
    check(roots.onions==8 and roots.radishes==5,"Normal and fertilized root harvests")
    roots.cellar_built=true
    roots.open_menu(roots.CELLAR_MENU)
    roots.quantity=1
    for i in [8,9]:
        roots.menu_action(roots.CELLAR_STORE_BASE+i)
        check(roots.icon_textures.has(roots.menu_action_icon(roots.CELLAR_TAKE_BASE+i)),"Root cellar icon")
    roots.open_menu(roots.SHIP_ADD_MENU)
    roots.quantity=2
    for id in [1664,1665]: roots.menu_action(id)
    check(roots.shipment_value()==20 and roots.cellar_total()==2,"Root product quotes and cellar separation")
    var root_snapshot=roots.snapshot_state()
    check(roots.write_save(root_path) and roots.read_single_save(root_path)==root_snapshot,"Root inventory round trip")
    roots.open_menu(roots.SHIP_REMOVE_MENU)
    roots.quantity=1
    for id in [1666,1667]: roots.menu_action(id)
    roots.day=85
    check(roots.shipment_value()==15 and roots.onions==6 and roots.radishes==3,"Root withdrawals and winter prices")
    roots.open_menu(roots.CELLAR_MENU)
    roots.quantity=1
    for i in [8,9]: roots.menu_action(roots.CELLAR_TAKE_BASE+i)
    check(roots.onions==7 and roots.radishes==4 and roots.cellar_total()==0,"Return both roots from cellar")
    for suffix in ["",".bak",".bak2",".bak3",".tmp"]:
        if FileAccess.file_exists(root_path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(root_path+suffix))
    roots.queue_free()
    check(crop_system.crop_seed_count(mixed,"unknown")==0,"Unknown crop cannot consume carrot seeds")
    check(crop_catalog.requires_water("carrot") and not crop_catalog.requires_water("wheat"),"Crop catalog watering rules")
    check(crop_catalog.harvest_amount("carrot",false)==3 and crop_catalog.harvest_amount("carrot",true)==5 and crop_catalog.harvest_amount("wheat",true)==8,"Crop catalog harvest quantities")
    check(crop_catalog.fertilizer_cost("carrot")==1 and crop_catalog.fertilizer_cost("wheat")==0,"Crop catalog fertilizer rules")
    check(crop_catalog.rules("carrot").max_harvests==1 and crop_catalog.rules("wheat").footprint==1,"Legacy crops remain single harvest and single tile")
    check(not crop_system.can_harvest(mixed,{"crop":"unknown","age":99,"fertilized":false},"hand"),"Unknown crop cannot be harvested")
    check(crop_catalog.growth_days("potato")==10 and crop_catalog.growth_days("cabbage")==12,"New crop growth times")
    check(crop_catalog.harvest_amount("potato",false)==4 and crop_catalog.harvest_amount("potato",true)==6 and crop_catalog.harvest_amount("cabbage",false)==1 and crop_catalog.harvest_amount("cabbage",true)==2,"New crop harvest amounts")
    var veg=load("res://Farm.tscn").instantiate()
    root.add_child(veg)
    veg.start_new_session()
    veg.gold=100
    veg.open_menu(veg.ORDER_SEEDS_MENU)
    veg.quantity=2
    veg.menu_action(1602)
    veg.menu_action(1603)
    check(veg.ordered_potato_seeds==2 and veg.ordered_cabbage_seeds==2 and veg.gold==76 and veg.pending_order_value()==24,"New seed orders and prices")
    veg.cancel_order(26,1)
    check(veg.ordered_cabbage_seeds==1 and veg.gold==83,"Cancel cabbage seed order refund")
    advance_day(veg)
    veg.collect_delivery()
    check(veg.potato_seeds==2 and veg.cabbage_seeds==1,"New seed delivery")
    veg.manure=2
    for i in range(2):
        veg.plots[i].age=-1
        veg.plots[i].crop=""
        veg.plots[i].prepared=true
        veg.plots[i].debris=0
        veg.selected_crop="potato" if i==0 else "cabbage"
        veg.apply_tool(i,0)
        veg.fertilize_plot(i)
        veg.fertilize_plot(i)
    check(veg.manure==0 and veg.plots[0].fertilized and veg.plots[1].fertilized,"New crops fertilize once")
    for k in range(12):
        for i in range(2):
            if veg.plot_can_use(i,1): veg.apply_tool(i,1)
        crop_system.advance_day(veg)
    check(veg.plots[0].age==10 and veg.plots[1].age==12,"New crops mature after watered days")
    veg.apply_tool(0,veg.HARVEST_MODE)
    veg.apply_tool(1,veg.HARVEST_MODE)
    check(veg.potatoes==6 and veg.cabbages==2,"New crop fertilized harvest")
    veg.open_menu(veg.SHIP_ADD_MENU)
    veg.quantity=2
    veg.menu_action(1604)
    veg.menu_action(1605)
    check(veg.shipping_potatoes==2 and veg.shipping_cabbages==2 and veg.shipment_value()==76,"New crop shipping prices")
    veg.withdraw_shipment(10,1)
    check(veg.shipping_potatoes==1 and veg.potatoes==5 and veg.shipment_value()==68,"New crop shipment withdrawal")
    check(veg.restore_state(veg.snapshot_state()),"New crop save round trip")
    var old_veg: Dictionary=veg.snapshot_state()
    for key in ["potato_seeds","cabbage_seeds","potatoes","cabbages","ordered_potato_seeds","ordered_cabbage_seeds","delivered_potato_seeds","delivered_cabbage_seeds","shipping_potatoes","shipping_cabbages"]: old_veg.erase(key)
    var migrated_veg: Dictionary=veg.add_progression_defaults(old_veg)
    check(veg.validate_state(migrated_veg) and migrated_veg.potato_seeds==0 and migrated_veg.cabbages==0,"Legacy crop inventory defaults")
    veg.queue_free()
    await process_frame
    var fruit_farm=load("res://Farm.tscn").instantiate()
    root.add_child(fruit_farm)
    fruit_farm.start_new_session()
    fruit_farm.day=31 # All three repeat crops grow in summer.
    fruit_farm.bag_level=4
    fruit_farm.gold=200
    fruit_farm.open_menu(fruit_farm.ORDER_SEEDS_MENU)
    fruit_farm.quantity=2
    for action in [1613,1614,1615]: fruit_farm.menu_action(action)
    check(fruit_farm.gold==98 and fruit_farm.pending_order_value()==102,"Repeat crop seed prices and orders")
    fruit_farm.cancel_order(28,1)
    check(fruit_farm.gold==116 and fruit_farm.ordered_strawberry_seeds==1,"Repeat crop order refund")
    advance_day(fruit_farm)
    fruit_farm.collect_delivery()
    check(fruit_farm.cucumber_seeds==2 and fruit_farm.strawberry_seeds==1 and fruit_farm.tomato_seeds==2,"Repeat crop seed deliveries")
    fruit_farm.manure=3
    for i in range(3):
        var crop: String=["cucumber","strawberry","tomato"][i]
        var config: Dictionary=crop_catalog.rules(crop)
        var bed: Dictionary=fruit_farm.plots[i]
        bed.age=-1
        bed.crop=""
        bed.prepared=true
        bed.debris=0
        fruit_farm.selected_crop=crop
        fruit_farm.apply_tool(i,0)
        fruit_farm.fertilize_plot(i)
        check(int(bed.get("harvest_count",-1))==0 and bed.fertilized,"Repeat crop planting and fertilizer "+crop)
        crop_system.advance_day(fruit_farm)
        check(bed.age==0,"Dry repeat crop stalls "+crop)
        for k in range(int(config.growth_days)):
            fruit_farm.apply_tool(i,1)
            crop_system.advance_day(fruit_farm)
        check(bed.age==int(config.growth_days) and fruit_farm.plot_can_use(i,fruit_farm.HARVEST_MODE),"First harvest ready "+crop)
        for k in range(3): crop_system.advance_day(fruit_farm)
        check(bed.age==int(config.growth_days) and not fruit_farm.plot_can_use(i,1),"Ripe fruit waits without accumulating "+crop)
        var product: String=str(config.product_key)
        var amount: int=int(config.fertilized_yield)
        for harvest in range(int(config.max_harvests)):
            fruit_farm.apply_tool(i,fruit_farm.HARVEST_MODE)
            check(int(fruit_farm.get(product))==(harvest+1)*amount,"Repeat harvest exact yield "+crop)
            if harvest+1<int(config.max_harvests):
                check(bed.crop==crop and bed.fertilized and bed.prepared and int(bed.harvest_count)==harvest+1,"Plant persists with fertilizer "+crop)
                check(not fruit_farm.plot_can_use(i,fruit_farm.HARVEST_MODE),"No immediate duplicate harvest "+crop)
                check(fruit_farm.validate_state(fruit_farm.snapshot_state()),"Regrowth state validates "+crop)
                if harvest==0:
                    var fruit_snapshot: Dictionary=fruit_farm.snapshot_state()
                    check(fruit_farm.restore_state(fruit_snapshot),"Regrowth save round trip "+crop)
                    bed=fruit_farm.plots[i]
                    check(int(bed.harvest_count)==1 and bed.fertilized,"Regrowth and fertilizer saved "+crop)
                var regrowth_age: int=int(bed.age)
                crop_system.advance_day(fruit_farm)
                check(bed.age==regrowth_age,"Dry regrowth stalls "+crop)
                for k in range(int(config.regrowth_days)):
                    fruit_farm.apply_tool(i,1)
                    crop_system.advance_day(fruit_farm)
                check(fruit_farm.plot_can_use(i,fruit_farm.HARVEST_MODE),"Fruit regrowth ready "+crop)
            else:
                check(bed.age==-1 and bed.crop=="" and not bed.fertilized and not bed.prepared and int(bed.harvest_count)==0,"Last harvest clears plot "+crop)
    check(fruit_farm.cucumbers==30 and fruit_farm.strawberries==24 and fruit_farm.tomatoes==20 and fruit_farm.manure==0,"Full fertilized repeat crop totals")
    fruit_farm.open_menu(fruit_farm.SHIP_ADD_MENU)
    fruit_farm.quantity=2
    for action in [1616,1617,1618]: fruit_farm.menu_action(action)
    check(fruit_farm.shipment_value()==28,"Repeat crop shipping prices")
    fruit_farm.withdraw_shipment(13,1)
    check(fruit_farm.shipping_strawberries==1 and fruit_farm.shipment_value()==23,"Repeat crop shipment return")
    var old_fruit: Dictionary=fruit_farm.snapshot_state()
    for key in ["cucumber_seeds","cucumbers","ordered_cucumber_seeds","delivered_cucumber_seeds","shipping_cucumbers","strawberry_seeds","strawberries","ordered_strawberry_seeds","delivered_strawberry_seeds","shipping_strawberries","tomato_seeds","tomatoes","ordered_tomato_seeds","delivered_tomato_seeds","shipping_tomatoes"]: old_fruit.erase(key)
    var migrated_fruit: Dictionary=fruit_farm.add_progression_defaults(old_fruit)
    check(fruit_farm.validate_state(migrated_fruit) and migrated_fruit.cucumbers==0,"Legacy schema gets new crop defaults")
    fruit_farm.queue_free()
    await process_frame
    var pumpkin_farm=load("res://Farm.tscn").instantiate()
    root.add_child(pumpkin_farm)
    pumpkin_farm.start_new_session()
    pumpkin_farm.day=31 # Pumpkin is a summer/autumn crop.
    pumpkin_farm.gold=100
    pumpkin_farm.open_menu(pumpkin_farm.ORDER_SEEDS_MENU)
    pumpkin_farm.quantity=3
    pumpkin_farm.menu_action(1632)
    check(pumpkin_farm.gold==40 and pumpkin_farm.ordered_pumpkin_seeds==3 and pumpkin_farm.pending_order_value()==60,"Pumpkin seeds cost 20")
    pumpkin_farm.cancel_order(30,1)
    check(pumpkin_farm.gold==60 and pumpkin_farm.ordered_pumpkin_seeds==2,"Pumpkin seed cancellation")
    advance_day(pumpkin_farm)
    pumpkin_farm.collect_delivery()
    check(pumpkin_farm.pumpkin_seeds==2,"Pumpkin seed delivery")
    for i in range(6):
        pumpkin_farm.plots[i].age=-1
        pumpkin_farm.plots[i].crop=""
        pumpkin_farm.plots[i].prepared=true
        pumpkin_farm.plots[i].debris=0
    pumpkin_farm.open_menu(pumpkin_farm.SOW_MENU)
    pumpkin_farm.menu_action(1630)
    check(pumpkin_farm.selected_crop=="pumpkin" and not pumpkin_farm.pumpkin_vertical,"Horizontal seed selection")
    var other: int=crop_system.pumpkin_partner(pumpkin_farm,0)
    check(other==3,"Horizontal adjacency")
    pumpkin_farm.plots[other].prepared=false
    pumpkin_farm.apply_tool(0,0)
    check(pumpkin_farm.pumpkin_seeds==2 and pumpkin_farm.plots[0].age==-1,"No seed loss on unprepared neighbor")
    pumpkin_farm.plots[other].prepared=true
    pumpkin_farm.plots[other].crop="carrot"
    pumpkin_farm.plots[other].age=0
    check(not pumpkin_farm.plot_can_use(0,0),"Occupied neighbor blocks pumpkin")
    pumpkin_farm.plots[other].crop=""
    pumpkin_farm.plots[other].age=-1
    pumpkin_farm.apply_tool(0,0)
    check(pumpkin_farm.pumpkin_seeds==1 and pumpkin_farm.plots[0].crop_partner==other and pumpkin_farm.plots[other].crop_partner==0,"One seed occupies two cells")
    pumpkin_farm.selected_crop="carrot"
    check(not pumpkin_farm.plot_can_use(other,0),"Cannot plant on second pumpkin tile")
    pumpkin_farm.manure=1
    pumpkin_farm.fertilize_plot(other)
    check(pumpkin_farm.manure==1 and not pumpkin_farm.plots[0].fertilized,"Pumpkin requires two manure")
    pumpkin_farm.manure=3
    pumpkin_farm.fertilize_plot(other)
    pumpkin_farm.fertilize_plot(0)
    check(pumpkin_farm.manure==1 and pumpkin_farm.plots[0].fertilized and pumpkin_farm.plots[other].fertilized,"Fertilizer applies to both once")
    pumpkin_farm.apply_tool(other,1)
    check(pumpkin_farm.plots[0].wet and pumpkin_farm.plots[other].wet and not pumpkin_farm.plot_can_use(0,1),"Water either tile once")
    crop_system.advance_day(pumpkin_farm)
    check(pumpkin_farm.plots[0].age==1 and pumpkin_farm.plots[other].age==1,"Shared growth advances once")
    crop_system.advance_day(pumpkin_farm)
    check(pumpkin_farm.plots[0].age==1 and pumpkin_farm.plots[other].age==1,"Dry pumpkin stalls")
    var pumpkin_snapshot: Dictionary=pumpkin_farm.snapshot_state()
    check(pumpkin_farm.restore_state(pumpkin_snapshot),"Pumpkin linked save round trip")
    var invalid_pumpkin: Dictionary=pumpkin_farm.snapshot_state()
    invalid_pumpkin.plots[other].age+=1
    check(not pumpkin_farm.validate_state(invalid_pumpkin),"Reject inconsistent linked crop state")
    invalid_pumpkin=pumpkin_farm.snapshot_state()
    invalid_pumpkin.plots[other].crop_partner=-1
    check(not pumpkin_farm.validate_state(invalid_pumpkin),"Reject orphan pumpkin tile")
    for k in range(13):
        pumpkin_farm.apply_tool(0,1)
        crop_system.advance_day(pumpkin_farm)
    check(pumpkin_farm.plots[0].age==14 and pumpkin_farm.plots[other].age==14,"Pumpkin matures in 14 watered days")
    pumpkin_farm.apply_tool(other,pumpkin_farm.HARVEST_MODE)
    pumpkin_farm.apply_tool(0,pumpkin_farm.HARVEST_MODE)
    check(pumpkin_farm.pumpkins==2 and pumpkin_farm.plots[0].age==-1 and pumpkin_farm.plots[other].age==-1 and not pumpkin_farm.plots[0].prepared and not pumpkin_farm.plots[other].prepared,"Single harvest clears both beds")
    pumpkin_farm.open_menu(pumpkin_farm.SOW_MENU)
    pumpkin_farm.menu_action(1631)
    check(pumpkin_farm.pumpkin_vertical and crop_system.pumpkin_partner(pumpkin_farm,0)==1,"Vertical seed selection")
    pumpkin_farm.plots[0].prepared=true
    pumpkin_farm.plots[1].prepared=true
    pumpkin_farm.apply_tool(0,0)
    check(pumpkin_farm.pumpkin_seeds==0 and pumpkin_farm.plots[1].crop_partner==0,"Vertical pumpkin occupies adjacent cells")
    pumpkin_farm.watering_level=3
    pumpkin_farm.apply_work_batch(1,1)
    check(pumpkin_farm.plots[0].wet and pumpkin_farm.plots[1].wet,"Upgraded watering handles pair once")
    for k in range(14):
        pumpkin_farm.apply_tool(0,1)
        crop_system.advance_day(pumpkin_farm)
    pumpkin_farm.apply_tool(0,pumpkin_farm.HARVEST_MODE)
    check(pumpkin_farm.pumpkins==3,"Unfertilized pumpkin yields one")
    pumpkin_farm.open_menu(pumpkin_farm.SHIP_ADD_MENU)
    pumpkin_farm.quantity=2
    pumpkin_farm.menu_action(1633)
    check(pumpkin_farm.shipment_value()==160,"Pumpkin shipping price")
    pumpkin_farm.withdraw_shipment(15,1)
    check(pumpkin_farm.pumpkins==2 and pumpkin_farm.shipment_value()==80,"Pumpkin shipping return")
    var old_pumpkin: Dictionary=pumpkin_farm.snapshot_state()
    for key in ["pumpkin_seeds","pumpkins","ordered_pumpkin_seeds","delivered_pumpkin_seeds","shipping_pumpkins","pumpkin_vertical"]: old_pumpkin.erase(key)
    var migrated_pumpkin: Dictionary=pumpkin_farm.add_progression_defaults(old_pumpkin)
    check(pumpkin_farm.validate_state(migrated_pumpkin) and migrated_pumpkin.pumpkins==0,"Older save defaults for pumpkins")
    pumpkin_farm.queue_free()
    await process_frame
    var calendar=load("res://Systems/SeasonSystem.gd")
    check(calendar.weekday(1)=="Mon" and calendar.weekday(28)=="Sun" and calendar.weekday(29)=="Mon" and calendar.weekday(113)=="Mon","Four weeks per season")
    check(calendar.clock_label(0)=="06:00" and calendar.clock_label(240)=="18:00" and calendar.clock_label(300)=="21:00" and calendar.clock_label(900)=="21:00","Five-minute day with unlimited night")
    check(calendar.year(1)==1 and calendar.season(1)==0 and calendar.season_day(1)==1,"Calendar starts in spring")
    check(calendar.season(28)==0 and calendar.season_day(28)==28 and calendar.season(29)==1 and calendar.season_day(29)==1,"Spring to summer after 28 days")
    check(calendar.season(56)==1 and calendar.season(57)==2 and calendar.season(84)==2 and calendar.season(85)==3,"Summer and autumn boundaries")
    check(calendar.year(112)==1 and calendar.season_day(112)==28 and calendar.year(113)==2 and calendar.season(113)==0 and calendar.season_day(113)==1,"Year changes after 112 days")
    var season_rules: Dictionary={"carrot":[0,1,2],"wheat":[0,1],"potato":[0,1,2],"cabbage":[0,2],"cucumber":[1],"strawberry":[0,1],"tomato":[1],"pumpkin":[1,2]}
    for crop in season_rules:
        for season in range(4):
            check(crop_catalog.in_season(crop,season)==(season in season_rules[crop]),"Crop season matrix "+crop+" "+str(season))
    var season_farm=load("res://Farm.tscn").instantiate()
    root.add_child(season_farm)
    season_farm.start_new_session()
    season_farm.bag_level=4
    season_farm.day=28
    season_farm.carrots=7
    season_farm.cabbage_seeds=2
    season_farm.cucumber_seeds=1
    season_farm.pumpkin_seeds=1
    season_farm.wheat_seeds=2
    season_farm.manure=3
    for i in range(6):
        season_farm.plots[i].age=-1
        season_farm.plots[i].crop=""
        season_farm.plots[i].prepared=true
        season_farm.plots[i].debris=0
    season_farm.selected_crop="cucumber"
    season_farm.apply_tool(0,0)
    check(season_farm.cucumber_seeds==1 and season_farm.plots[0].age==-1,"Out-of-season sowing consumes nothing")
    season_farm.selected_crop="carrot"
    season_farm.apply_tool(0,0)
    season_farm.apply_tool(0,1)
    season_farm.selected_crop="cabbage"
    season_farm.apply_tool(1,0)
    season_farm.fertilize_plot(1)
    season_farm.plots[1].age=12
    check(season_farm.plots[1].age==12 and season_farm.cabbage_seeds==1,"Late sowing permitted and ripe cabbage fixture")
    advance_day(season_farm)
    check(season_farm.day==29 and season_farm.plots[0].crop=="carrot" and season_farm.plots[0].age==1,"Carrot continues across seasons")
    check(season_farm.plots[1].crop=="" and season_farm.plots[1].age==-1 and season_farm.cabbages==0 and season_farm.manure==2,"Ripe cabbage expires without refund")
    season_farm.plots[1].prepared=true
    season_farm.plots[1].debris=0
    season_farm.selected_crop="cucumber"
    season_farm.apply_tool(1,0)
    season_farm.selected_crop="wheat"
    season_farm.apply_tool(2,0)
    season_farm.selected_crop="pumpkin"
    season_farm.pumpkin_vertical=false
    season_farm.apply_tool(3,0)
    # A horizontal pumpkin needs plots 3 and 6; use a vertical free pair instead.
    if season_farm.plots[3].crop!="pumpkin":
        season_farm.pumpkin_vertical=true
        season_farm.apply_tool(3,0)
    var season_partner: int=int(season_farm.plots[3].get("crop_partner",-1))
    check(season_partner>=0,"Summer pumpkin planted on two cells")
    season_farm.day=56
    season_farm.plots[1].age=10
    season_farm.plots[1].harvest_count=1
    advance_day(season_farm)
    check(season_farm.day==57 and season_farm.plots[1].crop=="" and season_farm.plots[2].crop=="","Cucumber and wheat expire in autumn")
    check(season_farm.plots[3].crop=="pumpkin" and season_partner>=0 and season_farm.plots[season_partner].crop=="pumpkin","Pumpkin survives into autumn")
    season_farm.day=84
    advance_day(season_farm)
    check(season_farm.day==85 and season_farm.plots[0].crop=="" and season_farm.plots[3].crop=="" and season_partner>=0 and season_farm.plots[season_partner].crop=="","Winter clears all remaining crops and both pumpkin cells")
    check(season_farm.carrots==7 and season_farm.pig_data.size()==1,"Winter preserves stored crops and livestock")
    season_farm.gold=100
    season_farm.open_menu(season_farm.ORDER_SEEDS_MENU)
    season_farm.menu_action(1613)
    check(season_farm.ordered_cucumber_seeds==1 and season_farm.gold==82,"Seeds can be purchased outside season")
    season_farm.plots[0].prepared=true
    season_farm.plots[0].debris=0
    season_farm.selected_crop="carrot"
    check(not season_farm.plot_can_use(0,0),"Winter prevents standard planting")
    season_farm.day=112
    advance_day(season_farm)
    check(season_farm.day==113 and calendar.year(season_farm.day)==2,"New year preserves absolute day")
    var old_calendar: Dictionary=season_farm.snapshot_state()
    old_calendar.day=85
    old_calendar.plots[0].crop="carrot"
    old_calendar.plots[0].age=3
    old_calendar.plots[0].prepared=true
    old_calendar.plots[0].debris=0
    old_calendar.plots[0].vacant_days=0
    check(season_farm.restore_state(season_farm.add_progression_defaults(old_calendar)) and season_farm.plots[0].crop=="carrot" and season_farm.plots[0].age==3,"Old out-of-season crop survives loading")
    season_farm.queue_free()
    await process_frame
    var weather_rules=load("res://Systems/WeatherSystem.gd")
    var expected_weather: Array=[[50,20,30,0,0],[50,15,15,0,20],[35,25,40,0,0],[25,35,0,40,0]]
    for season in range(4):
        var distribution: Array=[0,0,0,0,0]
        for roll in range(100): distribution[weather_rules.from_roll(season,roll)]+=1
        check(distribution==expected_weather[season],"Weather probabilities "+str(season))
    var weather_farm=load("res://Farm.tscn").instantiate()
    root.add_child(weather_farm)
    weather_farm.start_new_session()
    check(weather_farm.weather==0,"First day sunny")
    weather_farm.day=29
    weather_farm.pumpkin_seeds=1
    weather_farm.tomato_seeds=1
    for i in range(6):
        weather_farm.plots[i].age=-1
        weather_farm.plots[i].crop=""
        weather_farm.plots[i].prepared=true
        weather_farm.plots[i].debris=0
    weather_farm.selected_crop="carrot"
    weather_farm.apply_tool(0,0)
    weather_farm.selected_crop="wheat"
    weather_farm.apply_tool(1,0)
    weather_farm.selected_crop="pumpkin"
    weather_farm.pumpkin_vertical=true
    weather_farm.apply_tool(3,0)
    weather_farm.weather=2
    crop_system.apply_rain(weather_farm)
    check(weather_farm.plots[0].wet and not weather_farm.plots[1].wet and weather_farm.plots[3].wet and weather_farm.plots[4].wet,"Rain waters crops and both pumpkin tiles, not wheat")
    check(weather_farm.plots[2].wet and weather_farm.plots[0].age==0 and weather_farm.plots[3].age==0,"Rain wets prepared soil without advancing growth")
    crop_system.apply_rain(weather_farm)
    check(weather_farm.plots[0].age==0,"Repeated rain cannot speed growth")
    weather_farm.selected_crop="tomato"
    weather_farm.apply_tool(2,0)
    check(weather_farm.plots[2].wet,"Seeds planted during rain are watered")
    weather_farm.plots[2].age=9
    weather_farm.apply_tool(2,weather_farm.HARVEST_MODE)
    check(weather_farm.plots[2].wet and weather_farm.plots[2].harvest_count==1 and weather_farm.plots[2].age==6,"Rain waters regrowth started after harvest")
    weather_farm.plots[5].prepared=false
    weather_farm.apply_tool(5,weather_farm.HOE_MODE)
    check(weather_farm.plots[5].wet,"Newly prepared soil gets rain")
    var rain_save: Dictionary=weather_farm.snapshot_state()
    check(weather_farm.restore_state(rain_save) and weather_farm.weather==2 and weather_farm.plots[3].wet,"Rain and watered plants survive save and load")
    var broken_weather: Dictionary=weather_farm.snapshot_state()
    broken_weather.weather=5
    check(not weather_farm.validate_state(broken_weather),"Reject invalid weather")
    var old_weather: Dictionary=weather_farm.snapshot_state()
    old_weather.erase("weather")
    check(weather_farm.add_progression_defaults(old_weather).weather==0,"Older saves default to sunny")
    weather_farm.next_day()
    check(weather_farm.day==30 and weather_farm.plots[0].age==1 and weather_farm.plots[3].age==1 and weather_farm.plots[4].age==1,"Rain advances growth exactly once overnight")
    check(weather_farm.weather in [0,1,2] and weather_farm.plots[0].wet==(weather_farm.weather==2),"Dawn rolls summer weather and applies rain only if rainy")
    check(not weather_farm.plots[1].wet,"Wheat stays unaffected by weather")
    weather_farm.queue_free()
    await process_frame
    var visual_farm=load("res://Farm.tscn").instantiate()
    root.add_child(visual_farm)
    visual_farm.start_new_session()
    var visual_world=visual_farm.scene_3d
    var grass_mat: StandardMaterial3D=visual_world.material("#91b963")
    var tree_mat: StandardMaterial3D=visual_world.material("tree_mid")
    var spring_grass: Color=grass_mat.albedo_color
    var spring_tree: Color=tree_mat.albedo_color
    check(visual_world.visual_season==0 and visual_world.snow_caps.size()>0 and not visual_world.snow_caps[0].visible,"Spring visuals and hidden snow caps")
    visual_farm.day=29
    visual_world.update_scene(0.0)
    check(visual_world.visual_season==1 and grass_mat.albedo_color!=spring_grass and tree_mat.albedo_color!=spring_tree,"Summer changes existing materials")
    visual_farm.day=57
    visual_world.update_scene(0.0)
    check(tree_mat.albedo_color.r>tree_mat.albedo_color.g and not visual_world.snow_caps[0].visible,"Autumn golden foliage")
    visual_farm.day=85
    visual_farm.weather=3
    visual_world.update_scene(0.0)
    check(grass_mat.albedo_color.r>.85 and grass_mat.albedo_color.b>.85 and visual_world.snow_caps[0].visible,"Winter snow on ground and roof")
    visual_farm.graphics_quality=1
    check(visual_farm.precipitation_count()==65,"Standard snow budget")
    visual_farm.graphics_quality=0
    check(visual_farm.precipitation_count()==26,"Low graphics snow budget")
    visual_farm.day=113
    visual_farm.weather=0
    visual_world.update_scene(0.0)
    check(grass_mat.albedo_color==spring_grass and tree_mat.albedo_color==spring_tree and not visual_world.snow_caps[0].visible,"Spring removes snow and restores foliage")
    var clear_energy: float=visual_world.daylight.light_energy
    visual_farm.weather=2
    visual_world.update_scene(0.0)
    check(visual_world.daylight.light_energy<clear_energy and visual_farm.precipitation_count()==38,"Rain reduces light and low graphics particle count")
    visual_farm.graphics_quality=1
    check(visual_farm.precipitation_count()==90,"Standard rain budget")
    visual_farm.weather=1
    check(visual_farm.precipitation_count()==0,"No particles on cloudy days")
    visual_farm.day=85
    visual_farm.weather=3
    check(visual_farm.restore_state(visual_farm.snapshot_state()) and visual_farm.scene_3d.visual_season==3 and visual_farm.scene_3d.snow_caps[0].visible,"Restoring winter rebuilds matching graphics")
    visual_farm.queue_free()
    await process_frame
    var storage_farm=load("res://Farm.tscn").instantiate()
    root.add_child(storage_farm)
    storage_farm.start_new_session()
    storage_farm.bag_level=4
    storage_farm.cellar_built=true
    storage_farm.open_menu(storage_farm.CELLAR_MENU)
    storage_farm.quantity=5
    check(storage_farm.CELLAR_KEYS.size()==10 and storage_farm.STACK_SIZE==20 and storage_farm.CELLAR_CAP==200,"Cellar supports ten crops with existing limits")
    for i in range(8):
        var product: String=storage_farm.CELLAR_KEYS[i]
        storage_farm.set(product,5)
        storage_farm.menu_action(storage_farm.CELLAR_STORE_BASE+i)
        check(int(storage_farm.get(product))==0 and int(storage_farm.get("cellar_"+product))==5,"Cellar stores "+product)
        check(storage_farm.icon_textures.has(storage_farm.menu_action_icon(storage_farm.CELLAR_STORE_BASE+i)),"Cellar icon "+product)
    check(storage_farm.cellar_total()==40,"Cellar total includes all original crops")
    storage_farm.open_menu(storage_farm.SHIP_ADD_MENU)
    for action in [1604,1605,1616,1617,1618,1633]: storage_farm.menu_action(action)
    check(storage_farm.shipment_value()==0 and storage_farm.cellar_total()==40,"Stored new crops cannot be sold")
    storage_farm.day=112
    advance_day(storage_farm)
    check(storage_farm.cellar_total()==40,"Stored crops never spoil across year change")
    check(storage_farm.restore_state(storage_farm.snapshot_state()) and storage_farm.cellar_total()==40,"All cellar crops survive save and load")
    storage_farm.open_menu(storage_farm.CELLAR_MENU)
    storage_farm.quantity=2
    for i in range(8):
        var product: String=storage_farm.CELLAR_KEYS[i]
        storage_farm.menu_action(storage_farm.CELLAR_TAKE_BASE+i)
        check(int(storage_farm.get(product))==2 and int(storage_farm.get("cellar_"+product))==3,"Cellar withdraws "+product)
    storage_farm.cellar_carrots=179
    storage_farm.pumpkins=10
    check(storage_farm.cellar_total()==200,"Shared cellar capacity")
    storage_farm.cellar_move(7,true)
    check(storage_farm.pumpkins==10 and storage_farm.cellar_pumpkins==3,"Full cellar refuses deposit")
    storage_farm.cellar_carrots=178
    storage_farm.cellar_move(7,true)
    check(storage_farm.cellar_total()==200 and storage_farm.pumpkins==9 and storage_farm.cellar_pumpkins==4,"Partial deposit respects shared capacity")
    var legacy_cellar: Dictionary=storage_farm.snapshot_state()
    for key in ["cellar_potatoes","cellar_cabbages","cellar_cucumbers","cellar_strawberries","cellar_tomatoes","cellar_pumpkins"]: legacy_cellar.erase(key)
    var migrated_cellar: Dictionary=storage_farm.add_progression_defaults(legacy_cellar)
    check(storage_farm.validate_state(migrated_cellar) and migrated_cellar.cellar_carrots==178 and migrated_cellar.cellar_wheat==3 and migrated_cellar.cellar_pumpkins==0,"Old cellar stocks retained on migration")
    var invalid_cellar: Dictionary=storage_farm.snapshot_state()
    invalid_cellar.cellar_pumpkins+=1
    check(not storage_farm.validate_state(invalid_cellar),"Reject excess cellar capacity")
    invalid_cellar=storage_farm.snapshot_state()
    invalid_cellar.cellar_built=false
    check(not storage_farm.validate_state(invalid_cellar),"Reject stock in unbuilt cellar")
    # Fill every backpack slot, including existing partial stacks.
    for key in storage_farm.bag_keys():
        if key.begins_with("egg_"):
            storage_farm.egg_stock[int(key.get_slice("_",1))]=0
        else: storage_farm.set(key,0)
    storage_farm.eggs=0
    storage_farm.seeds=storage_farm.bag_capacity()*storage_farm.STACK_SIZE
    storage_farm.cellar_move(7,false)
    check(storage_farm.pumpkins==0 and storage_farm.cellar_pumpkins==4,"Full backpack preserves cellar stock")
    storage_farm.day=29
    storage_farm.plots[0].crop="tomato"
    storage_farm.plots[0].age=9
    storage_farm.plots[0].prepared=true
    storage_farm.plots[0].debris=0
    storage_farm.plots[0].harvest_count=0
    storage_farm.apply_tool(0,storage_farm.HARVEST_MODE)
    check(storage_farm.tomatoes==0 and storage_farm.plots[0].age==9 and storage_farm.plots[0].harvest_count==0,"Full backpack leaves ripe crop and harvest count intact")
    storage_farm.seeds-=storage_farm.STACK_SIZE
    storage_farm.apply_tool(0,storage_farm.HARVEST_MODE)
    check(storage_farm.tomatoes==3 and storage_farm.plots[0].harvest_count==1,"Harvest succeeds after freeing space")
    storage_farm.queue_free()
    await process_frame
    var econ_farm=load("res://Farm.tscn").instantiate()
    root.add_child(econ_farm)
    econ_farm.start_new_session()
    var expected_prices: Dictionary={"carrots":[5,5,5,8],"wheat":[2,2,3,3],"potatoes":[8,8,8,12],"cabbages":[30,40,30,45],"cucumbers":[6,4,6,8],"strawberries":[5,5,7,9],"tomatoes":[7,5,7,9],"pumpkins":[100,80,80,120]}
    for season in range(4):
        econ_farm.day=1+season*28
        for product in expected_prices:
            check(econ_farm.crop_sale_price(product)==expected_prices[product][season],"Seasonal crop price "+product+" "+str(season))
    econ_farm.day=84
    econ_farm.carrots=10
    econ_farm.pumpkins=2
    econ_farm.milk=1
    econ_farm.open_menu(econ_farm.SHIP_ADD_MENU)
    econ_farm.quantity=10
    econ_farm.menu_action(20)
    econ_farm.menu_action(1633)
    econ_farm.menu_action(1335)
    check(econ_farm.shipment_value()==230,"Autumn shipment quote includes fixed milk price")
    econ_farm.next_day()
    check(econ_farm.day==85 and econ_farm.merchant_pending and econ_farm.shipment_value()==230 and econ_farm.crop_sale_price("carrots")==8,"Winter starts but pending shipment retains autumn quote")
    check(econ_farm.restore_state(econ_farm.snapshot_state()) and econ_farm.shipment_value()==230,"Pending quote survives save and load")
    econ_farm.day_elapsed=econ_farm.MERCHANT_ARRIVAL
    econ_farm.settle_merchant_arrival()
    econ_farm.settle_merchant_arrival()
    check(econ_farm.cash_due==230 and econ_farm.shipment_value()==0,"Boundary shipment paid once at quoted value")
    econ_farm.gold=100
    econ_farm.open_menu(econ_farm.ORDER_PRODUCE_MENU)
    econ_farm.quantity=3
    econ_farm.order_produce(0)
    check(econ_farm.gold==73 and econ_farm.pending_order_value()==27 and econ_farm.produce_buy_price(1)==3,"Winter carrot purchase blocks direct arbitrage; wheat remains 3")
    econ_farm.cancel_order(13,1)
    check(econ_farm.gold==82 and econ_farm.ordered_carrots==2 and econ_farm.pending_order_value()==18,"Winter carrot refund uses paid price")
    var old_econ: Dictionary=econ_farm.snapshot_state()
    old_econ.erase("legacy_carrot_orders")
    old_econ.erase("legacy_shipment_quote")
    var migrated_econ: Dictionary=econ_farm.add_progression_defaults(old_econ)
    check(econ_farm.restore_state(migrated_econ) and econ_farm.pending_order_value()==14,"Legacy winter carrot order retains original paid price")
    econ_farm.quantity=1
    econ_farm.order_produce(0)
    check(econ_farm.pending_order_value()==23,"Mixed old and new carrot orders valued correctly")
    econ_farm.cancel_order(13,3)
    check(econ_farm.pending_order_value()==0,"Mixed orders cancelled without overrefund")
    econ_farm.cellar_built=true
    econ_farm.cellar_pumpkins=2
    econ_farm.open_menu(econ_farm.CELLAR_MENU)
    econ_farm.quantity=2
    econ_farm.cellar_move(7,false)
    econ_farm.open_menu(econ_farm.SHIP_ADD_MENU)
    econ_farm.quantity=2
    econ_farm.menu_action(1633)
    check(econ_farm.shipment_value()==240 and econ_farm.cellar_pumpkins==0,"Winter cellar sale uses winter price")
    econ_farm.day=112
    econ_farm.next_day()
    check(econ_farm.day==113 and econ_farm.shipment_value()==240,"Year boundary preserves winter shipment quote")
    econ_farm.day_elapsed=econ_farm.MERCHANT_ARRIVAL
    econ_farm.settle_merchant_arrival()
    check(econ_farm.cash_due==470,"Winter sale settled at original quote")
    econ_farm.queue_free()
    await process_frame
    check(trade_system.pending_order_counts(mixed)==mixed.pending_order_counts(),"Trade service orders")
    check(save_system.snapshot_state(mixed)==mixed.snapshot_state(),"Save service shares state")
    var litter_rules=load("res://LivestockRules.gd")
    check(litter_rules.birth_count("pig",.299)==1 and litter_rules.birth_count("pig",.30)==2 and litter_rules.birth_count("sheep",.699)==1 and litter_rules.birth_count("sheep",.70)==2 and litter_rules.birth_count("cow",.99)==1,"Exact litter probability boundaries")
    var legacy_prices: Dictionary=mixed.snapshot_state()
    legacy_prices.erase("legacy_orders")
    legacy_prices.ordered_wheat=2
    legacy_prices.ordered_hens=1
    legacy_prices.ordered_roosters=1
    legacy_prices.coop_built=true
    legacy_prices=mixed.add_progression_defaults(legacy_prices)
    check(mixed.restore_state(legacy_prices),"Old pending orders migrate")
    var original_gold: int=mixed.gold
    check(mixed.order_paid_value(14,2)==8 and mixed.order_paid_value(3,1)==24 and mixed.order_paid_value(5,1)==20,"Legacy paid prices retained")
    mixed.cancel_order(14,2)
    mixed.cancel_order(3,1)
    mixed.cancel_order(5,1)
    check(mixed.gold==original_gold+52 and mixed.pending_order_value()==0,"Exact original refund")
    # A real 336-dawn mixed farm integration test, with deterministic illnesses
    # disabled only in this fixture. Independent illness tests remain above.
    var long_farm=load("res://Farm.tscn").instantiate()
    root.add_child(long_farm)
    long_farm.start_new_session()
    long_farm.save_enabled=false
    long_farm.illness_rolls_enabled=false
    long_farm.bag_level=4
    long_farm.gold=5000
    long_farm.cellar_built=true
    long_farm.pen_built=true
    long_farm.cow_level=1
    long_farm.sheep_level=1
    long_farm.milk_pail=true
    long_farm.shears=true
    long_farm.cow_data.append(long_farm.new_cow(false,true))
    long_farm.sheep_data.append(long_farm.new_sheep(false,true))
    long_farm.pig_data[0].growth=6
    for record in [long_farm.cow_data[0],long_farm.sheep_data[0],long_farm.pig_data[0]]:
        record.trust=10
    long_farm.rebuild_world()
    var audit_calendar=load("res://Systems/SeasonSystem.gd")
    var audit_keys: Array=["carrots","wheat","potatoes","cabbages","cucumbers","strawberries","tomatoes","pumpkins"]
    var audit_crops: Array=["carrot","wheat","potato","cabbage","cucumber","strawberry","tomato","pumpkin"]
    var seed_actions: Array=[10,13,1602,1603,1613,1614,1615,1632]
    var ship_actions: Array=[20,23,1604,1605,1616,1617,1618,1633]
    var planted_total: Dictionary={}
    var harvested_total: Dictionary={}
    var sold_total: Dictionary={}
    var winter_milk: int=0
    var winter_wool: int=0
    var seasonal_days: Array=[0,0,0,0]
    var audit_path_long: String="user://three_year_audit.save"
    for crop in audit_crops: planted_total[crop]=0
    for product in audit_keys:
        harvested_total[product]=0
        sold_total[product]=0
    for simulated_day in range(336):
        var season: int=audit_calendar.season(long_farm.day)
        seasonal_days[season]+=1
        # Real trader orders, deliveries, cash collection and purchased feed.
        long_farm.collect_delivery()
        long_farm.open_menu(1)
        long_farm.menu_action(22)
        long_farm.open_menu(long_farm.ORDER_SEEDS_MENU)
        long_farm.quantity=6
        for i in range(8):
            var crop: String=audit_crops[i]
            if crop_catalog.in_season(crop,season) and long_farm.crop_seed_count(crop)<2:
                long_farm.menu_action(seed_actions[i])
        long_farm.open_menu(long_farm.ORDER_SUPPLIES_MENU)
        long_farm.quantity=20
        if long_farm.feed<10: long_farm.menu_action(11)
        long_farm.cow_refill()
        long_farm.sheep_refill()
        long_farm.refill_pigs()
        long_farm.cow_watered=true
        long_farm.sheep_watered=true
        long_farm.pig_watered=true
        var previous_milk: int=long_farm.milk
        var previous_wool: int=long_farm.wool
        long_farm.collect_cow_milk(0)
        long_farm.shear_sheep(0)
        if season==3:
            winter_milk+=long_farm.milk-previous_milk
            winter_wool+=long_farm.wool-previous_wool
        if long_farm.manure<10:
            long_farm.open_menu(long_farm.COW_LEDGER)
            long_farm.menu_action(1332)
            long_farm.open_menu(long_farm.SHEEP_LEDGER)
            long_farm.menu_action(1432)
        var schedule: Array=[["carrot","wheat","potato","cabbage","strawberry","carrot"],["pumpkin","","cucumber","tomato","strawberry","wheat"],["pumpkin","","potato","cabbage","carrot","potato"],["","","","","",""]][season]
        for i in range(6):
            var bed: Dictionary=long_farm.plots[i]
            var crop: String=str(bed.crop)
            if not crop.is_empty():
                if int(bed.get("crop_partner",-1))>=0 and int(bed.crop_partner)<i: continue
                var product: String=str(crop_catalog.rules(crop).product_key)
                var tool: int=2 if crop=="wheat" else long_farm.HARVEST_MODE
                if long_farm.plot_can_use(i,tool):
                    var previous: int=int(long_farm.get(product))
                    long_farm.apply_tool(i,tool)
                    harvested_total[product]+=int(long_farm.get(product))-previous
            if int(bed.age)<0 and not str(schedule[i]).is_empty():
                long_farm.selected_crop=str(schedule[i])
                long_farm.pumpkin_vertical=true
                # Use actual hoe/debris actions on the six accessible plots.
                if int(bed.debris)==1: long_farm.apply_tool(i,long_farm.HOE_MODE)
                if long_farm.plot_can_use(i,long_farm.HOE_MODE): long_farm.apply_tool(i,long_farm.HOE_MODE)
                if long_farm.selected_crop=="pumpkin":
                    var neighbor: int=crop_system.pumpkin_partner(long_farm,i)
                    if neighbor>=0 and long_farm.plot_can_use(neighbor,long_farm.HOE_MODE): long_farm.apply_tool(neighbor,long_farm.HOE_MODE)
                    if neighbor>=0 and long_farm.plot_can_use(neighbor,long_farm.HOE_MODE): long_farm.apply_tool(neighbor,long_farm.HOE_MODE)
                if long_farm.plot_can_use(i,0):
                    long_farm.apply_tool(i,0)
                    planted_total[long_farm.selected_crop]+=1
            if long_farm.plot_can_use(i,3): long_farm.fertilize_plot(i)
            if long_farm.plot_can_use(i,1): long_farm.apply_tool(i,1)
        long_farm.open_menu(long_farm.CELLAR_MENU)
        for i in range(8):
            var product: String=audit_keys[i]
            if season==3:
                long_farm.quantity=20
                long_farm.cellar_move(i,false)
            elif int(long_farm.get("cellar_"+product))<20:
                long_farm.quantity=20-int(long_farm.get("cellar_"+product))
                long_farm.cellar_move(i,true)
        long_farm.open_menu(long_farm.SHIP_ADD_MENU)
        long_farm.quantity_all=true
        for i in range(8):
            var product: String=audit_keys[i]
            long_farm.menu_action(ship_actions[i])
            sold_total[product]+=int(long_farm.get("shipping_"+product))
        long_farm.menu_action(1335)
        long_farm.menu_action(1435)
        var quoted: int=long_farm.shipment_value()
        var cash_before: int=long_farm.cash_due
        var before_day: int=long_farm.day
        long_farm.next_day()
        check(long_farm.day==before_day+1,"Three-year simulation advances one day")
        check(long_farm.shipment_value()==quoted,"Three-year simulation retains shipment quote")
        if long_farm.merchant_pending:
            long_farm.day_elapsed=long_farm.MERCHANT_ARRIVAL
            long_farm.settle_merchant_arrival()
            long_farm.settle_merchant_arrival()
            long_farm.day_elapsed=0.0
        check(long_farm.cash_due==cash_before+quoted,"Three-year simulation settles exactly once")
        check(long_farm.cellar_total()<=long_farm.CELLAR_CAP and long_farm.bag_used()<=long_farm.bag_capacity(),"Three-year storage bounds")
        check(long_farm.validate_state(long_farm.snapshot_state()),"Three-year daily save validates")
        for product in audit_keys:
            check(int(harvested_total[product])==int(sold_total[product])+int(long_farm.get(product))+int(long_farm.get("cellar_"+product)),"Three-year crop conservation "+product)
        if simulated_day%112==111:
            check(long_farm.write_save(audit_path_long),"Annual save writes to disk")
            var annual: Dictionary=long_farm.read_save(audit_path_long)
            check(not annual.is_empty() and long_farm.restore_state(annual),"Annual disk save round trip")
            print("YEAR_AUDIT year=",audit_calendar.year(long_farm.day)-1," gold=",long_farm.gold," harvests=",harvested_total)
        await process_frame
    check(long_farm.day==337 and seasonal_days==[84,84,84,84],"Three complete years and equal season lengths")
    for product in audit_keys: check(int(harvested_total[product])>0,"Three-year simulation harvested "+product)
    check(winter_milk>0 and winter_wool>0 and long_farm.pig_data.size()==1,"Winter livestock production and survival")
    print("THREE_YEAR_AUDIT days=336 harvested=",harvested_total," sold=",sold_total," winter milk=",winter_milk," winter wool=",winter_wool)
    for suffix in ["",".bak",".tmp"]:
        if FileAccess.file_exists(audit_path_long+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(audit_path_long+suffix))
    long_farm.queue_free()
    await process_frame
    await process_frame
    var invalid_crop_types: Dictionary=mixed.snapshot_state()
    invalid_crop_types.plots[0].age="0"
    check(not mixed.validate_state(invalid_crop_types),"Reject noninteger crop age")
    invalid_crop_types=mixed.snapshot_state()
    invalid_crop_types.plots[0].wet=1
    check(not mixed.validate_state(invalid_crop_types),"Reject nonboolean watered flag")
    invalid_crop_types=mixed.snapshot_state()
    invalid_crop_types.plots[0].fertilized="false"
    check(not mixed.validate_state(invalid_crop_types),"Reject nonboolean fertilizer flag")
    var audit_rng := RandomNumberGenerator.new()
    audit_rng.seed=20261210
    for i in range(600):
        var from := Vector2(audit_rng.randf_range(-7,29),audit_rng.randf_range(-7,29))
        var to := from+Vector2(audit_rng.randf_range(-.2,.2),audit_rng.randf_range(-.2,.2))
        check(mixed.scene_3d.can_step(from,to)==reference_can_step(mixed.scene_3d,from,to),"Collision broad phase preserves result")
    var asset_ids: Array[int]=[mixed.scene_3d.sphere_mesh.get_instance_id(),mixed.scene_3d.grass_texture.get_instance_id()]
    var old_world_id: int=mixed.scene_3d.get_instance_id()
    var baseline_nodes: int=int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
    for i in range(4):
        mixed.rebuild_world()
        await process_frame
        await process_frame
        check(mixed.scene_3d.sphere_mesh.get_instance_id()==asset_ids[0] and mixed.scene_3d.grass_texture.get_instance_id()==asset_ids[1],"World rebuild reuses immutable assets")
        check(mixed.scene_3d.cow_models.size()==11 and mixed.scene_3d.sheep_models.size()==18,"Rebuild retains herds")
    check(not is_instance_id_valid(old_world_id),"Previous world freed after rebuild")
    var after_nodes: int=int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
    check(after_nodes<=baseline_nodes,"World rebuild does not accumulate nodes")
    print("MEMORY_AUDIT nodes before/after rebuild: ",baseline_nodes," / ",after_nodes)
    mixed.queue_free()
    await process_frame
    await process_frame
    var playtest = load("res://Farm.tscn").instantiate()
    root.add_child(playtest)
    playtest.start_new_session()
    playtest.coop_built=true
    playtest.pen_built=true
    playtest.pig_pen_level=2
    playtest.cow_level=1
    playtest.sheep_level=1
    playtest.chick_data.append(playtest.new_bird("Chick",5))
    playtest.chick_male.append(false)
    playtest.chick_ages.append(5)
    playtest.rebuild_world()
    playtest.scene_3d.update_scene(0.0)
    check(playtest.scene_3d.chicks[0].scale==Vector3.ONE,"Chick size fixed even before adulthood")
    playtest.fed_chicks=1
    playtest.drunk_chicks=1
    playtest.chick_data[0].petted=true
    check(playtest.fully_cared(1,0),"All three care actions count")
    playtest.chick_data[0].sick=true
    check(not playtest.fully_cared(1,0),"Untreated illness needs care")
    playtest.chick_data[0].treatment_days=2
    check(playtest.fully_cared(1,0),"Treated and cared chick complete")
    playtest.chick_data[0].sick=false
    playtest.chick_data[0].treatment_days=0
    advance_day(playtest)
    check(playtest.hens==1 and playtest.nest_eggs==0,"New adult hen has no egg on maturation dawn")
    playtest.fed=1
    playtest.drunk_hens=1
    check(not playtest.lay_hen_egg(0) and playtest.nest_eggs==0,"Adult hen no daytime egg")
    advance_day(playtest)
    check(playtest.nest_eggs==1,"First egg after first cared adult day")
    playtest.manure=1
    playtest.plots[0].crop="carrot"
    playtest.plots[0].age=playtest.CARROT_GROWTH
    playtest.plots[0].prepared=true
    playtest.plots[0].debris=0
    playtest.fertilize_plot(0)
    check(playtest.manure==1 and not bool(playtest.plots[0].fertilized),"No fertilizer for ripe crop")
    playtest.start_work(0,playtest.HARVEST_MODE)
    check(is_equal_approx(playtest.work_duration,.65),"Carrot harvest base duration")
    playtest.work_index=-1
    playtest.work_tool=-1
    playtest.plots[0].crop="wheat"
    playtest.plots[0].age=playtest.WHEAT_GROWTH
    playtest.start_work(0,2)
    check(is_equal_approx(playtest.work_duration,.65),"Wheat harvest base duration")
    playtest.work_index=-1
    playtest.work_tool=-1
    playtest.open_menu(playtest.PIG_MENU_BASE)
    await process_frame
    var back_at: Vector2=Vector2.ZERO
    for btn in playtest.menu_buttons:
        if int(btn.action)==1581: back_at=btn.rect.get_center()
    check(back_at!=Vector2.ZERO and back_at.y<playtest.screen.y*.5,"Individual pig Back is in header")
    playtest.menu_action(1581)
    check(playtest.menu==playtest.ANIMAL_LIST_MENU and playtest.animal_group==3,"Pig Back returns to animals")
    playtest.mode=0
    playtest.call_animal(0,0)
    check(playtest.mode==playtest.PET_MODE,"Calling a hen selects Pet")
    playtest.open_menu(playtest.SHIP_ADD_MENU)
    playtest.egg_stock[0]=2
    playtest.egg_stock[3]=3
    playtest.eggs=5
    playtest.quantity_all=true
    playtest.menu_action(21)
    check(playtest.eggs==0 and playtest.egg_shipping[0]==2 and playtest.egg_shipping[3]==3,"All eggs from product menu without grade submenu")
    playtest.pig_data[0].growth=6
    playtest.pig_data[0].male=false
    playtest.pig_data[0].fed=true
    var new_boar: Dictionary=playtest.purchased_pig(true,true)
    new_boar.fed=true
    playtest.pig_data.append(new_boar)
    playtest.pig_watered=true
    playtest.breed_pig(0)
    playtest.pig_data[0].birth_count=1
    playtest.pig_data[0].pregnancy=1
    playtest.pig_data[0].fed=true
    playtest.pig_data[0].feed_credit=0
    check(playtest.pig_reserved_places()==4,"Single piglet still reserves two")
    playtest.sheep_data.append(playtest.new_sheep(false,true))
    playtest.sheep_data.append(playtest.new_sheep(true,true))
    for record in playtest.sheep_data: record.fed=true
    playtest.sheep_watered=true
    playtest.breed_sheep(0)
    playtest.sheep_data[0].birth_count=1
    playtest.sheep_data[0].pregnancy=1
    playtest.sheep_data[0].fed=true
    playtest.sheep_data[0].feed_credit=0
    check(playtest.sheep_reserved_places()==4,"Single lamb still reserves two")
    var birth_state: Dictionary=playtest.snapshot_state()
    check(playtest.restore_state(birth_state),"Pending singleton counts survive save")
    advance_day(playtest)
    check(playtest.pig_data.size()==3 and playtest.pig_reserved_places()==3,"Unused piglet slot released")
    check(playtest.sheep_data.size()==3 and playtest.sheep_reserved_places()==3,"Unused lamb slot released")
    playtest.queue_free()
    var annual_test = load(get_script().resource_path.get_base_dir().path_join("annual_economy.gd"))
    await annual_test.run(self)
    await process_frame
    await process_frame
    var orphan_nodes: int=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    check(orphan_nodes==0,"No orphan nodes after fixture cleanup")
    print("MEMORY_AUDIT orphan nodes after fixture cleanup: ",orphan_nodes)
    print("POULTRY_STAGE_1_TEST: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)
