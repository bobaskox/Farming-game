extends Node2D
const LivestockRules = preload("res://LivestockRules.gd")
# Native Godot 4 farm prototype. World coordinates are isometric grid cells.
var player := Vector2(4.5, 6.8)
var target := player
var plots: Array[Dictionary] = []
var trees := [Vector2(.3,1.1),Vector2(1.2,.4),Vector2(3.5,.4),Vector2(8.7,.3),Vector2(10.4,1.8),Vector2(10.5,4.7),Vector2(10,8.5),Vector2(7.8,10.2),Vector2(1,9.5),Vector2(.4,6.6)]
var grass: Array[Vector2] = []
var day := 1
# Cosmetic daylight cycle; sleeping remains available at any time.
const EVENING_AT := 150.0
const NIGHT_AT := 180.0
var day_elapsed := 0.0
const CAMERA_NAMES := ["Classic","Straight","Closer","Top"]
var camera_mode := 1
var fertile_laid_today := false
var flock_audio: AudioStreamPlayer
var cluck_sound: AudioStreamWAV
var chick_sound: AudioStreamWAV
var next_flock_sound := 5.0
var gold := 20
var seeds := 12
const START_WHEAT_SEEDS := 12
const START_FEED := 100
var wheat_seeds := START_WHEAT_SEEDS
var wheat := 0
var ordered_wheat_seeds := 0
var delivered_wheat_seeds := 0
var shipping_wheat := 0
const WHEAT_SEED_PRICE := 3
const CARROT_GROWTH := 6
const CARROT_YIELD := 3
const FERTILIZED_CARROT_YIELD := 5
const WHEAT_GROWTH := 8
const WHEAT_YIELD := 8
const WHEAT_PRICE := 2
const FEED_PER_WHEAT := 2
const MILL_POSITION := Vector2(2.95,9.65)
const MILL_MENU := 206
const SOW_MENU := 207
var selected_crop := "carrot"
var work_crop := "carrot"
var harvest_feedback := ""
var harvest_feedback_plot := -1
var harvest_feedback_until := 0.0
var mill_until := 0.0
const PIG_PEN_MENU := 208
const SELL_PIGS_MENU := 209
const PIG_MENU_BASE := 300
const PIG_CAPACITY := 20
const PIG_CAPACITIES := [4,8,12,20]
const PIG_PEN_PRICES := [300,700,1400]
const PIG_FEED_PRICES := [150,350]
const PIG_FEED_CAPACITIES := [0,48,112]
const PIG_PREGNANCY := 5
const PIG_RECOVERY := 3
const PIG_BREED_MENU := 210
const PIG_FEED_MENU := 211
const PIG_PRODUCTS_MENU := 212
const TRUFFLE_PRICE := 20
var pig_pen_level := 1
var pig_feeder_level := 1
var manure := 0
var manure_ready := 0
var truffles := 0
var truffles_ready := 0
var shipping_truffles := 0
var pig_birth_notice := ""
var pig_audio: AudioStreamPlayer
var pig_grunt: AudioStreamWAV
var pig_squeal: AudioStreamWAV
var next_pig_sound := 0.0
const PIGLET_PRICE := 30
const PIGLET_SELL := 18
const PIG_SELL := 75
const PIG_GROWTH := 6
const PIG_RATION := 2
const PIG_PEN_POSITION := Vector2(-3.8,13.0)
var pig_data: Array[Dictionary] = []
var ordered_pigs := 0
var ordered_male_chicks := 0
var ordered_male_piglets := 0
var ordered_sows := 0
var ordered_boars := 0
const ADULT_PIG_PRICE := 120
var pig_feed_reserve := 0
var pig_watered := false
const MAP_MIN := -8.0
const MAP_MAX := 30.0
const MAP_SIZE := MAP_MAX-MAP_MIN
const STATIONS := [Vector2(3.8,4.2),Vector2(5.5,7.6),Vector2(2.3,4.25),Vector2(8.1,8.85),Vector2(7.0,9.25),Vector2(9.8,9.25)]
const STATION_NAMES := ["Trading Post","Shipping Station","Home","Chicken Coop","Feed","Water"]
var carrots := 0
var eggs := 0
var feed := START_FEED
var ordered_seeds := 0
var ordered_feed := 0
var delivered_seeds := 0
var delivered_feed := 0
var shipping_carrots := 0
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
const COOP_CAPACITIES := [8,16,24,36]
const INCUBATION_CAPACITIES := [1,3,6,10]
const COOP_PRICES := [200,500,1000]
const FEEDER_PRICES := [100,250]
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
const ORDER_NAMES := ["Carrot seeds","Wheat seeds","Feed","Hens","Female chicks","Roosters","Female piglets","Male chicks","Male piglets","Sows","Boars","Pig medicine","Poultry medicine","Carrots","Wheat","Female calf","Male calf","Cow","Bull","Cow medicine","Female lamb","Male lamb","Ewe","Ram","Sheep medicine"]
const ORDER_PRICES := [2,3,2,24,9,20,30,9,30,120,120,30,15,7,4,250,250,500,450,50,150,150,300,250,30]
var merchant_day := 0
var merchant_pending := false
const MERCHANT_ARRIVAL := 8.0
const CARROT_BUY_PRICE := 7
const WHEAT_BUY_PRICE := 4
const FLOUR_PRICE := 3
const MILL_QUEUE_LIMIT := 20
const ORDER_PRODUCE_MENU := 254
const SHIP_SUMMARY_MENU := 255
const CANCEL_ANIMAL_SALE_BASE := 900
var mill_queue: Array[Dictionary]=[]
var flour := 0
var shipping_flour := 0
var mill_flour_ready := 0
var mill_kind := 0
var ordered_carrots := 0
var ordered_wheat := 0
var delivered_carrots := 0
var delivered_wheat := 0
var sale_page := 0
const CHICK_MENU_BASE := 100
const CHICK_SELL_PRICE := 6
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
var pet_fx := -1
var pet_until := 0.0
var feeding_requested := false
var drunk_hens := 0
var drunk_chicks := 0
var drunk_roosters := 0
var pending_station := -1
var menu := -1
var menu_animal_id := -1
var quantity := 1
var quantity_all := false
var menu_buttons: Array[Dictionary] = []
var menu_content_page := 0
var menu_content_pages := 1
var menu_ui := 1.0
const TITLE_MENU := 225
const SETTINGS_MENU := 226
const NEW_GAME_MENU := 227
const HELP_MENU := 228
const SAVE_PATH := "user://greenhill.save"
const SAVE_SCHEMA := 13
const SAVE_FIELDS := ["resource_chest","sheep_level","sheep_feeder_level","sheep_feed_reserve","sheep_manure_ready","wool","shipping_wool","sheep_medicine","ordered_sheep_medicine","delivered_sheep_medicine","ordered_female_lambs","ordered_male_lambs","ordered_ewes","ordered_rams","sheep_watered","shears","sheep_data","cow_level","cow_feeder_level","cow_feed_reserve","cow_manure_ready","milk","shipping_milk","cow_medicine","ordered_cow_medicine","delivered_cow_medicine","ordered_female_calves","ordered_male_calves","ordered_cows","ordered_bulls","cow_watered","milk_pail","cow_data","construction_jobs","merchant_pending","mill_queue","flour","shipping_flour","mill_flour_ready","mill_kind","ordered_carrots","ordered_wheat","delivered_carrots","delivered_wheat","daily_care_unlocked","pig_medicine","poultry_medicine","ordered_pig_medicine","ordered_poultry_medicine","delivered_pig_medicine","delivered_poultry_medicine","incubating_hen_ids","ordered_male_chicks","ordered_male_piglets","ordered_sows","ordered_boars","hoe_level","watering_level","sickle_level","axe_level","pick_level","wood","stone","fiber","cellar_built","progression","coop_built","pen_built","mill_built","house_level","land_level","tool_level","construction_kind","construction_days","mill_pending","mill_seconds","pantry_carrots","pantry_wheat","pantry_feed","pantry_seeds","bag_level","cellar_carrots","cellar_wheat","mill_ready","day","camera_mode","gold","seeds","wheat_seeds","wheat","ordered_wheat_seeds","delivered_wheat_seeds","shipping_wheat","pig_pen_level","pig_feeder_level","manure","manure_ready","truffles","truffles_ready","shipping_truffles","ordered_pigs","pig_feed_reserve","carrots","eggs","feed","ordered_seeds","ordered_feed","delivered_seeds","delivered_feed","shipping_carrots","shipping_eggs","cash_due","nest_eggs","fertile_eggs","hens","rooster_count","coop_level","feeder_level","stored_feed","merchant_day","fed_chicks","fed_roosters","ordered_hens","ordered_chicks","ordered_roosters","fed","next_bird_id","drunk_hens","drunk_chicks","drunk_roosters","mode","relief_day","graphics_quality","sound_level","fertile_laid_today","pig_watered","watered","feeding_requested","plots","pig_data","nest_records","egg_stock","egg_shipping","incubation_quality","incubating","incubating_male","chick_ages","chick_male","hen_data","chick_data","rooster_data","player","day_elapsed","selected_crop"]
const SAVE_INT_FIELDS := ["sheep_level","sheep_feeder_level","sheep_feed_reserve","sheep_manure_ready","wool","shipping_wool","sheep_medicine","ordered_sheep_medicine","delivered_sheep_medicine","ordered_female_lambs","ordered_male_lambs","ordered_ewes","ordered_rams","cow_level","cow_feeder_level","cow_feed_reserve","cow_manure_ready","milk","shipping_milk","cow_medicine","ordered_cow_medicine","delivered_cow_medicine","ordered_female_calves","ordered_male_calves","ordered_cows","ordered_bulls","flour","shipping_flour","mill_flour_ready","mill_kind","ordered_carrots","ordered_wheat","delivered_carrots","delivered_wheat","pig_medicine","poultry_medicine","ordered_pig_medicine","ordered_poultry_medicine","delivered_pig_medicine","delivered_poultry_medicine","ordered_male_chicks","ordered_male_piglets","ordered_sows","ordered_boars","hoe_level","watering_level","sickle_level","axe_level","pick_level","wood","stone","fiber","house_level","land_level","tool_level","construction_kind","construction_days","mill_pending","pantry_carrots","pantry_wheat","pantry_feed","pantry_seeds","bag_level","cellar_carrots","cellar_wheat","mill_ready","day","camera_mode","gold","seeds","wheat_seeds","wheat","ordered_wheat_seeds","delivered_wheat_seeds","shipping_wheat","pig_pen_level","pig_feeder_level","manure","manure_ready","truffles","truffles_ready","shipping_truffles","ordered_pigs","pig_feed_reserve","carrots","eggs","feed","ordered_seeds","ordered_feed","delivered_seeds","delivered_feed","shipping_carrots","shipping_eggs","cash_due","nest_eggs","fertile_eggs","hens","rooster_count","coop_level","feeder_level","stored_feed","merchant_day","fed_chicks","fed_roosters","ordered_hens","ordered_chicks","ordered_roosters","fed","next_bird_id","drunk_hens","drunk_chicks","drunk_roosters","mode","relief_day","graphics_quality","sound_level"]
const SAVE_ARRAY_FIELDS := ["sheep_data","cow_data","construction_jobs","mill_queue","incubating_hen_ids","plots","pig_data","nest_records","egg_stock","egg_shipping","incubation_quality","incubating","incubating_male","chick_ages","chick_male","hen_data","chick_data","rooster_data"]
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
var resource_chest := {"wood":0,"stone":0,"fiber":0,"manure":0,"pig_medicine":0,"poultry_medicine":0,"cow_medicine":0,"sheep_medicine":0}
var order_animal_group := -1
const SHEEP_KIND := 5
const SHEEP_LEDGER := 257
const SHEEP_MENU_BASE := 450
const SHEEP_SITE := Vector2(20,23)
const SHEEP_LEDGER_AT := Vector2(20,26.7)
const SHEEP_FEED_PRICES := [150,350]
const SHEEP_FEED_CAPS := [0,36,84]
var sheep_level := 0
var sheep_feeder_level := 1
var sheep_feed_reserve := 0
var sheep_manure_ready := 0
var wool := 0
var shipping_wool := 0
var sheep_medicine := 0
var ordered_sheep_medicine := 0
var delivered_sheep_medicine := 0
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
const COW_FEED_PRICES := [150,350]
const COW_FEED_CAPS := [0,48,112]
var cow_level := 0
var cow_feeder_level := 1
var cow_feed_reserve := 0
var cow_manure_ready := 0
var milk := 0
var shipping_milk := 0
var cow_medicine := 0
var ordered_cow_medicine := 0
var delivered_cow_medicine := 0
var ordered_female_calves := 0
var ordered_male_calves := 0
var ordered_cows := 0
var ordered_bulls := 0
var cow_watered := false
var milk_pail := false
var cow_data: Array[Dictionary]=[]
var cow_news := ""
const DAILY_CARE_PRICE := 100
const PIG_MEDICINE_PRICE := 30
const POULTRY_MEDICINE_PRICE := 15
const ILLNESS_CHANCE := .02
const TREATMENT_DAYS := 2
var daily_care_unlocked := false
var pig_medicine := 0
var poultry_medicine := 0
var ordered_pig_medicine := 0
var ordered_poultry_medicine := 0
var delivered_pig_medicine := 0
var delivered_poultry_medicine := 0
# Headless regression fixtures use explicit rolls; live games use random dawn rolls.
var illness_rolls_enabled := true
const CELLAR_POSITION := Vector2(-5.65,5.1)
const BAG_CAPS := [12,24,36,48]
const BAG_PRICES := [100,300,700]
const STACK_SIZE := 20
const CELLAR_CAP := 200
var bag_level := 1
var cellar_built := false
var cellar_carrots := 0
var cellar_wheat := 0
var mill_ready := 0
const HOE_MODE := 5
const AXE_MODE := 6
const PICK_MODE := 7
const HARVEST_MODE := 8
const BUILD_NAMES := ["","Chicken coop","Pig enclosure","Hand quern","Home expansion","Coop expansion","Pen expansion","Chicken feeder","Pig feeder","Root cellar","Cowshed","Cow feeder","Sheep barn","Sheep feeder"]
const HOUSE_NAMES := ["Little burrow","Cozy burrow","Spacious burrow","Hillside estate"]
const HOUSE_PRICES := [120,350,850]
const HOUSE_DAYS := [2,3,5]
const LAND_COUNTS := [6,12,24]
const TOOL_KEYS := ["hoe_level","watering_level","sickle_level","axe_level","pick_level"]
const TOOL_NAMES := ["Hoe","Watering can","Sickle","Axe","Pickaxe"]
const TOOL_ICONS := ["hoe","can","sickle","axe","pickaxe"]
const TOOL_PRICES := [[90,250],[100,250],[120,300],[150,350],[150,350]]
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
var wood := 0
var stone := 0
var fiber := 0
var construction_kind := 0 # Compatibility mirror of first job.
var construction_days := 0
const MAX_BUILDS := 2
var construction_jobs: Array[Dictionary]=[]
var mill_pending := 0
var mill_seconds := 0.0
var pantry_carrots := 0
var pantry_wheat := 0
var pantry_feed := 0
var pantry_seeds := 0
var relief_day := 0
var graphics_quality := 1
var sound_level := 100
var initial_state: Dictionary={}
var save_available := false
var session_active := false
var save_enabled := false
var save_tick := 0.0
var save_status := ""
var husbandry_tab := 0
var pet_call_parent := -1
var menu_styles: Dictionary={}
const COZY_CREAM := Color("#f5e2b9")
const COZY_INK := Color("#533a28")
const COZY_WOOD := Color("#9b633c")
const COZY_EDGE := Color("#bc8d56")
const COZY_LIGHT := Color("#fff1d2")
const COZY_GREEN := Color("#a8c987")
const PET_CALL_BASE := 500
const PET_CALL_NEXT := 245
const PET_LIST_TAB := 3
var save_path := SAVE_PATH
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
var notice := "Drag in lower third to move. USE to interact."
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
	"carrot_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3L22 3L20 9Q26 12 28 24Q28 29 23 30H9Q4 29 4 24Q6 13 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\" stroke-linejoin=\"round\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2.3\" stroke-linecap=\"round\"/><path d=\"M8 23Q8 27 11 28\" fill=\"none\" stroke=\"#f0d7a5\" stroke-width=\"1.5\"/><rect x=\"9\" y=\"12\" width=\"14\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\" stroke=\"#a27a4c\" stroke-width=\".8\"/><path d=\"M16 16Q21 15 21 19L12 24Q10 25 11 22L14 17Z\" fill=\"#e88a39\" stroke=\"#a85424\" stroke-width=\".7\"/><path d=\"M17 16L17 13M18 16L21 13M16 16L14 13\" stroke=\"#4f8547\" stroke-width=\"1.6\" stroke-linecap=\"round\"/></svg>",
	"wheat_seed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3L22 3L20 9Q26 12 28 24Q28 29 23 30H9Q4 29 4 24Q6 13 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\" stroke-linejoin=\"round\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2.3\" stroke-linecap=\"round\"/><path d=\"M8 23Q8 27 11 28\" fill=\"none\" stroke=\"#f0d7a5\" stroke-width=\"1.5\"/><rect x=\"9\" y=\"12\" width=\"14\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\" stroke=\"#a27a4c\" stroke-width=\".8\"/><path d=\"M16 24V14\" stroke=\"#997039\" stroke-width=\"1.1\"/><g fill=\"#e1ae47\" stroke=\"#a27a35\" stroke-width=\".5\"><ellipse cx=\"16\" cy=\"15\" rx=\"1.4\" ry=\"2.4\"/><ellipse cx=\"13.8\" cy=\"18\" rx=\"1.4\" ry=\"2.5\" transform=\"rotate(-38 13.8 18)\"/><ellipse cx=\"18.2\" cy=\"18\" rx=\"1.4\" ry=\"2.5\" transform=\"rotate(38 18.2 18)\"/><ellipse cx=\"13.8\" cy=\"21\" rx=\"1.4\" ry=\"2.5\" transform=\"rotate(-38 13.8 21)\"/><ellipse cx=\"18.2\" cy=\"21\" rx=\"1.4\" ry=\"2.5\" transform=\"rotate(38 18.2 21)\"/></g></svg>",
	"feed_sack": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><path d=\"M10 3L22 3L20 9Q26 12 28 24Q28 29 23 30H9Q4 29 4 24Q6 13 12 9Z\" fill=\"#d6b17c\" stroke=\"#674a32\" stroke-width=\"1.5\" stroke-linejoin=\"round\"/><path d=\"M10 9H22\" stroke=\"#805637\" stroke-width=\"2.3\" stroke-linecap=\"round\"/><path d=\"M8 23Q8 27 11 28\" fill=\"none\" stroke=\"#f0d7a5\" stroke-width=\"1.5\"/><rect x=\"9\" y=\"12\" width=\"14\" height=\"14\" rx=\"2\" fill=\"#f8e9c5\" stroke=\"#a27a4c\" stroke-width=\".8\"/><g fill=\"#c99a50\" stroke=\"#926b38\" stroke-width=\".5\"><ellipse cx=\"13\" cy=\"17\" rx=\"2.4\" ry=\"1.5\" transform=\"rotate(-35 13 17)\"/><ellipse cx=\"19\" cy=\"18\" rx=\"2.4\" ry=\"1.5\" transform=\"rotate(35 19 18)\"/><ellipse cx=\"15\" cy=\"22\" rx=\"2.4\" ry=\"1.5\"/><ellipse cx=\"20\" cy=\"23\" rx=\"1.5\" ry=\"1\"/></g></svg>",
	"quern": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 32 32\"><ellipse cx=\"16\" cy=\"25\" rx=\"12\" ry=\"3\" fill=\"#5c5b51\"/><path d=\"M4 17V24Q16 30 28 24V17\" fill=\"#858379\" stroke=\"#51564f\" stroke-width=\"1.2\"/><ellipse cx=\"16\" cy=\"17\" rx=\"12\" ry=\"6\" fill=\"#b9b5a7\" stroke=\"#51564f\" stroke-width=\"1.2\"/><ellipse cx=\"16\" cy=\"17\" rx=\"2.5\" ry=\"1.6\" fill=\"#55584f\"/><path d=\"M23 16V6\" stroke=\"#725039\" stroke-width=\"4\" stroke-linecap=\"round\"/></svg>",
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
const ACTION_ICONS := {140:"carrot_seed",141:"feed_sack",142:"parcel",143:"mail",144:"coin",145:"crate",146:"bag",147:"egg",180:"carrot",181:"wheat",182:"truffle",183:"egg",184:"egg",185:"egg",186:"egg",130:"pig",131:"coin",132:"feed_sack",133:"coin",134:"carrot",135:"bag",136:"manure",137:"truffle",138:"truffle",120:"pig",121:"pig",122:"pig",123:"pig",98:"pig",99:"feed_sack",100:"water",101:"coin",110:"pig",111:"pig",112:"pig",113:"pig",10:"carrot_seed",11:"feed_sack",12:"parcel",13:"wheat_seed",20:"carrot",23:"wheat",95:"quern",96:"carrot_seed",97:"wheat_seed",21:"egg",22:"coin",30:"moon",40:"egg",41:"hatch",42:"coin",43:"hen",44:"hen",45:"chick",46:"hen",47:"hen",48:"chick",49:"hen",80:"coin",81:"coin",82:"coin",83:"coin",50:"grain",51:"coin",52:"coin",60:"water",70:"heart",73:"hen",90:"egg",91:"egg",92:"egg",93:"egg"}
const FarmWorldScript = preload("res://FarmWorld3D.gd")
var scene_3d: Node3D
var names := ["Sow","Water","Sickle"]

func _ready() -> void:
	illness_rolls_enabled=DisplayServer.get_name()!="headless"
	font = ThemeDB.fallback_font
	load_menu_icons()
	for i in range(hens):
		hen_data.append(new_bird("Hen",6))
	for i in range(rooster_count):
		rooster_data.append(new_bird("Rooster",6))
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
	setup_crow_audio()
	setup_flock_audio()
	setup_pig_audio()
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	for i in range(650):
		grass.append(Vector2(rng.randf()*11,rng.randf()*11))
	# Preserve the original twelve plot indexes for existing saves.
	for start_x in [5,10]:
		for u in range(start_x,start_x+4):
			for v in range(3,6):
				plots.append({"uv":Vector2(u,v),"age":-1,"wet":false,"crop":"","fertilized":false})
	initial_state=snapshot_state()
	save_enabled=DisplayServer.get_name()!="headless"
	save_available=not read_save(save_path).is_empty()
	session_active=not save_enabled
	rebuild_world()
	if save_enabled: open_menu(TITLE_MENU)
	queue_redraw()
	print("FARM_READY")

func snapshot_state() -> Dictionary:
	var data := {}
	for key in SAVE_FIELDS:
		var value: Variant=get(key)
		data[key]=value.duplicate(true) if value is Array or value is Dictionary else value
	return data

