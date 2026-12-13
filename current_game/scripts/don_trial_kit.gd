extends "res://scripts/don_latest_kit.gd"
const CHARGE_MIN := 0.25
const CHARGE_MAX := 1.5
var charge_time := 0.0
var charge_released := false
var release_time := 0.0

const FLASH_SLOW_FALL_MULT := 0.25
const FLASH_COOLDOWN := 3.5
const FLASH_CUE_DURATION := 0.60
var flash_cooldown := 0.0
var flash_cue_time := 0.0
var flash_aura:MeshInstance3D
func _physics_process(delta:float):


 if not (active and move=="beam" and beam_air):
  flash_cooldown=maxf(0.0,flash_cooldown-delta)
func charge_fraction()->float:return clampf((charge_time-CHARGE_MIN)/(CHARGE_MAX-CHARGE_MIN),0,1)
func charged_damage()->float:return lerpf(8.0,18.0,charge_fraction())
var fourth:=false
var phase:="rko"
var caught_origin:=Vector3.ZERO
var receiver_origin:=Vector3.ZERO
var trial_events:Array=[]
var energy
var projectile
var receiver
var receiver_view
var caught
var anchor:=Vector3.ZERO
var fired:=false
var caught_once:=false
var slam:=false
var hull_exceptions:Array=[]
func clear_hulls():
 for body in hull_exceptions:
  if is_instance_valid(body):actor.remove_collision_exception_with(body);body.remove_collision_exception_with(actor)
 hull_exceptions.clear()
func clip(key:String)->Dictionary:
 if key not in ["spirit","rko","whiff"]:return super.clip(key)
 if not clips.has(key):
  var p:String="res://assets/don_trial/"+key+"/"
  var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(p+"meta.json"));d.bytes=FileAccess.get_file_as_bytes(p+"positions.bin")
  d.positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBF,d.bytes))
  d.normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(p+"normals.bin")))
  d.ids=JSON.parse_string(FileAccess.get_file_as_string("res://assets/don_trial/catch_ids.json")) if key=="rko" else d.contact_vertex_ids;clips[key]=d
 return clips[key]
func trial()->bool:return active and move in ["spirit","rko","whiff"]
func press_combo():
 if active and move=="neutral" and combo_beat==2 and eligible():fourth=true
 else:super.press_combo()
func start(aim:Vector2,air:bool):
 if not active:fourth=false
 super.start(aim,air)
func start_spirit():
 if active or not eligible() or not actor.is_grounded() or actor.attack_cooldown>0:return
 charge_time=0;charge_released=false;release_time=0
 begin("spirit")
func begin(key:String):
 active=true;move=key;elapsed=0;direction=actor.facing;return_key="";fourth=false;fired=false;caught_once=false;slam=false
 anchor=actor.global_position;actor.attack_cooldown=float(clip(key).duration);actor.last_move="SPIRIT BOMB (TRIAL)" if key=="spirit" else "RKO (TRIAL)"
 trial_events.append({"event":"start_"+key,"tick":Engine.get_physics_frames()})
 if key=="spirit" and not is_instance_valid(energy):energy=preload("res://scripts/don_trial_energy.gd").new();actor.add_child(energy)
func guard():
 if trial():
  if not eligible():cancel()
  if is_instance_valid(caught) and (caught.stocks<=0 or not caught.controls_enabled or caught.caught_by!=self):cancel()
  return
 super.guard()
func before_move():
 if not trial():
  super.before_move()
  if active and move=="beam" and beam_air:
   if beam_fired and release_time<.76:
    actor.velocity.y=0.0 # Approved finite .6s firing hold, never the charge/recovery.
   elif not beam_fired:
    var fall_limit:float=actor.ssb_movement.max_fall() if actor.ssb_movement else actor.MAX_FALL_SPEED
    actor.velocity.y=maxf(actor.velocity.y,-fall_limit*FLASH_SLOW_FALL_MULT)
  return
 if move=="rko" and elapsed>=(173.0-154)/30 and hull_exceptions.is_empty():
  for body in actor.get_tree().get_nodes_in_group("fighters"):
   if body!=actor:actor.add_collision_exception_with(body);body.add_collision_exception_with(actor);hull_exceptions.append(body)
 actor.facing=direction
 var d:Dictionary=clip(move);var t:float=elapsed*60;var n:float=minf(t+(2.0 if move=="whiff" else 1.0),d.root_x.size()-1)
 var dx:float=float(d.root_x[int(n)])-float(d.root_x[mini(int(t),d.root_x.size()-1)])
 actor.velocity.x=dx*direction*60
func position_at(d:Dictionary,id:int,t:float)->Vector3:
 if d.get("sample_rate",120)!=60:return super.position_at(d,id,t)
 var f:float=clampf(t*60,0,d.frames.size()-1);var a:int=int(f);var b:int=mini(a+1,d.frames.size()-1)
 var offset:int=(a*8192+id)*12;var aa:=Vector3(d.bytes.decode_float(offset),d.bytes.decode_float(offset+4),d.bytes.decode_float(offset+8));offset=(b*8192+id)*12
 var bb:=Vector3(d.bytes.decode_float(offset),d.bytes.decode_float(offset+4),d.bytes.decode_float(offset+8));return aa.lerp(bb,f-a)
