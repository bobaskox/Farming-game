extends RefCounted
# Optional imported decoration layer. No gameplay or collision state.
const ROLES := ["tree","rock","grass","flower"]
const DIRECTORY := "res://Art/Kenney/nature/"
const TINTS := [Color(1.0,1.05,.94),Color(1.0,1.0,1.0),Color(1.28,.88,.57),Color(1.06,1.09,1.18)]
var scenes: Dictionary={}
var bounds: Dictionary={}
var seasonal_materials: Dictionary={}
var placed_counts: Dictionary={}

func configure(shared: Dictionary={}) -> void:
	if not shared.is_empty():
		scenes=shared.scenes
		bounds=shared.bounds
		return
	for role in ROLES:
		var path: String=DIRECTORY+role+"/model.glb"
		if not ResourceLoader.exists(path,"PackedScene"): continue
		var scene: PackedScene=load(path)
		if scene==null: continue
		var sample: Node=scene.instantiate()
		if not sample is Node3D:
			sample.free()
			continue
		var boxes: Array[AABB]=[]
		collect_bounds(sample,Transform3D.IDENTITY,boxes)
		sample.free()
		if boxes.is_empty(): continue
		var combined: AABB=boxes[0]
		for box in boxes: combined=combined.merge(box)
		if combined.size.x<=.001 or combined.size.y<=.001 or combined.size.z<=.001: continue
		scenes[role]=scene
		bounds[role]=combined

func shared_assets() -> Dictionary:
	return {"scenes":scenes,"bounds":bounds}

func collect_bounds(node: Node, parent_transform: Transform3D, boxes: Array[AABB]) -> void:
	var local_transform: Transform3D=parent_transform
	if node is Node3D: local_transform=parent_transform*node.transform
	if node is MeshInstance3D and node.mesh!=null: boxes.append(local_transform*node.mesh.get_aabb())
	for child in node.get_children(): collect_bounds(child,local_transform,boxes)

func apply_materials(node: Node,role: String) -> void:
	if node is MeshInstance3D:
		if node.mesh!=null:
			for i in range(node.mesh.get_surface_count()):
				var original: Material=node.get_active_material(i)
				if original is StandardMaterial3D and role in ["tree","grass"]:
					var key: String=role+":"+str(original.get_instance_id())
					if not seasonal_materials.has(key):
						var tint: StandardMaterial3D=original.duplicate()
						seasonal_materials[key]={"material":tint,"base":original.albedo_color}
					node.set_surface_override_material(i,seasonal_materials[key].material)
		if role!="tree": node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children(): apply_materials(child,role)

func season(value: int) -> void:
	for record in seasonal_materials.values():
		record.material.albedo_color=record.base*TINTS[clampi(value,0,3)]

# Fit within the original visual footprint, with the bottom exactly on the ground.
func place(parent: Node3D,role: String,at: Vector3,max_width: float,max_height: float,angle: float=0.0) -> Node3D:
	if not scenes.has(role): return null
	var box: AABB=bounds[role]
	var factor: float=minf(max_width/maxf(box.size.x,box.size.z),max_height/box.size.y)
	var holder:=Node3D.new()
	holder.name="Kenney_"+role
	parent.add_child(holder)
	holder.position=at
	holder.rotation.y=angle
	var fitted:=Node3D.new()
	holder.add_child(fitted)
	fitted.scale=Vector3.ONE*factor
	var origin:=Node3D.new()
	fitted.add_child(origin)
	origin.position=-Vector3(box.get_center().x,box.position.y,box.get_center().z)
	var instance: Node3D=scenes[role].instantiate()
	origin.add_child(instance)
	apply_materials(instance,role)
	placed_counts[role]=int(placed_counts.get(role,0))+1
	return holder
