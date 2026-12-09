extends "res://scripts/don_rko_accepted.gd"

const ACTIVE_START:=6.0/30.0 # source frame7: forward launch, no standing windup
const ACTIVE_END:=24.0/30.0 # native hands remain live through the demonstrated late spin
var sweep=preload("res://scripts/rko_native_sweep.gd").new()
var hand_ids:Array=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/rko_hand_samples.json"))
var previous_view:=Transform3D.IDENTITY
var catch_time:=0.0
var branch_frame:=32
var hand_mask:Texture2D
var grab_active:=false
var sweep_log:Array=[]
var launch_played:=false
var contact_usec:Array=[]
func clip(key:String)->Dictionary:
 if key!="rko" or not caught_once:return super.clip(key)
 var cache_key:String="active_"+corkscrew_lane+"_"+str(branch_frame)
 if not clips.has(cache_key):
  var path:String="res://assets/rko_active_branches/"+corkscrew_lane+"_"+str(branch_frame)+"/"
  var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path+"meta.json"))
  d.bytes=preload("res://scripts/rko_source_cache.gd").attacker_bytes(path+"positions.bin")
  d.positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBF,d.bytes))
  d.normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(path+"normals.bin")))
  d.ids=hand_ids;clips[cache_key]=d
 return clips[cache_key]
func set_glow(enabled:bool):
 grab_active=enabled
 if not is_instance_valid(actor) or not is_instance_valid(actor._visual_root):return
 var view=actor._visual_root.get_node_or_null("DonPiedroVisual")
 if not view or not view.material:return
 if hand_mask==null:
  var image:=Image.create(2048,4,false,Image.FORMAT_R8);image.fill(Color.BLACK)
  var hands:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/rko_hand_ids.json"))
  for side in hands:
   for id in hands[side]:image.set_pixel(int(id)%2048,int(id)/2048,Color.WHITE)
  hand_mask=preload("res://scripts/web_vat_samples.gd").create_source_texture(image)
 view.material.set_shader_parameter("rko_hand_mask",hand_mask)
 view.material.set_shader_parameter("rko_hands_active",1.0 if enabled else 0.0)
func begin(key:String):
 sweep.clear();sweep_log.clear();contact_usec.clear();set_glow(false);catch_time=0;branch_frame=32;launch_played=false
 super.begin(key)
 if key=="rko":previous_view=actor._visual_root.get_node("DonPiedroVisual").global_transform
func catch_swept(view,d:Dictionary,t0:float,t1:float,old:float,end:float):
 var alpha0:float=clampf(inverse_lerp(old,end,t0),0,1);var alpha1:float=clampf(inverse_lerp(old,end,t1),0,1)
 var transform0:Transform3D=previous_view.interpolate_with(view.global_transform,alpha0)
 var transform1:Transform3D=previous_view.interpolate_with(view.global_transform,alpha1)
 var recipients:Array=[]
 for body in actor.get_tree().get_nodes_in_group("fighters"):
  if body==actor or not actor.can_hit(body) or is_instance_valid(body.caught_by) or body.grab_immunity>0:continue
  if body.character_id in ["doge_man","teknium","don_piedro","turbofit","bobo","witcheer","mephisto","ggb"]:recipients.append(body)
 var record:Dictionary={"tick":Engine.get_physics_frames(),"from":t0,"to":t1,"alpha0":alpha0,"alpha1":alpha1,"segments":[],"accepted":false}
 if audit_enabled:
  record.recipients=[];record.direction=direction
  for victim in recipients:
   var pose:Dictionary=preload("res://scripts/audit_observer.gd").pose(victim)
   pose.instance_id=victim.get_instance_id();record.recipients.append(pose)
 for id in hand_ids:
  var p:Vector3=transform0*position_at(d,int(id),t0);var q:Vector3=transform1*position_at(d,int(id),t1)
  if audit_enabled:record.segments.append([int(id),p,q])
  for victim in recipients:
   if not sweep.accepts(victim,p,q,.035,alpha0,alpha1):continue
   elapsed=t1;catch_time=t1;branch_frame=clampi(int(ceil(t1*60.0-.00001)),32,48)
   victim.cancel_magic();victim.cancel_for_grab()
   if victim.character_id=="don_piedro":victim.don_selected_kit.cancel()
   corkscrew_lane="front" if victim.facing*direction<0 else "rear"
   caught=victim;caught_once=true;victim.caught_by=self;victim.velocity=Vector3.ZERO
   set_glow(false)
   receiver_view=victim._visual_root
   if victim.character_id=="ggb":receiver=preload("res://scripts/don_rko_ggb_receiver.gd").new()
   elif victim.character_id=="don_piedro":receiver=preload("res://scripts/don_rko_vat_receiver.gd").new()
   else:receiver=preload("res://scripts/don_rko_articulated_receiver.gd").new()
   actor.get_parent().add_child(receiver)



   var socket:Vector3=view.to_global(position_at(clip("rko"),int(id),t1))
   receiver.bind_native(victim,self,int(id),socket)
   if victim.character_id=="don_piedro":record.native_bind_error=receiver.bind_error
   caught_origin=victim.global_position;receiver_origin=Vector3.ZERO
   record.accepted=true;record.witness=sweep.last_witness.duplicate();record.victim=victim.character_id
   trial_events.append({"event":"catch","time":t1,"tick":Engine.get_physics_frames(),"native":victim.character_id,"point":socket,"witness":sweep.last_witness.duplicate(),"branch_frame":branch_frame})
   if audit_enabled:sweep_log.append(record)
   return
 if audit_enabled:sweep_log.append(record)
