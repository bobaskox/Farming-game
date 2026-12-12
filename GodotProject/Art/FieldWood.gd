extends RefCounted

# One reusable, vertex-painted mesh per tool tier.
var cache: Dictionary={}
var surface: SurfaceTool

func triangle(a:Vector3,b:Vector3,c:Vector3,tone:String) -> void:
	surface.set_color(Color(tone))
	surface.set_normal((c-a).cross(b-a).normalized())
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

func section(a:Vector3,b:Vector3,r0:float,r1:float,cut:bool,roots:=false) -> void:
	var axis:=(b-a).normalized()
	var u:=axis.cross(Vector3.BACK if absf(axis.z)<.92 else Vector3.RIGHT).normalized()
	var v:=axis.cross(u)
	var count:=16 if roots else 8
	for i in count:
		var angle:=TAU*i/count
		var next:=TAU*(i+1)/count
		var d:=u*cos(angle)+v*sin(angle)
		var e:=u*cos(next)+v*sin(next)
		var p:=a+d*r0*(1.38 if roots and i%3==1 else 1.0)
		var q:=a+e*r0*(1.38 if roots and (i+1)%count%3==1 else 1.0)
		var r:=b+d*r1
		var s:=b+e*r1
		var bark:String=["#754328","#915432","#613924","#a1623c"][i%4]
		triangle(p,r,q,bark)
		triangle(q,r,s,bark)
		if not cut:
			triangle(b,s,r,"#915432")
			continue
		var radii:=[1.0,.87,.63,.54,.32,.24]
		for k in radii.size():
			var color:String=[bark,"#f1bd76","#ba7946","#e7a960","#bb7440","#d69150"][k]
			var inner:float=radii[k+1] if k+1<radii.size() else 0
			var x:Vector3=b+d*r1*radii[k]
			var y:Vector3=b+e*r1*radii[k]
			var z:=b+d*r1*inner
			triangle(z,y,x,color)
			if inner>0: triangle(z,b+e*r1*inner,y,color)

func model(tier:int) -> ArrayMesh:
	if cache.has(tier): return cache[tier]
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if tier==1:
		var fork:=Vector3(.04,.085,.025)
		section(fork,Vector3(-.32,.072,-.17),.077,.065,true)
		section(fork,Vector3(.30,.068,.23),.078,.055,true)
		section(fork,Vector3(.16,.15,-.13),.05,.036,false)
		section(Vector3(.16,.15,-.13),Vector3(.31,.17,-.18),.036,.025,true)
		section(Vector3(-.16,.08,-.08),Vector3(-.19,.166,.07),.034,.022,true)
	else:
		var radius:=.194 if tier==2 else .285
		var top:=Vector3(.02,.255 if tier==2 else .39,-.025)
		section(Vector3(0,-.013,0),top,radius*1.12,radius,true,true)
		for j in range(5):
			var a:=j*TAU/5.0+.2
			var out:=Vector3(cos(a),0,sin(a))
			section(out*radius*.73+Vector3.UP*radius*.42,out*radius*1.51,radius*.42,.023,false)
		section(top*.46+Vector3.RIGHT*radius*.76,top*.80+Vector3.RIGHT*radius*1.33,radius*.30,radius*.21,true)
	var result:=surface.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=1
	result.surface_set_material(0,mat)
	cache[tier]=result
	return result
