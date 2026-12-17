extends RefCounted
# Absolute anatomical frame transfer. Source joints, not rest deltas alone,
# determine the posed axes; recipient segment lengths and skin stay native.
var data={}
const MAP={"Hips":"DEF-spine","Spine02":"DEF-spine.001","Spine01":"DEF-spine.002","Spine":"DEF-spine.003","neck":"DEF-spine.004","Head":"DEF-spine.005","LeftShoulder":"DEF-shoulder.L","RightShoulder":"DEF-shoulder.R","LeftArm":"DEF-upper_arm.L","LeftForeArm":"DEF-forearm.L","LeftHand":"DEF-hand.L","RightArm":"DEF-upper_arm.R","RightForeArm":"DEF-forearm.R","RightHand":"DEF-hand.R","LeftUpLeg":"DEF-thigh.L","LeftLeg":"DEF-shin.L","LeftFoot":"DEF-foot.L","RightUpLeg":"DEF-thigh.R","RightLeg":"DEF-shin.R","RightFoot":"DEF-foot.R"}
const END={"Hips":"Spine02","Spine02":"Spine01","Spine01":"Spine","Spine":"neck","neck":"Head","Head":"head_end","LeftShoulder":"LeftArm","RightShoulder":"RightArm","LeftArm":"LeftForeArm","RightArm":"RightForeArm","LeftForeArm":"LeftHand","RightForeArm":"RightHand","LeftUpLeg":"LeftLeg","RightUpLeg":"RightLeg","LeftLeg":"LeftFoot","RightLeg":"RightFoot","LeftFoot":"LeftToeBase","RightFoot":"RightToeBase"}
func vec(v):return Vector3(v[0],v[1],v[2])
func unpack(v):return Transform3D(Basis(Quaternion(v[1][0],v[1][1],v[1][2],v[1][3]).normalized()),vec(v[0]))
func frame(direction:Vector3,forward:Vector3)->Basis:
 var y=direction.normalized()
 var z=forward-y*y.dot(forward)
 if z.length_squared()<.00001:z=Vector3.RIGHT-y*y.x
 z=z.normalized()
 return Basis(y.cross(z).normalized(),y,z)
func target_end(sk,n):
 if n.ends_with("Hand"):return sk.get_bone_global_rest(sk.find_bone("DEF-f_middle.01."+("L" if n.begins_with("Left") else "R"))).origin
 var e=END[n]
 if MAP.has(e):return sk.get_bone_global_rest(sk.find_bone(MAP[e])).origin
 if n=="Head":
  var r=sk.get_bone_global_rest(sk.find_bone(MAP[n]));return r.origin+r.basis.y*.2
 return sk.get_bone_global_rest(sk.find_bone("DEF-toe."+("L" if n.begins_with("Left") else "R"))).origin
func paint(sk:Skeleton3D,time:float,weight:float):
 if data.is_empty():data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/audition/source_pose.json"))
 var f=clampf((.2+time)*data.fps,0,data.rows.size()-1)
 var lo=data.rows[int(f)];var hi=data.rows[mini(int(f)+1,data.rows.size()-1)]
 var source={};var rests={}
 for n in data.rest:
  source[n]=unpack(lo[n]).interpolate_with(unpack(hi[n]),f-floorf(f));rests[n]=unpack(data.rest[n])
 # Source-to-anatomy calibration only. Facing belongs to the visual model.
 var alignment=Basis.IDENTITY
 var rotations={}
 for n in MAP:
  var i=sk.find_bone(MAP[n]);var r=sk.get_bone_global_rest(i)
  var sr:Transform3D=rests[n];var sp:Transform3D=source[n]
  var sd=rests[END[n]].origin-sr.origin if END.has(n) else sr.basis.y
  var pd=source[END[n]].origin-sp.origin if END.has(n) else sp.basis.y
  var sf=frame(sd,Vector3.BACK)
  var tf=frame(target_end(sk,n)-r.origin,Vector3.BACK)
  # Full source rotation carries axial twist. Swing corrects any animated
  # endpoint translation without throwing that twist away.
  var posed=sp.basis*sr.basis.inverse()*sf
  posed=Basis(Quaternion(posed.y.normalized(),pd.normalized()))*posed
  rotations[i]=alignment*posed*tf.inverse()*r.basis.orthonormalized()
 var before=[]
 for i in sk.get_bone_count():before.append(sk.get_bone_global_pose(i))
 var solved={}
 for i in sk.get_bone_count():solve(sk,i,rotations,solved)
 var blended={}
 for i in sk.get_bone_count():blend_chain(sk,i,before,solved,weight,blended)
 sk.clear_bones_global_pose_override()
 for i in sk.get_bone_count():sk.set_bone_global_pose_override(i,blended[i],1,true)
 sk.force_update_all_bone_transforms()
func anatomical_parent(sk,i):
 var p=sk.get_bone_parent(i);var n=sk.get_bone_name(i)
 if p<0 and n!="DEF-spine":
  var attach="DEF-spine.003"
  if "thigh" in n or "pelvis" in n:attach="DEF-spine"
  elif "upper_arm" in n:attach="DEF-shoulder."+n.right(1)
  p=sk.find_bone(attach)
 return p
func blend_chain(sk,i,before,solved,weight,blended):
 if blended.has(i):return blended[i]
 var p=anatomical_parent(sk,i)
 var start:Transform3D=before[i];var end:Transform3D=solved[i]
 if p>=0:
  start=before[p].affine_inverse()*start
  end=solved[p].affine_inverse()*end
 var local=start.interpolate_with(end,weight)
 # Translation direction interpolation must not shorten anatomical spans.
 if p>=0 and start.origin.length()>0.000001 and end.origin.length()>0.000001:
  local.origin=start.origin.normalized().slerp(end.origin.normalized(),weight)*lerpf(start.origin.length(),end.origin.length(),weight)
 if p>=0:local=blend_chain(sk,p,before,solved,weight,blended)*local
 else:local.origin=before[i].origin
 blended[i]=local
 return local
func solve(sk:Skeleton3D,i:int,rotations:Dictionary,solved:Dictionary)->Transform3D:
 if solved.has(i):return solved[i]
 var rest=sk.get_bone_global_rest(i);var p=anatomical_parent(sk,i)
 var target=rest
 if p>=0:target=solve(sk,p,rotations,solved)*sk.get_bone_global_rest(p).affine_inverse()*rest
 if rotations.has(i):target.basis=rotations[i]
 solved[i]=target
 return target
func allowed(view):
 var a=view.actor()
 return int(view.get_meta("tumble_audition",1))==1 and a.tumble.active and a.controls_enabled and a.stocks>0 and a.freeze_remaining<=0 and not is_instance_valid(a.caught_by)
func girl(view):
 var on=allowed(view);view.set_meta("audition_active",on)
 preload("res://scripts/mephisto_tumble_skin.gd").apply(view,on) # corrected weights only while tumbling
 if not on:return
 var a=view.actor();var t=a.tumble.clock
 var weight=smoothstep(0,.065,t)
 var hip=view.girl_point("Hips")
 # Match Tek's opposite-launch visual orientation; never change actor facing.
 var direction=-signf(a.velocity.x) if absf(a.velocity.x)>.01 else a.facing
 var start=view.native_model.quaternion
 var target=Quaternion(Vector3.UP,direction*PI/2)
 view.native_model.quaternion=start.slerp(target,weight)
 view.native_model.global_position+=hip-view.girl_point("Hips")
 paint(view.native_skeleton,t,weight)
 view.current_clip="Girl2/Tumble1Anatomical"