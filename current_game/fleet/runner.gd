extends "res://scripts/fighter.gd"
var sk:Skeleton3D
var stride:=0.0
var clock:=0.0
var run_mix:=0.0
var lift:=0.0
var model:Node3D
func _build_visuals():
 super()
 for part in _visual_root.get_children(): part.free()
 look=preload("res://newcomers/index.gd").costume(character_id,costume_id)
 model=(load(look.model) if look.has("model") else _body()).instantiate();_visual_root.add_child(model) # a look may name a body of its own on this skeleton
 sk=model.find_children("*","Skeleton3D",true,false)[0]
 # He turns left by mirroring. A double-sided material then lights him inside out (dark blue),
 # so draw front faces only.
 for mi in model.find_children("*","MeshInstance3D",true,false):
  for i in mi.mesh.get_surface_count():
   var mat=mi.get_active_material(i)
   if mat is BaseMaterial3D:
    mat=mat.duplicate();mat.cull_mode=BaseMaterial3D.CULL_BACK
    if look.has("albedo") and mat.albedo_texture:mat.albedo_texture=load(look.albedo)
    mi.set_surface_override_material(i,mat)
 print("rig ",sk.get_bone_count()," ",sk.global_transform," ",sk.get_bone_global_rest(sk.find_bone("LeftHand")))
# Hooks for a fighter that shares this kit on a body of his own (RealtimeUK): his model and his kick-trail colour.
func _body()->PackedScene:return preload("res://fleet/fleety.glb")
func _cloth()->Color:return look.get("trail",CLOTH)
var look:Dictionary={} # his palette (newcomers/index.gd LOOKS); empty keys mean the original suit
# The two men share the ground kit and the specials; each has his own five air attacks. A subclass supplies
# its own data (_load_kit), routing (_air_move), poses (_air_pose) and landing (_air_touchdown).
func _load_kit()->Dictionary:return JSON.parse_string(FileAccess.get_file_as_string("res://fleet/kit.json"))
func _air_move(aim:Vector2,side:float)->String:
 if aim.y>0.1:return "Bear Market"
 if aim.y< -0.1:return "Shakedown"
 if side>0.1:return "Bounced Cheque"
 if side< -0.1:return "Kickback"
 return "Pocket Check"
func ground_speed_multiplier():return super()*1.19
# Mike-approved later kit, not the earlier One-Two/Haymaker proposal.
# Values live in kit.json; all attack routing and collision stay local to Fleety.
var kit:Dictionary={}
var move_name:=""
var move_clock:=0.0
var heading:=1.0
var direction_face:=1.0
func _input(event:InputEvent)->void:
 if event is InputEventKey and event.pressed and event.keycode in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:direction_face=facing
 super._input(event)
var connected:=false
var contacted:Dictionary={}
var double_second_started:=false
var combo_step:=0
var combo_window:=0.0
var combo_kick:="" # what follows the elbow: Double Kick (F) or Low Kick (down + F)
var combo_landed:=false # he only chases after a strike that connected
var combo_next:="" # a follow-up pressed before the current strike has landed
var last_cent:=false
var run_credit:=0.0
var reversal_used:=false
var recovery_used:=false
var counter_window:=0.0
var counter_target:Node
var counter_recognized_visual := false
const TakeoffDust = preload("res://fleet/takeoff_dust.gd")
const FX = preload("res://scripts/kit_fx.gd")
const SOUND = preload("res://scripts/fighter_sound.gd")
const CLOTH := Color(0.62, 1.0, 0.66)  # the green of his suit, for kick trails
const GOLD := Color(1.0, 0.76, 0.24)   # money: anything a Last Cent pays for
# Swing sound and loudness for each strike; the delay lands it on the kick, not the button.
# Air attacks carry their sound in the kit data ("voice"), so each man's five can differ.
const VOICE := {"Business Casual":["fleety_elbow",-11],"Low Kick":["kick_swing",-11],"Double Kick":["kick_swing",-11],"Spinning Back Kick":["spin_swing",-10],
 "Executive Decision":["spin_swing",-11],"Promotion":["kick_swing",-11],"Budget Cuts":["kick_swing",-12],"Late for Work":["fleety_dash",-10],
 "Loose Change":["fleety_pockets",-11],"Overdraft":["fleety_dash",-9],"Corporate Ladder":["fleety_rise",-10]}
var fx
var cent_tell:MeshInstance3D # the coin he is saving, so a Last Cent can be seen
var cent_was:=false
var pad_axis:=0.0
var ghost:TakeoffDust
# Visual-only carry through the recovery flight; never gates movement or contact.
var ladder_visual_clock := -1.0
# [tumble job] launch tumble and mid-air jump poses live in fleet/reactions.gd (looks only; three hook lines here)
var reactions = preload("res://fleet/reactions.gd").new()
func _fire_air_cushion()->void:super();reactions.second_jump() # [tumble job] the second jump starts its animation
var air_name:=""   # the air attack being drawn; it outlives the hit by a moment so a landing can ease out of it
var air_clock:=0.0
var air_land:=-1.0 # seconds since he landed in the middle of one
var air_up:=false  # he has left the floor during this one
var air_shoved:=false
var air_coins:=0
var linings:Array[MeshInstance3D]=[]
var lining_plain:StandardMaterial3D
var lining_bright:StandardMaterial3D
func _ready():
 super()
 kit=_load_kit()
 ghost=preload("res://fleet/takeoff_dust.gd").new();add_child(ghost)
 fx=FX.of(self)
 if kit.has("Pocket Check"):_make_linings()
 cent_tell=MeshInstance3D.new();cent_tell.name="LastCent";cent_tell.mesh=fx.meshes.coin;cent_tell.material_override=FX.material(GOLD,false)
 cent_tell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;cent_tell.top_level=true;cent_tell.visible=false;add_child(cent_tell)
func _voice(strike:String):
 if kit[strike].has("voice"):SOUND.play(self,kit[strike].voice[0],kit[strike].voice[1],maxf(0.0,float(kit[strike].active[0])-0.08))
 if VOICE.has(strike):SOUND.play(self,VOICE[strike][0],VOICE[strike][1],maxf(0.0,float(kit[strike].active[0])-0.08))
 if strike=="Double Kick":SOUND.play(self,"kick_swing",-10,float(kit[strike].second[0])-0.08)
func _short_eligible(action:String)->bool:
 if action=="attack" and combo_open():return true
 if action=="special" and move_name=="Overdraft" and last_cent and not reversal_used and controls_enabled:return true
 return super._short_eligible(action)
# Elbow, then a kick. With a Last Cent saved, one more F adds the spinning back kick.
func combo_open()->bool:
 return move_name=="Business Casual" and combo_window>0 and combo_step<3 and (combo_step<2 or last_cent) and hitstun<=0 and controls_enabled
func combo_ready()->float: # let each strike land before the next one replaces it
 return float(strike_data().get("second",strike_data().active)[1])
func strike_data()->Dictionary:
 if move_name=="Business Casual" and combo_step==2:return kit[combo_kick]
 if move_name=="Business Casual" and combo_step==3:return kit["Spinning Back Kick"]
 return kit[move_name]
func advance_combo():
 combo_step+=1;combo_landed=connected
 if combo_step==2:combo_kick=combo_next
 else:last_cent=false
 combo_next="";move_clock=0;contacted.clear();connected=false;double_second_started=false
 _voice(combo_kick if combo_step==2 else "Spinning Back Kick")
 combo_window=float(strike_data().duration)+0.12
 attack_cooldown=float(strike_data().duration);last_move="Business Casual"
