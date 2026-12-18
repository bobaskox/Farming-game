extends RefCounted

# A half-unit grid shared by rendering and walking. The south edge ends
# before the approach to the fields. No physics objects or per-frame raycasts.
const Paint=preload("res://Art/Painterly.gd")
const ORIGIN:=Vector2(-10,-9.5)
const STEP:=.5
const COLS:=45
const ROWS:=13
var heights:=PackedFloat32Array()

# Different run lengths on either side of the crest, with a curved ridge line.
static func rise(delta:Vector2,west:float,east:float,depth:float,bend:float) -> float:
	var x:=delta.x/(west if delta.x<0 else east)
	var z:=(delta.y+bend*x*(1.0-.45*x))/depth
	return pow(maxf(0,1.0-x*x-z*z),2)

static func landscape(p:Vector2) -> float:
	# A broad western shoulder, the high central summit and a narrow eastern spur.
	var h:=1.22*rise(p-Vector2(-6.5,-6),3.5,5.5,2.4,.85)
	h+=1.80*rise(p-Vector2(1,-6.5),4.6,3.8,3.0,-.55)
	h+=1.49*rise(p-Vector2(8.5,-6.5),4.8,3.4,2.65,1.05)
	h+=.56*rise(p-Vector2(5,-5.5),2.6,2.8,1.8,-.4)
	return h*smoothstep(-9.5,-9.0,p.y)*(1.0-smoothstep(-4.0,-3.5,p.y))

func build() -> ArrayMesh:
	var points:=PackedVector3Array()
	var coords:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	heights.clear()
	for z in ROWS:
		for x in COLS:
			var p:=ORIGIN+Vector2(x,z)*STEP
			var h:=landscape(p)
			heights.append(h)
			points.append(Vector3(p.x,h,p.y))
			coords.append(p/38.0)
			colors.append(Paint.meadow_tint(p))
			if x<COLS-1 and z<ROWS-1:
				var i:=z*COLS+x
				indices.append_array(PackedInt32Array([i,i+1,i+COLS,i+COLS+1,i+COLS,i+1]))
	var normals:=PackedVector3Array()
	for i in points.size():
		var dx:=heights[i+1]-heights[i-1] if i%COLS!=0 and i%COLS!=COLS-1 else 0.0
		var dz:=heights[i+COLS]-heights[i-COLS] if i>=COLS and i<points.size()-COLS else 0.0
		normals.append(Vector3(-dx,2*STEP,-dz).normalized())
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=coords
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

func height(p: Vector2) -> float:
	var cell:=(p-ORIGIN)/STEP
	if cell.x<0 or cell.y<0 or cell.x>=COLS-1 or cell.y>=ROWS-1: return 0
	var base:=cell.floor()
	var i:=int(base.y)*COLS+int(base.x)
	var t:=cell-base
	# Match the diagonal in the index buffer, including the downhill half.
	if t.x+t.y<=1:
		return heights[i]*(1-t.x-t.y)+heights[i+1]*t.x+heights[i+COLS]*t.y
	return heights[i+COLS+1]*(t.x+t.y-1)+heights[i+1]*(1-t.y)+heights[i+COLS]*(1-t.x)
