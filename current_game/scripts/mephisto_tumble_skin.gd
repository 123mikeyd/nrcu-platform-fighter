extends RefCounted
# Tumble-only weight correction for the native 72-bone woman: same vertices, indices, bind
# matrices and materials. The production mesh is restored the moment the tumble ends, so
# idle, attacks and every approved pose keep the original skin.
static var _weights=null
static func apply(view,on:bool)->void:
 for mesh in view.native_model.find_children("*","MeshInstance3D",true,false):
  if on:
   if not mesh.has_meta("tumble_skin"):
    var original=mesh.mesh
    if original==null or original.get_surface_count()!=1:continue
    if _weights==null:_weights=JSON.parse_string(FileAccess.get_file_as_string("res://assets/audition/native_skin_weights.json"))
    var arrays=original.surface_get_arrays(0)
    if _weights.bones.size()!=arrays[Mesh.ARRAY_BONES].size() or _weights.weights.size()!=arrays[Mesh.ARRAY_WEIGHTS].size():
     push_error("Tumble skin: binding shape mismatch");continue
    arrays[Mesh.ARRAY_BONES]=PackedInt32Array(_weights.bones)
    arrays[Mesh.ARRAY_WEIGHTS]=PackedFloat32Array(_weights.weights)
    var rebuilt=ArrayMesh.new()
    rebuilt.add_surface_from_arrays(original.surface_get_primitive_type(0),arrays,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
    rebuilt.surface_set_material(0,original.surface_get_material(0))
    mesh.set_meta("tumble_skin_original",original);mesh.set_meta("tumble_skin",rebuilt)
   if mesh.mesh!=mesh.get_meta("tumble_skin"):mesh.mesh=mesh.get_meta("tumble_skin")
  elif mesh.has_meta("tumble_skin_original") and mesh.mesh!=mesh.get_meta("tumble_skin_original"):
   mesh.mesh=mesh.get_meta("tumble_skin_original")
