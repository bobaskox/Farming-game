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