func validate_state(data: Dictionary) -> bool:
	for key in SAVE_FIELDS:
		if not data.has(key): return false
		if typeof(data[key])!=typeof(initial_state[key]): return false
	for key in SAVE_INT_FIELDS:
		if int(data[key])<0: return false
	if data.resource_chest.size()!=RESOURCE_KEYS.size(): return false
	for key in RESOURCE_KEYS:
		if not data.resource_chest.has(key) or not data.resource_chest[key] is int or int(data.resource_chest[key])<0: return false
	if int(data.day)<1 or int(data.camera_mode)>=CAMERA_NAMES.size() or int(data.mode)>HARVEST_MODE: return false
	if int(data.coop_level)<1 or int(data.coop_level)>4 or int(data.pig_pen_level)<1 or int(data.pig_pen_level)>4: return false
	if int(data.feeder_level)<1 or int(data.feeder_level)>3 or int(data.pig_feeder_level)<1 or int(data.pig_feeder_level)>3: return false
	if int(data.graphics_quality)>1 or int(data.sound_level)>100 or float(data.day_elapsed)<0 or not is_finite(float(data.day_elapsed)): return false
	if not data.player.is_finite() or data.player.x<MAP_MIN or data.player.x>MAP_MAX or data.player.y<MAP_MIN or data.player.y>MAP_MAX: return false
	if str(data.selected_crop) not in ["carrot","wheat"] or data.plots.size()!=initial_state.plots.size(): return false
	if int(data.house_level)<1 or int(data.house_level)>4 or int(data.land_level)>2 or int(data.tool_level)<1 or int(data.tool_level)>3: return false
	for key in TOOL_KEYS:
		if int(data[key])<1 or int(data[key])>3: return false
	if int(data.bag_level)<1 or int(data.bag_level)>4 or int(data.cellar_carrots)+int(data.cellar_wheat)>CELLAR_CAP: return false
	if not bool(data.cellar_built) and int(data.cellar_carrots)+int(data.cellar_wheat)>0: return false
	if data.construction_jobs.size()>MAX_BUILDS: return false
	var occupied_sites := {}
	for job in data.construction_jobs:
		if not job is Dictionary or not job.has_all(["kind","remaining","start_day"]): return false
		if not job.kind is int or not job.remaining is int or not job.start_day is int: return false
		if job.kind<1 or job.kind>13 or job.remaining<1 or job.remaining>5 or job.start_day<1 or job.start_day>int(data.day)+1: return false
		var site := construction_site(int(job.kind))
		if occupied_sites.has(site): return false
		occupied_sites[site]=true
		match int(job.kind):
			1:
				if bool(data.coop_built): return false
			2:
				if bool(data.pen_built): return false
			3:
				if bool(data.mill_built): return false
			4:
				if int(data.house_level)>=4: return false
			5:
				if not bool(data.coop_built) or int(data.coop_level)>=4: return false
			6:
				if not bool(data.pen_built) or int(data.pig_pen_level)>=4: return false
			7:
				if not bool(data.coop_built) or int(data.feeder_level)>=3: return false
			8:
				if not bool(data.pen_built) or int(data.pig_feeder_level)>=3: return false
			9:
				if bool(data.cellar_built): return false
			10:
				if int(data.cow_level)>=3: return false
			11:
				if int(data.cow_level)==0 or int(data.cow_feeder_level)>=3: return false
			12:
				if int(data.sheep_level)>=3: return false
			13:
				if int(data.sheep_level)==0 or int(data.sheep_feeder_level)>=3: return false
	if data.construction_jobs.is_empty():
		if int(data.construction_kind)!=0 or int(data.construction_days)!=0: return false
	elif int(data.construction_kind)!=int(data.construction_jobs[0].kind) or int(data.construction_days)!=int(data.construction_jobs[0].remaining): return false
	if not is_finite(float(data.mill_seconds)) or float(data.mill_seconds)<0 or (int(data.mill_pending)==0)!=(float(data.mill_seconds)==0): return false
	if int(data.mill_kind)>1 or data.mill_queue.size()>MILL_QUEUE_LIMIT or (int(data.mill_pending)==0 and not data.mill_queue.is_empty()): return false
	for job in data.mill_queue:
		if not job is Dictionary or not job.has_all(["kind","count"]) or not job.kind is int or not job.count is int or job.kind not in [0,1] or job.count<1: return false
	if bool(data.merchant_pending) and int(data.merchant_day)!=int(data.day): return false
	if int(data.pantry_carrots)+int(data.pantry_wheat)+int(data.pantry_feed)+int(data.pantry_seeds)>PANTRY_CAPS[int(data.house_level)-1]: return false
	if not bool(data.coop_built) and int(data.hens)+int(data.rooster_count)+data.chick_ages.size()+data.incubating.size()+int(data.ordered_hens)+int(data.ordered_chicks)+int(data.ordered_male_chicks)+int(data.ordered_roosters)>0: return false
	if not bool(data.pen_built) and data.pig_data.size()+int(data.ordered_pigs)+int(data.ordered_male_piglets)+int(data.ordered_sows)+int(data.ordered_boars)>1: return false
	for i in range(data.plots.size()):
		var bed: Variant=data.plots[i]
		if not bed is Dictionary or not bed.has_all(["uv","age","wet","crop"]): return false
		if bed.uv!=initial_state.plots[i].uv or int(bed.age)<-1 or str(bed.crop) not in ["","carrot","wheat"]: return false
		if int(bed.age)>crop_days(str(bed.crop)) or (int(bed.age)==-1)!=(str(bed.crop)==""): return false
		if str(bed.crop)=="wheat" and (bool(bed.wet) or bool(bed.get("fertilized",false))): return false
		if int(bed.get("debris",0)) not in [0,1,2,3] or int(bed.get("hardness",1)) not in [1,2,3]: return false
		if int(bed.get("vacant_days",0))<0 or int(bed.get("vacant_days",0))>WEED_DELAY: return false
		if bool(data.progression) and int(bed.age)>=0 and (int(bed.get("debris",0))>0 or not bool(bed.get("prepared",false))): return false
	for key in ["egg_stock","egg_shipping"]:
		if data[key].size()!=4: return false
		for amount in data[key]:
			if not amount is int or amount<0: return false
	if data.hen_data.size()!=data.hens or data.rooster_data.size()!=data.rooster_count or data.chick_data.size()!=data.chick_ages.size() or data.chick_male.size()!=data.chick_ages.size(): return false
	if data.incubating.size()!=data.incubating_male.size() or data.incubating.size()!=data.incubation_quality.size() or data.incubating.size()!=data.incubating_hen_ids.size(): return false
	var brooding_ids := {}
	for parent_id in data.incubating_hen_ids:
		if not parent_id is int or parent_id<0: return false
		if parent_id==0: continue
		if brooding_ids.has(parent_id): return false
		var found_parent := false
		for hen in data.hen_data:
			if hen is Dictionary and int(hen.get("id",0))==parent_id and not bool(hen.get("for_sale",false)): found_parent=true
		if not found_parent: return false
		brooding_ids[parent_id]=true
	if data.hens+data.rooster_count+data.chick_data.size()+data.incubating.size()+data.ordered_hens+data.ordered_chicks+data.ordered_male_chicks+data.ordered_roosters>COOP_CAPACITIES[data.coop_level-1]: return false
	if data.pig_data.size()+data.ordered_pigs+data.ordered_male_piglets+data.ordered_sows+data.ordered_boars>PIG_CAPACITIES[data.pig_pen_level-1]: return false
	var seen := {}
	var protected_count := 0
	var litter_count := 0
	for key in ["hen_data","chick_data","rooster_data","pig_data","cow_data","sheep_data"]:
		for record in data[key]:
			if not record is Dictionary or not record.has_all(["id","name","age","trust","petted","custom_name","lifetime_eggs","cared_days"]): return false
			if int(record.id)<1 or int(record.id)>=int(data.next_bird_id) or seen.has(record.id) or int(record.trust)<0 or int(record.trust)>10: return false
			seen[record.id]=true
			if not record.get("sick",false) is bool or not record.get("treatment_days",0) is int: return false
			var remaining_treatment := int(record.get("treatment_days",0))
			if remaining_treatment<0 or remaining_treatment>TREATMENT_DAYS or (remaining_treatment>0 and not bool(record.get("sick",false))): return false
			if bool(record.get("sick",false)) and (brooding_ids.has(record.id) or int(record.get("pregnancy",0))>0): return false
			if bool(record.get("for_sale",false)) and int(record.get("sale_price",0))<=0: return false
			if key in ["pig_data","cow_data","sheep_data"]:
				var credit: Variant=record.get("feed_credit",0)
				if not credit is int or int(credit)<0 or int(credit)>(1 if key=="sheep_data" else 2): return false
				if int(credit)>0 and (int(record.get("pregnancy",0))<=0 or bool(record.get("fed",false))): return false
			if key=="pig_data":
				if not record.has_all(["male","growth","fed","protected","special_ania","coat","pregnancy","litter","recovery","mother_id","lifetime_piglets","truffle_day"]): return false
				if int(record.growth)<0 or int(record.growth)>PIG_GROWTH or int(record.coat)<0 or int(record.coat)>3 or int(record.litter)<0 or int(record.litter)>4: return false
				if not record.male is bool or not record.fed is bool: return false
				if not record.mother_id is int or int(record.mother_id)<-1: return false
				for field in ["growth","pregnancy","litter","recovery","lifetime_piglets","truffle_day"]:
					if not record[field] is int or int(record[field])<0: return false
				if int(record.pregnancy)>PIG_PREGNANCY or int(record.recovery)>PIG_RECOVERY: return false
				if int(record.litter) not in ([2,3,4] if int(record.pregnancy)>0 else [0]): return false
				if int(record.pregnancy)>0 and (bool(record.male) or int(record.growth)<PIG_GROWTH or bool(record.get("for_sale",false)) or int(record.recovery)>0): return false
				litter_count+=int(record.litter)
				if bool(record.protected):
					protected_count+=1
					if bool(record.get("for_sale",false)): return false
	if int(data.cow_level)>3 or int(data.cow_feeder_level)<1 or int(data.cow_feeder_level)>3: return false
	var cow_cap := 0 if int(data.cow_level)==0 else int(LivestockRules.SPECIES.cow.capacity[int(data.cow_level)-1])
	var reserved_cows := int(data.ordered_female_calves)+int(data.ordered_male_calves)+int(data.ordered_cows)+int(data.ordered_bulls)
	reserved_cows+=LivestockRules.reserved_places(data.cow_data,0)
	if reserved_cows>cow_cap: return false
	var cow_feed_cap := cow_cap*4 if int(data.cow_feeder_level)==1 else int(COW_FEED_CAPS[int(data.cow_feeder_level)-1])
	if int(data.cow_feed_reserve)>cow_feed_cap: return false
	for cow in data.cow_data:
		if not cow.has_all(["male","growth","fed","pregnancy","litter","recovery","milk_ready"]): return false
		if not cow.male is bool or not cow.fed is bool: return false
		for field in ["growth","pregnancy","litter","recovery","milk_ready"]:
			if not cow[field] is int or int(cow[field])<0: return false
		if int(cow.growth)>8 or int(cow.pregnancy)>10 or int(cow.recovery)>5 or int(cow.milk_ready)>3: return false
		if int(cow.litter)!=(1 if int(cow.pregnancy)>0 else 0): return false
		if bool(cow.male) and (int(cow.pregnancy)>0 or int(cow.milk_ready)>0): return false
		if int(cow.growth)<8 and (int(cow.pregnancy)>0 or int(cow.milk_ready)>0): return false
		if int(cow.pregnancy)>0 and bool(cow.get("for_sale",false)): return false
	if int(data.sheep_level)>3 or int(data.sheep_feeder_level)<1 or int(data.sheep_feeder_level)>3: return false
	var sheep_cap := 0 if int(data.sheep_level)==0 else int(LivestockRules.SPECIES.sheep.capacity[int(data.sheep_level)-1])
	var reserved_sheep := int(data.ordered_female_lambs)+int(data.ordered_male_lambs)+int(data.ordered_ewes)+int(data.ordered_rams)
	reserved_sheep+=LivestockRules.reserved_places(data.sheep_data,0)
	if reserved_sheep>sheep_cap: return false
	var sheep_feed_cap := sheep_cap*2 if int(data.sheep_feeder_level)==1 else int(SHEEP_FEED_CAPS[int(data.sheep_feeder_level)-1])
	if int(data.sheep_feed_reserve)>sheep_feed_cap: return false
	for sheep in data.sheep_data:
		if not sheep.has_all(["male","growth","fed","pregnancy","litter","recovery","wool_days"]): return false
		if not sheep.male is bool or not sheep.fed is bool: return false
		for field in ["growth","pregnancy","litter","recovery","wool_days"]:
			if not sheep[field] is int or int(sheep[field])<0: return false
		if int(sheep.growth)>6 or int(sheep.pregnancy)>8 or int(sheep.recovery)>3 or int(sheep.wool_days)>3: return false
		if int(sheep.litter) not in ([1,2] if int(sheep.pregnancy)>0 else [0]): return false
		if bool(sheep.male) and int(sheep.pregnancy)>0: return false
		if int(sheep.growth)<6 and (int(sheep.pregnancy)>0 or int(sheep.wool_days)>0): return false
		if int(sheep.pregnancy)>0 and bool(sheep.get("for_sale",false)): return false
	if protected_count!=1 or data.pig_data.size()+data.ordered_pigs+data.ordered_male_piglets+data.ordered_sows+data.ordered_boars+litter_count>PIG_CAPACITIES[data.pig_pen_level-1]: return false
	if int(data.fed)>int(data.hens) or int(data.drunk_hens)>int(data.hens) or int(data.fed_roosters)>int(data.rooster_count) or int(data.drunk_roosters)>int(data.rooster_count) or int(data.fed_chicks)>data.chick_ages.size() or int(data.drunk_chicks)>data.chick_ages.size(): return false
	for age in data.chick_ages:
		if not age is int or age<0 or age>=6: return false
	for sex in data.chick_male+data.incubating_male:
		if not sex is bool: return false
	for remaining in data.incubating:
		if not remaining is int or remaining<1 or remaining>3: return false
	for quality in data.incubation_quality:
		if not quality is int or quality<0 or quality>3: return false
	var egg_total := 0
	var packed_total := 0
	for amount in data.egg_stock: egg_total+=int(amount)
	for amount in data.egg_shipping: packed_total+=int(amount)
	if egg_total!=int(data.eggs) or packed_total!=int(data.shipping_eggs): return false
	if data.nest_records.size()!=data.nest_eggs: return false
	var fertile_count := 0
	for record in data.nest_records:
		if not record is Dictionary or not record.has_all(["quality","fertile"]) or int(record.quality)<0 or int(record.quality)>3: return false
		if bool(record.fertile): fertile_count+=1
	if fertile_count!=int(data.fertile_eggs): return false
	return true

# Migrate a 0.6.x save without moving its crops or erasing its economy.
# Scale progress proportionally, keep ripe crops ripe, and extend the field.
func add_progression_defaults(old: Dictionary) -> Dictionary:
	var data := old.duplicate(true)
	if not data.has("resource_chest"): data.resource_chest=initial_state.resource_chest.duplicate(true)
	for key in ["cellar_built","progression","coop_built","pen_built","mill_built","house_level","land_level","tool_level","construction_kind","construction_days","mill_pending","mill_seconds","pantry_carrots","pantry_wheat","pantry_feed","pantry_seeds","bag_level","cellar_carrots","cellar_wheat","mill_ready"]:
		if not data.has(key): data[key]=initial_state[key]
	for key in TOOL_KEYS:
		if not data.has(key): data[key]=int(data.tool_level)
	if not data.has("daily_care_unlocked"): data.daily_care_unlocked=false
	if not data.has("merchant_pending"): data.merchant_pending=false
	for key in ["sheep_level","sheep_feeder_level","sheep_feed_reserve","sheep_manure_ready","wool","shipping_wool","sheep_medicine","ordered_sheep_medicine","delivered_sheep_medicine","ordered_female_lambs","ordered_male_lambs","ordered_ewes","ordered_rams","sheep_watered","shears","sheep_data"]:
		if not data.has(key): data[key]=initial_state[key].duplicate(true) if initial_state[key] is Array else initial_state[key]
	for key in ["cow_level","cow_feeder_level","cow_feed_reserve","cow_manure_ready","milk","shipping_milk","cow_medicine","ordered_cow_medicine","delivered_cow_medicine","ordered_female_calves","ordered_male_calves","ordered_cows","ordered_bulls","cow_watered","milk_pail","cow_data"]:
		if not data.has(key): data[key]=initial_state[key].duplicate(true) if initial_state[key] is Array else initial_state[key]
	if not data.has("construction_jobs"):
		var jobs: Array[Dictionary]=[]
		if int(data.construction_kind)>0 and int(data.construction_days)>0:
			jobs.append({"kind":int(data.construction_kind),"remaining":int(data.construction_days),"start_day":int(data.day)})
		data.construction_jobs=jobs
	if not data.has("mill_queue"): data.mill_queue=[]
	for key in ["flour","shipping_flour","mill_flour_ready","mill_kind","ordered_carrots","ordered_wheat","delivered_carrots","delivered_wheat"]:
		if not data.has(key): data[key]=0
	for key in ["wood","stone","fiber","ordered_male_chicks","ordered_male_piglets","ordered_sows","ordered_boars","pig_medicine","poultry_medicine","ordered_pig_medicine","ordered_poultry_medicine","delivered_pig_medicine","delivered_poultry_medicine"]:
		if not data.has(key): data[key]=0
	if not data.has("incubating_hen_ids"):
		var ids: Array[int]=[]
		if data.get("incubating") is Array and data.get("hen_data") is Array:
			for i in range(data.incubating.size()):
				var parent_id := 0
				for hen in data.hen_data:
					if hen is Dictionary and not bool(hen.get("for_sale",false)) and int(hen.get("id",0)) not in ids:
						parent_id=int(hen.get("id",0))
						break
				ids.append(parent_id)
		data.incubating_hen_ids=ids
	return data

# Preserve purchased fields and every existing crop.
func migrate_field_access(data: Dictionary) -> Dictionary:
	if not bool(data.progression): return data
	var previously_owned := int(LAND_COUNTS[clampi(int(data.land_level),0,2)])
	for i in range(data.plots.size()):
		var bed: Dictionary=data.plots[i]
		if i>=previously_owned and i>=STARTER_PLOTS and int(bed.age)<0:
			bed.debris=2+i%2
			bed.hardness=2 if i<18 else 3
			bed.prepared=false
		bed.vacant_days=0
	return data

func migrate_legacy_state(old: Dictionary) -> Dictionary:
	old=add_progression_defaults(old)
	for key in SAVE_FIELDS:
		if not old.has(key): return {}
		if typeof(old[key])!=typeof(initial_state[key]): return {}
	if old.plots.size()!=12: return {}
	var data := old.duplicate(true)
	var migrated: Array[Dictionary]=[]
	var refunded_manure := 0
	for i in range(12):
		var bed: Variant=data.plots[i]
		if not bed is Dictionary or not bed.has_all(["uv","age","wet","crop"]): return {}
		if bed.uv!=initial_state.plots[i].uv or str(bed.crop) not in ["","carrot","wheat"]: return {}
		var crop: String=bed.crop
		var age: int=bed.age
		var previous_days := 3 if crop=="wheat" else 2
		if age< -1 or age>previous_days: return {}
		if age>=0:
			bed.age=mini(crop_days(crop),floori(float(age)*float(crop_days(crop))/float(previous_days)))
		if crop=="wheat":
			if bool(bed.get("fertilized",false)): refunded_manure+=1
			bed.wet=false
			bed.fertilized=false
		else:
			bed.fertilized=bool(bed.get("fertilized",false)) and age>=0
		migrated.append(bed)
	for i in range(12,initial_state.plots.size()):
		migrated.append(initial_state.plots[i].duplicate(true))
	data.plots=migrated
	# One-time transition supplies, equivalent to the increase for new farms.
	data.feed=int(data.feed)+START_FEED-8
	data.wheat_seeds=int(data.wheat_seeds)+START_WHEAT_SEEDS
	data.manure=int(data.manure)+refunded_manure
	return data

func read_single_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>2000000: return {}
	var payload: Variant=file.get_var(false)
	file.close()
	if payload is Dictionary and payload.get("state") is Dictionary:
		var schema := int(payload.get("schema",0))
		var data: Dictionary=payload.state
		if schema==1: data=migrate_legacy_state(data)
		if schema in [2,3,4,5,6,7,8,9,10,11,12]: data=add_progression_defaults(data)
		if schema in [1,2,3,4] and validate_state(data): data=migrate_field_access(data)
		if schema in [1,2,3,4,5,6,7,8,9,10,11,12,SAVE_SCHEMA] and validate_state(data): return data
	return {}

func read_save(path: String) -> Dictionary:
	var primary := read_single_save(path)
	return read_single_save(path+".bak") if primary.is_empty() else primary

func write_save(path: String) -> bool:
	if work_index>=0: return false
	var state := snapshot_state()
	# Never replace a good save/backup with an invalid intermediate state.
	if not validate_state(state): return false
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null: return false
	file.store_var({"schema":SAVE_SCHEMA,"state":state},false)
	file.flush()
	var error := file.get_error()
	file.close()
	if error!=OK: return false
	var absolute := ProjectSettings.globalize_path(path)
	var backup := absolute+".bak"
	# Verify the completed temp file before touching either existing copy.
	if read_single_save(path+".tmp").is_empty(): return false
	if FileAccess.file_exists(path):
		if not read_single_save(path).is_empty():
			if FileAccess.file_exists(path+".bak") and DirAccess.remove_absolute(backup)!=OK: return false
			if DirAccess.rename_absolute(absolute,backup)!=OK: return false
		else:
			# The primary is damaged. Never overwrite the known-good backup with it.
			if DirAccess.remove_absolute(absolute)!=OK: return false
	if DirAccess.rename_absolute(absolute+".tmp",absolute)!=OK:
		# Leave backup in place: read_save can use it even if primary is missing.
		return false
	return true

func save_progress() -> void:
	if not save_enabled or not session_active or work_index>=0: return
	var saved := write_save(save_path)
	save_available=saved or not read_save(save_path).is_empty()
	save_status="Saved locally" if saved else "Save failed - try again"
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		save_status="Browser storage unavailable - progress may be lost"
	save_tick=0.0

func restore_state(data: Dictionary) -> bool:
	if not validate_state(data): return false
	for key in SAVE_FIELDS:
		if key in SAVE_ARRAY_FIELDS:
			var destination: Array=get(key)
			destination.assign(data[key].duplicate(true))
		else: set(key,data[key].duplicate(true) if data[key] is Dictionary else data[key])
	target=player
	menu_animal_id=-1
	work_index=-1
	work_tool=-1
	work_applied=false
	harvest_feedback_plot=-1
	harvest_feedback_until=0.0
	called_id=-1
	pet_call_parent=-1
	pet_fx=-1
	crow_until=0.0
	mill_until=0.0
	joy=Vector2.ZERO
	finger=-99
	use_finger=NO_USE_FINGER
	rebuild_world()
	return true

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

func start_new_session() -> void:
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
	restore_state(fresh)
	session_active=true
	close_menu()
	notice="Welcome to Greenhill Farm!"
	save_progress()
	print("FARM_SESSION_READY NEW")

func continue_session() -> void:
	var data := read_save(save_path)
	if data.is_empty():
		notice="No valid save found."
		save_available=false
		return
	if restore_state(data):
		session_active=true
		close_menu()
		notice="Welcome back!"
		save_progress()
		print("FARM_SESSION_READY CONTINUE")

func recovery_available() -> bool:
	# Only usable seeds, crops and sellable products count as income opportunities.
	# Feed, medicine, wood, stone and fertilizer alone cannot fund a new crop.
	if pantry_carrots+pantry_wheat+pantry_seeds>0 or cellar_total()>0 or mill_flour_ready>0 or flour>0 or milk>0 or wool>0: return false
	if mill_pending>0 and mill_kind==1: return false
	for job in mill_queue:
		if int(job.kind)==1: return false
	if gold>=2 or seeds>0 or wheat_seeds>0 or carrots>0 or wheat>0 or eggs>0 or truffles>0 or cash_due>0 or shipment_value()>0 or animal_sale_value()>0 or pending_order_value()>0 or delivered_seeds+delivered_wheat_seeds+delivered_carrots+delivered_wheat>0 or relief_day==day: return false
	for bed in plots:
		if int(bed.age)>=0: return false
	return true

func request_recovery() -> void:
	if not recovery_available(): return
	var count := mini(3,bag_room("seeds"))
	seeds+=count
	delivered_seeds+=3-count
	relief_day=day
	notice="The merchant donated 3 carrot seeds. Extra seeds wait at the trading post." if count<3 else "The merchant donated 3 carrot seeds. Plant and water them."
	save_progress()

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
	return Rect2(Vector2(screen.x-116*ui,58*ui),Vector2(108,34)*ui)

func cycle_camera() -> void:
	camera_mode=(camera_mode+1)%CAMERA_NAMES.size()
	notice="View: %s" % CAMERA_NAMES[camera_mode]
	queue_redraw()

func stick_center() -> Vector2:
	return joy_origin

func use_center() -> Vector2:
	return Vector2(screen.x-57*ui,screen.y-123*ui)

func set_joy(pt: Vector2) -> void:
	joy = ((pt-stick_center())/(37*ui)).limit_length(1.0)

func daily_care_rect() -> Rect2:
	return Rect2(Vector2(8,58)*ui,Vector2(122,34)*ui)

func call_next_rect() -> Rect2:
	return Rect2(Vector2(screen.x-125*ui,screen.y-202*ui),Vector2(116,34)*ui)

func press(pt: Vector2,id: int) -> void:
	if menu>=0:
		for button in menu_buttons:
			var rect: Rect2=button.rect
			if rect.has_point(pt):
				menu_action(int(button.action))
				return
		return
	# Bottom tools take priority over other controls on short viewports.
	if pt.y>screen.y-56*ui and work_index<0:
		var b := clampi(int(pt.x/(screen.x/TOOL_SLOTS)),0,TOOL_SLOTS-1)
		if b==BAG_SLOT: open_menu(6)
		elif b==0: open_menu(SOW_MENU)
		elif b==2: open_menu(FIELD_TOOLS_MENU)
		else:
			mode=b
			use_finger=NO_USE_FINGER
			notice="Pet: approach an animal and press PET." if mode==PET_MODE else ("Selected: Fertilizer" if mode==3 else "Selected: "+names[mode])
		return
	if mode==PET_MODE and pet_call_parent>=0 and work_index<0 and call_next_rect().has_point(pt):
		call_next_animal(pet_call_parent)
		return
	if Rect2(Vector2(screen.x-116*ui,96*ui),Vector2(108,30)*ui).has_point(pt) and work_index<0:
		open_menu(TITLE_MENU)
		return
	if daily_care_unlocked and work_index<0 and daily_care_rect().has_point(pt):
		open_menu(DAILY_CARE_MENU)
		return
	if camera_button_rect().has_point(pt):
		cycle_camera()
		return
	if pt.distance_to(use_center()) < 43*ui:
		if work_index<0:
			var chosen := resolve_use_target()
			if chosen.y>=0 and (mode<3 or mode>=HOE_MODE):
				use_finger=id
			interact_or_pet()
		return
	if work_index >= 0:
		return
	# Floating stick starts anywhere across the bottom third, outside HUD buttons.
	if pt.y>=screen.y*2.0/3.0 and pt.y<=screen.y-56*ui and finger==-99:
		use_finger=NO_USE_FINGER
		finger=id
		joy_origin=pt
		joy=Vector2.ZERO
		target=player
		pending=-1
		pending_station=-1
	# All other world taps are intentionally ignored.

func release(id: int) -> void:
	if use_finger==id: use_finger=NO_USE_FINGER
	if finger == id:
		finger=-99
		joy=Vector2.ZERO

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(scene_3d): save_progress()
		use_finger=NO_USE_FINGER
		finger=-99
		joy=Vector2.ZERO

