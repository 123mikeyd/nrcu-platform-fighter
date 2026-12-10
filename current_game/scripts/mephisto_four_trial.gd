extends RefCounted
const ASSETS={"DreamPalm":preload("res://assets/mephisto_four/neutral.res"),"DuskCutter":preload("res://assets/mephisto_four/side.res"),"LowGleam":preload("res://assets/mephisto_four/down.res")}
const WINDOWS={"DreamPalm":Vector2(24.0/30,29.0/30),"DuskCutter":Vector2(32.0/30,36.0/30),"LowGleam":Vector2(.375,.475)}
const RADIUS=.06
const LEG=preload("res://scripts/mephisto_striking_leg.gd")
const PULL_CAP=.12
var owner_ref:WeakRef
var basics:
 set(v):owner_ref=weakref(v)
 get:return owner_ref.get_ref() if owner_ref else null
var clip:Animation
var binding=[]
var held:WeakRef
var pulled=0.0
var caught_count=0
var active_ticks=0
var previous_foot=[]
var previous_leg=[]
var fx=[]
var fx_age=0.0
var fx_origin=Vector3.ZERO
var entry=[]
var balance
var guardian_anchor=Transform3D.IDENTITY
var guardian_actor_origin=Vector3.ZERO
func view():return basics.view()
func begin():
 previous_leg.clear()
 clip=ASSETS[basics.moves.move];binding.clear();previous_foot.clear();held=null;pulled=0;caught_count=0;active_ticks=0
 entry=view().locomotion_snapshot()
 guardian_anchor=view().companion.skeleton.global_transform
 guardian_actor_origin=basics.moves.actor.global_position
 for names in clip.get_meta("names"):
  var ids=[];var sk=view().native_skeleton if binding.is_empty() else view().companion.skeleton
  for n in names:ids.append(sk.find_bone(n))
  binding.append(ids)
 if basics.moves.move=="LowGleam":
  balance=preload("res://scripts/mephisto_phrase_balance.gd").new()
  balance.begin(view(),"heel",entry,clip.get_meta("names")[0],{"chamber":sample(0,.2),"turn":sample(0,.2),"strike":sample(0,.425),"pivot":sample(0,.84),"recover":sample(0,.9)})
func sample(k:int,t:float)->Array:
 var data=clip.get_meta("rigs")[k];var s=clampf(t*120,0,data.size()-1);var lo=int(s);var hi=mini(lo+1,data.size()-1);var u=s-lo;var poses=[]
 for i in data[lo].size():
  var a:Transform3D=data[lo][i];var b:Transform3D=data[hi][i]
  poses.append(Transform3D(Basis(a.basis.x.lerp(b.basis.x,u),a.basis.y.lerp(b.basis.y,u),a.basis.z.lerp(b.basis.z,u)),a.origin.lerp(b.origin,u)))
 return poses
func present_guardian(t:float):
 if not clip or binding.size()<2:return
 var v=view();var c=v.companion;var sk=c.skeleton
 var poses=sample(1,t);var xf=sk.global_transform.affine_inverse()*v.native_skeleton.global_transform
 for i in poses.size():sk.set_bone_global_pose_override(binding[1][i],xf*poses[i],1,true)
 sk.force_update_all_bone_transforms()
func present(t:float):
 var v=view();v.native_skeleton.clear_bones_global_pose_override();v.locomotion_state=""
 v.pose_frame(704,basics.moves.facing);v.show_native_girl(basics.moves.facing);v.native_player.pause()
 var poses=sample(0,t)
 var end=basics.DATA[basics.moves.move].end
 if t>clip.length:
  v.native_pose("Idle",0);var idle=v.locomotion_snapshot()
  for i in poses.size():poses[i]=poses[i].interpolate_with(idle[binding[0][i]],smoothstep(clip.length,end,t))
 elif t<.10:
  for i in poses.size():poses[i]=entry[binding[0][i]].interpolate_with(poses[i],smoothstep(0,.10,t))
 for i in poses.size():v.native_skeleton.set_bone_global_pose_override(binding[0][i],poses[i],1,true)
 v.native_skeleton.force_update_all_bone_transforms()
 if basics.moves.move=="LowGleam":preload("res://scripts/mephisto_heel_reach.gd").apply(v,t,basics.moves.facing)
 if basics.moves.move=="LowGleam" and balance:balance.apply(v,t)
 v.current_clip="FourTrial/"+basics.moves.move;v.source_frame=clip.get_meta("source_start")+minf(t,clip.length)*clip.get_meta("source_fps")
 v.companion.sync_pose()
func foot()->Array:return [view().girl_point("RightFoot"),view().girl_point("RightToeBase")]
func overlap(a:Vector3,b:Vector3,target,radius:float)->Dictionary:
 for shape in target.get_hurtbox_shapes():
  if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D:continue
  var xf:Transform3D=shape.global_transform;var half=maxf(0,shape.shape.height*.5-shape.shape.radius)
  var pair=Geometry3D.get_closest_points_between_segments(a,b,xf*Vector3(0,-half,0),xf*Vector3(0,half,0))
  var r=shape.shape.radius*maxf(xf.basis.x.length(),xf.basis.z.length())
  if pair[0].distance_to(pair[1])<=r+radius:return {"shape":shape,"point":pair[0],"receiver":pair[1]}
 return {}
