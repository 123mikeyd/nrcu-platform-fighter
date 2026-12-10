extends RefCounted

static func surface_near(target,point:Vector3,radius:float)->bool:
 for node in target._visual_root.find_children("*","MeshInstance3D",true,false):
  if not node.is_visible_in_tree() or node.mesh==null:continue
  if target.character_id=="mephisto" and not "ApprovedGirl2" in str(node.get_path()):continue
  if target.character_id=="ggb" and node.name!="Gumy_Mascot":continue
  var baked:Mesh=node.bake_mesh_from_current_skeleton_pose() if node.skin!=null else node.mesh
  if baked==null:continue
  for surface in baked.get_surface_count():
   var arrays:Array=baked.surface_get_arrays(surface);var vs:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   for i in range(0,ids.size() if not ids.is_empty() else vs.size(),3):
    var a:Vector3=node.global_transform*vs[ids[i] if not ids.is_empty() else i]
    var b:Vector3=node.global_transform*vs[ids[i+1] if not ids.is_empty() else i+1]
    var c:Vector3=node.global_transform*vs[ids[i+2] if not ids.is_empty() else i+2]
    if point.x<minf(a.x,minf(b.x,c.x))-radius or point.x>maxf(a.x,maxf(b.x,c.x))+radius:continue
    if point.y<minf(a.y,minf(b.y,c.y))-radius or point.y>maxf(a.y,maxf(b.y,c.y))+radius:continue
    if point.z<minf(a.z,minf(b.z,c.z))-radius or point.z>maxf(a.z,maxf(b.z,c.z))+radius:continue
    var n:Vector3=(b-a).cross(c-a).normalized();var dist:float=(point-a).dot(n);var p:Vector3=point-n*dist
    if absf(dist)<=radius and (b-a).cross(p-a).dot(n)>=0 and (c-b).cross(p-b).dot(n)>=0 and (a-c).cross(p-c).dot(n)>=0:return true
    for e in [[a,b],[b,c],[c,a]]:
     if point.distance_to(Geometry3D.get_closest_point_to_segment(point,e[0],e[1]))<=radius:return true
 return false
