extends RefCounted

const SLAP="Nightmare Waltz I"
const SWIPE="Nightmare Waltz II"
const PAIR="Nightmare Waltz III"
const SIDE="Guardian's Backhand"
const UP="Midnight Uppercut"
const LOW="Shadow Sweep"
const DATA={
 SLAP:{"hit":6,"end":19,"damage":3,"kb":.55,"angle":Vector3(1,.11,0)},
 SWIPE:{"hit":7,"end":21,"damage":4,"kb":.75,"angle":Vector3(1,.12,0)},
 PAIR:{"hit":9,"end":21,"damage":8,"kb":4,"angle":Vector3(1,.44,0)},
 SIDE:{"hit":10,"end":29,"damage":11,"kb":4.4,"angle":Vector3(1,.25,0)},
 UP:{"hit":9,"end":28,"damage":8,"kb":3.6,"angle":Vector3(.22,1,0)},
 LOW:{"hit":10,"end":27,"damage":7,"kb":2.7,"angle":Vector3(1,.42,0)}
}
var held=false
var queued=false
static func route(aim:Vector2):
 if aim.y<-.1:return UP
 if aim.y>.1:return LOW
 return SIDE if absf(aim.x)>.1 else SLAP
func begin(m):
 held=m.actor._read_raw_controls(0).attack
 queued=false
 m.basics().entry=m.basics().capture()
func envelope(frame,d):
 return smoothstep(0,d.hit,frame)*(1-smoothstep(d.hit+4,d.end,frame))
func present(m):
 var v=m.view();var f=m.facing;var d=DATA[m.move];var frame=m.elapsed*60
 var w=envelope(frame,d)
 v.locomotion_state="";v.pose_frame(704,f);v.show_native_girl(f)
 v.native_pose("Idle",0)
 if m.move==LOW:
  duck(v,f,w)
 elif m.move in [SLAP,PAIR]:
  v.native_pose("PactJab",.27*w)
  v.native_model.global_position.x+=f*.29*w
  var arc=lerpf(.55,-.23,smoothstep(d.hit-4,d.hit+3,frame))
  m.basics().aim_arm("R",m.actor.global_position+Vector3(1.5*f,1.18,arc),w)
 elif m.move==SIDE:
  duck(v,f,.6*w)
 else:v.native_pose("PactJab",.11*w)
 if frame<3 and m.move not in [LOW,SIDE]:m.basics().blend_from(m.basics().entry,smoothstep(0,3,frame))
 v.current_clip=m.move;v.source_frame=frame
 v.companion.sync_pose()

# World-space rotation keeps the mirrored guardian's bone lengths intact.
func rotate_joint(c,name,rotation):
 var sk=c.skeleton;var i=sk.find_bone(c.adapter.bone_name(name))
 var pose=sk.get_bone_global_pose(i);var b=sk.global_basis
 pose.basis=b.inverse()*rotation*b*pose.basis
 sk.set_bone_global_pose(i,pose);sk.force_update_all_bone_transforms()
func duck(v,f,w):
 var sk=v.native_skeleton
 var foot=v.girl_point("LeftFoot")
 for side in ["L","R"]:
  bend(sk,"DEF-thigh."+side,f*w*.92)
  bend(sk,"DEF-shin."+side,-f*w*1.84)
  bend(sk,"DEF-foot."+side,f*w*.92)
 bend(sk,"DEF-spine.001",-f*w*.63)
 bend(sk,"DEF-spine.004",f*w*.36)
 v.native_model.global_position+=foot-v.girl_point("LeftFoot")
func bend(sk,name,angle):
 var i=sk.find_bone(name);var pose=sk.get_bone_global_pose(i);var b=sk.global_basis
 pose.basis=b.inverse()*Basis(Vector3.BACK,angle)*b*pose.basis
 sk.set_bone_global_pose(i,pose);sk.force_update_all_bone_transforms()
func watch(c):
 var phase=fmod(c.clock,5.7)
 var glance=smoothstep(.8,1.06,phase)*(1-smoothstep(2.7,3.45,phase))
 rotate_joint(c,"Head",Basis(Vector3.UP,.48*glance)*Basis(Vector3.BACK,c.view.actor().facing*(-.16-.25*glance+.07*sin(c.clock*2.3))))
func guardian(c,m):
 if m.move==SLAP:watch(c);return
 var frame=m.elapsed*60;var d=DATA[m.move];var f=m.facing
 var w=envelope(frame,d);var sweep=smoothstep(d.hit-5,d.hit+4,frame)
 var lift=smoothstep(0,d.hit-4,frame)*(1-smoothstep(d.hit+5,d.end,frame))
 var y=lerpf(1.85,1.06,sweep);var depth=lerpf(.95,-.65,sweep)
 var reach=1.6;var drop=0.0
 match m.move:
  UP:
   y=lerpf(.12,2.48,sweep);depth=0;drop=-.42*(1-sweep);reach=1.32
  LOW:
   y=.23;drop=-.83;depth=lerpf(-.95,.82,sweep)
  SIDE:
   if frame>d.hit+4:
    lift=1-smoothstep(21,d.end,frame);w=lift
   reach=1.87;y=lerpf(2.18,1.21,sweep);depth=lerpf(-1.1,.84,sweep)
  PAIR:
   reach=1.74;y=1.56;depth=lerpf(-.86,.63,sweep)
 c.global_position+=Vector3(f*.33*w,drop*lift,.68*lift)
 c.adapter.elbow_weight_right=1.0-w;c.adapter.apply()
 if m.move in [UP,PAIR]:c.curl(lift)
 var shoulder=c.point("UpperArm.R");var palm=c.point("Middle.01.R")
 var goal=m.actor.global_position+Vector3(f*reach,y,depth)
 var q=Quaternion((palm-shoulder).normalized(),(goal-shoulder).normalized())
 rotate_joint(c,"UpperArm.R",Basis(Quaternion.IDENTITY.slerp(q,lift)))
func buffer(m):
 var raw=m.actor._read_raw_controls(0)
 if raw.attack and not held and not (raw.left or raw.right or raw.up or raw.down):queued=true
 held=raw.attack
func tick(m):
 var d=DATA[m.move];var frame=m.elapsed*60
 if m.move in [SLAP,SWIPE]:
  buffer(m)
  if queued and frame>=d.hit+3-.01 and m.actor.is_grounded():
   m.start_kit(SWIPE if m.move==SLAP else PAIR,m.facing);return
 if frame<d.hit-(1.01 if m.move==UP else .01) or frame>d.hit+4.01:return
 var v=m.view();var dir:Vector3=d.angle;dir.x*=m.facing
 if m.move in [SLAP,PAIR]:
  m.query_hand(v.girl_point("RightHand"),.24,d.damage,dir,d.kb,true)
 if m.move!=SLAP:
  for bone in ["Middle.01.R","Hand.R","Index.02.R"]:
   m.query_hand(v.companion.point(bone),.21,d.damage,dir,d.kb,true)