func _input(event: InputEvent) -> void:
	if is_instance_valid(rename_dialog) and rename_dialog.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ENTER,KEY_KP_ENTER:
				if menu==TITLE_MENU:
					if session_active: close_menu()
					elif save_available: continue_session()
					else: start_new_session()
				return
			KEY_ESCAPE:
				if not session_active and save_enabled:
					open_menu(TITLE_MENU)
					return
				if menu>=0: close_menu()
				elif work_index<0: open_menu(TITLE_MENU)
				return
			KEY_E,KEY_SPACE:
				if menu<0: interact_or_pet()
				return
			KEY_N:
				if menu<0 and mode==PET_MODE and pet_call_parent>=0 and work_index<0: call_next_animal(pet_call_parent)
				return
			KEY_I,KEY_B:
				if menu<0 and work_index<0: open_menu(6)
				return
			KEY_V:
				if menu<0: cycle_camera()
				return
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
				if menu<0 and work_index<0:
					var slot := int(event.physical_keycode)-KEY_1
					if slot==0: open_menu(SOW_MENU)
					elif slot==2: open_menu(FIELD_TOOLS_MENU)
					else:
						mode=slot
						if mode==PET_MODE: notice="Pet: approach an animal and press PET."
				return
	if event is InputEventScreenTouch:
		if event.canceled:
			release(event.index)
		elif event.pressed:
			press(event.position,event.index)
		else:
			release(event.index)
	elif event is InputEventScreenDrag:
		if event.index==finger:
			set_joy(event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			press(event.position,-1)
		else:
			release(-1)
	elif event is InputEventMouseMotion and finger==-1:
		set_joy(event.position)

func _process(delta: float) -> void:
	var dt := minf(delta,.05)
	if menu==TITLE_MENU or menu==NEW_GAME_MENU or menu==SETTINGS_MENU or menu==HELP_MENU:
		queue_redraw()
		return
	save_tick+=delta
	if save_tick>=5.0 and work_index<0:
		save_tick=0.0
		save_progress()
	clock += dt
	day_elapsed+=dt
	settle_merchant_arrival()
	if mill_pending>0:
		mill_seconds=maxf(0.0,mill_seconds-dt)
		mill_until=clock+mill_seconds
		if mill_seconds<=0.0: finish_mill()
	if menu>=0:
		walking=false
		update_camera(dt)
		queue_redraw()
		return
	if work_index >= 0:
		walking=false
		work_elapsed += dt
		if not work_applied and work_elapsed >= work_duration*.62:
			apply_work_batch(work_index,work_tool)
			work_applied=true
		if work_elapsed >= work_duration:
			work_index=-1
			work_tool=-1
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
	var before := player
	var keyboard := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	keyboard += Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var move := (joy+keyboard).limit_length(1.0)
	walking=move.length()>.12
	if walking:
		var direction: Vector2=scene_3d.screen_move_direction(move)
		player=scene_3d.move_on_ground(player,direction*4*move.length()*dt)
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
	queue_redraw()

func crop_days(crop: String) -> int:
	return WHEAT_GROWTH if crop=="wheat" else CARROT_GROWTH

func crop_seed_count(crop: String) -> int:
	return wheat_seeds if crop=="wheat" else seeds

func fertilize_plot(index: int) -> void:
	if index<0 or index>=plots.size() or manure<=0: return
	var bed: Dictionary=plots[index]
	if str(bed.crop)!="carrot" or int(bed.age)<0 or int(bed.age)>=crop_days(str(bed.crop)) or bool(bed.get("fertilized",false)):
		notice="Fertilizer is only for growing carrots, once per crop."
		return
	manure-=1
	bed.fertilized=true
	notice="Fertilized. Harvest will yield 5 carrots."
	if is_instance_valid(scene_3d): scene_3d.sync_bed(index)

func start_work(index: int,tool: int) -> void:
	if tool==3:
		fertilize_plot(index)
		save_progress()
		return
	if work_index>=0:
		return
	if not plot_can_use(index,tool):
		notice="Prepare the plot or select the correct tool."
		return
	var bed: Dictionary=plots[index]
	var crop: String=selected_crop if tool==0 else str(bed.get("crop","carrot"))
	var maturity := crop_days(crop)
	if tool==0 and (bed.age>=0 or crop_seed_count(crop)<=0):
		notice="Already planted or no %s seeds." % crop
		return
	if tool==1 and (crop!="carrot" or bed.age<0 or bed.age>=maturity or bed.wet):
		notice="Only growing carrots need watering."
		return
	if tool in [2,HARVEST_MODE] and bed.age<maturity:
		notice="Not ready for harvest."
		return
	work_index=index
	work_tool=tool
	work_crop=crop
	work_elapsed=0.0
	work_duration=([.95,1.35,1.15][tool] if tool<3 else (1.15 if tool==HARVEST_MODE else 1.2))/float(tool_tier(tool))
	work_applied=false
	work_position=p(Vector2(bed.uv)+Vector2(.5,.5))
	var direction := Vector2(bed.uv)+Vector2(.5,.5)-player
	if direction.length()>.05:
		facing=direction.normalized()
	target=player
	pending=-1
	walking=false
	notice=("Pulling carrots..." if tool==HARVEST_MODE else (["Sowing %s..." % crop,"Watering crops...","Cutting wheat..."][tool] if tool<3 else ("Preparing soil..." if tool==HOE_MODE else "Clearing land...")))

func tool_tier(tool: int) -> int:
	match tool:
		HOE_MODE: return hoe_level
		1: return watering_level
		2: return sickle_level
		AXE_MODE: return axe_level
		PICK_MODE: return pick_level
	return 1

func apply_work_batch(index: int,tool: int) -> void:
	if not plot_can_use(index,tool): return
	apply_tool(index,tool)
	if tool not in [HOE_MODE,1,2]: return
	var tier := tool_tier(tool)
	var center: Vector2=plots[index].uv
	var affected: Array[int]=[index]
	for k in range(tier-1):
		var chosen := -1
		var nearest := float(tier-1)+.01
		for i in range(plots.size()):
			if i in affected or not plot_can_use(i,tool): continue
			var distance := center.distance_to(Vector2(plots[i].uv))
			if distance<nearest:
				nearest=distance
				chosen=i
		if chosen<0: break
		affected.append(chosen)
		apply_tool(chosen,tool)

func debris_resource(debris: int) -> String:
	return ["","fiber","wood","stone"][clampi(debris,0,3)]

func debris_yield(bed: Dictionary) -> int:
	return 1 if int(bed.get("debris",0))==1 else 2*int(bed.get("hardness",1))

func clear_debris(bed: Dictionary) -> bool:
	var key := debris_resource(int(bed.get("debris",0)))
	if key.is_empty(): return false
	var amount := debris_yield(bed)
	if bag_room(key)<amount: return false
	set(key,int(get(key))+amount)
	bed.debris=0
	bed.hardness=1
	bed.prepared=false
	bed.vacant_days=0
	notice="Collected %d %s. Hoe to prepare the soil." % [amount,key]
	return true

func apply_tool(index: int,tool: int) -> void:
	if index<0 or index>=plots.size(): return
	if (progression or tool in [2,HARVEST_MODE]) and not plot_can_use(index,tool): return
	var bed: Dictionary=plots[index]
	match tool:
		HOE_MODE:
			if int(bed.get("debris",0))==1:
				if not clear_debris(bed): return
				notice="Collected 1 fiber. Hoe again to prepare the soil."
			else:
				bed.prepared=true
				bed.vacant_days=0
				notice="Soil prepared. Choose seeds to sow."
		AXE_MODE,PICK_MODE:
			if not clear_debris(bed): return
		0:
			var crop := work_crop if work_index==index and work_tool==0 else selected_crop
			if bed.age>=0 or crop_seed_count(crop)<=0:
				notice="Already planted or no seeds."
				return
			bed.age=0
			bed.vacant_days=0
			bed.crop=crop
			bed.wet=false
			bed.fertilized=false
			if crop=="wheat": wheat_seeds-=1
			else: seeds-=1
			notice="Wheat planted. Grows in 8 days without watering." if crop=="wheat" else "Carrots planted. Water for 6 growing days."
		1:
			if str(bed.crop)!="carrot" or bed.age<0 or bed.age>=crop_days(str(bed.crop)) or bed.wet:
				notice="Only growing carrots need watering."
				return
			bed.wet=true
			notice="Watered. Advance the day."
		2,HARVEST_MODE:
			if bed.age<crop_days(str(bed.crop)):
				notice="Not ready for harvest."
				return
			if bed.crop=="wheat":
				wheat+=WHEAT_YIELD
				harvest_feedback="+%d wheat" % WHEAT_YIELD
			else:
				var amount := FERTILIZED_CARROT_YIELD if bool(bed.get("fertilized",false)) else CARROT_YIELD
				carrots+=amount
				harvest_feedback="+%d carrots" % amount
			bed.age=-1
			bed.vacant_days=0
			bed.wet=false
			bed.crop=""
			bed.fertilized=false
			bed.prepared=false
			harvest_feedback_plot=index
			harvest_feedback_until=clock+1.6
			notice="Harvested! %s in your bag." % harvest_feedback
	plots[index]=bed
	if is_instance_valid(scene_3d): scene_3d.sync_bed(index)

func mill_feed(amount: int) -> void:
	queue_mill(0,amount)

func queue_mill(kind: int,amount: int) -> void:
	if not mill_built or kind not in [0,1] or mill_queue.size()>=MILL_QUEUE_LIMIT: return
	var count := mini(wheat,maxi(0,amount))
	if count<=0:
		notice="Harvest wheat first."
		return
	wheat-=count
	if mill_pending==0:
		start_mill_job(kind,count)
	else:
		mill_queue.append({"kind":kind,"count":count})
		notice="Added %d wheat to the grinding queue." % count
	save_progress()

func start_mill_job(kind: int,count: int) -> void:
	mill_kind=kind
	mill_pending=count
	mill_seconds=3.0+float(count)*.5
	mill_until=clock+mill_seconds
	notice="Grinding %d wheat into %s..." % [count,"feed" if kind==0 else "flour"]

func finish_mill(persist: bool=true) -> void:
	if mill_pending<=0: return
	if mill_kind==0: mill_ready+=mill_pending*FEED_PER_WHEAT
	else: mill_flour_ready+=mill_pending
	mill_pending=0
	mill_seconds=0.0
	mill_until=0.0
	if not mill_queue.is_empty():
		var job: Dictionary=mill_queue.pop_front()
		start_mill_job(int(job.kind),int(job.count))
	else: notice="Grinding finished. Collect products at the quern."
	if persist: save_progress()

func collect_mill_feed() -> void:
	var count := mini(mill_ready,bag_room("feed"))
	feed+=count
	mill_ready-=count
	notice="Collected %d feed. %d remain at the quern." % [count,mill_ready]
	save_progress()

func collect_mill_flour() -> void:
	var count := mini(mill_flour_ready,bag_room("flour"))
	flour+=count
	mill_flour_ready-=count
	notice="Collected %d flour. %d remain at the quern." % [count,mill_flour_ready]
	save_progress()

func plot_can_use(index: int,tool: int) -> bool:
	if index<0 or index>=plots.size(): return false
	var bed: Dictionary=plots[index]
	var age: int=bed.age
	var maturity := crop_days(str(bed.crop))
	if progression:
		var debris := int(bed.get("debris",0))
		if tool==HOE_MODE: return age<0 and ((debris==1 and bag_room("fiber")>=1) or (debris==0 and not bool(bed.get("prepared",false))))
		if tool==AXE_MODE or tool==PICK_MODE: return age<0 and debris==(2 if tool==AXE_MODE else 3) and tool_tier(tool)>=int(bed.get("hardness",1)) and bag_room(debris_resource(debris))>=debris_yield(bed)
		if debris>0 or (tool==0 and not bool(bed.get("prepared",false))): return false
	match tool:
		0: return age<0 and crop_seed_count(selected_crop)>0
		1: return str(bed.crop)=="carrot" and age>=0 and age<maturity and not bool(bed.wet)
		2: return str(bed.crop)=="wheat" and age>=maturity and bag_room("wheat")>=WHEAT_YIELD
		HARVEST_MODE: return str(bed.crop)=="carrot" and age>=maturity and bag_room("carrots")>=(FERTILIZED_CARROT_YIELD if bool(bed.get("fertilized",false)) else CARROT_YIELD)
		3: return manure>0 and str(bed.crop)=="carrot" and age>=0 and age<maturity and not bool(bed.get("fertilized",false))
	return false

func nearest_work_plot() -> int:
	var chosen := -1
	var distance := PLOT_USE_RANGE+.0001
	for i in range(plots.size()):
		if not plot_can_use(i,mode): continue
		var center: Vector2=plots[i].uv+Vector2(.5,.5)
		var d := player.distance_to(center)
		if d<distance:
			distance=d
			chosen=i
	return chosen

func resolve_use_target() -> Vector2i:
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
	var mill_distance := player.distance_to(MILL_POSITION)
	if mill_built and mill_distance<distance and mill_distance<1.10:
		distance=mill_distance
		nearest_station=MILL_MENU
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

func use_nearby() -> void:
	if menu>=0 or work_index>=0: return
	var chosen := resolve_use_target()
	if chosen.x>=0:
		open_menu(chosen.x)
	elif chosen.y>=0:
		pending=-1
		start_work(chosen.y,mode)
	else:
		use_finger=NO_USE_FINGER
		notice="Backpack is full. Store or sell items first." if bag_used()>=bag_capacity() and mode in [2,HARVEST_MODE] else "No suitable plot or object nearby."

func open_menu(index: int) -> void:
	if index==ORDER_BIRDS: order_animal_group=-1
	if index in [3,PIG_PEN_MENU,COW_LEDGER,SHEEP_LEDGER]: husbandry_tab=0
	menu_content_page=0
	menu_content_pages=1
	use_finger=NO_USE_FINGER
	menu=index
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

func close_menu() -> void:
	menu=-1
	menu_animal_id=-1
	save_progress()
	menu_buttons.clear()
	queue_redraw()

func new_bird(kind: String,age: int) -> Dictionary:
	var id := next_bird_id
	next_bird_id+=1
	return {"id":id,"name":"%s %d" % [kind,id],"custom_name":false,"age":age,"trust":0,"petted":false,"lifetime_eggs":0,"cared_days":0,"sick":false,"treatment_days":0}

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
	rename_field.text_submitted.connect(func(_value: String): save_bird_name(); rename_dialog.hide())

func save_bird_name() -> void:
	var value := rename_field.text.strip_edges()
	if not rename_bird.is_empty() and not bool(rename_bird.get("protected",false)) and not value.is_empty():
		rename_bird.name=value
		rename_bird.custom_name=true
		notice="Name saved."
		save_progress()
	queue_redraw()

func open_rename() -> void:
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
	var record := new_bird("Piglet",0)
	record.male=randf()<.5
	record.growth=0
	record.fed=false
	record.protected=false
	record.special_ania=false
	record.coat=randi_range(0,3)
	record.pregnancy=0
	record.litter=0
	record.recovery=0
	record.mother_id=-1
	record.lifetime_piglets=0
	record.truffle_day=0
	return record

func pig_capacity() -> int:
	return int(PIG_CAPACITIES[pig_pen_level-1]) if pen_built else 1

func pig_reserved_places() -> int:
	return LivestockRules.reserved_places(pig_data,pending_pigs())

# Ledger positions follow the moving front gates, leaving the central entry free.
func coop_ledger_position() -> Vector2:
	return Vector2(9.25,12.0+1.55*float(coop_level-1))

func pig_pen_position() -> Vector2:
	return PIG_PEN_POSITION+Vector2(1.40,.85+2.4*float(pig_pen_level-1)) if pen_built else Vector2(-2.72,12.85)

func station_position(index: int) -> Vector2:
	return coop_ledger_position() if index==3 else Vector2(STATIONS[index])

func pig_feeder_capacity() -> int:
	if pig_feeder_level>1: return int(PIG_FEED_CAPACITIES[pig_feeder_level-1])
	var capacity := pig_capacity()*PIG_RATION
	for pig in pig_data:
		if int(pig.pregnancy)>0: capacity+=PIG_RATION
	return capacity

func upgrade_pig_pen() -> void:
	begin_build(6 if pen_built else 2)

func upgrade_pig_feeder() -> void:
	begin_build(8)

func has_boar() -> bool:
	for pig in pig_data:
		if LivestockRules.breeding_parent_ready("pig",pig,pig_watered,true): return true
	return false


func sow_ready(index: int) -> bool:
	return not merchant_pending and LivestockRules.breeding_pair_ready("pig",pig_data,index,pig_watered,pig_capacity()-pig_reserved_places(),2)


func breed_pig(index: int) -> void:
	if not sow_ready(index):
		notice="Need healthy, fed and watered adult sow and boar, recovery and two free places."
		return
	var pig: Dictionary=pig_data[index]
	pig.litter=randi_range(2,mini(4,pig_capacity()-pig_reserved_places()))
	pig.pregnancy=PIG_PREGNANCY
	if bool(pig.fed):
		pig.feed_credit=PIG_RATION
		pig.fed=false
	notice="%s is expecting piglets in 5 fed days." % pig.name
	save_progress()

func pig_sale_price(index: int) -> int:
	if index<0 or index>=pig_data.size(): return 0
	return LivestockRules.sale_price("pig",pig_data[index])

func pending_pigs() -> int:
	return ordered_pigs+ordered_male_piglets+ordered_sows+ordered_boars

func order_pig(male: bool=false,adult: bool=false) -> void:
	if merchant_pending: return
	var price := ADULT_PIG_PRICE if adult else PIGLET_PRICE
	if pig_reserved_places()>=pig_capacity() or gold<price:
		notice="Not enough gold or pig pen space."
		return
	gold-=price
	if adult:
		if male: ordered_boars+=1
		else: ordered_sows+=1
	elif male: ordered_male_piglets+=1
	else: ordered_pigs+=1
	notice="Pig ordered. Arrives tomorrow."
	save_progress()

func purchased_pig(male: bool,adult: bool) -> Dictionary:
	var pig := new_pig()
	pig.male=male
	if adult:
		pig.growth=PIG_GROWTH
		pig.age=PIG_GROWTH
		pig.name="%s %d" % ["Boar" if male else "Sow",int(pig.id)]
	return pig

func pig_ration(index: int) -> int:
	var pig: Dictionary=pig_data[index]
	return LivestockRules.ration("pig",pig)

func hungry_pig_portions() -> int:
	var total := 0
	for i in range(pig_data.size()):
		if not bool(pig_data[i].fed): total+=pig_ration(i)
	return total

func hungry_pigs() -> int:
	var count := 0
	for pig in pig_data:
		if not bool(pig.fed): count+=1
	return count

func pig_refill_space() -> int:
	var space := maxi(0,pig_feeder_capacity()-pig_feed_reserve)
	if pig_feeder_level==1: space=mini(space,maxi(0,hungry_pig_portions()-pig_feed_reserve))
	return space

func pig_refill_amount() -> int:
	return mini(pig_refill_space(),feed)

func pig_carrot_amount() -> int:
	# One carrot makes two portions, even when the last hungry piglet needs one.
	# Never exceed the physical trough capacity; leftover basic feed is returned at dawn.
	var space := pig_refill_space()
	var physical_room := maxi(0,pig_feeder_capacity()-pig_feed_reserve)
	return mini(carrots,mini(ceili(float(space)/float(PIG_RATION)),physical_room/PIG_RATION))

func feed_pig_carrots() -> void:
	var count := pig_carrot_amount()
	if count<=0: return
	carrots-=count
	pig_feed_reserve+=count*PIG_RATION
	notice="Added %d carrots (%d feed portions)." % [count,count*PIG_RATION]

func refill_pigs() -> void:
	var amount := pig_refill_amount()
	if amount<=0:
		notice="Pigs are fed or need more feed in your bag."
		return
	feed-=amount
	pig_feed_reserve+=amount
	notice="Added %d feed to the pig trough." % amount

func next_hungry_pig() -> int:
	if merchant_pending: return -1
	if pig_feed_reserve<1: return -1
	for i in range(pig_data.size()):
		if not bool(pig_data[i].fed) and pig_feed_reserve>=pig_ration(i): return i
	return -1

func finish_pig_feed(index: int) -> bool:
	if merchant_pending: return false
	if index<0 or index>=pig_data.size() or bool(pig_data[index].fed) or pig_feed_reserve<pig_ration(index):
		return false
	pig_feed_reserve-=pig_ration(index)
	pig_data[index].feed_credit=0
	pig_data[index].fed=true
	return true

func settle_pig_care() -> void:
	scene_3d.clear_pig_feed_visit()
	for i in range(pig_data.size()):
		if not finish_pig_feed(next_hungry_pig()): break
	if pig_feeder_level==1:
		return_feed(pig_feed_reserve)
		pig_feed_reserve=0

func search_pig_truffle(index: int) -> bool:
	if not pen_built: return false
	if index<0 or index>=pig_data.size(): return false
	var pig: Dictionary=pig_data[index]
	if animal_is_sick(pig) or int(pig.growth)<PIG_GROWTH or int(pig.trust)<4 or not bool(pig.fed) or not pig_watered or int(pig.truffle_day)==day: return false
	pig.truffle_day=day
	if randf()<.20:
		truffles_ready+=1
		return true
	return false

func update_pigs_at_dawn() -> void:
	settle_pig_care()
	var newborns: Array[Dictionary]=[]
	pig_birth_notice=""
	for i in range(pig_data.size()):
		var pig: Dictionary=pig_data[i]
		var cared := bool(pig.fed) and pig_watered
		if LivestockRules.production_allowed("pig",pig,pig_watered):
			manure_ready+=1
			if pen_built: search_pig_truffle(i)
		daily_bird_update(pig,cared)
		if cared and int(pig.growth)<PIG_GROWTH:
			pig.growth=LivestockRules.growth_after_day("pig",pig,cared)
			if int(pig.growth)==PIG_GROWTH and not bool(pig.custom_name):
				pig.name="%s %d" % ["Boar" if bool(pig.male) else "Sow",int(pig.id)]
		advance_health(pig,int(pig.pregnancy)>0)
		if int(pig.recovery)>0: pig.recovery=int(pig.recovery)-1
		if int(pig.pregnancy)>0 and bool(pig.fed):
			pig.pregnancy=int(pig.pregnancy)-1
			if int(pig.pregnancy)==0:
				for j in range(int(pig.litter)):
					var baby := new_pig()
					baby.mother_id=int(pig.id)
					newborns.append(baby)
				pig.lifetime_piglets=int(pig.lifetime_piglets)+int(pig.litter)
				pig.litter=0
				pig.recovery=PIG_RECOVERY
		pig.fed=false
		pig.feed_credit=0
	pig_watered=false
	for baby in newborns: pig_data.append(baby)
	if not newborns.is_empty(): pig_birth_notice="%d piglets were born!" % newborns.size()

func deliver_pigs() -> void:
	for i in range(ordered_pigs): pig_data.append(purchased_pig(false,false))
	for i in range(ordered_male_piglets): pig_data.append(purchased_pig(true,false))
	for i in range(ordered_sows): pig_data.append(purchased_pig(false,true))
	for i in range(ordered_boars): pig_data.append(purchased_pig(true,true))
	ordered_pigs=0
	ordered_male_piglets=0
	ordered_sows=0
	ordered_boars=0

func sell_pig(index: int) -> void:
	if index<0 or index>=pig_data.size(): return
	toggle_animal_sale(3,index)

func animal_records(kind: int) -> Array[Dictionary]:
	match kind:
		0: return hen_data
		1: return chick_data
		2: return rooster_data
		3: return pig_data
		4: return cow_data
		5: return sheep_data
	return []

func animal_sale_value() -> int:
	var total := 0
	for kind in range(6):
		for record in animal_records(kind):
			if bool(record.get("for_sale",false)): total+=int(record.get("sale_price",0))
	return total

func animal_sale_count() -> int:
	var count := 0
	for kind in range(6):
		for record in animal_records(kind):
			if bool(record.get("for_sale",false)): count+=1
	return count

func toggle_animal_sale(kind: int,index: int) -> void:
	if merchant_pending:
		notice="Wait for the merchant to arrive."
		return
	var record := bird_record(kind,index)
	if record.is_empty(): return
	if bool(record.get("for_sale",false)):
		record.for_sale=false
		record.sale_price=0
		notice="%s stays on the farm." % record.name
		save_progress()
		return
	if bool(record.get("protected",false)) or int(record.get("pregnancy",0))>0 or (kind==0 and hen_brooding_slot(index)>=0):
		notice="This animal cannot be sold."
		return
	var price := LivestockRules.sale_price("sheep",record) if kind==SHEEP_KIND else (LivestockRules.sale_price("cow",record) if kind==COW_KIND else (pig_sale_price(index) if kind==3 else int([16,CHICK_SELL_PRICE,12][kind])))
	record.for_sale=true
	record.sale_price=price
	notice="%s reserved for tomorrow | %d gold." % [record.name,price]
	save_progress()

func settle_animal_sales() -> void:
	for i in range(sheep_data.size()-1,-1,-1):
		if bool(sheep_data[i].get("for_sale",false)):
			cash_due+=int(sheep_data[i].sale_price)
			sheep_data.remove_at(i)
	for i in range(cow_data.size()-1,-1,-1):
		if bool(cow_data[i].get("for_sale",false)):
			cash_due+=int(cow_data[i].sale_price)
			cow_data.remove_at(i)
	# Settle after daily feed and egg production, before growth and new arrivals.
	for i in range(pig_data.size()-1,-1,-1):
		if not bool(pig_data[i].get("for_sale",false)): continue
		cash_due+=int(pig_data[i].sale_price)
		pig_data.remove_at(i)
		scene_3d.remove_pig(i)
	for i in range(hen_data.size()-1,-1,-1):
		if not bool(hen_data[i].get("for_sale",false)): continue
		cash_due+=int(hen_data[i].sale_price)
		if i<fed: fed-=1
		if i<drunk_hens: drunk_hens-=1
		hens-=1
		hen_data.remove_at(i)
		scene_3d.remove_hen(i)
	for i in range(chick_data.size()-1,-1,-1):
		if not bool(chick_data[i].get("for_sale",false)): continue
		cash_due+=int(chick_data[i].sale_price)
		if i<fed_chicks: fed_chicks-=1
		if i<drunk_chicks: drunk_chicks-=1
		chick_data.remove_at(i)
		chick_ages.remove_at(i)
		chick_male.remove_at(i)
		scene_3d.remove_chick(i)
	for i in range(rooster_data.size()-1,-1,-1):
		if not bool(rooster_data[i].get("for_sale",false)): continue
		cash_due+=int(rooster_data[i].sale_price)
		if i<fed_roosters: fed_roosters-=1
		if i<drunk_roosters: drunk_roosters-=1
		rooster_count-=1
		rooster_data.remove_at(i)
		if i<scene_3d.rooster_models.size():
			var model: Dictionary=scene_3d.rooster_models[i]
			scene_3d.rooster_models.remove_at(i)
			var bird: Node3D=model.root
			bird.hide()
			bird.queue_free()
	called_id=-1
	pet_fx=-1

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

func interact_or_pet() -> void:
	if menu>=0 or work_index>=0: return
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
	if kind==0 and hen_brooding_slot(index)>=0:
		close_menu()
		notice="This hen is brooding. Approach her nest to pet her."
		return
	called_id=int(record.id)
	call_kind=kind
	mode=PET_MODE
	pet_call_parent=SHEEP_LEDGER if kind==SHEEP_KIND else (COW_LEDGER if kind==COW_KIND else (PIG_PEN_MENU if kind==3 else 3))
	call_until=clock+40.0
	call_target=player
	close_menu()
	notice="Calling %s. Wait inside the pen or near its gate." % record.name

func pet_animal(kind: int,index: int) -> void:
	var record := bird_record(kind,index)
	if record.is_empty() or bool(record.petted): return
	var animal: Node3D=scene_3d.animal_node(kind,index)
	if not is_instance_valid(animal) or not animal.visible or player.distance_to(Vector2(animal.position.x,animal.position.z))>PET_RANGE:
		call_animal(kind,index)
		return
	LivestockRules.pet(record)
	pet_kind=kind
	pet_call_parent=SHEEP_LEDGER if kind==SHEEP_KIND else (COW_LEDGER if kind==COW_KIND else (PIG_PEN_MENU if kind==3 else 3))
	pet_fx=index
	pet_until=clock+2
	called_id=-1
	notice="%s feels loved!" % record.name
	close_menu()
	save_progress()

func animal_is_sick(record: Dictionary) -> bool:
	return bool(record.get("sick",false))

func health_status(record: Dictionary) -> String:
	if not animal_is_sick(record): return "Healthy"
	var remaining := int(record.get("treatment_days",0))
	return "Healing (%d days)" % remaining if remaining>0 else "Sick"

func advance_health(record: Dictionary,immune: bool,roll: float=-1.0) -> void:
	if roll<0.0 and illness_rolls_enabled and not animal_is_sick(record) and not immune: roll=randf()
	LivestockRules.health_step(record,immune,roll)

func medicine_key(kind: int) -> String:
	return "sheep_medicine" if kind==SHEEP_KIND else ("cow_medicine" if kind==COW_KIND else ("pig_medicine" if kind==3 else "poultry_medicine"))

func treat_animal(kind: int,index: int) -> bool:
	var record := bird_record(kind,index)
	if record.is_empty() or not animal_is_sick(record) or int(record.get("treatment_days",0))>0: return false
	var key := medicine_key(kind)
	if int(get(key))<1:
		notice="Order the appropriate medicine at the Trading Post."
		return false
	set(key,int(get(key))-1)
	record.treatment_days=TREATMENT_DAYS
	notice="%s treated. Recovery in two days." % record.name
	save_progress()
	return true

func order_medicine(kind: int) -> void:
	if merchant_pending: return
	var key := "ordered_"+medicine_key(kind)
	var price := 30 if kind==SHEEP_KIND else (50 if kind==COW_KIND else (PIG_MEDICINE_PRICE if kind==3 else POULTRY_MEDICINE_PRICE))
	var count := mini(quantity,gold/price)
	if count<=0:
		notice="Not enough gold."
		return
	gold-=count*price
	set(key,int(get(key))+count)
	notice="Ordered %d medicine. Arrives tomorrow." % count
	save_progress()

func care_line(kind: int,index: int) -> String:
	var record := bird_record(kind,index)
	var has_food: bool=bool(record.get("fed",false)) if kind>=3 else [index<fed,index<fed_chicks,index<fed_roosters][kind]
	var has_water: bool=sheep_watered if kind==SHEEP_KIND else (cow_watered if kind==COW_KIND else (pig_watered if kind==3 else [index<drunk_hens,index<drunk_chicks,index<drunk_roosters][kind]))
	return "Fed: %s | Water: %s | Pet: %s | %s" % ["Yes" if has_food else "No","Yes" if has_water else "No","Yes" if bool(record.petted) else "No",health_status(record)]+(" | Milk: %d" % int(record.milk_ready) if kind==COW_KIND and LivestockRules.adult("cow",record) and not bool(record.male) else "")+(" | Wool: %d/3" % int(record.wool_days) if kind==SHEEP_KIND and LivestockRules.adult("sheep",record) else "")

func sick_count(pigs_only: bool=false) -> int:
	var total := 0
	for kind in range(6):
		if kind>=COW_KIND or pigs_only!=(kind==3): continue
		for record in animal_records(kind):
			if animal_is_sick(record): total+=1
	return total

func buy_daily_care() -> void:
	if daily_care_unlocked or gold<DAILY_CARE_PRICE: return
	gold-=DAILY_CARE_PRICE
	daily_care_unlocked=true
	notice="Daily Care unlocked on your HUD."
	save_progress()

func daily_bird_update(record: Dictionary,cared: bool) -> void:
	LivestockRules.daily_care(record,cared)

func egg_quality(value: int,roll: float) -> int:
	if value>=10: return 3 if roll<.33 else 2
	if value>=7: return 2
	if value>=4: return 1
	return 0

func egg_value(counts: Array[int]) -> int:
	var result := 0
	for i in range(4): result+=counts[i]*int(EGG_PRICES[i])
	return result

func visible_egg_quality(index: int) -> int:
	if index<nest_records.size(): return int(nest_records[index].quality)
	var i := index-nest_records.size()
	return incubation_quality[i] if i>=0 and i<incubation_quality.size() else 0

func coop_capacity() -> int:
	return int(COOP_CAPACITIES[coop_level-1]) if coop_built else 0

func incubation_capacity() -> int:
	return int(INCUBATION_CAPACITIES[coop_level-1]) if coop_built else 0

func feeder_capacity() -> int:
	return coop_capacity() if feeder_level==1 else int(FEEDER_CAPACITIES[feeder_level-1])

func refill_amount() -> int:
	var space := maxi(0,feeder_capacity()-stored_feed)
	if feeder_level==1:
		space=mini(space,maxi(0,flock_size()-total_fed()-stored_feed))
	return mini(feed,space)

func refill_feeder() -> void:
	var amount := refill_amount()
	if amount<=0:
		notice="No feed needed or no feed in bag."
		return
	feed-=amount
	stored_feed+=amount
	feeding_requested=total_fed()<flock_size()
	notice="Added %d portions to the feeder." % amount

func upgrade_feeder() -> void:
	begin_build(7)

func upgrade_coop() -> void:
	begin_build(5)

func flock_size() -> int:
	return hens+rooster_count+chick_ages.size()

func pending_birds() -> int:
	return ordered_hens+ordered_chicks+ordered_male_chicks+ordered_roosters

func reserved_places() -> int:
	return flock_size()+incubating.size()+pending_birds()

func total_fed() -> int:
	return fed+fed_chicks+fed_roosters

func total_drunk() -> int:
	return drunk_hens+drunk_chicks+drunk_roosters

func care_busy() -> bool:
	return feeding_requested or (is_instance_valid(scene_3d) and scene_3d.care_kind>=0)

# kind: 0 hen, 1 chick, 2 rooster; task: 0 eat, 1 drink.
func next_care_visit() -> Vector3i:
	if merchant_pending: return Vector3i(-1,-1,-1)
	if feeding_requested:
		if stored_feed>0:
			if fed<hens:
				return Vector3i(0,fed,0)
			if fed_chicks<chick_ages.size():
				return Vector3i(1,fed_chicks,0)
			if fed_roosters<rooster_count:
				return Vector3i(2,fed_roosters,0)
		feeding_requested=false
	return Vector3i(-1,-1,-1)

func finish_care_visit(kind: int,index: int,task: int) -> void:
	if merchant_pending: return
	if task==0:
		if stored_feed<=0:
			feeding_requested=false
			return
		match kind:
			0:
				if index!=fed or index>=hens: return
				fed+=1
			1:
				if index!=fed_chicks or index>=chick_ages.size(): return
				fed_chicks+=1
			2:
				if index!=fed_roosters or index>=rooster_count: return
				fed_roosters+=1
		stored_feed-=1
		if stored_feed<=0 or total_fed()>=flock_size():
			feeding_requested=false
		notice="Fed %d/%d birds today." % [total_fed(),flock_size()]

func settle_pending_care() -> void:
	# Resolve only care already requested, without waiting for visual visits.
	# next_care_visit starts at the first unserved bird, so completed visits
	# (including a bird currently walking away) cannot consume twice.
	if is_instance_valid(scene_3d):
		var visitor: Node3D=scene_3d.care_bird()
		if is_instance_valid(visitor):
			visitor.rotation.x=0
		scene_3d.clear_care_visit()
	for i in range(flock_size()+1):
		var visit := next_care_visit()
		if visit.x<0:
			break
		finish_care_visit(visit.x,visit.y,visit.z)
	feeding_requested=false

func hen_index_by_id(parent_id: int) -> int:
	for i in range(hen_data.size()):
		if int(hen_data[i].id)==parent_id: return i
	return -1

func hen_brooding_slot(index: int) -> int:
	if index<0 or index>=hen_data.size(): return -1
	return incubating_hen_ids.find(int(hen_data[index].id))

func egg_parent_index(egg: Dictionary) -> int:
	if egg.has("hen_id"):
		var index := hen_index_by_id(int(egg.hen_id))
		if index>=0 and hen_brooding_slot(index)<0 and not animal_is_sick(hen_data[index]) and not bool(hen_data[index].get("for_sale",false)): return index
		return -1
	# Legacy eggs had no mother ID.
	for i in range(hens):
		if hen_brooding_slot(i)<0 and not animal_is_sick(hen_data[i]) and not bool(hen_data[i].get("for_sale",false)): return i
	return -1

func incubatable_egg_index() -> int:
	if reserved_places()>=coop_capacity() or incubating.size()>=incubation_capacity(): return -1
	var selected := -1
	for i in range(nest_records.size()):
		if bool(nest_records[i].fertile) and egg_parent_index(nest_records[i])>=0:
			if selected<0 or int(nest_records[i].quality)<int(nest_records[selected].quality): selected=i
	return selected

func start_incubation() -> void:
	var selected := incubatable_egg_index()
	if selected<0:
		notice="No eligible fertile egg, mother, nest or coop space."
		return
	var parent := egg_parent_index(nest_records[selected])
	incubating_hen_ids.append(int(hen_data[parent].id))
	incubation_quality.append(int(nest_records[selected].quality))
	nest_records.remove_at(selected)
	fertile_eggs-=1
	nest_eggs-=1
	incubating.append(3)
	incubating_male.append(randf()<.5)
	notice="%s is brooding for 3 fed days." % hen_data[parent].name
	save_progress()

func nest_storage_capacity() -> int:
	return coop_capacity()*3

func hen_can_lay(index: int) -> bool:
	# No egg is destroyed, even when migrating an older overfull nest.
	if nest_eggs>=nest_storage_capacity(): return false
	if feeding_requested and stored_feed>0 and fed_roosters<rooster_count and not has_available_rooster(): return false
	return index>=0 and index<hens and index<fed and index<drunk_hens and hen_brooding_slot(index)<0 and not animal_is_sick(hen_data[index]) and int(hen_data[index].get("laid_day",0))!=day

func has_available_rooster() -> bool:
	for i in range(rooster_data.size()):
		var rooster: Dictionary=rooster_data[i]
		if i<fed_roosters and i<drunk_roosters and not bool(rooster.get("for_sale",false)) and not animal_is_sick(rooster): return true
	return false


func lay_hen_egg(index: int) -> bool:
	if not hen_can_lay(index): return false
	var record: Dictionary=hen_data[index]
	var quality := egg_quality(int(record.trust),randf())
	var fertile := not fertile_laid_today and not bool(record.get("for_sale",false)) and has_available_rooster()
	nest_records.append({"quality":quality,"fertile":fertile,"hen_id":int(record.id)})
	nest_eggs+=1
	record.lifetime_eggs=int(record.lifetime_eggs)+1
	record.laid_day=day
	if fertile:
		fertile_eggs+=1
		fertile_laid_today=true
	return true

func day_phase() -> String:
	if day_elapsed>=NIGHT_AT: return "Night"
	if day_elapsed>=EVENING_AT: return "Evening"
	return "Daylight"

func regrow_weeds() -> void:
	if not progression: return
	for i in range(plots.size()):
		var bed: Dictionary=plots[i]
		if int(bed.age)>=0 or int(bed.get("debris",0))!=0:
			bed.vacant_days=0
			continue
		bed.vacant_days=mini(WEED_DELAY,int(bed.get("vacant_days",0))+1)
		if int(bed.vacant_days)>=WEED_DELAY and posmod(day+i*7,WEED_INTERVAL)==0:
			bed.debris=1
			bed.hardness=1
			bed.prepared=false
			bed.vacant_days=0

func next_day() -> void:
	if merchant_pending:
		notice="Wait for the merchant to arrive before sleeping."
		return
	if work_index>=0:
		return
	use_finger=NO_USE_FINGER
	settle_pending_care()
	if feeder_level==1:
		# Basic bowl cannot hold overnight reserves; return unused grain.
		return_feed(stored_feed)
		stored_feed=0
	# Resolve unfinished nest visits without delaying sleep.
	for i in range(hens):
		lay_hen_egg(i)
	var trade_today := pending_order_value()>0 or shipment_value()>0 or animal_sale_value()>0
	update_pigs_at_dawn()
	update_cows_at_dawn()
	update_sheep_at_dawn()
	day+=1
	merchant_day=day if trade_today else 0
	merchant_pending=trade_today
	feed_cows_from_reserve()
	feed_sheep_from_reserve()
	day_elapsed=0.0
	while mill_pending>0: finish_mill(false)
	var completed_build := advance_construction()
	fertile_laid_today=false
	for bed in plots:
		if bed.age>=0 and (str(bed.crop)=="wheat" or bool(bed.wet)):
			bed.age=mini(crop_days(str(bed.crop)),bed.age+1)
		bed.wet=false
	regrow_weeds()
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
		if chick_ages[i]>=6:
			var male: bool=chick_male[i]
			var grown: Dictionary=chick_data[i]
			chick_data.remove_at(i)
			chick_ages.remove_at(i)
			chick_male.remove_at(i)
			scene_3d.remove_chick(i)
			if not bool(grown.custom_name):
				grown.name="%s %d" % ["Rooster" if male else "Hen",int(grown.id)]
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
			chick_male.append(incubating_male[i])
			incubating.remove_at(i)
			incubating_hen_ids.remove_at(i)
			incubating_male.remove_at(i)
			incubation_quality.remove_at(i)
			chick_ages.append(0)
			chick_data.append(new_bird("Chick",0))
	fed=0
	fed_chicks=0
	fed_roosters=0
	drunk_hens=0
	drunk_chicks=0
	drunk_roosters=0
	feeding_requested=false
	watered=false
	notice="Good morning! Collect deliveries, earnings and eggs."
	if stalled:
		notice="Some chicks need feed and water to grow."
	if not pig_birth_notice.is_empty(): notice=pig_birth_notice
	if not cow_news.is_empty(): notice=cow_news
	if not sheep_news.is_empty(): notice=sheep_news
	# New arrivals are counted before the daily automatic feeder queue starts.
	feeding_requested=stored_feed>0 and flock_size()>0
	if rooster_count>0:
		crow_until=clock+2.2
		if is_instance_valid(crow_audio):
			crow_audio.play()
	if completed_build: rebuild_world()
	elif is_instance_valid(scene_3d): scene_3d.update_construction_crews()
	save_progress()


func settle_merchant_arrival() -> void:
	if not merchant_pending or merchant_day!=day or day_elapsed<MERCHANT_ARRIVAL: return
	# Lock the transaction before mutating stock; it cannot settle twice.
	merchant_pending=false
	settle_animal_sales()
	# Index-based list buttons must be rebuilt before another touch is accepted.
	menu_buttons.clear()
	if menu_animal_id>=0 and bird_kind()>=0 and bird_index()<0:
		menu=-1
		menu_animal_id=-1
	if not rename_bird.is_empty():
		var still_present := false
		for kind in range(6):
			for record in animal_records(kind):
				if int(record.id)==int(rename_bird.id): still_present=true
		if not still_present:
			rename_bird={}
			rename_dialog.hide()
	deliver_pigs()
	deliver_cows()
	deliver_sheep()
	delivered_sheep_medicine+=ordered_sheep_medicine
	ordered_sheep_medicine=0
	delivered_cow_medicine+=ordered_cow_medicine
	ordered_cow_medicine=0
	delivered_wheat_seeds+=ordered_wheat_seeds
	ordered_wheat_seeds=0
	delivered_seeds+=ordered_seeds
	delivered_feed+=ordered_feed
	delivered_pig_medicine+=ordered_pig_medicine
	delivered_poultry_medicine+=ordered_poultry_medicine
	ordered_pig_medicine=0
	ordered_poultry_medicine=0
	delivered_carrots+=ordered_carrots
	delivered_wheat+=ordered_wheat
	ordered_carrots=0
	ordered_wheat=0
	ordered_seeds=0
	ordered_feed=0
	cash_due+=shipment_value()
	shipping_flour=0
	shipping_milk=0
	shipping_wool=0
	shipping_truffles=0
	shipping_wheat=0
	egg_shipping.fill(0)
	shipping_carrots=0
	shipping_eggs=0
	var arrivals := pending_birds()
	for i in range(ordered_hens):
		hens+=1
		hen_data.append(new_bird("Hen",6))
	for i in range(ordered_chicks+ordered_male_chicks):
		chick_ages.append(0)
		chick_male.append(i>=ordered_chicks)
		chick_data.append(new_bird("Chick",0))
	for i in range(ordered_roosters):
		rooster_data.append(new_bird("Rooster",6))
	rooster_count+=ordered_roosters
	ordered_hens=0
	ordered_chicks=0
	ordered_male_chicks=0
	ordered_roosters=0
	if arrivals>0:
		notice="%d new birds arrived at the coop!" % arrivals
	if watered:
		drunk_hens=hens
		drunk_chicks=chick_ages.size()
		drunk_roosters=rooster_count
	feeding_requested=stored_feed>0 and total_fed()<flock_size()
	notice="Merchant arrived! Deliveries and earnings ready."
	save_progress()

func order_bird(kind: int,male: bool=false) -> void:
	if merchant_pending: return
	var price: int=[24,9,20][kind]
	if gold<price or reserved_places()>=coop_capacity():
		notice="Not enough gold or coop space."
		return
	gold-=price
	match kind:
		0: ordered_hens+=1
		1:
			if male: ordered_male_chicks+=1
			else: ordered_chicks+=1
		2: ordered_roosters+=1
	notice="Bird ordered. Arrives tomorrow."
	save_progress()

func sale_count() -> int:
	match menu:
		SELL_HENS: return hens
		SELL_CHICKS: return chick_ages.size()
		SELL_ROOSTERS: return rooster_count
	return 0

func sell_bird(index: int) -> void:
	if index<0 or index>=sale_count(): return
	toggle_animal_sale(0 if menu==SELL_HENS else (1 if menu==SELL_CHICKS else 2),index)

func order_produce(kind: int) -> void:
	if merchant_pending: return
	var price := CARROT_BUY_PRICE if kind==0 else WHEAT_BUY_PRICE
	var count := mini(quantity,gold/price)
	if count<=0: return
	gold-=count*price
	if kind==0: ordered_carrots+=count
	else: ordered_wheat+=count
	notice="Ordered %d produce. Arrives tomorrow." % count
	save_progress()

func pending_order_counts() -> Array[int]:
	return [ordered_seeds,ordered_wheat_seeds,ordered_feed,ordered_hens,ordered_chicks,ordered_roosters,ordered_pigs,ordered_male_chicks,ordered_male_piglets,ordered_sows,ordered_boars,ordered_pig_medicine,ordered_poultry_medicine,ordered_carrots,ordered_wheat,ordered_female_calves,ordered_male_calves,ordered_cows,ordered_bulls,ordered_cow_medicine,ordered_female_lambs,ordered_male_lambs,ordered_ewes,ordered_rams,ordered_sheep_medicine]

func pending_order_value() -> int:
	var counts := pending_order_counts()
	var total := 0
	for i in range(counts.size()): total+=counts[i]*int(ORDER_PRICES[i])
	return total

func cancel_order(kind: int,amount: int) -> void:
	if merchant_pending: return
	var counts := pending_order_counts()
	if kind<0 or kind>=counts.size(): return
	var count := mini(maxi(0,amount),counts[kind])
	if count==0: return
	match kind:
		0: ordered_seeds-=count
		1: ordered_wheat_seeds-=count
		2: ordered_feed-=count
		3: ordered_hens-=count
		4: ordered_chicks-=count
		5: ordered_roosters-=count
		6: ordered_pigs-=count
		7: ordered_male_chicks-=count
		8: ordered_male_piglets-=count
		9: ordered_sows-=count
		10: ordered_boars-=count
		11: ordered_pig_medicine-=count
		12: ordered_poultry_medicine-=count
		13: ordered_carrots-=count
		14: ordered_wheat-=count
		15: ordered_female_calves-=count
		16: ordered_male_calves-=count
		17: ordered_cows-=count
		18: ordered_bulls-=count
		19: ordered_cow_medicine-=count
		20: ordered_female_lambs-=count
		21: ordered_male_lambs-=count
		22: ordered_ewes-=count
		23: ordered_rams-=count
		24: ordered_sheep_medicine-=count
	var refund := count*int(ORDER_PRICES[kind])
	gold+=refund
	notice="Cancelled %d | Refunded %d gold." % [count,refund]
	save_progress()

func shipment_value() -> int:
	return shipping_carrots*5+shipping_wheat*WHEAT_PRICE+egg_value(egg_shipping)+shipping_truffles*TRUFFLE_PRICE+shipping_flour*FLOUR_PRICE+shipping_milk*20+shipping_wool*30

func withdraw_shipment(kind: int,amount: int) -> void:
	if merchant_pending: return
	var count := maxi(0,amount)
	match kind:
		0:
			count=mini(count,mini(shipping_carrots,bag_room("carrots")))
			shipping_carrots-=count
			carrots+=count
		1:
			count=mini(count,mini(shipping_wheat,bag_room("wheat")))
			shipping_wheat-=count
			wheat+=count
		2:
			count=mini(count,mini(shipping_truffles,bag_room("truffles")))
			shipping_truffles-=count
			truffles+=count
		9:
			count=mini(count,mini(shipping_wool,bag_room("wool")))
			shipping_wool-=count
			wool+=count
		8:
			count=mini(count,mini(shipping_milk,bag_room("milk")))
			shipping_milk-=count
			milk+=count
		7:
			count=mini(count,mini(shipping_flour,bag_room("flour")))
			shipping_flour-=count
			flour+=count
		3,4,5,6:
			var quality := kind-3
			count=mini(count,mini(egg_shipping[quality],bag_room("egg_%d" % quality)))
			egg_shipping[quality]-=count
			egg_stock[quality]+=count
			shipping_eggs-=count
			eggs+=count
		_: return
	notice="Returned %d products to your bag." % count
	save_progress()

func build_quote(kind: int) -> Vector2i:
	match kind:
		1: return Vector2i(60,2) if not coop_built else Vector2i.ZERO
		2: return Vector2i(100,2) if not pen_built else Vector2i.ZERO
		3: return Vector2i(45,1) if not mill_built else Vector2i.ZERO
		4: return Vector2i(HOUSE_PRICES[house_level-1],HOUSE_DAYS[house_level-1]) if house_level<4 else Vector2i.ZERO
		5: return Vector2i(COOP_PRICES[coop_level-1],coop_level+1) if coop_built and coop_level<4 else Vector2i.ZERO
		6: return Vector2i(PIG_PEN_PRICES[pig_pen_level-1],pig_pen_level+1) if pen_built and pig_pen_level<4 else Vector2i.ZERO
		7: return Vector2i(FEEDER_PRICES[feeder_level-1],1) if coop_built and feeder_level<3 else Vector2i.ZERO
		8: return Vector2i(PIG_FEED_PRICES[pig_feeder_level-1],1) if pen_built and pig_feeder_level<3 else Vector2i.ZERO
		9: return Vector2i(90,2) if not cellar_built else Vector2i.ZERO
		10: return Vector2i(int(LivestockRules.SPECIES.cow.build_prices[cow_level]),int(LivestockRules.SPECIES.cow.build_days[cow_level])) if cow_level<3 else Vector2i.ZERO
		11: return Vector2i(COW_FEED_PRICES[cow_feeder_level-1],1) if cow_level>0 and cow_feeder_level<3 else Vector2i.ZERO
		12: return Vector2i(int(LivestockRules.SPECIES.sheep.build_prices[sheep_level]),int(LivestockRules.SPECIES.sheep.build_days[sheep_level])) if sheep_level<3 else Vector2i.ZERO
		13: return Vector2i(SHEEP_FEED_PRICES[sheep_feeder_level-1],1) if sheep_level>0 and sheep_feeder_level<3 else Vector2i.ZERO
	return Vector2i.ZERO

func construction_site(kind: int) -> int:
	match kind:
		1,5,7: return 1
		2,6,8: return 2
		10,11: return 10
		12,13: return 12
	return kind

func can_begin_build(kind: int) -> bool:
	var quote := build_quote(kind)
	if quote.x<=0 or gold<quote.x or construction_jobs.size()>=MAX_BUILDS: return false
	for job in construction_jobs:
		if construction_site(int(job.kind))==construction_site(kind): return false
	return true

func sync_construction_summary() -> void:
	construction_kind=0 if construction_jobs.is_empty() else int(construction_jobs[0].kind)
	construction_days=0 if construction_jobs.is_empty() else int(construction_jobs[0].remaining)

func build_status(job: Dictionary) -> String:
	return "Starts tomorrow | %d work days" % int(job.remaining) if day<int(job.start_day) else "Under construction | %d work days left" % int(job.remaining)

func begin_build(kind: int) -> void:
	if not can_begin_build(kind):
		notice="Unavailable, insufficient gold, site occupied, or both crews busy."
		return
	var quote := build_quote(kind)
	gold-=quote.x
	construction_jobs.append({"kind":kind,"remaining":quote.y,"start_day":day+1})
	sync_construction_summary()
	notice="%s: work starts tomorrow, %d full days." % [BUILD_NAMES[kind],quote.y]
	save_progress()

func complete_build(kind: int) -> void:
	match kind:
		1: coop_built=true
		2: pen_built=true
		3: mill_built=true
		4: house_level+=1
		5: coop_level+=1
		6: pig_pen_level+=1
		7: feeder_level+=1
		8: pig_feeder_level+=1
		9: cellar_built=true
		10: cow_level+=1
		11: cow_feeder_level+=1
		12: sheep_level+=1
		13: sheep_feeder_level+=1

func advance_construction() -> bool:
	var completed := false
	for i in range(construction_jobs.size()-1,-1,-1):
		var job: Dictionary=construction_jobs[i]
		if day<=int(job.start_day): continue
		job.remaining=int(job.remaining)-1
		if int(job.remaining)>0: continue
		complete_build(int(job.kind))
		construction_jobs.remove_at(i)
		completed=true
	sync_construction_summary()
	return completed

func upgrade_tool(index: int) -> void:
	if index<0 or index>=TOOL_KEYS.size(): return
	var key: String=TOOL_KEYS[index]
	var tier := int(get(key))
	if tier>=3: return
	var price: int=TOOL_PRICES[index][tier-1]
	if gold<price:
		notice="Not enough gold."
		return
	gold-=price
	set(key,tier+1)
	notice="%s upgraded to tier %d." % [TOOL_NAMES[index],tier+1]
	save_progress()

# Inventory counts are aggregated by item/egg grade. Each stack holds STACK_SIZE.
# Old saves may be over capacity; nothing is deleted. Remove items or upgrade.
func bag_count(key: String) -> int:
	if key.begins_with("egg_"):
		return egg_stock[int(key.get_slice("_",1))]
	return int(get(key))

func bag_keys() -> Array[String]:
	return ["seeds","wheat_seeds","carrots","wheat","feed","manure","truffles","egg_0","egg_1","egg_2","egg_3","wood","stone","fiber","pig_medicine","poultry_medicine","flour","milk","cow_medicine","wool","sheep_medicine"]

func stack_slots(count: int) -> int:
	return ceili(float(maxi(0,count))/float(STACK_SIZE))

func bag_used() -> int:
	var total := 0
	for key in bag_keys(): total+=stack_slots(bag_count(key))
	return total

func bag_capacity() -> int:
	return BAG_CAPS[bag_level-1]

func bag_room(key: String) -> int:
	var count := bag_count(key)
	return maxi(0,(bag_capacity()-bag_used()+stack_slots(count))*STACK_SIZE-count)

func upgrade_bag() -> void:
	if bag_level>=4 or gold<BAG_PRICES[bag_level-1]: return
	gold-=BAG_PRICES[bag_level-1]
	bag_level+=1
	notice="Backpack upgraded to %d slots." % bag_capacity()
	save_progress()

func delivery_item_count() -> int:
	return delivered_seeds+delivered_wheat_seeds+delivered_feed+delivered_pig_medicine+delivered_poultry_medicine+delivered_carrots+delivered_wheat+delivered_cow_medicine+delivered_sheep_medicine

func collect_delivery() -> void:
	var moved := 0
	for pair in [["seeds","delivered_seeds"],["wheat_seeds","delivered_wheat_seeds"],["feed","delivered_feed"],["pig_medicine","delivered_pig_medicine"],["poultry_medicine","delivered_poultry_medicine"],["carrots","delivered_carrots"],["wheat","delivered_wheat"],["cow_medicine","delivered_cow_medicine"],["sheep_medicine","delivered_sheep_medicine"]]:
		var key: String=pair[0]
		var source: String=pair[1]
		var count := mini(int(get(source)),bag_room(key))
		set(key,int(get(key))+count)
		set(source,int(get(source))-count)
		moved+=count
	notice="Collected %d items. Remaining supplies stay here." % moved if delivery_item_count()>0 else "Deliveries collected."
	save_progress()

func return_feed(amount: int) -> void:
	var count := mini(amount,bag_room("feed"))
	feed+=count
	# Unused basic feeder rations are never lost if the backpack filled meanwhile.
	delivered_feed+=amount-count

func collect_eggs() -> void:
	var remaining: Array[Dictionary]=[]
	var moved := 0
	for record in nest_records:
		var quality := int(record.quality)
		if bag_room("egg_%d" % quality)>0:
			egg_stock[quality]+=1
			eggs+=1
			moved+=1
		else: remaining.append(record)
	nest_records.assign(remaining)
	nest_eggs=nest_records.size()
	fertile_eggs=0
	for record in nest_records:
		if bool(record.fertile): fertile_eggs+=1
	notice="Collected %d eggs. Remaining eggs stay in nest." % moved if nest_eggs>0 else "Eggs collected."
	save_progress()

func cellar_total() -> int:
	return cellar_carrots+cellar_wheat

func cellar_move(index: int,deposit: bool) -> void:
	if not cellar_built or index<0 or index>1: return
	var key: String=["carrots","wheat"][index]
	var stored := "cellar_"+key
	var count := mini(quantity,mini(int(get(key)),CELLAR_CAP-cellar_total())) if deposit else mini(quantity,mini(int(get(stored)),bag_room(key)))
	if count<=0:
		notice="No room or no items to move."
		return
	set(key,int(get(key))+(-count if deposit else count))
	set(stored,int(get(stored))+(count if deposit else -count))
	notice="Stored %d safely." % count if deposit else "Returned %d to backpack." % count
	save_progress()

func pantry_total() -> int:
	return pantry_carrots+pantry_wheat+pantry_feed+pantry_seeds

func pantry_move(index: int,deposit: bool) -> void:
	if house_level<2 or index<0 or index>3: return
	var key: String=["carrots","wheat","feed","seeds"][index]
	var stored := "pantry_"+key
	var n := mini(quantity,mini(int(get(key)),PANTRY_CAPS[house_level-1]-pantry_total())) if deposit else mini(quantity,mini(int(get(stored)),bag_room(key)))
	if n<=0:
		notice="No room or no items to move."
		return
	set(key,int(get(key))+(-n if deposit else n))
	set(stored,int(get(stored))+(n if deposit else -n))
	save_progress()

func sale_amount(stock: int) -> int:
	return stock if quantity_all and menu in [SHIP_ADD_MENU,SHIP_EGGS_MENU] else mini(stock,quantity)

func menu_action(action: int) -> void:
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
			var count := sale_amount(flour)
			flour-=count
			shipping_flour+=count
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
	if action>=TOOL_UPGRADE_BASE and action<TOOL_UPGRADE_BASE+TOOL_KEYS.size():
		if menu==TOOLS_MENU: upgrade_tool(action-TOOL_UPGRADE_BASE)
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
		husbandry_tab=action-241
		menu_content_page=0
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
		breed_pig(sale_page*4+action-120)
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
			notice="Selected: Harvest (carrots)"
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
			if save_available: open_menu(NEW_GAME_MENU)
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
			var count := mini(quantity,gold/2)
			if count<=0:
				notice="Not enough gold."
			else:
				gold-=count*2
				if action==10:
					ordered_seeds+=count
				else:
					ordered_feed+=count
				notice="Ordered %d. Delivery tomorrow." % count
		13:
			var count := mini(quantity,gold/WHEAT_SEED_PRICE)
			if count>0:
				gold-=count*WHEAT_SEED_PRICE
				ordered_wheat_seeds+=count
				notice="Ordered %d wheat seeds. Delivery tomorrow." % count
			else:
				notice="Not enough gold."
		12: collect_delivery()
		20:
			var count := sale_amount(carrots)
			carrots-=count
			shipping_carrots+=count
			notice="Packed %d carrots." % count
		23:
			var count := sale_amount(wheat)
			wheat-=count
			shipping_wheat+=count
			notice="Packed %d wheat." % count
		150: open_menu(4)
		151: open_menu(5)
		152: open_menu(COOP_PRODUCTS_MENU)
		153: open_menu(3)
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
		142: open_menu(ORDER_DELIVERIES_MENU)
		143: open_menu(ORDER_SUMMARY_MENU)
		144: open_menu(ORDER_CANCEL_MENU)
		145: open_menu(SHIP_ADD_MENU)
		146: open_menu(SHIP_REMOVE_MENU)
		147: open_menu(SHIP_REMOVE_EGGS_MENU)
		148: open_menu(1)
		149: open_menu(ORDER_SUMMARY_MENU)
		21: open_menu(SHIP_EGGS_MENU)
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
		102: open_menu(PIG_PEN_MENU)
		130: open_menu(PIG_BREED_MENU)
		131: upgrade_pig_pen()
		132: open_menu(PIG_FEED_MENU)
		133: upgrade_pig_feeder()
		134: feed_pig_carrots()
		135: open_menu(PIG_PRODUCTS_MENU)
		136:
			var count := mini(manure_ready,bag_room("manure"))
			manure+=count
			manure_ready-=count
			notice="Collected %d fertilizer." % count
		137:
			var count := mini(truffles_ready,bag_room("truffles"))
			truffles+=count
			truffles_ready-=count
			notice="Collected %d truffles." % count
		138:
			var count := sale_amount(truffles)
			truffles-=count
			shipping_truffles+=count
			notice="Packed %d truffles." % count
		95: mill_feed(quantity)
		96,97:
			selected_crop="wheat" if action==97 else "carrot"
			mode=0
			notice="Selected: %s seeds" % selected_crop
			close_menu()
		90,91,92,93:
			var quality := action-90
			var count := sale_amount(egg_stock[quality])
			egg_stock[quality]-=count
			egg_shipping[quality]+=count
			eggs-=count
			shipping_eggs+=count
			notice="Packed %d %s eggs." % [count,EGG_NAMES[quality]]
		94: open_menu(SHIP_ADD_MENU)
		22:
			gold+=cash_due
			cash_due=0
			notice="Sales earnings collected."
		30:
			close_menu()
			next_day()
		40: collect_eggs()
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
	for key in ICON_ART:
		var image := Image.new()
		if image.load_svg_from_string(ICON_ART[key]) == OK:
			icon_textures[key]=ImageTexture.create_from_image(image)

func icon_at(key: String,center: Vector2,size: float,muted: bool=false) -> void:
	if not icon_textures.has(key):
		return
	var tint := Color(.78,.78,.73,.62) if muted else Color.WHITE
	draw_texture_rect(icon_textures[key],Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size),false,tint)

