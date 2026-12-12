extends RefCounted

# Local transforms. Each cluster shares one mesh and one draw per primitive.
var leaves: Array[Transform3D]=[]
var colors: Array[Color]=[]
var boards: Array[Transform3D]=[]
var paints: Array[Color]=[]

func oval(p: Vector3,size: Vector3,tone: String,tilt:=0.0,yaw:=0.0) -> void:
	leaves.append(Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,tilt)*Basis.from_scale(size),p))
	colors.append(Color(tone))

func beam(p: Vector3,size: Vector3,tone: String,angle:=0.0) -> void:
	boards.append(Transform3D(Basis(Vector3.BACK,angle)*Basis.from_scale(size),p))
	paints.append(Color(tone))

func cluster(parent: Node3D,label: String,shape: Mesh,poses: Array[Transform3D],tints: Array[Color]) -> void:
	if poses.is_empty(): return
	var data:=MultiMesh.new()
	data.transform_format=MultiMesh.TRANSFORM_3D
	data.use_colors=true
	data.mesh=shape
	data.instance_count=poses.size()
	for i in poses.size():
		data.set_instance_transform(i,poses[i])
		data.set_instance_color(i,tints[i])
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=1
	var node:=MultiMeshInstance3D.new()
	node.name=label
	node.multimesh=data
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	poses.clear()
	tints.clear()

func finish(parent: Node3D,label: String) -> void:
	var shape:=SphereMesh.new()
	shape.radial_segments=8
	shape.rings=3
	cluster(parent,label,shape,leaves,colors)
	cluster(parent,label+"Timber",BoxMesh.new(),boards,paints)

func burrow(home: Node3D) -> void:
	# A curved oak lintel, projecting turf lip and staggered stone foundations.
	for i in range(-8,9):
		var x:=i*.17
		var y:=1.52-.145*x*x
		var slope:=atan(-.29*x)
		beam(Vector3(x,y,1.52),Vector3(.19,.14,.40),"#75432c" if i%3 else "#905433",slope)
		oval(Vector3(x,y+.10,1.43),Vector3(.38,.23,.70),["#487448","#60833c","#779947"][(i+8)%3],slope)
		oval(Vector3(x,y+.21,1.25),Vector3(.43,.19,.68),"#93b951",slope)
		if i%2==0:
			oval(Vector3(x,y-.01,1.736),Vector3(.045,.045,.03),"#ffcc6d")
	for side in [-1,1]:
		for i in range(4):
			oval(Vector3(side*(.77+i*.26),.125,1.57-i*.055),Vector3(.38,.31,.38),["#927767","#c19776","#a78b71"][i%3])
		beam(Vector3(side*1.285,.74,1.48),Vector3(.105,1.05,.19),"#74412b")
		for i in range(6):
			var p:=Vector3(side*(1.64+.10*sin(i)),.19+i*.038,1.04-i*.24)
			oval(p,Vector3(.63,.48,.56),["#426646","#648542","#86a544"][i%3])
	# Brass inlay on the door, joined to the original static garden batches.
	for i in 16:
		var a:=TAU*i/16
		beam(Vector3(.21+.093*cos(a),.524+.093*sin(a),1.936),Vector3(.042,.027,.032),"#ffd36a" if i<8 else "#cc8531",a+PI*.5)
	for i in 8:
		var t:=i/7.0
		var point:=Vector3(-.14-.075*sin(PI*t),.30+.55*t,1.885)
		beam(point,Vector3(.017,.088,.023),"#ce8b35",.42*cos(PI*t))
		oval(point+Vector3(.047 if i%2 else -.05,.015,.006),Vector3(.118,.048,.024),"#ffd269" if i%2 else "#e9ab40",.67 if i%2 else -.67)
	# Patinated hinges, brass studs and a small sun motif at the keystone.
	for y in [.38,.78]:
		beam(Vector3(-.285,y,1.874),Vector3(.23,.05,.024),"#493837")
		oval(Vector3(-.20,y,1.897),Vector3(.052,.052,.03),"#efb94e")
	for i in range(8):
		var a:=i*TAU/8
		beam(Vector3(.11*cos(a),1.37+.11*sin(a),1.761),Vector3(.075,.026,.035),"#ffd275",a)
	oval(Vector3(0,1.37,1.767),Vector3(.18,.18,.08),"#eb923b")
	for i in range(2):
		var x:=.74+i*.19
		beam(Vector3(x,2.32,-.25),Vector3(.145,.26,.17),"#a14b34")
		beam(Vector3(x,2.45,-.25),Vector3(.185,.065,.20),"#d77b4c")
		beam(Vector3(x,2.484,-.25),Vector3(.115,.012,.135),"#503831")
	finish(home,"BurrowGarden")

