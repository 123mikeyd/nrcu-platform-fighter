extends RefCounted


var idle=[]
var entry=[]
var refs={}
var names=[]
var ids={}
var mode=""
func begin(v,kind:String,seed:Array,bone_names:Array,reference:Dictionary):
 mode=kind;entry=seed.duplicate();names=bone_names;refs=reference
 for i in v.native_skeleton.get_bone_count():ids[v.native_skeleton.get_bone_name(i)]=i
 v.native_skeleton.clear_bones_global_pose_override()
 v.pose_frame(704,v.actor().facing);v.show_native_girl(v.actor().facing)
 v.native_pose("Idle",0);v.ground_native_idle();idle=v.locomotion_snapshot()
func ref_pose(key:String,n:String)->Transform3D:return refs[key][names.find(n)]
func foot_pair(poses:Array,side:String)->Array:return [poses[ids["DEF-foot."+side]],poses[ids["DEF-toe."+side]]]
func ref_pair(v,key:String,side:String)->Array:
 return [v.native_skeleton.global_transform*ref_pose(key,"DEF-foot."+side),v.native_skeleton.global_transform*ref_pose(key,"DEF-toe."+side)]
func mix_pair(a:Array,b:Array,u:float,lift:float=0.0)->Array:
 var result=[]
 for i in 2:
  var p:Transform3D=a[i].interpolate_with(b[i],smoothstep(0,1,u));p.origin.y+=sin(clampf(u,0,1)*PI)*lift;result.append(p)
 return result
func flat_pair(base:Array,heading:Array,at:Vector3,anchor_toe:bool)->Array:
 var from:Vector3=base[1].origin-base[0].origin;from.y=0
 var to:Vector3=heading[1].origin-heading[0].origin;to.y=0
 var turn=Basis.IDENTITY
 if from.length()>.001 and to.length()>.001:turn=Basis(Quaternion(from.normalized(),to.normalized()))
 var pivot:Vector3=base[1].origin if anchor_toe else base[0].origin
 var result=[]
 for p in base:result.append(Transform3D(turn*p.basis,at+turn*(p.origin-pivot)))
 return result
func yaw_between(base:Array,heading:Array)->float:
 var a:Vector3=base[1].origin-base[0].origin;a.y=0
 var b:Vector3=heading[1].origin-heading[0].origin;b.y=0
 return a.signed_angle_to(b,Vector3.UP)
func unwrap_yaw(angle:float,previous:float)->float:
 while angle>previous+PI:angle-=TAU
 while angle<previous-PI:angle+=TAU
 return angle
func turned_pair(base:Array,yaw:float)->Array:
 var q=Basis(Vector3.UP,yaw);var result=[]
 for p in base:result.append(Transform3D(q*p.basis,base[1].origin+q*(p.origin-base[1].origin)))
 return result