func menu_detail_icon(index: int) -> String:
	# A safe fallback makes new detail rows independent of icon list length.
	var icons: Array[String]=["book"]
	if menu==BUILD_MENU: icons=["coin","hammer"]
	elif menu==LAND_MENU: icons=["land","hoe","coin"]
	elif menu==TOOLS_MENU: icons=["toolkit","pickaxe","upgrade"]
	elif menu==FIELD_TOOLS_MENU: icons=["toolkit"]
	elif menu==PANTRY_MENU: icons=["pantry","crate"]
	elif menu==SETTINGS_MENU: icons=["graphics","sound"]
	elif bird_kind()>=0:
		icons=[["hen","chick","rooster","pig","cow","sheep"][bird_kind()],"sun","heart","grain","water","egg","clock"]
	elif menu in [COW_LEDGER,SHEEP_LEDGER]: icons=["cow" if menu==COW_LEDGER else "sheep","feeder","medicine","feed_sack","clock"]
	elif menu==PIG_FEED_MENU: icons=["feeder","grain","feed_sack"]
	elif menu in [PIG_PEN_MENU,SELL_PIGS_MENU,PIG_BREED_MENU,PIG_PRODUCTS_MENU]:
		icons=["pig","grain","water","coin","clock"]
	elif menu in [SHIP_EGGS_MENU,SHIP_REMOVE_EGGS_MENU]:
		icons=["egg"]
	elif menu in [MILL_MENU,SOW_MENU]:
		icons=["wheat","grain","seed"]
	elif menu in [ORDER_SEEDS_MENU,ORDER_SUPPLIES_MENU,ORDER_DELIVERIES_MENU,ORDER_SUMMARY_MENU,ORDER_CANCEL_MENU]:
		icons=["coin","parcel","grain","clock"]
	elif menu in [SHIP_ADD_MENU,SHIP_REMOVE_MENU]:
		icons=["crate","bag","coin"]
	elif menu>=SELL_MENU:
		icons=["hen","coin","clock"]
	else:
		match menu:
			0: icons=["coin","clock","parcel"]
			1: icons=["coin","carrot","crate","coin"]
			2: icons=["sun","moon","clock"]
			3: icons=["hen","egg","chick","sun","egg"]
			4: icons=["grain","hen","grain","coin"]
			5: icons=["water","hen","sun"]
	return icons[clampi(index,0,icons.size()-1)]

