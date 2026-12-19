extends RefCounted

const Care=preload("res://Systems/PonyCare.gd")
const Style=preload("res://UI/CozyStyle.gd")
const BUY:=1921
const PRICE:=300
const SPEED:=6.4
const RADIUS:=.48
const REACH:=1.52
const SHIPPING_REACH:=1.10

static func adult(f) -> bool:
	return f.profile==f.HILLS and not f.pony_state.is_empty() and f.pony_state.growth==Care.GROWTH

static func purchase(f) -> void:
	if f.menu!=f.TOOLS_MENU or f.profile!=f.HILLS or f.saddle or f.gold<PRICE: return
	f.gold-=PRICE
	f.saddle=true
	f.notice="Saddle fitted. Call your pony outside." if adult(f) else "Saddle ready for your adult pony."
	f.menu_buttons.clear()
	f.save_progress()
	f.queue_redraw()

static func clear_at(f,p:Vector2,radius:float) -> bool:
	if minf(p.x,p.y)<f.MAP_MIN+radius or maxf(p.x,p.y)>f.MAP_MAX-radius: return false
	var w=f.scene_3d
	return w.GroundMotion.can_step(w.obstacles,p,p,radius,Callable(f,"delivery_item_count"))

static func reachable(f,p:Vector2) -> bool:
	if not p.is_finite() or f.player.distance_to(p)>REACH or not clear_at(f,p,RADIUS): return false
	return f.scene_3d.move_on_ground(f.player,p-f.player).is_equal_approx(p)

static func beside(f,dismount:bool) -> Vector2:
	var side:Vector2=f.facing.orthogonal().normalized()
	if side==Vector2.ZERO: side=Vector2.RIGHT
	for angle in [0,8,2,-2,6,-6,4,-4,1,-1,7,-7,3,-3,5,-5]:
		var target:Vector2=f.player+side.rotated(angle*PI/8.0)*1.12
		if not clear_at(f,target,f.scene_3d.PLAYER_RADIUS if dismount else RADIUS): continue
		if f.scene_3d.move_on_ground(f.player,target-f.player).is_equal_approx(target): return target
	return Vector2.INF

static func ride_step(f,motion:Vector2) -> Vector2:
	var w=f.scene_3d
	return w.GroundMotion.move_on_ground(w.obstacles,f.player,motion,RADIUS,f.MAP_MIN,f.MAP_MAX,Callable(f,"delivery_item_count"))

static func at_shipping(f) -> bool:
	return f.riding and f.menu<0 and not f.inside_home and f.player.distance_squared_to(f.station_position(1))<SHIPPING_REACH*SHIPPING_REACH

static func toggle(f) -> void:
	if not adult(f) or f.inside_home or f.menu>=0 or f.work_index>=0 or f.in_welcome(): return
	if f.riding:
		var landing:=beside(f,true)
		if not landing.is_finite():
			f.notice="Move to open ground to dismount."
			return
		f.pony_at=f.player
		f.player=landing
		f.riding=false
		f.notice="Dismounted."
	elif reachable(f,f.pony_at):
		if not f.saddle:
			f.notice="Buy a saddle in Tools for %d G."%PRICE
			return
		f.player=f.pony_at
		f.pony_at=Vector2.INF
		f.riding=true
		f.notice="Riding with %s. Follow the lane to ship produce."%f.pony_state.name
	else:
		var spot:=beside(f,false)
		if not spot.is_finite():
			f.notice="Find open ground to call your pony."
			return
		f.pony_at=spot
		f.notice=f.pony_state.name+" is here." if f.saddle else "Buy a saddle in Tools for %d G."%PRICE
	f.reset_home_controls()
	f.update_camera()
	f.save_progress()
	f.queue_redraw()

static func rect(f) -> Rect2:
	return Rect2(Vector2(8,98)*f.ui,Vector2(122,40)*f.ui)

static func draw(f) -> void:
	var r:=rect(f)
	var label:="Dismount" if f.riding else ("Mount" if f.pony_at.distance_to(f.player)<=REACH else "Call pony")
	f.rounded_panel(r,Style.PRIMARY,Style.EDGE,int(8*f.ui),1)
	f.draw_string(f.font,r.position+Vector2(0,25*f.ui),label+"  [R]",HORIZONTAL_ALIGNMENT_CENTER,r.size.x,int(14*f.ui),Style.LIGHT)
