extends RefCounted
# RKO-only gameplay-plane contact for the two rear-facing skinned receivers.
# Their authored body surfaces overlap the hand in X/Y, but decorative Z depth
# makes the old 3-D point query miss. Never enlarge their shared hurtboxes.
const BODY_NAMES={"teknium":"Teknium_Master_Mesh","witcheer":"char1"}
static func eligible(actor,target,direction:float)->bool:
 return is_instance_valid(target) and BODY_NAMES.has(target.character_id) and target.facing*direction>0 and (target.global_position.x-actor.global_position.x)*direction>0 and absf(target.global_position.z-actor.global_position.z)<=.035
static var cached_tick:int=-1
static var cached_bodies:Dictionary={}
static func body_triangles(target)->Dictionary:
 var tick:int=Engine.get_physics_frames()
 if tick!=cached_tick:cached_tick=tick;cached_bodies.clear()
 var id:int=target.get_instance_id()
 if cached_bodies.has(id):return cached_bodies[id]
 var result:Dictionary={"triangles":[],"bounds":Rect2(),"has_bounds":false}
 for node in target._visual_root.find_children("*","MeshInstance3D",true,false):
  if node.name!=BODY_NAMES[target.character_id] or not node.is_visible_in_tree() or node.mesh==null:continue
  var mesh:Mesh=node.bake_mesh_from_current_skeleton_pose() if node.skin!=null else node.mesh
  if mesh==null:continue
  for surface in mesh.get_surface_count():
   var arrays:Array=mesh.surface_get_arrays(surface);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   var projected:=PackedVector2Array()
   for vertex in vertices:
    var v:Vector3=node.global_transform*vertex;var p:=Vector2(v.x,v.y);projected.append(p)
    if not result.has_bounds:result.bounds=Rect2(p,Vector2.ZERO);result.has_bounds=true
    else:result.bounds=result.bounds.expand(p)
   for i in range(0,indices.size() if not indices.is_empty() else vertices.size(),3):
    var triangle:=PackedVector2Array()
    for j in 3:triangle.append(projected[indices[i+j] if not indices.is_empty() else i+j])
    var bounds:=Rect2(triangle[0],Vector2.ZERO).expand(triangle[1]).expand(triangle[2])
    result.triangles.append({"vertices":triangle,"bounds":bounds})
 cached_bodies[id]=result
 return result
static func surface_near(actor,target,point:Vector3,radius:float,direction:float)->bool:
 if not eligible(actor,target,direction) or (point.x-actor.global_position.x)*direction<0:return false
 var from:=Vector3(actor.global_position.x,point.y,actor.global_position.z)
 var to:=Vector3(target.global_position.x,point.y,target.global_position.z)
 var ray:=PhysicsRayQueryParameters3D.create(from,to,1,[actor.get_rid(),target.get_rid()])
 if not actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return false
 var p:=Vector2(point.x,point.y);var body:Dictionary=body_triangles(target)
 if not body.has_bounds or not body.bounds.grow(radius).has_point(p):return false
 for entry in body.triangles:
  if not entry.bounds.grow(radius).has_point(p):continue
  var triangle:PackedVector2Array=entry.vertices
  if Geometry2D.is_point_in_polygon(p,triangle):return true
  for j in 3:
   if p.distance_to(Geometry2D.get_closest_point_to_segment(p,triangle[j],triangle[(j+1)%3]))<=radius:return true
 return false
