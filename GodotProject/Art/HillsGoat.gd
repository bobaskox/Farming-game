extends "res://Art/PaintedMesh.gd"

# Guard hairs lie flat against the coat, with longer fringes under the jaw.
const COATS:=[
	["#ffe5b6","#fff4d6","#eac693"],
	["#cf8150","#edaa69","#ae603e"],
	["#865034","#b37346","#693b30"],
	["#403641","#665563","#302938"],
	["#ffedcb","#fff8df","#eaccac"]]
static var cache:Dictionary={}
var base:String
var sun:String
var shade:String

func tuft(start:Vector3,tip:Vector3,width:float,tone:String) -> void:
	var axis:=tip-start
	var h:=axis.length()
	lathe(start,[Vector3(-.2*h,0,0),Vector3(.22*h,width,width*.64),Vector3(.68*h,width*.71,width*.48),Vector3(h,0,0)],tone,7,Basis(Quaternion(Vector3.UP,axis.normalized())))

func coat(spotted:bool) -> void:
	oval(Vector3(0,.775,0),Vector3(.362,.358,.635),base,0,16)
	oval(Vector3(0,.902,.391),Vector3(.26,.32,.246),base,0,12)
	for side in [-1,1]:
		var x:=float(side)
		if spotted:
			oval(Vector3(.276*x,.82,.123*x),Vector3(.107,.223,.246),"#854d32",.17*x,12)
			oval(Vector3(.277*x,.694,-.257*x),Vector3(.064,.102,.107),"#854d32")
		for i in 7:
			var z:=.407-i*.133+.018*sin(i*3)
			var edge:=sqrt(1.0-z*z/.405)
			var p:=Vector3(.30*edge*x,.775+.151*edge,z)
			var dark:=spotted and absf(z-.123*x)<.203
			tuft(p,p+Vector3(.056*x,-.128-.035*sin(i*4),-.087),.072,"#985736" if dark else (sun if i%3 else base))
			var q:=Vector3(.266*edge*x,.775-.159*edge,z)
			tuft(q,q+Vector3(-.049*x,-.113-.026*cos(i*3),-.06),.081,base if i%2 else shade)
		for j in 3:
			var p:=Vector3(x*(.133+j*.039),.93-j*.056,.525-j*.044)
			tuft(p,p+Vector3(.057*x,-.205,-.015),.084,sun if j!=1 else base)
	for i in 5:
		var z:=.23-i*.125
		tuft(Vector3(0,1.063,z),Vector3(0,1.109-.58*z*z,z-.125),.063,base if i%2 else sun)
	tuft(Vector3(0,.85,.53),Vector3(0,.537,.501),.131,sun)

func face() -> void:
	oval(Vector3.ZERO,Vector3(.284,.277,.266),base,0,14)
	oval(Vector3(0,-.091,.191),Vector3(.184,.145,.186),"#ffe6c4",0,12)
	for side in [-1,1]:
		var x:=float(side)
		oval(Vector3(.344*x,.01,-.016),Vector3(.193,.09,.069),base,-.4*x,12)
		oval(Vector3(.366*x,.005,.028),Vector3(.135,.057,.036),"#e39677",-.4*x)
		tuft(Vector3(.228*x,-.037,.069),Vector3(.307*x,-.146,.092),.061,sun)
		tuft(Vector3(.208*x,-.078,.081),Vector3(.243*x,-.201,.124),.057,base)
		oval(Vector3(.147*x,.032,.222),Vector3(.056,.067,.041),"#38232a",0,10)
		oval(Vector3(.145*x-.012,.055,.258),Vector3.ONE*.014,"#fff9da")
		oval(Vector3(.189*x,-.041,.194),Vector3(.049,.021,.015),"#de876b",.14*x)
		oval(Vector3(.142*x,.125,.195),Vector3(.058,.018,.023),sun,-.2*x)
		line(Vector3(0,-.14,.367),Vector3(.046*x,-.122,.367),.007,"#784032")
	oval(Vector3(0,-.079,.368),Vector3(.068,.038,.029),"#623739",0,10)
	for i in 5:
		var x:=(i-2)*.066
		tuft(Vector3(x,.23,.077),Vector3(x-.049,.11+.031*absf(i-2),.269-2.0*x*x),.068,base if i%2 else sun)
	tuft(Vector3(0,.231,0),Vector3(.083,.344,-.091),.079,sun)

func leg() -> void:
	lathe(Vector3.ZERO,[Vector3(-.602,.068,.071),Vector3(-.45,.055,.056),Vector3(-.346,.077,.081),Vector3(-.276,.082,.09),Vector3(-.106,.108,.122),Vector3(.063,.116,.14),Vector3(.18,0,0)],base,9)
	oval(Vector3(0,-.55,0),Vector3(.076,.097,.083),"#f3d4a9")
	for x in [-.037,.037]:
		oval(Vector3(x,-.62,.023),Vector3(.055,.06,.105),"#513339")

func horns() -> void:
	for side in [-1,1]:
		var x:=float(side)
		var prev:=Vector3(.127*x,-.025,0)
		for j in 7:
			var a:=(j+1)*.211
			var end:=Vector3((.127+.048*a)*x,.31*sin(a),.31*(cos(a)-1))
			var axis:=end-prev
			var r:=.065-j*.007
			lathe(prev,[Vector3(-.012,r,r),Vector3(axis.length()+.01,0 if j==6 else r-.006,0 if j==6 else r-.006)],"#ad7445" if j%2 else "#d7a665",9,Basis(Quaternion(Vector3.UP,axis.normalized())))
			prev=end

func part(parent:Node3D,label:String,id:int) -> MeshInstance3D:
	var key:=label+str(id)
	if not cache.has(key):
		base=COATS[id][0]
		sun=COATS[id][1]
		shade=COATS[id][2]
		st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match label:
			"GuardHair": coat(id==4)
			"GoatFace": face()
			"Hoof": leg()
			"Horns": horns()
			"Beard":
				for x in [-1,0,1]:
					tuft(Vector3(x*.043,-.19,.196),Vector3(.073*x,-.409+.049*absf(x),.169),.059,shade if x else base)
			"Tail":
				tuft(Vector3.ZERO,Vector3(0,.17,-.135),.108,sun)
				tuft(Vector3(0,.027,-.051),Vector3(0,.097,-.186),.068,base)
		st.index()
		st.generate_normals()
		var shape:=st.commit()
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.97
		shape.surface_set_material(0,mat)
		cache[key]=shape
		st=null
	var piece:=MeshInstance3D.new()
	piece.name=label
	piece.mesh=cache[key]
	parent.add_child(piece)
	return piece
