extends Node3D
const HURT=preload("res://scripts/body_hurtboxes.gd")
var source
var direction:=1.0
const SPEED := 3.0
const TURN_RATE := 0.65
var heading:=Vector3.ZERO
var lifetime:=4.0
var target_lock
var radius:=.60
var damage:=8.0
var fx
var done:=false
func _ready():
 add_to_group("don_trial_projectiles")
 fx=preload("res://scripts/don_trial_energy.gd").new();add_child(fx)
func _physics_process(delta:float):
 if not is_instance_valid(source) or source.stocks<=0 or not source.controls_enabled:queue_free();return
 lifetime-=delta
 if lifetime<=0:queue_free();return
 var shape:=SphereShape3D.new();shape.radius=radius
 if heading==Vector3.ZERO:heading=Vector3(direction,0,0)
 if not is_instance_valid(target_lock):
  var nearest:float=12.0
  for candidate in get_tree().get_nodes_in_group("fighters"):
   if source.can_hit(candidate):
    var offset:Vector3=candidate.global_position+Vector3.UP*.8-global_position
    if offset.dot(heading)>0 and offset.length()<nearest:nearest=offset.length();target_lock=candidate
 if is_instance_valid(target_lock) and source.can_hit(target_lock):
  var wanted:Vector3=(target_lock.global_position+Vector3.UP*.8-global_position).normalized()
  var angle:float=heading.angle_to(wanted)
  if angle>.00001:heading=heading.slerp(wanted,minf(1.0,TURN_RATE*delta/angle)).normalized()
 var distance:float=SPEED*delta
 for step in maxi(1,ceili(distance/.1)):
  var end:Vector3=global_position+heading*distance/maxi(1,ceili(distance/.1))
  var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,end);q.collision_mask=7;q.margin=0;HURT.prepare(source,q)
  var hits:Array=get_world_3d().direct_space_state.intersect_shape(q,64)
  for hit in hits:
   var target=HURT.resolve(hit.collider)
   if not target.is_in_group("fighters"):queue_free();return
  for hit in hits:
   var target=HURT.resolve(hit.collider)
   if source.can_hit(target):
    hit.position=end;HURT.deliver(target,damage,Vector3(direction,.35,0).normalized(),4.5,hit,source)
    source.don_selected_kit.trial_events.append({"event":"spirit_hit","tick":Engine.get_physics_frames(),"damage":damage,"point":end})
    queue_free();return
  global_position=end
 fx.display(global_position,radius,lifetime)
