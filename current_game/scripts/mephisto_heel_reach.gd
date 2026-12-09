extends RefCounted


static func apply(v,t:float,direction:float):
 var weight=smoothstep(.10,.35,t)*(1.0-smoothstep(.53,.86,t))
 if weight<=0:return
 var sk=v.native_skeleton
 var names=["DEF-thigh.R","DEF-thigh.R.001","DEF-shin.R","DEF-shin.R.001","DEF-foot.R","DEF-toe.R"]
 var ids=[];var poses=[]
 for name in names:
  var id=sk.find_bone(name)
  if id<0:return
  ids.append(id);poses.append(sk.global_transform*sk.get_bone_global_pose(id))
 var hip:Vector3=poses[0].origin;var knee:Vector3=poses[2].origin;var ankle:Vector3=poses[4].origin

 var goal=ankle+Vector3(direction*.16*weight,0,0)
 var l1=hip.distance_to(knee);var l2=knee.distance_to(ankle)
 var axis=(goal-hip).normalized();var distance=minf(goal.distance_to(hip),l1+l2-.0001)
 goal=hip+axis*distance
 var along=(l1*l1-l2*l2+distance*distance)/(2.0*distance)
 var pole=(knee-hip)-axis*(knee-hip).dot(axis)
 if pole.length()<.0001:return
 var new_knee=hip+axis*along+pole.normalized()*sqrt(maxf(0,l1*l1-along*along))
 var q1=Basis(Quaternion((knee-hip).normalized(),(new_knee-hip).normalized()))
 var q2=Basis(Quaternion((ankle-knee).normalized(),(goal-new_knee).normalized()))
 var inverse=sk.global_transform.affine_inverse()
 for i in ids.size():
  var p:Transform3D=poses[i]
  if i<2:p=Transform3D(q1*p.basis,hip+q1*(p.origin-hip))
  elif i<4:p=Transform3D(q2*p.basis,new_knee+q2*(p.origin-knee))
  else:p.origin+=goal-ankle
  sk.set_bone_global_pose_override(ids[i],inverse*p,1,true)
 sk.force_update_all_bone_transforms()