func catch_contact(view,d:Dictionary):
 var q:=PhysicsShapeQueryParameters3D.new();var shape:=SphereShape3D.new();shape.radius=.035;q.shape=shape;q.collision_mask=7;q.margin=0;HURT.prepare(actor,q)
 for i in range(0,d.ids.size(),3):
  var point:Vector3=view.to_global(position_at(d,int(d.ids[i]),elapsed));q.transform=Transform3D(Basis.IDENTITY,point)
  for hit in actor.get_world_3d().direct_space_state.intersect_shape(q,64):
   var victim=HURT.resolve(hit.collider)
   if not actor.can_hit(victim) or victim.character_id!="doge_man" or is_instance_valid(victim.caught_by) or victim.grab_immunity>0:continue
   if not preload("res://scripts/don_trial_contact.gd").surface_near(victim,point,.035):continue

   caught=victim;caught_once=true;victim.cancel_magic();victim.caught_by=self;victim.velocity=Vector3.ZERO
   receiver_view=victim._visual_root;receiver_view.hide()
   receiver=preload("res://scripts/don_trial_receiver.gd").new();actor.get_parent().add_child(receiver)
   receiver.bind_appearance(victim)
   receiver.rotation.y=0 if direction>0 else PI

   caught_origin=victim.global_position
   receiver_origin=receiver.root_at(maxf(0,elapsed-(179.0-154)/30))
   receiver.global_position=caught_origin-Basis(Vector3.UP,0 if direction>0 else PI)*receiver_origin
   trial_events.append({"event":"catch","time":elapsed,"tick":Engine.get_physics_frames(),"point":point,"actor":actor.global_position,"victim":victim.global_position})
   return
func release_receiver():
 if is_instance_valid(caught) and caught.caught_by==self:caught.caught_by=null
 if is_instance_valid(receiver_view):receiver_view.show()
 if is_instance_valid(receiver):receiver.queue_free()
 caught=null;receiver=null;receiver_view=null
func follow_caught(_delta:float):
 if is_instance_valid(caught) and is_instance_valid(receiver):
  var p:Vector3=receiver.root_at(maxf(0,elapsed-(179.0-154)/30))
  var wanted:float=caught_origin.x+(p.x-receiver_origin.x)*direction
  caught.velocity=Vector3((wanted-caught.global_position.x)/maxf(_delta,.001),0,0)
func start_beam():
 if active or not eligible() or actor.attack_cooldown>0 or actor.landing_lag>0:return
 if not actor.is_grounded() and flash_cooldown>0:return
 super.start_beam()
 if active and move=="beam":
  charge_time=0;charge_released=false;release_time=0;flash_cue_time=0
  if beam_air:flash_cooldown=FLASH_COOLDOWN
func beam_damage(_distance:float)->float:return charged_damage()
func charged_beam_tick(delta:float):
 guard()
 if not active:return
 var view=actor._visual_root.get_node("DonPiedroVisual")
 view.rotation.y=0 if direction>0 else PI
 if not charge_released:charge_time=minf(CHARGE_MAX,charge_time+delta)
 if not actor._special_was_down:charge_released=true
 if charge_released and charge_time<CHARGE_MIN:charge_time=minf(CHARGE_MIN,charge_time+delta)
 var fire_source:float=FLASH_FIRE if beam_air else BEAM_START
 var hold_source:float=3.6 if beam_air else 1.5
 if beam_air and charge_released and charge_time>=CHARGE_MIN:
  flash_cue_time=minf(FLASH_CUE_DURATION,flash_cue_time+delta)
 if charge_released and charge_time>=CHARGE_MIN and (not beam_air or flash_cue_time>=FLASH_CUE_DURATION):
  release_time+=delta
  if release_time<.16:elapsed=lerpf(hold_source,fire_source,release_time/.16)
  else:
   if not beam_fired:beam_fired=true;beam_fire_count+=1
   elapsed=fire_source+release_time-.16
 else:elapsed=hold_source*minf(1.0,charge_time/CHARGE_MIN)
 if not beam_fired:
  beam_fx.show();beam_fx.charge(beam_origin(view,clip(beam_clip_key())),charge_fraction())
  beam_fx.orb.material_override.albedo_color=Color(1,1,.35) if charge_time>=CHARGE_MAX else Color(.86,.99,1)

  if is_instance_valid(flash_aura):flash_aura.hide()
  if beam_air and flash_cue_time>0 and flash_cue_time<FLASH_CUE_DURATION:
   var pulse_time:float=fposmod(flash_cue_time,.20)
   if pulse_time<.10:
    if not is_instance_valid(flash_aura):
     var sphere:=SphereMesh.new();sphere.radius=.72;sphere.height=2.3
     flash_aura=beam_fx.mesh_node(sphere,Color(1.0,.72,.20,.20))
     flash_aura.name="FinalFlashCueAura"
     flash_aura.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
     flash_aura.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    flash_aura.global_position=actor.global_position+Vector3.UP*1.1
    flash_aura.scale=Vector3.ONE*(.90+.10*sin(PI*pulse_time/.10))
    flash_aura.show()
 else:
  beam_tick(BEAM_START+release_time-.16,view,clip(beam_clip_key()))
  if beam_air:
   flash_fx.beam_length=beam_anchor.distance_to(beam_tip) if beam_points.size()>1 else .001
   beam_fx.hide()
   if beam_turn_fx:
    beam_turn_fx.core.hide();beam_turn_fx.shell.hide()
 if beam_air and release_time>.76:elapsed=FLASH_END+(release_time-.76)*4.0
 actor.attack_cooldown=.1
 if release_time>=1.01:finish_naturally()
