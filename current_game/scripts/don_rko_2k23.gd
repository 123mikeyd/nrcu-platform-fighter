extends "res://scripts/don_pre_spin_rko.gd"
# Don's 2K23-style jumping RKO. Paired animation on a grounded, front-facing Doge in range;
# every other case falls through to the existing leaping RKO unchanged.
const CLASSIC_ROOT := "res://assets/don_rko_2k23/"
const CLASSIC_IMPACT := 29.0/30.0
const CLASSIC_END := 148.0/30.0
const SPACING := 1.434302568435669 # receiver root at frame 1, from the bake
const ALIGN_END := 10.0/30.0 # before the arm hooks the head
const MAX_ALIGNMENT := .45
const NEAR_ALIGNMENT := .75 # bodies touching is about 1.0 apart; that must still get the paired move
var classic := false
var origin := Vector3.ZERO
var align_offset := 0.0
var damage_ledger:Dictionary = {}
var phase_name := "idle"
var expected_actor := Vector3.ZERO
var classic_events:Array = []
var classic_receivers:Dictionary={}
func classic_hurtbox(index:int,a:Vector3,b:Vector3,radius:float)->Dictionary:
 if not classic or not active or move!="rko" or not is_instance_valid(receiver):return {}
 if classic_receivers.is_empty():classic_receivers=JSON.parse_string(FileAccess.get_file_as_string(CLASSIC_ROOT+"receiver_hurtboxes.json"))
 var f:float=receiver.index_at(elapsed);var i:int=int(f);var j:int=mini(i+1,classic_receivers.frames.size()-1)
 var left:Dictionary=classic_receivers.frames[i][index];var right:Dictionary=classic_receivers.frames[j][index]
 var pa:Vector3=Vector3(left.a[0],left.a[1],left.a[2]).lerp(Vector3(right.a[0],right.a[1],right.a[2]),f-i)
 var pb:Vector3=Vector3(left.b[0],left.b[1],left.b[2]).lerp(Vector3(right.b[0],right.b[1],right.b[2]),f-i)
 var blend:float=1.0-smoothstep(0,.25,elapsed)
 if elapsed>=CLASSIC_END-.5:blend=smoothstep(CLASSIC_END-.5,CLASSIC_END,elapsed)
 return {"a":receiver.to_global(pa).lerp(a,blend),"b":receiver.to_global(pb).lerp(b,blend),"radius":radius}
var attack_release_required := false
func filter_input(input:Dictionary)->Dictionary:
 if active and move=="rko":attack_release_required=bool(input.get("attack",false))
 elif attack_release_required:
  if not input.get("attack",false):attack_release_required=false
  else:
   input=input.duplicate();input.attack=false;actor._sample_short.erase("attack")
 return super.filter_input(input)
func event(kind:String,extra:Dictionary={}):
 var row:Dictionary={"event":kind,"tick":Engine.get_physics_frames(),"source":elapsed,"serial":serial,"phase":phase_name}
 row.merge(extra);classic_events.append(row)
func clip(key:String)->Dictionary:
 if key!="rko" or not classic:return super.clip(key)
 if not clips.has("classic"):
  var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CLASSIC_ROOT+"meta.json"))
  d.bytes=FileAccess.get_file_as_bytes(CLASSIC_ROOT+"don_positions.bin")
  d.positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBF,d.bytes))
  d.normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(CLASSIC_ROOT+"don_normals.bin")))
  d.ids=[];clips.classic=d
 return clips.classic
func excluded()->Array[RID]:
 var ids:Array[RID]=[]
 for body in actor.get_tree().get_nodes_in_group("fighters"):
  ids.append(body.get_rid())
  for child in body.find_children("*","CollisionObject3D",true,false):ids.append(child.get_rid())
 return ids
func safe_floor(victim)->bool:
 var space=actor.get_world_3d().direct_space_state
 var ids:Array[RID]=excluded()
 var y:float=actor.global_position.y
 var box:=BoxShape3D.new();box.size=Vector3(6.0,2.2,2.0)
 var volume:=PhysicsShapeQueryParameters3D.new();volume.shape=box;volume.collision_mask=3;volume.exclude=ids;volume.margin=0
 volume.transform.origin=actor.global_position+Vector3(actor.facing,1.2,0)
 if not space.intersect_shape(volume,1).is_empty():return false
 # Conservative flat-ground reservation, including full body reach and recovery.
 for i in range(-8,17):
  var p:Vector3=actor.global_position+Vector3(i*.25*actor.facing,0,0)
  var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.16,p-Vector3.UP*.20,3,ids)
  var hit:Dictionary=space.intersect_ray(q)
  if hit.is_empty() or hit.normal.y<.98 or absf(hit.position.y-y)>.08:return false
 for height in [.25,1.0,2.1]:
  var p:Vector3=actor.global_position+Vector3(-2*actor.facing,height,0)
  var q:=PhysicsRayQueryParameters3D.create(p,p+Vector3(6*actor.facing,0,0),3,ids)
  if not space.intersect_ray(q).is_empty():return false
 return absf(victim.global_position.y-y)<.08
