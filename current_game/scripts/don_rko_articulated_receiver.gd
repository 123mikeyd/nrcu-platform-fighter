extends "res://scripts/don_rko_native_receiver.gd"


var sk:Skeleton3D
var poses:Array=[]
var data:Dictionary
var bodies:Array=[]
var neck:int
var neck_offset:Vector3
var impact_origin:=Vector3.ZERO
var source_impact:=false
var max_seat:=0.0
var getup_from:Array=[]
var getup_transform:Transform3D
var getup_profile:Dictionary={}
var getup_floor_origin:=0.0
var displayed_poses:Array=[]
var displayed_transform:Transform3D
var displayed_sk_world:Transform3D
var displayed_root:=Vector3.ZERO
func remember_display():
 displayed_transform=visual.transform;displayed_sk_world=sk.global_transform;displayed_root=target.global_position
 displayed_poses.clear()
 for b in sk.get_bone_count():displayed_poses.append(sk.get_bone_pose(b))
func fitted_transform(a:Array)->Transform3D:
 return Transform3D(Basis(Quaternion(a[3],a[4],a[5],a[6])).scaled(Vector3(a[7],a[8],a[9])),Vector3(a[0],a[1],a[2]))
var getup_sk_world:Transform3D
var getup_origin:=Vector3.ZERO
func aligned_getup(t:float):
 if getup_from.is_empty():
  for b in sk.get_bone_count():getup_from.append(sk.get_bone_pose(b))
  getup_transform=visual.global_transform;getup_sk_world=sk.global_transform
  var hip:int=sk.find_bone("DEF-spine" if target.character_id=="mephisto" else ("mixamorig_Hips" if target.character_id=="turbofit" else "Hips"));var captured_hip:Vector3=sk.to_global(sk.get_bone_global_pose(hip).origin)
  getup_floor_origin=floor_y+float(getup_profile.skeleton_origin_y)-(world_start.basis*visual.to_local(sk.global_position)).y
  for b in sk.get_bone_count():sk.set_bone_pose(b,fitted_transform(getup_profile.frames[36].poses[b]))
  sk.force_update_all_bone_transforms()
  var source_hip:Vector3=visual.to_local(sk.to_global(sk.get_bone_global_pose(hip).origin))
  getup_origin=captured_hip-Basis(Vector3.UP,PI)*world_start.basis*source_hip;getup_origin.y=getup_floor_origin
  for b in sk.get_bone_count():sk.set_bone_pose(b,getup_from[b])
 var sample:float=clampf(t*30,0,getup_profile.frames.size()-1);var i:int=int(sample);var j:int=mini(i+1,getup_profile.frames.size()-1)
 var join:float=smoothstep(1.2,1.5,t)

 var yaw:float=PI*(1-smoothstep(2.9,3.65,t))
 var desired_world:=Transform3D(Basis(Vector3.UP,yaw)*world_start.basis,getup_origin)
 visual.global_transform=getup_transform.interpolate_with(desired_world,join)
 var from_space:Transform3D=sk.global_transform.affine_inverse()*getup_sk_world
 for b in sk.get_bone_count():
  var from:Transform3D=getup_from[b]
  if sk.get_bone_parent(b)<0:from=from_space*from
  var desired:Transform3D=fitted_transform(getup_profile.frames[i].poses[b]).interpolate_with(fitted_transform(getup_profile.frames[j].poses[b]),sample-i)
  sk.set_bone_pose(b,from.interpolate_with(desired,join))
 sk.force_update_all_bone_transforms()
 root_displacement=Vector3((visual.global_position.x-world_start.origin.x)*kit.direction,0,0)
func native_getup(t:float):



 if getup_from.is_empty():display(1.2-1.0/60.0)
 aligned_getup(t)
