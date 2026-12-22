extends Node






const BOX:="BoxingString6"
const BOX_RECOVER:="BoxingRecover"
const BOX_FPS:=30.0
const BOX_CONTACT:=[11.0,24.0,40.0,54.0,68.0,84.0]       # source frames @30 (V5 validation)
const BOX_HAND:=["Right","Left","Right","Left","Right","Left"]
const BOX_NAME:=["RIGHT UPPERCUT","LEFT JAB","BIG RIGHT HOOK","LEFT UPPERCUT","RIGHT CROSS","HAYMAKER"]
const BOX_DAMAGE:=[5.0,4.0,6.0,5.0,6.0,8.0]
const BOX_PUSH:=[0.0,0.0,0.0,0.0,0.0,6.1]   # 1-5 keep the victim in range; hook 6 launches
const BOX_LIFT:=[0.0,0.0,0.0,0.0,0.0,.35]
const BOX_ACTIVE_PRE:=3.0     # frames before contact (fist is already travelling fast)
const BOX_ACTIVE_POST:=2.0    # frames after contact (drive-through)



var box_speed_open:=1.95      # source-clock rate until punch 1 contact (wind-up)
var box_speed:=1.82           # source-clock rate for the rest of the string
var box_decide_after:=3.0    # source frames after contact: continue or recover
var box_recover_time:=.14    # real seconds: held pose blends back to Idle
const BOX_HOLD_PUSH:=0.3     # m/s cap on horizontal pushback for string hits 1-5 (hook 6 launches normally)
const GLOVE_RADIUS:=.19       # sweet spot around the glove (m)
const GLOVE_REACH:=.075       # sweet-spot center this far past the knuckles (m)
const ARM_RADIUS:=.115        # sour spot along the arm (m)
const FOOT_RADIUS:=.18        # roundhouse sweet spot around the kicking foot (m)
const SHIN_RADIUS:=.12        # roundhouse sour spot along the shin (m)
const FLASH:="FlashKick"      # Up + Basic: authored grounded flash kick (doge_flash_kick_motion.gd)
const FK=preload("res://scripts/doge_flash_kick_motion.gd")
const FLASH_RATE:=1.0         # playback rate of the authored motion
const FLASH_CHECK_DAMAGE:=3.0 # rear-foot check kick: holds the opponent in place
const FLASH_DAMAGE:=8.0       # front-leg whip base damage (foot sweet x1.5, shin sour x0.5), launches upward
const FLASH_PUSH:=3.8
var flash_anchor:=0.0
var flash_stage:=0
const BOX_KNUCKLE_CM:=9.0     # knuckle offset along the hand bone (rig centimetres)
var actor
var view
var player:AnimationPlayer
var skeleton:Skeleton3D
var clip=""
var elapsed=0.0
var direction=1.0
var serial=0
var buffered=false
var blend_from=[]
var blend_seconds=0.0
var targets=[]
var contacts=[]
var plant_valid=false
var plant_anchor=Vector3.ZERO
var plant_model_position=Vector3.ZERO
var box_index=0
func _ready():
 actor=get_parent();view=actor._visual_root.get_node("DogeVisual");player=view.animation_player
 skeleton=view.model.find_children("*","Skeleton3D",true,false)[0]
func box_decide(i:int)->float:
 return (BOX_CONTACT[i]+box_decide_after)/BOX_FPS
func rate(t:float)->float:
 if clip!=BOX:return 1.0
 return box_speed_open if t<BOX_CONTACT[0]/BOX_FPS else box_speed
func real_remaining(t:float,finish:float)->float:

 if clip!=BOX:return maxf(0,finish-t)
 var c0:float=BOX_CONTACT[0]/BOX_FPS
 var a:float=maxf(0,minf(finish,c0)-t)/box_speed_open
 return a+maxf(0,finish-maxf(t,c0))/box_speed
func box_segment_start(i:int)->float:
 return 0.0 if i==0 else box_decide(i-1)
func duration()->float:


 if clip=="Roundhouse25_42":return 13.0/30.0
 if clip==FLASH:return FK.END/FLASH_RATE
 if clip==BOX:return box_decide(box_index)
 if clip==BOX_RECOVER:return box_recover_time
 return .25
func begin(next:String,blend:float):
 if plant_valid:
  view.model.position=plant_model_position
  plant_valid=false
 blend_from.clear()
 for b in skeleton.get_bone_count():
  blend_from.append([skeleton.get_bone_pose_position(b),skeleton.get_bone_pose_rotation(b),skeleton.get_bone_pose_scale(b)])
 clip=next;elapsed=0;buffered=false;blend_seconds=blend;targets.clear()
 if clip!=BOX_RECOVER:serial+=1
 if clip==BOX:box_index=0
 actor.attack_cooldown=real_remaining(0,duration());actor.attack_flash_time=0
 if actor._attack_flash:actor._attack_flash.visible=false
 update_label()
 present(0)
