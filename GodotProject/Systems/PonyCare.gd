extends RefCounted

const ARRIVAL:=10
const GROWTH:=12
const Rules=preload("res://LivestockRules.gd")
const Style=preload("res://UI/CozyStyle.gd")
const FLAGS:=["fed","watered","petted","brushed"]
const LABELS:=["Feed","Water","Pet","Brush","Name"]

static func new_pony() -> Dictionary:
	return {"name":"Pony","growth":0,"trust":0,"fed":false,"watered":false,"petted":false,"brushed":false}

static func valid(p:Dictionary) -> bool:
	if p.is_empty(): return true
	if not p.get("name") is String or p.name.strip_edges().is_empty() or p.name.length()>18: return false
	if not p.get("growth") is int or p.growth<0 or p.growth>GROWTH: return false
	if not p.get("trust") is int or p.trust<0 or p.trust>Rules.TRUST_MAX: return false
	for flag in FLAGS:
		if not p.get(flag) is bool: return false
	return true

static func dawn(p:Dictionary) -> void:
	if p.is_empty(): return
	if p.fed and p.watered: p.growth=mini(GROWTH,p.growth+1)
	else: p.trust=maxi(0,p.trust-int(not p.fed)-int(not p.watered))
	for flag in FLAGS: p[flag]=false

static func near(f) -> bool:
	return f.animal_room==6 and not f.pony_state.is_empty() and f.scene_3d.lodgings.action(f)=="Pet"

static func act(f,i:int) -> void:
	if not near(f) or f.menu>=0 or i<0 or i>4: return
	if i==4:
		f.name_pony()
		return
	var p:Dictionary=f.pony_state
	if p[FLAGS[i]]: return
	var ration:=2 if p.growth==GROWTH else 1
	if i==0 and f.feed<ration:
		f.notice="Need %d feed."%ration
	elif i==1 and f.bucket_water<f.Care.ration(f):
		f.notice="Need %d water from the well or pond."%f.Care.ration(f)
	else:
		if i==0: f.feed-=ration
		if i==1: f.bucket_water-=f.Care.ration(f)
		if i>=2:
			p.trust=mini(Rules.TRUST_MAX,p.trust+1)
			var l=f.scene_3d.lodgings
			f.scene_3d.gestures.play(f,"pet",l.STALL)
			l.pony.loved_until=f.clock+2.0
		p[FLAGS[i]]=true
		f.notice=["Fed","Watered","Petted","Brushed"][i]+" "+p.name
		f.save_progress()
	f.notice_left=2.0
	f.queue_redraw()

static func summary(p:Dictionary) -> String:
	return "%s  |  %s  |  Trust %d/10"%[p.name,"Adult" if p.growth==GROWTH else "Foal %d/12"%p.growth,p.trust]

static func pending(p:Dictionary) -> bool:
	if p.is_empty(): return false
	for flag in FLAGS:
		if not p[flag]: return true
	return false

static func status(p:Dictionary) -> String:
	var todo:=PackedStringArray()
	for i in 4:
		if not p[FLAGS[i]]: todo.append(LABELS[i])
	return "All done" if todo.is_empty() else "To do: "+", ".join(todo)

static func button(f,i:int) -> Rect2:
	var s:float=f.ui
	var w:=minf(78*s,(f.screen.x-16*s)/5.0)
	return Rect2((f.screen.x-w*5)*.5+i*w,88*s,w-2*s,42*s)

static func draw(f) -> void:
	var p:Dictionary=f.pony_state
	var s:float=f.ui
	var close:=near(f)
	var w:=minf(404*s,f.screen.x-10*s)
	var r:=Rect2((f.screen.x-w)*.5,55*s,w,80*s if close else 54*s)
	f.rounded_panel(r,Style.CARD,Style.EDGE,int(8*s),1)
	f.draw_string(f.font,r.position+Vector2(0,21*s),summary(p),HORIZONTAL_ALIGNMENT_CENTER,w,int(14*s),Style.INK)
	if not close:
		f.draw_string(f.font,r.position+Vector2(0,42*s),"Walk up to your pony to provide care",HORIZONTAL_ALIGNMENT_CENTER,w,int(13*s),Style.INK)
		return
	for i in 5:
		var b:=button(f,i)
		var done:bool=i<4 and p[FLAGS[i]]
		var label:String=LABELS[i]
		if i==0: label+=" 2" if p.growth==GROWTH else " 1"
		f.rounded_panel(b,Style.MUTED if done else Style.PRIMARY,Style.EDGE,int(6*s),1)
		f.draw_string(f.font,b.position+Vector2(0,26*s),label,HORIZONTAL_ALIGNMENT_CENTER,b.size.x,int(13*s),Style.INK if done else Style.LIGHT)
