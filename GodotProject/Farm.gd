extends Node2D
const GreenhillMap = preload("res://Content/Halfling/GreenhillMap.gd")
const LEGACY := 0
const HUMAN := 1
const HILLS := 2
const FARMS_MENU := 1810
const SELECT_FARM := 1811
const FARM_NAMES := ["Legacy farm","Human Farm","Halfling Hills"]
const MAP_IDS := [GreenhillMap.ID,"human:greenhill","halfling:hills"]
const RACE_IDS := [GreenhillMap.RACE_ID,"human:human",GreenhillMap.RACE_ID]
var profile := LEGACY
var ACTIVE_MAP: String=GreenhillMap.ID
var ACTIVE_RACE: String=GreenhillMap.RACE_ID
var farm_error := ""
var occupied_slots: Array[bool]=[false,false,false]
var slot_prefix := "user://greenhill"
const LivestockRules = preload("res://LivestockRules.gd")
const Buildings = preload("res://Content/Halfling/Buildings.gd")
const Recipes = preload("res://Content/Halfling/Recipes.gd")
const Production = preload("res://Systems/ProductionSystem.gd")
const FarmMenus = preload("res://UI/FarmMenus.gd")
const FarmHud = preload("res://UI/FarmHud.gd")
const FarmInput = preload("res://UI/FarmInput.gd")
const FarmLayout = preload("res://UI/FarmLayout.gd")
const CropCatalog = preload("res://Systems/CropCatalog.gd")
const SeasonSystem = preload("res://Systems/SeasonSystem.gd")
const WeatherSystem = preload("res://Systems/WeatherSystem.gd")
# Native Godot 4 farm prototype. World coordinates are isometric grid cells.
var player := GreenhillMap.PLAYER_START
var target := player
var plots: Array[Dictionary] = []
var trees := [Vector2(.3,1.1),Vector2(1.2,.4),Vector2(3.5,.4),Vector2(8.7,.3),Vector2(10.4,1.8),Vector2(10.5,4.7),Vector2(10,8.5),Vector2(7.8,10.2),Vector2(1,9.5),Vector2(.4,6.6)]
var grass: Array[Vector2] = []
var day := 1
# The first day is sunny for the tutorial. Later weather is rolled once at dawn.
var weather := WeatherSystem.SUNNY
# Cosmetic daylight cycle; sleeping remains available at any time.
const EVENING_AT := SeasonSystem.EVENING_AT
const NIGHT_AT := SeasonSystem.NIGHT_AT
var day_elapsed := 0.0
const CAMERA_NAMES := ["Classic","Straight","Closer","Top"]
var camera_mode := 1
var fertile_laid_today := false
var flock_audio: AudioStreamPlayer
var cluck_sound: AudioStreamWAV
var chick_sound: AudioStreamWAV
var next_flock_sound := 5.0
var gold := 20
const START_WHEAT_SEEDS := 12
const START_FEED := 100
var pumpkin_vertical := false
const WHEAT_SEED_PRICE := CropCatalog.WHEAT_SEED_PRICE
const CARROT_GROWTH := CropCatalog.CARROT_GROWTH
const CARROT_YIELD := CropCatalog.CARROT_YIELD
const FERTILIZED_CARROT_YIELD := CropCatalog.FERTILIZED_CARROT_YIELD
const WHEAT_GROWTH := CropCatalog.WHEAT_GROWTH
const WHEAT_YIELD := CropCatalog.WHEAT_YIELD
const WHEAT_PRICE := CropCatalog.WHEAT_PRICE
const FEED_PER_WHEAT := Recipes.FEED_PER_WHEAT
const MILL_SERVICE := 839
const MILL_MENU := 206
const SOW_MENU := 207
var selected_crop := "carrot"
var work_crop := "carrot"
var harvest_feedback := ""
var harvest_feedback_plot := -1
var harvest_feedback_until := 0.0
const PIG_PEN_MENU := 208
const SELL_PIGS_MENU := 209
const PIG_MENU_BASE := 300
const PIG_CAPACITY := 20
const PIG_CAPACITIES := LivestockRules.SPECIES.pig.capacity
const PIG_PEN_PRICES := Buildings.PIG_PEN_PRICES
const PIG_FEED_PRICES := Buildings.PIG_FEED_PRICES
const PIG_FEED_CAPACITIES := [0,48,112]
const PIG_PREGNANCY := LivestockRules.SPECIES.pig.gestation
const PIG_RECOVERY := LivestockRules.SPECIES.pig.recovery
const PIG_BREED_MENU := 210
const PIG_FEED_MENU := 211
const PIG_PRODUCTS_MENU := 212
const TRUFFLE_PRICE := 20
var pig_pen_level := 1
var pig_feeder_level := 1
var manure_ready := 0
var truffles_ready := 0
var pig_birth_notice := ""
var pig_audio: AudioStreamPlayer
var pig_grunt: AudioStreamWAV
var pig_squeal: AudioStreamWAV
var next_pig_sound := 0.0
const PIGLET_PRICE := LivestockRules.SPECIES.pig.young_buy
const PIGLET_SELL := LivestockRules.SPECIES.pig.young_sell
const PIG_SELL := LivestockRules.SPECIES.pig.female_sell
const PIG_GROWTH := LivestockRules.SPECIES.pig.growth
const PIG_RATION := LivestockRules.SPECIES.pig.adult_ration
const PIG_PEN_POSITION := Vector2(-3.8,13.0)
var pig_data: Array[Dictionary] = []
var ordered_pigs := 0
var ordered_male_chicks := 0
var ordered_male_piglets := 0
var ordered_sows := 0
var ordered_boars := 0
const ADULT_PIG_PRICE := LivestockRules.SPECIES.pig.female_buy
var pig_feed_reserve := 0
var pig_watered := false
const MAP_MIN := GreenhillMap.MAP_MIN
const MAP_MAX := GreenhillMap.MAP_MAX
const MAP_SIZE := MAP_MAX-MAP_MIN
const STATIONS := [Vector2(-3.32,5.04),Vector2(-1.32,4.94),Vector2(2.3,4.25),Vector2(8.1,8.85),Vector2(7.0,9.25),Vector2(9.8,9.25)]
const STATION_NAMES := ["Trading Post","Shipping Station","Home","Chicken Coop","Feed","Water"]
var eggs := 0
var old_hills_quotes:Dictionary={}
var dairy_species:String:
	get: return "goat" if profile==HILLS else "cow"
var fleece_species:String:
	get: return "curly" if profile==HILLS else "sheep"
var fleece_tool_price:int:
	get: return LivestockRules.SPECIES[fleece_species].tool_price
var legacy_shipment_quote := false
var legacy_carrot_orders := 0
var shipping_eggs := 0
var cash_due := 0
var nest_eggs := 0
var fertile_eggs := 0
const EGG_NAMES := ["Regular","Good","High quality","Excellent"]
const EGG_PRICES := [4,5,6,8]
const EGG_SCALES := [1.0,1.15,1.30,1.45]
var nest_records: Array[Dictionary] = []
var egg_stock: Array[int] = [0,0,0,0]
var egg_shipping: Array[int] = [0,0,0,0]
var incubation_quality: Array[int] = []
const SHIP_EGGS_MENU := 205
const ROOSTER_MENU_BASE := 150
var incubating: Array[int] = []
var incubating_hen_ids: Array[int] = []
var incubating_male: Array[bool] = []
var chick_ages: Array[int] = [0,0]
var chick_male: Array[bool] = []
var hens := 4
var rooster_count := 1
const COOP_CAPACITIES := LivestockRules.POULTRY.capacity
const INCUBATION_CAPACITIES := LivestockRules.POULTRY.incubation_capacity
const COOP_PRICES := Buildings.COOP_PRICES
const FEEDER_PRICES := Buildings.FEEDER_PRICES
const FEEDER_CAPACITIES := [0,24,56]
var coop_level := 1
var feeder_level := 1
var stored_feed := 0
const SELL_MENU := 200
const SELL_HENS := 201
const SELL_CHICKS := 202
const SELL_ROOSTERS := 203
const ORDER_BIRDS := 204
const ORDER_SEEDS_MENU := 213
const ORDER_SUPPLIES_MENU := 214
const ORDER_DELIVERIES_MENU := 215
const ORDER_SUMMARY_MENU := 216
const SHIP_ADD_MENU := 217
const SHIP_REMOVE_MENU := 218
const SHIP_REMOVE_EGGS_MENU := 219
const ORDER_CANCEL_MENU := 220
const PIG_WATER_MENU := 221
const ANIMAL_LIST_MENU := 222
const ANIMAL_GROUP_MENU := 223
const COOP_PRODUCTS_MENU := 224
var animal_group := 0
var animal_parent := 3
var called_id := -1
var call_until := 0.0
var call_kind := -1
var call_target := Vector2.ZERO
const ORDER_NAMES := ["Carrot seeds","Wheat seeds","Feed","Hens","Female chicks","Roosters","Female piglets","Male chicks","Male piglets","Sows","Boars","Pig medicine","Poultry medicine","Carrots","Wheat","Female calf","Male calf","Cow","Bull","Cow medicine","Female lamb","Male lamb","Ewe","Ram","Sheep medicine","Potato seeds","Cabbage seeds","Cucumber seeds","Strawberry seeds","Tomato seeds","Pumpkin seeds","Onion seeds","Radish seeds"]
const ORDER_PRICES := [2,3,2,30,9,28,30,9,30,120,120,30,15,7,3,250,250,500,450,50,150,150,300,250,30,5,7,18,18,15,20,4,2]
const OLD_ORDER_PRICES := {"3":24,"5":20,"14":4}
var legacy_orders := {"3":0,"5":0,"14":0}
const BIRD_SALE_PRICES := LivestockRules.POULTRY.sell
# Per-slot introduction. Zero also means an older game which already has its supplies.
enum Welcome { COMPLETE, ARRIVING, GREETING, SUPPLIES }
var welcome_step := 0
const PonyCare=preload("res://Systems/PonyCare.gd")
var pony_state:Dictionary={}
var pony_cart:=false
const Riding=preload("res://Systems/Riding.gd")
var saddle:=false
var riding:=false
var pony_at:=Vector2.INF
var naming_pony:=false
const STARTER_GIFT := {"seeds":6,"wheat_seeds":6,"feed":14}
var merchant_day := 0
var merchant_pending := false
const MERCHANT_ARRIVAL := 8.0
const CARROT_BUY_PRICE := 7
const WHEAT_BUY_PRICE := 3
const FLOUR_PRICE := 3
const MILL_QUEUE_LIMIT := Recipes.QUEUE_LIMIT
const ORDER_PRODUCE_MENU := 254
const SHIP_SUMMARY_MENU := 255
const CANCEL_ANIMAL_SALE_BASE := 900
var mill_queue: Array[Dictionary]=[]
var mill_kind := 0
var sale_page := 0
const CHICK_MENU_BASE := 100
const CHICK_SELL_PRICE := LivestockRules.POULTRY.sell[1]
var fed_chicks := 0
var fed_roosters := 0
var ordered_hens := 0
var ordered_chicks := 0
var ordered_roosters := 0
var crow_until := 0.0
var crow_audio: AudioStreamPlayer
var fed := 0
var watered := false
var hen_data: Array[Dictionary] = []
var chick_data: Array[Dictionary] = []
var rooster_data: Array[Dictionary] = []
var next_bird_id := 1
var rename_dialog: AcceptDialog
var rename_field: LineEdit
var rename_bird: Dictionary = {}
var pet_kind := 0
var pet_actor_id := -1
var pet_fx := -1
var pet_until := 0.0
var feeding_requested := false
var drunk_hens := 0
var drunk_chicks := 0
var drunk_roosters := 0
var pending_station := -1
var menu := -1
var menu_animal_id := -1
var ledger_back_tab := 0
var quantity := 1
var quantity_all := false
var menu_keys:=preload("res://UI/MenuKeys.gd").new()
var menu_buttons: Array[Dictionary] = []
var menu_content_page := 0
var menu_content_pages := 1
var menu_ui := 1.0
const TITLE_MENU := 225
const SETTINGS_MENU := 226
const NEW_GAME_MENU := 227
const HELP_MENU := 228
const SAVE_PATH := "user://greenhill.save"
const SANDBOX_SAVE_PATH := "user://greenhill-full-farm.save"
const FullFarm = preload("res://Systems/FullFarm.gd")
const SAVE_SCHEMA := 24
const Products=preload("res://Systems/StockProducts.gd")
const Care=preload("res://Systems/WaterCare.gd")
var pond_open_day:=0
var bucket_level:=1
var poured:=[0,0,0,0,0,0]
var bucket_water:=0
var water_times:Array[float]=[-2.0,-2.0,-2.0,-2.0,-2.0,-2.0]
const Orchard=preload("res://Content/Halfling/Orchard.gd")
var orchard_level:=0
const OrchardState=preload("res://Systems/OrchardState.gd")
var orchard_plants:Dictionary={}
var orchard_selected: String=""
var orchard_work_slot:Dictionary={}
const SAVE_FIELDS := ["orchard_level","orchard_plants","old_hills_quotes","bucket_level","poured","riding","saddle","pony_state","pony_cart","welcome_step","pond_open_day","bucket_water","water_times","home_layout","legacy_orders","resource_chest","sheep_level","sheep_feeder_level","sheep_feed_reserve","sheep_manure_ready","wool","shipping_wool","sheep_medicine","ordered_sheep_medicine","delivered_sheep_medicine","ordered_female_lambs","ordered_male_lambs","ordered_ewes","ordered_rams","sheep_watered","shears","sheep_data","cow_level","cow_feeder_level","cow_feed_reserve","cow_manure_ready","milk","shipping_milk","cow_medicine","ordered_cow_medicine","delivered_cow_medicine","ordered_female_calves","ordered_male_calves","ordered_cows","ordered_bulls","cow_watered","milk_pail","cow_data","construction_jobs","merchant_pending","mill_queue","flour","shipping_flour","mill_flour_ready","mill_kind","ordered_carrots","ordered_wheat","delivered_carrots","delivered_wheat","daily_care_unlocked","pig_medicine","poultry_medicine","ordered_pig_medicine","ordered_poultry_medicine","delivered_pig_medicine","delivered_poultry_medicine","incubating_hen_ids","ordered_male_chicks","ordered_male_piglets","ordered_sows","ordered_boars","hoe_level","watering_level","sickle_level","axe_level","pick_level","wood","stone","fiber","cellar_built","progression","coop_built","pen_built","mill_built","house_level","land_level","tool_level","construction_kind","construction_days","mill_pending","mill_seconds","pantry_carrots","pantry_wheat","pantry_feed","pantry_seeds","bag_level","cellar_carrots","cellar_wheat","mill_ready","day","camera_mode","gold","seeds","wheat_seeds","wheat","ordered_wheat_seeds","delivered_wheat_seeds","shipping_wheat","pig_pen_level","pig_feeder_level","manure","manure_ready","truffles","truffles_ready","shipping_truffles","ordered_pigs","pig_feed_reserve","carrots","eggs","feed","ordered_seeds","ordered_feed","delivered_seeds","delivered_feed","shipping_carrots","shipping_eggs","cash_due","nest_eggs","fertile_eggs","hens","rooster_count","coop_level","feeder_level","stored_feed","merchant_day","fed_chicks","fed_roosters","ordered_hens","ordered_chicks","ordered_roosters","fed","next_bird_id","drunk_hens","drunk_chicks","drunk_roosters","mode","relief_day","graphics_quality","sound_level","fertile_laid_today","pig_watered","watered","feeding_requested","plots","pig_data","nest_records","egg_stock","egg_shipping","incubation_quality","incubating","incubating_male","chick_ages","chick_male","hen_data","chick_data","rooster_data","player","day_elapsed","selected_crop","potato_seeds","cabbage_seeds","potatoes","cabbages","ordered_potato_seeds","ordered_cabbage_seeds","delivered_potato_seeds","delivered_cabbage_seeds","shipping_potatoes","shipping_cabbages","cucumber_seeds","cucumbers","ordered_cucumber_seeds","delivered_cucumber_seeds","shipping_cucumbers","strawberry_seeds","strawberries","ordered_strawberry_seeds","delivered_strawberry_seeds","shipping_strawberries","tomato_seeds","tomatoes","ordered_tomato_seeds","delivered_tomato_seeds","shipping_tomatoes","pumpkin_seeds","pumpkins","ordered_pumpkin_seeds","delivered_pumpkin_seeds","shipping_pumpkins","pumpkin_vertical","weather","cellar_potatoes","cellar_cabbages","cellar_cucumbers","cellar_strawberries","cellar_tomatoes","cellar_pumpkins","legacy_shipment_quote","legacy_carrot_orders"]
const SAVE_INT_FIELDS := ["sheep_level","sheep_feeder_level","sheep_feed_reserve","sheep_manure_ready","wool","shipping_wool","sheep_medicine","ordered_sheep_medicine","delivered_sheep_medicine","ordered_female_lambs","ordered_male_lambs","ordered_ewes","ordered_rams","cow_level","cow_feeder_level","cow_feed_reserve","cow_manure_ready","milk","shipping_milk","cow_medicine","ordered_cow_medicine","delivered_cow_medicine","ordered_female_calves","ordered_male_calves","ordered_cows","ordered_bulls","flour","shipping_flour","mill_flour_ready","mill_kind","ordered_carrots","ordered_wheat","delivered_carrots","delivered_wheat","pig_medicine","poultry_medicine","ordered_pig_medicine","ordered_poultry_medicine","delivered_pig_medicine","delivered_poultry_medicine","ordered_male_chicks","ordered_male_piglets","ordered_sows","ordered_boars","hoe_level","watering_level","sickle_level","axe_level","pick_level","wood","stone","fiber","house_level","land_level","tool_level","construction_kind","construction_days","mill_pending","pantry_carrots","pantry_wheat","pantry_feed","pantry_seeds","bag_level","cellar_carrots","cellar_wheat","mill_ready","day","camera_mode","gold","seeds","wheat_seeds","wheat","ordered_wheat_seeds","delivered_wheat_seeds","shipping_wheat","pig_pen_level","pig_feeder_level","manure","manure_ready","truffles","truffles_ready","shipping_truffles","ordered_pigs","pig_feed_reserve","carrots","eggs","feed","ordered_seeds","ordered_feed","delivered_seeds","delivered_feed","shipping_carrots","shipping_eggs","cash_due","nest_eggs","fertile_eggs","hens","rooster_count","coop_level","feeder_level","stored_feed","merchant_day","fed_chicks","fed_roosters","ordered_hens","ordered_chicks","ordered_roosters","fed","next_bird_id","drunk_hens","drunk_chicks","drunk_roosters","mode","relief_day","graphics_quality","sound_level","potato_seeds","cabbage_seeds","potatoes","cabbages","ordered_potato_seeds","ordered_cabbage_seeds","delivered_potato_seeds","delivered_cabbage_seeds","shipping_potatoes","shipping_cabbages","cucumber_seeds","cucumbers","ordered_cucumber_seeds","delivered_cucumber_seeds","shipping_cucumbers","strawberry_seeds","strawberries","ordered_strawberry_seeds","delivered_strawberry_seeds","shipping_strawberries","tomato_seeds","tomatoes","ordered_tomato_seeds","delivered_tomato_seeds","shipping_tomatoes","pumpkin_seeds","pumpkins","ordered_pumpkin_seeds","delivered_pumpkin_seeds","shipping_pumpkins","weather","cellar_potatoes","cellar_cabbages","cellar_cucumbers","cellar_strawberries","cellar_tomatoes","cellar_pumpkins","legacy_carrot_orders"]
const SAVE_ARRAY_FIELDS := ["poured","water_times","sheep_data","cow_data","construction_jobs","mill_queue","incubating_hen_ids","plots","pig_data","nest_records","egg_stock","egg_shipping","incubation_quality","incubating","incubating_male","chick_ages","chick_male","hen_data","chick_data","rooster_data"]
# New-farm progression. Existing saves retain their purchased infrastructure.
const BUILD_MENU := 246
const TOOLS_MENU := 247
const PANTRY_MENU := 248
const LAND_MENU := 249
const FIELD_TOOLS_MENU := 250
const CELLAR_MENU := 251
const BAG_UPGRADE_MENU := 252
const DAILY_CARE_MENU := 253
const RESOURCE_CHEST_MENU := 258
const RESOURCE_KEYS := ["wood","stone","fiber","manure","pig_medicine","poultry_medicine","cow_medicine","sheep_medicine"]
const RESOURCE_LABELS := ["Wood","Stone","Plant fiber","Fertilizer","Pig medicine","Poultry medicine","Cow medicine","Sheep medicine"]
const RESOURCE_ICONS := ["wood","stone","fiber","manure","medicine","medicine","medicine","medicine"]
var resource_chest: Dictionary:
	get: return stock.locations.resource_chest
	set(value):
		for key in RESOURCE_KEYS: stock.locations.resource_chest[key] = value.get(key, 0)