func rounded_panel(rect: Rect2,fill: Color,border: Color,radius: int=10,thickness: int=1) -> void:
	var key := "%s:%s:%d:%d" % [fill.to_html(),border.to_html(),radius,thickness]
	if not menu_styles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color=fill
		style.border_color=border
		style.set_border_width_all(thickness)
		style.set_corner_radius_all(radius)
		style.anti_aliasing=true
		style.border_blend=true
		menu_styles[key]=style
	draw_style_box(menu_styles[key],rect)

func menu_action_icon(action: int) -> String:
	if action==1500: return "crate"
	if action>=1540 and action<1578: return "call"
	if action==1580: return "back"
	if action>=1510 and action<1526: return RESOURCE_ICONS[(action-1510)%8]
	if action>=1530 and action<=1534: return ["hen","pig","cow","sheep","back"][action-1530]
	if action in [1420,1421,1422,1423,1437,1438] or action>=1450 and action<1468: return "sheep"
	if action==1424: return "medicine"
	if action in [1430,1431,1432,1433]: return ["feeder","trough","manure","shears"][action-1430]
	if action in [1434,1435,1436]: return "wool"
	if action in [1412,1413]: return "hammer"
	if action==1439: return "call"
	if action in [1320,1321,1322,1323]: return "cow"
	if action==1324: return "medicine"
	if action in [1330,1331,1332,1333]: return ["feeder","trough","manure","milk_pail"][action-1330]
	if action in [1334,1335,1336]: return "milk"
	if action in [1310,1311]: return "hammer"
	if action>=1350 and action<1362: return "cow"
	if action in [1337,1338]: return "cow"
	if action==1339: return "call"
	if action>=CANCEL_ANIMAL_SALE_BASE and action<CANCEL_ANIMAL_SALE_BASE+384: return "cancel"
	if action in [815,816,817,818]: return "flour"
	if action in [812,813]: return "carrot"
	if action==814: return "wheat"
	if action==819: return "book"
	if action==808: return "book"
	if action in [809,810,811]: return "medicine"
	if action in [804,805,806]: return "pig"
	if action==807: return "chick"
	if action>=TOOL_UPGRADE_BASE and action<TOOL_UPGRADE_BASE+TOOL_KEYS.size(): return TOOL_ICONS[action-TOOL_UPGRADE_BASE]
	# Utility actions have their own glyphs; resource icons match inventory.
	if action in [-1,-2,-3,-6]: return ""
	if action==PET_CALL_NEXT: return "call"
	if action>=PET_CALL_BASE and action<PET_CALL_BASE+256: return "call"
	if action>=761 and action<=768: return ["coop","pen","quern","home","coop","pen","feeder","feeder"][action-761]
	if action>=780 and action<=787: return ["carrot","wheat","feed_sack","carrot_seed"][(action-780)%4]
	if menu==ORDER_CANCEL_MENU and action>=170 and action<170+ORDER_NAMES.size(): return ["carrot_seed","wheat_seed","feed_sack","hen","chick","rooster","pig","chick","pig","pig","pig","medicine","medicine","carrot","wheat","cow","cow","cow","cow","medicine","sheep","sheep","sheep","sheep","medicine"][action-170]
	if action in [90,91,92,93]: return ["egg","egg_good","egg_high","egg_excellent"][action-90]
	if action>=183 and action<=186: return ["egg","egg_good","egg_high","egg_excellent"][action-183]
	if action>=190 and action<=193: return ["hen","chick","rooster","pig"][clampi(animal_group,0,3)]
	if action>=80 and action<=83: return "rooster" if menu==SELL_ROOSTERS else ("chick" if menu==SELL_CHICKS else "hen")
	var keys := {-4:"back",-5:"forward",-10:"heart",-11:"check",-12:"check",-13:"animals",30:"bed",43:"rooster",46:"animals",49:"rooster",50:"feeder",51:"upgrade",52:"coop",60:"trough",73:"rename",84:"back",85:"forward",86:"back",87:"back",94:"back",98:"pig",100:"trough",101:"pig",102:"back",131:"pen" if pen_built else "starter_pen",132:"feeder",133:"upgrade",135:"manure",140:"seed",143:"book",144:"cancel",148:"back",149:"back",150:"feeder",151:"trough",152:"egg",153:"back",154:"animals",155:"pig",156:"hen",157:"chick",158:"rooster",159:"back",160:"back",161:"call",162:"trough",163:"animals",164:"back",230:"home",231:"home",232:"home",233:"settings",234:"back",235:"graphics",236:"sound",237:"carrot_seed",238:"book",239:"save",240:"home",241:"feeder",242:"animals",243:"crate",244:"heart",769:"hammer",770:"land",771:"land",772:"toolkit",773:"upgrade",774:"hoe",775:"axe",776:"pickaxe",777:"pantry",778:"back",779:"sickle",788:"carrot",789:"cellar",790:"carrot",791:"wheat",792:"carrot",793:"wheat",794:"cellar",795:"bag",796:"upgrade",797:"feed_sack",798:"bag"}
	return str(keys.get(action,ACTION_ICONS.get(action,"book")))

func modern_button_color(enabled: bool,action: int) -> Color:
	if action==-12: return Color("#416b36")
	return COZY_INK if enabled else Color("#927f63")

func draw_modern_tab(rect: Rect2,label: String,action: int,active: bool) -> void:
	var m := menu_ui
	rounded_panel(rect,Color("#bbd795") if active else Color("#e7c99b"),Color("#779f58") if active else COZY_EDGE,int(8*m),1)
	var size := mini(maxi(10,int(12*m)),maxi(9,int(rect.size.x/(float(label.length())*.62+1))))
	icon_at(menu_action_icon(action),rect.position+Vector2(rect.size.x*.5,10*m),18*m)
	draw_string(font,Vector2(rect.position.x,rect.position.y+30*m),label,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,size,Color("#334d2d") if active else COZY_INK)
	menu_buttons.append({"rect":rect,"action":action})

func menu_button(rect: Rect2,label: String,action: int,enabled: bool=true) -> void:
	var primary := enabled and (action in [30,230,232,240,PET_CALL_NEXT] or (action==-6 and quantity_all))
	var fill := Color("#b7d495") if primary else (Color("#fae9c5") if enabled else (Color("#e2ebc6") if action==-12 else Color("#e4d1ad")))
	var edge := Color("#759d55") if primary or action==-12 else (COZY_EDGE if enabled else Color("#c6ae88"))
	rounded_panel(Rect2(rect.position+Vector2(0,2*menu_ui),rect.size),Color(0.35,.20,.10,.18),Color.TRANSPARENT,int(9*menu_ui),0)
	rounded_panel(rect,fill,edge,int(9*menu_ui),1)
	var color := modern_button_color(enabled,action)
	var icon_key := menu_action_icon(action)
	var inset := 9*menu_ui
	if not icon_key.is_empty():
		var icon_size := minf(29*menu_ui,rect.size.y-6*menu_ui)
		icon_at(icon_key,rect.position+Vector2(7*menu_ui+icon_size*.5,rect.size.y*.5),icon_size,not enabled)
		inset=12*menu_ui+icon_size
	var text_size := maxi(15,int(19*menu_ui))
	if action in [-1,-2,-3]:
		var center := rect.get_center()
		var radius := 6*menu_ui
		if action==-1:
			draw_line(center-Vector2.ONE*radius,center+Vector2.ONE*radius,color,2*menu_ui,true)
			draw_line(center+Vector2(-radius,radius),center+Vector2(radius,-radius),color,2*menu_ui,true)
		else:
			draw_line(center-Vector2(radius,0),center+Vector2(radius,0),color,2*menu_ui,true)
			if action==-3:
				draw_line(center-Vector2(0,radius),center+Vector2(0,radius),color,2*menu_ui,true)
	else:
		var available := rect.size.x-inset-5*menu_ui
		draw_string(font,rect.position+Vector2(inset,rect.size.y*.5+text_size*.34),label,HORIZONTAL_ALIGNMENT_CENTER if action in [-4,-5,-6] else HORIZONTAL_ALIGNMENT_LEFT,available,text_size,color)
	if enabled:
		menu_buttons.append({"rect":rect,"action":action})

func draw_bag_items(origin: Vector2,w: float,h: float) -> void:
	var keys := ["carrot_seed","carrot","feed_sack","wheat_seed","wheat","egg","egg_good","egg_high","egg_excellent","manure","truffle","wood","stone","fiber","medicine","medicine","flour","milk","medicine","wool","medicine"]
	var labels := ["Carrot seeds","Carrots","Feed","Wheat seeds","Wheat","Regular eggs","Good eggs","High quality eggs","Excellent eggs","Fertilizer","Truffles","Wood","Stone","Plant fiber","Pig medicine","Poultry medicine","Flour","Milk","Cow medicine","Wool","Sheep medicine"]
	var values := [seeds,carrots,feed,wheat_seeds,wheat,egg_stock[0],egg_stock[1],egg_stock[2],egg_stock[3],manure,truffles,wood,stone,fiber,pig_medicine,poultry_medicine,flour,milk,cow_medicine,wool,sheep_medicine]
	var m := menu_ui
	var cols := 2 if w>=350*m else 1
	var cell_w := (w-24*m-float(cols-1)*8*m)/float(cols)
	var cell_h := 57*m
	var rows_per_page := maxi(1,floori((h-143*m)/(cell_h+5*m)))
	var cap_color := Color("#a45d49") if bag_used()>=bag_capacity() else Color("#52713d")
	draw_string(font,origin+Vector2(12*m,64*m),"%d / %d slots | %d per stack" % [bag_used(),bag_capacity(),STACK_SIZE],HORIZONTAL_ALIGNMENT_LEFT,w-24*m,int(15*m),cap_color)
	menu_button(Rect2(origin+Vector2(12*m,73*m),Vector2(w-24*m,32*m)),"Backpack upgrades",795)
	var per_page := rows_per_page*cols
	menu_content_pages=ceili(float(keys.size())/float(per_page))
	menu_content_page=clampi(menu_content_page,0,menu_content_pages-1)
	var first := menu_content_page*per_page
	for i in range(first,mini(keys.size(),first+per_page)):
		var local := i-first
		var pos := origin+Vector2(12*m+float(local%cols)*(cell_w+8*m),110*m+floorf(float(local)/float(cols))*(cell_h+5*m))
		var rect := Rect2(pos,Vector2(cell_w,cell_h))
		rounded_panel(rect,Color("#fff0cf"),Color("#cfaa72"),int(9*m))
		var icon_size := 33*m
		icon_at(keys[i],pos+Vector2(icon_size*.5+6*m,cell_h*.5),icon_size*(float(EGG_SCALES[i-5])/1.45 if i>=5 and i<9 else 1.0))
		var label_size := mini(int(16*m),maxi(10,int((cell_w-icon_size-14*m)/maxf(1.0,float(labels[i].length())*.54))))
		draw_string(font,pos+Vector2(icon_size+11*m,cell_h*.38),labels[i],HORIZONTAL_ALIGNMENT_LEFT,cell_w-icon_size-14*m,label_size,Color("#805c3a"))
		draw_string(font,pos+Vector2(icon_size+11*m,cell_h*.82),"%d (%d slots)" % [values[i],stack_slots(int(values[i]))],HORIZONTAL_ALIGNMENT_LEFT,cell_w-icon_size-14*m,int(15*m),Color("#52713d"))
	draw_menu_pagination(origin,w,h)

func draw_menu_pagination(origin: Vector2,w: float,h: float) -> void:
	if menu_content_pages<=1: return
	var m := menu_ui
	var y := origin.y+h-41*m
	menu_button(Rect2(Vector2(origin.x+12*m,y),Vector2(93*m,32*m)),"Previous",-4,menu_content_page>0)
	menu_button(Rect2(Vector2(origin.x+w-105*m,y),Vector2(93*m,32*m)),"Next",-5,menu_content_page+1<menu_content_pages)
	draw_string(font,Vector2(origin.x+110*m,y+22*m),"%d / %d" % [menu_content_page+1,menu_content_pages],HORIZONTAL_ALIGNMENT_CENTER,w-220*m,int(16*m),COZY_INK)

func menu_wrap(value: String,width: float,size: int) -> Array[String]:
	var lines: Array[String]=[]
	var line := ""
	for word in value.split(" "):
		var candidate := word if line.is_empty() else line+" "+word
		if not line.is_empty() and font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			lines.append(line)
			line=word
		else:
			line=candidate
	if not line.is_empty(): lines.append(line)
	return lines