func blossoms(parent: Node3D) -> void:
	for side in [-1,1]:
		for i in range(7):
			var x:=float(side)*(.49+i*.154)
			var y:=1.67-.145*x*x
			for k in range(2+(i*3+side+1)%5):
				var p:=Vector3(x+.032*cos(k*PI),y-.086*k,1.79)
				oval(p,Vector3(.119-.009*k,.133,.125),["#83599b","#b781c2","#ebbae1"][mini(k/2,2)])
			oval(Vector3(x,y+.077,1.72),Vector3(.19,.107,.18),"#91bb54",side*.55)
	finish(parent,"TrailingWisteria")

func bank(pond: Node3D) -> void:
	for i in range(18):
		var a:=i*TAU/18
		var p:=Vector3(cos(a)*1.12,.105,sin(a)*.84)
		oval(p,Vector3(.52,.095,.23),"#488785",0,-a-PI/2)
		if absf(cos(a))<.70: continue
		for k in range(4):
			var h:=.28+.18*sin(i*3+k)
			oval(p+Vector3((k-1.5)*.064,h*.43,0),Vector3(.073,h,.07),"#497447" if k%2 else "#94b953",(.4-k*.25))
		if i%2==0:
			beam(p+Vector3(0,.24,0),Vector3(.027,.48,.027),"#84743a")
			oval(p+Vector3(0,.48,0),Vector3(.081,.21,.08),"#85482d")
	finish(pond,"ReedBank")

func shelter(parent: Node3D) -> void:
	for i in range(-5,6):
		var x:=i*.15
		var y:=1.24-.29*x*x
		beam(Vector3(x,y,.035),Vector3(.166,.12,1.43),"#834d31",atan(-.58*x))
		oval(Vector3(x,y+.09,.03),Vector3(.33,.21,1.69),"#709948" if i%2 else "#88ac52",atan(-.58*x))
	finish(parent,"TurfCanopy")
	beam(Vector3(0,1.19,.783),Vector3(.51,.21,.07),"#c3834d")
	oval(Vector3(0,1.19,.83),Vector3(.25,.15,.07),"#ffbc99")
	for side in [-1,1]:
		oval(Vector3(side*.05,1.19,.862),Vector3(.034,.061,.022),"#743d32")
	finish(parent,"SnoutSign")

func meadow(parent:Node3D) -> void:
	# Hand placed banks outside the central walking and cart lanes.
	for center in [Vector3(.53,0,3.54),Vector3(3.91,0,3.53),Vector3(.52,0,8.48),Vector3(3.34,0,9.34),Vector3(1.47,0,9.74),Vector3(3.02,0,7.53),Vector3(-1.63,0,-.55),Vector3(2.4,0,-.45)]:
		for j in 6:
			var angle:=j*2.39996
			var p:Vector3=center+Vector3(cos(angle)*.095*j,.022,sin(angle)*.048*j)
			for k in range(-1,2):
				oval(p+Vector3(k*.05,.088,0),Vector3(.068,.245,.072),["#548339","#87a93c","#99bf46"][k+1],-.49*k,angle)
			if j%2==0:
				for k in 5:
					var a:=TAU*k/5.0
					oval(p+Vector3(cos(a)*.06,.205,sin(a)*.06),Vector3(.101,.065,.097),"#fff0c1" if j==0 else "#e8ac36")
				oval(p+Vector3(0,.232,0),Vector3(.087,.062,.087),"#d98325")
			else:
				for k in 4:
					oval(p+Vector3(.022*k,.17+.061*k,0),Vector3(.112-.014*k,.109,.115),"#9767b2" if k<2 else "#cc9edf")
	finish(parent,"WildflowerBanks")
