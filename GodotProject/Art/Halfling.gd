extends RefCounted

# Shared, vertex-painted pieces. Local +Z faces the player. Each moving limb
# has a single surface so a tool can follow its socket without moving the cuff.
static var library:Dictionary={}
var st:SurfaceTool
const SKIN:="#f2ae76"
const HONEY:="#f5ba49"

func tri(a:Vector3,b:Vector3,c:Vector3,tone:String) -> void:
	st.set_color(Color(tone))
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

# Cross sections run from the bottom up (height, half width, half depth).
func lathe(p:Vector3,rows:Array,tone:String,n:=12,rot:=Basis.IDENTITY) -> void:
	for j in range(1,rows.size()):
		var low:Vector3=rows[j-1]
		var high:Vector3=rows[j]
		for i in n:
			var a:=TAU*i/n
			var b:=TAU*(i+1)/n
			var l:=p+rot*Vector3(sin(a)*low.y,low.x,cos(a)*low.z)
			var r:=p+rot*Vector3(sin(b)*low.y,low.x,cos(b)*low.z)
			var u:=p+rot*Vector3(sin(a)*high.y,high.x,cos(a)*high.z)
			var v:=p+rot*Vector3(sin(b)*high.y,high.x,cos(b)*high.z)
			if low.y>0: tri(l,u,r,tone)
			if high.y>0: tri(r,u,v,tone)

func oval(p:Vector3,r:Vector3,tone:String,tilt:=0.0,n:=8) -> void:
	lathe(p,[Vector3(-r.y,0,0),Vector3(-r.y*.64,r.x*.77,r.z*.77),Vector3(0,r.x,r.z),Vector3(r.y*.64,r.x*.77,r.z*.77),Vector3(r.y,0,0)],tone,n,Basis(Vector3.BACK,tilt))

func line(a:Vector3,b:Vector3,r:float,tone:String) -> void:
	var axis:=b-a
	lathe(a,[Vector3(0,r,r),Vector3(axis.length(),r,r)],tone,6,Basis(Quaternion(Vector3.UP,axis.normalized())))

func face() -> void:
	lathe(Vector3.ZERO,[Vector3(-.25,0,0),Vector3(-.234,.117,.127),Vector3(-.177,.22,.21),Vector3(-.086,.278,.252),Vector3(.034,.29,.26),Vector3(.154,.263,.236),Vector3(.24,.17,.17),Vector3(.27,0,0)],SKIN,20)
	for side in [-1.0,1.0]:
		var k:=float(side)
		var rot:=Basis(Vector3.BACK,-k*1.21)
		lathe(Vector3(k*.244,-.05,0),[Vector3(0,.086,.055),Vector3(.07,.091,.052),Vector3(.17,.032,.026),Vector3(.214,0,0)],SKIN,10,rot)
		lathe(Vector3(k*.29,-.03,.035),[Vector3(0,.05,.024),Vector3(.05,.048,.023),Vector3(.12,0,0)],"#dc8057",8,rot)
		oval(Vector3(k*.11,.001,.246),Vector3(.045,.057,.025),"#49251a",0,12)
		oval(Vector3(k*.11-.009,.021,.269),Vector3(.013,.016,.006),"#fff5dc")
		oval(Vector3(k*.115,.081,.235),Vector3(.05,.01,.012),"#68361f",-k*.15)
		oval(Vector3(k*.169,-.081,.199),Vector3(.049,.024,.016),"#ee946b")
		for i in 3:
			oval(Vector3(k*(.135+i*.022),-.07-.012*(i%2),.23-i*.013),Vector3(.005,.005,.005),"#b45b32",0,5)
	oval(Vector3(0,-.066,.256),Vector3(.037,.028,.034),"#f29a64")
	for i in range(-4,4):
		var x:=i*.021
		var b:=x+.021
		line(Vector3(x,-.147+3*x*x,.232-x*x),Vector3(b,-.147+3*b*b,.232-b*b),.008,"#843729")