func draw_menu() -> void:
	menu_buttons.clear()
	draw_rect(Rect2(Vector2.ZERO,screen),Color(.14,.20,.10,.44))
	menu_ui=clampf(minf(screen.x/420.0,screen.y/520.0),.9,1.5)
	var m := menu_ui
	var w := minf(screen.x-16*m,620*m)
	var h := minf(screen.y-16*m,620*m)
	var origin := (screen-Vector2(w,h))*.5
	rounded_panel(Rect2(origin+Vector2(0,4*m),Vector2(w,h)),Color(0,0,0,.24),Color.TRANSPARENT,int(16*m),0)
	rounded_panel(Rect2(origin,Vector2(w,h)),COZY_WOOD,Color("#64432d"),int(15*m),2)
	rounded_panel(Rect2(origin+Vector2(5*m,5*m),Vector2(w-10*m,h-10*m)),COZY_CREAM,Color("#d3a76a"),int(11*m),1)
	rounded_panel(Rect2(origin+Vector2(5*m,5*m),Vector2(w-10*m,39*m)),COZY_WOOD,Color("#c39259"),int(11*m),1)
	var title := "Backpack"
	if menu<6:
		title=STATION_NAMES[menu]
	elif bird_kind()==SHEEP_KIND:
		title=str(bird_record(SHEEP_KIND,bird_index()).get("name","Sheep"))
	elif menu==SHEEP_LEDGER: title="Sheep Barn"
	elif bird_kind()==COW_KIND:
		title=str(bird_record(COW_KIND,bird_index()).get("name","Cattle"))
	elif menu==COW_LEDGER: title="Cowshed"
	elif bird_kind()==3:
		title=str(bird_record(3,bird_index()).get("name","Pig"))
	elif menu>=SELL_MENU:
		title={TITLE_MENU:"Greenhill Farm",SETTINGS_MENU:"Settings",NEW_GAME_MENU:"New game",HELP_MENU:"Controls",BUILD_MENU:"Farm construction",LAND_MENU:"Field expansion",TOOLS_MENU:"Tools",FIELD_TOOLS_MENU:"Choose tool",PANTRY_MENU:"Pantry",CELLAR_MENU:"Root Cellar",BAG_UPGRADE_MENU:"Backpack upgrades",DAILY_CARE_MENU:"Daily Care",RESOURCE_CHEST_MENU:"Resource Chest",PIG_PEN_MENU:"Pig Pen",SELL_PIGS_MENU:"Sell pigs",PIG_BREED_MENU:"Breed pigs",PIG_FEED_MENU:"Pig feed",PIG_PRODUCTS_MENU:"Pig products",SELL_MENU:"Sell birds",SELL_HENS:"Sell hens",SELL_CHICKS:"Sell chicks",SELL_ROOSTERS:"Sell roosters",ORDER_BIRDS:"Order animals",SHIP_EGGS_MENU:"Ship eggs",MILL_MENU:"Hand Quern",SOW_MENU:"Choose seeds",ORDER_PRODUCE_MENU:"Order produce",SHIP_SUMMARY_MENU:"Shipment summary",ORDER_SEEDS_MENU:"Order seeds",ORDER_SUPPLIES_MENU:"Animal supplies",ORDER_DELIVERIES_MENU:"Deliveries",ORDER_SUMMARY_MENU:"Order summary",ORDER_CANCEL_MENU:"Cancel orders",PIG_WATER_MENU:"Pig water",ANIMAL_LIST_MENU:"Animals",ANIMAL_GROUP_MENU:"Choose animals",COOP_PRODUCTS_MENU:"Eggs & incubation",SHIP_ADD_MENU:"Add products",SHIP_REMOVE_MENU:"Remove products",SHIP_REMOVE_EGGS_MENU:"Return eggs"}.get(menu,"Birds")
	elif bird_kind()>=0:
		title=str(bird_record(bird_kind(),bird_index()).get("name","Bird"))
	var title_icon: String=MENU_ICONS[menu] if menu<7 else ("chick" if bird_kind()==1 else ("egg" if menu==SHIP_EGGS_MENU else ("quern" if menu==MILL_MENU else ("carrot_seed" if menu==SOW_MENU else "hen"))))
	if bird_kind()==3 or menu in [PIG_PEN_MENU,SELL_PIGS_MENU,PIG_BREED_MENU,PIG_FEED_MENU,PIG_PRODUCTS_MENU]: title_icon="pig"
	if menu in [ORDER_SEEDS_MENU,ORDER_SUPPLIES_MENU,ORDER_DELIVERIES_MENU,ORDER_SUMMARY_MENU,ORDER_CANCEL_MENU]: title_icon="mail"
	if menu in [SHIP_ADD_MENU,SHIP_REMOVE_MENU,SHIP_REMOVE_EGGS_MENU]: title_icon="crate"
	if menu==PIG_WATER_MENU: title_icon="water"
	if menu==COOP_PRODUCTS_MENU: title_icon="egg"
	if menu==ANIMAL_LIST_MENU and animal_group==3: title_icon="pig"
	if bird_kind()==2: title_icon="rooster"
	if bird_kind()==COW_KIND or menu==COW_LEDGER: title_icon="cow"
	if bird_kind()==SHEEP_KIND or menu==SHEEP_LEDGER: title_icon="sheep"
	if menu==PIG_PEN_MENU:
		title_icon="pen" if pen_built else "starter_pen"
		if not pen_built: title="Ania's temporary pen"
	var special_icons := {BUILD_MENU:"hammer",LAND_MENU:"land",TOOLS_MENU:"toolkit",FIELD_TOOLS_MENU:"toolkit",PANTRY_MENU:"pantry",CELLAR_MENU:"cellar",BAG_UPGRADE_MENU:"bag",DAILY_CARE_MENU:"book",RESOURCE_CHEST_MENU:"crate",TITLE_MENU:"home",SETTINGS_MENU:"settings",NEW_GAME_MENU:"home",HELP_MENU:"book",ORDER_BIRDS:"animals",SELL_HENS:"hen",SELL_CHICKS:"chick",SELL_ROOSTERS:"rooster",SELL_MENU:"animals",ANIMAL_GROUP_MENU:"animals",PIG_FEED_MENU:"feeder",PIG_WATER_MENU:"trough",ORDER_PRODUCE_MENU:"carrot",SHIP_SUMMARY_MENU:"book",ORDER_SEEDS_MENU:"seed",ORDER_SUPPLIES_MENU:"feed_sack",ORDER_DELIVERIES_MENU:"parcel",ORDER_SUMMARY_MENU:"book",ORDER_CANCEL_MENU:"cancel"}
	title_icon=str(special_icons.get(menu,title_icon))
	icon_at(title_icon,origin+Vector2(25,23)*m,34*m)
	var heading_width := w-(145*m if menu==TOOLS_MENU else 103*m)
	var heading_size := mini(int(24*m),maxi(15,int(heading_width/maxf(1.0,font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,100).x)*100.0)))
	draw_string(font,origin+Vector2(49,31)*m,title,HORIZONTAL_ALIGNMENT_LEFT,heading_width,heading_size,COZY_LIGHT)
	if menu==TOOLS_MENU:
		menu_button(Rect2(origin+Vector2(w-88*m,7*m),Vector2(37,34)*m),"",778)
	menu_button(Rect2(origin+Vector2(w-45*m,7*m),Vector2(37,34)*m),"X",-1)
	if menu==6:
		draw_bag_items(origin,w,h)
		return
	var details: Array[String]=[]
	var rows: Array[Dictionary]=[]
	var qty_needed := menu in [ORDER_PRODUCE_MENU,ORDER_SEEDS_MENU,ORDER_SUPPLIES_MENU,ORDER_CANCEL_MENU,SHIP_ADD_MENU,SHIP_REMOVE_MENU,SHIP_REMOVE_EGGS_MENU,SHIP_EGGS_MENU,MILL_MENU,PANTRY_MENU,CELLAR_MENU,RESOURCE_CHEST_MENU]
	match menu:
		RESOURCE_CHEST_MENU:
			details=["Store materials, fertilizer and medicine safely.","Free storage | No items expire."]
			for k in range(RESOURCE_KEYS.size()):
				var key: String=RESOURCE_KEYS[k]
				rows.append({"text":"Store %s (%d)" % [RESOURCE_LABELS[k],int(get(key))],"id":1510+k,"ok":int(get(key))>0})
				rows.append({"text":"Take %s (%d)" % [RESOURCE_LABELS[k],int(resource_chest[key])],"id":1518+k,"ok":int(resource_chest[key])>0 and bag_room(key)>0})
			rows.append({"text":"Back home","id":778,"ok":true})
		DAILY_CARE_MENU:
			if daily_care_unlocked:
				details=["Day %d | Read-only overview" % day,"Sick animals: %d" % (sick_count()+sick_count(true)+cow_sick_count()+sheep_sick_count())]
				for kind in range(6):
					var records := animal_records(kind)
					for i in range(records.size()):
						details.append("%s (%s)\n%s" % [records[i].name,["Hen","Chick","Rooster","Pig","Cattle","Sheep"][kind],care_line(kind,i)])
			else: details=["Purchase Daily Care at home first."]
		COW_LEDGER:
			details=["Level %d | Places %d/%d" % [cow_level,cow_reserved_places(),cow_capacity()],"Feed: %d/%d | Water: %s" % [cow_feed_reserve,cow_feeder_capacity(),"Fresh" if cow_watered else "Empty"],"Sick: %d | Fertilizer ready: %d" % [cow_sick_count(),cow_manure_ready],"Feed in bag: %d" % feed]
			for job in construction_jobs:
				if construction_site(int(job.kind))==10: details.append(build_status(job))
			rows=[{"text":"Add feed (%d)" % cow_refill_amount(),"id":1330,"ok":cow_refill_amount()>0},{"text":"Fill water trough","id":1331,"ok":not cow_watered},{"text":"Collect fertilizer (%d)" % cow_manure_ready,"id":1332,"ok":cow_manure_ready>0 and bag_room("manure")>0}]
			rows.append({"text":"Call next unpetted animal","id":1339,"ok":not petting_entries(COW_LEDGER,false).is_empty()})
			for i in range(cow_data.size()):
				var cow: Dictionary=cow_data[i]
				rows.append({"text":"%s | %s" % [cow.name,care_line(COW_KIND,i)],"id":1350+i,"ok":true})
			for k in [10,11]:
				var quote := build_quote(k)
				if quote.x>0: rows.append({"text":"Upgrade %s | %d G | %d days" % [BUILD_NAMES[k],quote.x,quote.y],"id":1300+k,"ok":can_begin_build(k)})
		SHEEP_LEDGER:
			details=["Level %d | Places %d/%d" % [sheep_level,sheep_reserved_places(),sheep_capacity()],"Feed: %d/%d | Water: %s" % [sheep_feed_reserve,sheep_feeder_capacity(),"Fresh" if sheep_watered else "Empty"],"Sick: %d | Fertilizer ready: %d" % [sheep_sick_count(),sheep_manure_ready],"Feed in bag: %d" % feed]
			for job in construction_jobs:
				if construction_site(int(job.kind))==12: details.append(build_status(job))
			rows=[{"text":"Add feed (%d)" % sheep_refill_amount(),"id":1430,"ok":sheep_refill_amount()>0},{"text":"Fill water trough","id":1431,"ok":not sheep_watered},{"text":"Collect fertilizer (%d)" % sheep_manure_ready,"id":1432,"ok":sheep_manure_ready>0 and bag_room("manure")>0}]
			rows.append({"text":"Call next unpetted animal","id":1439,"ok":not petting_entries(SHEEP_LEDGER,false).is_empty()})
			for i in range(sheep_data.size()):
				var sheep: Dictionary=sheep_data[i]
				rows.append({"text":"%s | %s" % [sheep.name,care_line(SHEEP_KIND,i)],"id":1450+i,"ok":true})
			for k in [12,13]:
				var quote := build_quote(k)
				if quote.x>0: rows.append({"text":"Upgrade %s | %d G | %d days" % [BUILD_NAMES[k],quote.x,quote.y],"id":1400+k,"ok":can_begin_build(k)})
		TITLE_MENU:
			details=[save_status if not save_status.is_empty() else ("Local save available" if save_available else "Welcome to Greenhill Farm")]
			if session_active: rows.append({"text":"Resume farm","id":240,"ok":true})
			elif save_available: rows.append({"text":"Continue saved game","id":230,"ok":true})
			rows.append({"text":"New game","id":231,"ok":true})
			rows.append({"text":"Settings","id":233,"ok":true})
			rows.append({"text":"Controls","id":238,"ok":true})
			if session_active: rows.append({"text":"Save now","id":239,"ok":true})
		NEW_GAME_MENU:
			details=["Start over? Your current local save will be replaced."]
			rows=[{"text":"Start new farm","id":232,"ok":true},{"text":"Cancel","id":234,"ok":true}]
		SETTINGS_MENU:
			details=["Graphics: %s" % ("Standard" if graphics_quality==1 else "Low (no shadows)"),"Sound: %d%%" % sound_level]
			rows=[{"text":"Toggle graphics quality","id":235,"ok":true},{"text":"Change sound volume","id":236,"ok":true},{"text":"Back","id":234,"ok":true}]
		HELP_MENU:
			details=["Move: WASD / arrows or touch joystick","Interact / pet: E or Space / USE","1: seeds | 2: water | 3: choose tool | 4: fertilizer | 5: pet | B/I: bag | V: camera","N: call next unpetted animal","Escape: close menu / pause","Autosave: local browser storage"]
			rows=[{"text":"Back","id":234,"ok":true}]
		0:
			details=["Gold: %d | Orders arrive tomorrow" % gold,"Pending order value: %d gold" % pending_order_value(),"Deliveries ready: %d items" % delivery_item_count()]
			rows=[{"text":"Seeds","id":140,"ok":true},{"text":"Produce","id":812,"ok":true},{"text":"Animal supplies","id":141,"ok":true},{"text":"Animals","id":46,"ok":true},{"text":"Deliveries","id":142,"ok":true},{"text":"Order summary","id":143,"ok":true}]
			if recovery_available(): rows.append({"text":"Request 3 emergency seeds","id":237,"ok":true})
		ORDER_PRODUCE_MENU:
			details=["Gold: %d" % gold,"Carrots ordered: %d | Wheat ordered: %d" % [ordered_carrots,ordered_wheat]]
			rows=[{"text":"Carrot | 7 G each","id":813,"ok":gold>=CARROT_BUY_PRICE and not merchant_pending},{"text":"Wheat | 4 G each","id":814,"ok":gold>=WHEAT_BUY_PRICE and not merchant_pending},{"text":"Back","id":87,"ok":true}]
		ORDER_SEEDS_MENU:
			details=["Gold: %d" % gold,"Carrot seeds: %d | Ordered: %d" % [seeds,ordered_seeds],"Wheat seeds: %d | Ordered: %d" % [wheat_seeds,ordered_wheat_seeds]]
			rows=[{"text":"Order carrot seeds - 2 gold","id":10,"ok":gold>=2},{"text":"Order wheat seeds - 3 gold","id":13,"ok":gold>=3},{"text":"Back","id":87,"ok":true}]
		ORDER_SUPPLIES_MENU:
			details=["Gold: %d | Feed in bag: %d" % [gold,feed],"Feed ordered: %d" % ordered_feed,"Pig medicine: %d in bag, %d ordered" % [pig_medicine,ordered_pig_medicine],"Poultry medicine: %d in bag, %d ordered" % [poultry_medicine,ordered_poultry_medicine]]
			rows=[{"text":"Order feed - 2 gold each","id":11,"ok":gold>=2},{"text":"Pig medicine - 30 G each","id":809,"ok":gold>=30},{"text":"Poultry medicine - 15 G each","id":810,"ok":gold>=15},{"text":"Cow medicine - 50 G","id":1324,"ok":gold>=50 and not merchant_pending},{"text":"Sheep medicine - 30 G","id":1424,"ok":gold>=30 and not merchant_pending},{"text":"Back","id":87,"ok":true}]
		ORDER_DELIVERIES_MENU:
			details=["Carrot seeds: %d" % delivered_seeds,"Wheat seeds: %d" % delivered_wheat_seeds,"Feed portions: %d" % delivered_feed,"Pig medicine: %d" % delivered_pig_medicine,"Poultry medicine: %d" % delivered_poultry_medicine,"Carrots: %d | Wheat: %d" % [delivered_carrots,delivered_wheat],"Cow medicine: %d" % delivered_cow_medicine,"Sheep medicine: %d" % delivered_sheep_medicine,"Animals arrive at their pens when the cart stops."]
			rows=[{"text":"Collect delivery","id":12,"ok":delivery_item_count()>0},{"text":"Back","id":87,"ok":true}]
		ORDER_SUMMARY_MENU:
			var counts := pending_order_counts()
			details=["Today's orders | %d gold" % pending_order_value()]
			for k in range(counts.size()):
				if counts[k]>0: details.append("%s: %d | %d gold" % [ORDER_NAMES[k],counts[k],counts[k]*int(ORDER_PRICES[k])])
			rows=[{"text":"Cancel pending items","id":144,"ok":pending_order_value()>0},{"text":"Back","id":87,"ok":true}]
		ORDER_CANCEL_MENU:
			var counts := pending_order_counts()
			details=["Choose items to cancel. Full refund."]
			for k in range(counts.size()):
				if counts[k]>0: rows.append({"text":"%s (%d) - %d gold each" % [ORDER_NAMES[k],counts[k],ORDER_PRICES[k]],"id":170+k,"ok":not merchant_pending})
			if rows.is_empty(): details.append("No pending orders.")
			rows.append({"text":"Back to summary","id":149,"ok":true})
		1:
			details=["Gold: %d" % gold,"Pending shipment: %d gold" % (shipment_value()+animal_sale_value()),"Earnings ready: %d gold" % cash_due,"Merchant: "+("On the way" if merchant_pending else "Orders depart tomorrow") ]
			rows=[{"text":"Add products","id":145,"ok":not merchant_pending},{"text":"Shipment summary","id":819,"ok":true},{"text":"Remove products","id":146,"ok":shipment_value()>0 and not merchant_pending},{"text":"Collect earnings","id":22,"ok":cash_due>0}]
		SHIP_SUMMARY_MENU:
			details=["Shipment total: %d G" % (shipment_value()+animal_sale_value()),"Carrots: %d | %d G" % [shipping_carrots,shipping_carrots*5],"Wheat: %d | %d G" % [shipping_wheat,shipping_wheat*WHEAT_PRICE],"Flour: %d | %d G" % [shipping_flour,shipping_flour*FLOUR_PRICE],"Truffles: %d | %d G" % [shipping_truffles,shipping_truffles*TRUFFLE_PRICE],"Milk: %d | %d G" % [shipping_milk,shipping_milk*20],"Wool: %d | %d G" % [shipping_wool,shipping_wool*30]]
			for i in range(4):
				if egg_shipping[i]>0: details.append("%s eggs: %d | %d G" % [EGG_NAMES[i],egg_shipping[i],egg_shipping[i]*EGG_PRICES[i]])
			rows=[{"text":"Remove products","id":146,"ok":shipment_value()>0 and not merchant_pending}]
			for kind in range(6):
				var records := animal_records(kind)
				for index in range(records.size()):
					var record: Dictionary=records[index]
					if bool(record.get("for_sale",false)):
						rows.append({"text":"Cancel sale: %s | %d G" % [record.name,record.sale_price],"id":CANCEL_ANIMAL_SALE_BASE+kind*64+index,"ok":not merchant_pending})
			rows.append({"text":"Back","id":148,"ok":true})
		SHIP_ADD_MENU:
			details=["Packed value: %d gold" % shipment_value(),"Choose products from your bag."]
			rows=[{"text":"Carrots (%d) - 5 gold" % carrots,"id":20,"ok":carrots>0},{"text":"Wheat (%d) - 2 gold" % wheat,"id":23,"ok":wheat>0},{"text":"Eggs (%d) - choose grade" % eggs,"id":21,"ok":eggs>0},{"text":"Truffles (%d) - 20 gold" % truffles,"id":138,"ok":truffles>0},{"text":"Flour (%d) - 3 G" % flour,"id":817,"ok":flour>0},{"text":"Milk (%d) - 20 G" % milk,"id":1335,"ok":milk>0 and not merchant_pending},{"text":"Wool (%d) - 30 G" % wool,"id":1435,"ok":wool>0 and not merchant_pending},{"text":"Back","id":148,"ok":true}]
		SHIP_REMOVE_MENU:
			details=["Return packed products to your bag."]
			rows=[{"text":"Return carrots (%d)" % shipping_carrots,"id":180,"ok":shipping_carrots>0},{"text":"Return wheat (%d)" % shipping_wheat,"id":181,"ok":shipping_wheat>0},{"text":"Return truffles (%d)" % shipping_truffles,"id":182,"ok":shipping_truffles>0},{"text":"Return eggs (%d)" % shipping_eggs,"id":147,"ok":shipping_eggs>0},{"text":"Return flour (%d)" % shipping_flour,"id":818,"ok":shipping_flour>0},{"text":"Return milk (%d)" % shipping_milk,"id":1336,"ok":shipping_milk>0 and not merchant_pending},{"text":"Return wool (%d)" % shipping_wool,"id":1436,"ok":shipping_wool>0 and not merchant_pending},{"text":"Back","id":148,"ok":true}]
		SHIP_REMOVE_EGGS_MENU:
			details=["Choose egg grade to return."]
			for k in range(4): rows.append({"text":"%s (%d)" % [EGG_NAMES[k],egg_shipping[k]],"id":183+k,"ok":egg_shipping[k]>0})
			rows.append({"text":"Back","id":146,"ok":true})
		PIG_PEN_MENU:
			details=["Level %d | Places: %d/%d" % [pig_pen_level,pig_reserved_places(),pig_capacity()],"Pigs: %d | Ordered: %d | Reserved births: %d" % [pig_data.size(),pending_pigs(),pig_reserved_places()-pig_data.size()-pending_pigs()],"Fed: %d/%d | Water: %s" % [pig_data.size()-hungry_pigs(),pig_data.size(),"Fresh" if pig_watered else "Empty"]]
			rows=[{"text":"Feed & feeder upgrades","id":132,"ok":true},{"text":"Water trough","id":162,"ok":true},{"text":"Breed pigs","id":130,"ok":true},{"text":"Sell pigs","id":101,"ok":not pig_data.is_empty()},{"text":"Collect fertilizer / truffles","id":135,"ok":true},{"text":"Animals","id":155,"ok":true}]
			if not pen_built: rows.append({"text":"Build pig enclosure - 100 G / 2 days","id":131,"ok":can_begin_build(2)})
			elif pig_pen_level<4: rows.append({"text":"Expand pen - %d gold" % PIG_PEN_PRICES[pig_pen_level-1],"id":131,"ok":can_begin_build(6)})
		PIG_WATER_MENU:
			details=["Water: %s" % ("Fresh" if pig_watered else "Empty"),"Pigs: %d" % pig_data.size()]
			rows=[{"text":"Fill water trough","id":100,"ok":not pig_watered},{"text":"Back","id":102,"ok":true}]
		ANIMAL_GROUP_MENU:
			details=["Choose an animal group."]
			rows=[{"text":"Hens (%d)" % hens,"id":156,"ok":hens>0},{"text":"Chicks (%d)" % chick_data.size(),"id":157,"ok":not chick_data.is_empty()},{"text":"Roosters (%d)" % rooster_count,"id":158,"ok":rooster_count>0},{"text":"Back","id":159,"ok":true}]
		ANIMAL_LIST_MENU:
			var records := animal_records(animal_group)
			details=["Choose an animal to view or call.","Page %d/%d" % [sale_page+1,maxi(1,ceili(float(records.size())/4.0))]]
			for k in range(sale_page*4,mini(records.size(),sale_page*4+4)):
				rows.append({"text":"%s | Trust %d%s" % [records[k].name,records[k].trust,(" | For sale" if bool(records[k].get("for_sale",false)) else "")+(" | "+health_status(records[k]) if animal_is_sick(records[k]) else "")],"id":190+k%4,"ok":true})
			if sale_page>0: rows.append({"text":"Previous","id":86,"ok":true})
			if (sale_page+1)*4<records.size(): rows.append({"text":"Next","id":85,"ok":true})
			rows.append({"text":"Back","id":159 if animal_group==3 else 164,"ok":true})
		PIG_FEED_MENU:
			details=["Feeder level %d | Stored %d/%d" % [pig_feeder_level,pig_feed_reserve,pig_feeder_capacity()],"Bag: %d feed | %d carrots" % [feed,carrots],"1 carrot = 2 feed portions","Piglet: 1 portion | Adult: 2 | Pregnant sow: 4."]
			rows=[{"text":"Add %d feed" % pig_refill_amount(),"id":99,"ok":pig_refill_amount()>0},{"text":"Add %d carrots" % pig_carrot_amount(),"id":134,"ok":pig_carrot_amount()>0}]
			if pen_built and pig_feeder_level<3: rows.append({"text":"Upgrade feeder - %d gold" % PIG_FEED_PRICES[pig_feeder_level-1],"id":133,"ok":can_begin_build(8)})
			rows.append({"text":"Back","id":102,"ok":true})
		PIG_PRODUCTS_MENU:
			details=["Fertilizer: %d ready | %d in bag" % [manure_ready,manure],"Truffles: %d ready | %d in bag" % [truffles_ready,truffles],"Cared adults produce fertilizer.","Trusted adults may find truffles."]
			rows=[{"text":"Collect fertilizer","id":136,"ok":manure_ready>0},{"text":"Collect truffles","id":137,"ok":truffles_ready>0},{"text":"Back","id":102,"ok":true}]
		SELL_PIGS_MENU,PIG_BREED_MENU:
			var breeding := menu==PIG_BREED_MENU
			details=["Adult boar: %s | Free places: %d" % ["Yes" if has_boar() else "No",pig_capacity()-pig_reserved_places()] if breeding else "Choose an individual pig to sell.","Page %d/%d" % [sale_page+1,maxi(1,ceili(float(pig_data.size())/4.0))]]
			for i in range(sale_page*4,mini(pig_data.size(),sale_page*4+4)):
				var pig: Dictionary=pig_data[i]
				var locked := bool(pig.protected) or int(pig.pregnancy)>0
				if breeding:
					var state := "Pregnant: %d days" % int(pig.pregnancy) if int(pig.pregnancy)>0 else ("Recovery: %d days" % int(pig.recovery) if int(pig.recovery)>0 else ("Boar" if bool(pig.male) else "Sow"))
					rows.append({"text":"%s | %s" % [pig.name,state],"id":120+i%4,"ok":sow_ready(i)})
				else:
					rows.append({"text":"Cancel sale: %s" % pig.name if bool(pig.get("for_sale",false)) else ("%s - Not for sale" % pig.name if locked else "%s - %d gold" % [pig.name,pig_sale_price(i)]),"id":110+i%4,"ok":not locked})
			if sale_page>0: rows.append({"text":"Previous","id":86,"ok":true})
			if (sale_page+1)*4<pig_data.size(): rows.append({"text":"Next","id":85,"ok":true})
			rows.append({"text":"Back","id":102,"ok":true})
		BUILD_MENU:
			details=["Gold: %d | Crews: %d/%d" % [gold,construction_jobs.size(),MAX_BUILDS],"Work begins tomorrow. Existing buildings remain usable."]
			for job in construction_jobs: details.append("%s | %s" % [BUILD_NAMES[int(job.kind)],build_status(job)])
			for k in range(1,14):
				var quote := build_quote(k)
				if quote.x>0: rows.append({"text":"%s | %d G | %d days" % [BUILD_NAMES[k],quote.x,quote.y],"id":789 if k==9 else (1400+k if k>=12 else (1300+k if k>=10 else 760+k)),"ok":can_begin_build(k)})
			rows.append({"text":"Back home","id":778,"ok":true})
		LAND_MENU:
			details=["All %d beds belong to your farm." % plots.size(),"Clear weeds, branches and stones with the right tools.","Stronger obstacles require higher tool tiers."]
			rows.append({"text":"Back home","id":778,"ok":true})
		FIELD_TOOLS_MENU:
			rows=[{"text":"Sickle","id":779,"ok":true},{"text":"Harvest","id":788,"ok":true}]
			if progression:
				rows.append({"text":"Hoe","id":774,"ok":true})
				rows.append({"text":"Axe","id":775,"ok":true})
				rows.append({"text":"Pickaxe","id":776,"ok":true})
		TOOLS_MENU:
			details=["Gold: %d" % gold,"Upgrade each tool separately. Effects are immediate.","Hoe, watering can and sickle affect more nearby beds. Axe and pickaxe clear stronger debris."]
			for k in range(TOOL_KEYS.size()):
				var tier := int(get(TOOL_KEYS[k]))
				var title_text := "%s | Lv %d/3" % [TOOL_NAMES[k],tier]
				if tier<3:
					var price: int=TOOL_PRICES[k][tier-1]
					rows.append({"text":title_text+" | Upgrade %d G" % price,"id":TOOL_UPGRADE_BASE+k,"ok":gold>=price})
				else: rows.append({"text":title_text+" | MAX","id":TOOL_UPGRADE_BASE+k,"ok":false})
			rows.append({"text":"Milk Pail | Owned" if milk_pail else "Buy Milk Pail | 150 G","id":1333,"ok":not milk_pail and gold>=150})
			rows.append({"text":"Shears | Owned" if shears else "Buy Shears | 100 G","id":1433,"ok":not shears and gold>=100})
			rows.append({"text":"Back home","id":778,"ok":true})
		CELLAR_MENU:
			details=["Stored %d / %d items" % [cellar_total(),CELLAR_CAP],"Stored produce is protected from sales and animal feeding.","Choose quantity to store or take."]
			for k in range(2):
				var key: String=["carrots","wheat"][k]
				rows.append({"text":"Store %s (%d)" % [key,int(get(key))],"id":790+k,"ok":int(get(key))>0 and cellar_total()<CELLAR_CAP})
				rows.append({"text":"Take %s (%d)" % [key,int(get("cellar_"+key))],"id":792+k,"ok":int(get("cellar_"+key))>0 and bag_room(key)>0})
			rows.append({"text":"Back home","id":778,"ok":true})
		BAG_UPGRADE_MENU:
			details=["Backpack: %d / %d slots" % [bag_used(),bag_capacity()],"%d items per stack. Tools do not use slots." % STACK_SIZE]
			if bag_level<4: rows.append({"text":"Upgrade to %d slots | %d G" % [BAG_CAPS[bag_level],BAG_PRICES[bag_level-1]],"id":796,"ok":gold>=BAG_PRICES[bag_level-1]})
			rows.append({"text":"Back to backpack","id":798,"ok":true})
		PANTRY_MENU:
			details=["Stored %d / %d items" % [pantry_total(),PANTRY_CAPS[house_level-1]],"Choose quantity, then deposit or withdraw."]
			for k in range(4):
				var key: String=["carrots","wheat","feed","seeds"][k]
				rows.append({"text":"Store %s (%d)" % [key,int(get(key))],"id":780+k,"ok":int(get(key))>0 and pantry_total()<PANTRY_CAPS[house_level-1]})
				rows.append({"text":"Take %s (%d)" % [key,int(get("pantry_"+key))],"id":784+k,"ok":int(get("pantry_"+key))>0 and bag_room(key)>0})
			rows.append({"text":"Back home","id":778,"ok":true})
		MILL_MENU:
			details=["Wheat in bag: %d" % wheat,"1 wheat = 2 feed or 1 flour","Ready: %d feed | %d flour" % [mill_ready,mill_flour_ready]]
			if mill_pending>0: details.append("Grinding %s: %d wheat | %d s" % ["feed" if mill_kind==0 else "flour",mill_pending,ceili(mill_seconds)])
			for job in mill_queue: details.append("Queued: %s | %d wheat" % ["feed" if int(job.kind)==0 else "flour",int(job.count)])
			rows=[{"text":"Grind %d wheat into %d feed" % [mini(wheat,quantity),mini(wheat,quantity)*FEED_PER_WHEAT],"id":95,"ok":wheat>0 and mill_built and mill_queue.size()<MILL_QUEUE_LIMIT},{"text":"Grind %d wheat into %d flour" % [mini(wheat,quantity),mini(wheat,quantity)],"id":815,"ok":wheat>0 and mill_built and mill_queue.size()<MILL_QUEUE_LIMIT}]
			if mill_ready>0: rows.append({"text":"Collect feed (%d waiting)" % mill_ready,"id":797,"ok":bag_room("feed")>0})
			if mill_flour_ready>0: rows.append({"text":"Collect flour (%d waiting)" % mill_flour_ready,"id":816,"ok":bag_room("flour")>0})
		SOW_MENU:
			details=["Choose what to plant on empty beds.","Carrots: 6 watered days, yield 3 (5 fertilized)","Wheat: 8 days, yield 8, no water or fertilizer"]
			rows=[{"text":"Carrot seeds (%d)" % seeds,"id":96,"ok":true},{"text":"Wheat seeds (%d)" % wheat_seeds,"id":97,"ok":true}]
		SHIP_EGGS_MENU:
			details=["Packed eggs value: %d gold" % egg_value(egg_shipping)]
			for i in range(4):
				rows.append({"text":"%s: %d | %d gold each" % [EGG_NAMES[i],egg_stock[i],EGG_PRICES[i]],"id":90+i,"ok":egg_stock[i]>0})
			rows.append({"text":"Back to shipping","id":94,"ok":true})
		2:
			details=["Day %d | Home %d: %s" % [day,house_level,HOUSE_NAMES[house_level-1]],"Sleep to grow crops and advance construction. Crews: %d/2" % construction_jobs.size(),"Crops and eggs update at dawn; trade settles when the merchant arrives."]
			rows=[{"text":"Sleep until tomorrow","id":30,"ok":not merchant_pending},{"text":"Build & expand","id":769,"ok":true}]
			if not daily_care_unlocked: rows.append({"text":"Unlock Daily Care | %d G" % DAILY_CARE_PRICE,"id":808,"ok":gold>=DAILY_CARE_PRICE})
			if progression:
				rows.append({"text":"Farmland","id":770,"ok":true})
			rows.append({"text":"Tools & upgrades","id":772,"ok":true})
			rows.append({"text":"Resource Chest","id":1500,"ok":true})
			if house_level>=2: rows.append({"text":"Pantry","id":777,"ok":true})
			if cellar_built: rows.append({"text":"Root Cellar","id":794,"ok":true})
		3:
			details=["Level %d | Places: %d/%d" % [coop_level,reserved_places(),coop_capacity()],"Fed: %d/%d | Water: %d/%d" % [total_fed(),flock_size(),total_drunk(),flock_size()],"Eggs: %d | For sale: %d animals" % [nest_eggs,animal_sale_count()]]
			rows=[{"text":"Feed & feeder upgrades","id":150,"ok":true},{"text":"Water trough","id":151,"ok":true},{"text":"Eggs & incubation","id":152,"ok":true},{"text":"Animals","id":154,"ok":true},{"text":"Sell birds","id":42,"ok":flock_size()>0}]
			if coop_level<4: rows.append({"text":"Expand coop - %d gold" % COOP_PRICES[coop_level-1],"id":52,"ok":can_begin_build(5)})
		COOP_PRODUCTS_MENU:
			details=["Eggs: %d/%d | Fertile: %d" % [nest_eggs,nest_storage_capacity(),fertile_eggs],"Incubation slots: %d/%d" % [incubating.size(),incubation_capacity()]]
			if nest_eggs>=nest_storage_capacity(): details.append("Nest storage full. Collect eggs to resume laying.")
			rows=[{"text":"Incubate fertile egg (3 days)","id":41,"ok":incubatable_egg_index()>=0},{"text":"Collect eggs (as many as fit)","id":40,"ok":nest_eggs>0},{"text":"Back","id":153,"ok":true}]
		4:
			details=["Level %d | Bag: %d portions" % [feeder_level,feed],"Fed today: %d/%d" % [total_fed(),flock_size()],"Stored: %d/%d portions" % [stored_feed,feeder_capacity()],"Daily refill only" if feeder_level==1 else "Auto feeds each morning"]
			rows=[{"text":"Add %d portions" % refill_amount(),"id":50,"ok":refill_amount()>0}]
			if feeder_level<3: rows.append({"text":"Upgrade feeder - %d gold" % FEEDER_PRICES[feeder_level-1],"id":51,"ok":can_begin_build(7)})
			rows.append({"text":"Back","id":153,"ok":true})
		5:
			details=["Water: "+("Fresh" if watered else "Empty"),"Drank today: %d/%d" % [total_drunk(),flock_size()],"Refill once every morning."]
			rows=[{"text":"Fill water trough","id":60,"ok":not watered},{"text":"Back","id":153,"ok":true}]
		6:
			details=["Gold: %d" % gold,"Seeds: %d    Carrots: %d" % [seeds,carrots],"Feed: %d    Eggs: %d" % [feed,eggs],"Visit the mailbox to order supplies.","Visit the shipping crate to sell.","Sleep at the house to advance the day."]
		ORDER_BIRDS:
			details=["Gold: %d" % gold]
			match order_animal_group:
				0:
					details.append("Poultry places: %d/%d | Pending: %d" % [reserved_places(),coop_capacity(),pending_birds()])
					if not coop_built: details.append("Build a chicken coop to unlock poultry.")
					elif reserved_places()>=coop_capacity(): details.append("Coop is full.")
					rows=[{"text":"Order hen - 24 G","id":44,"ok":gold>=24 and reserved_places()<coop_capacity()},{"text":"Order female chick - 9 G","id":45,"ok":gold>=9 and reserved_places()<coop_capacity()},{"text":"Order male chick - 9 G","id":807,"ok":gold>=9 and reserved_places()<coop_capacity()},{"text":"Order rooster - 20 G","id":43,"ok":gold>=20 and reserved_places()<coop_capacity()}]
				1:
					details.append("Pig places: %d/%d | Pending: %d" % [pig_reserved_places(),pig_capacity(),pending_pigs()])
					if not pen_built: details.append("Build a pig enclosure to unlock pigs.")
					elif pig_reserved_places()>=pig_capacity(): details.append("Enclosure is full.")
					rows=[{"text":"Female piglet - 30 G","id":98,"ok":gold>=30 and pig_reserved_places()<pig_capacity()},{"text":"Male piglet - 30 G","id":804,"ok":gold>=30 and pig_reserved_places()<pig_capacity()},{"text":"Adult sow - 120 G","id":805,"ok":gold>=120 and pig_reserved_places()<pig_capacity()},{"text":"Adult boar - 120 G","id":806,"ok":gold>=120 and pig_reserved_places()<pig_capacity()}]
				2:
					details.append("Cattle places: %d/%d | Pending: %d" % [cow_reserved_places(),cow_capacity(),cow_pending()])
					if cow_level==0: details.append("Build a cowshed to unlock cattle.")
					elif cow_reserved_places()>=cow_capacity(): details.append("Cowshed is full.")
					for k in range(4): rows.append({"text":"%s | %d G" % [ORDER_NAMES[15+k],ORDER_PRICES[15+k]],"id":1320+k,"ok":can_order_cow(k)})
				3:
					details.append("Sheep places: %d/%d | Pending: %d" % [sheep_reserved_places(),sheep_capacity(),sheep_pending()])
					if sheep_level==0: details.append("Build a sheep barn to unlock sheep.")
					elif sheep_reserved_places()>=sheep_capacity(): details.append("Sheep barn is full.")
					for k in range(4): rows.append({"text":"%s | %d G" % [ORDER_NAMES[20+k],ORDER_PRICES[20+k]],"id":1420+k,"ok":can_order_sheep(k)})
				_:
					rows=[{"text":"Poultry" if coop_built else "Poultry (locked)","id":1530,"ok":true},{"text":"Pigs" if pen_built else "Pigs (locked)","id":1531,"ok":true},{"text":"Cattle" if cow_level>0 else "Cattle (locked)","id":1532,"ok":true},{"text":"Sheep" if sheep_level>0 else "Sheep (locked)","id":1533,"ok":true}]
			if order_animal_group>=0: rows.append({"text":"Back to animal types","id":1534,"ok":true})
			else: rows.append({"text":"Back to orders","id":87,"ok":true})
		SELL_MENU:
			details=["Select a bird type to sell."]
			rows=[{"text":"Hens (%d)" % hens,"id":47,"ok":hens>0},{"text":"Chicks (%d)" % chick_ages.size(),"id":48,"ok":not chick_ages.is_empty()},{"text":"Roosters (%d)" % rooster_count,"id":49,"ok":rooster_count>0},{"text":"Back to coop","id":84,"ok":true}]
		SELL_HENS,SELL_CHICKS,SELL_ROOSTERS:
			var count := sale_count()
			var price := 16 if menu==SELL_HENS else (6 if menu==SELL_CHICKS else 12)
			var kind := "Hen" if menu==SELL_HENS else ("Chick" if menu==SELL_CHICKS else "Rooster")
			details=["Choose an individual bird.", "Price: %d gold | Page %d/%d" % [price,sale_page+1,maxi(1,ceili(float(count)/4.0))]]
			for i in range(sale_page*4,mini(count,sale_page*4+4)):
				var extra := ""
				if menu==SELL_HENS:
					extra=" | Trust %d" % int(hen_data[i].trust)
				elif menu==SELL_CHICKS:
					extra=" | %s, growth %d days" % ["M" if chick_male[i] else "F",chick_ages[i]]
				var record := bird_record(0 if menu==SELL_HENS else (1 if menu==SELL_CHICKS else 2),i)
				rows.append({"text":"Cancel sale: %s" % record.name if bool(record.get("for_sale",false)) else "Sell %s%s" % [record.name,extra],"id":80+i%4,"ok":menu!=SELL_HENS or hen_brooding_slot(i)<0})
			if sale_page>0:
				rows.append({"text":"Previous page","id":86,"ok":true})
			if (sale_page+1)*4<count:
				rows.append({"text":"Next page","id":85,"ok":true})
			rows.append({"text":"Back","id":84,"ok":true})
		_:
			var kind := bird_kind()
			var i := bird_index()
			var record := bird_record(kind,i)
			if not record.is_empty() and kind==SHEEP_KIND:
				var adult := LivestockRules.adult("sheep",record)
				details=["%s | %s" % [sheep_type(record),"Male" if bool(record.male) else "Female"],"Trust: %d/10" % int(record.trust),care_line(kind,i),"Growth: %d/6 cared days" % int(record.growth),"Sale price: %d G" % LivestockRules.sale_price("sheep",record)]
				rows=[{"text":"Pet","id":70,"ok":not bool(record.petted)},{"text":"Rename","id":73,"ok":true},{"text":"Cancel sale" if bool(record.get("for_sale",false)) else "Sell","id":1438,"ok":not merchant_pending and int(record.pregnancy)==0}]
				if adult:
					details.append("Wool: %d/3 | %s" % [int(record.wool_days),"Shears owned" if shears else "Buy Shears in Tools"])
					var amount := LivestockRules.yield_for_trust(int(record.trust))
					rows.append({"text":"Shear (%d wool)" % amount,"id":1434,"ok":shears and not animal_is_sick(record) and int(record.wool_days)==3 and bag_room("wool")>=amount})
					if not bool(record.male):
						details.append("Pregnancy: %d days | Recovery: %d days" % [int(record.pregnancy),int(record.recovery)])
						rows.append({"text":"Breed","id":1437,"ok":sheep_breed_ready(i)})
			elif not record.is_empty() and kind==COW_KIND:
				var adult := LivestockRules.adult("cow",record)
				details=["%s | %s" % [("Bull" if bool(record.male) else "Cow") if adult else "Calf","Male" if bool(record.male) else "Female"],"Trust: %d/10" % int(record.trust),care_line(kind,i),"Growth: %d/8 cared days" % int(record.growth),"Sale price: %d G" % LivestockRules.sale_price("cow",record)]
				rows=[{"text":"Pet","id":70,"ok":not bool(record.petted)},{"text":"Rename","id":73,"ok":true},{"text":"Cancel sale" if bool(record.get("for_sale",false)) else "Sell","id":1338,"ok":not merchant_pending and int(record.pregnancy)==0}]
				if adult and not bool(record.male):
					details.append("Pregnancy: %d days | Recovery: %d days" % [int(record.pregnancy),int(record.recovery)])
					details.append("Milk ready: %d | %s" % [int(record.milk_ready),"Pail owned" if milk_pail else "Buy Milk Pail in Tools"])
					rows.append({"text":"Collect Milk (%d)" % int(record.milk_ready),"id":1334,"ok":milk_pail and not animal_is_sick(record) and int(record.milk_ready)>0 and bag_room("milk")>0})
					rows.append({"text":"Breed","id":1337,"ok":cow_breed_ready(i)})
			elif not record.is_empty() and kind==3:
				details=["%s | %s" % [("Boar" if bool(record.male) else "Sow") if int(record.growth)>=PIG_GROWTH else "Piglet","Male" if bool(record.male) else "Female"],"Age: %d days" % int(record.age),"Trust: %d/10" % int(record.trust),"Fed: %s | Water: %s" % ["Yes" if bool(record.fed) else "No","Yes" if pig_watered else "No"],"Petted today: %s" % ("Yes" if bool(record.petted) else "No"),"Growth: %d/%d cared days" % [mini(PIG_GROWTH,int(record.growth)),PIG_GROWTH]]
				if int(record.growth)>=PIG_GROWTH:
					details[5]="Sale: %d gold" % pig_sale_price(i) if not bool(record.protected) else "Part of the family"
					if not bool(record.male):
						details.append("Pregnancy: %d days left | Born: %d" % [int(record.pregnancy),int(record.lifetime_piglets)] if int(record.pregnancy)>0 else "Recovery: %d | Born: %d" % [int(record.recovery),int(record.lifetime_piglets)])
				rows=[{"text":"Pet","id":70,"ok":not bool(record.petted)}]
				if not bool(record.get("protected",false)):
					rows.append({"text":"Rename","id":73,"ok":true})
			elif not record.is_empty():
				var sex := "Female" if kind==0 or (kind==1 and not chick_male[i]) else "Male"
				var fed_today: bool=[i<fed,i<fed_chicks,i<fed_roosters][kind]
				var drank_today: bool=[i<drunk_hens,i<drunk_chicks,i<drunk_roosters][kind]
				details=["%s | %s" % [["Hen","Chick","Rooster"][kind],sex],"Age: %d days" % int(record.age),"Trust: %d/10" % int(record.trust),"Fed: %s | Water: %s" % ["Yes" if fed_today else "No","Yes" if drank_today else "No"],"Petted today: %s" % ("Yes" if bool(record.petted) else "No")]
				if kind==0:
					details.append("Egg quality: %s" % ("High 67% / Excellent 33%" if int(record.trust)==10 else EGG_NAMES[egg_quality(int(record.trust),1.0)]))
					details.append("Lifetime eggs: %d" % int(record.lifetime_eggs))
					var slot := hen_brooding_slot(i)
					if slot>=0: details.append("Brooding: %d fed days left" % incubating[slot])
				elif kind==1:
					details.append("Care days to adulthood: %d" % (6-chick_ages[i]))
				else:
					details.append("Cared days: %d" % int(record.cared_days))
				rows=[{"text":"Pet","id":70,"ok":not bool(record.petted)},{"text":"Rename","id":73,"ok":true}]

	if bird_kind()>=0:
		var record := bird_record(bird_kind(),bird_index())
		if not record.is_empty():
			if bool(record.get("for_sale",false)): details[0]+=" | For sale"
			details.append("Health: "+health_status(record))
			if animal_is_sick(record):
				var medicine := medicine_key(bird_kind())
				if int(record.get("treatment_days",0))==0: rows.append({"text":"Give medicine (%d available)" % int(get(medicine)),"id":811,"ok":int(get(medicine))>0})
			rows.append({"text":"Call to me","id":161,"ok":true})
			if bird_kind() in [COW_KIND,SHEEP_KIND]: rows.append({"text":"Back to barn","id":1580,"ok":true})
	# Persistent husbandry tabs reduce long lists while retaining existing actions.
	if menu in [0,1,ORDER_PRODUCE_MENU,ORDER_SEEDS_MENU,ORDER_SUPPLIES_MENU,ORDER_BIRDS,ORDER_DELIVERIES_MENU,ORDER_SUMMARY_MENU,ORDER_CANCEL_MENU,SHIP_SUMMARY_MENU,SHIP_ADD_MENU,SHIP_REMOVE_MENU,SHIP_EGGS_MENU,SHIP_REMOVE_EGGS_MENU] and merchant_pending:
		details.push_front("Merchant on the way. New trade unlocks on arrival.")
		for row in rows:
			var action: int=row.id
			if action in [10,11,13,20,23,43,44,45,98,138,804,805,806,807,809,810,813,814,817,818,144,146,145] or action in [90,91,92,93] or (menu==ORDER_CANCEL_MENU and action>=170 and action<170+ORDER_NAMES.size()) or (menu in [SHIP_REMOVE_MENU,SHIP_REMOVE_EGGS_MENU] and action>=180 and action<=186): row.ok=false
	if menu in [3,PIG_PEN_MENU,4,PIG_FEED_MENU]:
		var site := 2 if menu in [PIG_PEN_MENU,PIG_FEED_MENU] else 1
		for job in construction_jobs:
			if construction_site(int(job.kind))==site: details.append("%s | %s" % [BUILD_NAMES[int(job.kind)],build_status(job)])
	if menu in [3,PIG_PEN_MENU,COW_LEDGER,SHEEP_LEDGER] and husbandry_tab==PET_LIST_TAB:
		var remaining := petting_entries(menu,false)
		var completed := petting_entries(menu,true)
		var total := remaining.size()+completed.size()
		details=[]
		rows=[]
		rows.append({"text":"Call next","id":PET_CALL_NEXT,"ok":not remaining.is_empty()})
		rows.append({"text":"Not petted (%d)" % remaining.size(),"id":-10,"ok":false,"section":true})
		for entry in remaining:
			var record := bird_record(entry.x,entry.y)
			rows.append({"text":"%s | %s" % [record.name,care_line(entry.x,entry.y)],"id":1540+(entry.x-4)*20+entry.y if entry.x>=4 else PET_CALL_BASE+entry.x*64+entry.y,"ok":true})
		rows.append({"text":"Already petted (%d)" % completed.size(),"id":-11,"ok":false,"section":true})
		for entry in completed:
			var record := bird_record(entry.x,entry.y)
			rows.append({"text":"%s | %s" % [record.name,care_line(entry.x,entry.y)],"id":-12,"ok":false,"done":true})
		if total==0: rows.append({"text":"No animals yet","id":-13,"ok":false})
	elif menu in [3,PIG_PEN_MENU]:
		details.append("Sick animals: %d" % sick_count(menu==PIG_PEN_MENU))
		var filtered: Array[Dictionary]=[]
		var care_ids := [150,151,52,132,162,131]
		var animal_ids := [154,42,155,101,130]
		var product_ids := [152,135]
		for row in rows:
			if int(row.id) in [care_ids,animal_ids,product_ids][husbandry_tab]: filtered.append(row)
		rows=filtered
	elif menu in [COW_LEDGER,SHEEP_LEDGER]:
		var is_cow := menu==COW_LEDGER
		var records := animal_records(COW_KIND if is_cow else SHEEP_KIND)
		var base := 1350 if is_cow else 1450
		var care_actions := [1330,1331,1310,1311] if is_cow else [1430,1431,1412,1413]
		var manure_action := 1332 if is_cow else 1432
		var filtered: Array[Dictionary]=[]
		if husbandry_tab==0:
			for row in rows:
				if int(row.id) in care_actions: filtered.append(row)
		elif husbandry_tab==1:
			details=["Animals: %d | Sick: %d" % [records.size(),cow_sick_count() if is_cow else sheep_sick_count()]]
			for row in rows:
				if int(row.id)>=base and int(row.id)<base+records.size(): filtered.append(row)
		elif husbandry_tab==2:
			details=["Collect fertilizer here. Select an animal to collect %s." % ("milk" if is_cow else "wool")]
			for row in rows:
				if int(row.id)==manure_action: filtered.append(row)
			for i in range(records.size()):
				var record: Dictionary=records[i]
				var amount := int(record.milk_ready) if is_cow else (LivestockRules.yield_for_trust(int(record.trust)) if int(record.wool_days)==3 else 0)
				if amount>0:
					filtered.append({"text":"%s | %d %s" % [record.name,amount,"milk" if is_cow else "wool"],"id":base+i,"ok":not animal_is_sick(record)})
			if filtered.size()<=1: details.append("No milk or wool ready.")
		rows=filtered
	if menu in [3,PIG_PEN_MENU,COW_LEDGER,SHEEP_LEDGER]:
		var tab_w := (w-24*m)/4.0
		for k in range(4):
			var rect := Rect2(origin+Vector2(12*m+float(k)*tab_w,49*m),Vector2(tab_w-3*m,35*m))
			draw_modern_tab(rect,["Care","Animals","Products","Petting"][k],241+k,k==husbandry_tab)
	# Build pages of readable blocks. Never compress buttons to fit a crowded menu.
	var blocks: Array[Dictionary]=[]
	var detail_size := maxi(15,int(18*m))
	var line_h := 23*m
	for k in range(details.size()):
		var lines := menu_wrap(details[k],w-52*m,detail_size)
		var hearts := bird_kind()==3 and k==2
		blocks.append({"kind":"detail","lines":lines,"index":k,"hearts":hearts,"height":maxf(line_h,float(lines.size())*line_h)+(20*m if hearts else 0.0)})
	if qty_needed:
		pass
	for row in rows:
		var button_width := w-24*m
		var inset := 44*m if not menu_action_icon(int(row.id)).is_empty() else 14*m
		var lines := menu_wrap(str(row.text),button_width-inset-8*m,maxi(15,int(19*m)))
		var section: bool=row.get("section",false)
		blocks.append({"kind":"section" if section else "button","row":row,"lines":lines,"height":29*m if section else maxf(44*m,float(lines.size())*24*m+12*m)})
	var pages: Array[Array]=[[]]
	var top := 88*m if menu in [3,PIG_PEN_MENU,COW_LEDGER,SHEEP_LEDGER] else 50*m
	if menu in [3,PIG_PEN_MENU,COW_LEDGER,SHEEP_LEDGER] and husbandry_tab==PET_LIST_TAB:
		var total := petting_entries(menu,true).size()+petting_entries(menu,false).size()
		var done := petting_entries(menu,true).size()
		var summary := Rect2(origin+Vector2(12*m,90*m),Vector2(w-24*m,42*m))
		rounded_panel(summary,Color("#f9e9c5"),COZY_EDGE,int(8*m))
		draw_string(font,summary.position+Vector2(10*m,17*m),"Petted today   %d/%d" % [done,total],HORIZONTAL_ALIGNMENT_LEFT,summary.size.x-20*m,int(15*m),COZY_INK)
		var bar := Rect2(summary.position+Vector2(10*m,25*m),Vector2(summary.size.x-20*m,8*m))
		rounded_panel(bar,Color("#d1ba8a"),Color.TRANSPARENT,int(4*m),0)
		if done>0 and total>0:
			bar.size.x*=float(done)/float(total)
			rounded_panel(bar,Color("#7fa75c"),Color.TRANSPARENT,int(4*m),0)
		top=138*m
	var capacity := maxf(45*m,h-top-67*m-(46*m if qty_needed else 0.0))
	var used := 0.0
	for block in blocks:
		var block_h: float=block.height
		if used+block_h>capacity and not pages[-1].is_empty():
			pages.append([])
			used=0.0
		pages[-1].append(block)
		used+=block_h
	menu_content_pages=pages.size()
	menu_content_page=clampi(menu_content_page,0,menu_content_pages-1)
	var y := origin.y+top
	if qty_needed:
		menu_button(Rect2(Vector2(origin.x+12*m,y+2*m),Vector2(48,39)*m),"-",-2)
		draw_string(font,Vector2(origin.x+70*m,y+29*m),"Qty: All" if quantity_all else "Qty: %d" % quantity,HORIZONTAL_ALIGNMENT_LEFT,w-200*m if menu in [SHIP_ADD_MENU,SHIP_EGGS_MENU,RESOURCE_CHEST_MENU] else w-135*m,int(20*m),COZY_INK)
		if menu in [SHIP_ADD_MENU,SHIP_EGGS_MENU,RESOURCE_CHEST_MENU]:
			menu_button(Rect2(Vector2(origin.x+w-125*m,y+2*m),Vector2(58,39)*m),"All",-6)
		menu_button(Rect2(Vector2(origin.x+w-60*m,y+2*m),Vector2(48,39)*m),"+",-3)
		y+=46*m
	for block in pages[menu_content_page]:
		var bh: float=block.height
		match str(block.kind):
			"detail":
				rounded_panel(Rect2(Vector2(origin.x+12*m,y),Vector2(w-24*m,bh-2*m)),Color("#efdbb3"),Color.TRANSPARENT,int(6*m),0)
				icon_at(menu_detail_icon(int(block.index)),Vector2(origin.x+22*m,y+11*m),21*m)
				var lines: Array=block.lines
				for k in range(lines.size()):
					draw_string(font,Vector2(origin.x+37*m,y+18*m+float(k)*line_h),str(lines[k]),HORIZONTAL_ALIGNMENT_LEFT,w-49*m,detail_size,COZY_INK)
				if bool(block.hearts):
					var trust: int=bird_record(3,bird_index()).get("trust",0)
					for k in range(10):
						icon_at("heart",Vector2(origin.x+45*m+float(k)*18*m,y+float(lines.size())*line_h+9*m),16*m,k>=trust)
			"qty":
				menu_button(Rect2(Vector2(origin.x+12*m,y+2*m),Vector2(48,39)*m),"-",-2)
				draw_string(font,Vector2(origin.x+70*m,y+29*m),"Qty: %d" % quantity,HORIZONTAL_ALIGNMENT_LEFT,-1,int(20*m),COZY_INK)
				menu_button(Rect2(Vector2(origin.x+w-60*m,y+2*m),Vector2(48,39)*m),"+",-3)
			"section":
				var row: Dictionary=block.row
				draw_string(font,Vector2(origin.x+15*m,y+20*m),str(row.text),HORIZONTAL_ALIGNMENT_LEFT,w-30*m,int(16*m),Color("#4e7339") if int(row.id)==-11 else Color("#986638"))
			"button":
				var row: Dictionary=block.row
				var lines: Array=block.lines
				var rect := Rect2(Vector2(origin.x+12*m,y),Vector2(w-24*m,bh-4*m))
				if lines.size()<=1:
					menu_button(rect,str(row.text),int(row.id),bool(row.ok))
				else:
					menu_button(rect,"",int(row.id),bool(row.ok))
					var inset := 44*m if not menu_action_icon(int(row.id)).is_empty() else 9*m
					var color := modern_button_color(bool(row.ok),int(row.id))
					for k in range(lines.size()):
						draw_string(font,rect.position+Vector2(inset,22*m+float(k)*24*m),str(lines[k]),HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-inset-5*m,maxi(15,int(19*m)),color)
		y+=bh
	var footer_y := h-(48 if menu_content_pages>1 else 12)*m
	var notice_lines := menu_wrap(notice,w-32*m,int(13*m))
	if not notice_lines.is_empty():
		rounded_panel(Rect2(origin+Vector2(10*m,footer_y-17*m),Vector2(w-20*m,22*m)),Color("#e3c79b"),Color.TRANSPARENT,int(6*m),0)
		draw_string(font,origin+Vector2(16*m,footer_y),notice_lines[0]+("..." if notice_lines.size()>1 else ""),HORIZONTAL_ALIGNMENT_LEFT,w-32*m,int(13*m),COZY_INK)
	draw_menu_pagination(origin,w,h)

