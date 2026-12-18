extends RefCounted

# Cozy Low Poly × Stylized Fantasy. Static colour and silhouette detail, no
# screen-space effects, time uniforms, exported textures or extra lights.
const Paint=preload("res://Art/Painterly.gd")
static var foliage: ArrayMesh
static var water: ArrayMesh
static var canvas: ImageTexture

static func canopy() -> ArrayMesh:
	if foliage: return foliage
	# Staggered latitudes give a broken outline and flat, leaf-sized planes.
	var source:=SphereMesh.new()
	source.radial_segments=10
	source.rings=5
	var faces:=source.get_faces()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for p in faces:
		var v:=p.rotated(Vector3.UP,p.y*1.35)
		v*=1.0+.077*sin(v.x*12+v.z*7)*cos(v.y*9)
		# Continuous local projection for the soft brush texture on faceted crowns.
		st.set_uv(Vector2(v.x+v.z*.35,v.y+v.z*.27)+Vector2(.5,.5))
		st.set_color(Paint.crown_tint(v))
		st.add_vertex(v)
	st.generate_normals()
	foliage=st.commit()
	return foliage

static func striped_canvas() -> ImageTexture:
	if not canvas: canvas=ImageTexture.create_from_image(canvas_image())
	return canvas

static func canvas_image() -> Image:
	var image:=Image.create_empty(144,32,false,Image.FORMAT_RGBA8)
	for x in 144:
		var tint:=Color("#63844b") if (x/16)%2==0 else Color("#ffedba")
		var fold:=.89+.11*sin(PI*(x%16+.5)/16)
		for y in 32:
			var hem:=.86 if y==1 or y==30 else 1.0
			image.set_pixel(x,y,Color(tint.r*fold*hem,tint.g*fold*hem,tint.b*fold*hem))
	image.generate_mipmaps()
	return image

static func pool_vertex(st:SurfaceTool,p:Vector2,tint:Color) -> void:
	st.set_normal(Vector3.UP)
	st.set_color(tint)
	st.add_vertex(Vector3(p.x,.10+.060*sqrt(maxf(0,1-p.length_squared())),p.y))

static func pool() -> ArrayMesh:
	if water: return water
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random:=RandomNumberGenerator.new()
	random.seed=4295
	# A curved waterline and horizontal, broken reflections in one surface.
	for ring in 9:
		for i in 32:
			var a:=Vector2.from_angle(i*TAU/32)
			var b:=Vector2.from_angle((i+1)*TAU/32)
			var inner:=ring/9.0
			var outer:=(ring+1)/9.0
			var tint:=Color("#16848a").lerp(Color("#49c5ac"),outer*.75)
			tint=tint.lerp(Color("#135963"),maxf(0,-a.y)*outer*.83)
			tint=tint.lightened(random.randf_range(0,.12))
			var p:=a*inner
			var q:=a*outer
			var r:=b*outer
			pool_vertex(st,p,tint)
			pool_vertex(st,q,tint)
			pool_vertex(st,r,tint)
			if ring>0:
				pool_vertex(st,p,tint.darkened(.055))
				pool_vertex(st,r,tint.darkened(.055))
				pool_vertex(st,b*inner,tint.darkened(.055))
	for i in 42:
		var p:=Vector2(random.randf_range(-.83,.83),random.randf_range(-.78,.78))
		if p.length()>.84: continue
		var tint:=Color("#ffe6a1") if i%7==0 else Color("#96e4cc")
		var w:=random.randf_range(.022,.078)
		for d in [Vector2(-w,0),Vector2(w,-.006),Vector2(.0,.015)]:
			st.set_color(tint)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x+d.x,.105+.06*sqrt(1-p.length_squared()),p.y+d.y))
	water=st.commit()
	return water
