extends RefCounted
const WorldFrameState=preload("res://Art/WorldFrameState.gd")
# Season palettes, snow and daylight; the scene retains all mutable resources.
# Retain the same shared material references and cached lighting state.

const SeasonSystem=preload("res://Systems/SeasonSystem.gd")
const WeatherSystem=preload("res://Systems/WeatherSystem.gd")

static func seasonal_color(world: WorldFrameState, key: String, season: int) -> Color:
	if WorldFrameState.SEASON_PALETTES.has(key):
		return Color(WorldFrameState.SEASON_PALETTES[key][clampi(season,0,3)])
	return Color(str(WorldFrameState.COZY_PALETTE.get(key,key)))

static func update_season_visuals(world: WorldFrameState) -> void:
	var farm:Node=world.farm
	var season: int = SeasonSystem.season(farm.day)
	if season==world.visual_season: return
	world.visual_season=season
	world.nature.season(season)
	for key in WorldFrameState.SEASON_PALETTES:
		if world.materials.has(key):
			world.materials[key].albedo_color=seasonal_color(world,key,season)
	for i in range(world.snow_caps.size()-1,-1,-1):
		if not is_instance_valid(world.snow_caps[i]): world.snow_caps.remove_at(i)
		else: world.snow_caps[i].visible=season==3
	for i in range(world.seasonal_flowers.size()-1,-1,-1):
		if not is_instance_valid(world.seasonal_flowers[i]): world.seasonal_flowers.remove_at(i)
		else: world.seasonal_flowers[i].visible=season<2

static func add_snow_cap(world: WorldFrameState, roof: MeshInstance3D, height: float=.64) -> void:
	var scene:Node3D=world
	var farm:Node=world.farm
	# Local dimensions follow the roof slope and scale, without collision.
	var cap:MeshInstance3D=scene.box(roof,Vector3(0,height,0),Vector3(.96,.24,.96),"#f3f7f7")
	cap.name="SeasonalSnowCap"
	cap.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cap.visible=SeasonSystem.season(farm.day)==3
	world.snow_caps.append(cap)

static func update_lighting(world: WorldFrameState) -> void:
	var farm:Node=world.farm
	var elapsed: float=farm.day_elapsed
	# Between morning and dusk there is no need to re-submit identical light uniforms.
	var state := Vector4(world.visual_season,farm.weather,minf(elapsed,WorldFrameState.DAWN_DURATION),clampf(elapsed-farm.EVENING_AT,0,farm.NIGHT_AT-farm.EVENING_AT))
	if farm.inside_home: state=Vector4(-2,0,0,0)
	if state==world.lighting_state: return
	world.lighting_state=state
	if farm.inside_home:
		world.daylight.light_energy=.72
		world.daylight.light_color=Color("#ffe5bd")
		world.farm_environment.background_color=Color("#493a2d")
		world.farm_environment.ambient_light_color=Color("#fff0d6")
		world.farm_environment.ambient_light_energy=.82
		return
	var morning := smoothstep(0.0,WorldFrameState.DAWN_DURATION,elapsed)
	var dusk := clampf((float(farm.day_elapsed)-float(farm.EVENING_AT))/(farm.NIGHT_AT-farm.EVENING_AT),0.0,1.0)
	var weather: int=int(farm.weather)
	var overcast: bool=weather not in [WeatherSystem.SUNNY,WeatherSystem.HOT]
	var light_factor: float=1.0 if not overcast else (.66 if weather==WeatherSystem.RAINY else .80)
	var light_color: Color=WorldFrameState.SEASON_LIGHT[world.visual_season]
	var sky_color: Color=WorldFrameState.SEASON_SKY[world.visual_season]
	if overcast:
		light_color=light_color.lerp(Color("#c5d4e5"),.50)
		sky_color=sky_color.lerp(Color("#899eaf" if weather==WeatherSystem.RAINY else "#b8c5d1"),.65)
	world.daylight.light_energy=lerpf(lerpf(.66,1.12,morning)*light_factor,.16,dusk)
	world.daylight.light_color=Color("#e2b693").lerp(light_color,morning).lerp(Color("#9eb6e9"),dusk)
	world.farm_environment.ambient_light_energy=lerpf(lerpf(.34,.78,morning)*(.90 if overcast else 1.0),.44,dusk)
	world.farm_environment.ambient_light_color=Color("#c1cee4").lerp(Color("#fff1df"),morning).lerp(Color("#c3d5eb"),.35 if overcast else 0.0).lerp(Color("#abc2ee"),dusk)
	world.farm_environment.background_color=Color("#8d9daf").lerp(sky_color,morning).lerp(Color("#354d75"),dusk)
	if is_instance_valid(world.window_material):
		world.window_material.emission_energy_multiplier=lerpf(.12,.85,dusk)

static func setup(world: WorldFrameState) -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#b4dce7")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#fff1df")
	environment.ambient_light_energy=.50
	env.environment=environment
	world.farm_environment=environment
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	world.daylight=sun
	world.add_child(sun)
	sun.rotation_degrees=Vector3(-52,-42,0)
	sun.light_color=Color("#fff1d2")
	sun.light_energy=.72
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=36
	sun.shadow_bias=.065
	sun.shadow_normal_bias=.55