func label_at(text: String,at: Vector2,size: float=14.0,color: Color=Color("#fff2cf")) -> void:
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,int(size*ui),color)

func draw_station_tag(label: String,at: Vector2,icon_key: String="") -> void:
	var size := int(10*ui)
	var extra := 17*ui if not icon_key.is_empty() else 0.0
	var width := 28*ui if label.is_empty() else font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+14*ui+extra
	var rect := Rect2(Vector2(clampf(at.x-width*.5,4*ui,screen.x-width-4*ui),at.y-39*ui),Vector2(width,21*ui))
	rounded_panel(rect,Color(.98,.89,.73,.96),COZY_EDGE,int(6*ui),1)
	if not icon_key.is_empty():
		icon_at(icon_key,rect.get_center() if label.is_empty() else rect.position+Vector2(12,10)*ui,19*ui if label.is_empty() else 16*ui)
	draw_string(font,rect.position+Vector2(7*ui+extra,14*ui),label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,COZY_INK)

func draw_plot_target(index: int) -> void:
	if index<0 or index>=plots.size() or not is_instance_valid(scene_3d): return
	var uv: Vector2=plots[index].uv
	var corners := PackedVector2Array()
	for shift in [Vector2(.04,.04),Vector2(.96,.04),Vector2(.96,.96),Vector2(.04,.96),Vector2(.04,.04)]:
		corners.append(scene_3d.grid_to_screen(uv+shift))
	draw_polyline(corners,Color("#263f31"),4*ui,true)
	draw_polyline(corners,Color("#fff0a0"),2*ui,true)