func late_delay()->float:
 return maxf(0.0,(branch_frame-40)/60.0) if caught_once else 0.0
func impact_time()->float:return PAIR_IMPACT+late_delay()
func land_time()->float:return PAIR_LAND+late_delay()
func receiver_clock(t:float)->float:
 var start:float=maxf(PAIR_CATCH_END,catch_time)
 if t<=start:return t
 if t<=impact_time():return lerpf(start,1.0,inverse_lerp(start,impact_time(),t))
 return lerpf(1.0,3.683333333,inverse_lerp(impact_time(),1.4+late_delay(),t))
func after_tick(delta:float):
 if not active or move!="rko":set_glow(false);super.after_tick(delta);return
 guard()
 if not active:set_glow(false);return
 var view=actor._visual_root.get_node("DonPiedroVisual");view.rotation.y=0 if direction>0 else PI
 var old:float=elapsed;var end:float=next_source_time;elapsed=end
 if not launch_played and elapsed>=ACTIVE_START-.000001:
  launch_played=true;preload("res://scripts/local_audio_polish.gd").bank(actor).rko_launch()
  trial_events.append({"event":"takeoff_audio","time":elapsed,"tick":Engine.get_physics_frames()})
 if not caught_once and not prone and not getting_up and old<=ACTIVE_END and end>=ACTIVE_START-delta-.000001:
  var started:int=Time.get_ticks_usec()
  var query:=PhysicsShapeQueryParameters3D.new();HURT.prepare(actor,query)
  sweep.update(actor)
  var t0:float=maxf(old,ACTIVE_START);var last:float=minf(end,ACTIVE_END)
  if end>=ACTIVE_START and old<=ACTIVE_END:
   set_glow(true)
   while t0<last-.000001:
    var t1:float=minf(t0+1.0/120.0,last)
    catch_swept(view,clip("rko"),t0,t1,old,end)
    if caught_once:break
    t0=t1
  elapsed=end
  if not caught_once and end>ACTIVE_END and not has_whiff():trial_events.append({"event":"whiff","tick":Engine.get_physics_frames()})
  contact_usec.append(Time.get_ticks_usec()-started)
 previous_view=view.global_transform
 set_glow(active and not caught_once and elapsed>=ACTIVE_START-.000001 and elapsed<ACTIVE_END-.000001 and not prone and not getting_up)
 if is_instance_valid(receiver):receiver.display(receiver_clock(elapsed))
 if caught_once and not slam and elapsed>=impact_time()-.000001:
  slam=true
  if is_instance_valid(caught):
   var before:float=caught.damage_percent
   caught.caught_by=null;HURT.deliver(caught,8.0,Vector3(direction,.25,0).normalized(),0.0,{"position":caught.global_position},actor);caught.caught_by=self
   if caught.damage_percent>before:preload("res://scripts/local_audio_polish.gd").bank(actor).rko_success()
   trial_events.append({"event":"slam","tick":Engine.get_physics_frames(),"damage":8.0})
   if is_instance_valid(receiver):receiver.display(receiver_clock(elapsed))
 if elapsed>=land_time():getting_up=true
 actor.attack_cooldown=.1
 if elapsed>=float(clip("rko").duration):finish_naturally()
func cancel():
 set_glow(false);sweep.clear();super.cancel()
func finish_naturally():
 set_glow(false);sweep.clear();super.finish_naturally()
