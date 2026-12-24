extends RefCounted

const VIEWS={"teknium":"TekniumVisual","doge_man":"DogeVisual","turbofit":"TurboFitVisual","witcheer":"WitcheerVisual","don_piedro":"DonPiedroVisual","bobo":"BoboVisual"}
const ROOT="res://assets/accepted_taunts/"
var actor
var active:=false
var elapsed:=0.0
var duration:=0.0
var serial:=0
var last_end:=""
var pending:=false
var held:=false
var view
var player:AnimationPlayer
var audio:AudioStreamPlayer
var don
var posed # fighters without a taunt clip (posed_taunt.gd)
var started_at:=0.0
const Posed=preload("res://scripts/posed_taunt.gd")
var saved_y:=0.0
func setup(a):actor=a
func event(e:InputEvent):
 if actor.control_type=="bot":return
 var matches:=false
 if e is InputEventKey:
  matches=actor.input_device<0 and ((actor.player_index==1 and e.keycode==KEY_E) or (actor.player_index==2 and e.keycode==KEY_SEMICOLON))
  if e.echo:return
 elif e is InputEventJoypadButton:matches=e.device==actor.input_device and e.button_index==JOY_BUTTON_RIGHT_SHOULDER
 if not matches:return
 if e.pressed:
  if not held:pending=actor.controls_enabled and actor.stocks>0
  held=true
 else:held=false
func blocked()->bool:
 return not actor.controls_enabled or actor.stocks<=0 or actor.hitstun>0 or actor.freeze_remaining>0 or actor.sleep_remaining>0 or actor.magic_locked() or is_instance_valid(actor.caught_by) or (actor.tumble and actor.tumble.active) or (actor.revival and actor.revival.phase!="idle") or (actor.ledge_grab and actor.ledge_grab.phase!="idle")
func begin(first_summon:bool=false)->bool:
 if first_summon:
  if actor.character_id=="witcheer":return false # Enter ready in his cane stance.
  if active or not (VIEWS.has(actor.character_id) or Posed.has(actor.character_id)) or not actor.ready_settling or actor.controls_enabled or actor.stocks<=0:return false
 elif active or not (VIEWS.has(actor.character_id) or Posed.has(actor.character_id)) or blocked() or not actor.is_grounded() or actor.attack_cooldown>0 or actor.landing_lag>0 or actor.charging or actor.counter_hitstop>0 or actor.recovery_active>0:return false

 if actor.don_selected_kit and actor.don_selected_kit.active:return false
 if actor.don_fireball and actor.don_fireball.active:return false
 if actor.character_id=="bobo":


  var down_a=actor.get("down_a_active")
  var special=actor.get("special_move")
  if actor.thrust_active or down_a==true or (special is String and not special.is_empty()):return false
 if Posed.has(actor.character_id):
  if not Posed.ready_to_taunt(actor):return false
  if not posed:posed=Posed.new()
  posed.begin(actor)
  duration=Posed.length(actor.character_id)
  # READY is shorter than the taunt, so he starts late enough to finish on GO.
  started_at=0.0
  if first_summon and Posed.DATA[actor.character_id].has("whole"):duration=1.35 # quick enough to fit whole
  elif first_summon:started_at=maxf(0.0,duration-1.35)
  active=true;elapsed=started_at;serial+=1;last_end=""
  actor.velocity.x=0
  return true
 view=actor._visual_root.get_node_or_null(VIEWS[actor.character_id])
 if not view:return false
 if actor.crouch_pose:actor.crouch_pose.cancel()
 saved_y=view.position.y
 if actor.character_id=="don_piedro":
  if not don:don=load("res://scripts/accepted_don_taunt.gd").new();don.setup(view)
  duration=85.0/30.0
 else:
  player=view.animation_player
  if not player.has_animation("AcceptedTaunt"):
   player.get_animation_library("").add_animation("AcceptedTaunt",load(ROOT+actor.character_id+".res").duplicate(true))
  duration=player.get_animation("AcceptedTaunt").length
  if view.has_method("cancel_locomotion"):view.cancel_locomotion()
 active=true;elapsed=0;serial+=1;last_end=""
 actor.velocity.x=0
 if actor.character_id=="bobo":
  if not is_instance_valid(audio):
   audio=AudioStreamPlayer.new();audio.stream=load(ROOT+"bobo.wav");actor.add_child(audio)
  audio.play()
 present();return true
func clear(reason:String="cancel"):
 pending=false
 if not active:return
 active=false;last_end=reason
 if is_instance_valid(audio):audio.stop()
 if don:don.clear()
 if posed:posed.clear()
 if is_instance_valid(view):
  view.position.y=saved_y
  if actor.character_id!="don_piedro":
   player.speed_scale=1;player.stop();view.current_clip=""
func tick(delta:float)->bool:
 if active and (blocked() or not actor.is_grounded()):clear("interrupted")
 var raw:Dictionary={} if actor.control_type=="bot" else actor._read_raw_controls(0)
 var intent:=false
 for k in ["left","right","up","down","jump","attack","special"]:intent=intent or raw.get(k,false)
 if active and intent:clear("input")
 if pending:
  pending=false
  if not intent:begin()
 if not active:return false
 if actor.counter_hitstop<=0:elapsed+=delta
 if elapsed>duration:
  clear("complete");return false
 actor.velocity.x=0
 actor.velocity.y=maxf(actor.velocity.y-actor.GRAVITY*delta,-actor.MAX_FALL_SPEED)
 actor.move_and_slide();actor.global_position.z=0
 present();return true
func present()->bool:
 if not active:return false
 if posed:return posed.present(elapsed/duration)
 actor._visual_root.scale=Vector3.ONE;actor._visual_root.rotation=Vector3.ZERO
 if actor.character_id=="don_piedro":don.present(elapsed,actor.facing);return true
 view.current_clip="AcceptedTaunt"
 view.model.rotation.y=actor.facing*PI/2.0
 if actor.character_id=="doge_man":view.flight_root.rotation=Vector3.ZERO
 if actor.character_id=="witcheer":view.cane.hide();view.accent.hide();view.position.y=0.0282828137*view.VISUAL_SCALE
 if actor.character_id=="teknium":view.position.y=0
 if actor.character_id=="turbofit" and view.guitar_moves:view.guitar_moves.hide_now()
 player.stop();player.speed_scale=1;player.play("AcceptedTaunt",0);player.seek(elapsed,true);player.advance(0);player.pause()
 return true