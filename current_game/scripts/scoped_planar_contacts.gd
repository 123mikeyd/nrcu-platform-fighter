extends RefCounted


const HURT=preload("res://scripts/body_hurtboxes.gd")
const PLANAR=preload("res://scripts/native_planar_projection.gd")
static func sample(actor,query:PhysicsShapeQueryParameters3D,maximum:=32)->Array:
 HURT.prepare(actor,query)
 var points=PackedVector2Array()
 for vertex in query.shape.points:
  var world:Vector3=query.transform*vertex
  points.append(Vector2(world.x,world.y))
 var strike=ConvexPolygonShape2D.new();strike.points=Geometry2D.convex_hull(points)
 var contacts:Array=[]
 for fighter in actor.get_tree().get_nodes_in_group("fighters"):
  if not actor.can_hit(fighter):continue
  var pilot=fighter.get_node_or_null("BodyHurtboxes")
  if not pilot:
   # No fitted hurtboxes (Fleety): use the movement capsule, as every other attack does. Without this he cannot be hit here.
   var whole=_capsule_contact(strike,fighter,query)
   if not whole.is_empty():contacts.append(whole)
   continue
  if pilot.body.get_rid() in query.exclude or not (pilot.body.collision_layer & query.collision_mask):continue
  for owner_id in pilot.body.get_shape_owners():
   var native=pilot.body.shape_owner_get_owner(owner_id)
   if not native is CollisionShape3D or native.disabled:continue
   var receiver=PhysicsShapeQueryParameters3D.new();receiver.shape=native.shape;receiver.transform=native.global_transform
   PLANAR.project_query(receiver)
   if not receiver.shape is CapsuleShape3D:continue
   var capsule=CapsuleShape2D.new()

   capsule.radius=receiver.shape.radius+query.margin
   capsule.height=receiver.shape.height+2*query.margin
   var axis:Vector3=receiver.transform.basis.y
   var origin:Vector3=receiver.transform.origin
   var xf=Transform2D(atan2(axis.y,axis.x)-PI/2,Vector2(origin.x,origin.y))
   var witness=strike.collide_and_get_contacts(Transform2D.IDENTITY,capsule,xf)
   if witness.is_empty():continue
   var point:Vector2=witness[0]
   contacts.append({"collider":pilot.body,"shape":pilot.body.shape_owner_get_shape_index(owner_id,0),"position":Vector3(point.x,point.y,0)})
   break
  if contacts.size()>=maximum:break
 return contacts

static func _capsule_contact(strike:ConvexPolygonShape2D,fighter,query:PhysicsShapeQueryParameters3D)->Dictionary:
 if fighter.get_rid() in query.exclude or not (fighter.collision_layer & query.collision_mask):return {}
 for index in fighter.get_child_count():
  var node=fighter.get_child(index)
  if not node is CollisionShape3D or node.disabled or not node.shape is CapsuleShape3D:continue
  var capsule=CapsuleShape2D.new();capsule.radius=node.shape.radius+query.margin;capsule.height=node.shape.height+2*query.margin
  var at:Vector3=node.global_position
  var witness=strike.collide_and_get_contacts(Transform2D.IDENTITY,capsule,Transform2D(0.0,Vector2(at.x,at.y)))
  if witness.is_empty():return {}
  return {"collider":fighter,"shape":0,"position":Vector3(witness[0].x,witness[0].y,0)}
 return {}
