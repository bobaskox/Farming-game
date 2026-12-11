# Run only in isolated, headless Blender with auto-execution disabled.
import bpy,sys
dest=sys.argv[sys.argv.index("--")+1]
assert any(o.type=="MESH" for o in bpy.context.scene.objects), "Missing mesh"
assert any(o.type=="ARMATURE" for o in bpy.context.scene.objects), "Missing armature"
# All action clips, not only the active clip. Older packs use action datablocks.
kwargs=dict(filepath=dest,export_format="GLB",export_animations=True,export_skins=True,export_yup=True)
props=bpy.ops.export_scene.gltf.get_rna_type().properties
if "export_animation_mode" in props: kwargs["export_animation_mode"]="ACTIONS"
if "export_nla_strips" in props: kwargs["export_nla_strips"]=True
if "export_all_influences" in props: kwargs["export_all_influences"]=False
bpy.ops.export_scene.gltf(**kwargs)
