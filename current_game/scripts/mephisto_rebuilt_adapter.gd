extends RefCounted


var donor:Skeleton3D
var target:Skeleton3D
var rest:Array[Transform3D]=[]
var anchor:Vector3
var offset:Vector3

var elbow_weight_right=0.0
var elbow_weight_left=0.0
var elbow_degrees=90.0
const MAP={"Root":"DEF-spine","SmokeBase":"DEF-spine","Spine":"DEF-spine.001","Chest":"DEF-spine.003","Neck":"DEF-spine.004","Head":"DEF-spine.006","UpperArm.R":"DEF-upper_arm.R","Forearm.R":"DEF-forearm.R","Hand.R":"DEF-hand.R","UpperArm.L":"DEF-upper_arm.L","Forearm.L":"DEF-forearm.L","Hand.L":"DEF-hand.L"}
func setup(source:Skeleton3D,recipient:Skeleton3D):
 donor=source;target=recipient
 for i in target.get_bone_count():rest.append(target.get_bone_global_rest(i))
 anchor=rest[target.find_bone("DEF-spine.003")].origin
 offset=donor.get_bone_global_rest(donor.find_bone("Chest")).origin-anchor
func bone_name(semantic:String)->String:
 if MAP.has(semantic):return MAP[semantic]
 for digit in ["Index","Middle","Ring","Pinky","Thumb"]:
  if semantic.begins_with(digit+"."):

   return "finger_"+digit.to_lower()+"."+("02" if ".01." in semantic else "03")+"."+semantic.right(1)
 return semantic
func dpose(n:String)->Transform3D:return donor.get_bone_global_pose(donor.find_bone(n))
func drest(n:String)->Transform3D:return donor.get_bone_global_rest(donor.find_bone(n))
func r(n:String)->Transform3D:return rest[target.find_bone(n)]
func put(n:String,t:Transform3D):target.set_bone_global_pose(target.find_bone(n),t)
func fitted_basis(n:String,source:String,rest_direction:Vector3,desired_direction:Vector3)->Basis:
 var delta=dpose(source).basis.orthonormalized()*drest(source).basis.orthonormalized().inverse()
 var rotated=delta*rest_direction.normalized()
 var swing=Basis(Quaternion(rotated.normalized(),desired_direction.normalized()))
 return (swing*delta*r(n).basis.orthonormalized()).orthonormalized()
func apply():
 target.clear_bones_global_pose_override();target.reset_bone_poses()
 donor.force_update_all_bone_transforms()
 var delta=dpose("Chest").basis.orthonormalized()*drest("Chest").basis.orthonormalized().inverse()
 var shift=dpose("Chest").origin-drest("Chest").origin

 for i in target.get_bone_count():
  var t=rest[i]
  target.set_bone_global_pose(i,Transform3D(delta*t.basis,anchor+shift+delta*(t.origin-anchor)))
 for side in ["L","R"]:
  var upper="DEF-upper_arm."+side;var lower="DEF-forearm."+side;var hand="DEF-hand."+side
  var shoulder=anchor+shift+delta*(r(upper).origin-anchor)
  var udir=(dpose("Forearm."+side).origin-dpose("UpperArm."+side).origin).normalized()
  var fdir=(dpose("Hand."+side).origin-dpose("Forearm."+side).origin).normalized()
  var fold=Basis.IDENTITY
  var weight=elbow_weight_right if side=="R" else elbow_weight_left
  if weight>0.00001:

   var inward=delta*(Vector3.RIGHT if side=="R" else Vector3.LEFT)
   var pole=inward-udir*inward.dot(udir)
   if pole.length_squared()<.000001:pole=fdir-udir*fdir.dot(udir)
   pole=pole.normalized()
   var bent=udir*cos(deg_to_rad(elbow_degrees))+pole*sin(deg_to_rad(elbow_degrees))
   fold=Basis(Quaternion.IDENTITY.slerp(Quaternion(fdir,bent.normalized()),weight))
   fdir=fold*fdir
  var urest=r(lower).origin-r(upper).origin
  var frest=r(hand).origin-r(lower).origin
  var elbow=shoulder+udir*urest.length();var wrist=elbow+fdir*frest.length()
  var ub=fitted_basis(upper,"UpperArm."+side,urest,udir)
  var fb=fitted_basis(lower,"Forearm."+side,frest,fdir)
  put(upper,Transform3D(ub,shoulder));put(upper+".001",Transform3D(ub,shoulder.lerp(elbow,.5)))
  put(lower,Transform3D(fb,elbow));put(lower+".001",Transform3D(fb,elbow.lerp(wrist,.5)))
  var finger="finger_middle.02."+side
  var palm_dir=dpose("Middle.01."+side).origin-dpose("Hand."+side).origin
  var hb=fitted_basis(hand,"Hand."+side,r(finger).origin-r(hand).origin,palm_dir)
  put(hand,Transform3D(fold*hb,wrist))

 for pair in [["Neck","DEF-spine.004"],["Head","DEF-spine.006"]]:
  var n:String=pair[1];var dd=dpose(pair[0]).basis.orthonormalized()*drest(pair[0]).basis.orthonormalized().inverse()
  var pos=anchor+shift+delta*(r(n).origin-anchor)
  put(n,Transform3D(dd*r(n).basis,pos))
 target.force_update_all_bone_transforms()
func curl(weight:float):


 for digit in ["index","middle","ring","pinky","thumb"]:
  for segment in ["02","03"]:
   var i=target.find_bone("finger_"+digit+"."+segment+".R")
   var q=target.get_bone_rest(i).basis.get_rotation_quaternion()
   target.set_bone_pose_rotation(i,q*Quaternion(Vector3.RIGHT,deg_to_rad(18.0 if segment=="02" else 12.0)*clampf(weight,0,1)))
 target.force_update_all_bone_transforms()