func curls() -> void:
	oval(Vector3(0,.115,-.074),Vector3(.322,.224,.267),"#69331e",0,14)
	# Tapered locks sweep around the crown and down to the nape.
	for row in 2:
		var count:=15 if row==0 else 10
		for i in count:
			var a:=TAU*(i+.33*row)/count
			var r:=.258-.092*row
			var h:=.066+.122*cos(a)+.022*sin(4*a) if row==0 else .233+.036*cos(a)
			var p:=Vector3(sin(a)*r,h,cos(a)*r-.031)
			var tone:String=["#72391e","#814222","#914d27","#6a321e"][(i+row)%4]
			oval(p,Vector3(.103,.109,.106),tone,.5*sin(a*3))
			var normal:=Vector3(sin(a),.40+row*.67,cos(a)).normalized()
			var tangent:=Vector3(cos(a),0,-sin(a))
			var up:=normal.cross(tangent)
			# A raised comma winding into each lock, including the back of the head.
			var left:=Vector3.ZERO
			var ridge:=Vector3.ZERO
			var right:=Vector3.ZERO
			for j in 11:
				var turn:=j*.46+.41*sin(i*3)
				var radial:=tangent*cos(turn)+up*sin(turn)
				var radius:=.076-.005*j
				var half_width:=.022-.001*j
				var top:=p+normal*sqrt(.112*.112-radius*radius)+radial*radius
				var inner:=p+normal*sqrt(.09*.09-pow(radius-half_width,2))+radial*(radius-half_width)
				var outer:=p+normal*sqrt(.10*.10-pow(radius+half_width,2))+radial*(radius+half_width)
				if j>0:
					var light:="#a35b2f" if i%2==0 else "#914821"
					tri(left,inner,ridge,tone)
					tri(ridge,inner,top,tone)
					tri(ridge,top,right,light)
					tri(right,top,outer,light)
				left=inner
				ridge=top
				right=outer
	for i in 9:
		var a:=(i-4)*.37
		oval(Vector3(.255*sin(a),-.051+.023*sin(i*4),-.241*cos(a)-.052),Vector3(.099,.112,.09),"#62301c",a)
	for i in 7:
		var a:=(i-3)*.42
		oval(Vector3(.254*sin(a),.115+.022*sin(i*3),-.26*cos(a)-.049),Vector3(.116,.12,.099),"#77391e" if i%2 else "#6c341e",a)
	oval(Vector3(-.055,.309,-.003),Vector3(.153,.084,.142),"#8c4825",.24)
	oval(Vector3(-.074,.211,.238),Vector3(.138,.072,.076),"#874222",.52)
	oval(Vector3(-.029,.251,.275),Vector3(.09,.023,.027),"#b26937",.48)

func vest() -> void:
	lathe(Vector3.ZERO,[Vector3(.31,0,0),Vector3(.322,.222,.17),Vector3(.44,.235,.18),Vector3(.576,.216,.153),Vector3(.627,.173,.125),Vector3(.65,0,0)],"#37623c",16)
	oval(Vector3(0,.659,0),Vector3(.105,.103,.106),SKIN)
	tri(Vector3(-.118,.632,.14),Vector3(.118,.632,.14),Vector3(0,.493,.191),"#fff0c9")
	for side in [-1,1]:
		var k:=float(side)
		line(Vector3(k*.128,.633,.128),Vector3(0,.487,.194),.012,"#eab244")
		oval(Vector3(k*.067,.612,.158),Vector3(.069,.034,.024),"#ffeec7",k*.47)
		line(Vector3(k*.076,.343,.173),Vector3(k*.151,.414,.144),.006,HONEY)
		oval(Vector3(k*.12,.408,.164),Vector3(.012,.029,.012),HONEY,k*.36)
		oval(Vector3(k*.151,.382,.144),Vector3(.011,.026,.012),HONEY,-k*1.24)
		for j in range(4):
			var a:=k*j*PI/8
			var b:=k*(j+1)*PI/8
			line(Vector3(.226*sin(a),.341,.176*cos(a)),Vector3(.226*sin(b),.341,.176*cos(b)),.009,HONEY)
	for i in 3:
		oval(Vector3(0,.37+.061*i,.185),Vector3(.021,.021,.014),HONEY)
	# Embroidered leaf motif on the back is visible when walking north.
	for k in [-1.0,1.0]:
		oval(Vector3(float(k)*.032,.502,-.182),Vector3(.022,.055,.01),HONEY,k*.66)

