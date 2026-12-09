extends RefCounted


const HALF_DEPTH=.05
static func point(p:Vector3)->Vector3:return Vector3(p.x,p.y,0)
static func sector(origin:Vector3,direction:Vector3,reach:float,min_dot:float)->PhysicsShapeQueryParameters3D:


 var forward=Vector2(direction.x,direction.y).normalized()
 var angle=acos(clampf(min_dot,-1,1))
 var vertices=PackedVector3Array([Vector3(0,0,-HALF_DEPTH),Vector3(0,0,HALF_DEPTH)])
 for i in range(33):
  var v=forward.rotated(lerpf(-angle,angle,float(i)/32))*reach
  vertices.append(Vector3(v.x,v.y,-HALF_DEPTH));vertices.append(Vector3(v.x,v.y,HALF_DEPTH))
 var hull=ConvexPolygonShape3D.new();hull.points=vertices
 var q=PhysicsShapeQueryParameters3D.new();q.shape=hull;q.transform=Transform3D(Basis.IDENTITY,point(origin));q.collision_mask=4;q.margin=0
 return q
static func closest(p:Vector3,a:Vector3,b:Vector3)->Vector3:
 var q=Geometry3D.get_closest_point_to_segment(point(p),point(a),point(b))
 q.z=p.z
 return q
static func closest_pair(a:Vector3,b:Vector3,c:Vector3,d:Vector3)->PackedVector3Array:
 return Geometry3D.get_closest_points_between_segments(point(a),point(b),point(c),point(d))
static func project_query(q:PhysicsShapeQueryParameters3D)->void:
 var original=q.shape;var xf=q.transform
 if original is SphereShape3D:
  var sphere=SphereShape3D.new();sphere.radius=original.radius*maxf(xf.basis.x.length(),maxf(xf.basis.y.length(),xf.basis.z.length()))
  q.shape=sphere;q.transform=Transform3D(Basis.IDENTITY,point(xf.origin));return
 if original is CapsuleShape3D:
  var half=maxf(0,original.height*.5-original.radius)
  var a=point(xf*Vector3(0,-half,0));var b=point(xf*Vector3(0,half,0));var delta=b-a
  var capsule=CapsuleShape3D.new();capsule.radius=original.radius*maxf(xf.basis.x.length(),xf.basis.z.length());capsule.height=delta.length()+2*capsule.radius
  q.shape=capsule;q.transform=Transform3D(Basis.IDENTITY if delta.length_squared()<.00000001 else Basis(Quaternion(Vector3.UP,delta.normalized())),(a+b)*.5);return
 var vertices:PackedVector3Array
 if original is ConvexPolygonShape3D:vertices=original.points
 elif original is BoxShape3D:
  for x in [-1,1]:
   for y in [-1,1]:
    for z in [-1,1]:vertices.append(original.size*.5*Vector3(x,y,z))
 else:
  var debug=original.get_debug_mesh()
  if debug.get_surface_count()==0:return
  vertices=debug.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var planar=PackedVector2Array()
 for v in vertices:
  var world=xf*v;planar.append(Vector2(world.x,world.y))
 var outline=Geometry2D.convex_hull(planar);var points=PackedVector3Array();var origin=point(xf.origin)
 for p in outline:
  points.append(Vector3(p.x-origin.x,p.y-origin.y,-HALF_DEPTH));points.append(Vector3(p.x-origin.x,p.y-origin.y,HALF_DEPTH))
 var hull=ConvexPolygonShape3D.new();hull.points=points;q.shape=hull;q.transform=Transform3D(Basis.IDENTITY,origin)


static func publish_native_capsule(c,radius:float,height:float,xf:Transform3D)->void:
 var native:Array=c.get_meta('native_receiving_capsule',[])
 if native.is_empty():native=[CapsuleShape3D.new(),xf]
 native[0].radius=radius;native[0].height=height;native[1]=xf
 c.set_meta('native_receiving_capsule',native)
 project_native_capsule(c,native)
static func project_native_capsule(c,native:Array)->void:
 var shape:CapsuleShape3D=native[0];var xf:Transform3D=native[1]
 var key:Array=[shape.get_instance_id(),shape.radius,shape.height,xf]
 var cached:Array=c.get_meta('derived_receiving_capsule',[])
 if cached.is_empty() or cached[0]!=key:
  var q=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=xf
  project_query(q)
  cached=[key,q.shape.radius,q.shape.height,q.transform]
  c.set_meta('derived_receiving_capsule',cached)
 if not c.shape is CapsuleShape3D:c.shape=CapsuleShape3D.new()
 if c.shape.radius!=cached[1]:c.shape.radius=cached[1]
 if c.shape.height!=cached[2]:c.shape.height=cached[2]
 if c.global_transform!=cached[3]:c.global_transform=cached[3];c.force_update_transform()