var order_animal_group := -1
const SHEEP_KIND := 5
const SHEEP_LEDGER := 257
const SHEEP_MENU_BASE := 450
const SHEEP_SITE := Vector2(20,23)
const SHEEP_LEDGER_AT := Vector2(20,26.7)
const SHEEP_FEED_PRICES := Buildings.SHEEP_FEED_PRICES
const SHEEP_FEED_CAPS := [0,36,84]
var sheep_level := 0
var sheep_feeder_level := 1
var sheep_feed_reserve := 0
var sheep_manure_ready := 0
var ordered_female_lambs := 0
var ordered_male_lambs := 0
var ordered_ewes := 0
var ordered_rams := 0
var sheep_watered := false
var shears := false
var sheep_data: Array[Dictionary]=[]
var sheep_news := ""
const COW_KIND := 4
const COW_LEDGER := 256
const COW_MENU_BASE := 400
const COW_SITE := Vector2(20,12)
const COW_LEDGER_AT := Vector2(20,15.7)
const COW_FEED_PRICES := Buildings.COW_FEED_PRICES
const COW_FEED_CAPS := [0,48,112]
var cow_level := 0
var cow_feeder_level := 1
var cow_feed_reserve := 0
var cow_manure_ready := 0
var ordered_female_calves := 0
var ordered_male_calves := 0
var ordered_cows := 0
var ordered_bulls := 0
var cow_watered := false
var milk_pail := false
var cow_data: Array[Dictionary]=[]
var cow_news := ""
const DAILY_CARE_PRICE := 100
const PIG_MEDICINE_PRICE := LivestockRules.SPECIES.pig.medicine_price
const POULTRY_MEDICINE_PRICE := LivestockRules.POULTRY.medicine_price
const ILLNESS_CHANCE := LivestockRules.ILLNESS_CHANCE
const TREATMENT_DAYS := LivestockRules.TREATMENT_DAYS
var daily_care_unlocked := false
# Headless regression fixtures use explicit rolls; live games use random dawn rolls.
var illness_rolls_enabled := true
const CELLAR_POSITION := Vector2(-5.65,5.1)
const BAG_CAPS := [12,24,36,48]
const BAG_PRICES := [100,300,700]
const STACK_SIZE := 20
const CELLAR_CAP := 200
const CELLAR_KEYS := ["carrots","wheat","potatoes","cabbages","cucumbers","strawberries","tomatoes","pumpkins","onions","radishes"]
const CELLAR_ICONS := ["carrot","wheat","potato","cabbage","cucumber","strawberry","tomato","pumpkin","onion","radish"]
const CELLAR_STORE_BASE := 1640
const CELLAR_TAKE_BASE := 1650
var bag_level := 1
var cellar_built := false
const HOE_MODE := 5
const AXE_MODE := 6
const PICK_MODE := 7
const HARVEST_MODE := 8
const BUILD_NAMES := Buildings.NAMES
const HOUSE_NAMES := ["Little burrow","Cozy burrow","Spacious burrow","Hillside estate"]
const HOUSE_PRICES := Buildings.HOUSE_PRICES
const HOUSE_DAYS := Buildings.HOUSE_DAYS
const LAND_COUNTS := [6,12,24]
const TOOL_KEYS := ["hoe_level","watering_level","sickle_level","axe_level","pick_level","bucket_level"]
const TOOL_NAMES := ["Hoe","Watering can","Sickle","Axe","Pickaxe","Water bucket"]
const TOOL_ICONS := ["hoe","can","sickle","axe","pickaxe","water"]
const TOOL_PRICES := [[90,250],[100,250],[120,300],[150,350],[150,350],[100,250]]
const SMITH_MENU := 1923
const BUCKET_UPGRADE := 1922
const TOOL_UPGRADE_BASE := 799
const STARTER_PLOTS := 12
const WEED_DELAY := 3
const WEED_INTERVAL := 20
const PANTRY_CAPS := [0,100,250,500]
var progression := false
var coop_built := true
var pen_built := true
var mill_built := true
var house_level := 1
var land_level := 2
var tool_level := 1 # Legacy save migration only.
var hoe_level := 1
var watering_level := 1
var sickle_level := 1
var axe_level := 1
var pick_level := 1
var construction_kind := 0 # Compatibility mirror of first job.
var construction_days := 0
const MAX_BUILDS := Buildings.MAX_CREWS
var construction_jobs: Array[Dictionary]=[]
var mill_pending := 0
var mill_seconds := 0.0
var relief_day := 0
var graphics_quality := 1
var sound_level := 100
var initial_state: Dictionary={}
var save_available := false
var session_active := false
var save_enabled := false
var reset_save_history := false
var hud_refresh_left := 0.0
var care_refresh_left := 0.0
var hud_pet_counts := {}
var hud_care_count := -1

var save_tick := 0.0
var first_backup_left := 0.0
var save_status := ""
var save_blocked := ""
# Runtime only, one entry per backup suffix across all farms.
var backup_payloads:Dictionary={}
const LivestockPanel = preload("res://UI/LivestockPanel.gd")
const CozyStyle = preload("res://UI/CozyStyle.gd")
var husbandry_tab := 0
var livestock_filter := 0
var livestock_return_parent := -1
var livestock_return_filter := 0
var livestock_return_page := 0
var menu_touch_id := -99
var menu_touch_start := Vector2.ZERO
var menu_touch_index := -1
var menu_touch_action := 0
var menu_touch_has_action := false
const ShopCards = preload("res://UI/ShopCards.gd")
var shop_panel: ShopCards
var notice_left := 0.0
var menu_scroll_drag := false
var menu_scroll_start := 0.0
var menu_touch_moved := false
var pet_call_parent := -1
var menu_styles: Dictionary={}
var menu_refresh_left := 0.0
const COZY_CREAM := Color("#EDE4CF")
const COZY_INK := Color("#65543D")
const COZY_WOOD := Color("#697F47")
const COZY_EDGE := Color("#C7BDA5")
const COZY_LIGHT := Color("#FFF9EC")
const COZY_GREEN := Color("#D6E1BD")
const PET_CALL_BASE := 500
const PET_CALL_NEXT := 245
const PET_LIST_TAB := 3
var sandbox_mode := OS.has_feature("full_farm")
var save_path := SANDBOX_SAVE_PATH if sandbox_mode else SAVE_PATH
const PET_MODE := 4
const BAG_SLOT := 5
const TOOL_SLOTS := 6
const PET_RANGE := 1.3
var mode := 0
var pending := -1
var pending_mode := 0
var joy := Vector2.ZERO
var joy_origin := Vector2.ZERO
var finger := -99
var walking := false
var facing := Vector2.DOWN
var walk_phase := 0.0
const PLOT_USE_RANGE := 2.0
const NO_USE_FINGER := -99
var use_finger := NO_USE_FINGER
var work_index := -1
var work_tool := -1
var work_elapsed := 0.0
var work_duration := 1.0
var work_applied := false
var work_position := Vector2.ZERO
var clock := 0.0
var notice := "":
	set(value):
		notice=value
		notice_left=0.0 if value.is_empty() else (2.5 if value in ["Welcome back!","Welcome to Greenhill Farm!"] else clampf(2.5+value.length()*0.045,3.0,8.0))
