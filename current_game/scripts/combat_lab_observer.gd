extends RefCounted
## Observer-only taps. No collision predicate, timing or result is changed.
static func publish(actor, data:Dictionary)->void:
 if not actor.has_meta("combat_lab_observer"):return # ordinary matches have no observer
 var observer=actor.get_meta("combat_lab_observer")
 if is_instance_valid(observer):observer.record_damage(actor,data)
static func capsule(actor,move:String,a:Vector3,b:Vector3,radius:float)->void:
 publish(actor,{"move":move,"kind":"capsule","a":a,"b":b,"radius":radius})
static func origin_sphere(actor,radius:float)->void:
 publish(actor,{"move":"torpedo","kind":"origin_sphere","center":actor.global_position,"radius":radius})
static func hull(actor,q:PhysicsShapeQueryParameters3D)->void:
 publish(actor,{"move":"uppercut","kind":"planar_hull","points":q.shape.points.duplicate(),"transform":q.transform,"margin":q.margin})
