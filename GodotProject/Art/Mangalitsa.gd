extends "res://Art/PaintedMesh.gd"

# Shadow, wool, curled tips and face for each of the existing coat IDs.
const PALETTES:=[
	["#bb8358","#efc489","#ffe6b4","#f1b881"],
	["#884327","#c4733e","#ecab63","#dc9059"],
	["#352932","#59464a","#91746b","#a57a6b"],
	["#714534","#a56743","#d89962","#cb885d"]]
static var meshes:Dictionary={}
var palette:Array

# A raised tapering spiral following a lock's curved surface.
func lock(p:Vector3,normal:Vector3,r:float,phase:float) -> void:
	oval(p,Vector3.ONE*r,palette[1],0,7)
	var right:=normal.cross(Vector3.UP if absf(normal.y)<.9 else Vector3.FORWARD).normalized()
	var up:=normal.cross(right)
	var last_a:=Vector3.ZERO
	var last_b:=Vector3.ZERO
	var last_c:=Vector3.ZERO
	for i in 13:
		var t:=float(i)/12
		var angle:=phase+t*6.6
		var radial:=right*cos(angle)+up*sin(angle)
		var d:=.77-.69*t
		var w:=.21-.11*t
		var a:=p+r*(radial*(d-w)+normal*sqrt(.86-(d-w)*(d-w)))
		var b:=p+r*(radial*d+normal*sqrt(1.17-d*d))
		var c:=p+r*(radial*(d+w)+normal*sqrt(1.0-(d+w)*(d+w)))
		if i>0:
			tri(last_a,a,last_b,palette[1])
			tri(last_b,a,b,palette[1])
			tri(last_b,b,last_c,palette[2])
			tri(last_c,b,c,palette[2])
		last_a=a
		last_b=b
		last_c=c

func coat() -> void:
	# Round haunches, a broad back and a tucked belly.
	lathe(Vector3(0,.068,0),[Vector3(-.48,0,0),Vector3(-.422,.18,.18),Vector3(-.31,.282,.237),Vector3(-.14,.309,.25),Vector3(.10,.302,.231),Vector3(.244,.237,.202),Vector3(.334,0,0)],palette[0],16,Basis(Vector3.RIGHT,PI*.5))
	for row in 5:
		for col in 8:
			var a:=(col-3.5)*.51+.105*sin(row*3.1+col*.54)
			var z:=-.376+row*.151+.018*sin(col*3+row)
			var factor:=1.0-.12*pow(absf(row-2)/2.0,2)
			var p:=Vector3(.251*factor*sin(a),.081+.218*factor*cos(a),z)
			var n:=Vector3(sin(a),cos(a),z*.98).normalized()
			lock(p,n,.108+.013*sin(row*1.52+col*4),col*2.39+row*.76)
	for i in 5:
		var a:=TAU*i/5
		lock(Vector3(.137*sin(a),.094+.11*cos(a),-.424),Vector3(sin(a)*.5,cos(a)*.5,-1).normalized(),.099,a)

func face() -> void:
	oval(Vector3(0,.026,.004),Vector3(.229,.213,.218),palette[3],0,16)
	oval(Vector3(0,-.038,.133),Vector3(.159,.133,.154),palette[3],0,14)
	# Broad raised rim and a flat pink nose pad.
	lathe(Vector3(0,-.063,.209),[Vector3(0,.112,.071),Vector3(.055,.132,.093),Vector3(.092,.127,.086),Vector3(.106,.109,.068),Vector3(.11,0,0)],"#ec8580",16,Basis(Vector3.RIGHT,PI*.5))
	for side in [-1,1]:
		var k:=float(side)
		oval(Vector3(k*.05,-.062,.319),Vector3(.022,.034,.007),"#833e3a",-k*.15)
		oval(Vector3(k*.126,.054,.184),Vector3(.032,.042,.022),"#372321",0,10)
		oval(Vector3(k*.124-.008,.068,.205),Vector3(.009,.011,.004),"#fff5dc")
		oval(Vector3(k*.154,-.011,.166),Vector3(.041,.02,.014),"#df8067")
		# Soft ears fold out and down, leaving the eyes clear from above.
		var rot:=Basis(Vector3.BACK,k*.56)
		lathe(Vector3(k*.192,.154,.034),[Vector3(-.171,0,0),Vector3(-.109,.064,.043),Vector3(-.026,.082,.062),Vector3(.028,.057,.044),Vector3(.046,0,0)],palette[3],10,rot)
		oval(Vector3(k*.231,.095,.086),Vector3(.047,.079,.019),"#e78575",k*.56)
	for i in 5:
		var a:=(i-2)*.416
		lock(Vector3(.179*sin(a),.058+.15*cos(a),.063+.017*sin(i*3)),Vector3(sin(a),cos(a),.59).normalized(),.071+.011*cos(3*i),i*1.25)

func hoof() -> void:
	lathe(Vector3.ZERO,[Vector3(-.182,.041,.045),Vector3(-.121,.054,.056),Vector3(-.055,.068,.07),Vector3(.026,.072,.077),Vector3(.065,0,0)],palette[0],9)
	for k in [-1,1]:
		lathe(Vector3(k*.024,0,.012),[Vector3(-.24,0,0),Vector3(-.239,.028,.056),Vector3(-.205,.031,.063),Vector3(-.163,.024,.044),Vector3(-.15,0,0)],"#513632",8)

func tail() -> void:
	var p:=Vector3.ZERO
	for i in 19:
		var a:=i*.44
		var q:=Vector3(.061*sin(a),.054*(1-cos(a)),-.009*i)
		if i>0: line(p,q,.019-.00035*i,"#e79077")
		p=q
	oval(p,Vector3(.014,.014,.014),"#e79077")

func part(parent:Node3D,label:String,id:int) -> void:
	var key:=label+str(id)
	if not meshes.has(key):
		palette=PALETTES[id]
		st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match label:
			"MangalitsaCoat": coat()
			"PigFace": face()
			"ClovenHoof": hoof()
			"CurlyTail": tail()
		st.index()
		st.generate_normals()
		var shape:=st.commit()
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.96
		shape.surface_set_material(0,mat)
		meshes[key]=shape
		st=null
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=meshes[key]
	parent.add_child(node)

func build(world:Node3D,root:Node3D,body:Node3D,id:int) -> Dictionary:
	root.name="Mangalitsa"
	part(body,"MangalitsaCoat",id)
	var head:Node3D=world.group(body,Vector3(0,.055,.342))
	part(head,"PigFace",id)
	var feet:Array[Node3D]=[]
	for x in [-.166,.166]:
		for z in [-.236,.195]:
			var foot:Node3D=world.group(root,Vector3(x,.24,z))
			part(foot,"ClovenHoof",id)
			feet.append(foot)
	var curl:Node3D=world.group(body,Vector3(0,.171,-.493))
	part(curl,"CurlyTail",0)
	return {"root":root,"body":body,"head":head,"feet":feet,"tail":curl,"state":"idle","until":0.0,"target":root.position}
