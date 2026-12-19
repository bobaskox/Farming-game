extends RefCounted
# Small, fixed player pool. Music/ambience are precomposed and compressed, not
# synthesized on the main thread. The existing Master sound setting controls all.
const Music = preload("res://Audio/hills_waltz.ogg")
const Ambiences := [
	preload("res://Audio/meadow.ogg"), preload("res://Audio/rain.ogg"),
	preload("res://Audio/night.ogg"), preload("res://Audio/winter.ogg")]
const Effects := {
	"water": preload("res://Audio/water.ogg"), "soil": preload("res://Audio/soil.ogg"),
	"harvest": preload("res://Audio/harvest.ogg"), "wood": preload("res://Audio/wood.ogg"),
	"stone": preload("res://Audio/stone.ogg"), "care": preload("res://Audio/care.ogg")}
const MEADOW := 0
const RAIN := 1
const NIGHT := 2
const WINTER := 3
const SILENT_DB := -60.0
const FADE_RATE := 45.0
const UPDATE_INTERVAL := 0.12
var music: AudioStreamPlayer
var ambience: AudioStreamPlayer
var effect: AudioStreamPlayer
var current_kind := -1

static func active(farm: Node) -> bool:
	return farm.session_active and farm.sound_level>0 and farm.menu!=farm.TITLE_MENU and farm.menu!=farm.FARMS_MENU and farm.menu!=farm.NEW_GAME_MENU

static func ambience_kind(farm: Node) -> int:
	if farm.weather==farm.WeatherSystem.RAINY: return RAIN
	if farm.weather==farm.WeatherSystem.SNOWY or farm.SeasonSystem.season(farm.day)==3: return WINTER
	return NIGHT if farm.day_phase()=="Night" else MEADOW

static func effect_key(farm: Node, tool: int) -> String:
	match tool:
		1: return "water"
		0,farm.HOE_MODE: return "soil"
		2,farm.HARVEST_MODE: return "harvest"
		farm.AXE_MODE: return "wood"
		farm.PICK_MODE: return "stone"
	return ""

func setup(farm: Node) -> void:
	if is_instance_valid(music): return
	music=AudioStreamPlayer.new()
	ambience=AudioStreamPlayer.new()
	effect=AudioStreamPlayer.new()
	for player in [music,ambience,effect]:
		player.volume_db=SILENT_DB
		farm.add_child(player)
	music.stream=Music
	music.stream.loop=true
	for stream in Ambiences:
		stream.loop=true

func tick(farm: Node, delta: float) -> void:
	# A weather/mix decision need not happen every render frame. Fades keep
	# their speed using elapsed time and avoid redundant audio-server writes.
	var step:=minf(delta,.25)*FADE_RATE
	if not active(farm):
		if current_kind>=0 or music.playing or effect.playing: stop()
		return
	if not music.playing:
		music.volume_db=SILENT_DB
		music.play()
	var quiet: bool=farm.day_phase()=="Night" or farm.inside_home or farm.menu>=0
	var music_db:float=-23.0 if quiet else -17.0
	if music.volume_db!=music_db: music.volume_db=move_toward(music.volume_db,music_db,step)
	var desired:=ambience_kind(farm)
	if current_kind!=desired:
		# Fade one fixed player down before replacing the stream; no stacks,
		# per-frame allocations, or repeated restarts during a weather change.
		ambience.volume_db=move_toward(ambience.volume_db,SILENT_DB,step)
		if ambience.volume_db<=SILENT_DB or not ambience.playing:
			ambience.stop()
			ambience.stream=Ambiences[desired]
			ambience.volume_db=SILENT_DB
			ambience.play()
			current_kind=desired
	else:
		var target_db: float= -35.0 if farm.inside_home else (-23.0 if desired==RAIN else -26.0)
		if ambience.volume_db!=target_db: ambience.volume_db=move_toward(ambience.volume_db,target_db,step)

func play_effect(farm: Node, key: String) -> void:
	# Several beds may be worked in one batch; only one audible impact.
	if not active(farm) or not Effects.has(key) or effect.playing: return
	effect.stream=Effects[key]
	effect.volume_db=-14.0
	effect.play()

func stop() -> void:
	for player in [music,ambience,effect]:
		if is_instance_valid(player) and player.playing: player.stop()
	current_kind=-1

func shutdown() -> void:
	stop()
	for player in [music,ambience,effect]:
		if is_instance_valid(player): player.stream=null