func query(a:Vector3,b:Vector3,radius:float=RADIUS,part:String="foot"):
 var m=basics.moves;var d=basics.DATA[m.move]
 preload("res://scripts/ssb_clank.gd").strike(m.actor,"four:"+str(m.serial),a,b,radius,d.damage)
 for target in m.get_tree().get_nodes_in_group("fighters"):
  if target in m.targets or not m.actor.can_hit(target) or (target.position.x-m.actor.position.x)*m.facing<=0:continue
  var hit=overlap(a,b,target,radius)
  if hit.is_empty():continue
  m.targets.append(target);m.contacts.append({"move":m.move,"elapsed":m.elapsed,"target":target.character_id,"region":str(hit.shape.name),"point":str(hit.point),"damage":d.damage,"striking_part":part,"striking_side":"R","radius":radius})
  var launch:Vector3=d.launch;launch.x*=m.facing
  preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target,d.damage,launch,d.kb,hit.shape,hit.receiver,hit.point,m.actor)
  if m.move=="DuskCutter":puff(hit.point)
  held=null
func catch_near_hand():
 if held or caught_count>0:return
 var m=basics.moves;var c=view().companion;var wrist=c.point("Hand.R")
 for target in m.get_tree().get_nodes_in_group("fighters"):
  if not m.actor.can_hit(target) or (target.position.x-m.actor.position.x)*m.facing<=0:continue
  for name in ["Index.01.R","Middle.01.R","Ring.01.R","Pinky.01.R"]:
   var hit=overlap(wrist,c.point(name),target,.055)
   if hit.is_empty():continue
   held=weakref(target);caught_count+=1;puff(hit.point);return
func pull(dt:float):
 if not held:return
 var target=held.get_ref();var m=basics.moves
 if not is_instance_valid(target) or not m.actor.can_hit(target) or not target.controls_enabled or target.stocks<=0 or pulled>=PULL_CAP:held=null;return
 if (target.position.x-m.actor.position.x)*m.facing<=0:held=null;return

 var c=view().companion;var touching=false
 for name in ["Index.01.R","Middle.01.R","Ring.01.R","Pinky.01.R"]:
  if not overlap(c.point("Hand.R"),c.point(name),target,.055).is_empty():touching=true;break
 if not touching:held=null;return
 var before:Vector3=target.position
 target.move_and_collide(Vector3(-m.facing*minf(PULL_CAP-pulled,dt*.72),0,0))
 pulled+=absf(target.position.x-before.x)
func tick(previous:float,t:float):
 var m=basics.moves
 if not m.actor.is_grounded():m.cancel();return
 if m.move=="DuskCutter":
  if t>=26.0/30 and previous<=30.0/30:catch_near_hand();pull(maxf(0,minf(t,30.0/30)-maxf(previous,26.0/30)))
  if t>30.0/30:held=null
 var window:Vector2=WINDOWS[m.move]
 if t>window.x and previous<window.y:
  active_ticks+=1
  var first=maxf(previous,window.x);var last=minf(t,window.y);var n=maxi(1,int(ceil((last-first)*120)))
  present(first);var old=previous_leg if previous>=window.x and not previous_leg.is_empty() else LEG.segments(view(),"R")
  for segment in old:query(segment.a,segment.b,segment.radius,segment.part)
  for i in range(1,n+1):
   present(lerpf(first,last,float(i)/n));var now=LEG.segments(view(),"R")
   for segment in LEG.sweep(old,now):query(segment.a,segment.b,segment.radius,segment.part)
   old=now
  present(t)
 previous_foot=foot();previous_leg=LEG.segments(view(),"R");update_fx(t-previous)
func puff(p:Vector3):
 fx_origin=p;fx_age=0
 if not fx.is_empty():return
 for i in 5:
  var card=MeshInstance3D.new();var q=QuadMesh.new();q.size=Vector2(.20,.16);card.mesh=q
  var mat=ShaderMaterial.new();mat.shader=preload("res://scripts/mephisto03_mist.gdshader");card.material_override=mat;basics.moves.actor.get_parent().add_child(card);fx.append(card)
func update_fx(dt:float):
 fx_age+=dt
 for i in fx.size():
  fx[i].global_position=fx_origin+Vector3(sin(i*2.1+fx_age*4)*.065,fx_age*.16,cos(i*2.1)*.045)
  fx[i].material_override.set_shader_parameter("phase",i+fx_age)
  fx[i].material_override.set_shader_parameter("mist_color",Color(.19,.095,.055,.35*(1-smoothstep(.05,.32,fx_age))))
  fx[i].visible=fx_age<.32
func cancel():
 previous_leg.clear()
 held=null;previous_foot.clear()
 for f in fx:
  if is_instance_valid(f):f.queue_free()
 fx.clear()
 if basics and view() and view().companion:view().companion.skeleton.clear_bones_global_pose_override()
