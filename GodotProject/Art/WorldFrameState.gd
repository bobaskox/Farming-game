extends Node3D
# Typed shared state for the real-time renderer. One owner per scene, no copied state.
# This base has no dependency on the modules that consume it.

const NatureVisuals = preload("res://Art/NatureVisuals.gd")
var nature := NatureVisuals.new()
const Terrain=preload("res://Art/HillsTerrain.gd")
var terrain: Terrain
var materials: Dictionary = {}
var window_material: StandardMaterial3D
var outing:=preload("res://Systems/DuckOuting.gd").new()
const COZY_PALETTE := {
	"#789f59":"#7ba64c","#91b963":"#94bd52","#719648":"#729a43","#a3c16b":"#9dc95b",
	"#598a43":"#467a39","#72a14c":"#77ad44","#9bbf65":"#a8cd5d",
	"#e3bf89":"#efd3a1","#b38758":"#b77c48","#557d4b":"#417439",
	"#41623e":"#294932","#805637":"#86532e","#b48a58":"#c89a64",
	"#a45d40":"#bd6346","#854830":"#a94e37","#c79a65":"#e0ad70",
	"#b9a17c":"#cbb088","#c8bea5":"#d6c9aa","#69b2b5":"#64bbc9",
	"#e7aaa5":"#efa6a8","#efbbb3":"#f8c3b9","#d78d91":"#e98d98",
	"#f0e2cc":"#fff0d6","#f6ead1":"#fff4dd","#f4ca64":"#ffcf68",
	"#ffe18a":"#ffe898","#54764a":"#68924e","#527748":"#6c9854","#42643d":"#537b44"
}
const SEASON_PALETTES := {
	"#789f59": ["#95bb69","#7ba64c","#b2a065","#dce7e9"],
	"#91b963": ["#a4c85e","#94bd52","#bba66b","#f1f5f4"],
	"#719648": ["#789b42","#729a43","#a99358","#d7e5e9"],
	"#a3c16b": ["#adca4f","#9dc95b","#cfb26b","#f5f8f6"],
	"#86ae69": ["#a0c17b","#86ae69","#b0a378","#d0dfe4"],
	"#8eb473": ["#a8c987","#8eb473","#b9aa81","#dce6e9"],
	"#80aa56": ["#a0c96d","#80aa56","#ba9e56","#d9e5e4"],
	"#759e4f": ["#9cbe65","#759e4f","#af9253","#d6e3e3"],
	"tree_dark": ["#699945","#467a39","#a06532","#a5b8b8"],
	"tree_mid": ["#8bb947","#77ad44","#cf8439","#c5d5d7"],
	"tree_light": ["#b3d45a","#a8cd5d","#e9b64d","#eff5f5"],
	"tree_tip": ["#95bf47","#77ad44","#d79a40","#d7e4e6"],
	"tree_bright": ["#c4da6a","#a8cd5d","#e9c363","#f3f7f7"],
	"#81b64f": ["#a6d274","#81b64f","#bb9b51","#e1ebeb"],
	"#a6cf63": ["#c0de85","#a6cf63","#d3b369","#f0f5f4"],
	"#6c9f43": ["#96bf63","#6c9f43","#a9904d","#d3e2e4"]
}
const SEASON_LIGHT := [Color("#fff1d2"),Color("#ffe6b4"),Color("#ffddb7"),Color("#e2efff")]
const SEASON_SKY := [Color("#b4dce7"),Color("#a8d9f2"),Color("#c4d6db"),Color("#dce8f1")]
var visual_season := -1
var snow_caps: Array[Node3D] = []
var seasonal_flowers: Array[Node3D] = []
var lodgings:=preload("res://Art/Lodgings.gd").new()
var farmer: Node3D
var chickens: Array[Node3D] = []
var cosmetic_frame := 0
var pig_trough_state: Array[int]=[]
var camera: Camera3D
var farm: Node
var camera_initialized := false
const CAMERA_OFFSETS := [Vector3(13,15,13),Vector3(0,15,18.384776),Vector3(14,7.5,14),Vector3(5,22,5)]
const CAMERA_ZOOMS := [1.0,.90,.76,1.18]
var active_camera_offset := Vector3(13,15,13)
var daylight: DirectionalLight3D
var farm_environment: Environment
var nest_visitor: Node3D
var behavior_rng := RandomNumberGenerator.new()
var rooster_models: Array[Dictionary] = []
var chicks: Array[Node3D] = []
var care_kind := -1
var care_index := -1
var care_task := -1
var care_phase := 0
var care_elapsed := 0.0
var pigs: Array[Dictionary] = []
var pig_feed_mesh: Node3D
var pig_water_mesh: Node3D
var pig_visitor := -1
var pig_eat_elapsed := 0.0
var pig_hopper_fill: Node3D
var pig_product_display: Node3D
var pig_truffle_display: Node3D
var pig_pen_depth := 2.8
var pig_pen_width := 3.2
var pig_feed_at := Vector3.ZERO
var pig_water_at := Vector3.ZERO
var pig_pen_center := Vector3(-3.8,0,10.5)
var pig_mud_at := Vector3(-2.15,0,12.05)
var pig_search_at := Vector3(-5.65,0,12.2)
var chicken_nav: AStarGrid2D
var pig_nav: AStarGrid2D
var pig_wall_blocks: Array[Rect2]=[]
var chicken_nav_dirty := true
var pig_nav_dirty := true
var cow_models: Dictionary={}
var sheep_models: Dictionary={}
const MARKET_ROAD_Z := 6.68
const DAWN_DURATION:=55.0
var lighting_state := Vector4(-1,-1,-1,-1)

func ground_height(p: Vector2) -> float:
	return terrain.height(p) if terrain!=null and p.y< -3.5 else 0.0

