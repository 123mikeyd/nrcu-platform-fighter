extends RefCounted


const DATA=preload("res://assets/mephisto_four/guardian_b.tres")
static func apply(c,moves):
 if not moves or moves.move!="DreamPalm" or not moves.playable or moves.playable.airborne:return
 var four=moves.playable.four
 if not four:return
 var t:float=moves.elapsed
 var end:float=moves.playable.DATA.DreamPalm.end
 var weight=smoothstep(0.0,.12,t)*(1.0-smoothstep(end-.12,end,t))
 if weight<=0:return
 var poses=DATA.get_meta("poses")
 var names=DATA.get_meta("names")
 var clock=clampf((t+.6)*60.0,0.0,poses.size()-1)
 var lo=int(clock);var hi=mini(lo+1,poses.size()-1);var u=clock-lo
 var sk:Skeleton3D=c.skeleton
 var anchor:Transform3D=four.guardian_anchor
 anchor.origin+=moves.actor.global_position-four.guardian_actor_origin+Vector3(0,0,-.35)
 var to_local=sk.global_transform.affine_inverse()*anchor

 var baseline=[]
 for name in names:
  var id=sk.find_bone(name)
  if id<0:return
  baseline.append(sk.get_bone_global_pose(id))
 for i in names.size():
  var a:Transform3D=poses[lo][i];var b:Transform3D=poses[hi][i]
  var pose=Transform3D(Basis(a.basis.x.lerp(b.basis.x,u),a.basis.y.lerp(b.basis.y,u),a.basis.z.lerp(b.basis.z,u)),a.origin.lerp(b.origin,u))
  sk.set_bone_global_pose_override(sk.find_bone(names[i]),baseline[i].interpolate_with(to_local*pose,weight),1.0,true)
 sk.force_update_all_bone_transforms()