func apply(v,t:float):
 var sk=v.native_skeleton;var xf=sk.global_transform;var inverse=xf.affine_inverse()
 var raw=[];var stand=[]
 for i in sk.get_bone_count():raw.append(xf*sk.get_bone_global_pose(i));stand.append(xf*idle[i])
 var recovery=.9 if mode=="heel" else 1.85
 var settled=1.4866667 if mode=="heel" else 3.2
 if t>=recovery:
  var u=smoothstep(recovery,settled,t)
  for i in names.size():raw[ids[names[i]]]=(xf*refs["recover"][i]).interpolate_with(stand[ids[names[i]]],u)
 elif mode=="axe" and t<.16:
  for i in raw.size():raw[i]=(xf*entry[i]).interpolate_with(raw[i],smoothstep(0,.16,t))
 var left=foot_pair(raw,"L");var right=foot_pair(raw,"R")
 var limb_lengths={}
 for side in ["L","R"]:
  var chain=[]
  for n in ["thigh","shin","foot"]:chain.append(ids["DEF-"+n+"."+side])
  var lengths=[]
  for j in 2:
   var length:float=stand[chain[j]].origin.distance_to(stand[chain[j+1]].origin)
   lengths.append(length)
  limb_lengths[side]=lengths
 var il=foot_pair(stand,"L");var ir=foot_pair(stand,"R")
 var targets={}
 var support="L" if mode=="heel" else "R"
 var root_delta=Vector3.ZERO
 var hip:Vector3=stand[ids["DEF-spine"]].origin
 if mode=="heel":
  var a=yaw_between(il,ref_pair(v,"turn","L"))
  var b=unwrap_yaw(yaw_between(il,ref_pair(v,"strike","L")),a)
  var c=unwrap_yaw(yaw_between(il,ref_pair(v,"pivot","L")),b)
  var yaw=lerpf(0,a,smoothstep(0,.24,t)) if t<.24 else (lerpf(a,b,smoothstep(.24,.425,t)) if t<.425 else lerpf(b,c,smoothstep(.425,.84,t)))
  var left_pivot=turned_pair(il,yaw)
  var ref_l=ref_pair(v,"pivot","L")
  var late_left=flat_pair(il,ref_l,il[1].origin,true)
  var ref_r=ref_pair(v,"recover","R")
  var landing_origin:Vector3=ref_r[0].origin;landing_origin.y=ir[0].origin.y
  var landing=flat_pair(ir,ref_r,landing_origin,false)
  if t<.84:targets.L=left_pivot
  elif t<.96:targets.L=late_left
  elif t<1.17:targets.L=mix_pair(late_left,il,(t-.96)/.21,.055)
  else:targets.L=il
  if t<.20:
   var chamber=ref_pair(v,"chamber","R")

   for i in 2:chamber[i].origin.x+=v.actor().facing*.16*smoothstep(.10,.35,.20)
   targets.R=mix_pair(ir,chamber,t/.20,.04)
  elif t<.78:targets.R=right
  elif t<.9:targets.R=mix_pair(right,landing,(t-.78)/.12)
  elif t<1.20:targets.R=landing
  elif t<1.46:targets.R=mix_pair(landing,ir,(t-1.20)/.26,.075)
  else:targets.R=ir
  var left_shift:Vector3=(il[0].origin-hip)*.5;left_shift.y=0
  var right_shift:Vector3=(landing[0].origin-hip)*.4;right_shift.y=0
  if t<.24:root_delta=left_shift*smoothstep(0,.24,t)
  elif t<.84:root_delta=left_shift
  elif t<1.02:root_delta=left_shift.lerp(right_shift,smoothstep(.84,1.02,t))
  elif t<1.14:root_delta=right_shift
  else:root_delta=right_shift*(1-smoothstep(1.14,1.44,t))
  if t>=.9 and t<1.14:support="R"
 else:
  var pivot_yaw=yaw_between(ir,ref_pair(v,"recover","R"))*smoothstep(.25,1.1,t)
  var pivot=turned_pair(ir,pivot_yaw)
  var chamber=ref_pair(v,"chamber","L")
  var ref_l=ref_pair(v,"landing","L")
  var landing_origin:Vector3=ref_l[0].origin;landing_origin.y=il[0].origin.y
  var landing=flat_pair(il,ref_l,landing_origin,false)
  if t<.3:targets.L=il
  elif t<.95:targets.L=mix_pair(il,chamber,(t-.3)/.65,.16)
  elif t<1.65:targets.L=left
  elif t<1.85:targets.L=mix_pair(left,landing,(t-1.65)/.2)
  elif t<2.45:targets.L=landing
  elif t<2.9:targets.L=mix_pair(landing,il,(t-2.45)/.45,.075)
  else:targets.L=il
  if t<1.85:targets.R=pivot
  elif t<2.0:targets.R=flat_pair(ir,ref_pair(v,"recover","R"),ir[1].origin,true)
  elif t<2.35:targets.R=mix_pair(flat_pair(ir,ref_pair(v,"recover","R"),ir[1].origin,true),ir,(t-2.0)/.35,.05)
  else:targets.R=ir
  var right_shift:Vector3=(ir[0].origin-hip)*.45;right_shift.y=0
  var left_shift:Vector3=(landing[0].origin-hip)*.4;left_shift.y=0
  if t<.4:root_delta=right_shift*smoothstep(0,.4,t)
  elif t<1.7:root_delta=right_shift
  elif t<1.95:root_delta=right_shift.lerp(left_shift,smoothstep(1.7,1.95,t))
  elif t<2.35:root_delta=left_shift
  else:root_delta=left_shift*(1-smoothstep(2.35,2.85,t))
  if t>=1.85 and t<2.4:support="L"


 var drops={}
 var margin=.008*(1-smoothstep(recovery,settled,t))
 for side in ["L","R"]:
  var length:float=limb_lengths[side][0]+limb_lengths[side][1]
  var h:Vector3=raw[ids["DEF-thigh."+side]].origin+root_delta;var goal:Vector3=targets[side][0].origin
  var horizontal=Vector2(h.x-goal.x,h.z-goal.z).length()
  var ceiling=goal.y+sqrt(maxf(0,pow(length-margin,2)-horizontal*horizontal))
  drops[side]=minf(0,ceiling-h.y)
 if mode=="heel":
  root_delta.y=lerpf(drops.L,drops.R,smoothstep(.9,.96,t)) if t<1.17 else lerpf(drops.R,drops.L,smoothstep(1.17,1.20,t))
 else:
  root_delta.y=lerpf(drops.R,drops.L,smoothstep(1.85,1.99,t)) if t<2.35 else lerpf(drops.L,drops.R,smoothstep(2.35,2.45,t))
 for i in raw.size():raw[i].origin+=root_delta
 for i in raw.size():sk.set_bone_global_pose_override(i,inverse*raw[i],1,true)
 for side in ["L","R"]:
  var hint=Vector3.ZERO
  var hint_weight=1.0
  var prep_normal=Vector3.ZERO
  if (mode=="heel" and side=="R" and t<.20) or (mode=="axe" and side=="L" and t<.95):
   var h:Vector3=(xf*ref_pose("chamber","DEF-thigh."+side)).origin
   var k:Vector3=(xf*ref_pose("chamber","DEF-shin."+side)).origin
   var a:Vector3=(xf*ref_pose("chamber","DEF-foot."+side)).origin
   prep_normal=(a-h).cross(k-h).normalized()
  if (mode=="axe" and (side=="R" or t<.95 or t>=1.85)) or (mode=="heel" and (side=="L" or t<.20 or t>=.9)):
   var pair=targets.L if mode=="heel" and side=="R" and t<.20 else targets[side]
   hint=pair[1].origin-pair[0].origin;hint.y=0
   if mode=="axe" and side=="L" and t<.95:hint=il[1].origin-il[0].origin;hint.y=0
   if mode=="heel" and side=="R":hint_weight=1-smoothstep(0,.20,t) if t<.20 else smoothstep(.9,.96,t)
   if mode=="axe" and side=="L":hint_weight=1-smoothstep(.85,.95,t) if t<.95 else smoothstep(1.85,1.99,t)
  solve(sk,inverse,raw,side,targets[side],limb_lengths[side],hint,hint_weight,prep_normal)
 sk.force_update_all_bone_transforms()
