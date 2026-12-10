extends RefCounted


static func apply(c, moves):
 if not moves or not moves.move in ["DreamPalm","MoonArc","LowGleam"]:return
 if not moves.playable or moves.playable.airborne:return
 var sk:Skeleton3D=c.skeleton
 var girl=c.view.girl_point("neck")-c.view.girl_point("Hips")
 var low=sk.find_bone("DEF-spine")
 var mid=sk.find_bone("DEF-spine.001")
 var chest=sk.find_bone("DEF-spine.003")
 var neck=sk.find_bone("DEF-spine.004")
 var world=[]
 for i in sk.get_bone_count():world.append(sk.global_transform*sk.get_bone_global_pose(i))
 var torso:Vector3=world[neck].origin-world[low].origin

 var desired=atan2(girl.x,girl.y)
 var current=atan2(torso.x,torso.y)
 var end=float(moves.playable.DATA[moves.move].end)
 var envelope=smoothstep(0.0,.16,moves.elapsed)*(1.0-smoothstep(end-.18,end,moves.elapsed))
 var angle=clampf(wrapf(desired-current,-PI,PI),deg_to_rad(-38),deg_to_rad(38))*envelope
 var original=world.duplicate()

 for stage in [[low,.55],[mid,.30],[chest,.15]]:
  var pivot:Vector3=world[stage[0]].origin
  var rot=Basis(Vector3.FORWARD,angle*stage[1])
  for i in world.size():
   var name=sk.get_bone_name(i)
   var include=stage[0]==low or original[i].origin.y>=original[stage[0]].origin.y-.00001

   if name.contains("arm") or name.contains("hand") or name.begins_with("finger_"):include=true
   if not include:continue
   world[i]=Transform3D(rot*world[i].basis,pivot+rot*(world[i].origin-pivot))

 var head_rotation=Basis(Vector3.FORWARD,-angle*.75)
 var neck_pivot:Vector3=world[neck].origin
 for i in world.size():
  if sk.get_bone_name(i) in ["DEF-spine.004","DEF-spine.005","DEF-spine.006"]:
   world[i]=Transform3D(head_rotation*world[i].basis,neck_pivot+head_rotation*(world[i].origin-neck_pivot))
 var inv=sk.global_transform.affine_inverse()
 for i in world.size():sk.set_bone_global_pose_override(i,inv*world[i],1.0,true)
 sk.force_update_all_bone_transforms()