var view_scale := 1.0
var offset := Vector2.ZERO
var screen := Vector2(960,650)
var ui := 1.0
var font: Font
var icon_textures: Dictionary = {}
const ICON_ART := {
	"sheep": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><g fill=\"#f3e7d2\" stroke=\"#b3a68e\"><circle cx=\"8\" cy=\"12\" r=\"6\"/><circle cx=\"15\" cy=\"8\" r=\"6\"/><circle cx=\"23\" cy=\"12\" r=\"6\"/><circle cx=\"8\" cy=\"21\" r=\"6\"/><circle cx=\"24\" cy=\"21\" r=\"6\"/></g><ellipse cx=\"16\" cy=\"18\" rx=\"8\" ry=\"10\" fill=\"#9c8b72\"/><circle cx=\"12\" cy=\"16\" r=\"1.5\" fill=\"#342d25\"/><circle cx=\"20\" cy=\"16\" r=\"1.5\" fill=\"#342d25\"/><path d=\"M13 23q3 2 6 0\" fill=\"none\" stroke=\"#55473a\"/></svg>",
	"wool": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><g fill=\"#f1e6d2\" stroke=\"#b8ab92\"><circle cx=\"9\" cy=\"12\" r=\"6\"/><circle cx=\"17\" cy=\"9\" r=\"6\"/><circle cx=\"24\" cy=\"14\" r=\"6\"/><circle cx=\"23\" cy=\"23\" r=\"6\"/><circle cx=\"12\" cy=\"24\" r=\"7\"/><circle cx=\"16\" cy=\"17\" r=\"7\"/></g></svg>",
	"shears": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M13 18L4 3L17 14L28 3L19 19\" fill=\"#a5aeaa\" stroke=\"#66726c\" stroke-width=\"1.4\"/><circle cx=\"16\" cy=\"17\" r=\"2\" fill=\"#6e766d\"/><ellipse cx=\"10\" cy=\"24\" rx=\"5\" ry=\"6\" fill=\"none\" stroke=\"#9e6841\" stroke-width=\"3\"/><ellipse cx=\"22\" cy=\"24\" rx=\"5\" ry=\"6\" fill=\"none\" stroke=\"#9e6841\" stroke-width=\"3\"/></svg>",
	"cow": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M7 10L3 5L2 12M25 10L29 5L30 12\" fill=\"#c6a674\" stroke=\"#634c37\"/><ellipse cx=\"16\" cy=\"17\" rx=\"11\" ry=\"12\" fill=\"#f3e5c7\" stroke=\"#795b41\"/><path d=\"M6 12Q8 5 15 7L13 18L6 19Z\" fill=\"#815639\"/><circle cx=\"11\" cy=\"15\" r=\"1.5\" fill=\"#33291f\"/><circle cx=\"21\" cy=\"15\" r=\"1.5\" fill=\"#33291f\"/><ellipse cx=\"16\" cy=\"24\" rx=\"9\" ry=\"5\" fill=\"#d5a28d\"/><circle cx=\"12\" cy=\"24\" r=\"1\" fill=\"#805d50\"/><circle cx=\"20\" cy=\"24\" r=\"1\" fill=\"#805d50\"/></svg>",
	"milk": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M12 3h8v6l4 5v13q0 3-3 3H11q-3 0-3-3V14l4-5Z\" fill=\"#f5eee0\" stroke=\"#849ba1\"/><rect x=\"11\" y=\"3\" width=\"10\" height=\"5\" rx=\"1\" fill=\"#739eaa\"/><path d=\"M9 17h14v8H9Z\" fill=\"#b9d1d1\"/></svg>",
	"milk_pail": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M7 12Q7 -1 16 2Q25 -1 25 12\" fill=\"none\" stroke=\"#746651\" stroke-width=\"2\"/><path d=\"M5 11h22l-3 18H8Z\" fill=\"#9ea8a3\" stroke=\"#667671\"/><ellipse cx=\"16\" cy=\"11\" rx=\"11\" ry=\"4\" fill=\"#edf1e8\" stroke=\"#667671\"/><path d=\"M10 15l2 11\" stroke=\"#e5e8dc\" stroke-width=\"2\"/></svg>",
	"flour": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 4h12l-3 6q9 6 9 15 0 4-5 4H9q-5 0-5-4 0-9 9-15Z\" fill=\"#efe0b8\" stroke=\"#997c51\"/><path d=\"M11 10h10\" stroke=\"#a58048\" stroke-width=\"2\"/><path d=\"M16 15v10m0-7-4-3m4 6 4-3\" stroke=\"#bc9b54\" stroke-width=\"1.5\" fill=\"none\"/></svg>",
	"medicine": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"7\" y=\"9\" width=\"18\" height=\"20\" rx=\"4\" fill=\"#e1d3ac\" stroke=\"#75553c\"/><rect x=\"9\" y=\"3\" width=\"14\" height=\"7\" rx=\"2\" fill=\"#946d4d\" stroke=\"#67472f\"/><rect x=\"9\" y=\"14\" width=\"14\" height=\"11\" rx=\"2\" fill=\"#fff5df\"/><path d=\"M16 16v7m-3.5-3.5h7\" stroke=\"#bb514b\" stroke-width=\"2.8\" stroke-linecap=\"round\"/></svg>",
	"sick": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><circle cx=\"16\" cy=\"16\" r=\"14\" fill=\"#fff0d6\" stroke=\"#a44d43\" stroke-width=\"2\"/><path d=\"M14 7a2 2 0 0 1 4 0v12a5 5 0 1 1-4 0Z\" fill=\"#f3b4a1\" stroke=\"#a44d43\" stroke-width=\"1.5\"/><path d=\"M16 12v11\" stroke=\"#b94f45\" stroke-width=\"3\" stroke-linecap=\"round\"/></svg>",
	"wood": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M5 19L19 5Q25 3 28 11L14 26Z\" fill=\"#9e6840\" stroke=\"#67472f\"/><ellipse cx=\"9\" cy=\"23\" rx=\"6\" ry=\"5\" fill=\"#d7ae79\" stroke=\"#67472f\"/><path d=\"M8 21q5 1 1 4M13 18L25 7\" fill=\"none\" stroke=\"#96663e\" stroke-width=\"1.5\"/></svg>",
	"fiber": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M15 27Q4 14 6 3M15 27Q11 12 16 4M15 27Q25 15 27 5M15 27Q22 12 21 3\" fill=\"none\" stroke=\"#6b9749\" stroke-width=\"3\" stroke-linecap=\"round\"/><path d=\"M9 21L21 23\" stroke=\"#bb8b51\" stroke-width=\"3\"/></svg>",
	"cellar": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M2 27Q2 6 16 6Q30 6 30 27Z\" fill=\"#8eaf62\" stroke=\"#45643c\"/><path d=\"M6 27V18Q6 10 16 10Q26 10 26 18V27Z\" fill=\"#b7a181\" stroke=\"#795436\"/><path d=\"M10 27V18Q10 14 16 14Q22 14 22 18V27Z\" fill=\"#98633b\" stroke=\"#60452f\"/><path d=\"M16 15V27M13 21H14M18 21H19\" stroke=\"#e2bc75\" stroke-width=\"1.5\"/></svg>",
	"hoe": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M7 28L23 7\" stroke=\"#67472f\" stroke-width=\"5\" stroke-linecap=\"round\"/><path d=\"M7 28L23 7\" stroke=\"#c79b61\" stroke-width=\"3\" stroke-linecap=\"round\"/><path d=\"M17 3L29 12L25 17L13 8Z\" fill=\"#9ea9a3\" stroke=\"#485e56\" stroke-width=\"1.5\"/></svg>",
	"axe": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M9 29L22 7\" stroke=\"#67472f\" stroke-width=\"5\" stroke-linecap=\"round\"/><path d=\"M9 29L22 7\" stroke=\"#c79b61\" stroke-width=\"3\" stroke-linecap=\"round\"/><path d=\"M19 4L29 7L31 16Q24 20 17 13L15 10Z\" fill=\"#aebbb5\" stroke=\"#485e56\" stroke-width=\"1.5\"/><path d=\"M29 7L31 16\" stroke=\"#eef3df\" stroke-width=\"2\"/></svg>",
	"pickaxe": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M15 29L17 8\" stroke=\"#67472f\" stroke-width=\"5\" stroke-linecap=\"round\"/><path d=\"M15 29L17 8\" stroke=\"#c79b61\" stroke-width=\"3\" stroke-linecap=\"round\"/><path d=\"M2 14Q6 1 17 3Q27 3 31 15L25 11L17 8L8 10Z\" fill=\"#a9b6ae\" stroke=\"#485e56\" stroke-width=\"1.5\"/></svg>",
	"sickle": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M9 29L17 19\" stroke=\"#67472f\" stroke-width=\"6\" stroke-linecap=\"round\"/><path d=\"M9 29L17 19\" stroke=\"#c79b61\" stroke-width=\"3\" stroke-linecap=\"round\"/><path d=\"M15 21Q33 22 29 7Q25 0 16 3Q26 6 24 13Q23 19 15 16Z\" fill=\"#b9c9c4\" stroke=\"#485e56\" stroke-width=\"1.5\"/></svg>",
	"home": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M2 26Q1 8 16 4Q30 8 30 26Z\" fill=\"#87ab59\" stroke=\"#45643c\" stroke-width=\"1.5\"/><path d=\"M5 26Q5 13 16 13Q27 13 27 26Z\" fill=\"#d4ab77\" stroke=\"#745438\"/><circle cx=\"16\" cy=\"21\" r=\"6\" fill=\"#527b4c\" stroke=\"#60452f\" stroke-width=\"1.5\"/><circle cx=\"19\" cy=\"21\" r=\"1\" fill=\"#f3d37e\"/><circle cx=\"8\" cy=\"20\" r=\"2\" fill=\"#ffdb8d\"/><circle cx=\"24\" cy=\"20\" r=\"2\" fill=\"#ffdb8d\"/></svg>",
	"coop": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M6 13H26V25H6Z\" fill=\"#c99a61\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M2 14L16 3L30 14Z\" fill=\"#a45d40\" stroke=\"#704530\" stroke-width=\"1.5\"/><path d=\"M12 25V17Q16 12 20 17V25Z\" fill=\"#65462e\"/><path d=\"M7 25V29M25 25V29M14 25L10 30H22L18 25\" stroke=\"#8c643d\" stroke-width=\"2\" fill=\"#d2a46d\"/></svg>",
	"pen": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"3\" y=\"12\" width=\"26\" height=\"13\" rx=\"2\" fill=\"#8fa85b\" stroke=\"#60452f\"/><path d=\"M3 16H29M3 23H29\" stroke=\"#d2a36a\" stroke-width=\"3\"/><path d=\"M5 9V28M16 9V28M27 9V28\" stroke=\"#795436\" stroke-width=\"3\" stroke-linecap=\"round\"/><path d=\"M7 13L14 17L7 21\" fill=\"none\" stroke=\"#b48551\" stroke-width=\"2\"/></svg>",
	"starter_pen": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M4 13L13 5L22 13Z\" fill=\"#b98f54\" stroke=\"#725239\"/><path d=\"M6 13V25H20V13\" fill=\"#d2b077\" stroke=\"#725239\"/><path d=\"M2 18L30 16M2 24L30 25M4 13L3 28M15 15L16 29M28 12L29 28\" stroke=\"#8b643d\" stroke-width=\"2.5\" stroke-linecap=\"round\"/></svg>",
	"land": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M2 12L15 5L30 12L17 27Z\" fill=\"#9b7249\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M7 10L21 23M12 7L26 18M6 17L20 9M12 22L26 12\" stroke=\"#dfb17a\" stroke-width=\"1.5\"/><path d=\"M2 12L15 5L30 12\" stroke=\"#87ab59\" stroke-width=\"3\" fill=\"none\"/></svg>",
	"hammer": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M7 28L20 12\" stroke=\"#67472f\" stroke-width=\"5\" stroke-linecap=\"round\"/><path d=\"M7 28L20 12\" stroke=\"#c79b61\" stroke-width=\"3\" stroke-linecap=\"round\"/><path d=\"M10 5L16 1L30 14L25 20Z\" fill=\"#9daaa4\" stroke=\"#485e56\" stroke-width=\"1.5\"/></svg>",
	"toolkit": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"3\" y=\"13\" width=\"26\" height=\"16\" rx=\"2\" fill=\"#b98753\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M10 13V8H22V13M3 18H29\" fill=\"none\" stroke=\"#60452f\" stroke-width=\"2\"/><path d=\"M15 20H19V24H15Z\" fill=\"#f0cd79\"/></svg>",
	"upgrade": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M5 16L16 4L27 16H21V28H11V16Z\" fill=\"#a4c579\" stroke=\"#45643c\" stroke-width=\"1.6\"/><path d=\"M16 7L23 14H19V25\" fill=\"none\" stroke=\"#dbeab4\" stroke-width=\"2\"/></svg>",
	"pantry": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"4\" y=\"3\" width=\"24\" height=\"26\" rx=\"2\" fill=\"#b88754\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M7 14H25M7 24H25\" stroke=\"#68482f\" stroke-width=\"2\"/><rect x=\"8\" y=\"6\" width=\"7\" height=\"7\" rx=\"2\" fill=\"#e69a4f\"/><rect x=\"18\" y=\"7\" width=\"6\" height=\"6\" rx=\"2\" fill=\"#8db579\"/><path d=\"M10 18H22V23H10Z\" fill=\"#e3c28b\"/></svg>",
	"rooster": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M12 19Q2 18 2 7Q11 6 15 17Q4 7 11 2Q19 7 19 17\" fill=\"#557b60\" stroke=\"#3a5746\" stroke-width=\"1.3\"/><ellipse cx=\"17\" cy=\"21\" rx=\"10\" ry=\"7\" fill=\"#b27c47\" stroke=\"#60452f\"/><circle cx=\"24\" cy=\"12\" r=\"6\" fill=\"#e2b365\" stroke=\"#60452f\"/><path d=\"M19 7L19 2L23 5L26 1L29 7Z\" fill=\"#d65b47\" stroke=\"#874438\"/><path d=\"M28 11L32 14L28 16Z\" fill=\"#eab253\"/><circle cx=\"25\" cy=\"11\" r=\"1.1\" fill=\"#402c25\"/><path d=\"M14 27V30M21 27V30\" stroke=\"#b78344\" stroke-width=\"2\"/></svg>",
	"feeder": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M4 14H28L25 26H7Z\" fill=\"#b88754\" stroke=\"#60452f\" stroke-width=\"1.5\"/><ellipse cx=\"16\" cy=\"14\" rx=\"12\" ry=\"4\" fill=\"#795638\" stroke=\"#60452f\"/><g fill=\"#e5c27b\"><ellipse cx=\"9\" cy=\"13\" rx=\"3\" ry=\"1.5\"/><ellipse cx=\"17\" cy=\"15\" rx=\"3\" ry=\"1.5\"/><ellipse cx=\"23\" cy=\"12\" rx=\"3\" ry=\"1.5\"/></g></svg>",
	"trough": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M3 13H29L26 26H6Z\" fill=\"#b88754\" stroke=\"#60452f\" stroke-width=\"1.5\"/><ellipse cx=\"16\" cy=\"13\" rx=\"13\" ry=\"5\" fill=\"#79c0d0\" stroke=\"#456f80\"/><path d=\"M9 12Q13 10 18 12\" stroke=\"#dbf2ee\" stroke-width=\"1.5\" fill=\"none\"/></svg>",
	"settings": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M13 2H19L20 6L24 8L28 7L31 12L28 16L29 20L30 23L25 28L21 26L18 30H12L10 26L6 27L2 22L4 18L3 14L1 11L5 6L9 8L12 6Z\" fill=\"#a9b6ae\" stroke=\"#485e56\" stroke-width=\"1.3\"/><circle cx=\"16\" cy=\"16\" r=\"6\" fill=\"#455b4d\" stroke=\"#d5ddc8\"/></svg>",
	"sound": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M3 12H9L17 5V27L9 20H3Z\" fill=\"#d3a66d\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M21 10Q28 16 21 22M25 5Q36 16 25 27\" fill=\"none\" stroke=\"#e8d5a5\" stroke-width=\"2\" stroke-linecap=\"round\"/></svg>",
	"book": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M2 5Q9 2 16 7Q23 2 30 5V27Q23 24 16 29Q9 24 2 27Z\" fill=\"#f2dfb6\" stroke=\"#795436\" stroke-width=\"1.5\"/><path d=\"M16 7V29M5 11L12 13M5 16L12 18M20 13L27 11M20 18L27 16\" stroke=\"#aa8b64\" stroke-width=\"1.4\"/></svg>",
	"save": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"4\" y=\"3\" width=\"24\" height=\"26\" rx=\"3\" fill=\"#7c9f75\" stroke=\"#416a40\" stroke-width=\"1.5\"/><rect x=\"9\" y=\"4\" width=\"14\" height=\"9\" fill=\"#e8d9ba\"/><rect x=\"8\" y=\"18\" width=\"16\" height=\"10\" fill=\"#f0e2c6\" stroke=\"#607b58\"/><path d=\"M11 22H21\" stroke=\"#a48b61\"/></svg>",
	"back": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M3 16L14 5V11H28V21H14V27Z\" fill=\"#e4c28b\" stroke=\"#795436\" stroke-width=\"1.4\"/></svg>",
	"forward": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M29 16L18 5V11H4V21H18V27Z\" fill=\"#e4c28b\" stroke=\"#795436\" stroke-width=\"1.4\"/></svg>",
	"cancel": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><circle cx=\"16\" cy=\"16\" r=\"12\" fill=\"#b56c57\" stroke=\"#774638\" stroke-width=\"1.5\"/><path d=\"M10 10L22 22M22 10L10 22\" stroke=\"#ffe0bd\" stroke-width=\"3\" stroke-linecap=\"round\"/></svg>",
	"check": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><circle cx=\"16\" cy=\"16\" r=\"12\" fill=\"#79a96a\" stroke=\"#416a40\" stroke-width=\"1.5\"/><path d=\"M8 16L13 21L24 10\" stroke=\"#eff4ce\" stroke-width=\"3\" fill=\"none\" stroke-linecap=\"round\"/></svg>",
	"rename": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M4 22L22 4L28 10L10 28L3 29Z\" fill=\"#e3b976\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M22 4L25 1L31 7L28 10Z\" fill=\"#e2978a\" stroke=\"#60452f\"/><path d=\"M4 22L10 28L3 29Z\" fill=\"#f5deb3\"/></svg>",
	"call": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M3 13H9L23 5V27L9 19H3Z\" fill=\"#e5b967\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M11 19L14 29H8L6 19\" fill=\"#a8794b\" stroke=\"#60452f\"/><path d=\"M26 10Q31 16 26 22\" stroke=\"#f4dfb2\" stroke-width=\"2\" fill=\"none\"/></svg>",
	"animals": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><ellipse cx=\"8\" cy=\"21\" rx=\"6.5\" ry=\"7\" fill=\"#f3d9a1\" stroke=\"#67472f\"/><circle cx=\"10\" cy=\"12\" r=\"5\" fill=\"#fff1d2\" stroke=\"#67472f\"/><path d=\"M7 8Q5 3 8 4L10 7Q11 2 13 5L13 9Z\" fill=\"#d66a55\"/><path d=\"M14 11L17 13L14 15Z\" fill=\"#dc9b3d\" stroke=\"#9e6d32\"/><circle cx=\"11\" cy=\"11\" r=\"1\" fill=\"#49352c\"/><path d=\"M6 27v3m5-3v3\" stroke=\"#ba8037\" stroke-width=\"1.5\"/><path d=\"M18 15L17 8Q23 8 24 13M27 13L30 8Q32 13 29 17\" fill=\"#eba7ab\" stroke=\"#92575c\"/><ellipse cx=\"24\" cy=\"21\" rx=\"7.5\" ry=\"8\" fill=\"#efb2ae\" stroke=\"#92575c\"/><ellipse cx=\"24\" cy=\"24\" rx=\"5\" ry=\"3\" fill=\"#d98b91\" stroke=\"#92575c\"/><circle cx=\"22\" cy=\"19\" r=\"1\" fill=\"#49352c\"/><circle cx=\"27\" cy=\"19\" r=\"1\" fill=\"#49352c\"/><circle cx=\"22.5\" cy=\"24\" r=\".7\" fill=\"#92575c\"/><circle cx=\"25.5\" cy=\"24\" r=\".7\" fill=\"#92575c\"/></svg>",
	"egg_good": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M16 3C10 3 5 13 5 20C5 27 10 30 16 30C23 30 27 26 27 20C27 12 21 3 16 3Z\" fill=\"#ebcf96\" stroke=\"#8e6335\" stroke-width=\"1.6\"/><path d=\"M9 19L13 23L21 14\" stroke=\"#8b6538\" stroke-width=\"2\" fill=\"none\"/></svg>",
	"egg_high": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M16 3C10 3 5 13 5 20C5 27 10 30 16 30C23 30 27 26 27 20C27 12 21 3 16 3Z\" fill=\"#edc26c\" stroke=\"#8e6335\" stroke-width=\"1.6\"/><path d=\"M16 10L18 16L24 16L19 20L21 26L16 22L11 26L13 20L8 16L14 16Z\" fill=\"#fff2b0\" stroke=\"#b48338\"/></svg>",
	"egg_excellent": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M16 3C10 3 5 13 5 20C5 27 10 30 16 30C23 30 27 26 27 20C27 12 21 3 16 3Z\" fill=\"#f4d57c\" stroke=\"#996b2e\" stroke-width=\"1.6\"/><path d=\"M16 9L18 16L25 19L18 21L16 28L14 21L7 19L14 16Z\" fill=\"#fff8d8\" stroke=\"#c58e39\"/><path d=\"M27 2L28 5L31 6L28 7L27 10L26 7L23 6L26 5Z\" fill=\"#fff8d8\"/></svg>",
	"graphics": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"2\" y=\"4\" width=\"28\" height=\"20\" rx=\"2\" fill=\"#9bc4b2\" stroke=\"#465b4d\" stroke-width=\"1.5\"/><path d=\"M4 21L12 11L18 17L23 9L28 21\" fill=\"#729754\" stroke=\"#45643c\"/><path d=\"M12 25H20V28H24V30H8V28H12Z\" fill=\"#b6a48b\"/></svg>",
	"weed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M16 29V11M16 22Q3 22 4 8Q16 9 16 22M16 19Q29 19 28 5Q16 7 16 19M16 14Q10 10 16 2Q22 10 16 14\" fill=\"#87ab59\" stroke=\"#416a40\" stroke-width=\"1.7\"/></svg>",
	"branch": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M3 26L28 6M13 18L8 5M19 13L29 18\" stroke=\"#60452f\" stroke-width=\"6\" stroke-linecap=\"round\"/><path d=\"M3 26L28 6M13 18L8 5M19 13L29 18\" stroke=\"#b38758\" stroke-width=\"3.5\" stroke-linecap=\"round\"/></svg>",
	"stone": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M3 22L6 12L13 6L25 9L30 20L24 27L9 28Z\" fill=\"#a3a99b\" stroke=\"#596457\" stroke-width=\"1.5\"/><path d=\"M6 12L16 14L25 9M16 14L20 26\" stroke=\"#d2d6c6\" stroke-width=\"1.5\" fill=\"none\"/></svg>",
	"manure": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M4 26Q3 20 9 19Q7 13 14 12Q12 6 18 7Q24 10 23 15Q30 17 28 26Z\" fill=\"#94643d\" stroke=\"#67452b\" stroke-width=\"1.5\"/><path d=\"M10 22L14 18M19 24L23 20M16 13L19 11\" stroke=\"#d1ac6d\" stroke-width=\"1.6\" stroke-linecap=\"round\"/></svg>",
	"truffle": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M8 5L15 3L22 5L28 12L27 22L21 28L10 28L4 22L3 13Z\" fill=\"#63473b\" stroke=\"#3b2b26\" stroke-width=\"1.5\"/><path d=\"M8 10L13 8L16 13L10 16ZM20 7L24 12L20 16L17 12ZM9 20L14 16L19 21L15 26ZM23 19L25 23L20 26\" fill=\"#98735a\"/></svg>",
	"pig": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M7 13L4 3Q10 2 13 9M25 13L28 3Q22 2 19 9\" fill=\"#df969c\" stroke=\"#92575c\" stroke-width=\"1.5\"/><ellipse cx=\"16\" cy=\"17\" rx=\"13\" ry=\"12\" fill=\"#efb2ae\" stroke=\"#92575c\" stroke-width=\"1.4\"/><ellipse cx=\"16\" cy=\"21\" rx=\"8\" ry=\"5\" fill=\"#d98b91\" stroke=\"#92575c\"/><ellipse cx=\"13\" cy=\"21\" rx=\"1.2\" ry=\"1.8\" fill=\"#855057\"/><ellipse cx=\"19\" cy=\"21\" rx=\"1.2\" ry=\"1.8\" fill=\"#855057\"/><circle cx=\"10\" cy=\"14\" r=\"1.7\" fill=\"#49352d\"/><circle cx=\"22\" cy=\"14\" r=\"1.7\" fill=\"#49352d\"/></svg>",
	"cucumber": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"10\" y=\"2\" width=\"12\" height=\"28\" rx=\"6\" transform=\"rotate(32 16 16)\" fill=\"#6ba94d\" stroke=\"#365d34\" stroke-width=\"1.5\"/><path d=\"M12 9l2 2m4 0l2 2m-9 5l2 2m5 0l2 2\" stroke=\"#a9cd73\" stroke-width=\"1.5\"/></svg>",
	"cucumber_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3H22L20 9Q29 15 28 25Q28 30 23 30H9Q4 30 4 25Q3 15 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2\"/><rect x=\"8\" y=\"12\" width=\"16\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\"/><g transform=\"translate(7 10) scale(.57)\"><rect x=\"10\" y=\"2\" width=\"12\" height=\"28\" rx=\"6\" transform=\"rotate(32 16 16)\" fill=\"#6ba94d\" stroke=\"#365d34\" stroke-width=\"1.5\"/><path d=\"M12 9l2 2m4 0l2 2m-9 5l2 2m5 0l2 2\" stroke=\"#a9cd73\" stroke-width=\"1.5\"/></g></svg>",
	"strawberry": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M4 13Q5 4 16 9Q27 4 28 13Q27 23 16 30Q5 23 4 13Z\" fill=\"#db5348\" stroke=\"#8f302d\" stroke-width=\"1.4\"/><path d=\"M7 10L11 3L16 7L22 3L25 10L16 13Z\" fill=\"#5c9945\"/><g fill=\"#f3d288\"><circle cx=\"10\" cy=\"15\" r=\"1\"/><circle cx=\"21\" cy=\"15\" r=\"1\"/><circle cx=\"16\" cy=\"20\" r=\"1\"/><circle cx=\"15\" cy=\"26\" r=\"1\"/></g></svg>",
	"strawberry_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3H22L20 9Q29 15 28 25Q28 30 23 30H9Q4 30 4 25Q3 15 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2\"/><rect x=\"8\" y=\"12\" width=\"16\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\"/><g transform=\"translate(7 10) scale(.57)\"><path d=\"M4 13Q5 4 16 9Q27 4 28 13Q27 23 16 30Q5 23 4 13Z\" fill=\"#db5348\" stroke=\"#8f302d\" stroke-width=\"1.4\"/><path d=\"M7 10L11 3L16 7L22 3L25 10L16 13Z\" fill=\"#5c9945\"/><g fill=\"#f3d288\"><circle cx=\"10\" cy=\"15\" r=\"1\"/><circle cx=\"21\" cy=\"15\" r=\"1\"/><circle cx=\"16\" cy=\"20\" r=\"1\"/><circle cx=\"15\" cy=\"26\" r=\"1\"/></g></g></svg>",
	"onion_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"3\" y=\"2\" width=\"26\" height=\"28\" rx=\"3\" fill=\"#ffdf94\" stroke=\"#734820\" stroke-width=\"2\"/><path d=\"M4 7H28\" stroke=\"#734820\" stroke-width=\"2\"/><g transform=\"translate(6 7) scale(.64)\"><path d=\"M16 14L10 3L15 9L17 1L18 10L23 4L19 15Z\" fill=\"#70ae38\" stroke=\"#35632c\" stroke-width=\"1.5\"/><path d=\"M16 10C14 14 4 14 6 22Q8 31 16 28Q26 30 26 20Q25 14 16 10Z\" fill=\"#de963c\" stroke=\"#753828\" stroke-width=\"1.6\"/><path d=\"M14 15Q9 17 11 22\" fill=\"none\" stroke=\"#fff1bf\" stroke-width=\"2\"/></g></svg>",
	"onion": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><g><path d=\"M16 14L10 3L15 9L17 1L18 10L23 4L19 15Z\" fill=\"#70ae38\" stroke=\"#35632c\" stroke-width=\"1.5\"/><path d=\"M16 10C14 14 4 14 6 22Q8 31 16 28Q26 30 26 20Q25 14 16 10Z\" fill=\"#de963c\" stroke=\"#753828\" stroke-width=\"1.6\"/><path d=\"M14 15Q9 17 11 22\" fill=\"none\" stroke=\"#fff1bf\" stroke-width=\"2\"/></g></svg>",
	"radish_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"3\" y=\"2\" width=\"26\" height=\"28\" rx=\"3\" fill=\"#ffdf94\" stroke=\"#734820\" stroke-width=\"2\"/><path d=\"M4 7H28\" stroke=\"#734820\" stroke-width=\"2\"/><g transform=\"translate(6 7) scale(.64)\"><path d=\"M16 14Q1 4 11 3L16 10Q18 -2 23 3Q27 8 16 14Z\" fill=\"#70ae38\" stroke=\"#35632c\" stroke-width=\"1.5\"/><path d=\"M16 11C1 11 6 25 14 26L18 30L18 26C29 22 28 11 16 11Z\" fill=\"#dd335a\" stroke=\"#753828\" stroke-width=\"1.6\"/><path d=\"M14 15Q9 17 11 22\" fill=\"none\" stroke=\"#fff1bf\" stroke-width=\"2\"/></g></svg>",
	"radish": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><g><path d=\"M16 14Q1 4 11 3L16 10Q18 -2 23 3Q27 8 16 14Z\" fill=\"#70ae38\" stroke=\"#35632c\" stroke-width=\"1.5\"/><path d=\"M16 11C1 11 6 25 14 26L18 30L18 26C29 22 28 11 16 11Z\" fill=\"#dd335a\" stroke=\"#753828\" stroke-width=\"1.6\"/><path d=\"M14 15Q9 17 11 22\" fill=\"none\" stroke=\"#fff1bf\" stroke-width=\"2\"/></g></svg>",
	"tomato": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M16 8Q6 2 3 14Q1 28 16 29Q31 28 29 14Q26 2 16 8Z\" fill=\"#db5446\" stroke=\"#9e3730\" stroke-width=\"1.5\"/><path d=\"M16 2V9L8 6L12 12L16 10L22 13L20 9L25 6L16 8Z\" fill=\"#548044\"/><path d=\"M7 15Q6 20 9 23\" fill=\"none\" stroke=\"#f08a70\" stroke-width=\"2\"/></svg>",
	"tomato_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3H22L20 9Q29 15 28 25Q28 30 23 30H9Q4 30 4 25Q3 15 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2\"/><rect x=\"8\" y=\"12\" width=\"16\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\"/><g transform=\"translate(7 10) scale(.57)\"><path d=\"M16 8Q6 2 3 14Q1 28 16 29Q31 28 29 14Q26 2 16 8Z\" fill=\"#db5446\" stroke=\"#9e3730\" stroke-width=\"1.5\"/><path d=\"M16 2V9L8 6L12 12L16 10L22 13L20 9L25 6L16 8Z\" fill=\"#548044\"/><path d=\"M7 15Q6 20 9 23\" fill=\"none\" stroke=\"#f08a70\" stroke-width=\"2\"/></g></svg>",
	"pumpkin": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><g fill=\"#e69a36\" stroke=\"#a96024\" stroke-width=\"1.1\"><ellipse cx=\"9\" cy=\"18\" rx=\"7\" ry=\"11\"/><ellipse cx=\"23\" cy=\"18\" rx=\"7\" ry=\"11\"/><ellipse cx=\"16\" cy=\"18\" rx=\"8\" ry=\"12\"/></g><path d=\"M16 7Q15 3 19 2\" fill=\"none\" stroke=\"#527441\" stroke-width=\"3\" stroke-linecap=\"round\"/></svg>",
	"pumpkin_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3H22L20 9Q29 15 28 25Q28 30 23 30H9Q4 30 4 25Q3 15 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2\"/><rect x=\"8\" y=\"12\" width=\"16\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\"/><g transform=\"translate(7 10) scale(.57)\"><g fill=\"#e69a36\" stroke=\"#a96024\" stroke-width=\"1.1\"><ellipse cx=\"9\" cy=\"18\" rx=\"7\" ry=\"11\"/><ellipse cx=\"23\" cy=\"18\" rx=\"7\" ry=\"11\"/><ellipse cx=\"16\" cy=\"18\" rx=\"8\" ry=\"12\"/></g><path d=\"M16 7Q15 3 19 2\" fill=\"none\" stroke=\"#527441\" stroke-width=\"3\" stroke-linecap=\"round\"/></g></svg>",
	"potato": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><ellipse cx=\"13\" cy=\"17\" rx=\"9\" ry=\"11\" transform=\"rotate(-35 13 17)\" fill=\"#c69a5e\" stroke=\"#75532f\" stroke-width=\"1.5\"/><ellipse cx=\"22\" cy=\"22\" rx=\"7\" ry=\"8\" fill=\"#d9b477\" stroke=\"#75532f\" stroke-width=\"1.2\"/><g fill=\"#8d6943\"><circle cx=\"10\" cy=\"11\" r=\"1.3\"/><circle cx=\"16\" cy=\"20\" r=\"1.1\"/><circle cx=\"22\" cy=\"25\" r=\"1.1\"/></g></svg>",
	"cabbage": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><circle cx=\"16\" cy=\"16\" r=\"13\" fill=\"#79a75d\" stroke=\"#365d34\" stroke-width=\"1.5\"/><path d=\"M5 17Q4 7 15 5Q24 6 26 15Q30 24 17 28Q5 28 5 17Z\" fill=\"#8ebd6c\" stroke=\"#558248\"/><path d=\"M16 7Q5 12 13 24M16 7Q28 13 19 24M5 17Q16 10 26 17M8 23Q17 16 24 23\" fill=\"none\" stroke=\"#507e45\" stroke-width=\"1.5\" stroke-linecap=\"round\"/></svg>",
	"potato_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3H22L20 9Q29 15 28 25Q28 30 23 30H9Q4 30 4 25Q3 15 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2\"/><rect x=\"8\" y=\"12\" width=\"16\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\"/><g transform=\"translate(7 10) scale(.57)\"><ellipse cx=\"13\" cy=\"17\" rx=\"9\" ry=\"11\" transform=\"rotate(-35 13 17)\" fill=\"#c69a5e\" stroke=\"#75532f\" stroke-width=\"1.5\"/><ellipse cx=\"22\" cy=\"22\" rx=\"7\" ry=\"8\" fill=\"#d9b477\" stroke=\"#75532f\" stroke-width=\"1.2\"/><g fill=\"#8d6943\"><circle cx=\"10\" cy=\"11\" r=\"1.3\"/><circle cx=\"16\" cy=\"20\" r=\"1.1\"/><circle cx=\"22\" cy=\"25\" r=\"1.1\"/></g></g></svg>",
	"cabbage_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3H22L20 9Q29 15 28 25Q28 30 23 30H9Q4 30 4 25Q3 15 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2\"/><rect x=\"8\" y=\"12\" width=\"16\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\"/><g transform=\"translate(7 10) scale(.57)\"><circle cx=\"16\" cy=\"16\" r=\"13\" fill=\"#79a75d\" stroke=\"#365d34\" stroke-width=\"1.5\"/><path d=\"M5 17Q4 7 15 5Q24 6 26 15Q30 24 17 28Q5 28 5 17Z\" fill=\"#8ebd6c\" stroke=\"#558248\"/><path d=\"M16 7Q5 12 13 24M16 7Q28 13 19 24M5 17Q16 10 26 17M8 23Q17 16 24 23\" fill=\"none\" stroke=\"#507e45\" stroke-width=\"1.5\" stroke-linecap=\"round\"/></g></svg>",
	"carrot_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3L22 3L20 9Q26 12 28 24Q28 29 23 30H9Q4 29 4 24Q6 13 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\" stroke-linejoin=\"round\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2.3\" stroke-linecap=\"round\"/><path d=\"M8 23Q8 27 11 28\" fill=\"none\" stroke=\"#f0d7a5\" stroke-width=\"1.5\"/><rect x=\"9\" y=\"12\" width=\"14\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\" stroke=\"#a27a4c\" stroke-width=\".8\"/><path d=\"M16 16Q21 15 21 19L12 24Q10 25 11 22L14 17Z\" fill=\"#e88a39\" stroke=\"#a85424\" stroke-width=\".7\"/><path d=\"M17 16L17 13M18 16L21 13M16 16L14 13\" stroke=\"#4f8547\" stroke-width=\"1.6\" stroke-linecap=\"round\"/></svg>",
	"wheat_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3L22 3L20 9Q26 12 28 24Q28 29 23 30H9Q4 29 4 24Q6 13 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\" stroke-linejoin=\"round\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2.3\" stroke-linecap=\"round\"/><path d=\"M8 23Q8 27 11 28\" fill=\"none\" stroke=\"#f0d7a5\" stroke-width=\"1.5\"/><rect x=\"9\" y=\"12\" width=\"14\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\" stroke=\"#a27a4c\" stroke-width=\".8\"/><path d=\"M16 24V14\" stroke=\"#997039\" stroke-width=\"1.1\"/><g fill=\"#e1ae47\" stroke=\"#a27a35\" stroke-width=\".5\"><ellipse cx=\"16\" cy=\"15\" rx=\"1.4\" ry=\"2.4\"/><ellipse cx=\"13.8\" cy=\"18\" rx=\"1.4\" ry=\"2.5\" transform=\"rotate(-38 13.8 18)\"/><ellipse cx=\"18.2\" cy=\"18\" rx=\"1.4\" ry=\"2.5\" transform=\"rotate(38 18.2 18)\"/><ellipse cx=\"13.8\" cy=\"21\" rx=\"1.4\" ry=\"2.5\" transform=\"rotate(-38 13.8 21)\"/><ellipse cx=\"18.2\" cy=\"21\" rx=\"1.4\" ry=\"2.5\" transform=\"rotate(38 18.2 21)\"/></g></svg>",
	"feed_sack": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3L22 3L20 9Q26 12 28 24Q28 29 23 30H9Q4 29 4 24Q6 13 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\" stroke-linejoin=\"round\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2.3\" stroke-linecap=\"round\"/><path d=\"M8 23Q8 27 11 28\" fill=\"none\" stroke=\"#f0d7a5\" stroke-width=\"1.5\"/><rect x=\"9\" y=\"12\" width=\"14\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\" stroke=\"#a27a4c\" stroke-width=\".8\"/><g fill=\"#c99a50\" stroke=\"#926b38\" stroke-width=\".5\"><ellipse cx=\"13\" cy=\"17\" rx=\"2.4\" ry=\"1.5\" transform=\"rotate(-35 13 17)\"/><ellipse cx=\"19\" cy=\"18\" rx=\"2.4\" ry=\"1.5\" transform=\"rotate(35 19 18)\"/><ellipse cx=\"15\" cy=\"22\" rx=\"2.4\" ry=\"1.5\"/><ellipse cx=\"20\" cy=\"23\" rx=\"1.5\" ry=\"1\"/></g></svg>",
	"sunset": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M5 22H27M9 26H23\" stroke=\"#e9b86c\" stroke-width=\"2\" stroke-linecap=\"round\"/><path d=\"M9 20A7 7 0 0 1 23 20\" fill=\"#ecad57\" stroke=\"#e9b86c\" stroke-width=\"1.3\"/><path d=\"M16 5V8M5 12L8 14M27 12L24 14\" stroke=\"#e9b86c\" stroke-width=\"2\" stroke-linecap=\"round\"/></svg>",
	"wheat": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M16 29V4\" stroke=\"#9c793f\" stroke-width=\"2\" stroke-linecap=\"round\"/><g fill=\"#e7b958\" stroke=\"#a67b36\" stroke-width=\".8\"><ellipse cx=\"16\" cy=\"5\" rx=\"2.5\" ry=\"4\"/><ellipse cx=\"12\" cy=\"11\" rx=\"2.6\" ry=\"4.7\" transform=\"rotate(-36 12 11)\"/><ellipse cx=\"20\" cy=\"11\" rx=\"2.6\" ry=\"4.7\" transform=\"rotate(36 20 11)\"/><ellipse cx=\"12\" cy=\"18\" rx=\"2.6\" ry=\"4.7\" transform=\"rotate(-36 12 18)\"/><ellipse cx=\"20\" cy=\"18\" rx=\"2.6\" ry=\"4.7\" transform=\"rotate(36 20 18)\"/></g></svg>",
	"coin": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><circle cx=\"16\" cy=\"16\" r=\"12\" fill=\"#e9b65b\" stroke=\"#60452f\" stroke-width=\"1.5\"/><circle cx=\"16\" cy=\"16\" r=\"8\" fill=\"#f8d67c\" stroke=\"#bd8641\" stroke-width=\"1.5\"/><path d=\"M16 9v14M12 14l4-4 4 4M12 19h8\" fill=\"none\" stroke=\"#a46c34\" stroke-width=\"1.7\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M8 20Q2 14 9 10Q16 10 16 17Q21 10 27 13Q30 20 20 23Z\" fill=\"#d3a66d\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M16 28V13L21 5\" fill=\"none\" stroke=\"#416a40\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M16 14Q8 14 7 5Q15 4 18 11Z\" fill=\"#75a44f\" stroke=\"#416a40\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M19 11Q19 3 28 3Q27 11 19 11Z\" fill=\"#a7c875\" stroke=\"#416a40\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"carrot": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 10Q18 7 24 16Q18 25 6 29Q3 30 5 26Z\" fill=\"#ef9144\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M9 18l5 3M13 13l5 3M7 24l4 2\" fill=\"none\" stroke=\"#b86432\" stroke-width=\"1.3\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M18 11Q16 4 19 2Q24 4 22 11Q24 4 29 5Q30 11 24 14Q29 12 30 16Q25 19 21 15Z\" fill=\"#75a44f\" stroke=\"#416a40\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"egg": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M16 3C10 3 5 13 5 20C5 27 10 30 16 30C23 30 27 26 27 20C27 12 21 3 16 3Z\" fill=\"#f8e6bf\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M10 12Q7 17 9 21\" fill=\"none\" stroke=\"#fff8e9\" stroke-width=\"2.5\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"grain": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M8 29L24 4\" fill=\"none\" stroke=\"#8b6a3d\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M19 13Q13 9 18 3Q24 5 19 13Z\" fill=\"#e9b65b\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M16 19Q7 19 7 11Q15 10 16 19Z\" fill=\"#f1cf82\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M20 17Q21 9 29 10Q30 17 20 17Z\" fill=\"#e9b65b\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M12 25Q4 25 3 19Q10 17 12 25Z\" fill=\"#f1cf82\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M15 24Q18 17 25 19Q24 26 15 24Z\" fill=\"#e9b65b\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"water": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M16 2C12 10 5 16 5 21C5 28 10 30 16 30C23 30 27 26 27 21C27 15 20 9 16 2Z\" fill=\"#71b8d2\" stroke=\"#3e6e82\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M10 19Q8 24 13 26\" fill=\"none\" stroke=\"#d9f5fc\" stroke-width=\"2.5\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"crate": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"3\" y=\"8\" width=\"26\" height=\"21\" rx=\"1\" fill=\"#b38351\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M4 13H28M4 22H28M6 9L26 28M26 9L6 28\" fill=\"none\" stroke=\"#e3bb80\" stroke-width=\"2.5\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><rect x=\"2\" y=\"5\" width=\"28\" height=\"5\" rx=\"1\" fill=\"#d4a36a\" stroke=\"#60452f\" stroke-width=\"1.5\"/></svg>",
	"parcel": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M3 9L16 3L29 9V25L16 30L3 25Z\" fill=\"#c99a61\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M3 9L16 15L29 9M16 15V30\" fill=\"none\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M10 6L23 12V18L19 20V14L6 8Z\" fill=\"#f4d28d\" stroke=\"#a77d47\" stroke-width=\"1\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"mail": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"13\" y=\"17\" width=\"5\" height=\"13\" rx=\"1\" fill=\"#99704a\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M3 17V9Q3 4 9 4H23Q28 4 28 9V19H3Z\" fill=\"#719671\" stroke=\"#416a40\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M9 5Q15 5 15 10V19\" fill=\"none\" stroke=\"#416a40\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><rect x=\"5\" y=\"11\" width=\"8\" height=\"2\" rx=\"1\" fill=\"#493c32\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M23 13V3H30V9H23\" fill=\"none\" stroke=\"#bb5c49\" stroke-width=\"2.5\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"moon": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M22 3Q10 5 10 16Q10 27 23 27Q17 32 9 27Q1 23 3 13Q5 3 15 2Z\" fill=\"#f2ca75\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M25 5L27 9L31 10L27 12L25 16L23 12L19 10L23 9Z\" fill=\"#fff1bf\" stroke=\"#c69a55\" stroke-width=\"1\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"bed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><rect x=\"3\" y=\"18\" width=\"26\" height=\"9\" rx=\"2\" fill=\"#a8784f\" stroke=\"#60452f\" stroke-width=\"1.5\"/><rect x=\"4\" y=\"11\" width=\"24\" height=\"10\" rx=\"3\" fill=\"#f0d7a7\" stroke=\"#60452f\" stroke-width=\"1.5\"/><rect x=\"5\" y=\"7\" width=\"9\" height=\"10\" rx=\"2\" fill=\"#fff2d6\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M15 12H27V20H15Z\" fill=\"#7a9e77\" stroke=\"#416a40\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M4 7V29M28 15V29\" fill=\"none\" stroke=\"#60452f\" stroke-width=\"3\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"hen": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><ellipse cx=\"13\" cy=\"20\" rx=\"11\" ry=\"8\" fill=\"#f7e6cb\" stroke=\"#60452f\" stroke-width=\"1.5\"/><ellipse cx=\"11\" cy=\"21\" rx=\"6\" ry=\"4\" fill=\"#d8bc99\" stroke=\"#60452f\" stroke-width=\"1.5\"/><circle cx=\"23\" cy=\"12\" r=\"6\" fill=\"#fff0d6\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M19 6Q18 2 21 3L23 5Q23 1 26 3L27 7Z\" fill=\"#d65b47\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M28 11L31 14L27 16Z\" fill=\"#e8ad4c\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><circle cx=\"24\" cy=\"11\" r=\"1.1\" fill=\"#4c382a\" stroke=\"#4c382a\" stroke-width=\"1.5\"/><path d=\"M10 27V30M19 27V30\" fill=\"none\" stroke=\"#b78344\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"chick": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><ellipse cx=\"14\" cy=\"22\" rx=\"10\" ry=\"7\" fill=\"#f1c96e\" stroke=\"#60452f\" stroke-width=\"1.5\"/><circle cx=\"19\" cy=\"12\" r=\"8\" fill=\"#ffe08a\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M26 12L30 15L25 17Z\" fill=\"#e58b39\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><circle cx=\"21\" cy=\"10\" r=\"1.2\" fill=\"#49392b\" stroke=\"#49392b\" stroke-width=\"1.5\"/><path d=\"M10 28V30M18 28V30\" fill=\"none\" stroke=\"#b78344\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"hatch": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M5 18Q5 5 16 3Q27 6 27 18L22 15L17 20L12 15L8 20Z\" fill=\"#f8e6bf\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M5 20L10 17L15 22L20 17L27 20Q27 29 16 30Q5 29 5 20Z\" fill=\"#f4d7a7\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><circle cx=\"16\" cy=\"13\" r=\"3\" fill=\"#f1c96e\" stroke=\"#a77a3f\" stroke-width=\"1.5\"/></svg>",
	"heart": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M16 29L4 17Q-1 9 5 5Q11 1 16 9Q21 1 27 5Q33 9 28 17Z\" fill=\"#e47f8e\" stroke=\"#984c59\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M6 10Q7 6 11 7\" fill=\"none\" stroke=\"#ffd4d6\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"bag": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M11 7V5Q16 1 21 5V7\" fill=\"none\" stroke=\"#60452f\" stroke-width=\"2.4\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><rect x=\"5\" y=\"8\" width=\"22\" height=\"22\" rx=\"5\" fill=\"#a9754d\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M6 15V11Q16 4 26 11V17Q16 21 6 15Z\" fill=\"#d3a66d\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><rect x=\"9\" y=\"21\" width=\"14\" height=\"7\" rx=\"2\" fill=\"#c4915e\" stroke=\"#60452f\" stroke-width=\"1.5\"/><rect x=\"14\" y=\"15\" width=\"4\" height=\"6\" rx=\"1\" fill=\"#e9b65b\" stroke=\"#60452f\" stroke-width=\"1.5\"/></svg>",
	"can": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M5 13Q0 6 4 5Q10 2 12 11\" fill=\"none\" stroke=\"#557f88\" stroke-width=\"3\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M9 10H23L26 27H6Z\" fill=\"#7ca9af\" stroke=\"#456f80\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M23 15L28 6L31 8L26 21Z\" fill=\"#89b6bf\" stroke=\"#456f80\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M8 11L22 11\" fill=\"none\" stroke=\"#d1e5df\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"hand": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M7 16V9Q7 6 10 7V14V5Q10 2 13 4V13V4Q16 1 19 5V14V8Q22 5 25 8V19Q25 28 18 30H12Q5 28 3 21L2 17Q3 13 7 16Z\" fill=\"#edbd91\" stroke=\"#60452f\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"sun": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><circle cx=\"16\" cy=\"16\" r=\"8\" fill=\"#e9b65b\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M16 1V5M16 27V31M1 16H5M27 16H31M5 5L8 8M24 24L27 27M5 27L8 24M24 8L27 5\" fill=\"none\" stroke=\"#d5a657\" stroke-width=\"2.5\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"clock": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><circle cx=\"16\" cy=\"16\" r=\"12\" fill=\"#f8e6bf\" stroke=\"#60452f\" stroke-width=\"1.5\"/><path d=\"M16 7V16L22 20\" fill=\"none\" stroke=\"#60452f\" stroke-width=\"2.4\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>"
}
const MENU_ICONS := ["mail","crate","home","coop","feeder","trough","bag"]
const ACTION_ICONS := {140:"carrot_seed",141:"feed_sack",142:"parcel",143:"mail",144:"coin",145:"crate",146:"bag",147:"egg",180:"carrot",181:"wheat",182:"truffle",183:"egg",184:"egg",185:"egg",186:"egg",130:"pig",131:"coin",132:"feed_sack",133:"coin",134:"carrot",135:"bag",136:"manure",137:"truffle",138:"truffle",120:"pig",121:"pig",122:"pig",123:"pig",98:"pig",99:"feed_sack",100:"water",101:"coin",110:"pig",111:"pig",112:"pig",113:"pig",10:"carrot_seed",11:"feed_sack",12:"parcel",13:"wheat_seed",20:"carrot",23:"wheat",95:"wheat",MILL_SERVICE:"wheat",96:"carrot_seed",97:"wheat_seed",21:"egg",22:"coin",30:"moon",40:"egg",41:"hatch",42:"coin",43:"hen",44:"hen",45:"chick",46:"hen",47:"hen",48:"chick",49:"hen",80:"coin",81:"coin",82:"coin",83:"coin",50:"grain",51:"coin",52:"coin",60:"water",70:"heart",73:"hen",90:"egg",91:"egg",92:"egg",93:"egg"}
const FarmWorldScript = preload("res://FarmWorld3D.gd")
const SaveSystem = preload("res://Systems/SaveSystem.gd")
const CropSystem = preload("res://Systems/CropSystem.gd")
const TradeSystem = preload("res://Systems/TradeSystem.gd")
const InventorySystem = preload("res://Systems/InventorySystem.gd")
const ConstructionSystem = preload("res://Systems/ConstructionSystem.gd")
const AnimalSystem = preload("res://Systems/AnimalSystem.gd")
const Natural=preload("res://Systems/NaturalBreeding.gd")
var pair_signals:=[]
var scene_3d: Node3D
const HalflingHome = preload("res://Art/HalflingHome.gd")
var animal_room := -1
var inside_home := false
var home_position := HalflingHome.SPAWN
const HomeLayout = preload("res://Systems/HomeLayout.gd")
var home_layout: Dictionary=HomeLayout.defaults()
const CARPENTER_MENU := 1710
const CARPENTER_BUY_BASE := 1720
const CARPENTER_POSITION := Vector2(5.65,1.65)
var carpenter_quotes: Dictionary={}
var home_edit := false
var home_selected := "wardrobe"
var home_candidate: Dictionary={}
var home_edit_error := ""
const HOME_RETURN := Vector2(2.3,4.65)
var names := ["Sow","Water","Sickle"]

