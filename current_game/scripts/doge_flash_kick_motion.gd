extends RefCounted
## Doge grounded flash kick (Up + Basic). Authored side-plane choreography solved on Doge's own limb lengths:
## crouch -> forward drive -> rear-foot check kick -> body turns over that leg -> front leg whips through (main hit) -> land.
## Keys are in metres in the start ("anchor") frame, facing +X, designed for the full forward drive DRIVE.
## [t, hip x, hip y, body turn deg (+ = backward), spine arch deg (+ = arch back), R foot x, y, L foot x, y, hand fwd, hand up]
const KEYS:=[
 [0.00, 0.00,1.12,   0,  0, -0.44,0.24, 0.44,0.24, 0.30,-0.05],
 [0.16,-0.02,0.80, -16,-18, -0.44,0.24, 0.44,0.24, 0.02,-0.32],
 [0.26, 0.24,0.92,  -2, -6, -0.10,0.40, 0.46,0.24, 0.25,-0.10],
 [0.34, 0.42,1.08,  24,  6,  1.30,1.30, 0.48,0.26, 0.32, 0.22],
 [0.42, 0.46,1.42,  82, 14,  1.30,1.72, 1.08,0.60, 0.12, 0.46],
 [0.45, 0.46,1.52, 105, 17,  1.22,1.95, 1.41,1.07, 0.03, 0.50],
 [0.48, 0.46,1.60, 128, 18,  1.05,2.20, 1.52,1.52,-0.05, 0.50],
 [0.51, 0.45,1.66, 154, 15,  0.70,2.43, 1.39,2.17,-0.11, 0.46],
 [0.54, 0.44,1.70, 180, 10,  0.30,2.55, 1.02,2.60,-0.15, 0.40],
 [0.62, 0.40,1.62, 245,-10, -0.40,1.95,-0.05,2.40, 0.05, 0.20],
 [0.70, 0.37,1.38, 310,-22, -0.30,0.95,-0.48,1.60, 0.20, 0.00],
 [0.78, 0.35,0.98, 350,-22, -0.09,0.24, 0.20,0.55, 0.25,-0.10],
 [0.88, 0.35,0.86, 360,-14, -0.09,0.24, 0.79,0.24, 0.28,-0.10],
 [1.02, 0.35,1.12, 360,  0, -0.09,0.24, 0.79,0.24, 0.30,-0.05]]
const END:=1.02
const DRIVE:=0.35                       # metres the fighter really travels forward
const DRIVE_START:=0.16
const DRIVE_END:=0.42
const CHECK:=Vector2(0.30,0.40)         # rear-foot check kick active window
const MAIN:=Vector2(0.42,0.56)          # front-leg whip active window
const FLOOR:=0.20                       # lowest ankle height

static func drive_fraction(t:float)->float:return smoothstep(DRIVE_START,DRIVE_END,t)
static func drive_speed(t:float)->float:
 if t<=DRIVE_START or t>=DRIVE_END:return 0.0
 var u:float=(t-DRIVE_START)/(DRIVE_END-DRIVE_START)
 return DRIVE*6.0*u*(1.0-u)/(DRIVE_END-DRIVE_START)

## Monotone cubic through the keys: continuous velocity, no overshoot, planted feet stay planted.
static func channel(c:int,t:float)->float:
 var n:=KEYS.size()
 if t<=KEYS[0][0]:return KEYS[0][c]
 if t>=KEYS[n-1][0]:return KEYS[n-1][c]
 var i:=0
 while t>KEYS[i+1][0]:i+=1
 var h:float=KEYS[i+1][0]-KEYS[i][0]
 var d:float=(KEYS[i+1][c]-KEYS[i][c])/h
 var m0:float=_tangent(c,i);var m1:float=_tangent(c,i+1)
 var u:float=(t-KEYS[i][0])/h;var u2:=u*u;var u3:=u2*u
 return (2*u3-3*u2+1)*KEYS[i][c]+(u3-2*u2+u)*h*m0+(-2*u3+3*u2)*KEYS[i+1][c]+(u3-u2)*h*m1
static func _tangent(c:int,i:int)->float:
 if i==0 or i==KEYS.size()-1:return 0.0
 var a:float=(KEYS[i][c]-KEYS[i-1][c])/(KEYS[i][0]-KEYS[i-1][0])
 var b:float=(KEYS[i+1][c]-KEYS[i][c])/(KEYS[i+1][0]-KEYS[i][0])
 if a*b<=0:return 0.0
 return 2.0*a*b/(a+b)

static func _basis(direction:Vector3,normal:Vector3)->Basis:
 var x:=direction.normalized();var z:=(normal-x*normal.dot(x)).normalized();return Basis(x,z.cross(x),z)
