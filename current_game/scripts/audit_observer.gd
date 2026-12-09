extends RefCounted
static func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
static func pose(v)->Dictionary:
 var r:Dictionary={"id":v.character_id,"facing":v.facing,"position":vec(v.global_position),"skeletons":[],"nodes":[]}
 for s in v._visual_root.find_children("*","Skeleton3D",true,false):
  if not s.is_visible_in_tree():continue
  var b:Dictionary={}
  for i in s.get_bone_count():
   var t:Transform3D=s.global_transform*s.get_bone_global_pose(i)
   b[s.get_bone_name(i)]={"p":vec(t.origin),"x":vec(t.basis.x),"y":vec(t.basis.y),"z":vec(t.basis.z)}
  r.skeletons.append({"path":str(s.get_path()),"bones":b})
 for n in v._visual_root.find_children("*","Node3D",true,false):
  if not n.is_visible_in_tree():continue
  if n is MeshInstance3D or str(n.name).ends_with("Visual"):
   r.nodes.append({"path":str(n.get_path()),"p":vec(n.global_position),"x":vec(n.global_basis.x),"y":vec(n.global_basis.y),"z":vec(n.global_basis.z)})
 if v.character_id=="don_piedro":
  var h=v.get_node("BodyHurtboxes")
  r.vat_landmarks={"anterior_id":2315,"posterior_id":3406,"anterior":vec(h.vertex(2315)),"posterior":vec(h.vertex(3406))}
 if OS.get_environment("GEOMETRY")=="1":r.geometry=geometry(v)
 return r
static func geometry(v)->Array:return preload("res://scripts/geometry_observer.gd").dump(v)
