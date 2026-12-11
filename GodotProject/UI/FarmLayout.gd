extends RefCounted
# Shared layout used by render and touch input; all coordinates are in viewport pixels.
static func landscape(screen: Vector2) -> bool:
	return screen.x>=screen.y

static func camera_rect(screen: Vector2, scale: float) -> Rect2:
	return Rect2(Vector2(screen.x-116*scale,58*scale),Vector2(108,34)*scale)

static func pause_rect(screen: Vector2, scale: float) -> Rect2:
	if landscape(screen): return Rect2(Vector2(screen.x-58*scale,5*scale),Vector2(50,44)*scale)
	return Rect2(Vector2(screen.x-116*scale,96*scale),Vector2(108,30)*scale)

static func bag_rect(screen: Vector2, scale: float) -> Rect2:
	return Rect2(Vector2(screen.x-116*scale,5*scale),Vector2(50,44)*scale)

static func use_center(screen: Vector2, scale: float) -> Vector2:
	if landscape(screen): return Vector2(screen.x*.51,screen.y-110*scale)
	return Vector2(screen.x-57*scale,screen.y-123*scale)

static func daily_care_rect(screen: Vector2, scale: float) -> Rect2:
	if landscape(screen): return Rect2(Vector2(screen.x-208*scale,5*scale),Vector2(84,44)*scale)
	return Rect2(Vector2(8,58)*scale,Vector2(122,34)*scale)

static func call_next_rect(screen: Vector2, scale: float) -> Rect2:
	if landscape(screen): return Rect2(Vector2(8*scale,screen.y-100*scale),Vector2(116,34)*scale)
	return Rect2(Vector2(screen.x-125*scale,screen.y-202*scale),Vector2(116,34)*scale)

static func bottom_tool_y(screen: Vector2, scale: float) -> float:
	return screen.y-56*scale

static func toolbar_width(screen: Vector2) -> float:
	return screen.x*.60 if landscape(screen) else screen.x

static func joystick_zone(screen: Vector2,scale: float) -> Rect2:
	var x: float=screen.x*.64 if landscape(screen) else screen.x*.5
	var bottom: float=screen.y if landscape(screen) else bottom_tool_y(screen,scale)
	return Rect2(Vector2(x,screen.y*2.0/3.0),Vector2(screen.x-x,bottom-screen.y*2.0/3.0))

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