func update_label():
 if clip=="Roundhouse25_42":actor.last_move="ROUNDHOUSE"
 elif clip==FLASH:actor.last_move="FLASH KICK"
 elif clip in [BOX,BOX_RECOVER]:actor.last_move="BOXING %d/6 %s"%[box_index+1,BOX_NAME[box_index]]
func start(aim:Vector2):
 contacts.clear()
 direction=signf(aim.x) if absf(aim.x)>.1 else actor.facing
 actor.facing=direction
 begin("Roundhouse25_42" if absf(aim.x)>.1 else BOX,0.0 if absf(aim.x)>.1 else .08)
func start_flash():
 contacts.clear();direction=actor.facing;flash_anchor=actor.global_position.x;flash_stage=0
 begin(FLASH,.06)
func press():
 if not actor.controls_enabled or actor.hitstun>0 or actor.freeze_remaining>0 or actor.magic_locked() or not actor.is_grounded():return


 if clip==BOX and box_index<BOX_CONTACT.size()-1 and elapsed>=box_segment_start(box_index)+.05:buffered=true
func cancel():
 if clip.is_empty():return
 if plant_valid:
  view.model.position=plant_model_position
  plant_valid=false
 clip="";elapsed=0;buffered=false;blend_from.clear();targets.clear();actor.attack_cooldown=0;box_index=0
func before_tick():
 if not clip.is_empty() and (not actor.controls_enabled or actor.hitstun>0 or actor.freeze_remaining>0 or actor.magic_locked()):cancel()
func before_move():
 if not clip.is_empty():actor.facing=direction


 if clip in ["Roundhouse25_42",BOX,BOX_RECOVER] and actor.is_grounded() and actor.velocity.y<=0:
  actor.velocity.x=0
  # Plant the lead foot for the last hook, unless that would step off a ledge.
  if clip==BOX and box_index==BOX_CONTACT.size()-1 and elapsed<2.76 and actor.doge_ground_rush:
   if actor.doge_ground_rush.supported(actor.global_position+Vector3.RIGHT*direction*.14):
    actor.velocity.x=direction*2.3
 if clip==FLASH and actor.is_grounded() and actor.velocity.y<=0:
  actor.velocity.x=direction*FK.drive_speed(elapsed*FLASH_RATE)*FLASH_RATE
func present(t:float):
 if clip.is_empty():return
 if plant_valid:view.model.position=plant_model_position
 actor._visual_root.scale=Vector3.ONE;view.model.rotation.y=direction*PI/2


 if clip==FLASH:
  present_flash(t);return
 var source_clip="Idle" if clip==BOX_RECOVER else clip
 var source_time=0.0 if clip==BOX_RECOVER else t
 view.current_clip=source_clip;player.play(source_clip,0);player.seek(source_time,true);player.pause()

 var weight=smoothstep(0,blend_seconds,t) if blend_seconds>0 else 1.0
 if weight<1.0:
  for b in skeleton.get_bone_count():
   skeleton.set_bone_pose_position(b,blend_from[b][0].lerp(skeleton.get_bone_pose_position(b),weight))
   skeleton.set_bone_pose_rotation(b,blend_from[b][1].slerp(skeleton.get_bone_pose_rotation(b),weight))
   skeleton.set_bone_pose_scale(b,blend_from[b][2].lerp(skeleton.get_bone_pose_scale(b),weight))
 skeleton.force_update_all_bone_transforms()



 if clip=="Roundhouse25_42":
  if not plant_valid:
   plant_model_position=view.model.position
   plant_anchor=point("RightToeBase")
   plant_valid=true
  view.model.global_position+=plant_anchor-point("RightToeBase")
func present_flash(t:float):
 player.pause();view.current_clip=FLASH
 FK.pose(skeleton,actor.global_position,flash_anchor,direction,t*FLASH_RATE)
 var fade_in:float=1.0-smoothstep(0,blend_seconds,t) if blend_seconds>0 else 0.0
 var fade_out:float=smoothstep(duration()-.12,duration(),t)
 if fade_in<=0 and fade_out<=0:return
 var authored=[]
 for b in skeleton.get_bone_count():authored.append([skeleton.get_bone_pose_position(b),skeleton.get_bone_pose_rotation(b)])
 var other=blend_from;var weight=fade_in
 if fade_out>0:
  player.play("Idle",0);player.seek(0,true);player.pause();other=[];weight=fade_out
  for b in skeleton.get_bone_count():other.append([skeleton.get_bone_pose_position(b),skeleton.get_bone_pose_rotation(b)])
 for b in skeleton.get_bone_count():
  skeleton.set_bone_pose_position(b,authored[b][0].lerp(other[b][0],weight))
  skeleton.set_bone_pose_rotation(b,authored[b][1].slerp(other[b][1],weight))
 skeleton.force_update_all_bone_transforms()