func basic_attack(aim:Vector2,air:bool):
 if combo_open():
  combo_next="Low Kick" if aim.y>0.1 else "Double Kick"
  if move_clock>=combo_ready():advance_combo()
  return
 # The movement layer replays a press made during landing lag. Acting on it here as well
 # turned one tap into the elbow plus a kick.
 if attack_cooldown>0 or landing_lag>0 or move_name!="" or hitstun>0 or not controls_enabled:return
 if revival and not revival.permit_attack():return
 if control_type!="human":direction_face=facing
 var side:=aim.x*(direction_face if absf(aim.x)>0.1 else float(facing))
 var name:=""
 if air:
  name=_air_move(aim,side)
 else:
  if aim.y>0.1:name="Budget Cuts"
  elif aim.y< -0.1:name="Promotion"
  elif side>0.1:name="Late for Work" if absf(velocity.x)>6.3 else "Executive Decision"
  else:name="Business Casual"
 if name=="Business Casual":combo_step=1;combo_window=0.60;combo_next=""
 if side< -0.1:facing=direction_face
 begin_move(name)
func start_special(aim:Vector2):
 if move_name=="Overdraft" and last_cent and not reversal_used and aim.x*heading< -0.1:
  last_cent=false;reversal_used=true;heading=-heading;facing=heading;move_clock=0.05;contacted.clear();connected=false;attack_cooldown=float(kit["Overdraft"].duration);last_move="Overdraft"
  _voice("Overdraft")
  return
 if attack_cooldown>0 or landing_lag>0 or move_name!="" or hitstun>0 or not controls_enabled:return
 if revival and not revival.permit_attack():return
 var name:="Loose Change"
 if aim.y>0.1:name="Insufficient Funds"
 elif aim.y< -0.1:name="Corporate Ladder"
 elif absf(aim.x)>0.1:name="Overdraft"
 if name=="Corporate Ladder" and recovery_used and not is_grounded():return
 begin_move(name)
 if name=="Insufficient Funds":counter_window=0.27
 if name=="Corporate Ladder":
  recovery_used=true;velocity.y=11.5 if last_cent else 9.0
  if last_cent:last_cent=false
func begin_move(name:String):
 move_name=name;last_move=name;move_clock=0;heading=facing;connected=false;contacted.clear();double_second_started=false;reversal_used=false
 air_name=name if kit[name].has("air") else "";air_clock=0.0;air_land=-1.0;air_up=false;air_shoved=false;air_coins=0
 counter_recognized_visual=false
 ladder_visual_clock=0.0 if name=="Corporate Ladder" else -1.0
 attack_cooldown=float(kit[name].duration)
 _voice(name)
 if name=="Corporate Ladder":
  if is_grounded():fx.dust(global_position,0.0,6)
  if last_cent:fx.ring(global_position+Vector3.UP*0.06,0.25,1.1,0.32,GOLD,true)
 if name=="Late for Work":fx.dust(global_position-Vector3(heading*0.3,0,0),-heading,6)
 if name=="Overdraft":
  velocity.x=heading*12.5
  if is_grounded():
   var heel:=global_position
   for foot in ["LeftFoot","RightFoot"]:
    var p:=sk.to_global(sk.get_bone_global_pose(sk.find_bone(foot)).origin)
    if (p.x-heel.x)*heading<0:heel=p
   heel.y=global_position.y+0.035;ghost.burst(heel,heading)
 if name=="Late for Work":velocity.x=heading*9.8;velocity.y=4.8
func receive_hit(hit_damage:float,direction:Vector3,base_knockback:float)->void:
 if move_name=="Insufficient Funds" and counter_window>0 and hit_damage>0 and controls_enabled:
  counter_target=hit_source
  counter_recognized_visual=true
  counter_blocked_hit=true;last_cent=true;counter_window=0;move_clock=0.13
  # Only a checked hit rings; an empty guard stays silent.
  SOUND.play(self,"fleety_check",-6);SOUND.play(self,"kick_swing",-10,0.03)
  var shin:=_limb_at("LeftLeg").lerp(_limb_at("LeftFoot"),0.4)+Vector3(0,0,0.3)
  fx.ring(shin,0.12,0.62,0.22,GOLD);fx.burst(shin,8,0.7,0.2,GOLD)
  return
 move_name="";air_name="";combo_window=0;counter_window=0;ghost.visible=false;ladder_visual_clock=-1.0;counter_recognized_visual=false
 super.receive_hit(hit_damage,direction,base_knockback)
func reset_fighter(new_spawn:Vector3,reset_stocks:=false)->void:
 super.reset_fighter(new_spawn,reset_stocks)
 _end_pass()
 move_name="";air_name="";combo_step=0;combo_window=0;last_cent=false;run_credit=0;recovery_used=false;counter_window=0;ladder_visual_clock=-1.0;counter_recognized_visual=false
 if ghost:ghost.visible=false
 if fx:fx.clear()
 cent_was=false;pad_axis=0.0
# Where an air attack's limb strikes: the ball of the foot, the palm, or the joint itself (elbow, knee).
func _strike_point(limb:String)->Vector3:
 var p:=_limb_at(limb)
 if limb.ends_with("Foot"):p=p.lerp(_limb_at(limb.replace("Foot","ToeBase")),0.7)
 elif limb.ends_with("Hand"):p+=(p-_limb_at(limb.replace("Hand","ForeArm"))).normalized()*0.10
 p.z=0;return p
func _nearest_on(target:Node,center:Vector3,reach:float)->Array: # [capsule, closest point] or []
 for c in target.get_hurtbox_shapes():
  if not c is CollisionShape3D or c.disabled or not c.shape is CapsuleShape3D:continue
  var half=Vector3.UP*maxf(0,c.shape.height*0.5-c.shape.radius)
  var point=Geometry3D.get_closest_point_to_segment(center,c.to_global(-half),c.to_global(half))
  if center.distance_to(point)<=reach+c.shape.radius*maxf(c.global_basis.x.length(),c.global_basis.z.length()):return [c,point]
 return []
# Air attacks read what they do from the kit data:
#  limbs   the bones that strike                        sour    [distance, damage, push] for a target closer than that
#  around  hits on either side of him                   behind  hits behind him only
#  launch  [away from him, up]                          through the target is sent the way he faces, past him
#  recoil  [forward, up] his own speed when it lands (0 leaves that direction alone)
#  shove   [time, forward, up] his own speed at that moment
#  dive    [time, fall speed]                           low     his hands reach below his feet: kept out of the floor on the way down
func _air_contact(data:Dictionary):
 sk.force_update_all_bone_transforms()
 var side:float=-heading if data.get("behind",false) else heading
 for target in get_tree().get_nodes_in_group("fighters"):
  if not can_hit(target) or target in contacted:continue
  var way:float=signf(target.global_position.x-global_position.x)
  if way==0.0:way=side
  if not data.get("around",false) and way!=side:continue
  for limb in data.limbs:
   var center:=_strike_point(limb)
   var found:=_nearest_on(target,center,float(data.radius))
   if found.is_empty():continue
   var damage:float=float(data.damage);var push:float=float(data.push)
   if data.has("sour") and absf(target.global_position.x-global_position.x)<float(data.sour[0]):damage=float(data.sour[1]);push=float(data.sour[2])
   var first:=not connected
   connected=true;contacted[target]=true
   fx.burst(center.lerp(found[1],0.5)+Vector3(0,0,0.4),7 if damage>=8 else 5,0.62 if damage>=8 else 0.42,0.18,_cloth())
   var launch:Array=data.get("launch",[1.0,0.28])
   preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target,damage,Vector3((heading if data.get("through",false) else way)*float(launch[0]),float(launch[1]),0),push,found[0],found[1],center,self)
   if data.get("through",false):_let_pass(target)
   if first and data.has("recoil"):
    if float(data.recoil[0])!=0.0:velocity.x=heading*float(data.recoil[0])
    if float(data.recoil[1])!=0.0:velocity.y=float(data.recoil[1])
   break
