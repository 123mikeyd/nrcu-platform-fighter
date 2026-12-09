extends "res://scripts/don_rko_native_receiver.gd"


var bee
var body:MeshInstance3D
var wings:Array=[]
var wing_poses:Array=[]
var center_local:=Vector3.ZERO
var impact_center:=Vector3.ZERO
var separated:=false
func bind_native(victim,owner_kit,id:int,point:Vector3):
 super.bind_native(victim,owner_kit,id,point)
 bee=visual.get_node("GGBVisual");body=bee.meshes[0]
 center_local=visual.to_local(body.to_global(body.mesh.get_aabb().get_center()))
 for w in bee.wings:wings.append(w);wing_poses.append(w.transform)
func display(t:float):
 if restored or not is_instance_valid(target) or not is_instance_valid(body):return
 var fall:float=smoothstep(start_time,1.0,t)
 var righting:float=smoothstep(1.55,2.65,t)
 var hover:float=smoothstep(2.5,3.65,t)
 var angle:float=PI*.5*fall*(1-righting)*kit.direction
 var basis:=Basis(Vector3.BACK,angle)*world_start.basis
 if not separated:
  var view=kit.actor._visual_root.get_node("DonPiedroVisual")
  var socket:Vector3=view.to_global(kit.position_at(kit.clip("rko"),socket_id,minf(kit.elapsed,kit.impact_time())))
  visual.global_transform=Transform3D(basis,socket+Basis(Vector3.BACK,angle)*(world_start.origin-contact))
  impact_center=visual.to_global(center_local)
  if t>=1.0:separated=true
 else:visual.global_transform=Transform3D(basis,impact_center-basis*center_local)
 var fold:float=smoothstep(start_time,.95,t)*(1-smoothstep(1.65,2.65,t))
 for i in wings.size():
  var side:float=-1.0 if i==0 else 1.0
  wings[i].rotation.z=lerpf(side*(.38+.30*sin(bee.phase)),side*1.05,fold)
  wings[i].rotation.y=-side*1.25*fold
 var low:=INF
 for s in body.mesh.get_surface_count():
  var vertices:PackedVector3Array=body.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
  for p in vertices:low=minf(low,body.to_global(p).y)
 visual.global_position.y+=(floor_y+.015-low)*smoothstep(.75,1.0,t)*(1-hover)
 visual.global_position.y=lerpf(visual.global_position.y,target.to_global(original.origin).y,hover)
 root_displacement=Vector3((visual.global_position.x-world_start.origin.x)*kit.direction,0,0)
func restore():
 if restored:return
 for i in wings.size():
  if is_instance_valid(wings[i]):wings[i].transform=wing_poses[i]
 super.restore()