func flash_zones(t:float)->Array:
 var s:float=t*FLASH_RATE
 if s>=FK.CHECK.x and s<=FK.CHECK.y:
  var a=point("RightFoot");var b=point("RightToeBase")
  return [{"move":"up_check","damage":FLASH_CHECK_DAMAGE,"push":0.0,"aim":Vector3(direction,0,0),"source":[{"region":"tip","a":a,"b":b+(b-a).normalized()*GLOVE_REACH,"radius":.15}]}]
 if s>=FK.MAIN.x and s<=FK.MAIN.y:
  var knee=point("LeftLeg");var a=point("LeftFoot");var b=point("LeftToeBase");var reach=(b-a).normalized()*GLOVE_REACH
  return [{"move":"up_basic","damage":FLASH_DAMAGE,"push":FLASH_PUSH,"aim":Vector3(direction*.15,1,0),"source":[{"region":"tip","a":a.lerp(b,.5)+reach,"b":b+reach,"radius":FOOT_RADIUS},{"region":"leg","a":knee.lerp(a,.1),"b":a.lerp(knee,.25),"radius":SHIN_RADIUS}]}]
 return []
func query_flash(t:float):
 present(t)
 var tz=preload("res://scripts/impact_tuning.gd")
 for z in flash_zones(t):
  var stage:int=1 if z.move=="up_check" else 2
  if stage!=flash_stage:flash_stage=stage;targets.clear()
  for g in tz.samples(actor,z.move,direction,z.source):
   for target in get_tree().get_nodes_in_group("fighters"):
    if not actor.can_hit(target) or target in targets:continue
    var touch=tz.touches(target,g.a,g.b,g.radius)
    if touch.is_empty():continue
    targets.append(target)
    contacts.append({"clip":clip,"stage":stage,"zone":g.get("zone_kind",""),"time":t,"damage":z.damage*g.power,"target":target.character_id,"region":str(touch[0].name)})
    target.receive_hit_from(z.damage*g.power,z.aim,z.push*g.power,actor)
    if stage==1 and absf(target.velocity.x)>BOX_HOLD_PUSH:target.velocity.x=signf(target.velocity.x)*BOX_HOLD_PUSH
func after_tick(delta:float):
 if clip.is_empty():return
 if not actor.is_grounded():cancel();return
 var finish=duration()

 var src:float=elapsed;var left:float=delta
 if clip==BOX and src<BOX_CONTACT[0]/BOX_FPS:
  var c0:float=BOX_CONTACT[0]/BOX_FPS
  var need:float=(c0-src)/box_speed_open
  if left<need:src+=left*box_speed_open;left=0
  else:src=c0;left-=need
 src+=left*rate(src)
 var end=minf(src,finish)
 var t=elapsed
 while t<end-.000001:
  t=minf(t+1.0/240.0,end)
  query_contact(t)
 elapsed=end;present(elapsed)
 actor.attack_cooldown=real_remaining(elapsed,finish)+(box_recover_time if clip==BOX else 0.0)
 if elapsed>=finish-.000001:
  if clip==BOX:
   if buffered and box_index<BOX_CONTACT.size()-1:

    box_index+=1;buffered=false;targets.clear();serial+=1;update_label()
    actor.attack_cooldown=real_remaining(elapsed,duration())+box_recover_time
   else:
    begin(BOX_RECOVER,box_recover_time)
  else:cancel()

func point(bone:String)->Vector3:
 return skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin

func knuckle(limb:String)->Vector3:
 var hand:=skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone(limb+"Hand"))
 return hand*Vector3(0,BOX_KNUCKLE_CM,0)

func box_active(t:float)->bool:
 var c:float=BOX_CONTACT[box_index]
 return t>=(c-BOX_ACTIVE_PRE)/BOX_FPS and t<=(c+BOX_ACTIVE_POST)/BOX_FPS