# A target that is sent past him must not stop against his own body: the two stop colliding for a moment.
var pass_target:Node
var pass_clock:=0.0
func _let_pass(target:Node):
 _end_pass()
 pass_target=target;pass_clock=0.45
 add_collision_exception_with(target);target.add_collision_exception_with(self)
func _end_pass():
 if is_instance_valid(pass_target):
  remove_collision_exception_with(pass_target);pass_target.remove_collision_exception_with(self)
 pass_target=null;pass_clock=0.0
func contact(counter:=false):
 if not kit.has(move_name):return
 var data:Dictionary=strike_data()
 if data.has("air"):_air_contact(data);return
 var bone_name:String=data.limb
 var bone:=sk.find_bone(bone_name)
 if bone<0:return
 sk.force_update_all_bone_transforms()
 var center:Vector3=sk.global_transform*sk.get_bone_global_pose(bone).origin
 var strike_heading:float=heading
 center.x+=strike_heading*(0.15 if bone_name.ends_with("Hand") else 0.24)
 center.z=0 # animated limb projected onto combat plane; receiver remains untouched
 var reach:float=float(data.radius)
 for target in get_tree().get_nodes_in_group("fighters"):
  if not can_hit(target) or (target.global_position.x-global_position.x)*strike_heading<=0:continue
  if target in contacted:return
  for c in target.get_hurtbox_shapes():
   if not c is CollisionShape3D or c.disabled or not c.shape is CapsuleShape3D:continue
   var half=Vector3.UP*maxf(0,c.shape.height*0.5-c.shape.radius)
   var point=Geometry3D.get_closest_point_to_segment(center,c.to_global(-half),c.to_global(half))
   if center.distance_to(point)>reach+c.shape.radius*maxf(c.global_basis.x.length(),c.global_basis.z.length()):continue
   connected=true;contacted[target]=true
   var hard:=float(data.damage)>=8
   fx.burst(center.lerp(point,0.5)+Vector3(0,0,0.4),7 if hard else 5,0.62 if hard else 0.42,0.18,GOLD if combo_step==3 and move_name=="Business Casual" else _cloth())
   var rise:=0.85 if move_name in ["Promotion","Corporate Ladder"] else (-0.4 if move_name=="Budget Cuts" else 0.28)
   var damage:float=float(data.damage)
   preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target,damage,Vector3(strike_heading,rise,0),float(data.first_push) if data.has("second") and not double_second_started else float(data.push),c,point,center,self)
   return
func _limb_at(bone:String)->Vector3:
 return sk.global_transform*sk.get_bone_global_pose(sk.find_bone(bone)).origin
# A ribbon behind the striking leg while it can hit. Knee to toe, sampled from the drawn pose.
func _kick_trail():
 if move_name=="" or not kit.has(move_name) or counter_hitstop>0:return
 var data:Dictionary=strike_data();var window:Array=data.active
 if data.has("second") and move_clock>=float(data.second[0])-0.05:window=data.second
 if move_clock<float(window[0])-0.04 or move_clock>float(window[1])+0.02:return
 if move_name=="Insufficient Funds" and not counter_recognized_visual and move_clock<0.13:return
 var limb:String=data.limb
 var paid:bool=(move_name=="Business Casual" and combo_step==3) or reversal_used
 var tint:=GOLD if paid else _cloth()
 if limb.ends_with("Hand"):fx.ribbon_point(_limb_at(limb.replace("Hand","ForeArm"))+Vector3(0,0,0.25),_strike_point(limb)+Vector3(0,0,0.25),tint,0.10);return
 if data.has("air") and limb.ends_with("ForeArm"):fx.ribbon_point(_limb_at(limb.replace("ForeArm","Arm"))+Vector3(0,0,0.25),_limb_at(limb)+Vector3(0,0,0.25),tint,0.10);return
 if limb=="LeftForeArm":fx.ribbon_point(_limb_at("LeftArm")+Vector3(0,0,0.25),_limb_at("LeftForeArm")+Vector3(heading*0.1,0,0.25),tint,0.09);return
 var side:="Left" if limb.begins_with("Left") else "Right"
 if limb.ends_with("Leg"):fx.ribbon_point(_limb_at(side+"UpLeg")+Vector3(0,0,0.25),_limb_at(side+"Leg")+Vector3(heading*0.12,0,0.25),tint,0.11)
 else:fx.ribbon_point(_limb_at(side+"Leg").lerp(_limb_at(side+"Foot"),0.35)+Vector3(0,0,0.25),_limb_at(side+"ToeBase")+Vector3(0,0,0.25),tint,0.12)
# The coin spins by his shoulder while he has one, pops up when earned and tumbles away when spent.
func _show_cent(dt:float):
 var at:=global_position+Vector3(-facing*0.42,1.98+0.04*sin(clock*3.0),0.1)
 if last_cent!=cent_was:
  if last_cent:SOUND.play(self,"coin_earn",-14);fx.coin(global_position+Vector3(0,1.2,0.3),at,0.28)
  elif controls_enabled and hitstun<=0 and move_name!="":
   SOUND.play(self,"coin_spend",-13);fx.coin(at,at+Vector3(-heading*0.9,-0.7,0.2),0.42);fx.burst(at,6,0.5,0.2,GOLD)
  cent_was=last_cent
 cent_tell.visible=last_cent and controls_enabled and stocks>0 and hitstun<=0
 if cent_tell.visible:cent_tell.global_transform=Transform3D(Basis(Vector3.UP,clock*4.5)*Basis(Vector3.RIGHT,PI*0.5)*Basis.from_scale(Vector3.ONE*0.075),at)
# Pads never reach _input's key check, so back attacks need the turn noted here.
func _note_pad_turn():
 if control_type!="human" or input_device<0:return
 var raw:Dictionary=_read_raw_controls(0)
 var axis:=float(int(raw.right or _pending_short.has("right"))-int(raw.left or _pending_short.has("left")))
 if axis!=pad_axis and axis!=0.0:direction_face=facing
 pad_axis=axis
