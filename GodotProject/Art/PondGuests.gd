extends "res://Art/Wool.gd"

# Wild visitors only. No livestock IDs, save data or production.
static var shapes:Dictionary={}
var birds:Array[Node3D]=[]
var heads:Array[Node3D]=[]
const FLEECE:=[
	["#d7ad78","#ffe5b6","#fff5d8"],
	["#99502b","#d68a45","#ffbe71"]]

func eyes(x:float,y:float,z:float,r:float) -> void:
	for side in [-1,1]:
		var p:=Vector3(x*side,y,z)
		oval(p,Vector3(.88,1,.77)*r,"#321e24")
		oval(p+Vector3(-.2,.32,.61)*r,Vector3.ONE*r*.28,"#fff9dc",0,6)

func curlyling() -> void:
	oval(Vector3(0,.39,0),Vector3(.285,.25,.355),palette[0],0,12)
	for side in [-1,1]:
		for z in [-.19,.18]:
			var p:=Vector3(.15*side,0,z)
			oval(p+Vector3.UP*.15,Vector3(.084,.145,.083),"#ffdab1")
			oval(p+Vector3.UP*.051,Vector3(.071,.051,.079),"#573831")
	for row in 5:
		for i in 8:
			var a:=TAU*(i+.48*(row%2))/8
			var b:=(row-2)*.49
			var n:=Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
			if n.z>.42 and n.y>-.2: continue
			lock(Vector3(0,.4,0)+n*Vector3(.26,.22,.33),n,.12+.012*sin(i*7+row),a+b)
	lock(Vector3(0,.54,-.38),Vector3.UP,.13,1)
	oval(Vector3(0,.562,.235),Vector3(.245,.061,.215),"#993824")
	oval(Vector3(0,.455,.45),Vector3(.062,.066,.028),"#e89928")
	oval(Vector3(0,.47,.473),Vector3(.032,.036,.012),"#ffe18a")

func lamb_face() -> void:
	oval(Vector3.ZERO,Vector3(.236,.224,.219),"#ffdbb3",0,12)
	for i in 12:
		var a:=TAU*i/12
		var n:=Vector3(sin(a),cos(a),.34).normalized()
		lock(n*.225,n,.091+.018*cos(a),a)
	for side in [-1,1]:
		oval(Vector3(.257*side,-.043,.08),Vector3(.092,.167,.08),"#ffca99",.32*side)
		oval(Vector3(.264*side,-.052,.124),Vector3(.066,.121,.049),"#eb947c",.32*side)
		oval(Vector3(.133*side,-.045,.171),Vector3(.044,.022,.016),"#f1997c")
	eyes(.092,.025,.201,.039)
	oval(Vector3(0,-.055,.199),Vector3(.108,.077,.066),"#ffe8c8")
	oval(Vector3(0,-.026,.26),Vector3(.037,.022,.019),"#834735")
	for side in [-1,1]:
		line(Vector3(0,-.077,.263),Vector3(.045*side,-.061,.26),.006,"#623732")
	lock(Vector3(-.032,.164,.144),Vector3.BACK,.092,2)

func duck(drake:bool) -> void:
	var plumage:="#b0b0a7" if drake else "#fff4d9"
	oval(Vector3.ZERO,Vector3(.155,.129,.251),plumage,0,12)
	oval(Vector3(0,.026,.13),Vector3(.142,.134,.133),"#994729" if drake else "#fff9e7")
	for i in 3:
		oval(Vector3(0,.062+i*.036,-.207-i*.028),Vector3(.095-i*.022,.045,.099),"#293445" if drake else "#ffedc3")
	for side in [-1,1]:
		oval(Vector3(.124*side,.027,-.048),Vector3(.055,.087,.174),"#655447" if drake else "#f2cd96")
		for i in 3:
			oval(Vector3(.158*side,.047-i*.027,-.105+i*.038),Vector3(.022,.027,.083),"#40628e" if drake else "#fff4d7")
	oval(Vector3(0,.138,.139),Vector3(.092,.059,.089),"#fff5dc")
	oval(Vector3(0,.234,.158),Vector3(.135,.137,.134),"#176355" if drake else "#fffae9",0,12)
	eyes(.081,.251,.258,.024)
	oval(Vector3(0,.19,.306),Vector3(.081,.018,.091),"#be5221")
	oval(Vector3(0,.209,.306),Vector3(.084,.023,.091),"#ffad2a")
	for side in [-1,1]:
		oval(Vector3(side*.027,.23,.311),Vector3(.007,.005,.012),"#994727",0,6)

func part(parent:Node3D,label:String,id:int) -> MeshInstance3D:
	var key:=label+str(id)
	if not shapes.has(key):
		palette=FLEECE[id]
		st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match label:
			"Fleece": curlyling()
			"CurlyHead": lamb_face()
			"Duck": duck(id==1)
		st.index()
		st.generate_normals()
		var shape:=st.commit()
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		shape.surface_set_material(0,mat)
		shapes[key]=shape
		st=null
	var node:=MeshInstance3D.new()
	node.name=key
	node.mesh=shapes[key]
	parent.add_child(node)
	return node

func setup(world,pond:Node3D) -> void:
	for i in 2:
		var p:=Vector3(-.65+1.25*i,0,1.76+.22*i)
		var animal:Node3D=world.group(pond,p)
		animal.name="Curlyling"+str(i)
		animal.rotation.y=.72 if i==0 else -.56
		animal.scale=Vector3.ONE*(1.0 if i==0 else .84)
		var at:=pond.position+p
		world.obstacle_ellipse(Vector2(at.x,at.z),Vector2(.36,.38))
		part(animal,"Fleece",i)
		var head:=part(animal,"CurlyHead",i)
		head.position=Vector3(0,.736,.336)
		heads.append(head)
		birds.append(part(pond,"Duck",i))
	animate(0)

func animate(t:float) -> void:
	var a:=t*.52
	var x:=cos(a)
	var z:=sin(a)
	var yaw:=atan2(-.68*z,.49*x)
	var roll:=.055*sin(4*a)
	var bob:=.009*sin(5*a)
	for i in 2:
		var sign_x:=1.0 if i==0 else -1.0
		var point:=Vector3(.68*x*sign_x,.222+bob*sign_x,.49*z*sign_x)
		birds[i].transform=Transform3D(Basis.from_euler(Vector3(0,yaw+i*PI,roll)),point)
		var nod:=maxf(0,sin(.84*t+i*3))
		nod=nod*nod*nod*nod
		var rotation:=Vector3(.56*nod,.24*sin(t+i*4),.09*cos(t*1.6+i))
		heads[i].transform=Transform3D(Basis.from_euler(rotation),Vector3(0,.736-.105*nod,.336))