func solve(sk,inverse:Transform3D,raw:Array,side:String,target:Array,lengths:Array,hint:Vector3,hint_weight:float,prep_normal:Vector3):
 var chain=[]
 for n in ["thigh","thigh.001","shin","shin.001","foot","toe"]:
  var split=n.split(".");chain.append(ids["DEF-"+split[0]+"."+side+(".001" if split.size()>1 else "")])
 var hip:Vector3=raw[chain[0]].origin;var knee:Vector3=raw[chain[2]].origin;var ankle:Vector3=raw[chain[4]].origin
 var l1:float=lengths[0];var l2:float=lengths[1]
 var goal:Vector3=target[0].origin;var axis=(goal-hip).normalized();var distance=clampf(goal.distance_to(hip),absf(l1-l2)+.0001,l1+l2-.0001)
 goal=hip+axis*distance
 var along=(l1*l1-l2*l2+distance*distance)/(2*distance)
 var pole=(knee-hip)-axis*(knee-hip).dot(axis)
 if prep_normal.length()>.001:pole=prep_normal.cross(axis)
 if hint.length()>.001:
  var desired=hint-axis*hint.dot(axis)
  if desired.length()>.00001:
   if pole.length()<.00001:pole=desired
   else:pole=pole.normalized().rotated(axis,pole.signed_angle_to(desired,axis)*hint_weight)
 if pole.length()<.00001:return
 var next_knee=hip+axis*along+pole.normalized()*sqrt(maxf(0,l1*l1-along*along))
 var q1=Basis(Quaternion((knee-hip).normalized(),(next_knee-hip).normalized()))
 var q2=Basis(Quaternion((ankle-knee).normalized(),(goal-next_knee).normalized()))
 for i in chain.size():
  var p:Transform3D=raw[chain[i]]
  if i<2:p=Transform3D(q1*p.basis,hip+q1*(p.origin-hip))
  elif i<4:p=Transform3D(q2*p.basis,next_knee+q2*(p.origin-knee))
  else:p=target[i-4];p.origin+=goal-target[0].origin
  sk.set_bone_global_pose_override(chain[i],inverse*p,1,true)