const ItemRegistry = preload("res://Core/ItemRegistry.gd")
const HalflingPack = preload("res://Content/Halfling/Pack.gd")
const ContentRegistry = preload("res://Core/ContentRegistry.gd")
var content_registry := ContentRegistry.new()
var item_registry := ItemRegistry.new()
var save_field_index := {}
var stock := preload("res://Core/ItemStorage.gd").new()

func _get(property: StringName) -> Variant:
	if stock != null and stock.aliases.has(property):
		var address: Array = stock.aliases[property]
		return stock.locations[address[0]][address[1]]
	return null

func _set(property: StringName, value: Variant) -> bool:
	if stock != null and stock.aliases.has(property):
		var address: Array = stock.aliases[property]
		stock.locations[address[0]][address[1]] = value
		if address[0]=="deliveries" or address[0]=="shipment": stock.trade_revision+=1
		return true
	return false

func _ready() -> void:
	var registration_error := HalflingPack.install(content_registry,item_registry)
	if not registration_error.is_empty():
		push_error(registration_error)
		return
	registration_error=content_registry.register_batch([{"id":"human","version":1,"free":true,"dependencies":["halfling"],"maps":["human:greenhill"],"races":["human:human"]}])
	if not registration_error.is_empty():
		push_error(registration_error)
		return
	for field in SAVE_FIELDS: save_field_index[field]=true
	stock.configure(item_registry)
	stock.locations.bag.seeds = 12
	stock.locations.bag.wheat_seeds = START_WHEAT_SEEDS
	stock.locations.bag.feed = START_FEED
	illness_rolls_enabled=DisplayServer.get_name()!="headless"
	font = ThemeDB.fallback_font
	load_menu_icons()
	shop_panel=ShopCards.new()
	add_child(shop_panel)
	shop_panel.setup(self)
	for i in range(hens):
		hen_data.append(new_bird("Hen",LivestockRules.POULTRY.growth))
	for i in range(rooster_count):
		rooster_data.append(new_bird("Rooster",LivestockRules.POULTRY.growth))
	for i in range(chick_ages.size()):
		chick_male.append(randf()<.5)
		chick_data.append(new_bird("Chick",0))
	var ania := new_pig()
	ania.name="Ania"
	ania.male=false
	ania.custom_name=true
	ania.protected=true
	ania.special_ania=true
	ania.coat=0
	pig_data.append(ania)
	pig_data.append(new_pig())
	setup_rename_dialog()
	# Headless tests have no audible output; avoid creating dummy-driver playback.
	if DisplayServer.get_name()!="headless":
		setup_crow_audio()
		setup_flock_audio()
		setup_pig_audio()
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	for i in range(650):
		grass.append(Vector2(rng.randf()*11,rng.randf()*11))
	# Preserve the original twelve plot indexes for existing saves.
	for uv in GreenhillMap.plot_positions():
		plots.append({"uv":uv,"age":-1,"wet":false,"crop":"","fertilized":false})
	initial_state=snapshot_state()
	save_enabled=DisplayServer.get_name()!="headless"
	if save_enabled:
		var last:=ConfigFile.new()
		var selected:=LEGACY if slot_exists(LEGACY) else HUMAN
		if last.load(preference_path())==OK:
			var last_id: Variant=last.get_value("farm","last",selected)
			if last_id is int and last_id in [LEGACY,HUMAN,HILLS] and slot_exists(last_id): selected=last_id
		set_profile(selected)
		if selected==HILLS:
			plots.assign(initial_state.plots.duplicate(true))
			pig_data.clear()
			hen_data.clear()
			rooster_data.clear()
			chick_ages.clear()
			chick_data.clear()
			hens=0
			rooster_count=0
			coop_built=false
	save_available=not read_save(save_path).is_empty()
	if save_enabled and not save_available and slot_exists(profile) and save_blocked.is_empty():
		save_blocked="Unreadable save preserved. Choose My Farms."
	if sandbox_mode: print("SANDBOX LOAD exists=",FileAccess.file_exists(save_path)," backup=",FileAccess.file_exists(save_path+".bak")," valid=",save_available)
	session_active=not save_enabled
	rebuild_world()
	if save_enabled: open_menu(TITLE_MENU)
	queue_redraw()
	print("FARM_READY")
	if sandbox_mode: print("FULL_FARM_MODE")

func snapshot_state() -> Dictionary:
	return SaveSystem.snapshot_state(self)

func validate_state(data: Dictionary) -> bool:
	return SaveSystem.validate_state(self, data)

# Migrate a 0.6.x save without moving its crops or erasing its economy.
# Scale progress proportionally, keep ripe crops ripe, and extend the field.
func add_progression_defaults(old: Dictionary) -> Dictionary:
	return SaveSystem.add_progression_defaults(self, old)

# Preserve purchased fields and every existing crop.
func migrate_field_access(data: Dictionary) -> Dictionary:
	return SaveSystem.migrate_field_access(self, data)

func migrate_legacy_state(old: Dictionary) -> Dictionary:
	return SaveSystem.migrate_legacy_state(self, old)

func read_single_save(path: String) -> Dictionary:
	return SaveSystem.read_single_save(self, path)

func read_save(path: String) -> Dictionary:
	return SaveSystem.read_save(self, path)

func write_save(path: String) -> bool:
	return SaveSystem.write_save(self, path)

func invalidate_care_counts() -> void:
	hud_pet_counts.clear()
	hud_care_count=-1
	care_refresh_left=0.5

func hud_pets_left(parent: int) -> int:
	if not hud_pet_counts.has(parent):
		hud_pet_counts[parent]=petting_entries(parent,false).size()
	return hud_pet_counts[parent]

func hud_care_left() -> int:
	if hud_care_count<0:
		hud_care_count=int(PonyCare.pending(pony_state))
		# Count in place. The journal alone needs indexed rows.
		for kind in 6:
			var records:=animal_records(kind)
			for index in records.size():
				if not records[index].petted or not fully_cared(kind,index):
					hud_care_count+=1
		if profile==HILLS and orchard_level>0:
			var orchard_tasks:=OrchardState.tasks(self)
			hud_care_count+=orchard_tasks.x+orchard_tasks.y
	return hud_care_count

func save_progress() -> void:
	invalidate_care_counts()
	SaveSystem.save_progress(self)

func restore_state(data: Dictionary) -> bool:
	return SaveSystem.restore_state(self, data)

func rebuild_world() -> void:
	var assets: Dictionary={}
	if is_instance_valid(scene_3d):
		assets=scene_3d.shared_assets()
		remove_child(scene_3d)
		scene_3d.queue_free()
	scene_3d=FarmWorldScript.new()
	add_child(scene_3d)
	scene_3d.setup(self,assets)
	apply_settings()
	update_camera()

func apply_settings() -> void:
	var volume := -80.0 if sound_level==0 else linear_to_db(float(sound_level)/100.0)
	AudioServer.set_bus_volume_db(0,volume)
	if is_instance_valid(scene_3d): scene_3d.set_quality(graphics_quality)

func preference_path() -> String:
	return slot_prefix+("-sandbox" if sandbox_mode else "")+"-selection.cfg"

func slot_path(id: int) -> String:
	var base:=slot_prefix+("-full-farm" if sandbox_mode else "")
	return base+[".save","-human.save","-hills.save"][id]

func slot_exists(id: int) -> bool:
	for suffix in [""]+SaveSystem.BACKUPS:
		if FileAccess.file_exists(slot_path(id)+suffix): return true
	return false

func set_profile(id: int) -> void:
	profile=id
	ACTIVE_MAP=MAP_IDS[id]
	ACTIVE_RACE=RACE_IDS[id]
	save_path=slot_path(id)
	var positions:=GreenhillMap.plot_positions()
	for i in range(positions.size()):
		# The hills have a separate northern kitchen garden, preserving plot indices.
		initial_state.plots[i].uv=positions[i]+(Vector2(-11,-6) if id==HILLS else Vector2.ZERO)

func remember_profile() -> void:
	if not save_enabled or save_path!=slot_path(profile): return
	var cfg:=ConfigFile.new()
	cfg.set_value("farm","last",profile)
	if cfg.save(preference_path())!=OK: notice="Farm open. Could not remember selection."

func select_farm(id: int) -> void:
	if menu!=FARMS_MENU or id not in [LEGACY,HUMAN,HILLS]: return
	if id==LEGACY and not slot_exists(id): return
	if work_index>=0: return
	if session_active and profile==id:
		close_menu(false)
		return
	if session_active and save_enabled and not write_save(save_path):
		farm_error="Could not save this farm. Switch cancelled."
		return
	var previous:=profile
	var previous_block:=save_blocked
	var previous_status:=save_status
	var previous_available:=save_available
	var previous_session:=session_active
	set_profile(id)
	var exists:=slot_exists(id)
	var loaded:=read_save(save_path)
	if exists and loaded.is_empty():
		set_profile(previous)
		save_blocked=previous_block
		farm_error="Cannot read this farm. Its save is preserved."
		return
	session_active=false
	save_available=exists
	save_status=""
	if exists:
		if restore_state(loaded):
			session_active=true
			reset_save_history=false
			close_menu(false)
			if read_single_save(save_path).is_empty(): save_progress()
			notice="Welcome back!"
	else: start_new_session()
	if not session_active:
		set_profile(previous)
		save_blocked=previous_block
		save_status=previous_status
		save_available=previous_available
		session_active=previous_session
		farm_error="Farm unavailable. Previous farm retained."
		return
	invalidate_care_counts()
	farm_error=""
	if exists: remember_profile()

func start_new_session() -> void:
	if save_enabled and save_path==slot_path(profile):
		if profile==LEGACY or not save_blocked.is_empty(): return
		if slot_exists(profile) and menu!=NEW_GAME_MENU: return
	if not SaveSystem.refresh_block(self,save_path).is_empty():
		notice=save_blocked
		return
	var fresh := initial_state.duplicate(true)
	fresh.progression=true
	fresh.coop_built=false
	fresh.pen_built=false
	fresh.mill_built=false
	fresh.land_level=0
	fresh.seeds=6
	fresh.wheat_seeds=6
	fresh.feed=10*PIG_RATION
	fresh.hens=0
	fresh.rooster_count=0
	for key in ["hen_data","rooster_data","chick_data","chick_ages","chick_male"]: fresh[key].clear()
	fresh.pig_data.resize(1)
	if profile==HILLS:
		fresh.player=Vector2(2.3,5.25)
		if sandbox_mode:
			# Preserve the existing full-farm population and performance fixture.
			var starter: Dictionary=fresh.pig_data[0]
			starter.special_ania=false
			starter.protected=false
			starter.custom_name=false
			starter.name="Mangalitsa %d" % int(starter.id)
		else:
			# Only new Hills games: a mature breeding pair with a ready duck house.
			fresh.welcome_step=Welcome.ARRIVING
			fresh.merchant_day=1
			for key in STARTER_GIFT: fresh[key]=0
			fresh.pig_data.clear()
			fresh.coop_built=true
			var previous_id: int=next_bird_id
			next_bird_id=fresh.next_bird_id
			fresh.hen_data.append(new_bird("Hen",LivestockRules.POULTRY.growth))
			fresh.rooster_data.append(new_bird("Rooster",LivestockRules.POULTRY.growth))
			fresh.next_bird_id=next_bird_id
			next_bird_id=previous_id
			fresh.hens=1
			fresh.rooster_count=1
	if not fresh.pig_data.is_empty():
		fresh.pig_data[0].growth=3
		fresh.pig_data[0].age=3
	fresh.mode=HOE_MODE
	for i in range(fresh.plots.size()):
		fresh.plots[i].prepared=false
		fresh.plots[i].debris=(0 if i<6 else 1+(i%3)) if i<STARTER_PLOTS else 2+i%2
		fresh.plots[i].hardness=1 if i<STARTER_PLOTS else (2 if i<18 else 3)
		fresh.plots[i].vacant_days=0
	fresh.graphics_quality=graphics_quality
	fresh.sound_level=sound_level
	if sandbox_mode and profile==HILLS: fresh.pony_state=PonyCare.new_pony()
	if sandbox_mode and not FullFarm.populate(self,fresh):
		notice="Sandbox setup failed. Existing save preserved."
		return
	if not restore_state(fresh): return
	invalidate_care_counts()
	reset_save_history=save_enabled
	session_active=true
	close_menu()
	# Bootstrap a verified backup after the initial browser write, even on pause.
	if save_enabled and save_available and OS.has_feature("web"): first_backup_left=2.0
	notice="Full Farm Sandbox - all upgrades unlocked" if sandbox_mode else "Welcome to Greenhill Farm!"
	if sandbox_mode:
		print("FULL_FARM_READY gold=",gold," home=",house_level," bag=",bag_level," animals=",flock_size()+pig_data.size()+cow_data.size()+sheep_data.size())
		print("FULL_FARM_SAVE status=",save_status," available=",save_available," path=",save_path)
	remember_profile()
	print("FARM_SESSION_READY NEW")

