extends SceneTree
# Export the actual in-game animal builders, without loading gameplay or saves.
const World = preload("res://FarmWorld3D.gd")

class PreviewFarm extends Node:
	var day: int = 1
	var pig_data: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("_export")

func duplicate_surface(source: Mesh, override_material: Material) -> Mesh:
	var result := source.duplicate() as Mesh
	if override_material != null:
		if result is PrimitiveMesh:
			result.material = override_material
		elif result is ArrayMesh:
			for i in range(result.get_surface_count()):
				result.surface_set_material(i, override_material)
	return result

func add_mesh(parent: Node3D, source: Mesh, mat: Material, pose: Transform3D) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = duplicate_surface(source, mat)
	parent.add_child(instance)
	instance.transform = pose

func clone_visible(source: Node3D, parent: Node3D, is_root: bool = false) -> void:
	if not source.visible:
		return
	var clone := Node3D.new()
	clone.name = source.name
	parent.add_child(clone)
	clone.transform = source.transform
	if is_root:
		clone.position = Vector3.ZERO
	if source is MeshInstance3D and source.mesh != null:
		add_mesh(clone, source.mesh, source.material_override, Transform3D.IDENTITY)
	elif source is MultiMeshInstance3D and source.multimesh != null:
		var multi: MultiMesh = source.multimesh
		for i in range(multi.instance_count):
			add_mesh(clone, multi.mesh, source.material_override, multi.get_instance_transform(i))
	for child in source.get_children():
		if child is Node3D:
			clone_visible(child, clone)

func write_model(folder: String, slug: String, model: Node3D) -> bool:
	var scene := Node3D.new()
	scene.name = slug
	root.add_child(scene)
	clone_visible(model, scene, true)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var error := doc.append_from_scene(scene, state)
	if error == OK:
		error = doc.write_to_filesystem(state, folder.path_join(slug + ".glb"))
	scene.free()
	if error != OK:
		push_error("ORIGINAL_EXPORT_FAILED " + slug + " " + str(error))
		return false
	print("ORIGINAL_EXPORT ", slug)
	return true

func _export() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Specify absolute output directory")
		quit(1)
		return
	var folder := args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var farm := PreviewFarm.new()
	root.add_child(farm)
	farm.pig_data = [{"coat":0,"special_ania":true},{"coat":0},{"coat":1},{"coat":2},{"coat":3}]
	var world := World.new()
	world.farm = farm
	root.add_child(world)
	# Exact primitive geometry from FarmWorld3D.setup(), without building a farm.
	world.sphere_mesh = SphereMesh.new()
	world.sphere_mesh.radius = .5
	world.sphere_mesh.height = 1
	world.sphere_mesh.radial_segments = 16
	world.sphere_mesh.rings = 9
	world.box_mesh = BoxMesh.new()
	world.box_mesh.size = Vector3.ONE
	world.cylinder_mesh = CylinderMesh.new()
	world.cylinder_mesh.top_radius = .5
	world.cylinder_mesh.bottom_radius = .5
	world.cylinder_mesh.height = 1
	world.cylinder_mesh.radial_segments = 20
	world.cylinder_mesh.rings = 1
	world.cone_mesh = CylinderMesh.new()
	world.cone_mesh.top_radius = .04
	world.cone_mesh.bottom_radius = .5
	world.cone_mesh.height = 1
	world.cone_mesh.radial_segments = 10
	world.cone_mesh.rings = 1
	var models: Dictionary = {}
	for i in range(5):
		models[["ania","pig-pink","pig-beige","pig-grey","pig-spotted"][i]] = world.build_pig(i).root
	world.build_chicken(0)
	world.build_chicken(1)
	models["hen-cream"] = world.chickens[0]
	models["hen-brown"] = world.chickens[1]
	world.build_rooster()
	models["rooster"] = world.rooster_models[0].root
	models["chick"] = world.build_chick()
	models["cow"] = world.build_cow_model({"id":1,"male":false}).root
	models["bull"] = world.build_cow_model({"id":2,"male":true}).root
	models["ewe"] = world.build_sheep_model({"id":3,"male":false}).root
	models["ram"] = world.build_sheep_model({"id":4,"male":true}).root
	for slug in models:
		if not write_model(folder, slug, models[slug]):
			quit(1)
			return
	print("GREENHILL_ORIGINALS_EXPORT PASS ", models.size())
	quit(0)