func choose_receiver():
 var q:=PhysicsShapeQueryParameters3D.new();var box:=BoxShape3D.new()
 box.size=Vector3(1.3,2.3,.8);q.shape=box;q.collision_mask=7;q.margin=0
 q.transform.origin=actor.global_position+Vector3(actor.facing*(SPACING-.15),1.15,0);HURT.prepare(actor,q)
 var candidates:Array=[]
 for hit in actor.get_world_3d().direct_space_state.intersect_shape(q,64):
  var victim=HURT.resolve(hit.collider)
  if victim in candidates or not actor.can_hit(victim):continue
  candidates.append(victim)
 candidates.sort_custom(func(a,b):return actor.global_position.distance_squared_to(a.global_position)<actor.global_position.distance_squared_to(b.global_position))
 for victim in candidates:
  if victim.character_id!="doge_man" or not victim.controls_enabled or victim.stocks<=0 or is_instance_valid(victim.caught_by) or victim.grab_immunity>0 or victim.hitstun>0 or victim.freeze_remaining>0 or victim.sleep_remaining>0 or not victim.is_grounded():continue
  var gap:float=(victim.global_position.x-actor.global_position.x)*actor.facing
  if gap<=0 or gap>1.9 or gap<SPACING-NEAR_ALIGNMENT or gap>SPACING+MAX_ALIGNMENT or absf(victim.global_position.z-actor.global_position.z)>.12:continue
  if victim.facing*actor.facing>=0:continue # only independently fitted front receiving orientation
  if not safe_floor(victim):continue
  return victim
 return null
func begin(key:String):
 if key!="rko":classic=false;super.begin(key);return
 classic=false;phase_name="query";end_hold=0
 var victim=choose_receiver()
 classic=is_instance_valid(victim)
 super.begin(key)
 serial+=1;damage_ledger.clear()
 if not classic:
  phase_name="old";event("fallback",{"branch":"existing leaping RKO"});return
 origin=actor.global_position
 phase_name="alignment"
 victim.cancel_magic();victim.cancel_for_grab()
 caught=victim;caught_once=true;victim.caught_by=self;victim.velocity=Vector3.ZERO
 caught_origin=victim.global_position
 align_offset=(victim.global_position.x-origin.x)*direction-SPACING
 actor.add_collision_exception_with(victim);victim.add_collision_exception_with(actor);hull_exceptions.append(victim)
 receiver_view=victim._visual_root
 receiver=load("res://scripts/don_rko_2k23_receiver.gd").new();actor.get_parent().add_child(receiver)
 receiver.global_position=origin;receiver.rotation.y=0 if direction>0 else PI
 receiver.bind_appearance(victim);receiver.prepare_entry();receiver_view.hide()
 actor.last_move="RKO"
 event("capture",{"recipient":victim.character_id,"instance_id":victim.get_instance_id(),"gap":(victim.global_position.x-origin.x)*direction,"alignment":align_offset})
func catch_contact(view,d:Dictionary):
 if classic:return
 super.catch_contact(view,d)
func pair_index(t:float)->float:
 if not classic or move!="rko":return super.pair_index(t)
 return clampf(t*60,0,clip("rko").frames.size()-1)
func guard():
 if not classic or move!="rko":super.guard();return
 if not active:return
 if not eligible() or not is_instance_valid(caught) or not is_instance_valid(receiver):cancel();return
 if caught.caught_by!=self or caught.stocks<=0 or not caught.controls_enabled or caught.freeze_remaining>0 or caught.sleep_remaining>0:cancel()
func before_move():
 if not classic or not active or move!="rko":super.before_move();return
 guard()
 if not active:return
 var dt:float=actor.get_physics_process_delta_time();next_source_time=minf(CLASSIC_END,elapsed+dt)
 var d:Dictionary=clip("rko")
 expected_actor=origin+Vector3(pair_value(d.root_x,next_source_time)*direction,pair_value(d.root_y,next_source_time),0)
 actor.velocity=(expected_actor-actor.global_position)/dt
 actor.velocity.y=minf(actor.velocity.y,-.2) if expected_actor.y<=origin.y+.005 else actor.velocity.y
 actor.facing=direction
func receiver_wanted()->Vector3:
 var p:Vector3=receiver.root_at(elapsed)
 p.x+=align_offset*(1.0-smoothstep(0,ALIGN_END,elapsed))
 return origin+Basis(Vector3.UP,0 if direction>0 else PI)*p
func follow_caught(delta:float):
 if not classic:super.follow_caught(delta);return
 guard()
 if not active or not is_instance_valid(caught):return
 if slam:caught.hitstun=maxf(0,caught.hitstun-delta)
 var wanted:Vector3=receiver_wanted()
 caught.velocity=(wanted-caught.global_position)/maxf(delta,.001)
 caught.velocity.y=-.2
 if caught.velocity.length()>8.0:event("alignment_velocity_reject");cancel()
func terrain_wall(body)->bool:
 for i in body.get_slide_collision_count():
  var collision=body.get_slide_collision(i);var collider=collision.get_collider()
  if is_instance_valid(collider) and collider.is_in_group("fighters"):continue
  if absf(collision.get_normal().y)<.7:return true
 return false