func continue_session() -> void:
	var data := read_save(save_path)
	if data.is_empty():
		notice=save_blocked if not save_blocked.is_empty() else "No valid save found."
		save_available=false
		return
	if restore_state(data):
		reset_save_history=false
		session_active=true
		var recovered := read_single_save(save_path).is_empty()
		close_menu(false)
		if recovered: save_progress()
		notice="Recovered day %d from backup." % day if recovered else "Welcome back!"
		print("FARM_SESSION_READY CONTINUE")

func recovery_available() -> bool:
	return InventorySystem.recovery_available(self)

func request_recovery() -> void:
	InventorySystem.request_recovery(self)

func p(uv: Vector2) -> Vector2:
	return Vector2(480+(uv.x-uv.y)*39,114+(uv.x+uv.y)*24)

func world(pt: Vector2) -> Vector2:
	return Vector2((pt.x-480)/78+(pt.y-114)/48,(pt.y-114)/48-(pt.x-480)/78)

func update_camera(delta: float=0.0) -> void:
	screen = get_viewport_rect().size
	ui = clampf(minf(screen.x/420.0,screen.y/520.0),0.72,1.6)
	var area := Vector2(screen.x,maxf(1,screen.y-110*ui))
	view_scale = maxf(area.x/960,area.y/650)
	var visible_world := area/view_scale
	var center := p(player)-visible_world/2
	center.x = clampf(center.x,0,maxf(0,960-visible_world.x))
	center.y = clampf(center.y,0,maxf(0,650-visible_world.y))
	if visible_world.x > 960:
		center.x = (960-visible_world.x)/2
	if visible_world.y > 650:
		center.y = (650-visible_world.y)/2
	offset = Vector2(0,54*ui)-center*view_scale
	if is_instance_valid(scene_3d):
		scene_3d.update_scene(delta)

func camera_button_rect() -> Rect2:
	return FarmLayout.camera_rect(screen,ui)

func cycle_camera() -> void:
	if inside_home: return
	camera_mode=(camera_mode+1)%CAMERA_NAMES.size()
	notice="View: %s" % CAMERA_NAMES[camera_mode]
	queue_redraw()

func stick_center() -> Vector2:
	return joy_origin

func use_center() -> Vector2:
	return FarmLayout.use_center(screen,ui)

func set_joy(pt: Vector2) -> void:
	joy = ((pt-stick_center())/(37*ui)).limit_length(1.0)

func daily_care_rect() -> Rect2:
	return FarmLayout.daily_care_rect(screen,ui)

func call_next_rect() -> Rect2:
	return FarmLayout.call_next_rect(screen,ui)

func press(pt: Vector2,id: int) -> void:
	FarmInput.press(self, pt, id)

func release(id: int) -> void:
	FarmInput.release(self, id)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(scene_3d): save_progress()
		use_finger=NO_USE_FINGER
		finger=-99
		joy=Vector2.ZERO

func in_welcome() -> bool:
	return welcome_step!=Welcome.COMPLETE and session_active and menu<0

func advance_welcome(skip:bool=false) -> void:
	if not in_welcome(): return
	if welcome_step==Welcome.ARRIVING:
		day_elapsed=MERCHANT_ARRIVAL
		if day==PonyCare.ARRIVAL: settle_merchant_arrival()
		update_camera()
	if not skip and welcome_step!=Welcome.SUPPLIES:
		welcome_step+=1
	else:
		if day==PonyCare.ARRIVAL:
			welcome_step=Welcome.COMPLETE
			pony_state=PonyCare.new_pony()
			notice="Your pony is in the stable."
			notice_left=4.0
			update_camera()
			save_progress()
			queue_redraw()
			name_pony()
			return
		var overflow:=false
		for key in STARTER_GIFT:
			var count:int=STARTER_GIFT[key]
			var carried:=mini(count,bag_room(key))
			stock.put(self,"bag",key,stock.amount(self,"bag",key)+carried)
			if carried<count:
				overflow=true
				stock.put(self,"deliveries",key,stock.amount(self,"deliveries",key)+count-carried)
		welcome_step=Welcome.COMPLETE
		notice="Extra supplies at the delivery point." if overflow else "Received 14 feed and 12 seeds."
		notice_left=4.0
	save_progress()
	queue_redraw()

func name_pony() -> void:
	if pony_state.is_empty(): return
	naming_pony=true
	rename_bird={}
	rename_field.text=pony_state.name
	rename_dialog.popup_centered(Vector2i(280,140))
	rename_field.grab_focus()
	rename_field.select_all()

func _input(event: InputEvent) -> void:
	if naming_pony and rename_dialog.visible: return
	if animal_room==6 and menu<0 and PonyCare.near(self):
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:
			PonyCare.act(self,event.physical_keycode-KEY_1)
			return
		if (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT)) and event.pressed:
			for i in 5:
				if PonyCare.button(self,i).has_point(event.position):
					if event.device!=InputEvent.DEVICE_ID_EMULATION: PonyCare.act(self,i)
					return
	if in_welcome():
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]: advance_welcome()
			elif event.physical_keycode==KEY_ESCAPE: advance_welcome(true)
		elif (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT)) and event.pressed and event.device!=InputEvent.DEVICE_ID_EMULATION:
			FarmHud.welcome_press(self,event.position)
		return
	var previous:=menu
	FarmInput.handle_input(self, event)
	if event is InputEventKey and event.pressed and menu>=0 and previous!=menu: menu_keys.using_keys=true

func toolbar_slots() -> int:
	# The horizontal HUD already provides a separate backpack button.
	return BAG_SLOT if FarmLayout.landscape(screen) else TOOL_SLOTS

const HillsTerms=preload("res://UI/HillsTerms.gd")

func stock_label(value:String) -> String:
	return HillsTerms.label(value) if profile==HILLS else value

func visible_notice() -> String:
	return stock_label(notice) if notice_left>0.0 else ""

func _process(delta: float) -> void:
	if first_backup_left>0.0 and session_active and work_index<0:
		first_backup_left=maxf(0.0,first_backup_left-delta)
		if first_backup_left==0.0 and not FileAccess.file_exists(save_path+".bak"):
			save_progress()
	if naming_pony and rename_dialog.visible: return
	if in_welcome():
		if welcome_step==Welcome.ARRIVING:
			day_elapsed+=minf(delta,.05)
			if day_elapsed>=MERCHANT_ARRIVAL: advance_welcome()
			else: scene_3d.update_merchant()
		if screen!=get_viewport_rect().size:
			update_camera()
			queue_redraw()
		return
	var had_notice := notice_left>0.0
	# Presentation time continues in paused menus, independently of the farm clock.
	notice_left=maxf(0.0,notice_left-delta)
	var dt := minf(delta,.05)
	if menu>=0:
		var resized := screen!=get_viewport_rect().size
		if resized:
			screen=get_viewport_rect().size
			ui=clampf(minf(screen.x/420.0,screen.y/520.0),0.72,1.6)
		if resized or (had_notice and notice_left==0.0): queue_redraw()
	if menu==FARMS_MENU or menu==TITLE_MENU or menu==NEW_GAME_MENU or menu==SETTINGS_MENU or menu==HELP_MENU:
		return
	# Animals can finish eating or drinking between player actions.
	care_refresh_left-=delta
	if care_refresh_left<=0.0: invalidate_care_counts()
	save_tick+=delta
	if save_tick>=5.0 and work_index<0:
		save_tick=0.0
		save_progress()
	clock += dt
	day_elapsed+=dt
	settle_merchant_arrival()
	Production.tick(self,dt)
	if menu>=0:
		walking=false
		update_camera(dt)
		# User input and navigation redraw immediately. Only background changes
		# (animal care, production timers) need periodic menu refreshes.
		menu_refresh_left-=delta
		if menu_refresh_left<=0.0 or menu_buttons.is_empty():
			menu_refresh_left=0.15 if graphics_quality==0 else 0.10
			queue_redraw()
		return
	if work_index >= 0:
		walking=false
		work_elapsed += dt
		if not orchard_work_slot.is_empty():
			if not work_applied and work_elapsed >= work_duration:
				OrchardState.finish_harvest(self,orchard_work_slot)
				work_applied=true
		elif not work_applied and work_elapsed >= work_duration*.62:
			apply_work_batch(work_index,work_tool)
			work_applied=true
		if work_elapsed >= work_duration:
			work_index=-1
			work_tool=-1
			orchard_work_slot.clear()
			save_progress()
			# Holding USE repeats only valid nearby crop work; never opens a menu.
			if use_finger!=NO_USE_FINGER and (mode<3 or mode>=HOE_MODE) and joy.length()<.12 and not Input.is_action_pressed("ui_left") and not Input.is_action_pressed("ui_right") and not Input.is_action_pressed("ui_up") and not Input.is_action_pressed("ui_down") and not Input.is_physical_key_pressed(KEY_W) and not Input.is_physical_key_pressed(KEY_A) and not Input.is_physical_key_pressed(KEY_S) and not Input.is_physical_key_pressed(KEY_D):
				var next_plot := nearest_work_plot()
				if next_plot>=0:
					start_work(next_plot,mode)
				else:
					use_finger=NO_USE_FINGER
			else:
				use_finger=NO_USE_FINGER
		update_camera(dt)
		queue_redraw()
		return
	if home_edit:
		walking=false
		update_camera(dt)
		queue_redraw()
		return
	var before := player
	var keyboard := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	keyboard += Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var move := (joy+keyboard).limit_length(1.0)
	if inside_home:
		var home_before := home_position
		if move.length()>.12:
			var home_direction: Vector2=scene_3d.screen_move_direction(move)
			home_position=scene_3d.lodgings.move_local(home_position,home_direction*3.4*move.length()*dt) if animal_room>=0 else scene_3d.home.move_local(home_position,home_direction*3.4*move.length()*dt)
		var home_travel := home_position-home_before
		walking=home_travel.length()>.001
		if walking:
			facing=home_travel.normalized()
			walk_phase+=home_travel.length()*8.0
		update_camera(dt)
		queue_redraw()
		return
	walking=move.length()>.12
	if walking:
		var direction: Vector2=scene_3d.screen_move_direction(move)
		if riding: player=Riding.ride_step(self,direction*Riding.SPEED*move.length()*dt)
		else: player=scene_3d.move_on_ground(player,direction*4*move.length()*dt)
		target=player
		pending=-1
		pending_station=-1
	else:
		walking=false
		target=player
		pending=-1
		pending_station=-1
	var travel := p(player)-p(before)
	if travel.length()>.05 and work_index<0:
		facing=(player-before).normalized()
		walk_phase+=travel.length()*.18
	else:
		walking=false
	update_camera(dt)
	# Keep movement, targeting and effects smooth. Only throttle idle overlay draws.
	hud_refresh_left-=delta
	if walking or before!=player or finger!=-99 or clock<pet_until or FarmHud.precipitation_count(self)>0 or hud_refresh_left<=0.0 or (had_notice and notice_left==0.0):
		hud_refresh_left=0.0 if walking else 0.05
		queue_redraw()

func crop_days(crop: String) -> int:
	return CropSystem.crop_days(self, crop)

func crop_seed_count(crop: String) -> int:
	return CropSystem.crop_seed_count(self, crop)

func fertilize_plot(index: int) -> void:
	CropSystem.fertilize_plot(self, index)

func start_work(index: int,tool: int) -> void:
	if riding: return
	CropSystem.start_work(self, index, tool)

func tool_tier(tool: int) -> int:
	return CropSystem.tool_tier(self, tool)

func apply_work_batch(index: int,tool: int) -> void:
	CropSystem.apply_work_batch(self, index, tool)

func debris_resource(debris: int) -> String:
	return CropSystem.debris_resource(self, debris)

func debris_yield(bed: Dictionary) -> int:
	return CropSystem.debris_yield(self, bed)

func clear_debris(bed: Dictionary) -> bool:
	return CropSystem.clear_debris(self, bed)

func apply_tool(index: int,tool: int) -> void:
	CropSystem.apply_tool(self, index, tool)

func mill_feed(amount: int) -> void:
	InventorySystem.mill_feed(self, amount)

func queue_mill(kind: int,amount: int) -> void:
	InventorySystem.queue_mill(self, kind, amount)

func start_mill_job(kind: int,count: int) -> void:
	InventorySystem.start_mill_job(self, kind, count)

func finish_mill(persist: bool=true) -> void:
	InventorySystem.finish_mill(self, persist)

func collect_mill_feed() -> void:
	InventorySystem.collect_mill_feed(self)

func collect_mill_flour() -> void:
	InventorySystem.collect_mill_flour(self)

func plot_can_use(index: int,tool: int) -> bool:
	return CropSystem.plot_can_use(self, index, tool)

func nearest_work_plot() -> int:
	return CropSystem.nearest_work_plot(self)

func resolve_use_target() -> Vector2i:
	if inside_home: return Vector2i(-1,-1)
	if profile==HILLS and orchard_level>0:
		if OrchardState.near_book(self): return Vector2i(OrchardState.BOOK,-1)
		if not OrchardState.near(self).is_empty(): return Vector2i(OrchardState.MENU,-1)
	if player.distance_to(CARPENTER_POSITION)<1.10: return Vector2i(CARPENTER_MENU,-1)
	# Use the nearest eligible crop, while keeping existing object interaction radii.
	var nearest_station := -1
	var nearest_plot := nearest_work_plot()
	var distance := PLOT_USE_RANGE+.0001
	if nearest_plot>=0:
		distance=player.distance_to(Vector2(plots[nearest_plot].uv)+Vector2(.5,.5))
	for i in range(STATIONS.size()):
		if i>=3 and not coop_built: continue
		var d := player.distance_to(station_position(i))
		if d<distance and d<1.10:
			distance=d
			nearest_station=i
			nearest_plot=-1
	var cellar_distance := player.distance_to(CELLAR_POSITION)
	if cellar_built and cellar_distance<distance and cellar_distance<1.10:
		distance=cellar_distance
		nearest_station=CELLAR_MENU
		nearest_plot=-1
	var birds: Array=scene_3d.chickens
	for i in range(mini(hens,birds.size())):
		var bird: Node3D=birds[i]
		if not bird.visible: continue
		var d := player.distance_to(Vector2(bird.position.x,bird.position.z))
		if d<distance and d<.85:
			distance=d
			nearest_station=7+i
			nearest_plot=-1
	var young: Array=scene_3d.chicks
	for i in range(mini(chick_ages.size(),young.size())):
		var bird: Node3D=young[i]
		if not bird.visible: continue
		var d := player.distance_to(Vector2(bird.position.x,bird.position.z))
		if d<distance and d<.65:
			distance=d
			nearest_station=CHICK_MENU_BASE+i
			nearest_plot=-1
	for i in range(mini(rooster_count,scene_3d.rooster_models.size())):
		var bird: Node3D=scene_3d.rooster_models[i].root
		if not bird.visible: continue
		var d := player.distance_to(Vector2(bird.position.x,bird.position.z))
		if d<distance and d<.85:
			distance=d
			nearest_station=ROOSTER_MENU_BASE+i
			nearest_plot=-1
	for station in [Vector2i(PIG_FEED_MENU,0),Vector2i(PIG_WATER_MENU,1)]:
		var at: Vector2=scene_3d.pig_trough_position(station.y)
		var d := player.distance_to(at)
		if d<distance and d<1.10:
			distance=d
			nearest_station=station.x
			nearest_plot=-1
	var pen_distance := player.distance_to(pig_pen_position())
	if pen_distance<distance and pen_distance<1.10:
		distance=pen_distance
		nearest_station=PIG_PEN_MENU
		nearest_plot=-1
	for i in range(mini(pig_data.size(),scene_3d.pigs.size())):
		var pig: Node3D=scene_3d.pigs[i].root
		var d := player.distance_to(Vector2(pig.position.x,pig.position.z))
		if d<distance and d<.95:
			distance=d
			nearest_station=PIG_MENU_BASE+i
			nearest_plot=-1
	if cow_level>0:
		var ledger_distance := player.distance_to(COW_LEDGER_AT)
		if ledger_distance<.78: return Vector2i(COW_LEDGER,-1)
		if ledger_distance<distance and ledger_distance<1.10:
			distance=ledger_distance
			nearest_station=COW_LEDGER
			nearest_plot=-1
		for i in range(cow_data.size()):
			var cow_node: Node3D=scene_3d.animal_node(COW_KIND,i)
			if not is_instance_valid(cow_node): continue
			var d := player.distance_to(Vector2(cow_node.position.x,cow_node.position.z))
			if d<distance and d<1.1:
				distance=d
				nearest_station=COW_MENU_BASE+i
				nearest_plot=-1
	if sheep_level>0:
		var ledger_distance := player.distance_to(SHEEP_LEDGER_AT)
		if ledger_distance<.78: return Vector2i(SHEEP_LEDGER,-1)
		if ledger_distance<distance and ledger_distance<1.10:
			distance=ledger_distance
			nearest_station=SHEEP_LEDGER
			nearest_plot=-1
		for i in range(sheep_data.size()):
			var sheep_node: Node3D=scene_3d.animal_node(SHEEP_KIND,i)
			if not is_instance_valid(sheep_node): continue
			var d := player.distance_to(Vector2(sheep_node.position.x,sheep_node.position.z))
			if d<distance and d<1.1:
				distance=d
				nearest_station=SHEEP_MENU_BASE+i
				nearest_plot=-1
	# A sign or trough remains usable even with animals gathering nearby.
	for station in [3,4,5]:
		if coop_built and player.distance_to(station_position(station))<.48: return Vector2i(station,-1)
	if coop_built and player.distance_to(coop_ledger_position())<.78: return Vector2i(3,-1)
	if pen_distance<.78: return Vector2i(PIG_PEN_MENU,-1)
	for k in range(2):
		if player.distance_to(scene_3d.pig_trough_position(k))<.48: return Vector2i(PIG_FEED_MENU if k==0 else PIG_WATER_MENU,-1)
	return Vector2i(nearest_station,nearest_plot)

func begin_home_edit() -> void:
	if animal_room>=0 or not inside_home or menu>=0 or home_edit: return
	home_edit=true
	reset_home_controls()
	home_selected=HomeLayout.owned_ids(home_layout)[0]
	home_candidate=home_layout[home_selected].duplicate(true)
	refresh_home_edit()

func refresh_home_edit() -> void:
	if not home_edit: return
	home_edit_error=HomeLayout.reason(home_selected,home_candidate,home_layout,scene_3d.home.obstacles,home_position,HomeLayout.access_points(house_level),true,house_level)
	scene_3d.home.refresh_furniture()
	queue_redraw()

func home_edit_command(action: String) -> void:
	if not inside_home or not home_edit or menu>=0: return
	match action:
		"prev","next":
			var owned:=HomeLayout.owned_ids(home_layout)
			var index:=owned.find(home_selected)
			home_selected=owned[posmod(index+(1 if action=="next" else -1),owned.size())]
			home_candidate=home_layout[home_selected].duplicate(true)
		"left","right","up","down":
			var delta: Vector2i={"left":Vector2i.LEFT,"right":Vector2i.RIGHT,"up":Vector2i.UP,"down":Vector2i.DOWN}[action]
			home_candidate.cell=(Vector2i(home_candidate.cell)+delta).clamp(Vector2i.ZERO,Vector2i(HomeLayout.GRID_COUNT-1,HomeLayout.grid_depth(house_level)-1))
		"rotate": home_candidate.rotation=(int(home_candidate.rotation)+1)%4
		"place":
			refresh_home_edit()
			if not home_edit_error.is_empty(): return
			var committed_layout:=home_layout.duplicate(true)
			committed_layout[home_selected]=home_candidate.duplicate(true)
			if not HomeLayout.valid_layout(committed_layout,house_level):
				home_edit_error="Keep the entrance and all rooms accessible"
				scene_3d.home.refresh_furniture()
				queue_redraw()
				return
			home_layout=committed_layout
			end_home_edit()
			notice="Furniture placed."
			save_progress()
			return
		"cancel":
			end_home_edit()
			notice="Placement cancelled."
			return
		_: return
	refresh_home_edit()

func end_home_edit() -> void:
	home_edit=false
	home_candidate.clear()
	home_edit_error=""
	reset_home_controls()
	if is_instance_valid(scene_3d) and is_instance_valid(scene_3d.home): scene_3d.home.refresh_furniture()
	queue_redraw()

func enter_home() -> void:
	if riding: return
	if inside_home or work_index>=0 or player.distance_to(station_position(2))>1.3: return
	pony_at=Vector2.INF
	inside_home=true
	home_position=HalflingHome.SPAWN
	player=HOME_RETURN
	called_id=-1
	pet_call_parent=-1
	reset_home_controls()
	close_menu()
	scene_3d.camera_initialized=false
	update_camera()
	notice="Welcome home!"

func leave_home() -> void:
	if not inside_home: return
	if home_edit: end_home_edit()
	inside_home=false
	if animal_room<0: player=HOME_RETURN
	animal_room=-1
	reset_home_controls()
	close_menu()
	scene_3d.camera_initialized=false
	update_camera()
	notice="Back on the farm."

func reset_home_controls() -> void:
	target=player
	joy=Vector2.ZERO
	finger=-99
	use_finger=NO_USE_FINGER
	walking=false
	pending=-1
	pending_station=-1