func _physics_process(dt):
 if pass_target:
  pass_clock-=dt
  if pass_clock<=0 or not is_instance_valid(pass_target):_end_pass()
 _note_pad_turn()
 # direction_face remembers which way he faced when a direction was pressed, so back + F
 # still reads as a back attack. Once he is standing, or running the new way, that is stale.
 if is_grounded() and (velocity.x*facing>6.3 or absf(velocity.x)<0.5):direction_face=facing
 if move_name=="Business Casual" and move_clock<(0.12 if combo_step==1 else 0.30) and is_grounded():
  var origin:=global_position+Vector3(heading*0.5,0.35,0)
  var query:=PhysicsRayQueryParameters3D.create(origin,origin+Vector3.DOWN*0.85)
  query.exclude=[get_rid()]
  if get_world_3d().direct_space_state.intersect_ray(query):velocity.x=heading*(4.4 if combo_step==1 else 4.2 if combo_landed else 1.4)
 super(dt)
 if ledge_grab and ledge_grab.active():
  cent_tell.visible=false;ghost.advance(dt);ledge_grab.pose();_dress();return
 # Landing ends an air attack: the hit is over and the pose eases out (see pose()).
 if move_name!="" and kit[move_name].has("air"):
  if not is_grounded():air_up=true
  elif air_up:
   var landed:=move_name
   move_name="";air_land=0.0;_air_touchdown(landed)
 if is_grounded() and move_name!="Corporate Ladder":recovery_used=false
 clock+=dt
 stride+=absf(velocity.x)*dt*2.28
 run_mix=move_toward(run_mix,clampf(absf(velocity.x)/6,0,1),dt*10)
 lift=move_toward(lift,0 if is_grounded() else 1,dt*11)
 if not controls_enabled or hitstun>0:
  move_name="";combo_window=0;counter_window=0;ladder_visual_clock=-1.0;counter_recognized_visual=false
 combo_window=maxf(0,combo_window-dt)
 counter_window=maxf(0,counter_window-dt)
 if move_name!="":
  move_clock+=dt
  if move_name=="Overdraft":
   velocity.x=heading*12.5*(1.0-smoothstep(0.32,0.49,move_clock))
  elif move_name=="Late for Work":velocity.x=heading*9.8*(1.0-smoothstep(0.29,0.53,move_clock))
  elif move_name=="Corporate Ladder" and not is_grounded() and move_clock<0.42:
   velocity.y=maxf(velocity.y,3.8 if move_clock<0.23 else 1.4)
  elif kit[move_name].has("air"):
   var air:Dictionary=kit[move_name]
   if air.has("dive") and move_clock>float(air.dive[0]):velocity.y=minf(velocity.y,-float(air.dive[1]))
   if air.has("shove") and not air_shoved and move_clock>=float(air.shove[0]):
    air_shoved=true;velocity.x=heading*float(air.shove[1]);velocity.y=maxf(velocity.y,float(air.shove[2]))
  if combo_next!="" and combo_open() and move_clock>=combo_ready():advance_combo()
  var data:Dictionary=strike_data()
  if move_clock>=float(data.duration) and not combo_open():move_name=""
  else:
   facing=heading
   var second:bool=data.has("second") and move_clock>=float(data.second[0])
   if second and not double_second_started:
    double_second_started=true;contacted.clear()
   var window:Array=data.second if second else data.active
   if move_clock>=float(window[0]) and move_clock<=float(window[1]):
    if move_name!="Insufficient Funds" or counter_recognized_visual:contact() # only a checked hit earns the kick
 if move_name!="Insufficient Funds":counter_recognized_visual=false
 if air_name!="":
  if move_name==air_name:air_clock=move_clock
  elif air_land>=0 and hitstun<=0 and controls_enabled:
   air_land+=dt;air_clock+=dt
   if air_land>0.10:air_name=""
  else:air_name=""
 ghost.advance(dt)
 if not last_cent and move_name!="Overdraft" and is_grounded() and absf(velocity.x)>6.4:
  run_credit+=dt
  if run_credit>=0.52:last_cent=true;run_credit=0
 _visual_root.scale=Vector3(facing,1,1)
 if ladder_visual_clock>=0:
  ladder_visual_clock+=dt
  if move_name!="Corporate Ladder" and is_grounded() and ladder_visual_clock>0.81:ladder_visual_clock=-1.0
 pose()
 preload("res://scripts/posed_taunt.gd").apply(self)
 if ledge_grab and move_name=="":ledge_grab.fade()
 _kick_trail();_show_cent(dt)
func cancel_for_ledge():
 move_name="";air_name="";combo_window=0;combo_next="";counter_window=0;attack_cooldown=0;ladder_visual_clock=-1.0;counter_recognized_visual=false;recovery_used=false
func aim_bone(id,axis,goal):
 var i=sk.find_bone(id);var t=sk.get_bone_global_pose(i)
 t.basis=Basis(Quaternion((t.basis*axis).normalized(),goal.normalized()))*t.basis
 sk.set_bone_global_pose(i,t)
# Running dropkick: both boots forward, torso thrown back.
func _kick_aim(from_bone:String,to_bone:String,world_dir:Vector3,weight:float):
 var i:=sk.find_bone(from_bone);var p:=sk.get_bone_global_pose(i)
 var segment:Vector3=(sk.get_bone_global_pose(sk.find_bone(to_bone)).origin-p.origin).normalized()
 var aim:Vector3=(sk.global_basis.inverse()*world_dir).normalized()
 p.basis=Basis(Quaternion.IDENTITY.slerp(Quaternion(segment,aim),weight))*p.basis
 sk.set_bone_global_pose(i,p);sk.force_update_all_bone_transforms()
func _dropkick_pose():
 var reach:=smoothstep(0.025,0.115,move_clock)*(1.0-smoothstep(0.29,0.47,move_clock))
 _kick_aim("Spine","Spine01",Vector3(-heading*0.88,0.50,0.05),reach)
 for side in ["Left","Right"]:
  var step:=1.0 if side=="Left" else -1.0
  _kick_aim(side+"UpLeg",side+"Leg",Vector3(heading,0.12+step*0.16,step*0.16),reach)
  _kick_aim(side+"Leg",side+"Foot",Vector3(heading,-0.16+step*0.09,step*0.12),reach)
  _kick_aim(side+"Foot",side+"ToeBase",Vector3(heading*0.72,0.62,step*0.12),reach)
  _kick_aim(side+"Arm",side+"ForeArm",Vector3(-heading*0.74,-0.43,step*0.68),reach)
  _kick_aim(side+"ForeArm",side+"Hand",Vector3(-heading*0.42,0.81,step*0.25),reach)
func _hold(from:float,full:float,ease:float,done:float)->float:
 return smoothstep(from,full,move_clock)*(1.0-smoothstep(ease,done,move_clock))
# Directions are (toward the opponent, up, toward the camera).
func _limb(upper:String,lower:String,end:String,a:Vector3,b:Vector3,weight:float):
 _kick_aim(upper,lower,Vector3(a.x*heading,a.y,a.z),weight);_kick_aim(lower,end,Vector3(b.x*heading,b.y,b.z),weight)
func _combo_pose():
 var leg:="Right";var strike:=0.0;var thigh:=Vector3.ZERO;var shin:=Vector3.ZERO;var torso:=Vector3(0.1,1,0)
 var whole:=_hold(0.0,0.07,float(strike_data().duration)*0.72,float(strike_data().duration))
 if combo_step==1:
  strike=_hold(0.015,0.085,0.19,0.31)
  # Turn the lead shoulder in and lean behind it, so the elbow travels.
  model.rotation.y-=0.5*strike;sk.force_update_all_bone_transforms()
  _kick_aim("Spine02","Spine01",Vector3(heading*0.52,1,0),strike)
  # Point of the elbow leads; the fist folds back to his own cheek.
  _limb("LeftArm","LeftForeArm","LeftHand",Vector3(1.0,0.16,0.02),Vector3(-0.80,0.30,0.42),strike)
  _limb("RightArm","RightForeArm","RightHand",Vector3(0.35,-0.8,-0.2),Vector3(0.45,0.9,0.1),strike)
  return
 if combo_step==3:
  leg="Left";strike=_hold(0.10,0.20,0.32,0.48)
  model.rotation.y+=TAU*smoothstep(0.0,0.24,move_clock)
  sk.force_update_all_bone_transforms()
  thigh=Vector3(1,0.02,0.05);shin=Vector3(1,0.10,0.0);torso=Vector3(-0.72,0.75,0)
 elif combo_kick=="Low Kick":
  strike=_hold(0.03,0.125,0.26,0.42)
  thigh=Vector3(0.80,-0.62,0.22);shin=Vector3(1,-0.52,0.08);torso=Vector3(-0.22,1,0)
 else:
  # Same leg twice: body, fold at the knee, then head.
  strike=_hold(0.02,0.105,0.44,0.57)
  var fold:=_hold(0.20,0.255,0.265,0.32)
  var high:=smoothstep(0.23,0.32,move_clock)
  thigh=Vector3(1,-0.02,0.12).lerp(Vector3(0.86,0.52,0.10),high)
  shin=Vector3(1,0.02,0.05).lerp(Vector3(0.9,0.62,0.04),high).lerp(Vector3(-0.35,-0.8,0.1),fold)
  torso=Vector3(-0.30,1,0).lerp(Vector3(-0.62,0.85,0),high)
 var stand:="Left" if leg=="Right" else "Right"
 _kick_aim("Spine02","Spine01",Vector3(torso.x*heading,torso.y,torso.z),strike)
 _limb(stand+"UpLeg",stand+"Leg",stand+"Foot",Vector3(0.10,-1,0.04),Vector3(-0.16,-1,0),whole)
 _limb(leg+"UpLeg",leg+"Leg",leg+"Foot",thigh,shin,strike)
 _kick_aim(leg+"Foot",leg+"ToeBase",Vector3(heading*0.55,0.8,0.1),strike)
 # Guard stays up while he kicks.
 for side in ["Left","Right"]:
  _limb(side+"Arm",side+"ForeArm",side+"Hand",Vector3(0.42,-0.75,0.22 if side=="Left" else -0.22),Vector3(0.38,0.95,0.0),whole*0.85)
 _plant(stand,whole)