static func project_receiver(pilot)->void:

 if pilot==null or not is_instance_valid(pilot.body):return
 if not pilot.body.has_meta('hurtbox_actor'):return
 for c in pilot.shapes:
  var native:Array=c.get_meta('native_receiving_capsule',[])
  if not native.is_empty():
   project_native_capsule(c,native)
   continue

  var q=PhysicsShapeQueryParameters3D.new();q.shape=c.shape;q.transform=c.global_transform
  project_query(q)
  if c.shape is CapsuleShape3D and q.shape is CapsuleShape3D:
   c.shape.radius=q.shape.radius;c.shape.height=q.shape.height
  else:c.shape=q.shape
  c.global_transform=q.transform;c.force_update_transform()
 pilot.body.force_update_transform()
static func copy_query(q):
 var c=PhysicsShapeQueryParameters3D.new();c.shape=q.shape;c.transform=q.transform;c.collision_mask=q.collision_mask;c.exclude=q.exclude;c.margin=q.margin;c.motion=q.motion;c.collide_with_areas=q.collide_with_areas;c.collide_with_bodies=q.collide_with_bodies
 return c
static func copy_ray(q:PhysicsRayQueryParameters3D)->PhysicsRayQueryParameters3D:
 var c=PhysicsRayQueryParameters3D.create(q.from,q.to,q.collision_mask,q.exclude)
 c.collide_with_areas=q.collide_with_areas;c.collide_with_bodies=q.collide_with_bodies;c.hit_back_faces=q.hit_back_faces;c.hit_from_inside=q.hit_from_inside
 return c
static func ray(space,q:PhysicsRayQueryParameters3D)->Dictionary:
 if not q.has_meta('native_ray'):return space.intersect_ray(q)
 var native=q.get_meta('native_ray')
 var terrain=space.intersect_ray(native)
 var damage_query=copy_ray(q);damage_query.collision_mask=q.collision_mask & 4
 var damage=space.intersect_ray(damage_query)
 if terrain.is_empty():return damage
 if damage.is_empty():return terrain
 var terrain_fraction=native.from.distance_to(terrain.position)/maxf(.000001,native.from.distance_to(native.to))
 var damage_fraction=q.from.distance_to(damage.position)/maxf(.000001,q.from.distance_to(q.to))
 return terrain if terrain_fraction<=damage_fraction else damage
static func prepare(source,q):
 q.set_meta('planar_source',source)
 if q is PhysicsRayQueryParameters3D:
  if not q.has_meta('native_ray'):
   var native=copy_ray(q);native.collision_mask=q.collision_mask & 3
   var excluded=native.exclude
   for f in source.get_tree().get_nodes_in_group('fighters'):
    var pilot=f.get_node_or_null('BodyHurtboxes')
    if pilot:excluded.append(f.get_rid());excluded.append(pilot.body.get_rid())
   native.exclude=excluded;q.set_meta('native_ray',native)
  q.from=point(q.from);q.to=point(q.to)
  return
 if q.shape==null:return # Existing callers also use prepare solely to sync receivers.
 if not q.has_meta('native_terrain'):
  q.set_meta('native_terrain',copy_query(q))
  q.set_meta('combat_origin',point(q.transform.origin))
  var excluded=q.exclude.duplicate()
  for f in source.get_tree().get_nodes_in_group('fighters'):
   var pilot=f.get_node_or_null('BodyHurtboxes')
   if pilot:
    excluded.append(f.get_rid());excluded.append(pilot.body.get_rid())
  q.set_meta('terrain_excluded',excluded)
 project_query(q)
static func terrain_query(q):
 var original=copy_query(q.get_meta('native_terrain'))
 original.transform.origin+=q.transform.origin-q.get_meta('combat_origin')
 original.motion=q.motion;original.exclude=q.get_meta('terrain_excluded');original.collision_mask=original.collision_mask & 3
 return original
static func damage_query(q):
 var damage=copy_query(q);damage.collision_mask=q.collision_mask & 4
 project_query(damage)
 return damage
static func intersect(space,q,maximum=32)->Array:
 if not q.has_meta('native_terrain') and q.has_meta('planar_source'):prepare(q.get_meta('planar_source'),q)
 if not q.has_meta('native_terrain'):return space.intersect_shape(q,maximum)

 var terrain=space.intersect_shape(terrain_query(q),maximum)
 var damage=space.intersect_shape(damage_query(q),maximum)
 terrain.append_array(damage);return terrain
static func cast(space,q)->PackedFloat32Array:
 if not q.has_meta('native_terrain'):return space.cast_motion(q)
 var terrain=space.cast_motion(terrain_query(q));var damage=space.cast_motion(damage_query(q))
 return terrain if terrain[0]<=damage[0] else damage