func bind_native(victim,owner_kit,id:int,point:Vector3):
 if victim.character_id=="mephisto":

  target=victim;kit=owner_kit;socket_id=id;contact=point;start_time=kit.elapsed
  visual=target._visual_root.get_node("MephistoVisual/ApprovedGirl2")
  original=visual.transform;world_start=visual.global_transform;floor_y=target.global_position.y
  for p in visual.find_children("*","AnimationPlayer",true,false):
   players.append([p,p.assigned_animation,p.current_animation_position if not p.assigned_animation.is_empty() else 0.0,p.is_playing()]);p.pause()
  process_priority=100
 else:super.bind_native(victim,owner_kit,id,point)
 sk=visual.find_children("*","Skeleton3D",true,false)[0]
 for b in sk.get_bone_count():poses.append(sk.get_bone_pose(b))
 neck=sk.find_bone("DEF-spine.004" if target.character_id=="mephisto" else ("mixamorig_Neck" if target.character_id=="turbofit" else "neck"))
 neck_offset=sk.to_global(sk.get_bone_global_pose(neck).origin)-point
 data=preload("res://scripts/rko_source_cache.gd").document("res://assets/rko_receiving/source_rotations.json")
 var getup_path:String="res://assets/rko_receiving/"+target.character_id+"_getup.json"
 if FileAccess.file_exists(getup_path):
  getup_profile=preload("res://scripts/rko_source_cache.gd").document(getup_path)
  assert(getup_profile.bones.size()==sk.get_bone_count())
  for b in sk.get_bone_count():assert(getup_profile.bones[b]==sk.get_bone_name(b))
 for node in visual.find_children("*","MeshInstance3D",true,false):
  if node.mesh and node.skin and node.is_visible_in_tree():bodies.append(node)
func quat(a:Array)->Quaternion:return Quaternion(a[0],a[1],a[2],a[3])
func attach_girl_roots(weight:float):


 for prefix in ["DEF-thigh","DEF-pelvis","DEF-breast","DEF-shoulder","DEF-upper_arm"]:
  for side in [".L",".R"]:
   var b:int=sk.find_bone(prefix+side)
   var anchor:int=sk.find_bone("DEF-spine")
   if prefix in ["DEF-breast","DEF-shoulder"]:anchor=sk.find_bone("DEF-spine.003")
   elif prefix=="DEF-upper_arm":anchor=sk.find_bone("DEF-shoulder"+side)
   var desired:Vector3=sk.get_bone_global_pose(anchor)*sk.get_bone_global_rest(anchor).affine_inverse()*sk.get_bone_global_rest(b).origin
   sk.set_bone_pose_position(b,poses[b].origin.lerp(desired,weight));sk.force_update_all_bone_transforms()