# Keep the standing foot on the floor.
func _plant(stand:String,whole:float):
 var foot:=sk.find_bone(stand+"Foot")
 var sink:float=(sk.global_transform*sk.get_bone_global_pose(foot)).origin.y-global_position.y-sk.get_bone_global_rest(foot).origin.y
 if is_grounded():model.position.y-=sink*whole
# The three G moves: push kick, flying knee, shin check into a side kick.
func _special_pose():
 if move_name=="Loose Change":
  var push:=_hold(0.055,0.125,0.21,0.34)
  _limb("LeftUpLeg","LeftLeg","LeftFoot",Vector3(0.08,-1,0.05),Vector3(-0.14,-1,0),push)
  _kick_aim("Spine02","Spine01",Vector3(-heading*0.36,1,0),push)
  _limb("RightUpLeg","RightLeg","RightFoot",Vector3(1,0.02,0.10),Vector3(1,0.03,0.03),push)
  _kick_aim("RightFoot","RightToeBase",Vector3(heading*0.25,1,0.05),push)
  _plant("Left",push)
 elif move_name=="Overdraft":
  var knee:=_hold(0.0,0.085,0.37,0.49)
  _kick_aim("Spine02","Spine01",Vector3(heading*0.30,1,0),knee)
  _limb("LeftUpLeg","LeftLeg","LeftFoot",Vector3(1,0.42,0.08),Vector3(-0.42,-1,0.04),knee)
  _limb("RightUpLeg","RightLeg","RightFoot",Vector3(-0.50,-1,0.02),Vector3(-1,-0.42,0),knee)
  _kick_aim("RightFoot","RightToeBase",Vector3(-heading*0.8,-0.7,0),knee)
  _limb("LeftArm","LeftForeArm","LeftHand",Vector3(0.45,-0.75,0.25),Vector3(0.35,1,0),knee)
  _limb("RightArm","RightForeArm","RightHand",Vector3(-0.35,-0.85,-0.25),Vector3(0.55,-0.5,0),knee)
  if is_grounded():model.position.y+=0.10*knee # a skimming hop; the dash itself is unchanged
 elif move_name=="Insufficient Funds":
  var check:=_hold(0.0,0.05,0.27,0.40)
  var kick:=_hold(0.13,0.185,0.30,0.41) if counter_recognized_visual else 0.0
  _limb("RightUpLeg","RightLeg","RightFoot",Vector3(0.06,-1,-0.04),Vector3(-0.12,-1,0),check)
  _kick_aim("Spine02","Spine01",Vector3(-heading*lerpf(0.05,0.50,kick),1,0),check)
  _limb("LeftUpLeg","LeftLeg","LeftFoot",Vector3(0.85,0.12,0.30).lerp(Vector3(1,0.16,0.06),kick),Vector3(0.10,-1,0.10).lerp(Vector3(1,0.20,0.02),kick),check)
  _kick_aim("LeftFoot","LeftToeBase",Vector3(heading*0.6,lerpf(-0.3,0.7,kick),0.1),check)
  for side in ["Left","Right"]:
   _limb(side+"Arm",side+"ForeArm",side+"Hand",Vector3(0.62,-0.30,0.24 if side=="Left" else -0.24),Vector3(0.12,1,0),check)
  _plant("Right",check)