func query_contact(t:float):
 if clip==FLASH:
  query_flash(t);return
 if clip==BOX:
  if not box_active(t):return
  present(t)
  var hand:String=BOX_HAND[box_index]
  var elbow=point(hand+"ForeArm");var wrist=point(hand+"Hand")

  query_segment(t,hand,elbow.lerp(wrist,.5),knuckle(hand),minf(.10,elbow.distance_to(wrist)*.30))
  return
 var window={"Roundhouse25_42":Vector2(6.0/30.0,10.0/30.0)}.get(clip,Vector2(-1,-1))
 if t<window.x or t>window.y:return
 present(t)
 var limb="Left"
 var a=point(limb+"Foot")
 var b=point(limb+"ToeBase")
 var radius=minf(.10,a.distance_to(b)*.30)



 # Clash volumes unchanged; damage is a foot sweet spot reaching past the toes plus a shin sour spot.
 var clank=preload("res://scripts/ssb_clank.gd");var knee=point(limb+"Leg")
 clank.strike(actor,"doge_basic:%d:%s:%d"%[serial,clip,box_index],a,b,radius,10.0)
 clank.strike(actor,"doge_basic:%d:%s:%d"%[serial,clip,box_index],knee,a,radius,10.0)
 var reach=(b-a).normalized()*GLOVE_REACH
 var source=[{"region":"tip","a":a.lerp(b,.5)+reach,"b":b+reach,"radius":FOOT_RADIUS},{"region":"leg","a":knee.lerp(a,.1),"b":a.lerp(knee,.25),"radius":SHIN_RADIUS}]
 for g in preload("res://scripts/impact_tuning.gd").samples(actor,"side_basic",direction,source):
  resolve_segment(t,limb,g.a,g.b,g.radius,g.power)

func query_segment(t:float,limb:String,a:Vector3,b:Vector3,radius:float):
 preload("res://scripts/ssb_clank.gd").strike(actor,"doge_basic:%d:%s:%d"%[serial,clip,box_index],a,b,radius,float(BOX_DAMAGE[box_index] if clip==BOX else 10.0)) # SSB clank volume
 if clip!=BOX:
  resolve_segment(t,limb,a,b,radius,1.0);return
 # Every boxing stage: glove sweet spot reaching just past the knuckles, arm sour spot.
 var shoulder=point(limb+"Arm");var elbow=point(limb+"ForeArm");var wrist=point(limb+"Hand")
 var tip=b+(b-wrist).normalized()*GLOVE_REACH
 var source=[{"region":"tip","a":tip,"b":tip,"radius":GLOVE_RADIUS},{"region":"arm","a":shoulder.lerp(elbow,.45),"b":wrist.lerp(elbow,.25),"radius":ARM_RADIUS}]
 for g in preload("res://scripts/impact_tuning.gd").samples(actor,"basic",direction,source):
  resolve_segment(t,limb,g.a,g.b,g.radius,g.power)

func resolve_segment(t:float,limb:String,a:Vector3,b:Vector3,radius:float,power:float):
 for target in get_tree().get_nodes_in_group("fighters"):
  if not actor.can_hit(target) or target in targets or (target.global_position.x-actor.global_position.x)*direction<=0:continue
  for shape in target.get_hurtbox_shapes():
   if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D:continue
   var capsule:CapsuleShape3D=shape.shape
   var transform:Transform3D=shape.global_transform
   var half=maxf(0,capsule.height*.5-capsule.radius)
   var c=transform*Vector3(0,-half,0);var d=transform*Vector3(0,half,0)
   var body_radius=capsule.radius*maxf(transform.basis.x.length(),transform.basis.z.length())
   var pair=preload("res://scripts/impact_tuning.gd").closest(a,b,c,d)
   if pair[0].distance_to(pair[1])>radius+body_radius:continue
   targets.append(target)
   var box:bool=clip==BOX
   var damage=(BOX_DAMAGE[box_index] if box else 10.0)*power
   var push=(BOX_PUSH[box_index] if box else 4.2)*power
   var lift=(BOX_LIFT[box_index] if box else .1)
   contacts.append({"clip":clip,"punch":(box_index+1 if box else 0),"serial":serial,"time":t,"limb":limb,"point":str(pair[0]),"receiver_axis":str(pair[1]),"radius":radius,"receiver_radius":body_radius,"distance":pair[0].distance_to(pair[1]),"target":target.character_id,"region":str(shape.name),"actor_position":str(actor.global_position),"target_position":str(target.global_position),"damage":damage})
   preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target,damage,Vector3(direction,lift,0),push,shape,pair[1],pair[0], actor)


   if box and box_index<BOX_CONTACT.size()-1 and absf(target.velocity.x)>BOX_HOLD_PUSH:
    target.velocity.x=signf(target.velocity.x)*BOX_HOLD_PUSH
   break