func use_nearby() -> void:
	if menu>=0 or work_index>=0: return
	var chosen := resolve_use_target()
	if chosen.x==OrchardState.MENU:
		var slot:=OrchardState.near(self)
		var plant:Dictionary=orchard_plants.get(slot.get("id",""),{})
		if OrchardState.can_remove(self,slot):
			open_menu(OrchardState.REMOVE_MENU)
			return
		if not plant.is_empty() and plant.delivered_day>0 and mode==HARVEST_MODE:
			OrchardState.start_harvest(self,slot)
			return
		if not plant.is_empty() and plant.delivered_day>0 and mode in [1,3]:
			use_finger=NO_USE_FINGER
			if mode==1:
				if OrchardState.water(self,slot)==0: notice="This plant does not need water."
			elif not OrchardState.fertilize(self,slot): notice="Cannot fertilize this plant now."
			return
	if chosen.x>=0:
		open_menu(chosen.x)
	elif chosen.y>=0:
		pending=-1
		start_work(chosen.y,mode)
	else:
		use_finger=NO_USE_FINGER
		notice="This crop cannot be planted in "+SeasonSystem.season_name(day)+"." if mode==0 and not CropCatalog.in_season(selected_crop,SeasonSystem.season(day)) else ("Backpack is full. Store or sell items first." if bag_used()>=bag_capacity() and mode in [2,HARVEST_MODE] else "No suitable plot or object nearby.")

func open_menu(index: int) -> void:
	if index>=OrchardState.MENU:
		if index==OrchardState.BOOK and not OrchardState.near_book(self): return
		if index==OrchardState.MENU or index==OrchardState.REMOVE_MENU:
			var slot:=OrchardState.near(self)
			if slot.is_empty() or (index==OrchardState.REMOVE_MENU and not OrchardState.can_remove(self,slot)): return
			orchard_selected=slot.id
		else: orchard_selected=""
	elif menu==OrchardState.MENU or menu==OrchardState.REMOVE_MENU:
		orchard_selected=""
	menu_keys.reset()
	if index==FARMS_MENU:
		for id in range(3): occupied_slots[id]=slot_exists(id)
	if menu>=0 and LivestockPanel.is_ledger(self,menu) and index in [4,5,PIG_FEED_MENU,PIG_WATER_MENU,COOP_PRODUCTS_MENU,PIG_PRODUCTS_MENU,SELL_MENU,SELL_PIGS_MENU,PIG_BREED_MENU]:
		ledger_back_tab=husbandry_tab
	if index==CARPENTER_MENU:
		if inside_home or player.distance_to(CARPENTER_POSITION)>=1.10: return
		refresh_carpenter_quotes()
	if index==ORDER_BIRDS: order_animal_group=-1
	livestock_return_parent=-1
	notice_left=0.0
	menu_scroll_drag=false
	if is_instance_valid(shop_panel) and shop_panel.visible: shop_panel.reset()
	menu_touch_id=-99
	menu_touch_has_action=false
	if index==3 or index==PIG_PEN_MENU or index==COW_LEDGER or index==SHEEP_LEDGER:
		husbandry_tab=0
		livestock_filter=0
	menu_content_page=0
	menu_content_pages=1
	use_finger=NO_USE_FINGER
	menu=index
	menu_buttons.clear()
	menu_animal_id=-1
	if bird_kind()>=0:
		var selected := bird_record(bird_kind(),bird_index())
		if not selected.is_empty(): menu_animal_id=int(selected.id)
	sale_page=0
	quantity=1
	quantity_all=false
	target=player
	joy=Vector2.ZERO
	finger=-99
	walking=false
	pending=-1
	pending_station=-1
	queue_redraw()

func close_menu(persist: bool=true) -> void:
	menu_keys.reset()
	if is_instance_valid(shop_panel) and shop_panel.visible: shop_panel.reset()
	menu_scroll_drag=false
	menu_touch_id=-99
	menu_touch_has_action=false
	livestock_return_parent=-1
	finger=-99
	joy=Vector2.ZERO
	use_finger=NO_USE_FINGER
	menu=-1
	orchard_selected=""
	menu_animal_id=-1
	if persist: save_progress()
	menu_buttons.clear()
	queue_redraw()

func new_bird(kind: String,age: int) -> Dictionary:
	return AnimalSystem.new_bird(self, stock_label(kind), age)

func bird_kind() -> int:
	if menu>=SHEEP_MENU_BASE and menu<SHEEP_MENU_BASE+18: return SHEEP_KIND
	if menu>=COW_MENU_BASE and menu<COW_MENU_BASE+12: return COW_KIND
	if menu>=PIG_MENU_BASE and menu<PIG_MENU_BASE+PIG_CAPACITY: return 3
	if menu>=ROOSTER_MENU_BASE and menu<SELL_MENU: return 2
	if menu>=CHICK_MENU_BASE and menu<ROOSTER_MENU_BASE: return 1
	if menu>=7 and menu<CHICK_MENU_BASE: return 0
	return -1

func bird_index() -> int:
	if menu_animal_id>=0 and bird_kind()>=0:
		var records := animal_records(bird_kind())
		for i in range(records.size()):
			if int(records[i].id)==menu_animal_id: return i
		return -1
	match bird_kind():
		0: return menu-7
		1: return menu-CHICK_MENU_BASE
		2: return menu-ROOSTER_MENU_BASE
		3: return menu-PIG_MENU_BASE
		4: return menu-COW_MENU_BASE
		5: return menu-SHEEP_MENU_BASE
	return -1

func bird_record(kind: int,index: int) -> Dictionary:
	var records: Array[Dictionary]=hen_data
	if kind==1: records=chick_data
	elif kind==2: records=rooster_data
	elif kind==3: records=pig_data
	elif kind==COW_KIND: records=cow_data
	elif kind==SHEEP_KIND: records=sheep_data
	elif kind!=0: return {}
	if index<0 or index>=records.size(): return {}
	return records[index]

func setup_rename_dialog() -> void:
	rename_dialog=AcceptDialog.new()
	rename_dialog.title="Name your animal"
	rename_dialog.ok_button_text="Save"
	rename_dialog.add_cancel_button("Cancel")
	rename_field=LineEdit.new()
	rename_field.max_length=18
	rename_field.placeholder_text="Animal name"
	rename_field.custom_minimum_size=Vector2(230,44)
	rename_dialog.add_child(rename_field)
	add_child(rename_dialog)
	rename_dialog.confirmed.connect(save_bird_name)
	rename_dialog.canceled.connect(func(): naming_pony=false)
	rename_field.text_submitted.connect(func(_value: String): save_bird_name(); rename_dialog.hide())

func save_bird_name() -> void:
	var value := rename_field.text.strip_edges()
	if naming_pony:
		naming_pony=false
		if not pony_state.is_empty() and not value.is_empty():
			pony_state.name=value.left(18)
			save_progress()
			queue_redraw()
		return
	if not rename_bird.is_empty() and not bool(rename_bird.get("protected",false)) and not value.is_empty():
		rename_bird.name=value
		rename_bird.custom_name=true
		notice="Name saved."
		save_progress()
	queue_redraw()

func open_rename() -> void:
	naming_pony=false
	rename_bird=bird_record(bird_kind(),bird_index())
	if rename_bird.is_empty(): return
	if bool(rename_bird.get("protected",false)):
		rename_bird={}
		notice="This animal keeps her original name."
		return
	rename_field.text=str(rename_bird.name)
	rename_dialog.popup_centered(Vector2i(280,140))
	rename_field.grab_focus()
	rename_field.select_all()

func new_pig() -> Dictionary:
	return AnimalSystem.new_pig(self)

func pig_capacity() -> int:
	return AnimalSystem.pig_capacity(self)

func pig_reserved_places() -> int:
	return AnimalSystem.pig_reserved_places(self)

# Ledger positions follow the moving front gates, leaving the central entry free.
func coop_ledger_position() -> Vector2:
	return Vector2(9.25,12.0+1.55*float(coop_level-1))

func pig_pen_position() -> Vector2:
	return PIG_PEN_POSITION+Vector2(1.40,.85+3.2*float(pig_pen_level-1)) if pen_built else Vector2(-2.72,12.85)

func station_position(index: int) -> Vector2:
	return coop_ledger_position() if index==3 else Vector2(STATIONS[index])

func pig_feeder_capacity() -> int:
	return AnimalSystem.pig_feeder_capacity(self)

func upgrade_pig_pen() -> void:
	ConstructionSystem.upgrade_pig_pen(self)

func upgrade_pig_feeder() -> void:
	ConstructionSystem.upgrade_pig_feeder(self)

func has_boar() -> bool:
	return AnimalSystem.has_boar(self)

func sow_ready(index: int) -> bool:
	return AnimalSystem.sow_ready(self, index)

func breed_pig(index: int) -> void:
	AnimalSystem.breed_pig(self, index)

func pig_sale_price(index: int) -> int:
	return AnimalSystem.pig_sale_price(self, index)

func pending_pigs() -> int:
	return AnimalSystem.pending_pigs(self)

func order_pig(male: bool=false,adult: bool=false) -> void:
	TradeSystem.order_pig(self, male, adult)

func purchased_pig(male: bool,adult: bool) -> Dictionary:
	return AnimalSystem.purchased_pig(self, male, adult)

func pig_ration(index: int) -> int:
	return AnimalSystem.pig_ration(self, index)

func hungry_pig_portions() -> int:
	return AnimalSystem.hungry_pig_portions(self)

func hungry_pigs() -> int:
	return AnimalSystem.hungry_pigs(self)

func pig_refill_space() -> int:
	return AnimalSystem.pig_refill_space(self)

func pig_refill_amount() -> int:
	return AnimalSystem.pig_refill_amount(self)

func pig_carrot_amount() -> int:
	return AnimalSystem.pig_carrot_amount(self)

func feed_pig_carrots() -> void:
	AnimalSystem.feed_pig_carrots(self)

func refill_pigs() -> void:
	AnimalSystem.refill_pigs(self)

func next_hungry_pig() -> int:
	return AnimalSystem.next_hungry_pig(self)

func finish_pig_feed(index: int) -> bool:
	return AnimalSystem.finish_pig_feed(self, index)

func settle_pig_care() -> void:
	AnimalSystem.settle_pig_care(self)

func search_pig_truffle(index: int) -> bool:
	return AnimalSystem.search_pig_truffle(self, index)

func update_pigs_at_dawn() -> void:
	AnimalSystem.update_pigs_at_dawn(self)

func deliver_pigs() -> void:
	AnimalSystem.deliver_pigs(self)

func sell_pig(index: int) -> void:
	AnimalSystem.sell_pig(self, index)

func animal_records(kind: int) -> Array[Dictionary]:
	return AnimalSystem.animal_records(self, kind)

func animal_sale_value() -> int:
	return TradeSystem.animal_sale_value(self)

func animal_sale_count() -> int:
	return TradeSystem.animal_sale_count(self)

func toggle_animal_sale(kind: int,index: int) -> void:
	TradeSystem.toggle_animal_sale(self, kind, index)

func settle_animal_sales() -> void:
	TradeSystem.settle_animal_sales(self)

func animal_menu_id(kind: int,index: int) -> int:
	return int([7,CHICK_MENU_BASE,ROOSTER_MENU_BASE,PIG_MENU_BASE,COW_MENU_BASE,SHEEP_MENU_BASE][kind])+index

func called_pet_index() -> int:
	if called_id<0 or clock>call_until: return -1
	var records := animal_records(call_kind)
	for i in range(records.size()):
		if int(records[i].id)!=called_id or bool(records[i].petted): continue
		var animal: Node3D=scene_3d.animal_node(call_kind,i)
		if is_instance_valid(animal) and animal.visible and player.distance_to(Vector2(animal.position.x,animal.position.z))<=PET_RANGE: return i
	return -1

# Choose the closest visible animal that has not received today's affection.
# An already-petted animal never blocks a second eligible animal nearby.
func nearest_pet_target(only_unpetted: bool=true) -> Vector2i:
	var result := Vector2i(-1,-1)
	if not is_instance_valid(scene_3d): return result
	var best := PET_RANGE+.0001
	for kind in range(6):
		var records := animal_records(kind)
		for index in range(records.size()):
			if only_unpetted and bool(records[index].get("petted",false)): continue
			var animal: Node3D=scene_3d.animal_node(kind,index)
			if not is_instance_valid(animal) or not animal.visible: continue
			var distance := player.distance_to(Vector2(animal.position.x,animal.position.z))
			if distance<=PET_RANGE and distance<best:
				best=distance
				result=Vector2i(kind,index)
	return result

func collect_nearby() -> bool:
	return Products.use(self)

func interact_or_pet() -> void:
	if riding:
		Riding.toggle(self)
		return
	if menu>=0 or work_index>=0 or home_edit: return
	if animal_room>=0:
		scene_3d.lodgings.use(self)
		return
	if inside_home:
		match HalflingHome.action_at(home_position,house_level):
			"Leave home": leave_home()
			"Sleep": open_menu(2)
			"Pantry": open_menu(PANTRY_MENU)
			_: notice="Explore your home. Approach the bed or front door."
		return
	if profile==HILLS and scene_3d.winter_pond.use(self): return
	if profile!=LEGACY and (mode!=PET_MODE or nearest_pet_target().x<0) and Care.use(self): return
	var door:int=scene_3d.lodgings.entrance(self)
	if door>=0 and (mode!=PET_MODE or nearest_pet_target().x<0):
		called_id=-1
		pony_at=Vector2.INF
		animal_room=door
		inside_home=true
		home_position=scene_3d.lodgings.SPAWN
		pet_call_parent=-1
		reset_home_controls()
		close_menu()
		scene_3d.camera_initialized=false
		update_camera()
		notice=""
		return
	if mode!=PET_MODE and collect_nearby(): return
	if player.distance_to(CARPENTER_POSITION)<1.10:
		open_menu(CARPENTER_MENU)
		return
	if mode==PET_MODE:
		use_finger=NO_USE_FINGER
		var called := called_pet_index()
		var pet := Vector2i(call_kind,called) if called>=0 else nearest_pet_target()
		if pet.x>=0:
			pet_animal(pet.x,pet.y)
		else:
			var nearby := nearest_pet_target(false)
			if nearby.x>=0:
				notice="Nearby animals have already been petted today."
			else:
				# Keep management books, troughs, trade and other stations usable.
				var chosen := resolve_use_target()
				if chosen.x>=0: open_menu(chosen.x)
				else: notice="Move closer to an animal to pet it."
		return
	var index := called_pet_index()
	if index>=0: pet_animal(call_kind,index)
	else: use_nearby()

func petting_entries(parent: int,already_petted: bool) -> Array[Vector2i]:
	var result: Array[Vector2i]=[]
	var kinds := [5] if parent==SHEEP_LEDGER else ([4] if parent==COW_LEDGER else ([3] if parent==PIG_PEN_MENU else [0,1,2]))
	for kind in kinds:
		var records := animal_records(int(kind))
		for index in range(records.size()):
			if bool(records[index].get("petted",false))==already_petted:
				result.append(Vector2i(kind,index))
	return result

func fully_cared(kind: int,index: int) -> bool:
	var record := bird_record(kind,index)
	if record.is_empty(): return false
	var food: bool=bool(record.get("fed",false)) if kind>=3 else [index<fed,index<fed_chicks,index<fed_roosters][kind]
	var water: bool= sheep_watered if kind==SHEEP_KIND else (cow_watered if kind==COW_KIND else (pig_watered if kind==3 else [index<drunk_hens,index<drunk_chicks,index<drunk_roosters][kind]))
	return food and water and bool(record.petted) and (not animal_is_sick(record) or int(record.get("treatment_days",0))>0)

func daily_check_entries(parent: int,complete: bool) -> Array[Vector2i]:
	var result: Array[Vector2i]=[]
	var kinds := [5] if parent==SHEEP_LEDGER else ([4] if parent==COW_LEDGER else ([3] if parent==PIG_PEN_MENU else [0,1,2]))
	for kind in kinds:
		for index in range(animal_records(kind).size()):
			if fully_cared(kind,index)==complete: result.append(Vector2i(kind,index))
	return result

func pack_all_eggs() -> void:
	if merchant_pending: return
	var count := 0
	for k in range(4):
		count += TradeSystem.pack_product(self,"egg_%d" % k,egg_stock[k])
	notice="Packed %d eggs of all grades." % count
	menu_buttons.clear()
	save_progress()
	queue_redraw()

func call_next_animal(parent: int) -> void:
	if parent not in [3,PIG_PEN_MENU,COW_LEDGER,SHEEP_LEDGER] or work_index>=0: return
	var entries := petting_entries(parent,false)
	if entries.is_empty():
		notice="All animals in this pen have been petted today."
		return
	var chosen: Vector2i=entries[0]
	# Keep the outstanding call until that animal receives affection.
	for entry in entries:
		if int(bird_record(entry.x,entry.y).id)==called_id and clock<call_until:
			chosen=entry
			break
	call_animal(chosen.x,chosen.y)

func call_animal(kind: int,index: int) -> void:
	var record := bird_record(kind,index)
	if record.is_empty(): return
	if scene_3d.lodgings.sheltered(self,kind,record.id,scene_3d.visual_season):
		close_menu(menu>=0)
		notice="Resting inside. Visit the shelter."
		return
	if kind==0 and hen_brooding_slot(index)>=0:
		close_menu(menu>=0)
		notice="This hen is brooding. Approach her nest to pet her."
		return
	called_id=int(record.id)
	call_kind=kind
	mode=PET_MODE
	pet_call_parent=SHEEP_LEDGER if kind==SHEEP_KIND else (COW_LEDGER if kind==COW_KIND else (PIG_PEN_MENU if kind==3 else 3))
	call_until=clock+40.0
	call_target=player
	close_menu(menu>=0)
	mode=PET_MODE
	notice="Calling %s. Wait inside the pen or near its gate." % record.name

func gesture_at_animal(key:String,kind:int,index:int) -> void:
	if profile==LEGACY: return
	var node:Node3D=scene_3d.animal_node(kind,index)
	if not is_instance_valid(node): return
	var at:=node.position
	if animal_room>=0: at-=HalflingHome.ORIGIN
	scene_3d.gestures.play(self,key,Vector2(at.x,at.z))

func pet_animal(kind: int,index: int) -> void:
	var record := bird_record(kind,index)
	if record.is_empty() or bool(record.petted): return
	var animal: Node3D=scene_3d.animal_node(kind,index)
	if not is_instance_valid(animal) or not animal.visible or (home_position+Vector2(HalflingHome.ORIGIN.x,HalflingHome.ORIGIN.z) if animal_room>=0 else player).distance_to(Vector2(animal.position.x,animal.position.z))>PET_RANGE:
		call_animal(kind,index)
		return
	LivestockRules.pet(record)
	gesture_at_animal("pet",kind,index)
	pet_kind=kind
	pet_call_parent=SHEEP_LEDGER if kind==SHEEP_KIND else (COW_LEDGER if kind==COW_KIND else (PIG_PEN_MENU if kind==3 else 3))
	pet_fx=index
	pet_actor_id=record.id
	pet_until=clock+2
	called_id=-1
	notice="%s feels loved!" % record.name
	close_menu(false)
	save_progress()

func animal_is_sick(record: Dictionary) -> bool:
	return AnimalSystem.animal_is_sick(self, record)

func health_status(record: Dictionary) -> String:
	return AnimalSystem.health_status(self, record)

func advance_health(record: Dictionary,immune: bool,roll: float=-1.0) -> void:
	AnimalSystem.advance_health(self, record, immune, roll)

func medicine_key(kind: int) -> String:
	return AnimalSystem.medicine_key(self, kind)

func treat_animal(kind: int,index: int) -> bool:
	return AnimalSystem.treat_animal(self, kind, index)

func order_medicine(kind: int) -> void:
	TradeSystem.order_medicine(self, kind)

func has_care_records() -> bool:
	return profile==LEGACY or daily_care_unlocked

func care_line(kind: int,index: int) -> String:
	if not has_care_records(): return ""
	return AnimalSystem.care_line(self, kind, index)

func sick_count(pigs_only: bool=false) -> int:
	return AnimalSystem.sick_count(self, pigs_only)

func buy_daily_care() -> void:
	AnimalSystem.buy_daily_care(self)

func daily_bird_update(record: Dictionary,cared: bool) -> void:
	AnimalSystem.daily_bird_update(self, record, cared)

func egg_quality(value: int,roll: float) -> int:
	return AnimalSystem.egg_quality(self, value, roll)

func egg_value(counts: Array[int]) -> int:
	return AnimalSystem.egg_value(self, counts)

func visible_egg_quality(index: int) -> int:
	return AnimalSystem.visible_egg_quality(self, index)

func coop_capacity() -> int:
	return AnimalSystem.coop_capacity(self)

func incubation_capacity() -> int:
	return AnimalSystem.incubation_capacity(self)

func feeder_capacity() -> int:
	return AnimalSystem.feeder_capacity(self)

func refill_amount() -> int:
	return AnimalSystem.refill_amount(self)

func refill_feeder() -> void:
	AnimalSystem.refill_feeder(self)

func upgrade_feeder() -> void:
	ConstructionSystem.upgrade_feeder(self)

func upgrade_coop() -> void:
	ConstructionSystem.upgrade_coop(self)

func flock_size() -> int:
	return AnimalSystem.flock_size(self)

func pending_birds() -> int:
	return AnimalSystem.pending_birds(self)

func reserved_places() -> int:
	return AnimalSystem.reserved_places(self)

func total_fed() -> int:
	return AnimalSystem.total_fed(self)

func total_drunk() -> int:
	return AnimalSystem.total_drunk(self)

func care_busy() -> bool:
	return AnimalSystem.care_busy(self)

# kind: 0 hen, 1 chick, 2 rooster; task: 0 eat, 1 drink.
func next_care_visit() -> Vector3i:
	return AnimalSystem.next_care_visit(self)

func finish_care_visit(kind: int,index: int,task: int) -> void:
	AnimalSystem.finish_care_visit(self, kind, index, task)

func settle_pending_care() -> void:
	AnimalSystem.settle_pending_care(self)

func hen_index_by_id(parent_id: int) -> int:
	return AnimalSystem.hen_index_by_id(self, parent_id)

func hen_brooding_slot(index: int) -> int:
	return AnimalSystem.hen_brooding_slot(self, index)

func egg_parent_index(egg: Dictionary) -> int:
	return AnimalSystem.egg_parent_index(self, egg)

func incubatable_egg_index() -> int:
	return AnimalSystem.incubatable_egg_index(self)

func start_incubation() -> void:
	AnimalSystem.start_incubation(self)

func nest_storage_capacity() -> int:
	return AnimalSystem.nest_storage_capacity(self)

func hen_can_lay(index: int) -> bool:
	return AnimalSystem.hen_can_lay(self, index)

func has_available_rooster() -> bool:
	return AnimalSystem.has_available_rooster(self)

func lay_hen_egg(index: int) -> bool:
	return AnimalSystem.lay_hen_egg(self, index)

func day_phase() -> String:
	if day_elapsed>=NIGHT_AT: return "Night"
	if day_elapsed>=EVENING_AT: return "Evening"
	return "Daylight"

func regrow_weeds() -> void:
	CropSystem.regrow_weeds(self)

var dawn_production := false

