extends RefCounted
const SeasonSystem = preload("res://Systems/SeasonSystem.gd")
const SUNNY := 0
const CLOUDY := 1
const RAINY := 2
const SNOWY := 3
const HOT := 4
const NAMES := ["Sunny","Cloudy","Rainy","Snowy","Hot"]
# Sunny, cloudy, rainy, snowy, hot; each row sums to 100.
const WEIGHTS := [[50,20,30,0,0],[50,15,15,0,20],[35,25,40,0,0],[25,35,0,40,0]]

static func weather_name(value: int) -> String:
	return NAMES[clampi(value,0,HOT)]

static func from_roll(season: int, roll: int) -> int:
	var cumulative: int = 0
	for kind in range(NAMES.size()):
		cumulative+=int(WEIGHTS[clampi(season,0,3)][kind])
		if roll<cumulative: return kind
	return SUNNY

static func roll_for_day(day: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return from_roll(SeasonSystem.season(day),rng.randi_range(0,99))
