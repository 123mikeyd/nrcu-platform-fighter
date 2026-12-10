extends Node3D


var target
var kit
var visual:Node3D
var original:Transform3D
var world_start:Transform3D
var contact:Vector3
var start_time:float
var socket_id:int
var restored:=false
var don_view
var old_manual:=false
var players:Array=[]
var snapshots:Array=[]
var floor_y:float
var impact_transform:Transform3D
var impacted:=false
var root_displacement:=Vector3.ZERO
func bind_native(victim,owner_kit,id:int,point:Vector3):
 target=victim;kit=owner_kit;socket_id=id;contact=point;start_time=kit.elapsed
 visual=target._visual_root;original=visual.transform;world_start=visual.global_transform;floor_y=target.global_position.y
 don_view=visual.get_node_or_null("DonPiedroVisual")
 if don_view:
  old_manual=don_view.manual_review;don_view.manual_review=true
 for p in visual.find_children("*","AnimationPlayer",true,false):
  players.append([p,p.assigned_animation,p.current_animation_position if not p.assigned_animation.is_empty() else 0.0,p.is_playing()]);p.pause()

 process_priority=100
func root_at(_t:float)->Vector3:return root_displacement
func display(t:float):
 if restored or not is_instance_valid(target):return
 var release:float=smoothstep(1.45,2.25,t)
 var angle:float=PI*.5*smoothstep(start_time,1.0,t)*kit.direction
 var rot:=Basis(Vector3.BACK,angle)
 var view=kit.actor._visual_root.get_node("DonPiedroVisual")
 var d:Dictionary=kit.clip("rko")
 var source_start:Vector3=view.to_global(kit.position_at(d,socket_id,start_time))
 var source_now:Vector3=view.to_global(kit.position_at(d,socket_id,minf(t,1.0)))
 var shift:Vector3=source_now-contact
 visual.global_transform=Transform3D(rot*world_start.basis,contact+shift+rot*(world_start.origin-contact))
 if t>=1.0:
  if not impacted:impact_transform=visual.global_transform;impacted=true
  visual.global_transform=impact_transform.interpolate_with(world_start,release)


 root_displacement=Vector3((visual.global_position.x-world_start.origin.x)*kit.direction,0,0)
func _process(_delta:float):
 if is_instance_valid(kit) and target.caught_by==kit:
  display(kit.receiver_clock(kit.elapsed) if kit.has_method("receiver_clock") else kit.elapsed)
func restore():
 if restored:return
 restored=true
 if is_instance_valid(visual):visual.transform=original;visual.show()
 if is_instance_valid(don_view):don_view.manual_review=old_manual
 for row in players:
  if is_instance_valid(row[0]) and not str(row[1]).is_empty():
   row[0].play(row[1]);row[0].seek(row[2],true)
   if not row[3]:row[0].pause()
func _exit_tree():restore()
