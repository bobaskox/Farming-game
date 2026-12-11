extends RefCounted
# One palette for the CanvasItem interface; no gameplay or saved state.
const BACKGROUND := Color("#EDE4CF")
const CARD := Color("#FAF5E8")
const PRIMARY := Color("#697F47")
const INK := Color("#65543D")
const DANGER := Color("#BD594C")
const EDGE := Color("#C7BDA5")
const MUTED := Color("#E1DCCD")
const LIGHT := Color("#FFF9EC")

static func destructive(action: int,label: String) -> bool:
	return action==232 or label.begins_with("Sell ") or label=="Sell" or label.begins_with("Cancel sale") == false and action in [80,81,82,83,110,111,112,113] and label.begins_with("Sell")

static func fill(enabled: bool, primary: bool, danger: bool) -> Color:
	if not enabled: return MUTED
	if danger: return DANGER
	return PRIMARY if primary else CARD

static func ink(enabled: bool, primary: bool, danger: bool) -> Color:
	if enabled and (primary or danger): return LIGHT
	return INK if enabled else Color("#817766")
