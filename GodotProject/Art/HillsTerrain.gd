extends RefCounted

# A half-unit grid shared by rendering and walking. The south edge ends
# before the approach to the fields. No physics objects or per-frame raycasts.
const ORIGIN:=Vector2(-10,-9.5)
const STEP:=.5
const COLS:=45
const ROWS:=13
var heights:=PackedFloat32Array()

func build() -> ArrayMesh:
	var points:=PackedVector3Array()
	var coords:=PackedVector2Array()
	var indices:=PackedInt32Array()
	heights.clear()
	for z in ROWS:
		for x in COLS:
			var p:=ORIGIN+Vector2(x,z)*STEP
			var h:=0.0
			for peak in [Vector2(-6,-6),Vector2(1,-6.5),Vector2(8,-6)]:
				var offset:Vector2=(p-peak)/Vector2(4,2.5)
				h+=1.24*pow(maxf(0,1.0-offset.length_squared()),2)
			heights.append(h)
			points.append(Vector3(p.x,h,p.y))
			coords.append(p/38.0)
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
