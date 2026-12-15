extends RefCounted

const BANK:=Vector2(2.1,7.36)
var sheet:Node3D
var rim:Node3D
var shovel:Node3D
var flowers:Node3D
var state:=-1
var strike:=-1.0

func build(w,pond:Node3D,lilies:Node3D) -> void:
	flowers=lilies
	sheet=w.group(pond)
	sheet.name="WinterIce"
	var glass:=MeshInstance3D.new()
	glass.mesh=w.pond_surface.mesh
	glass.scale=w.pond_surface.scale
	glass.material_override=w.material("#add9e5")
	sheet.add_child(glass)
	for side in [-1,1]:
		var start:=Vector3(.88*side,.152,.27*side)
		var fork:=Vector3(.54*side,.164,.09*side)
		w.rod(sheet,start,fork,.015,"#edfaff")
		w.rod(sheet,fork,Vector3(.30*side,.17,.13*side),.012,"#edfaff")
		w.rod(sheet,fork,Vector3(.49*side,.163,-.17*side),.009,"#edfaff")
	rim=w.group(pond)
	for i in 12:
		var a:=TAU*i/12.0
		var chunk=w.ball(rim,Vector3(1.09*cos(a),.149,.81*sin(a)),Vector3(.29+.06*(i%3),.074,.18),"#d5eff4")
		chunk.rotation.y=-a+PI*.5
	shovel=w.group(pond,Vector3(0,.82,-1.19))
	shovel.name="PondShovel"
	w.box(shovel,Vector3(0,-.65,0),Vector3(.28,.29,.052),"#708699")
	w.box(shovel,Vector3(0,-.762,0),Vector3(.29,.06,.06),"#dce8e7")
	w.rod(shovel,Vector3(0,-.57,0),Vector3(0,.20,0),.038,"#ae6938")
	w.rod(shovel,Vector3(-.14,.20,0),Vector3(.14,.20,0),.047,"#854328")
	shovel.rotation.z=-.18

func at_bank(f) -> bool:
	return f.profile==f.HILLS and not f.inside_home and f.player.distance_squared_to(BANK)<=.95*.95

func frozen(f) -> bool:
	return f.SeasonSystem.season(f.day)==3 and f.pond_open_day!=f.day

func use(f) -> bool:
	if f.menu>=0 or f.work_index>=0 or f.riding or not at_bank(f) or not frozen(f): return false
	f.pond_open_day=f.day
	strike=f.clock
	f.notice="Ice cleared until dawn. Use again to fill your bucket."
	f.save_progress()
	return true

func update(w) -> void:
	var f=w.farm
	var winter:bool=w.visual_season==3
	var next:int=(2 if f.pond_open_day==f.day else 1) if winter else 0
	if state!=next:
		state=next
		sheet.visible=state==1
		rim.visible=winter
		flowers.visible=not winter
		shovel.visible=state==1
		w.pond_surface.visible=state!=1
		for ripple in w.pond_ripples: ripple.visible=state!=1
		for guest in w.pond_guests.birds+w.pond_guests.ducklings:
			guest.visible=not winter and w.outing.members.is_empty()
	if strike<0: return
	var t:float=(f.clock-strike)/.52
	if t>=1 or t<0 or state!=2:
		strike=-1
		shovel.visible=state==1
		shovel.rotation.x=0
		shovel.position.y=.82
		return
	shovel.visible=true
	var swing:=sin(t*PI)
	shovel.rotation.x=-1.03*swing
	shovel.position.y=.82+.08*swing