func next_day() -> void:
	if riding or welcome_step!=0: return
	if merchant_pending:
		notice="Wait for the merchant to arrive before sleeping."
		return
	if work_index>=0:
		return
	# Capture changes since the last autosave before advancing the calendar.
	save_progress()
	use_finger=NO_USE_FINGER
	settle_pending_care()
	if feeder_level==1:
		# Basic bowl cannot hold overnight reserves; return unused grain.
		return_feed(stored_feed)
		stored_feed=0
	# Produce from yesterday's care before ageing, births and new-day feeding.
	if profile!=LEGACY: Care.dawn(self)
	var pairs:=Natural.plan(self)
	var first_egg:=nest_records.size()
	dawn_production=true
	for i in range(hens):
		lay_hen_egg(i)
	var trade_today := pending_order_value()>0 or shipment_value()>0 or animal_sale_value()>0
	update_pigs_at_dawn()
	update_cows_at_dawn()
	update_sheep_at_dawn()
	dawn_production=false
	pony_at=Vector2.INF
	PonyCare.dawn(pony_state)
	day+=1
	var orchard_changed:=OrchardState.dawn(self)
	pond_open_day=0
	Natural.finish(self,pairs)
	merchant_day=day if trade_today else 0
	merchant_pending=trade_today
	if profile==HILLS and not sandbox_mode and day==PonyCare.ARRIVAL and pony_state.is_empty():
		pony_cart=trade_today
		merchant_day=day
		welcome_step=Welcome.ARRIVING
		inside_home=false
		animal_room=-1
		reset_home_controls()
		scene_3d.camera_initialized=false
	feed_cows_from_reserve()
	feed_sheep_from_reserve()
	day_elapsed=0.0
	Production.finish_for_sleep(self)
	var completed_build := advance_construction()
	fertile_laid_today=false
	CropSystem.advance_day(self)
	var expired_crops: int = CropSystem.expire_for_season(self,day-1)
	regrow_weeds()
	weather=WeatherSystem.roll_for_day(day)
	if profile==LEGACY and weather==WeatherSystem.HOT: weather=WeatherSystem.SUNNY
	CropSystem.apply_rain(self,false)
	orchard_changed=OrchardState.rain(self) or orchard_changed
	if is_instance_valid(scene_3d): scene_3d.refresh_all_beds()
	for i in range(hens):
		daily_bird_update(hen_data[i],i<fed and i<drunk_hens)
		advance_health(hen_data[i],hen_brooding_slot(i)>=0)
	for i in range(rooster_count):
		daily_bird_update(rooster_data[i],i<fed_roosters and i<drunk_roosters)
		advance_health(rooster_data[i],false)
	for i in range(chick_data.size()):
		daily_bird_update(chick_data[i],i<fed_chicks and i<drunk_chicks)
		advance_health(chick_data[i],false)
	pet_fx=-1
	var stalled := chick_ages.size()>0 and mini(fed_chicks,drunk_chicks)<chick_ages.size()
	for i in range(chick_ages.size()-1,-1,-1):
		if i>=fed_chicks or i>=drunk_chicks:
			continue
		chick_ages[i]+=1
		if chick_ages[i]>=LivestockRules.POULTRY.growth:
			var male: bool=chick_male[i]
			var grown: Dictionary=chick_data[i]
			chick_data.remove_at(i)
			chick_ages.remove_at(i)
			chick_male.remove_at(i)
			scene_3d.remove_chick(i)
			if not bool(grown.custom_name):
				grown.name="%s %d" % [stock_label("Rooster" if male else "Hen"),int(grown.id)]
			if male:
				rooster_count+=1
				rooster_data.append(grown)
			else:
				hens+=1
				hen_data.append(grown)
	for i in range(incubating.size()-1,-1,-1):
		var parent := hen_index_by_id(incubating_hen_ids[i])
		if parent>=0 and parent>=fed: continue
		incubating[i]-=1
		if incubating[i]<=0:
			var mother_id:=incubating_hen_ids[i]
			chick_male.append(incubating_male[i])
			incubating.remove_at(i)
			incubating_hen_ids.remove_at(i)
			incubating_male.remove_at(i)
			incubation_quality.remove_at(i)
			chick_ages.append(0)
			chick_data.append(new_bird("Chick",0))
			if profile==HILLS and mother_id>0: chick_data.back().mother_id=mother_id
	if profile!=LEGACY and nest_records.size()>first_egg: Natural.brood(self,first_egg,randf())
	pair_signals=Natural.signals(self)
	fed=0
	fed_chicks=0
	fed_roosters=0
	drunk_hens=0
	drunk_chicks=0
	drunk_roosters=0
	feeding_requested=false
	watered=false
	notice=""
	if stalled:
		notice="Some chicks need feed and water to grow."
	if not pig_birth_notice.is_empty(): notice=pig_birth_notice
	if not cow_news.is_empty(): notice=cow_news
	if not sheep_news.is_empty(): notice=sheep_news
	if SeasonSystem.season_day(day)==1:
		notice=SeasonSystem.season_name(day)+" has begun."+((" %d crops withered." % expired_crops) if expired_crops>0 else "")
	elif weather==WeatherSystem.HOT and notice.is_empty():
		notice="Hot day! Animals need twice as much water."
	elif weather==WeatherSystem.RAINY and notice.is_empty():
		notice="Rainy morning! Your crops are watered."
	# New arrivals are counted before the daily automatic feeder queue starts.
	feeding_requested=stored_feed>0 and flock_size()>0
	if rooster_count>0 and profile!=HILLS:
		crow_until=clock+2.2
		if is_instance_valid(crow_audio):
			crow_audio.play()
	if welcome_step!=0: update_camera()
	if completed_build: rebuild_world()
	elif is_instance_valid(scene_3d):
		scene_3d.update_construction_crews()
		if orchard_changed: preload("res://Art/OrchardGround.gd").refresh_plants(scene_3d)
	save_progress()


func settle_merchant_arrival() -> void:
	TradeSystem.settle_merchant_arrival(self)

func order_bird(kind: int,male: bool=false) -> void:
	TradeSystem.order_bird(self, kind, male)

func sale_count() -> int:
	return TradeSystem.sale_count(self)

func sell_bird(index: int) -> void:
	TradeSystem.sell_bird(self, index)

func order_produce(kind: int) -> void:
	TradeSystem.order_produce(self, kind)

func pending_order_counts() -> Array[int]:
	return TradeSystem.pending_order_counts(self)

func order_paid_value(kind: int,count: int) -> int:
	return TradeSystem.order_paid_value(self,kind,count)

func pending_order_value() -> int:
	return TradeSystem.pending_order_value(self)

func cancel_order(kind: int,amount: int) -> void:
	TradeSystem.cancel_order(self, kind, amount)

func shipment_value() -> int:
	return TradeSystem.shipment_value(self)

func crop_sale_price(product: String,quoted: bool=false) -> int:
	return TradeSystem.crop_sale_price(self,product,quoted)

func produce_buy_price(kind: int) -> int:
	return TradeSystem.produce_buy_price(self,kind)

func withdraw_shipment(kind: int,amount: int) -> void:
	TradeSystem.withdraw_shipment(self, kind, amount)

func build_quote(kind: int) -> Vector2i:
	return ConstructionSystem.build_quote(self, kind)

func construction_site(kind: int) -> int:
	return ConstructionSystem.construction_site(self, kind)

func can_begin_build(kind: int) -> bool:
	return ConstructionSystem.can_begin_build(self, kind)

func sync_construction_summary() -> void:
	ConstructionSystem.sync_construction_summary(self)

func build_status(job: Dictionary) -> String:
	return ConstructionSystem.build_status(self, job)

func begin_build(kind: int) -> void:
	ConstructionSystem.begin_build(self, kind)

func complete_build(kind: int) -> void:
	ConstructionSystem.complete_build(self, kind)

func advance_construction() -> bool:
	return ConstructionSystem.advance_construction(self)

func upgrade_tool(index: int) -> void:
	CropSystem.upgrade_tool(self, index)

# Inventory counts are aggregated by item/egg grade. Each stack holds STACK_SIZE.
# Old saves may be over capacity; nothing is deleted. Remove items or upgrade.
func bag_count(key: String) -> int:
	return InventorySystem.bag_count(self, key)

func bag_keys() -> Array[String]:
	return InventorySystem.bag_keys(self)

func stack_slots(count: int) -> int:
	return InventorySystem.stack_slots(self, count)

func bag_used() -> int:
	return InventorySystem.bag_used(self)

func bag_capacity() -> int:
	return InventorySystem.bag_capacity(self)

func bag_room(key: String) -> int:
	return InventorySystem.bag_room(self, key)

func upgrade_bag() -> void:
	InventorySystem.upgrade_bag(self)

func delivery_item_count() -> int:
	return TradeSystem.delivery_item_count(self)

func collect_delivery() -> void:
	TradeSystem.collect_delivery(self)

func return_feed(amount: int) -> void:
	InventorySystem.return_feed(self, amount)

func collect_eggs() -> void:
	var prior:=eggs
	InventorySystem.collect_eggs(self)
	if profile==HILLS and eggs>prior: scene_3d.gestures.play(self,"egg",scene_3d.lodgings.BASKET)

func cellar_total() -> int:
	return InventorySystem.cellar_total(self)

func cellar_move(index: int,deposit: bool) -> void:
	InventorySystem.cellar_move(self, index, deposit)

func pantry_total() -> int:
	return InventorySystem.pantry_total(self)

func pantry_move(index: int,deposit: bool) -> void:
	InventorySystem.pantry_move(self, index, deposit)

func sale_amount(stock: int) -> int:
	return TradeSystem.sale_amount(self, stock)

func refresh_carpenter_quotes() -> void:
	carpenter_quotes.clear()
	for id in HomeLayout.SHOP_IDS:
		if not home_layout.has(id): carpenter_quotes[id]=HomeLayout.find_purchase_pose(id,home_layout,house_level)

func buy_furniture(id: String) -> bool:
	if menu!=CARPENTER_MENU or inside_home or player.distance_to(CARPENTER_POSITION)>=1.10: return false
	if id not in HomeLayout.SHOP_IDS or home_layout.has(id): return false
	var price: int=HomeLayout.DEFS[id].price
	if gold<price:
		notice="Not enough gold."
		return false
	var pose:=HomeLayout.find_purchase_pose(id,home_layout,house_level)
	if pose.is_empty():
		notice="No safe space in your home."
		return false
	var proposed:=home_layout.duplicate(true)
	proposed[id]=pose
	if not HomeLayout.valid_layout(proposed,house_level): return false
	gold-=price
	home_layout=proposed
	if is_instance_valid(scene_3d.home): scene_3d.home.refresh_furniture()
	notice=HomeLayout.DEFS[id].name+" is now in your home."
	refresh_carpenter_quotes()
	save_progress()
	queue_redraw()
	return true

func menu_action(action: int) -> void:
	# Common service action does not need the orchard action dispatcher.
	if action==MILL_SERVICE:
		if menu==0 and mill_built: open_menu(MILL_MENU)
		return
	if menu==OrchardState.BOOK and action!=-1 and action!=-4 and action!=-5: return
	if action==OrchardState.REMOVE_CONFIRM:
		OrchardState.remove_confirmed(self)
		return
	if action>=OrchardState.SHIP_BASE and action<OrchardState.TAKE_BASE+OrchardState.FRUITS.size():
		if profile!=HILLS: return
		var key:String=OrchardState.FRUITS[(action-OrchardState.SHIP_BASE)%OrchardState.FRUITS.size()]
		if action<OrchardState.RETURN_BASE and menu==SHIP_ADD_MENU and not merchant_pending:
			var count:int=TradeSystem.pack_product(self,key,sale_amount(bag_count(key)))
			notice="Packed %d products."%count
			save_progress()
		elif action>=OrchardState.RETURN_BASE and action<OrchardState.STORE_BASE and menu==SHIP_REMOVE_MENU:
			withdraw_shipment(TradeSystem.SHIPMENT_KEYS.find(key),quantity)
		elif action>=OrchardState.STORE_BASE and menu==CELLAR_MENU:
			OrchardState.fruit_cellar(self,key,action<OrchardState.TAKE_BASE)
		queue_redraw()
		return
	if action==OrchardState.HARVEST:
		if menu==OrchardState.MENU: OrchardState.start_harvest(self,OrchardState.selected(self))
		return
	if action==OrchardState.BUY:
		OrchardState.purchase(self)
		return
	if action in [OrchardState.WATER,OrchardState.FERTILIZE]:
		if menu==OrchardState.MENU:
			var slot:=OrchardState.selected(self)
			if action==OrchardState.WATER: OrchardState.water(self,slot)
			else: OrchardState.fertilize(self,slot)
		return
	if action==SMITH_MENU:
		if menu==2 and profile!=LEGACY: open_menu(SMITH_MENU)
		return
	if action==Riding.BUY:
		Riding.purchase(self)
		return
	if action in [95,797] and menu!=MILL_MENU: return
	if profile!=LEGACY and action in [50,60,99,100,134,1330,1331,1430,1431,135,136,137,1332,1432,1334,1434]: return
	queue_redraw()
	if action==FARMS_MENU and menu==TITLE_MENU:
		farm_error=""
		open_menu(FARMS_MENU)
		return
	if action>=SELECT_FARM and action<SELECT_FARM+3:
		select_farm(action-SELECT_FARM)
		return
	if menu==FARMS_MENU and action==-1:
		open_menu(TITLE_MENU)
		return
	if action==LivestockPanel.UPGRADES_ACTION:
		if LivestockPanel.is_ledger(self,menu):
			husbandry_tab=LivestockPanel.UPGRADE_TAB
			menu_content_page=0
			menu_buttons.clear()
			queue_redraw()
		return
	if action<=LivestockPanel.FILTER_BASE and action>LivestockPanel.FILTER_BASE-4:
		if LivestockPanel.is_ledger(self,menu) and husbandry_tab==1:
			livestock_filter=LivestockPanel.FILTER_BASE-action
			menu_content_page=0
			menu_buttons.clear()
			queue_redraw()
		return
	if LivestockPanel.is_select(action):
		if not LivestockPanel.is_ledger(self,menu) or husbandry_tab!=1: return
		var entry: Vector2i=LivestockPanel.entry_for(action)
		if entry not in LivestockPanel.entries(self,menu,livestock_filter): return
		var parent: int=menu
		var filter: int=livestock_filter
		var page: int=menu_content_page
		open_menu(animal_menu_id(entry.x,entry.y))
		livestock_return_parent=parent
		livestock_return_filter=filter
		livestock_return_page=page
		return
	if action in [1580,1581] and bird_kind()>=0 and livestock_return_parent>=0:
		var parent: int=livestock_return_parent
		var filter: int=livestock_return_filter
		var page: int=livestock_return_page
		open_menu(parent)
		husbandry_tab=1
		livestock_filter=filter
		menu_content_page=page
		return
	if action>=CARPENTER_BUY_BASE and action<CARPENTER_BUY_BASE+HomeLayout.SHOP_IDS.size():
		buy_furniture(HomeLayout.SHOP_IDS[action-CARPENTER_BUY_BASE])
		return
	if action==HalflingHome.HOME_ACTION and menu==2:
		if inside_home: leave_home()
		else: enter_home()
		return
	if action>=CELLAR_STORE_BASE and action<CELLAR_TAKE_BASE+CELLAR_KEYS.size():
		if menu==CELLAR_MENU:
			var deposit: bool=action<CELLAR_TAKE_BASE
			cellar_move(action-(CELLAR_STORE_BASE if deposit else CELLAR_TAKE_BASE),deposit)
		queue_redraw()
		return
	if action>=1630 and action<=1634:
		if action in [1630,1631] and menu==SOW_MENU:
			selected_crop="pumpkin"
			pumpkin_vertical=action==1631
			mode=0
			notice="Selected: Pumpkin seeds ("+("vertical" if pumpkin_vertical else "horizontal")+")"
			close_menu()
		elif action>=1632 and merchant_pending:
			notice="Wait for the merchant to arrive."
		elif action==1632 and menu==ORDER_SEEDS_MENU:
			var count: int = TradeSystem.place_item_order(self,"pumpkin_seeds",quantity)
			if count>0:
				notice="Ordered %d pumpkin seeds. Delivery tomorrow." % count
			else: notice="Not enough gold."
		elif action==1633 and menu==SHIP_ADD_MENU:
			var count: int = TradeSystem.pack_product(self,"pumpkins",sale_amount(stock.locations.bag.pumpkins))
			notice="Packed %d pumpkins." % count
		elif action==1634 and menu==SHIP_REMOVE_MENU:
			withdraw_shipment(15,quantity)
		save_progress()
		queue_redraw()
		return
	if (action>=1600 and action<=1607) or (action>=1610 and action<=1621) or (action>=1660 and action<=1667):
		var group_size: int = 3 if action>=1610 and action<=1621 else 2
		var offset: int = action-(1660 if action>=1660 else (1600 if action<1610 else 1610))
		var slot: int = offset%group_size
		var operation: int = offset/group_size
		var crop: String = (["onion","radish"] if action>=1660 else (["potato","cabbage"] if action<1610 else ["cucumber","strawberry","tomato"]))[slot]
		var rules: Dictionary = CropCatalog.rules(crop)
		var seed_key: String = str(rules.seed_key)
		var product: String = str(rules.product_key)
		if operation==0 and menu==SOW_MENU:
			selected_crop=crop
			mode=0
			notice="Selected: %s seeds" % crop
			close_menu()
		elif operation>0 and merchant_pending:
			notice="Wait for the merchant to arrive."
		elif operation==1 and menu==ORDER_SEEDS_MENU:
			var count: int = TradeSystem.place_item_order(self,seed_key,quantity)
			if count>0:
				notice="Ordered %d %s seeds. Delivery tomorrow." % [count,crop]
			else: notice="Not enough gold."
		elif operation==2 and menu==SHIP_ADD_MENU:
			var count: int = TradeSystem.pack_product(self,product,sale_amount(bag_count(product)))
			notice="Packed %d %s." % [count,product]
		elif operation==3 and menu==SHIP_REMOVE_MENU:
			withdraw_shipment(TradeSystem.SHIPMENT_KEYS.find(product),quantity)
		save_progress()
		queue_redraw()
		return
	if menu==DAILY_CARE_MENU and action not in [-1,-4,-5]: return
	if action==1500 and menu==2:
		open_menu(RESOURCE_CHEST_MENU)
		return
	if action>=1510 and action<1526:
		if menu==RESOURCE_CHEST_MENU: resource_chest_move((action-1510)%8,action<1518)
		queue_redraw()
		return
	if action>=1540 and action<1578:
		var kind := COW_KIND if action<1560 else SHEEP_KIND
		var index := action-(1540 if kind==COW_KIND else 1560)
		if menu==(COW_LEDGER if kind==COW_KIND else SHEEP_LEDGER) and husbandry_tab==PET_LIST_TAB:
			var record := bird_record(kind,index)
			if not record.is_empty() and not bool(record.petted): call_animal(kind,index)
		return
	if action==1581 and bird_kind() in [0,1,2,3]:
		animal_group=bird_kind()
		animal_parent=PIG_PEN_MENU if animal_group==3 else 3
		open_menu(ANIMAL_LIST_MENU)
		return
	if action==1580 and bird_kind() in [COW_KIND,SHEEP_KIND]:
		open_menu(COW_LEDGER if bird_kind()==COW_KIND else SHEEP_LEDGER)
		return
	if action>=1530 and action<=1534:
		if menu==ORDER_BIRDS:
			order_animal_group=action-1530 if action<1534 else -1
			menu_content_page=0
			menu_buttons.clear()
		queue_redraw()
		return
	if action>=1400 and action<1500:
		sheep_menu_action(action)
		queue_redraw()
		return
	if action>=1300 and action<1400:
		cow_menu_action(action)
		queue_redraw()
		return
	if action>=CANCEL_ANIMAL_SALE_BASE and action<CANCEL_ANIMAL_SALE_BASE+384:
		if menu==SHIP_SUMMARY_MENU and not merchant_pending:
			var kind := (action-CANCEL_ANIMAL_SALE_BASE)/64
			var index := (action-CANCEL_ANIMAL_SALE_BASE)%64
			var record := bird_record(kind,index)
			if not record.is_empty() and bool(record.get("for_sale",false)):
				toggle_animal_sale(kind,index)
				save_progress()
		queue_redraw()
		return
	if merchant_pending and (action in [10,11,13,20,23,43,44,45,98,138,804,805,806,807,809,810,813,814,817,818] or action in [90,91,92,93] or (menu==ORDER_CANCEL_MENU and action>=170 and action<170+ORDER_NAMES.size()) or (menu in [SHIP_REMOVE_MENU,SHIP_REMOVE_EGGS_MENU] and action>=180 and action<=186)):
		notice="Wait for the merchant to arrive."
		return
	if action==812:
		if menu==0: open_menu(ORDER_PRODUCE_MENU)
		return
	if action in [813,814]:
		if menu==ORDER_PRODUCE_MENU: order_produce(action-813)
		return
	if action==815:
		if menu==MILL_MENU: queue_mill(1,quantity)
		return
	if action==816:
		if menu==MILL_MENU: collect_mill_flour()
		return
	if action==817:
		if menu==SHIP_ADD_MENU:
			TradeSystem.pack_product(self,"flour",sale_amount(bag_count("flour")))
			save_progress()
			queue_redraw()
		return
	if action==818:
		if menu==SHIP_REMOVE_MENU: withdraw_shipment(7,quantity)
		return
	if action==819:
		if menu==1: open_menu(SHIP_SUMMARY_MENU)
		return
	if menu==DAILY_CARE_MENU and action not in [-1,-4,-5]: return
	if action==808:
		if menu==2: buy_daily_care()
		queue_redraw()
		return
	if action in [809,810]:
		if menu==ORDER_SUPPLIES_MENU: order_medicine(3 if action==809 else 0)
		queue_redraw()
		return
	if action==811:
		if bird_kind()>=0: treat_animal(bird_kind(),bird_index())
		queue_redraw()
		return
	if action==BUCKET_UPGRADE:
		if menu==SMITH_MENU and profile!=LEGACY: upgrade_tool(5)
		queue_redraw()
		return
	if action>=TOOL_UPGRADE_BASE and action<TOOL_UPGRADE_BASE+5:
		if menu==TOOLS_MENU: upgrade_tool(action-TOOL_UPGRADE_BASE)
		queue_redraw()
		return
	if action==Orchard.ACTION:
		if menu==BUILD_MENU and profile==HILLS: begin_build(Orchard.KIND)
		queue_redraw()
		return
	if action==789:
		begin_build(9)
		return
	if action>=790 and action<=793:
		cellar_move((action-790)%2,action<792)
		return
	if action>=761 and action<=768:
		begin_build(action-760)
		return
	if action>=780 and action<=787:
		pantry_move((action-780)%4,action<784)
		return
	if action==PET_CALL_NEXT:
		if menu in [3,PIG_PEN_MENU,COW_LEDGER,SHEEP_LEDGER] and husbandry_tab==PET_LIST_TAB: call_next_animal(menu)
		return
	if action>=PET_CALL_BASE and action<PET_CALL_BASE+256:
		if menu not in [3,PIG_PEN_MENU] or husbandry_tab!=PET_LIST_TAB: return
		var kind := (action-PET_CALL_BASE)/64
		var index := (action-PET_CALL_BASE)%64
		if (kind==3)!=(menu==PIG_PEN_MENU): return
		var record := bird_record(kind,index)
		if not record.is_empty() and not bool(record.petted): call_animal(kind,index)
		return
	if action in [241,242,243,244]:
		if not LivestockPanel.is_ledger(self,menu): return
		if husbandry_tab!=1 and action==242: livestock_filter=0
		husbandry_tab=action-241
		menu_content_page=0
		menu_buttons.clear()
		queue_redraw()
		return
	if action==-4 or action==-5:
		menu_content_page=clampi(menu_content_page+(-1 if action==-4 else 1),0,maxi(0,menu_content_pages-1))
		queue_redraw()
		return
	if action>=190 and action<=193 and menu==ANIMAL_LIST_MENU:
		var index := sale_page*4+action-190
		if index<animal_records(animal_group).size(): open_menu(animal_menu_id(animal_group,index))
		return
	if action>=170 and action<170+ORDER_NAMES.size() and menu==ORDER_CANCEL_MENU:
		cancel_order(action-170,quantity)
		save_progress()
		queue_redraw()
		return
	if action>=180 and action<=186 and menu in [SHIP_REMOVE_MENU,SHIP_REMOVE_EGGS_MENU]:
		withdraw_shipment(action-180,quantity)
		queue_redraw()
		return
	if action>=110 and action<=113 and menu==SELL_PIGS_MENU:
		sell_pig(sale_page*4+action-110)
		queue_redraw()
		return
	if action>=80 and action<=83 and menu>=SELL_HENS and menu<=SELL_ROOSTERS:
		sell_bird(sale_page*4+action-80)
		queue_redraw()
		return
	if action>=120 and action<=123 and menu==PIG_BREED_MENU:
		if profile==LEGACY: breed_pig(sale_page*4+action-120)
		queue_redraw()
		return
	match action:
		-1:
			if not session_active and save_enabled: open_menu(TITLE_MENU)
			else: close_menu()
		769: open_menu(BUILD_MENU)
		770: open_menu(LAND_MENU)
		771: notice="Clear land with your tools instead."
		772: open_menu(TOOLS_MENU)
		773: notice="Choose an individual tool upgrade."
		774,775,776:
			if progression:
				mode=HOE_MODE+action-774
				close_menu()
		779:
			mode=2
			notice="Selected: Sickle (wheat)"
			close_menu()
		788:
			mode=HARVEST_MODE
			notice="Selected: Harvest (vegetables)"
			close_menu()
		777: open_menu(PANTRY_MENU)
		778: open_menu(2)
		794:
			if cellar_built: open_menu(CELLAR_MENU)
		795: open_menu(BAG_UPGRADE_MENU)
		796: upgrade_bag()
		797: collect_mill_feed()
		798: open_menu(6)
		230: continue_session()
		231:
			if profile==LEGACY and save_enabled: open_menu(FARMS_MENU)
			elif save_available: open_menu(NEW_GAME_MENU)
			else: start_new_session()
		232: start_new_session()
		233: open_menu(SETTINGS_MENU)
		234: open_menu(TITLE_MENU)
		235:
			graphics_quality=1-graphics_quality
			apply_settings()
			save_progress()
		236:
			sound_level=(sound_level+25)%125
			apply_settings()
			save_progress()
		237: request_recovery()
		238: open_menu(HELP_MENU)
		239:
			save_progress()
			notice=save_status
		240: close_menu()
		-2:
			quantity_all=false
			quantity=maxi(1,quantity-1)
		-3:
			quantity_all=false
			quantity=mini(99,quantity+1)
		-6:
			if menu in [SHIP_ADD_MENU,SHIP_EGGS_MENU,RESOURCE_CHEST_MENU]: quantity_all=not quantity_all
		10,11:
			var count: int = TradeSystem.place_item_order(self,"seeds" if action==10 else "feed",quantity)
			notice="Ordered %d. Delivery tomorrow." % count if count>0 else "Not enough gold."
		13:
			var count: int = TradeSystem.place_item_order(self,"wheat_seeds",quantity)
			notice="Ordered %d wheat seeds. Delivery tomorrow." % count if count>0 else "Not enough gold."
		12: collect_delivery()
		20:
			var count: int = TradeSystem.pack_product(self,"carrots",sale_amount(bag_count("carrots")))
			notice="Packed %d carrots." % count
		23:
			var count: int = TradeSystem.pack_product(self,"wheat",sale_amount(bag_count("wheat")))
			notice="Packed %d wheat." % count
		150: open_menu(4)
		151: open_menu(5)
		152: open_menu(COOP_PRODUCTS_MENU)
		153:
			open_menu(3)
			husbandry_tab=ledger_back_tab
		154:
			animal_parent=3
			open_menu(ANIMAL_GROUP_MENU)
		155:
			animal_parent=PIG_PEN_MENU
			animal_group=3
			open_menu(ANIMAL_LIST_MENU)
		156,157,158:
			animal_group=action-156
			open_menu(ANIMAL_LIST_MENU)
		159: open_menu(animal_parent)
		160: open_menu(ANIMAL_LIST_MENU if animal_parent==PIG_PEN_MENU else ANIMAL_GROUP_MENU)
		161: call_animal(bird_kind(),bird_index())
		162: open_menu(PIG_WATER_MENU)
		163: open_menu(ANIMAL_LIST_MENU)
		164: open_menu(ANIMAL_GROUP_MENU)
		140: open_menu(ORDER_SEEDS_MENU)
		141: open_menu(ORDER_SUPPLIES_MENU)
		142: collect_delivery()
		143: open_menu(ORDER_SUMMARY_MENU)
		144: open_menu(ORDER_CANCEL_MENU)
		145: open_menu(SHIP_ADD_MENU)
		146: open_menu(SHIP_REMOVE_MENU)
		147: open_menu(SHIP_REMOVE_EGGS_MENU)
		148: open_menu(1)
		149: open_menu(ORDER_SUMMARY_MENU)
		21:
			if quantity_all and menu==SHIP_ADD_MENU: pack_all_eggs()
			else: open_menu(SHIP_EGGS_MENU)
		98: order_pig()
		804: order_pig(true,false)
		805: order_pig(false,true)
		806: order_pig(true,true)
		807: order_bird(1,true)
		99: refill_pigs()
		100:
			pig_watered=true
			notice="Fresh water for the pigs."
		101: open_menu(SELL_PIGS_MENU)
		102:
			open_menu(PIG_PEN_MENU)
			husbandry_tab=ledger_back_tab
		130:
			if profile==LEGACY: open_menu(PIG_BREED_MENU)
		131: upgrade_pig_pen()
		132: open_menu(PIG_FEED_MENU)
		133: upgrade_pig_feeder()
		134: feed_pig_carrots()
		135: open_menu(PIG_PRODUCTS_MENU)
		136:
			var count := mini(manure_ready,bag_room("manure"))
			stock.locations.bag.manure+=count
			manure_ready-=count
			notice="Collected %d fertilizer." % count
		137:
			var count := mini(truffles_ready,bag_room("truffles"))
			stock.locations.bag.truffles+=count
			truffles_ready-=count
			notice="Collected %d truffles." % count
			menu_buttons.clear()
		138:
			var count: int = TradeSystem.pack_product(self,"truffles",sale_amount(bag_count("truffles")))
			notice="Packed %d truffles." % count
		95: mill_feed(quantity)
		96,97:
			selected_crop="wheat" if action==97 else "carrot"
			mode=0
			notice="Selected: %s seeds" % selected_crop
			close_menu()
		90,91,92,93:
			if quantity_all and menu==SHIP_EGGS_MENU:
				pack_all_eggs()
				return
			var quality := action-90
			var count: int = TradeSystem.pack_product(self,"egg_%d" % quality,sale_amount(egg_stock[quality]))
			notice="Packed %d %s eggs." % [count,EGG_NAMES[quality]]
		94: open_menu(SHIP_ADD_MENU)
		22:
			gold+=cash_due
			cash_due=0
			notice="Sales earnings collected."
		30:
			close_menu()
			next_day()
		40:
			if profile!=HILLS: collect_eggs()
		41: start_incubation()
		42: open_menu(SELL_MENU)
		43: order_bird(2)
		44: order_bird(0)
		45: order_bird(1)
		46: open_menu(ORDER_BIRDS)
		47: open_menu(SELL_HENS)
		48: open_menu(SELL_CHICKS)
		49: open_menu(SELL_ROOSTERS)
		84:
			open_menu(SELL_MENU if menu!=SELL_MENU else 3)
			if menu==3: husbandry_tab=ledger_back_tab
		85: sale_page+=1
		86: sale_page=maxi(0,sale_page-1)
		87: open_menu(0)
		50: refill_feeder()
		51: upgrade_feeder()
		52: upgrade_coop()
		60:
			if not watered:
				watered=true
				drunk_hens=hens
				drunk_chicks=chick_ages.size()
				drunk_roosters=rooster_count
				notice="Fresh water for the whole flock."
				close_menu()
		70: pet_animal(bird_kind(),bird_index())
		73: open_rename()

	if action in [10,11,13,20,22,23,50,60,90,91,92,93,99,100,134,136,137,138]: save_progress()
	queue_redraw()

