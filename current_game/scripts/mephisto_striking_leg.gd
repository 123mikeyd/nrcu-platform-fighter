extends RefCounted



const RADIUS=.06
static func segments(view,side:String)->Array:
 var sk:Skeleton3D=view.native_skeleton
 var names=["DEF-thigh."+side,"DEF-thigh."+side+".001","DEF-shin."+side,"DEF-shin."+side+".001","DEF-foot."+side,"DEF-toe."+side]
 var p=[]
 sk.force_update_all_bone_transforms()
 for name in names:
  var bone=sk.find_bone(name)
  if bone<0:return [] # Fail closed: never substitute actor origin/support leg.
  p.append(sk.global_transform*sk.get_bone_global_pose(bone).origin)
 var result=[]
 for i in [4,2,3,0,1]:
  result.append({"a":p[i],"b":p[i+1],"radius":RADIUS,"part":"foot" if i==4 else ("shin" if i>=2 else "thigh"),"side":side})
 return result
static func sweep(previous:Array,current:Array)->Array:
 var result=[]
 for i in current.size():
  var s:Dictionary=current[i];result.append(s)
  if previous.size()!=current.size():continue
  var old:Dictionary=previous[i]

  for lane in 5:
   var u=lane/4.0
   result.append({"a":old.a.lerp(old.b,u),"b":s.a.lerp(s.b,u),"radius":s.radius,"part":s.part,"side":s.side})
 return result