static func _at(sk:Skeleton3D,n:String)->Vector3:
 return sk.global_transform*sk.get_bone_global_pose(sk.find_bone(n)).origin
static func _put(sk:Skeleton3D,n:String,tr:Transform3D)->void:
 sk.set_bone_global_pose(sk.find_bone(n),sk.global_transform.affine_inverse()*tr);sk.force_update_all_bone_transforms()
static func _rest(sk:Skeleton3D,n:String)->Transform3D:
 return sk.global_transform*sk.get_bone_global_rest(sk.find_bone(n))
static func _orient(sk:Skeleton3D,n:String,child:String,target:Vector3,normal:Vector3,source_normal:Vector3)->void:
 var r:=_rest(sk,n);var old:Vector3=_rest(sk,child).origin-r.origin
 var rot:=_basis(target-_at(sk,n),normal)*_basis(old,source_normal).inverse()
 _put(sk,n,Transform3D(rot*r.basis,_at(sk,n)))
static func _solve(sk:Skeleton3D,names:Array,target:Vector3,pole:Vector3,anatomical:Vector3)->void:
 var a:float=_rest(sk,names[0]).origin.distance_to(_rest(sk,names[1]).origin)
 var b:float=_rest(sk,names[1]).origin.distance_to(_rest(sk,names[2]).origin)
 var start:=_at(sk,names[0]);var dir:=(target-start).normalized()
 var far:=sqrt(a*a+b*b+2*a*b*cos(deg_to_rad(8)));var near:=sqrt(a*a+b*b+2*a*b*cos(deg_to_rad(140)))
 var d:=clampf(start.distance_to(target),near,far)
 var bend:=(pole-dir*pole.dot(dir)).normalized()
 var along:=(a*a-b*b+d*d)/(2*d)
 var mid:=start+dir*along+bend*sqrt(maxf(a*a-along*along,0))
 var tip:=start+dir*d
 var normal:=(mid-start).cross(tip-mid).normalized()
 var source:=anatomical.cross(_rest(sk,names[1]).origin-_rest(sk,names[0]).origin).normalized()
 _orient(sk,names[0],names[1],mid,normal,source)
 _orient(sk,names[1],names[2],tip,normal,source)
static func _bend(sk:Skeleton3D,n:String,axis:Vector3,angle:float)->void:
 var cur:Transform3D=sk.global_transform*sk.get_bone_global_pose(sk.find_bone(n))
 _put(sk,n,Transform3D(Basis(axis,angle)*cur.basis,cur.origin))

## origin: fighter position now. anchor_x: fighter x when the move began. dir: facing (+1/-1).
static func pose(sk:Skeleton3D,origin:Vector3,anchor_x:float,dir:float,t:float)->void:
 sk.reset_bone_poses();sk.force_update_all_bone_transforms()
 var advanced:float=(origin.x-anchor_x)*dir
 var shortfall:float=DRIVE*drive_fraction(t)-advanced       # blocked drive: body keeps to the fighter
 var airborne:float=smoothstep(DRIVE_END,0.54,t)             # feet leave the planted frame once both are up
 var axis:=Vector3(0,0,dir);var fwd:=Vector3(dir,0,0)
 var turn:=Basis(axis,deg_to_rad(channel(3,t)))
 var hip:=Vector3(anchor_x+dir*(channel(1,t)-shortfall),origin.y+channel(2,t),origin.z)
 _put(sk,"Hips",Transform3D(turn*_rest(sk,"Hips").basis,hip))
 var arch:=deg_to_rad(channel(4,t))
 for n in ["Spine02","Spine01","Spine"]:_bend(sk,n,axis,arch/3.0)
 _bend(sk,"neck",axis,arch*.25);_bend(sk,"Head",axis,arch*.25)
 var chest:=Basis(axis,deg_to_rad(channel(3,t))+arch)
 for side in ["Right","Left"]:
  var out:=Vector3(0,0,dir if side=="Right" else -dir)
  var c:=5 if side=="Right" else 7
  var foot:=Vector3(anchor_x+dir*(channel(c,t)-shortfall*airborne),origin.y+maxf(FLOOR,channel(c+1,t)),origin.z+out.z*.16)
  _solve(sk,[side+"UpLeg",side+"Leg",side+"Foot"],foot,turn*fwd+out*.12,fwd)
  var shoulder:=_at(sk,side+"Arm")
  var hand:=shoulder+chest*fwd*channel(9,t)+chest*Vector3.UP*channel(10,t)+out*.04
  _solve(sk,[side+"Arm",side+"ForeArm",side+"Hand"],hand,chest*(-Vector3.UP*.8-fwd*.5)+out*.5,-fwd)