func after_tick(delta:float):
 if active and move=="beam":charged_beam_tick(delta);return
 if not trial():super.after_tick(delta);return
 guard()
 if not trial():return
 if move=="spirit":
  charge_time=minf(CHARGE_MAX,charge_time+delta) if not charge_released else charge_time
  if not actor._special_was_down:charge_released=true
  if charge_released and charge_time<CHARGE_MIN:charge_time=minf(CHARGE_MIN,charge_time+delta)
  if charge_released and charge_time>=CHARGE_MIN:
   release_time+=delta
   elapsed=minf(float(clip(move).duration),3.0+release_time*4.0)
  else:elapsed=minf(3.0,charge_time*12.0)
 else:elapsed+=delta*(2.0 if move=="whiff" else 1.0)
 var view=actor._visual_root.get_node("DonPiedroVisual");view.rotation.y=0 if direction>0 else PI
 var d:Dictionary=clip(move)
 if move=="spirit":
  var fx:Dictionary=d.fx[mini(int(elapsed*60),d.fx.size()-1)];var p:Array=fx.position
  if not fired:
   energy.display(view.to_global(Vector3(p[0],p[1],p[2])),(.25+.35*charge_fraction())*(1.0+.08*sin(charge_time*30.0) if charge_time>=CHARGE_MAX else 1.0),charge_time)
  energy.material_override.set_shader_parameter("full_charge",charge_time>=CHARGE_MAX)
  if elapsed>=109.0/30 and not fired:
   fired=true;energy.hide();projectile=preload("res://scripts/don_trial_projectile.gd").new();projectile.source=actor;projectile.direction=direction;actor.get_parent().add_child(projectile)
   projectile.global_position=view.to_global(Vector3(p[0],p[1],p[2]));projectile.radius=.60;projectile.damage=charged_damage()
   trial_events.append({"event":"release","tick":Engine.get_physics_frames(),"position":projectile.global_position})
 elif move=="rko":
  if not caught_once and elapsed>=(178.0-154)/30 and elapsed<=(179.0-154)/30+.0001:catch_contact(view,d)
  if not caught_once and elapsed>(179.0-154)/30:
   move="whiff";d=clip(move);actor.last_move="RKO WHIFF"
   trial_events.append({"event":"whiff","tick":Engine.get_physics_frames()})
  if is_instance_valid(receiver):receiver.display(maxf(0,elapsed-(179.0-154)/30))
  if caught_once and not slam and elapsed>=(215.0-154)/30:
   slam=true
   var target=caught
   if is_instance_valid(target):
    target.caught_by=null
    HURT.deliver(target,8.0,Vector3(direction,.25,0).normalized(),0.0,{"position":target.global_position},actor)
    target.caught_by=self
    trial_events.append({"event":"slam","tick":Engine.get_physics_frames(),"damage":8.0})
 actor.attack_cooldown=maxf(0,float(d.duration)-elapsed)
 if elapsed>=float(d.duration):finish_naturally()
func present(delta:float,view)->bool:
 if not trial():return super.present(delta,view)
 var d:Dictionary=clip(move)
 for kind in ["positions","normals"]:view.material.set_shader_parameter("warrior_"+kind,d[kind])
 view.material.set_shader_parameter("warrior_last",d.frames.size()-1);view.material.set_shader_parameter("warrior_frame",elapsed*60);view.material.set_shader_parameter("warrior_weight",1.0);view.material.set_shader_parameter("fall_weight",0.0);view.gathering.hide();return true
func finish_naturally():
 if active and move=="neutral" and fourth:
  super.finish_naturally();begin("rko");return
 if trial():
  trial_events.append({"event":"finished_"+move,"tick":Engine.get_physics_frames()})
  clear_hulls()
  release_receiver()
  if is_instance_valid(energy):energy.hide()
  return_key=move;return_time=0;return_sample=minf(elapsed*60,float(clip(move).frames.size()-1));active=false;move="";elapsed=0;actor.attack_cooldown=0;fourth=false;return
 super.finish_naturally()
func cancel():
 fourth=false
 clear_hulls()
 release_receiver()
 if is_instance_valid(energy):energy.hide()
 if is_instance_valid(projectile):projectile.queue_free()
 super.cancel()
func _exit_tree():
 release_receiver()
 if is_instance_valid(projectile):projectile.queue_free()
 super._exit_tree()