func setup_crow_audio() -> void:
	# Short, stylized synthesized crow, no external audio assets.
	var sample_rate := 22050
	var frames := int(float(sample_rate)*1.75)
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var phase := 0.0
	for i in range(frames):
		var t := float(i)/float(sample_rate)
		var pulse := 0.0
		var freq := 620.0
		if t<.24:
			pulse=sin(PI*t/.24)
			freq=590.0+t*450.0
		elif t>.31 and t<.55:
			pulse=sin(PI*(t-.31)/.24)
			freq=730.0
		elif t>.62:
			var u := clampf((t-.62)/1.08,0,1)
			pulse=sin(PI*u)*.94
			freq=850.0-320.0*u
		phase+=TAU*freq/float(sample_rate)
		var tone := sin(phase)+.36*sin(phase*2.0)+.18*sin(phase*3.0)
		var sample := int(clampf(tone*pulse*.31,-1,1)*32767.0)
		pcm.encode_s16(i*2,sample)
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=sample_rate
	wav.stereo=false
	wav.data=pcm
	crow_audio=AudioStreamPlayer.new()
	crow_audio.stream=wav
	crow_audio.volume_db=-12.0
	add_child(crow_audio)

func make_bird_voice(chick: bool) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(float(rate)*(.38 if chick else .52))
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var phase := 0.0
	for i in range(frames):
		var t := float(i)/float(rate)
		var pulse_time := fmod(t,.13 if chick else .18)
		var pulse_length := .095 if chick else .125
		var envelope := sin(PI*pulse_time/pulse_length) if pulse_time<pulse_length else 0.0
		var frequency := (1900.0+350.0*sin(t*19.0)) if chick else (340.0+160.0*sin(t*31.0))
		phase+=TAU*frequency/float(rate)
		var tone := sin(phase)+(.25 if chick else .48)*sin(phase*2.0)
		pcm.encode_s16(i*2,int(clampf(tone*envelope*.26,-1,1)*32767.0))
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	wav.data=pcm
	return wav

func make_pig_voice(young: bool) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(float(rate)*.62)
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var phase := 0.0
	for i in range(frames):
		var t := float(i)/float(rate)
		var pulse := fmod(t,.23)
		var envelope := sin(PI*pulse/.18) if pulse<.18 else 0.0
		var freq := (570.0+200.0*sin(t*25)) if young else (100.0+35.0*sin(t*34))
		phase+=TAU*freq/float(rate)
		var tone := sin(phase)+.45*sin(phase*2)+.18*sin(phase*3)
		pcm.encode_s16(i*2,int(clampf(tone*envelope*.26,-1,1)*32767.0))
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	wav.data=pcm
	return wav

func setup_pig_audio() -> void:
	pig_grunt=make_pig_voice(false)
	pig_squeal=make_pig_voice(true)
	pig_audio=AudioStreamPlayer.new()
	add_child(pig_audio)

func play_pig_voice(at: Vector3,young: bool) -> void:
	if clock<next_pig_sound or day_phase()=="Night" or not is_instance_valid(pig_audio) or pig_audio.playing: return
	var distance := player.distance_to(Vector2(at.x,at.z))
	if distance>7.5: return
	next_pig_sound=clock+randf_range(6,12)
	pig_audio.stream=pig_squeal if young else pig_grunt
	pig_audio.volume_db=-16-distance*2
	pig_audio.play()

func setup_flock_audio() -> void:
	cluck_sound=make_bird_voice(false)
	chick_sound=make_bird_voice(true)
	flock_audio=AudioStreamPlayer.new()
	flock_audio.volume_db=-17.0
	add_child(flock_audio)

func play_flock_voice(at: Vector3,chick: bool) -> void:
	if clock<next_flock_sound or day_phase()=="Night" or clock<crow_until: return
	if not is_instance_valid(flock_audio) or flock_audio.playing: return
	if player.distance_to(Vector2(at.x,at.z))>7.5: return
	next_flock_sound=clock+randf_range(5.5,11.0)
	flock_audio.volume_db=-17.0-player.distance_to(Vector2(at.x,at.z))*2.0
	flock_audio.stream=chick_sound if chick else cluck_sound
	flock_audio.pitch_scale=randf_range(.9,1.1)
	flock_audio.play()

func load_menu_icons() -> void:
	FarmMenus.load_menu_icons(self)

func icon_at(key: String,center: Vector2,size: float,muted: bool=false) -> void:
	FarmMenus.icon_at(self, key, center, size, muted)

func menu_detail_icon(index: int) -> String:
	return FarmMenus.menu_detail_icon(self, index)

func rounded_panel(rect: Rect2,fill: Color,border: Color,radius: int=10,thickness: int=1) -> void:
	FarmMenus.rounded_panel(self, rect, fill, border, radius, thickness)

func menu_action_icon(action: int) -> String:
	return FarmMenus.menu_action_icon(self, action)

func modern_button_color(enabled: bool,action: int) -> Color:
	return FarmMenus.modern_button_color(self, enabled, action)

func draw_modern_tab(rect: Rect2,label: String,action: int,active: bool) -> void:
	FarmMenus.draw_modern_tab(self, rect, label, action, active)

func menu_button(rect: Rect2,label: String,action: int,enabled: bool=true) -> void:
	FarmMenus.menu_button(self, rect, label, action, enabled)

func draw_bag_items(origin: Vector2,w: float,h: float) -> void:
	FarmMenus.draw_bag_items(self, origin, w, h)

func draw_menu_pagination(origin: Vector2,w: float,h: float) -> void:
	FarmMenus.draw_menu_pagination(self, origin, w, h)

func menu_wrap(value: String,width: float,size: int) -> Array[String]:
	return FarmMenus.menu_wrap(self, value, width, size)

func draw_menu() -> void:
	FarmMenus.draw_menu(self)

func label_at(text: String,at: Vector2,size: float=14.0,color: Color=Color("#fff2cf")) -> void:
	FarmHud.label_at(self, text, at, size, color)

func draw_station_tag(label: String,at: Vector2,icon_key: String="") -> void:
	FarmHud.draw_station_tag(self, label, at, icon_key)

func draw_plot_target(index: int) -> void:
	FarmHud.draw_plot_target(self, index)

func precipitation_count() -> int:
	return FarmHud.precipitation_count(self)

func draw_precipitation() -> void:
	FarmHud.draw_precipitation(self)

func _draw() -> void:
	if is_instance_valid(shop_panel) and not ShopCards.supports(self): shop_panel.hide()
	if in_welcome():
		FarmHud.draw_welcome(self)
		return
	FarmHud.draw_hud(self)
	if menu>=0: menu_keys.paint(self)

func cow_capacity() -> int:
	return AnimalSystem.cow_capacity(self)

func cow_pending() -> int:
	return AnimalSystem.cow_pending(self)

func cow_reserved_places() -> int:
	return AnimalSystem.cow_reserved_places(self)

func cow_sick_count() -> int:
	return AnimalSystem.cow_sick_count(self)

func cow_type(cow: Dictionary) -> String:
	return stock_label(AnimalSystem.cow_type(self, cow))

func new_cow(male: bool,adult: bool) -> Dictionary:
	return AnimalSystem.new_cow(self, male, adult)

func can_order_cow(kind: int) -> bool:
	return TradeSystem.can_order_cow(self, kind)

func order_cow(kind: int) -> void:
	TradeSystem.order_cow(self, kind)

func deliver_cows() -> void:
	AnimalSystem.deliver_cows(self)

func cow_hungry_portions() -> int:
	return AnimalSystem.cow_hungry_portions(self)

func cow_feeder_capacity() -> int:
	return AnimalSystem.cow_feeder_capacity(self)

func cow_refill_amount() -> int:
	return AnimalSystem.cow_refill_amount(self)

func feed_cows_from_reserve() -> void:
	AnimalSystem.feed_cows_from_reserve(self)

func cow_refill() -> void:
	AnimalSystem.cow_refill(self)

func dairy_birth_places() -> int:
	return LivestockRules.GOAT_BIRTH.birth_reserve if profile==HILLS else LivestockRules.SPECIES.cow.birth_reserve

func cow_breed_ready(index: int) -> bool:
	return AnimalSystem.cow_breed_ready(self, index)

func breed_cow(index: int) -> void:
	AnimalSystem.breed_cow(self, index)

func update_cows_at_dawn() -> void:
	AnimalSystem.update_cows_at_dawn(self)

func collect_cow_milk(index: int) -> void:
	AnimalSystem.collect_cow_milk(self, index)

func cow_menu_action(action: int) -> void:
	if action in [1310,1311] and menu in [BUILD_MENU,COW_LEDGER]: begin_build(action-1300)
	elif action>=1320 and action<=1323 and menu==ORDER_BIRDS: order_cow(action-1320)
	elif action==1324 and menu==ORDER_SUPPLIES_MENU: order_medicine(COW_KIND)
	elif action==1330 and menu==COW_LEDGER: cow_refill()
	elif action==1331 and menu==COW_LEDGER:
		cow_watered=true
		notice="Water trough filled."
	elif action==1332 and menu==COW_LEDGER:
		var count := mini(cow_manure_ready,bag_room("manure"))
		stock.locations.bag.manure+=count
		cow_manure_ready-=count
	elif action==1333 and menu==TOOLS_MENU and not milk_pail and gold>=150:
		gold-=150
		milk_pail=true
		notice="Milk Pail purchased."
	elif action==1334 and bird_kind()==COW_KIND: collect_cow_milk(bird_index())
	elif action==1335 and menu==SHIP_ADD_MENU and not merchant_pending:
		TradeSystem.pack_product(self,"milk",sale_amount(bag_count("milk")))
	elif action==1336 and menu==SHIP_REMOVE_MENU: withdraw_shipment(8,quantity)
	elif profile==LEGACY and action==1337 and bird_kind()==COW_KIND: breed_cow(bird_index())
	elif action==1338 and bird_kind()==COW_KIND: toggle_animal_sale(COW_KIND,bird_index())
	elif action==1339 and menu==COW_LEDGER: call_next_animal(COW_LEDGER)
	elif action>=1350 and action<1362 and menu==COW_LEDGER and action-1350<cow_data.size(): open_menu(COW_MENU_BASE+action-1350)
	save_progress()

# Sheep reuse the same mammal rules, with persistent fleece and possible twins.
func sheep_capacity() -> int:
	return AnimalSystem.sheep_capacity(self)

func sheep_pending() -> int:
	return AnimalSystem.sheep_pending(self)

func sheep_reserved_places() -> int:
	return AnimalSystem.sheep_reserved_places(self)

func sheep_sick_count() -> int:
	return AnimalSystem.sheep_sick_count(self)

func sheep_type(sheep: Dictionary) -> String:
	return stock_label(AnimalSystem.sheep_type(self, sheep))

func new_sheep(male: bool,adult: bool) -> Dictionary:
	return AnimalSystem.new_sheep(self, male, adult)

func can_order_sheep(kind: int) -> bool:
	return TradeSystem.can_order_sheep(self, kind)

func order_sheep(kind: int) -> void:
	TradeSystem.order_sheep(self, kind)

func deliver_sheep() -> void:
	AnimalSystem.deliver_sheep(self)

func sheep_hungry_portions() -> int:
	return AnimalSystem.sheep_hungry_portions(self)

func sheep_feeder_capacity() -> int:
	return AnimalSystem.sheep_feeder_capacity(self)

func sheep_refill_amount() -> int:
	return AnimalSystem.sheep_refill_amount(self)

func feed_sheep_from_reserve() -> void:
	AnimalSystem.feed_sheep_from_reserve(self)

func sheep_refill() -> void:
	AnimalSystem.sheep_refill(self)

func sheep_breed_ready(index: int) -> bool:
	return AnimalSystem.sheep_breed_ready(self, index)

func breed_sheep(index: int) -> void:
	AnimalSystem.breed_sheep(self, index)

func update_sheep_at_dawn() -> void:
	AnimalSystem.update_sheep_at_dawn(self)

func shear_sheep(index: int) -> void:
	AnimalSystem.shear_sheep(self, index)

func sheep_menu_action(action: int) -> void:
	if action in [1412,1413] and menu in [BUILD_MENU,SHEEP_LEDGER]: begin_build(action-1400)
	elif action>=1420 and action<=1423 and menu==ORDER_BIRDS: order_sheep(action-1420)
	elif action==1424 and menu==ORDER_SUPPLIES_MENU: order_medicine(SHEEP_KIND)
	elif action==1430 and menu==SHEEP_LEDGER: sheep_refill()
	elif action==1431 and menu==SHEEP_LEDGER:
		sheep_watered=true
		notice="Water trough filled."
	elif action==1432 and menu==SHEEP_LEDGER:
		var count := mini(sheep_manure_ready,bag_room("manure"))
		stock.locations.bag.manure+=count
		sheep_manure_ready-=count
	elif action==1433 and menu==TOOLS_MENU and not shears and gold>=fleece_tool_price:
		gold-=fleece_tool_price
		shears=true
		notice="Shears purchased."
	elif action==1434 and bird_kind()==SHEEP_KIND: shear_sheep(bird_index())
	elif action==1435 and menu==SHIP_ADD_MENU and not merchant_pending:
		TradeSystem.pack_product(self,"wool",sale_amount(bag_count("wool")))
	elif action==1436 and menu==SHIP_REMOVE_MENU: withdraw_shipment(9,quantity)
	elif profile==LEGACY and action==1437 and bird_kind()==SHEEP_KIND: breed_sheep(bird_index())
	elif action==1438 and bird_kind()==SHEEP_KIND: toggle_animal_sale(SHEEP_KIND,bird_index())
	elif action==1439 and menu==SHEEP_LEDGER: call_next_animal(SHEEP_LEDGER)
	elif action>=1450 and action<1468 and menu==SHEEP_LEDGER and action-1450<sheep_data.size(): open_menu(SHEEP_MENU_BASE+action-1450)
	save_progress()

func resource_chest_move(index: int,deposit: bool) -> void:
	InventorySystem.resource_chest_move(self, index, deposit)

func _exit_tree() -> void:
	for voice in [crow_audio,flock_audio,pig_audio]:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream=null
