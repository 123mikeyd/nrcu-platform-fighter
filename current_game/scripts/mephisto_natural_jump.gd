extends RefCounted
# Woman only. Base sampler stays on its native idle/run clock for the partner.
var phase=""
var since=0
var air_offset=0.
var prev_vy=0.
var entry=[]
var previous_base:Array[Transform3D]=[]
var shadow_points={}
var stride=0.
func reset():
 phase="";entry.clear();previous_base.clear();shadow_points.clear()
func rot(axis,p,angle):
 var b=Basis(axis,deg_to_rad(angle));return Transform3D(b,p-b*p)
func aim(p,old_dir,new_dir):
 var b=Basis(Quaternion(old_dir.normalized(),new_dir.normalized()));return Transform3D(b,p-b*p)
func at(sk,arr,bone):return arr[sk.find_bone("DEF-"+bone)].origin
func paint(v,ground,motion,outgoing):
 var a=v.actor();var tick=Engine.get_physics_frames();var squat=a.ssb_movement.squat_left
 var lane="load" if ground and squat>=0 else ("air" if not ground else ("land" if phase in ["land","air"] else ""))
 if lane=="" or (lane=="land" and phase==lane and tick-since>=9):reset();return
 if lane!=phase or (lane=="air" and motion.y>prev_vy+5):
  if lane=="load" or (lane=="air" and phase!="load"):stride=clampf(absf(motion.x)/5.,0,1)
  air_offset=0.
  if lane=="air" and phase!="load" and motion.y<10.:air_offset=clampf((17.9-motion.y)*1.5,0.,50.)
  since=tick;entry=outgoing.duplicate();phase=lane
 prev_vy=motion.y;var entry_age=float(tick-since);var t=entry_age+(air_offset if lane=="air" else 0.)
 var sk=v.native_skeleton;var raw=v.locomotion_snapshot();previous_base=raw.duplicate();shadow_points.clear()
 for n in ["Hips","LeftFoot","RightFoot"]:shadow_points[n]=v.girl_point(n)
 var basis=sk.global_basis;var inv=basis.inverse();var axis=(inv*Vector3.BACK*a.facing).normalized();var fwd=(inv*Vector3.RIGHT*a.facing).normalized();var hip=at(sk,raw,"spine");var result=raw.duplicate()
 var press=0.;var bend=0.;var trunk=0.;var arm=0.;var elbow=0.;var wrist=0.;var toe=0.;var mix=1.
 if lane=="load":
  press=[.041,.105,.079][mini(int(t),2)];trunk=-press*57.;arm=-press*158.;elbow=press*50.
 elif lane=="air":
  # Brief extension off the floor, then both knees gather below the body.
  # A velocity envelope opens the legs on the way down; no apex hold.
  var rising=smoothstep(-13.,4.,motion.y);var ease=1.-exp(-maxf(0,t-32.)/14.);var gather=smoothstep(1.,13.,t)
  bend=gather*(.27+.73*rising)*(1.-.39*ease);trunk=-2.-stride*3.*rising+1.8*ease
  arm=-7.+gather*(29.+5.*stride)-17.*ease;elbow=4.+gather*24.-17.*ease;wrist=4.*sin(minf(t/60.,1.)*PI*2.)
  toe=-13.*(1.-smoothstep(2.,19.,t))-5.*bend;mix=smoothstep(-1.,3.,entry_age)
 else:
  press=.121*(.46+.54*smoothstep(-1.,2.,t))*(1.-smoothstep(2.,9.,t));trunk=-press*53.;arm=press*99.;elbow=press*68.;mix=smoothstep(-1.,2.,t)
 var drop=inv*Vector3.DOWN*press;var translate=Transform3D(Basis.IDENTITY,drop);var body=translate*rot(axis,hip,trunk)
 for i in raw.size():result[i]=body*raw[i]
 for side in ["R","L"]:
  var r=side=="R";var sf="."+side;var h=at(sk,raw,"thigh"+sf);var k=at(sk,raw,"shin"+sf);var foot=at(sk,raw,"foot"+sf);var thigh;var shin;var shoe
  if lane=="air":
   var lift= (46.+stride*8. if r else 15.-stride*3.)*bend;var fold=-(64.+stride*6. if r else 47.+stride*7.)*bend
   thigh=rot(axis,h,lift);shin=thigh*rot(axis,k,fold);shoe=shin*rot(axis,foot,toe-lift-fold)
  else:
   # Lower hips with the ankle fixed: solve a knee in the native bend plane.
   var ha=h+drop;var line=(foot-ha).normalized();var reach=foot.distance_to(ha);var l1=k.distance_to(h);var l2=foot.distance_to(k);var along=clampf((l1*l1-l2*l2+reach*reach)/(2.*maxf(.001,reach)),-l1,l1)
   var plane=(k-h)-line*(k-h).dot(line);if plane.dot(fwd)<0. or plane.length()<.03:plane=fwd-line*fwd.dot(line)
   var kn=ha+line*along+plane.normalized()*sqrt(maxf(0.,l1*l1-along*along));thigh=translate*aim(h,k-h,kn-ha);shin=Transform3D(Basis.IDENTITY,kn-k)*aim(k,foot-k,foot-kn);shoe=Transform3D.IDENTITY
  var sh=at(sk,raw,"upper_arm"+sf);var e=at(sk,raw,"forearm"+sf);var hand=at(sk,raw,"hand"+sf)
  var upper=body*rot(axis,sh,arm*(.65 if r else 1.)-(4.*stride*bend if r else 0.));var lower=upper*rot(axis,e,elbow*(1. if r else .75));var palm=lower*rot(axis,hand,wrist)
  for i in raw.size():
   var n=String(sk.get_bone_name(i));if not n.contains(sf):continue
   var xf=body
   if n.begins_with("DEF-thigh"):xf=thigh
   elif n.begins_with("DEF-shin"):xf=shin
   elif n.begins_with("DEF-foot") or n.begins_with("DEF-toe"):xf=shoe
   elif n.begins_with("DEF-upper_arm"):xf=upper
   elif n.begins_with("DEF-forearm"):xf=lower
   elif n.begins_with("DEF-hand") or n.begins_with("DEF-palm") or n.begins_with("DEF-thumb") or n.begins_with("DEF-f_"):xf=palm
   result[i]=xf*raw[i]
 for i in result.size():sk.set_bone_global_pose_override(i,entry[i].interpolate_with(result[i],mix) if mix<1. else result[i],1,true)
 sk.force_update_all_bone_transforms();v.current_clip="Girl2/NaturalJump/"+lane