func pose():
 sk.reset_bone_poses()
 model.rotation=Vector3.ZERO # an air attack may have tipped the whole body
 var run=run_mix*(1-lift);var wave=sin(clock*4.6)
 var ladder_pose:=clampf(ladder_visual_clock/0.035,0,1) if ladder_visual_clock>=0 else 0.0
 if is_grounded() and move_name!="Corporate Ladder":ladder_pose*=1.0-smoothstep(0.68,0.81,ladder_visual_clock)
 var active:=0.0
 if move_name!="" and kit.has(move_name):
  var window:Array=kit[move_name].active
  active=smoothstep(float(window[0])-0.065,float(window[0])+0.02,move_clock)*(1-smoothstep(float(window[1]),float(window[1])+0.14,move_clock))
 var snap:=0.0 if move_name!="Business Casual" else smoothstep(0.0,0.08,move_clock)*(1.0-smoothstep(0.7,1.0,move_clock/float(strike_data().duration)))
 model.position.x=0.14*snap+0.12*active if move_name in ["Overdraft","Late for Work"] else 0.17*snap
 model.rotation.y=1.03+0.25*run-0.22*snap+(active*PI*1.8 if move_name=="Executive Decision" else 0.0)
 model.position.y=-0.10+0.016*wave+run*(0.02-0.05*cos(stride*2))
 var spine=sk.find_bone("Spine02");var t=sk.get_bone_global_pose(spine)
 t.basis=Basis(Vector3.RIGHT,0.15+run*0.27+lift*0.13+wave*0.024-minf(hitstun*3,0.52))*t.basis;sk.set_bone_global_pose(spine,t)
 for s in [1.0,-1.0]:
  var side="Left" if s>0 else "Right"
  var cycle=s*sin(stride);var fold=maxf(0,s*cos(stride))
  var thigh=lerpf(0.38+s*0.33,0.32+0.75*cycle,run)
  var calf=lerpf(-0.38+s*0.33,-0.36+0.61*cycle-1.18*fold,run)
  thigh=lerpf(thigh,0.74+s*0.59,lift);calf=lerpf(calf,-0.91+s*0.54,lift)
  aim_bone(side+"UpLeg",Vector3.UP,Vector3(s*0.13,-cos(thigh),sin(thigh)))
  aim_bone(side+"Leg",Vector3.UP,Vector3(s*0.1,-cos(calf),sin(calf)))
  var foot=sk.find_bone(side+"Foot");var tr=sk.get_bone_global_pose(foot);tr.basis=sk.get_bone_global_rest(foot).basis;sk.set_bone_global_pose(foot,tr)
  var arm=Vector3(0.23*s,-0.71,0.56+0.26*s).lerp(Vector3(0.25*s,-0.68,-cycle*1.32-0.28),run+lift*0.7)
  var fore=Vector3(-0.33*s,0.87,0.59+0.28*s).lerp(Vector3(-0.23*s,0.1-cycle*0.8,1),run+lift*0.62)
  if move_name in ["Executive Decision","Promotion","Budget Cuts","Corporate Ladder"]:
   var kicking:bool=(s>0) if move_name not in ["Executive Decision","Budget Cuts"] else (s<0)
   if kicking:
    var low:=move_name=="Budget Cuts"
    var high:=move_name in ["Promotion","Corporate Ladder"]
    var ankle_goal:=Vector3(0.38 if low else 0.22, -0.8 if low else (0.6 if high else -0.12), 0.72)
    var thigh_goal:=Vector3(0.48,-0.24 if not low else -0.79,0.85)
    aim_bone(side+"UpLeg",Vector3.UP,thigh_goal.lerp(Vector3(s*0.13,-cos(thigh),sin(thigh)),1-active))
    aim_bone(side+"Leg",Vector3.UP,ankle_goal.lerp(Vector3(s*0.1,-cos(calf),sin(calf)),1-active))
  # Keep the striking left foot's active trajectory untouched; the free leg steps.
  if move_name=="Corporate Ladder" or ladder_pose>0:
   if s<0:
    aim_bone(side+"UpLeg",Vector3.UP,Vector3(0.22,-0.89,0.39).lerp(Vector3(s*0.13,-cos(thigh),sin(thigh)),1-ladder_pose))
    aim_bone(side+"Leg",Vector3.UP,Vector3(-0.24,-0.91,-0.34).lerp(Vector3(s*0.1,-cos(calf),sin(calf)),1-ladder_pose))
   elif move_name!="Corporate Ladder" or move_clock>float(kit["Corporate Ladder"].active[1]):
    aim_bone(side+"UpLeg",Vector3.UP,Vector3(0.44,-0.2,0.87).lerp(Vector3(s*0.13,-cos(thigh),sin(thigh)),1-ladder_pose))
    aim_bone(side+"Leg",Vector3.UP,Vector3(0.2,0.5,0.83).lerp(Vector3(s*0.1,-cos(calf),sin(calf)),1-ladder_pose))
   arm=arm.lerp(Vector3(s*0.28,0.79,0.56),ladder_pose)
   fore=fore.lerp(Vector3(s*0.18,0.95,0.18),ladder_pose)
  if move_name=="Loose Change" and s>0:
   # The empty-pocket pat is over before the first damage-active frame.
   var pocket:=1.0-smoothstep(0.055,0.10,move_clock)
   arm=arm.lerp(Vector3(0.36,-0.91,0.08),pocket)
   fore=fore.lerp(Vector3(-0.42,-0.86,0.09),pocket)
  if move_name=="Loose Change" and s<0:
   # The non-striking hand stays on the other pocket while he kicks.
   var held_pocket:=1.0-smoothstep(0.22,0.33,move_clock)
   arm=arm.lerp(Vector3(-0.36,-0.91,0.08),held_pocket)
   fore=fore.lerp(Vector3(0.42,-0.86,0.09),held_pocket)
  aim_bone(side+"Arm",Vector3.UP,arm);aim_bone(side+"ForeArm",Vector3.UP,fore)
 # Follow the supporting sole, leaving a short flight phase on each stride.
 var sole:=10.0
 for id in ["LeftFoot","RightFoot"]:
  var foot=sk.find_bone(id)
  sole=minf(sole,sk.get_bone_global_pose(foot).origin.y-sk.get_bone_global_rest(foot).origin.y)
 model.position.y=lerpf(-sole+run*0.125*pow(sin(stride),4),model.position.y,lift)
 if move_name=="Late for Work":_dropkick_pose()
 if move_name=="Business Casual":_combo_pose()
 if move_name in ["Loose Change","Overdraft","Insufficient Funds"]:_special_pose()
 if air_name!="":
  _air_pose(air_name,air_clock,1.0 if air_land<0 else 1.0-smoothstep(0.0,0.10,air_land))
  _air_floor()
 _dress()
 _support_fix()
 reactions.pose(self) # [tumble job] launched: tuck and roll; second jump: knees up, legs down. Bones only.
# A standing (non-attacking) foot that the pose pushes under the floor is lifted back to it by bending its own leg.
# The body, the attacking foot and all timing stay exactly as they were.
func _sole_err(side:String)->float:
 var base:float=sk.global_transform.origin.y-global_position.y;var e:=10.0
 for id in [side+"Foot",side+"ToeBase"]:
  var b:=sk.find_bone(id);e=minf(e,base+sk.get_bone_global_pose(b).origin.y-sk.get_bone_global_rest(b).origin.y)
 return e
func _support_fix():
 if not is_grounded() or move_name=="" or not kit.has(move_name):return
 var limb:=str(strike_data().limb)
 for side in ["Left","Right"]:
  if limb.begins_with(side) and (limb.ends_with("Foot") or limb.ends_with("Leg")):continue
  if _sole_err(side)>=-0.001:continue
  var ft:=sk.find_bone(side+"Foot");var tr:Transform3D=sk.get_bone_global_pose(ft);tr.basis=sk.get_bone_global_rest(ft).basis;sk.set_bone_global_pose(ft,tr)
  var e:=_sole_err(side)
  if e>=-0.001:continue
  var up:=sk.find_bone(side+"UpLeg");var lo:=sk.find_bone(side+"Leg")
  var TU:Transform3D=sk.get_bone_global_pose(up);var TL:Transform3D=sk.get_bone_global_pose(lo)
  var H:=TU.origin;var K:=TL.origin;var A:=tr.origin;var T:=A+Vector3(0,-e,0)
  var l1:=(K-H).length();var l2:=(A-K).length();var dist:=clampf((T-H).length(),absf(l1-l2)+0.0001,(l1+l2)*0.9995);var u:=(T-H).normalized()
  var a1:=(l1*l1-l2*l2+dist*dist)/(2.0*dist);var h:=sqrt(maxf(l1*l1-a1*a1,0.0))
  var pole:=(K-H)-u*(K-H).dot(u)
  if pole.length()<0.00001:pole=sk.get_bone_global_pose(sk.find_bone("Hips")).basis.z
  var K2:=H+u*a1+pole.normalized()*h
  sk.set_bone_global_pose(up,Transform3D(Basis(Quaternion((K-H).normalized(),(K2-H).normalized()))*TU.basis,H))
  TL=sk.get_bone_global_pose(lo);var A1:Vector3=sk.get_bone_global_pose(ft).origin
  sk.set_bone_global_pose(lo,Transform3D(Basis(Quaternion((A1-TL.origin).normalized(),(H+u*dist-TL.origin).normalized()))*TL.basis,TL.origin))
  sk.set_bone_global_pose(ft,Transform3D(sk.get_bone_global_rest(ft).basis,sk.get_bone_global_pose(ft).origin))
# ---- Air attacks: whole-body poses -------------------------------------------------------------------
# Tips the whole body about the hips. pitch > 0 puts his head toward the opponent; yaw is an extra turn about his own spine.
func _body_turn(pitch:float,yaw:float):
 var hips:=Vector3(0,1.05,0);var tip:=Basis(Vector3.BACK,-pitch);var at:=model.position+hips;var size:=model.scale
 model.basis=tip*Basis(Vector3.UP,model.rotation.y+yaw);model.scale=size
 model.position=at-tip*hips
func _ah(t:float,from:float,full:float,ease:float,done:float)->float:
 return smoothstep(from,full,t)*(1.0-smoothstep(ease,done,t))
