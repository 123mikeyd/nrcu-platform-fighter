extends "res://scripts/rko_simple_sweep.gd"

var topology:Dictionary={}
var vat_base_cache:Dictionary={}
func materialize(mesh:Dictionary)->Dictionary:
 if mesh.has("v"):return mesh
 var arrays:Array=mesh.baked.surface_get_arrays(mesh.surface)
 mesh.v=mesh.xf*arrays[Mesh.ARRAY_VERTEX]
 var key:String=mesh.topology_key
 if not topology.has(key):
  var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
  if ids.is_empty():
   for i in mesh.v.size():ids.append(i)
  topology[key]=ids
 mesh.i=topology[key]
 return mesh
func vat_snapshot(target)->Dictionary:
 var h=target.get_node("BodyHurtboxes");h.sync()
 if h.entry_weight>0 or h.receiving_vat()!=null:return super.snapshot(target)
 for layer in h.layers+h.tumble_layers:
  if layer.return_yaw!=0:return super.snapshot(target)
 var id:int=target.get_instance_id();var key:Array=h.base_pose_key
 var points:PackedVector3Array
 if vat_base_cache.has(id) and vat_base_cache[id].key==key:points=vat_base_cache[id].points
 else:
  var frames:Array=[]
  for prepared in [h.prepared_a,h.prepared_b,h.prepared_ready]:
   frames.append([h.fit_bytes.slice(prepared[0],prepared[0]+8192*12).to_vector3_array(),h.fit_bytes.slice(prepared[1],prepared[1]+8192*12).to_vector3_array(),prepared[2]])
  points.resize(8192)
  var a0:PackedVector3Array=frames[0][0];var a1:PackedVector3Array=frames[0][1];var af:float=frames[0][2]
  var b0:PackedVector3Array=frames[1][0];var b1:PackedVector3Array=frames[1][1];var bf:float=frames[1][2]
  var c0:PackedVector3Array=frames[2][0];var c1:PackedVector3Array=frames[2][1];var cf:float=frames[2][2]
  var blend:float=h.fit_fraction;var ready:float=h.fit_return
  for i in 8192:
   points[i]=a0[i].lerp(a1[i],af).lerp(b0[i].lerp(b1[i],bf),blend).lerp(c0[i].lerp(c1[i],cf),ready)
  vat_base_cache[id]={"key":key.duplicate(),"points":points}
 points=points.duplicate()
 for layer in h.layers+h.tumble_layers:
  var a:PackedVector3Array=layer.points_a;var b:PackedVector3Array=layer.points_b
  var fraction:float=layer.fraction;var weight:float=layer.weight
  for i in 8192:points[i]=points[i].lerp(a[i].lerp(b[i],fraction),weight)
 var vertices:=PackedVector3Array()
 for index in h.view.data.original_vertex_ids:vertices.append(points[int(index)])
 vertices=h.view.global_transform*vertices
 return {"native_vat":{"v":vertices,"i":PackedInt32Array(h.view.data.indices)}}
func snapshot(target)->Dictionary:
 if target.character_id=="don_piedro":return vat_snapshot(target)
 var result:Dictionary={}
 for node in target._visual_root.find_children("*","MeshInstance3D",true,false):
  if not node.is_visible_in_tree() or node.mesh==null:continue
  if target.character_id=="mephisto" and not "ApprovedGirl2" in str(node.get_path()):continue
  if target.character_id=="ggb" and node.name!="Gumy_Mascot":continue
  var baked:Mesh=node.bake_mesh_from_current_skeleton_pose() if node.skin!=null else node.mesh
  if baked==null:continue
  var bound:AABB=node.global_transform*baked.get_aabb()
  for surface in baked.get_surface_count():
   var key:String=str(node.mesh.get_instance_id())+":"+str(surface)



   result[str(node.get_path())+":"+str(surface)]={"baked":baked,"surface":surface,"xf":node.global_transform,"topology_key":key,"bound":bound}
 return result
