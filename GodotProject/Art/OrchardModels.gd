extends RefCounted
# All shapes use the world's shared primitive meshes and cached materials.
const Orchard=preload("res://Content/Halfling/Orchard.gd")
const Lifecycle=preload("res://Systems/PlantLifecycle.gd")
# Per-species silhouettes: crown/cane offsets, scale, summer palette, autumn palette.
const STYLES={
	"apple":{"height":1.0,"leaf":"#719747","light":"#96b65d","fall":"#d09a48","bloom":"#fff0e8","fruit":"#c84c38","shape":[Vector3(-.32,1.20,0),Vector3(.32,1.22,0),Vector3(0,1.52,0),Vector3(0,1.24,.27)],"crown":Vector3(.83,.69,.79)},
	"pear":{"height":1.13,"leaf":"#7d9d4c","light":"#a8bd60","fall":"#dcb94c","bloom":"#fff7df","fruit":"#c3c94f","shape":[Vector3(-.22,1.11,0),Vector3(.22,1.11,0),Vector3(0,1.48,0),Vector3(0,1.77,0)],"crown":Vector3(.65,.78,.62)},
	"cherry":{"height":1.06,"leaf":"#477f49","light":"#78a65d","fall":"#c7794b","bloom":"#efadc2","fruit":"#9d283e","shape":[Vector3(-.42,1.25,0),Vector3(.42,1.28,0),Vector3(0,1.58,0),Vector3(0,1.19,.34)],"crown":Vector3(.78,.60,.73)},
	"plum":{"height":.94,"leaf":"#64894d","light":"#8ca85c","fall":"#b99752","bloom":"#f5e9d8","fruit":"#7351a1","shape":[Vector3(-.34,1.09,0),Vector3(.34,1.09,0),Vector3(0,1.39,0),Vector3(0,1.12,-.30)],"crown":Vector3(.71,.74,.72)},
	"raspberry":{"height":.83,"leaf":"#648d46","light":"#99b458","fall":"#ba8b45","bloom":"#fff2e2","fruit":"#d34b70","shape":[Vector3(-.23,.56,0),Vector3(.22,.74,.04),Vector3(0,.92,-.10)],"crown":Vector3(.48,.53,.44)},
	"blueberry":{"height":.72,"leaf":"#5f8566","light":"#91af79","fall":"#ae544b","bloom":"#f4e3eb","fruit":"#506fb4","shape":[Vector3(-.26,.36,0),Vector3(.26,.36,0),Vector3(0,.56,.15)],"crown":Vector3(.57,.48,.55)},
	"currant":{"height":.78,"leaf":"#759a43","light":"#a1bd58","fall":"#d09f49","bloom":"#e7e5ae","fruit":"#a82f48","shape":[Vector3(-.26,.46,0),Vector3(.26,.46,0),Vector3(0,.65,-.12)],"crown":Vector3(.52,.56,.48)}
}

static func growth_stage(spec:Dictionary,record:Dictionary) -> int:
	if record.delivered_day==0: return -1
	if record.age>=spec.growth_days: return 3
	var ratio:float=float(record.age)/float(spec.growth_days)
	return 0 if ratio<.25 else (1 if ratio<.65 else 2)

# Visual states do not alter growth, yield, prices or harvest dates.
# 0=no fruit, 1=flowers, 2=developing fruit, 3=ripe fruit.
static func fruit_stage(spec:Dictionary,record:Dictionary,season:int) -> int:
	if growth_stage(spec,record)!=3 or season==3: return 0
	if Lifecycle.perennial_yield(spec,record,season)>0: return 3
	if record.harvest_count>=spec.max_harvests: return 0
	if season==0: return 1
	if season not in spec.fruit_seasons: return 0
	var days:int=spec.fruit_days if record.harvest_count==0 else spec.regrowth_days
	return 1 if record.fruit_progress<ceili(days*.35) else 2

static func visual_key(slot:Dictionary,record:Dictionary,season:int) -> String:
	var spec:=Orchard.rules(slot.species)
	return "%s/%d/%d/%d/%d/%d"%[slot.id,growth_stage(spec,record),season,fruit_stage(spec,record,season),int(record.wet),int(record.fertilized)]