# A direction given in his own body (his left, toward his head, out of his chest), or on the stage
# (toward the opponent, up, toward the camera), as a world direction.
func _b(v:Vector3)->Vector3:return (model.global_basis.orthonormalized()*v).normalized()
func _w(v:Vector3)->Vector3:return Vector3(v.x*heading,v.y,v.z).normalized()
func _aim2(upper:String,lower:String,end:String,a:Vector3,b:Vector3,weight:float):
 _kick_aim(upper,lower,a,weight);_kick_aim(lower,end,b,weight)
func _air_pose(name:String,t:float,w:float):
 if name=="Pocket Check":
  # A spinning X: the legs kick apart as the arms fling wide, so the feet strike low and the hands high. He leans
  # to one side of his own spin, so the X tips over one way and then the other as he turns. The pocket linings
  # (see _dress) fly out between arm and leg.
  var open:=_ah(t,0.0,0.07,0.29,0.40)*w
  var spin:=TAU*smoothstep(0.03,0.34,t)
  _body_turn(0.34*open*cos(model.rotation.y+spin),lerp_angle(0.0,spin,w))
  _kick_aim("Spine02","Spine01",_b(Vector3(0,1,-0.10)),open)
  for s in [1.0,-1.0]:
   var side:="Left" if s>0 else "Right"
   var arm:=_b(Vector3(s,0.46,-0.04));var leg:=_b(Vector3(s*0.64,-0.77,0.02))
   _aim2(side+"Arm",side+"ForeArm",side+"Hand",arm,arm,open)
   _aim2(side+"UpLeg",side+"Leg",side+"Foot",leg,leg,open)
   _kick_aim(side+"Foot",side+"ToeBase",leg,open*0.7)
 elif name=="Bounced Cheque":
  # Knees to the chest, then both feet out together with the body thrown flat.
  var whole:=_ah(t,0.02,0.15,0.37,0.50)*w
  var out:=smoothstep(0.10,0.17,t)
  _body_turn(-1.36*whole,0.22*whole)
  _kick_aim("Spine02","Spine01",_b(Vector3(0,1,0.30).lerp(Vector3(0,1,-0.06),out)),whole)
  for s in [1.0,-1.0]:
   var side:="Left" if s>0 else "Right"
   _aim2(side+"UpLeg",side+"Leg",side+"Foot",_b(Vector3(s*0.10,-0.20,1).lerp(Vector3(s*0.05,-1,0.14),out)),_b(Vector3(s*0.05,-1,-0.45).lerp(Vector3(s*0.03,-1,0.04),out)),whole)
   _kick_aim(side+"Foot",side+"ToeBase",_b(Vector3(0,0.30,1)),whole)
   _aim2(side+"Arm",side+"ForeArm",side+"Hand",_b(Vector3(s*0.62,0.55,-0.45)),_b(Vector3(s*0.45,0.85,-0.20)),whole)
 elif name=="Kickback":
  # Curled forward in a tight ball, head down, knees to his chest; then both heels fire straight back and a little
  # up, like a mule. The torso stays curled and low: a ball with two legs shot out behind it.
  var whole:=_ah(t,0.0,0.09,0.31,0.44)*w
  var out:=smoothstep(0.09,0.15,t)*(1.0-smoothstep(0.27,0.36,t))
  _body_turn(1.45*whole,0.10*whole)
  model.position.y-=0.18*whole
  for row in [["Spine02","Spine01",Vector3(0.80,-0.60,0)],["Spine01","Spine",Vector3(0.35,-0.94,0)],["Spine","neck",Vector3(-0.25,-0.97,0)],["neck","Head",Vector3(-0.70,-0.70,0)]]:
   _kick_aim(row[0],row[1],_w(row[2]),whole)
  var thigh:=lerpf(0.95,PI+0.36,out);var shin:=lerpf(PI+0.62,PI+0.40,out) # angle below straight ahead: round through "down" to behind and up
  for s in [1.0,-1.0]:
   var side:="Left" if s>0 else "Right"
   _aim2(side+"UpLeg",side+"Leg",side+"Foot",_w(Vector3(cos(thigh),-sin(thigh),-s*0.07)),_w(Vector3(cos(shin),-sin(shin),-s*0.05)),whole)
   _kick_aim(side+"Foot",side+"ToeBase",_w(Vector3(-0.2,-1,0)),whole*out)
   _aim2(side+"Arm",side+"ForeArm",side+"Hand",_w(Vector3(-0.55,-0.75,-s*0.30)),_w(Vector3(-0.90,0.30,-s*0.05)),whole)
 elif name=="Shakedown":
  # A forward flip that stops upside down: both feet driven straight up, arms out in a shrug.
  var whole:=_ah(t,0.0,0.08,0.44,0.54)*w
  var up:=smoothstep(0.12,0.19,t)*(1.0-smoothstep(0.33,0.41,t))
  _body_turn(lerp_angle(0.0,PI*smoothstep(0.02,0.17,t)+PI*smoothstep(0.35,0.51,t),w),0.25*whole-(model.rotation.y-0.12)*smoothstep(0.06,0.18,t)*(1.0-smoothstep(0.33,0.46,t))*w)
  _kick_aim("Spine02","Spine01",_b(Vector3(0,1,0.38).lerp(Vector3(0,1,0.0),up)),whole)
  for s in [1.0,-1.0]:
   var side:="Left" if s>0 else "Right"
   _aim2(side+"UpLeg",side+"Leg",side+"Foot",_b(Vector3(s*0.10,-0.18,1).lerp(Vector3(s*0.05,-1,0.03),up)),_b(Vector3(s*0.05,-1,-0.55).lerp(Vector3(s*0.03,-1,0.0),up)),whole)
   _kick_aim(side+"Foot",side+"ToeBase",_b(Vector3(0,0.20,1)),whole)
   _aim2(side+"Arm",side+"ForeArm",side+"Hand",_b(Vector3(s*0.35,-0.55,0.75).lerp(Vector3(s*0.85,0.42,0.12),up)),_b(Vector3(-s*0.35,-0.25,0.90).lerp(Vector3(s*0.70,-0.60,0.25),up)),whole)
 elif name=="Bear Market":
  # Wind-up: arched back, both hands together high above his head. Then a jackknife: the hands are driven straight
  # down to below his feet, head down, legs trailing up and back. The legs stay almost straight throughout.
  var whole:=_ah(t,0.0,0.07,0.52,0.62)*w
  var slam:=smoothstep(0.14,0.21,t)
  _body_turn(lerpf(-0.38,2.95,slam)*whole,0.15*whole)
  _kick_aim("Spine02","Spine01",_b(Vector3(0,1,lerpf(-0.30,0.22,slam))),whole)
  _kick_aim("neck","Head",_b(Vector3(0,1,lerpf(-0.25,0.10,slam))),whole)
  var trail:=lerpf(0.30,2.35,slam) # angle behind straight down: round through "behind" to up and back
  for s in [1.0,-1.0]:
   var side:="Left" if s>0 else "Right"
   _aim2(side+"UpLeg",side+"Leg",side+"Foot",_w(Vector3(-sin(trail),-cos(trail),-s*0.06)),_w(Vector3(-sin(trail+0.16),-cos(trail+0.16),-s*0.05)),whole)
   _kick_aim(side+"Foot",side+"ToeBase",_w(Vector3(-sin(trail+0.5),-cos(trail+0.5),0)),whole)
  # Both palms meet on one point beyond his head: behind it in the wind-up, in front of it in the slam.
  sk.force_update_all_bone_transforms()
  var palms:=_limb_at("Head")+_b(Vector3(0,1,lerpf(-0.30,0.30,slam)))*0.52
  for s in [1.0,-1.0]:
   _arm_to("Left" if s>0 else "Right",palms+_b(Vector3(s,0,0))*0.035,_b(Vector3(s,0.0,-0.30)),whole)