func _draw() -> void:
	if font==null:
		return
	# Tint the world only; controls and text retain their daytime contrast.
	var dusk := clampf((day_elapsed-EVENING_AT)/30.0,0.0,1.0)
	if dusk>0.0:
		draw_rect(Rect2(Vector2.ZERO,screen),Color(.08,.14,.30,.24*dusk))
	# Native 3D world is rendered by Camera3D. Canvas only draws the HUD.
	if menu<0 and is_instance_valid(scene_3d):
		var highlighted: int=work_index if work_index>=0 else resolve_use_target().y
		draw_plot_target(highlighted)
	if menu<0 and is_instance_valid(scene_3d) and harvest_feedback_plot>=0 and harvest_feedback_plot<plots.size() and clock<harvest_feedback_until:
		var uv: Vector2=plots[harvest_feedback_plot].uv+Vector2(.5,.5)
		var point: Vector2=scene_3d.grid_to_screen(uv)
		var feedback_size := maxi(15,int(17*ui))
		var feedback_width := font.get_string_size(harvest_feedback,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_size).x
		var lift := (1.6-(harvest_feedback_until-clock))*14.0
		var at := Vector2(clampf(point.x-feedback_width*.5,4*ui,maxf(4*ui,screen.x-feedback_width-4*ui)),clampf(point.y-(44.0+lift)*ui,75*ui,maxf(75*ui,screen.y-100*ui)))
		draw_string_outline(font,at,harvest_feedback,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_size,maxi(3,int(4*ui)),Color("#fff4d8"))
		draw_string(font,at,harvest_feedback,HORIZONTAL_ALIGNMENT_LEFT,-1,feedback_size,Color("#15120e"))
	draw_set_transform(Vector2.ZERO)
	rounded_panel(Rect2(Vector2(3,2)*ui,Vector2(screen.x-6*ui,53*ui)),Color("#805133"),Color("#c9995d"),int(10*ui),1)
	label_at("GREENHILL FARM",Vector2(11,18)*ui,14,COZY_LIGHT)
	var phase := day_phase()
	var phase_icon := "moon" if phase=="Night" else ("sunset" if phase=="Evening" else "sun")
	var phase_color := Color("#b5c9f3") if phase=="Night" else Color("#f0c77e")
	var phase_rect := Rect2(Vector2(screen.x-111*ui,3*ui),Vector2(103,22)*ui)
	rounded_panel(phase_rect,Color("#48536d") if phase=="Night" else Color("#648049"),Color("#bb9b67"),int(8*ui),1)
	icon_at(phase_icon,phase_rect.position+Vector2(12,11)*ui,19*ui)
	draw_string(font,phase_rect.position+Vector2(25,15)*ui,phase,HORIZONTAL_ALIGNMENT_LEFT,73*ui,int(12*ui),phase_color)
	var release_label := "Alpha "+str(ProjectSettings.get_setting("application/config/version","0.4.0"))
	draw_string(font,Vector2(screen.x-111*ui,37*ui),release_label,HORIZONTAL_ALIGNMENT_RIGHT,103*ui,int(10*ui),Color("#edce9f"))
	if menu<0 and ((day_elapsed>=EVENING_AT and day_elapsed<EVENING_AT+5.0) or (day_elapsed>=NIGHT_AT and day_elapsed<NIGHT_AT+5.0)):
		var banner := "Evening - the farm grows quiet" if phase=="Evening" else "Night - the farm is resting"
		var banner_w := minf(screen.x-20*ui,320*ui)
		var banner_rect := Rect2(Vector2((screen.x-banner_w)*.5,99*ui),Vector2(banner_w,34*ui))
		rounded_panel(banner_rect,Color("#715a43") if phase=="Evening" else Color("#48536d"),phase_color,int(10*ui),1)
		icon_at(phase_icon,banner_rect.position+Vector2(17,17)*ui,23*ui)
		draw_string(font,banner_rect.position+Vector2(34,22)*ui,banner,HORIZONTAL_ALIGNMENT_LEFT,banner_w-40*ui,int(12*ui),Color("#fff2cf"))
	var hud_x := 10*ui
	var hud_keys := ["sun","coin","carrot_seed"]
	var hud_values := ["Day %d" % day,str(gold),str(crop_seed_count(selected_crop))]
	if selected_crop=="wheat": hud_keys[2]="wheat_seed"
	for i in range(3):
		icon_at(hud_keys[i],Vector2(hud_x+8*ui,31*ui),16*ui)
		label_at(hud_values[i],Vector2(hud_x+20*ui,36*ui),13)
		hud_x+=font.get_string_size(hud_values[i],HORIZONTAL_ALIGNMENT_LEFT,-1,int(13*ui)).x+35*ui
	label_at(notice,Vector2(10,50)*ui,10)
	if finger!=-99 and menu<0:
		draw_circle(stick_center(),55*ui,Color(.39,.27,.15,.48))
		draw_arc(stick_center(),55*ui,0,TAU,48,COZY_LIGHT,2,true)
		draw_circle(stick_center()+joy*37*ui,24*ui,Color("#efd6a4"))
	draw_circle(use_center()+Vector2(0,3*ui),38*ui,Color(.31,.18,.09,.38))
	draw_circle(use_center(),38*ui,COZY_WOOD)
	draw_circle(use_center(),35*ui,Color("#f9e1aa"))
	draw_arc(use_center(),34*ui,0,TAU,48,Color("#fff4d8"),2*ui,true)
	icon_at("hand",use_center()+Vector2(0,-8*ui),29*ui,work_index>=0)
	label_at("..." if work_index>=0 else ("PET" if mode==PET_MODE or called_pet_index()>=0 else "USE"),use_center()+Vector2(-13,23)*ui,11,Color("#382a1a"))
	for i in range(TOOL_SLOTS):
		var width := screen.x/TOOL_SLOTS
		var rect := Rect2(i*width+2,screen.y-53*ui,width-4,50*ui)
		var selected := i==(2 if mode>=HOE_MODE else mode)
		rounded_panel(rect,Color("#f4cd76") if selected else COZY_CREAM,Color("#9a6936") if selected else COZY_EDGE,int(8*ui),2 if selected else 1)
		var tool_keys := ["wheat_seed" if selected_crop=="wheat" else "carrot_seed","can","sickle","manure","heart","bag"]
		if mode>=HOE_MODE: tool_keys[2]=["hoe","axe","pickaxe","carrot"][mode-HOE_MODE]
		icon_at(tool_keys[i],rect.get_center()-Vector2(0,8*ui),27*ui)
		var label: String=("Sow wheat" if selected_crop=="wheat" else "Sow carrot") if i==0 else (names[i] if i<3 else ("Fertilize" if i==3 else ("Pet" if i==PET_MODE else "Bag")))
		if i==2 and mode>=HOE_MODE: label=["Hoe","Axe","Pickaxe","Harvest"][mode-HOE_MODE]
		draw_string(font,Vector2(rect.position.x,rect.position.y+44*ui),label,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,int(11*ui),COZY_INK)

	if is_instance_valid(scene_3d):
		for i in range(STATIONS.size()):
			if i>=3 and not coop_built: continue
			var at: Vector2=scene_3d.grid_to_screen(station_position(i))
			if at.x>0 and at.x<screen.x and at.y>75*ui and at.y<screen.y-150*ui:
				draw_station_tag("",at,"hen" if i==3 else MENU_ICONS[i])
		var cellar_at: Vector2=scene_3d.grid_to_screen(CELLAR_POSITION)
		if cellar_built and cellar_at.x>0 and cellar_at.x<screen.x and cellar_at.y>75*ui and cellar_at.y<screen.y-150*ui:
			draw_station_tag("",cellar_at,"cellar")
		var mill_at: Vector2=scene_3d.grid_to_screen(MILL_POSITION)
		if mill_built and mill_at.x>0 and mill_at.x<screen.x and mill_at.y>75*ui and mill_at.y<screen.y-150*ui:
			draw_station_tag("",mill_at,"quern")
		var pig_at: Vector2=scene_3d.grid_to_screen(pig_pen_position())
		if pig_at.x>0 and pig_at.x<screen.x and pig_at.y>75*ui and pig_at.y<screen.y-150*ui:
			draw_station_tag("",pig_at,"pen" if pen_built else "starter_pen")
		if cow_level>0:
			var at: Vector2=scene_3d.grid_to_screen(COW_LEDGER_AT)
			if at.x>0 and at.x<screen.x and at.y>75*ui and at.y<screen.y-150*ui: draw_station_tag("",at,"cow")
		if sheep_level>0:
			var at: Vector2=scene_3d.grid_to_screen(SHEEP_LEDGER_AT)
			if at.x>0 and at.x<screen.x and at.y>75*ui and at.y<screen.y-150*ui: draw_station_tag("",at,"sheep")
		for kind in range(6):
			var records := animal_records(kind)
			for k in range(records.size()):
				var sick := animal_is_sick(records[k])
				if not sick and not bool(records[k].get("for_sale",false)): continue
				var animal: Node3D=scene_3d.animal_node(kind,k)
				if is_instance_valid(animal) and animal.visible:
					var pos: Vector2=scene_3d.grid_to_screen(Vector2(animal.position.x,animal.position.z))
					if pos.x>0 and pos.x<screen.x and pos.y>80*ui and pos.y<screen.y-100*ui:
						draw_station_tag(health_status(records[k]) if sick else "For sale",pos,"sick" if sick else "coin")
		for k in range(2):
			var at: Vector2=scene_3d.grid_to_screen(scene_3d.pig_trough_position(k))
			if at.x>0 and at.x<screen.x and at.y>75*ui and at.y<screen.y-150*ui:
				draw_station_tag("",at,"feeder" if k==0 else "trough")
		if menu<0 and mode==PET_MODE:
			var nearest := nearest_pet_target()
			if nearest.x>=0:
				var animal: Node3D=scene_3d.animal_node(nearest.x,nearest.y)
				var at: Vector2=scene_3d.grid_to_screen(Vector2(animal.position.x,animal.position.z))
				if at.x>0 and at.x<screen.x and at.y>75*ui and at.y<screen.y-100*ui:
					draw_station_tag("",at,"heart")
		var pet_bird: Node3D=null
		if pet_fx>=0 and clock<pet_until:
			if pet_kind==0 and pet_fx<scene_3d.chickens.size(): pet_bird=scene_3d.chickens[pet_fx]
			elif pet_kind==1 and pet_fx<scene_3d.chicks.size(): pet_bird=scene_3d.chicks[pet_fx]
			elif pet_kind==2 and pet_fx<scene_3d.rooster_models.size(): pet_bird=scene_3d.rooster_models[pet_fx].root
			elif pet_kind==3 and pet_fx<scene_3d.pigs.size(): pet_bird=scene_3d.pigs[pet_fx].root
			elif pet_kind==COW_KIND: pet_bird=scene_3d.animal_node(COW_KIND,pet_fx)
			elif pet_kind==SHEEP_KIND: pet_bird=scene_3d.animal_node(SHEEP_KIND,pet_fx)
		if is_instance_valid(pet_bird):
			var at: Vector2=scene_3d.grid_to_screen(Vector2(pet_bird.position.x,pet_bird.position.z))
			var center := at-Vector2(0,40+(2-(pet_until-clock))*14)*ui
			draw_circle(center+Vector2(-4,-2)*ui,5*ui,Color("#e8788c"))
			draw_circle(center+Vector2(4,-2)*ui,5*ui,Color("#e8788c"))
			draw_colored_polygon(PackedVector2Array([center+Vector2(-8,0)*ui,center+Vector2(8,0)*ui,center+Vector2(0,10)*ui]),Color("#e8788c"))
	if menu<0 and mode==PET_MODE and pet_call_parent>=0:
		var rect := call_next_rect()
		var remaining := petting_entries(pet_call_parent,false).size()
		rounded_panel(rect,COZY_GREEN if remaining>0 else COZY_CREAM,COZY_EDGE,int(8*ui))
		draw_string(font,Vector2(rect.position.x,rect.get_center().y+5*ui),"Call next (%d)" % remaining,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,int(13*ui),COZY_INK)
	if daily_care_unlocked:
		var care_rect := daily_care_rect()
		rounded_panel(care_rect,COZY_CREAM,COZY_EDGE,int(8*ui),1)
		icon_at("book",care_rect.position+Vector2(15,17)*ui,22*ui)
		draw_string(font,care_rect.position+Vector2(29,22)*ui,"Daily Care",HORIZONTAL_ALIGNMENT_LEFT,88*ui,int(13*ui),COZY_INK)
	var pause_rect := Rect2(Vector2(screen.x-116*ui,96*ui),Vector2(108,30)*ui)
	rounded_panel(pause_rect,COZY_CREAM,COZY_EDGE,int(8*ui),1)
	draw_string(font,pause_rect.position+Vector2(12,21)*ui,"MENU",HORIZONTAL_ALIGNMENT_CENTER,84*ui,int(13*ui),COZY_INK)
	var view_rect := camera_button_rect()
	rounded_panel(view_rect,COZY_CREAM,COZY_EDGE,int(8*ui),1)
	var camera_center := view_rect.position+Vector2(17,17)*ui
	draw_rect(Rect2(camera_center-Vector2(9,6)*ui,Vector2(18,12)*ui),COZY_WOOD,false,2)
	draw_circle(camera_center,3.8*ui,COZY_WOOD,false,1.5)
	draw_rect(Rect2(camera_center+Vector2(-5,-9)*ui,Vector2(7,3)*ui),COZY_WOOD)
	draw_string(font,view_rect.position+Vector2(32,13)*ui,"VIEW",HORIZONTAL_ALIGNMENT_LEFT,70*ui,int(9*ui),COZY_WOOD)
	draw_string(font,view_rect.position+Vector2(32,27)*ui,CAMERA_NAMES[camera_mode],HORIZONTAL_ALIGNMENT_LEFT,70*ui,int(13*ui),COZY_INK)
	if menu>=0:
		draw_menu()

# Cattle use shared livestock rules and the same gold, feed, manure, care and merchant systems.
func cow_capacity() -> int:
	return 0 if cow_level==0 else int(LivestockRules.SPECIES.cow.capacity[cow_level-1])

func cow_pending() -> int:
	return ordered_female_calves+ordered_male_calves+ordered_cows+ordered_bulls

func cow_reserved_places() -> int:
	return LivestockRules.reserved_places(cow_data,cow_pending())

func cow_sick_count() -> int:
	var total := 0
	for cow in cow_data:
		if animal_is_sick(cow): total+=1
	return total

func cow_type(cow: Dictionary) -> String:
	return ("Bull" if bool(cow.male) else "Cow") if LivestockRules.adult("cow",cow) else "Calf"

func new_cow(male: bool,adult: bool) -> Dictionary:
	var record := new_bird("Bull" if male and adult else ("Cow" if adult else "Calf"),8 if adult else 0)
	record.merge({"male":male,"growth":8 if adult else 0,"fed":false,"pregnancy":0,"litter":0,"recovery":0,"milk_ready":0,"feed_credit":0},true)
	return record

func can_order_cow(kind: int) -> bool:
	return kind>=0 and kind<4 and not merchant_pending and cow_reserved_places()<cow_capacity() and gold>=int(ORDER_PRICES[15+kind])

func order_cow(kind: int) -> void:
	if not can_order_cow(kind):
		notice="Build a cowshed, reserve space and check gold."
		return
	gold-=int(ORDER_PRICES[15+kind])
	var key: String=["ordered_female_calves","ordered_male_calves","ordered_cows","ordered_bulls"][kind]
	set(key,int(get(key))+1)
	notice="Cattle ordered. Arrives tomorrow."
	save_progress()

func deliver_cows() -> void:
	for kind in range(4):
		var key: String=["ordered_female_calves","ordered_male_calves","ordered_cows","ordered_bulls"][kind]
		for i in range(int(get(key))): cow_data.append(new_cow(kind%2==1,kind>=2))
		set(key,0)
	feed_cows_from_reserve()

func cow_hungry_portions() -> int:
	var total := 0
	for cow in cow_data:
		if not bool(cow.fed): total+=LivestockRules.ration("cow",cow)
	return total

func cow_feeder_capacity() -> int:
	return cow_capacity()*4 if cow_feeder_level==1 else int(COW_FEED_CAPS[cow_feeder_level-1])

func cow_refill_amount() -> int:
	var room := maxi(0,cow_feeder_capacity()-cow_feed_reserve)
	if cow_feeder_level==1: room=mini(room,maxi(0,cow_hungry_portions()-cow_feed_reserve))
	return mini(room,feed)

func feed_cows_from_reserve() -> void:
	if merchant_pending: return
	for cow in cow_data:
		if bool(cow.fed): continue
		var ration := LivestockRules.ration("cow",cow)
		if cow_feed_reserve<ration: continue
		cow_feed_reserve-=ration
		cow.fed=true
		cow.feed_credit=0

func cow_refill() -> void:
	var count := cow_refill_amount()
	feed-=count
	cow_feed_reserve+=count
	feed_cows_from_reserve()
	notice="Added %d feed portions." % count

func cow_breed_ready(index: int) -> bool:
	return not merchant_pending and LivestockRules.breeding_pair_ready("cow",cow_data,index,cow_watered,cow_capacity()-cow_reserved_places(),1)


func breed_cow(index: int) -> void:
	if not cow_breed_ready(index):
		notice="Need healthy, fed and watered adult cow and bull, recovery and a free place."
		return
	var cow: Dictionary=cow_data[index]
	cow.pregnancy=10
	cow.litter=1
	cow.fed=false
	cow.feed_credit=2
	feed_cows_from_reserve()
	notice="%s is expecting a calf." % cow.name
	save_progress()

func update_cows_at_dawn() -> void:
	cow_news=""
	feed_cows_from_reserve()
	if cow_feeder_level==1:
		return_feed(cow_feed_reserve)
		cow_feed_reserve=0
	var babies: Array[Dictionary]=[]
	for cow in cow_data:
		var cared := LivestockRules.cared_today(bool(cow.fed),cow_watered)
		var was_sick := animal_is_sick(cow)
		cow.milk_ready=0
		if LivestockRules.production_allowed("cow",cow,cow_watered):
			cow_manure_ready+=2
			if not bool(cow.male): cow.milk_ready=LivestockRules.yield_for_trust(int(cow.trust))
		var grown := LivestockRules.adult("cow",cow)
		daily_bird_update(cow,cared)
		cow.growth=LivestockRules.growth_after_day("cow",cow,cared)
		if not grown and LivestockRules.adult("cow",cow):
			if not bool(cow.custom_name): cow.name="%s %d" % [cow_type(cow),int(cow.id)]
			cow_news="%s grew up!" % cow.name
		advance_health(cow,int(cow.pregnancy)>0)
		if animal_is_sick(cow): cow.milk_ready=0
		elif was_sick: cow_news="%s recovered." % cow.name
		if int(cow.recovery)>0: cow.recovery=int(cow.recovery)-1
		if int(cow.pregnancy)>0 and bool(cow.fed):
			cow.pregnancy=int(cow.pregnancy)-1
			if int(cow.pregnancy)==0:
				babies.append(new_cow(randf()<.5,false))
				cow.litter=0
				cow.recovery=5
				cow_news="A calf was born!"
		cow.fed=false
		cow.feed_credit=0
	cow_data.append_array(babies)
	cow_watered=false

func collect_cow_milk(index: int) -> void:
	if index<0 or index>=cow_data.size(): return
	if not milk_pail:
		notice="Buy a Milk Pail in Tools first."
		return
	var cow: Dictionary=cow_data[index]
	if animal_is_sick(cow) or bool(cow.male) or not LivestockRules.adult("cow",cow): return
	var count := mini(int(cow.milk_ready),bag_room("milk"))
	if count<=0:
		notice="No milk ready or backpack full."
		return
	milk+=count
	cow.milk_ready=int(cow.milk_ready)-count
	notice="Collected %d milk." % count
	save_progress()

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
		manure+=count
		cow_manure_ready-=count
	elif action==1333 and menu==TOOLS_MENU and not milk_pail and gold>=150:
		gold-=150
		milk_pail=true
		notice="Milk Pail purchased."
	elif action==1334 and bird_kind()==COW_KIND: collect_cow_milk(bird_index())
	elif action==1335 and menu==SHIP_ADD_MENU and not merchant_pending:
		var count := sale_amount(milk)
		milk-=count
		shipping_milk+=count
	elif action==1336 and menu==SHIP_REMOVE_MENU: withdraw_shipment(8,quantity)
	elif action==1337 and bird_kind()==COW_KIND: breed_cow(bird_index())
	elif action==1338 and bird_kind()==COW_KIND: toggle_animal_sale(COW_KIND,bird_index())
	elif action==1339 and menu==COW_LEDGER: call_next_animal(COW_LEDGER)
	elif action>=1350 and action<1362 and menu==COW_LEDGER and action-1350<cow_data.size(): open_menu(COW_MENU_BASE+action-1350)
	save_progress()

# Sheep reuse the same mammal rules, with persistent fleece and possible twins.
func sheep_capacity() -> int:
	return 0 if sheep_level==0 else int(LivestockRules.SPECIES.sheep.capacity[sheep_level-1])

func sheep_pending() -> int:
	return ordered_female_lambs+ordered_male_lambs+ordered_ewes+ordered_rams

func sheep_reserved_places() -> int:
	return LivestockRules.reserved_places(sheep_data,sheep_pending())

func sheep_sick_count() -> int:
	var total := 0
	for sheep in sheep_data:
		if animal_is_sick(sheep): total+=1
	return total

func sheep_type(sheep: Dictionary) -> String:
	return ("Ram" if bool(sheep.male) else "Ewe") if LivestockRules.adult("sheep",sheep) else "Lamb"

func new_sheep(male: bool,adult: bool) -> Dictionary:
	var record := new_bird("Ram" if male and adult else ("Ewe" if adult else "Lamb"),6 if adult else 0)
	record.merge({"male":male,"growth":6 if adult else 0,"fed":false,"pregnancy":0,"litter":0,"recovery":0,"wool_days":3 if adult else 0,"feed_credit":0},true)
	return record

func can_order_sheep(kind: int) -> bool:
	return kind>=0 and kind<4 and not merchant_pending and sheep_reserved_places()<sheep_capacity() and gold>=int(ORDER_PRICES[20+kind])

func order_sheep(kind: int) -> void:
	if not can_order_sheep(kind):
		notice="Build a sheep barn, reserve space and check gold."
		return
	gold-=int(ORDER_PRICES[20+kind])
	var key: String=["ordered_female_lambs","ordered_male_lambs","ordered_ewes","ordered_rams"][kind]
	set(key,int(get(key))+1)
	notice="Sheep ordered. Arrives tomorrow."
	save_progress()

func deliver_sheep() -> void:
	for kind in range(4):
		var key: String=["ordered_female_lambs","ordered_male_lambs","ordered_ewes","ordered_rams"][kind]
		for i in range(int(get(key))): sheep_data.append(new_sheep(kind%2==1,kind>=2))
		set(key,0)
	feed_sheep_from_reserve()

func sheep_hungry_portions() -> int:
	var total := 0
	for sheep in sheep_data:
		if not bool(sheep.fed): total+=LivestockRules.ration("sheep",sheep)
	return total

func sheep_feeder_capacity() -> int:
	return sheep_capacity()*2 if sheep_feeder_level==1 else int(SHEEP_FEED_CAPS[sheep_feeder_level-1])

func sheep_refill_amount() -> int:
	var room := maxi(0,sheep_feeder_capacity()-sheep_feed_reserve)
	if sheep_feeder_level==1: room=mini(room,maxi(0,sheep_hungry_portions()-sheep_feed_reserve))
	return mini(room,feed)

func feed_sheep_from_reserve() -> void:
	if merchant_pending: return
	for sheep in sheep_data:
		if bool(sheep.fed): continue
		var ration := LivestockRules.ration("sheep",sheep)
		if sheep_feed_reserve<ration: continue
		sheep_feed_reserve-=ration
		sheep.fed=true
		sheep.feed_credit=0

func sheep_refill() -> void:
	var count := sheep_refill_amount()
	feed-=count
	sheep_feed_reserve+=count
	feed_sheep_from_reserve()
	notice="Added %d feed portions." % count

func sheep_breed_ready(index: int) -> bool:
	return not merchant_pending and LivestockRules.breeding_pair_ready("sheep",sheep_data,index,sheep_watered,sheep_capacity()-sheep_reserved_places(),1)


func breed_sheep(index: int) -> void:
	if not sheep_breed_ready(index):
		notice="Need healthy, fed and watered adult sheep and ram, recovery and a free place."
		return
	var sheep: Dictionary=sheep_data[index]
	sheep.pregnancy=8
	sheep.litter=2 if sheep_capacity()-sheep_reserved_places()>=2 and randf()<.5 else 1
	sheep.fed=false
	sheep.feed_credit=1
	feed_sheep_from_reserve()
	notice="%s is expecting lambs." % sheep.name
	save_progress()

func update_sheep_at_dawn() -> void:
	sheep_news=""
	feed_sheep_from_reserve()
	if sheep_feeder_level==1:
		return_feed(sheep_feed_reserve)
		sheep_feed_reserve=0
	var babies: Array[Dictionary]=[]
	for sheep in sheep_data:
		var cared := LivestockRules.cared_today(bool(sheep.fed),sheep_watered)
		if LivestockRules.production_allowed("sheep",sheep,sheep_watered):
			sheep_manure_ready+=1
			sheep.wool_days=mini(3,int(sheep.wool_days)+1)
		var grown := LivestockRules.adult("sheep",sheep)
		daily_bird_update(sheep,cared)
		sheep.growth=LivestockRules.growth_after_day("sheep",sheep,cared)
		if not grown and LivestockRules.adult("sheep",sheep):
			if not bool(sheep.custom_name): sheep.name="%s %d" % [sheep_type(sheep),int(sheep.id)]
			sheep_news="%s grew up!" % sheep.name
		advance_health(sheep,int(sheep.pregnancy)>0)
		if int(sheep.recovery)>0: sheep.recovery=int(sheep.recovery)-1
		if int(sheep.pregnancy)>0 and bool(sheep.fed):
			sheep.pregnancy=int(sheep.pregnancy)-1
			if int(sheep.pregnancy)==0:
				for i in range(int(sheep.litter)): babies.append(new_sheep(randf()<.5,false))
				sheep_news="%d lambs born!" % int(sheep.litter)
				sheep.litter=0
				sheep.recovery=3
		sheep.fed=false
		sheep.feed_credit=0
	sheep_data.append_array(babies)
	sheep_watered=false

func shear_sheep(index: int) -> void:
	if index<0 or index>=sheep_data.size(): return
	if not shears:
		notice="Buy Shears in Tools first."
		return
	var sheep: Dictionary=sheep_data[index]
	if animal_is_sick(sheep) or not LivestockRules.adult("sheep",sheep) or int(sheep.wool_days)<3: return
	var count := LivestockRules.yield_for_trust(int(sheep.trust))
	if bag_room("wool")<count:
		notice="Backpack full. Fleece stays on the sheep."
		return
	wool+=count
	sheep.wool_days=0
	notice="Collected %d wool." % count
	save_progress()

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
		manure+=count
		sheep_manure_ready-=count
	elif action==1433 and menu==TOOLS_MENU and not shears and gold>=100:
		gold-=100
		shears=true
		notice="Shears purchased."
	elif action==1434 and bird_kind()==SHEEP_KIND: shear_sheep(bird_index())
	elif action==1435 and menu==SHIP_ADD_MENU and not merchant_pending:
		var count := sale_amount(wool)
		wool-=count
		shipping_wool+=count
	elif action==1436 and menu==SHIP_REMOVE_MENU: withdraw_shipment(9,quantity)
	elif action==1437 and bird_kind()==SHEEP_KIND: breed_sheep(bird_index())
	elif action==1438 and bird_kind()==SHEEP_KIND: toggle_animal_sale(SHEEP_KIND,bird_index())
	elif action==1439 and menu==SHEEP_LEDGER: call_next_animal(SHEEP_LEDGER)
	elif action>=1450 and action<1468 and menu==SHEEP_LEDGER and action-1450<sheep_data.size(): open_menu(SHEEP_MENU_BASE+action-1450)
	save_progress()

func resource_chest_move(index: int,deposit: bool) -> void:
	if index<0 or index>=RESOURCE_KEYS.size(): return
	var key: String=RESOURCE_KEYS[index]
	var available := int(get(key)) if deposit else mini(int(resource_chest[key]),bag_room(key))
	var count := available if quantity_all else mini(quantity,available)
	if count<=0:
		notice="No items or backpack space."
		return
	set(key,int(get(key))+(-count if deposit else count))
	resource_chest[key]=int(resource_chest[key])+(count if deposit else -count)
	notice="Stored %d safely." % count if deposit else "Returned %d to backpack." % count
	save_progress()

func _exit_tree() -> void:
	for voice in [crow_audio,flock_audio,pig_audio]:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream=null