func after_tick(delta:float):
 if not classic or not active or move!="rko":super.after_tick(delta);return
 guard()
 if not active:return
 if absf(actor.global_position.x-expected_actor.x)>.06 or terrain_wall(actor) or actor.is_on_ceiling() or terrain_wall(caught):event("terrain_cancel");cancel();return
 elapsed=next_source_time
 phase_name="alignment" if elapsed<ALIGN_END else ("catch" if elapsed<CLASSIC_IMPACT else "recovery")
 receiver.global_position=origin+Vector3(direction*align_offset*(1.0-smoothstep(0,ALIGN_END,elapsed)),0,0)
 receiver.display(elapsed)
 caught.get_node("BodyHurtboxes").sync()
 if not slam and elapsed>=CLASSIC_IMPACT-.000001:
  slam=true
  var target=caught;var token:int=target.get_instance_id()
  if not damage_ledger.has(token):
   damage_ledger[token]=true
   var before:float=target.damage_percent
   target.caught_by=null
   HURT.deliver(target,8.0,Vector3(direction,.25,0).normalized(),0.0,{"position":target.global_position},actor)
   if not active or not is_instance_valid(target) or target.stocks<=0 or not target.controls_enabled:cancel();return
   target.caught_by=self
   event("impact",{"recipient":target.character_id,"instance_id":token,"damage":target.damage_percent-before})
   receiver.display(elapsed)
 actor.attack_cooldown=.1
 if elapsed>=CLASSIC_END-.000001:finish_naturally()
var end_hold := 0
func present(delta:float,view)->bool:
 if end_hold>0 and not active:
  # Hold the clip's last standing frame until the idle is allowed to take over (a frame or two).
  end_hold-=1
  if view.idle_allowed(actor) or not clips.has("classic"):end_hold=0
  else:
   var h:Dictionary=clips.classic
   view.rotation.y=0 if direction>0 else PI
   for kind in ["positions","normals"]:view.material.set_shader_parameter("warrior_"+kind,h[kind])
   view.material.set_shader_parameter("warrior_last",h.frames.size()-1);view.material.set_shader_parameter("warrior_frame",float(h.frames.size()-1));view.material.set_shader_parameter("warrior_weight",1.0);view.material.set_shader_parameter("fall_weight",0.0);view.material.set_shader_parameter("rko_return_yaw",0.0)
   return true
 if not classic:return super.present(delta,view)
 if not active or move!="rko":return super.present(delta,view)
 guard()
 if not active:return false
 var d:Dictionary=clip("rko")
 actor._visual_root.scale=Vector3.ONE;view.rotation.y=0 if direction>0 else PI
 for kind in ["positions","normals"]:view.material.set_shader_parameter("warrior_"+kind,d[kind])
 view.material.set_shader_parameter("warrior_last",d.frames.size()-1);view.material.set_shader_parameter("warrior_frame",minf(elapsed*60,d.frames.size()-1));view.material.set_shader_parameter("warrior_weight",1.0);view.material.set_shader_parameter("fall_weight",0.0);view.material.set_shader_parameter("rko_return_yaw",0.0);view.gathering.hide()
 return true
func release_receiver():
 if not classic:super.release_receiver();return
 if is_instance_valid(caught) and caught.caught_by==self:
  caught.caught_by=null
  var hb=caught.get_node_or_null("BodyHurtboxes")
  if hb and hb.is_inside_tree() and not caught.is_queued_for_deletion():hb.sync()
 if soft_release and is_instance_valid(receiver_view) and is_instance_valid(receiver):
  _swap_back(receiver_view,receiver) # natural finish: give the native body two frames to reach its idle pose first
 else:
  if is_instance_valid(receiver_view):receiver_view.show()
  if is_instance_valid(receiver):receiver.queue_free()
 caught=null;receiver=null;receiver_view=null
var soft_release := false
func _swap_back(native_view,proxy):
 for i in 2:
  await actor.get_tree().process_frame
  if not is_instance_valid(actor) or not actor.is_inside_tree():break
 if is_instance_valid(native_view):native_view.show()
 if is_instance_valid(proxy):proxy.queue_free()
func finish_naturally():
 var turned:bool=classic and active and move=="rko"
 if turned:event("complete");phase_name="idle"
 soft_release=turned
 super.finish_naturally()
 if soft_release:release_receiver() # in case the parent chain did not release
 soft_release=false
 # The paired animation ends with Don's back to his victim; keep that facing instead of snapping round.
 # The shared return blend assumes the old RKO's facing and would spin or flatten him, so cut straight to idle:
 # the clip already ends on a held standing pose.
 if turned:
  actor.facing=-direction;return_key=""
  actor._visual_root.get_node("DonPiedroVisual").hurricane_exit_pose=true # idle at full weight at once, no ready-pose flash
  actor.velocity=Vector3.ZERO;end_hold=8
func cancel():
 if classic and active and move=="rko":event("cancel");phase_name="idle"
 super.cancel()
func _exit_tree():
 clear_hulls();release_receiver();super._exit_tree()