# Wrist to a point on the stage, elbow toward `pole`.
func _arm_to(side:String,target:Vector3,pole:Vector3,weight:float):
 var inv:=sk.global_transform.affine_inverse()
 var root:=sk.get_bone_global_pose(sk.find_bone(side+"Arm")).origin
 var upper:=root.distance_to(sk.get_bone_global_pose(sk.find_bone(side+"ForeArm")).origin)
 var lower:=sk.get_bone_global_pose(sk.find_bone(side+"ForeArm")).origin.distance_to(sk.get_bone_global_pose(sk.find_bone(side+"Hand")).origin)
 var goal:=inv*target-root
 var d:=clampf(goal.length(),absf(upper-lower)+0.02,(upper+lower)*0.995);var n:=goal.normalized()
 var out:=inv.basis*pole;out=(out-n*out.dot(n)).normalized()
 var along:=(upper*upper-lower*lower+d*d)/(2.0*d)
 var joint:=root+n*along+out*sqrt(maxf(0.0,upper*upper-along*along))
 _kick_aim(side+"Arm",side+"ForeArm",sk.global_basis*(joint-root),weight)
 _kick_aim(side+"ForeArm",side+"Hand",sk.global_basis*(root+n*d-joint),weight)
# Landing in the middle of an air attack: nothing he is wearing or swinging goes into the floor while the pose eases out.
func _air_floor():
 var gap:=0.0 # how far the floor is below his feet
 if not is_grounded():
  # A move whose hands reach below his feet ("low" in the kit data) is kept out of the floor on the way down too.
  if not kit.has(air_name) or not kit[air_name].get("low",false):return
  var skip:Array[RID]=[]
  for other in get_tree().get_nodes_in_group("fighters"):skip.append(other.get_rid())
  var query:=PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.3,global_position+Vector3.DOWN*0.8,collision_mask,skip)
  var floor_hit:=get_world_3d().direct_space_state.intersect_ray(query)
  if floor_hit.is_empty():return
  gap=maxf(0.0,global_position.y-float(floor_hit.position.y))
 sk.force_update_all_bone_transforms()
 var low:=0.0
 for id in ["LeftFoot","RightFoot","LeftToeBase","RightToeBase","LeftLeg","RightLeg","LeftHand","RightHand","LeftForeArm","RightForeArm","Head","head_end","Hips"]:
  var clear:float=sk.get_bone_global_rest(sk.find_bone(id)).origin.y if id.ends_with("Foot") or id.ends_with("ToeBase") else 0.09
  low=minf(low,_limb_at(id).y-global_position.y+gap-clear)
 for side in ["Left","Right"]: # the tip of a pointed shoe reaches past its last joint
  var toe:=_limb_at(side+"ToeBase")
  low=minf(low,(toe+(toe-_limb_at(side+"Foot")).normalized()*0.12).y-global_position.y+gap-0.02)
  if kit.has(air_name) and kit[air_name].get("low",false): # and so do the fingers of a hand driven straight down
   var wrist:=_limb_at(side+"Hand")
   low=minf(low,(wrist+(wrist-_limb_at(side+"ForeArm")).normalized()*0.22).y-global_position.y+gap-0.02)
 model.position.y-=low
func _air_touchdown(landed:String):
 if landed!="Bear Market":return
 fx.ring(global_position+Vector3.UP*0.05,0.2,0.95,0.26,_cloth(),true);fx.dust(global_position,0.0,6)
 SOUND.play(self,"fleety_stomp",-10)
 if not last_cent:return
 # The Last Cent pays for a burst of coins that hits whoever is standing near him.
 last_cent=false;cent_was=false
 SOUND.play(self,"coin_spend",-9)
 fx.ring(global_position+Vector3.UP*0.06,0.3,1.7,0.34,GOLD,true)
 for i in 9:
  var angle:=PI*(0.06+0.88*i/8.0)
  fx.coin(global_position+Vector3(0,0.3,0.3),global_position+Vector3(cos(angle)*1.75,0.3+sin(angle)*1.25,0.3),0.42)
 var burst:Dictionary=kit[landed].burst;var center:=global_position+Vector3.UP*0.5
 for target in get_tree().get_nodes_in_group("fighters"):
  if not can_hit(target):continue
  var found:=_nearest_on(target,center,float(burst.radius))
  if found.is_empty():continue
  var way:float=signf(target.global_position.x-global_position.x)
  preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target,float(burst.damage),Vector3(way if way!=0.0 else heading,0.9,0),float(burst.push),found[0],found[1],center,self)
# ---- Fleety's empty pockets: two white linings that only show during Pocket Check and Shakedown -----
func _make_linings():
 var mesh:=ArrayMesh.new();var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(-0.32,0,0),Vector3(0.32,0,0),Vector3(-0.5,0.72,0),Vector3(0.5,0.72,0),Vector3(-0.3,1,0),Vector3(0.3,1,0)])
 arrays[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK])
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP,arrays)
 var cloth:=StandardMaterial3D.new();cloth.albedo_color=Color(0.93,0.92,0.86);cloth.cull_mode=BaseMaterial3D.CULL_DISABLED;cloth.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 lining_bright=cloth.duplicate();lining_bright.albedo_color=Color(1,1,1);lining_plain=cloth # made per fighter, never shared between fighters
 for i in 2:
  var lining:=MeshInstance3D.new();lining.name="PocketLining%d"%i;lining.mesh=mesh;lining.material_override=cloth
  lining.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;lining.top_level=true;lining.visible=false;fx.add_child(lining);linings.append(lining) # under the effects node: the fighter's own children are read as its hurtboxes
func _dress():
 if linings.is_empty():return
 var out:=0.0;var hang:=0.0;var big:=1.0
 if air_name=="Pocket Check":out=_ah(air_clock,0.03,0.10,0.30,0.40);big=2.0
 elif air_name=="Shakedown":out=_ah(air_clock,0.10,0.18,0.40,0.52);hang=1.0
 if air_land>=0:out*=1.0-smoothstep(0.0,0.10,air_land)
 var m:=model.global_basis.orthonormalized()
 for i in 2:
  linings[i].visible=out>0.05
  if not linings[i].visible:continue
  linings[i].material_override=lining_bright if big>1.0 else lining_plain
  var s:=1.0 if i==0 else -1.0;var side:="Left" if i==0 else "Right"
  var root:=_limb_at(side+"UpLeg").lerp(_limb_at(side+"Leg"),0.10)+m.x*s*0.10+m.z*0.04
  var dir:Vector3=(m.x*s+m.y*0.25*sin(clock*31.0+i*2.0)).lerp(Vector3.DOWN+Vector3(0.18*sin(clock*17.0+i),0,0),hang).normalized()
  var across:=dir.cross(Vector3.BACK)
  if across.length()<0.3:across=dir.cross(Vector3.UP)
  across=across.normalized()
  linings[i].global_transform=Transform3D(Basis(across*0.17*big,dir*0.33*out*big,across.cross(dir)),root+Vector3(0,0,0.02 if big<=1.0 else 0.30))
 # Shakedown: a few coins fall out past his face. For show only.
 if air_name=="Shakedown" and air_land<0 and air_coins<3 and air_clock>=0.17+0.05*air_coins:
  var from:=_limb_at("LeftUpLeg" if air_coins%2==0 else "RightUpLeg")+Vector3(0,0,0.3)
  fx.coin(from,from+Vector3(0.12*(air_coins-1),-1.5,0),0.5);air_coins+=1

