extends RefCounted
# Historical map geometry; saved plot indices must never be reordered.
const ID := "halfling:greenhill"
const RACE_ID := "halfling:halfling"
const MAP_MIN := -8.0
const MAP_MAX := 30.0
const PLAYER_START := Vector2(4.5,6.8)
const PLOT_X := [5,10]
const PLOT_WIDTH := 4
const PLOT_Z_MIN := 3
const PLOT_Z_MAX := 6

static func plot_positions() -> Array[Vector2]:
	var result: Array[Vector2]=[]
	for start_x in PLOT_X:
		for u in range(start_x,start_x+PLOT_WIDTH):
			for v in range(PLOT_Z_MIN,PLOT_Z_MAX):
				result.append(Vector2(u,v))
	return result
