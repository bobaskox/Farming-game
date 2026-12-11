extends RefCounted
# Shared layout used by render and touch input; all coordinates are in viewport pixels.
static func camera_rect(screen: Vector2, scale: float) -> Rect2:
	return Rect2(Vector2(screen.x-116*scale,58*scale),Vector2(108,34)*scale)

static func pause_rect(screen: Vector2, scale: float) -> Rect2:
	return Rect2(Vector2(screen.x-116*scale,96*scale),Vector2(108,30)*scale)

static func use_center(screen: Vector2, scale: float) -> Vector2:
	return Vector2(screen.x-57*scale,screen.y-123*scale)

static func daily_care_rect(scale: float) -> Rect2:
	return Rect2(Vector2(8,58)*scale,Vector2(122,34)*scale)

static func call_next_rect(screen: Vector2, scale: float) -> Rect2:
	return Rect2(Vector2(screen.x-125*scale,screen.y-202*scale),Vector2(116,34)*scale)

static func bottom_tool_y(screen: Vector2, scale: float) -> float:
	return screen.y-56*scale

static func decorate_rect(screen: Vector2, scale: float) -> Rect2:
	return Rect2(Vector2(8,78)*scale,Vector2(126,40)*scale)

static func home_edit_rects(screen: Vector2, scale: float) -> Dictionary:
	var gap:=5*scale
	var height:=40*scale
	var width:=(screen.x-5*gap)/4.0
	var y:=screen.y-3*(height+gap)
	var out: Dictionary={}
	for row in range(3):
		var keys: Array=[["prev","next","rotate","cancel"],["left","up","down","right"],["place"]][row]
		for i in range(keys.size()):
			out[keys[i]]=Rect2(gap+i*(width+gap),y+row*(height+gap),screen.x-2*gap if row==2 else width,height)
	return out
