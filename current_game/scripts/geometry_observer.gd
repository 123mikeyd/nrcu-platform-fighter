extends RefCounted
static func dump(v)->Array:
 var results:Array=[]
 var dest:String=OS.get_environment("REVIEW_OUT")+"/geometry";DirAccess.make_dir_recursive_absolute(dest)
 for node in v._visual_root.find_children("*","MeshInstance3D",true,false):
  if not node.is_visible_in_tree() or node.mesh==null:continue
  if v.character_id=="mephisto" and not "ApprovedGirl2" in str(node.get_path()):continue
  if v.character_id=="ggb" and node.name!="Gumy_Mascot":continue
  var baked:Mesh=node.bake_mesh_from_current_skeleton_pose() if node.skin!=null else node.mesh
  if baked==null:continue
  for surface in baked.get_surface_count():
   var arrays:Array=baked.surface_get_arrays(surface);var vs:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   var world:=PackedVector3Array()
   if v.character_id=="don_piedro":
    var h=v.get_node("BodyHurtboxes")
    if vs.size()!=h.view.data.original_vertex_ids.size():continue
    for j in vs.size():world.append(h.vertex(int(h.view.data.original_vertex_ids[j])))
   else:
    for p in vs:world.append(node.global_transform*p)
   var path:String=dest+"/"+v.character_id+"_"+str(v.facing)+"_"+str(Time.get_ticks_usec())
   var f:=FileAccess.open(path+".vertices.bin",FileAccess.WRITE);f.store_buffer(world.to_byte_array());f.close()
   f=FileAccess.open(path+".indices.bin",FileAccess.WRITE);f.store_buffer(ids.to_byte_array());f.close()
   results.append({"path":path,"node":str(node.get_path()),"vertices":world.size(),"indices":ids.size()})
 return results