func display(t:float):
 if restored or not is_instance_valid(target) or not is_instance_valid(sk):return
 if target.character_id=="bobo":

  var view=target._visual_root.get_node_or_null("BoboVisual")
  if is_instance_valid(view) and view.get("contact")!=null:view.contact.clear()

 sk.clear_bones_global_pose_override()
 if not getup_profile.is_empty() and t>=1.2:
  native_getup(t);remember_display();return
 var sample:float=clampf(t*30,0,data.frames.size()-1)
 var i:=int(sample);var j:=mini(i+1,data.frames.size()-1);var f:float=sample-i
 var entry:float=smoothstep(start_time,start_time+.12,t)
 var release:float=smoothstep(2.85,3.65,t)
 var rotations:Dictionary={}
 for b in sk.get_bone_count():
  var name:String=sk.get_bone_name(b);var q:=Quaternion.IDENTITY
  if target.character_id=="turbofit":
   name=name.trim_prefix("mixamorig_")
   name={"Spine":"Spine02","Spine1":"Spine01","Spine2":"Spine","Neck":"neck"}.get(name,name)
  if target.character_id=="mephisto":
   var mapped:Dictionary={"DEF-spine":"Hips","DEF-spine.001":"Spine02","DEF-spine.002":"Spine01","DEF-spine.003":"Spine","DEF-spine.004":"neck","DEF-spine.005":"Head"}
   for side in ["L","R"]:
    var prefix:String="Left" if side=="L" else "Right"
    for item in [["thigh","UpLeg"],["shin","Leg"],["foot","Foot"],["toe","ToeBase"],["shoulder","Shoulder"],["upper_arm","Arm"],["forearm","ForeArm"],["hand","Hand"]]:
     mapped["DEF-"+item[0]+"."+side]=prefix+item[1]
     mapped["DEF-"+item[0]+"."+side+".001"]=prefix+item[1]
    mapped["DEF-pelvis."+side]="Hips";mapped["DEF-breast."+side]="Spine"
   name=mapped.get(name,"")
  if data.frames[i].rotations.has(name):
   q=quat(data.frames[i].rotations[name]).slerp(quat(data.frames[j].rotations[name]),f)
   rotations[b]=q*sk.get_bone_global_rest(b).basis.get_rotation_quaternion()
  else:
   var parent:int=sk.get_bone_parent(b)
   rotations[b]=(rotations[parent] if parent>=0 else Quaternion.IDENTITY)*poses[b].basis.get_rotation_quaternion()
 for b in sk.get_bone_count():
  var parent:int=sk.get_bone_parent(b);var q:Quaternion=rotations[b]
  if parent>=0:q=rotations[parent].inverse()*q
  q=poses[b].basis.get_rotation_quaternion().slerp(q,entry).slerp(poses[b].basis.get_rotation_quaternion(),release)


  sk.set_bone_pose_position(b,poses[b].origin)
  sk.set_bone_pose_scale(b,poses[b].basis.get_scale())
  sk.set_bone_pose_rotation(b,q)
 sk.force_update_all_bone_transforms()
 if target.character_id=="mephisto":attach_girl_roots(entry*(1-release))
 var angle:float=lerpf(data.frames[i].angle,data.frames[j].angle,f)*entry*(1-release)
 visual.global_transform=Transform3D(Basis(Vector3.BACK,angle*kit.direction)*world_start.basis,world_start.origin)
 if t<1.0 or not source_impact:
  var view=kit.actor._visual_root.get_node("DonPiedroVisual")
  var socket:Vector3=view.to_global(kit.position_at(kit.clip("rko"),socket_id,minf(kit.elapsed,kit.impact_time())))
  var current:Vector3=sk.to_global(sk.get_bone_global_pose(neck).origin)
  visual.global_position+=socket+neck_offset-current
  impact_origin=visual.global_position
  if t>=1.0:source_impact=true
 else:

  visual.global_position=impact_origin


 visual.global_position=visual.global_position.lerp(Vector3(impact_origin.x,visual.get_parent().to_global(original.origin).y,world_start.origin.z),release)


 var seat_weight:float=smoothstep(.78,1.0,t)
 if seat_weight>0:
  var low:=INF
  for node in bodies:
   var mesh:Mesh=node.bake_mesh_from_current_skeleton_pose()
   for surface in mesh.get_surface_count():
    var vertices:PackedVector3Array=node.global_transform*mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
    for p in vertices:low=minf(low,p.y)
  if is_finite(low):
   var seat:float=(floor_y+.015-low)*seat_weight
   max_seat=maxf(max_seat,absf(seat));visual.global_position.y+=seat
 root_displacement=Vector3((visual.global_position.x-world_start.origin.x)*kit.direction,0,0)
 remember_display()
func restore():
 if restored:return
 var bridge:bool=is_instance_valid(target) and is_instance_valid(kit) and target.caught_by==kit and target.controls_enabled and target.stocks>0 and kit.elapsed<3.65
 var shown:Transform3D=displayed_transform if not displayed_poses.is_empty() else original
 var current:Array=displayed_poses.duplicate()
 if is_instance_valid(sk):
  for b in sk.get_bone_count():sk.set_bone_pose(b,poses[b])
 super.restore()
 if bridge and is_instance_valid(sk):
  var handoff=preload("res://scripts/don_rko_pose_handoff.gd").new()
  target.add_child(handoff);handoff.bind(target,visual,sk,shown,original,current,displayed_sk_world,displayed_root)