static func branch(w,root:Node3D,a:Vector3,b:Vector3,width:float,color:String) -> void:
	var direction:=b-a
	var part:MeshInstance3D=w.cylinder(root,(a+b)*.5,Vector3(width,direction.length(),width),color)
	part.quaternion=Quaternion(Vector3.UP,direction.normalized())

static func draw(w,root:Node3D,slot:Dictionary,record:Dictionary,season:int) -> void:
	var at:=Vector3(slot.position.x,0,slot.position.y)
	var spec:=Orchard.rules(slot.species)
	var stage:=growth_stage(spec,record)
	if stage<0:
		w.box(root,at+Vector3(0,.35,0),Vector3(.09,.70,.09),"#805637")
		w.box(root,at+Vector3(0,.60,0),Vector3(.42,.27,.12),"#d9b469")
		w.box(root,at+Vector3(0,.60,.065),Vector3(.20,.05,.025),"#80603d")
		return
	var style:Dictionary=STYLES[slot.species]
	var tree:bool=slot.species in Orchard.TREES
	var scale:float=[.34,.57,.79,1.0][stage]
	var height:float=style.height
	var trunk:String="#85664a" if tree else "#795d42"
	var stem:float=(.88*height if tree else .30)*scale
	w.cylinder(root,at+Vector3(0,stem*.5,0),Vector3(.15 if tree else .075,stem,.15 if tree else .075)*Vector3(scale,1,scale),trunk)
	var fruit:=fruit_stage(spec,record,season)
	var shape:Array=style.shape
	var crown:Vector3=style.crown
	for i in shape.size():
		var p:Vector3=shape[i]*scale
		p.y*=height if tree else 1.0
		branch(w,root,at+Vector3(0,stem*.65,0),at+p,(.075 if tree else .045)*scale,trunk)
		if season==3:
			var twig:=Vector3(.17 if i%2==0 else -.17,.16,.08)*scale
			branch(w,root,at+p*.87,at+p+twig,.032*scale,trunk)
			if tree: w.ball(root,at+p+Vector3(0,.03,0)*scale,Vector3(.20,.07,.17)*scale,"#e2edf0")
			continue
		var leaf:String=style.fall if season==2 else (style.light if i%2==0 else style.leaf)
		w.mesh(root,w.Storybook.canopy(),at+p,crown*scale,leaf)
		if season==0: w.mesh(root,w.Storybook.canopy(),at+p+Vector3(0,.14,.08)*scale,crown*.48*scale,style.light)
		if fruit==0: continue
		var front:=at+p+Vector3(0,-crown.y*.13,crown.z*.46)*scale
		var color:String=style.bloom if fruit==1 else ("#a5b66c" if fruit==2 else style.fruit)
		var size:float=(.115 if fruit==1 else (.09 if fruit==2 else .19))*scale
		match slot.species:
			"pear":
				w.ball(root,front,Vector3(size*.85,size*1.25,size*.82),color)
				w.ball(root,front+Vector3(0,size*.47,0),Vector3(size*.58,size*.70,size*.60),color)
			"cherry":
				w.ball(root,front+Vector3(-size*.34,0,0),Vector3.ONE*size*.72,color)
				w.ball(root,front+Vector3(size*.34,-size*.18,0),Vector3.ONE*size*.72,color)
			"raspberry","blueberry","currant":
				for shift in [Vector3(-.45,0,0),Vector3(.40,0,0),Vector3(0,-.55,.12)]:
					w.ball(root,front+shift*size,Vector3.ONE*size*.68,color)
			"plum":
				w.ball(root,front,Vector3(size*.82,size*1.18,size*.83),color)
			_:
				w.ball(root,front,Vector3(size,size*.92,size),color)
	if record.wet: w.cylinder(root,at+Vector3(0,.071,0),Vector3(.85,.024,.85),"#795c40")
	if record.fertilized: w.box(root,at+Vector3(.58,.50,.38),Vector3(.17,.14,.08),"#63884f")