func limb(k:float) -> void:
	lathe(Vector3.ZERO,[Vector3(-.16,.071,.074),Vector3(-.09,.088,.091),Vector3(.004,.093,.092),Vector3(.044,.064,.061),Vector3(.055,0,0)],"#ffedc8")
	lathe(Vector3.ZERO,[Vector3(-.156,.078,.08),Vector3(-.146,.089,.088),Vector3(-.115,.087,.089),Vector3(-.111,.07,.07)],"#e7c492")
	oval(Vector3(0,-.187,0),Vector3(.056,.095,.064),SKIN)
	oval(Vector3(0,-.253,.021),Vector3(.065,.073,.067),SKIN)
	oval(Vector3(-.044*k,-.236,.064),Vector3(.029,.039,.037),"#ed9f69",k*.45)

func leg(k:float) -> void:
	lathe(Vector3.ZERO,[Vector3(-.232,.076,.08),Vector3(-.178,.097,.097),Vector3(-.083,.112,.12),Vector3(.042,.104,.104),Vector3(.076,0,0)],"#704126")
	lathe(Vector3.ZERO,[Vector3(-.232,.079,.084),Vector3(-.224,.1,.104),Vector3(-.183,.10,.103),Vector3(-.18,.09,.093)],"#975735")
	oval(Vector3(0,-.253,0),Vector3(.068,.102,.069),SKIN)
	foot(k,Vector3(0,-.318,.053))

func foot(k:float,p:Vector3) -> void:
	oval(p,Vector3(.105,.062,.145),SKIN)
	for j in 5:
		var r:=.031-.003*j
		oval(p+Vector3(k*(-.074+.04*j),-.029,.135-.005*j),Vector3(r,.029,r*1.32),"#f0a36c",0,6)
		oval(p+Vector3(k*(-.045+.023*j),.052,.063+.017*sin(j*4)),Vector3(.006,.011,.029),"#854628",-.41*k,6)

func piece(parent:Node3D,key:String,label:String,k:=1.0) -> void:
	if not library.has(key):
		st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match label:
			"Chest": vest()
			"ChestnutCurls": curls()
			"Face": face()
			"RolledSleeve": limb(k)
			"BareFoot": leg(k)
			"Toes": foot(k,Vector3.ZERO)
		st.index()
		st.generate_normals()
		var shape:=st.commit()
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.93
		shape.surface_set_material(0,mat)
		library[key]=shape
		st=null
	var part:=MeshInstance3D.new()
	part.name=label
	part.mesh=library[key]
	parent.add_child(part)

func head(parent:Node3D,at:Vector3) -> void:
	var node:=Node3D.new()
	node.name="FarmerHead"
	node.position=at
	parent.add_child(node)
	piece(node,"face","Face")
	piece(node,"hair","ChestnutCurls")

func bare_foot(parent:Node3D,at:Vector3,k:float) -> void:
	var node:=Node3D.new()
	node.name="BareFoot"
	node.position=at
	parent.add_child(node)
	piece(node,"foot"+str(k),"Toes",k)

func build(world:Node3D,parent:Node3D) -> Node3D:
	var model:Node3D=world.group(parent)
	model.name="HalflingFarmer"
	var body:Node3D=world.group(model)
	body.name="FarmerTorso"
	piece(body,"vest","Chest")
	head(body,Vector3(0,.929,0))
	for side in [-1,1]:
		var k:=float(side)
		var sleeve:Node3D=world.group(body,Vector3(k*.242,.574,0))
		sleeve.name="Sleeve%d" % side
		piece(sleeve,"arm"+str(side),"RolledSleeve",k)
		var hip:Node3D=world.group(model,Vector3(k*.115,.38,0))
		hip.name="Leg%d" % side
		piece(hip,"leg"+str(side),"BareFoot",k)
	return model
