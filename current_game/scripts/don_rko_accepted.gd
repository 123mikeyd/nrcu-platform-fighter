extends "res://scripts/don_superman_review.gd"

const PAIR_ROOT:="res://assets/don_corkscrew/"
var corkscrew_lane:="miss"
var audit_samples:Array=[]
var audit_current:Dictionary={}
var audit_enabled:bool=OS.get_environment("DIRECTION_AUDIT")=="1"
const PAIR_LAND:=28.0/30.0
const PAIR_IMPACT:=24.0/30.0
const PAIR_CATCH_START:=23.0/48.0
const PAIR_CATCH_END:=16.0/30.0 # Last authored common principal pose; no late divergent switch.
var pair_origin:=Vector3.ZERO
var pair_offset:=Vector3.ZERO
var startup_approachers:Dictionary={}
const REACH_STEP:=0.15
func reach_step(t:float)->float:
 return REACH_STEP*smoothstep(0.0,PAIR_CATCH_START,t)
func clip(key:String)->Dictionary:
 if key!="rko":return super.clip(key)
 var shown_lane:String="miss" if elapsed<=PAIR_CATCH_END else corkscrew_lane
 var cache_key:String="corkscrew_"+shown_lane
 if not clips.has(cache_key):
  var path:String=PAIR_ROOT+shown_lane+"/"
  var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path+"meta.json"))
  d.bytes=preload("res://scripts/rko_source_cache.gd").attacker_bytes(path+"positions.bin")
  d.positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBF,d.bytes))
  d.normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(path+"normals.bin")))
  d.ids=d.contact_vertex_ids;clips[cache_key]=d
 return clips[cache_key]
func pair_index(t:float)->float:
 var d:Dictionary=clip("rko");var n:int=d.times.size()-1
 if t>=float(d.times[n-1]):return n-1+clampf(inverse_lerp(float(d.times[n-1]),float(d.times[n]),t),0,1)
 return clampf(t*60,0,n)
func pair_value(values:Array,t:float)->float:
 var f:float=pair_index(t);var i:int=int(f)
 return lerpf(float(values[i]),float(values[mini(i+1,values.size()-1)]),f-i)
func position_at(d:Dictionary,id:int,t:float)->Vector3:
 if not d.has("receiver_roots"):return super.position_at(d,id,t)
 var f:float=pair_index(t);var i:int=int(f);var j:int=mini(i+1,d.frames.size()-1)
 var a:int=(i*8192+id)*12;var b:int=(j*8192+id)*12
 return Vector3(d.bytes.decode_float(a),d.bytes.decode_float(a+4),d.bytes.decode_float(a+8)).lerp(Vector3(d.bytes.decode_float(b),d.bytes.decode_float(b+4),d.bytes.decode_float(b+8)),f-i)
func begin(key:String):
 if key=="rko":corkscrew_lane="miss"
 super.begin(key)
 if key=="rko":pair_origin=actor.global_position;pair_offset=Vector3.ZERO;startup_approachers.clear()
func filter_input(input:Dictionary)->Dictionary:
 if not active or move!="rko":return super.filter_input(input)
 var blocked:Dictionary=input.duplicate()
 for name in ["left","right","up","down","attack","special","jump"]:blocked[name]=false
 actor._sample_short.clear();return blocked
func before_move():
 if not active or move!="rko":super.before_move();return
 var dt:float=actor.get_physics_process_delta_time();var d:Dictionary=clip("rko")
 actor.facing=direction


 for body in actor.get_tree().get_nodes_in_group("fighters"):
  if body==actor:continue
  var owned:bool=is_instance_valid(caught) and body==caught and body.caught_by==self
  if owned and not hull_exceptions.has(body):
   actor.add_collision_exception_with(body);body.add_collision_exception_with(actor);hull_exceptions.append(body)
  elif not owned and hull_exceptions.has(body):
   actor.remove_collision_exception_with(body);body.remove_collision_exception_with(actor);hull_exceptions.erase(body)
 next_source_time=elapsed if prone else minf(float(d.duration),elapsed+dt)
 var saved_elapsed:float=elapsed
 elapsed=next_source_time
 var next_data:Dictionary=clip("rko")
 elapsed=saved_elapsed

 actor.velocity.x=(pair_value(next_data.root_x,next_source_time)-pair_value(d.root_x,elapsed)+reach_step(next_source_time)-reach_step(elapsed))*direction/dt
 if not getting_up and not prone:
  actor.velocity.y=(pair_value(next_data.root_y,next_source_time)-pair_value(d.root_y,elapsed))/dt
  if elapsed>=land_time():actor.velocity.y=minf(actor.velocity.y,-.2)
func land_time()->float:return PAIR_LAND
func impact_time()->float:return PAIR_IMPACT
func catch_contact(view,d:Dictionary):
 if audit_enabled:
  audit_current={"source":elapsed,"tick":Engine.get_physics_frames(),"actor":str(actor.global_position),"direction":direction,"recipients":[],"points":[],"broad":[],"accepted":false}
  for body in actor.get_tree().get_nodes_in_group("fighters"):
   if body!=actor:audit_current.recipients.append(preload("res://scripts/audit_observer.gd").pose(body))
  audit_samples.append(audit_current)
 var q:=PhysicsShapeQueryParameters3D.new();var shape:=SphereShape3D.new();shape.radius=.035;q.shape=shape;q.collision_mask=7;q.margin=0;HURT.prepare(actor,q)
 for i in range(0,d.ids.size(),3):
  var point:Vector3=view.to_global(position_at(d,int(d.ids[i]),elapsed));q.transform=Transform3D(Basis.IDENTITY,point)
  if audit_enabled:audit_current.points.append([point.x,point.y,point.z])
  for hit in actor.get_world_3d().direct_space_state.intersect_shape(q,64):
   var victim=HURT.resolve(hit.collider)
   if not actor.can_hit(victim) or victim.character_id not in ["doge_man","teknium","don_piedro","turbofit","bobo","witcheer","mephisto","ggb"] or is_instance_valid(victim.caught_by) or victim.grab_immunity>0:continue
   if audit_enabled:audit_current.broad.append({"id":victim.character_id,"point":[point.x,point.y,point.z],"collider":str(hit.collider.get_path()),"shape":hit.shape})
   if not native_surface_near(victim,point,.035):continue
   if audit_enabled:
    audit_current.accepted=true
    audit_current.accepted_pose=preload("res://scripts/audit_observer.gd").pose(victim)

   victim.cancel_magic();victim.cancel_for_grab()
   if victim.character_id=="don_piedro":victim.don_selected_kit.cancel()
   corkscrew_lane="front" if victim.facing*direction<0 else "rear"
   caught=victim;caught_once=true;victim.caught_by=self;victim.velocity=Vector3.ZERO
   receiver_view=victim._visual_root
   if victim.character_id!="doge_man":
    if victim.character_id=="ggb":receiver=preload("res://scripts/don_rko_ggb_receiver.gd").new()
    elif victim.character_id=="don_piedro":receiver=preload("res://scripts/don_rko_vat_receiver.gd").new()
    else:receiver=preload("res://scripts/don_rko_articulated_receiver.gd").new()
    actor.get_parent().add_child(receiver)
    receiver.bind_native(victim,self,int(d.ids[i]),point)
    caught_origin=victim.global_position;receiver_origin=Vector3.ZERO
    trial_events.append({"event":"catch","time":elapsed,"tick":Engine.get_physics_frames(),"native":victim.character_id,"point":point})
    return
   receiver_view.hide()
   receiver=preload("res://scripts/don_corkscrew_receiver.gd").new();receiver.corkscrew_lane=corkscrew_lane;actor.get_parent().add_child(receiver);receiver.bind_appearance(victim)
   receiver.rotation.y=0 if direction>0 else PI
   caught_origin=victim.global_position;receiver_origin=receiver.root_at(receiver_clock(elapsed))
   pair_origin=actor.global_position-Vector3(pair_value(d.root_x,elapsed)*direction,pair_value(d.root_y,elapsed),0)
   pair_offset=caught_origin-(pair_origin+Basis(Vector3.UP,0 if direction>0 else PI)*receiver_origin)
   receiver.global_position=pair_origin+pair_offset
   receiver.display(receiver_clock(elapsed))
   trial_events.append({"event":"catch","time":elapsed,"tick":Engine.get_physics_frames(),"point":point,"actor":actor.global_position,"victim":victim.global_position,"receiver_offset":pair_offset})
   return
func native_surface_near(victim,point:Vector3,radius:float)->bool:
 if victim.character_id in ["mephisto","ggb"]:return preload("res://scripts/don_rko_girl_contact.gd").surface_near(victim,point,radius)
 if victim.character_id!="don_piedro":return preload("res://scripts/don_trial_contact.gd").surface_near(victim,point,radius)
 var h=victim.get_node("BodyHurtboxes");h.sync()
 var ids:Array=h.view.data.original_vertex_ids
 var triangles:Array=h.view.data.indices
 for j in range(0,triangles.size(),3):
  var a:Vector3=h.vertex(int(ids[int(triangles[j])]));var b:Vector3=h.vertex(int(ids[int(triangles[j+1])]));var c:Vector3=h.vertex(int(ids[int(triangles[j+2])]))
  if point.x<minf(a.x,minf(b.x,c.x))-radius or point.x>maxf(a.x,maxf(b.x,c.x))+radius:continue
  if point.y<minf(a.y,minf(b.y,c.y))-radius or point.y>maxf(a.y,maxf(b.y,c.y))+radius:continue
  if point.z<minf(a.z,minf(b.z,c.z))-radius or point.z>maxf(a.z,maxf(b.z,c.z))+radius:continue
  var n:Vector3=(b-a).cross(c-a).normalized();var dist:float=(point-a).dot(n);var p:Vector3=point-n*dist
  if absf(dist)<=radius and (b-a).cross(p-a).dot(n)>=0 and (c-b).cross(p-b).dot(n)>=0 and (a-c).cross(p-c).dot(n)>=0:return true
  for edge in [[a,b],[b,c],[c,a]]:
   if point.distance_to(Geometry3D.get_closest_point_to_segment(point,edge[0],edge[1]))<=radius:return true
 return false
func release_receiver():
 if is_instance_valid(receiver) and receiver.has_method("restore"):receiver.restore()
 super.release_receiver()
func follow_caught(delta:float):
 if active and move=="rko" and is_instance_valid(caught) and is_instance_valid(receiver):



  if slam and caught.get("hitstun")!=null:caught.hitstun=maxf(0.0,caught.hitstun-delta)
  var p:Vector3=receiver.root_at(receiver_clock(elapsed))
  var wanted:float=caught_origin.x+(p.x-receiver_origin.x)*direction
  caught.velocity=Vector3((wanted-caught.global_position.x)/maxf(delta,.001),0,0)
 else:super.follow_caught(delta)
func after_tick(delta:float):
 if not active or move!="rko":super.after_tick(delta);return
 guard()
 if not active:return
 var view=actor._visual_root.get_node("DonPiedroVisual");view.rotation.y=0 if direction>0 else PI
 var old:float=elapsed;elapsed=next_source_time
 if not caught_once and not prone and not getting_up:
  var end:float=elapsed;var t:float=maxf(old,PAIR_CATCH_START)
  while t<=minf(end,PAIR_CATCH_END)+.000001:
   elapsed=t;catch_contact(view,clip("rko"))
   if caught_once:break
   t+=1.0/120
  elapsed=end
  if not caught_once and elapsed>PAIR_CATCH_END and not has_whiff():trial_events.append({"event":"whiff","tick":Engine.get_physics_frames()})
 if is_instance_valid(receiver):receiver.display(receiver_clock(elapsed))
 if caught_once and not slam and elapsed>=PAIR_IMPACT:
  slam=true
  if is_instance_valid(caught):
   var audio_damage_before:float=caught.damage_percent
   caught.caught_by=null;HURT.deliver(caught,8.0,Vector3(direction,.25,0).normalized(),0.0,{"position":caught.global_position},actor);caught.caught_by=self
   if caught.damage_percent>audio_damage_before:preload("res://scripts/local_audio_polish.gd").bank(actor).rko_success()
   trial_events.append({"event":"slam","tick":Engine.get_physics_frames(),"damage":8.0})


   if is_instance_valid(receiver):receiver.display(receiver_clock(elapsed))
 if elapsed>=PAIR_LAND:getting_up=true
 actor.attack_cooldown=.1
 if elapsed>=float(clip("rko").duration):finish_naturally()
func present(delta:float,view)->bool:
 if not active or move!="rko":return super.present(delta,view)
 guard()
 if not active:return false
 var d:Dictionary=clip("rko")
 for kind in ["positions","normals"]:view.material.set_shader_parameter("warrior_"+kind,d[kind])
 view.material.set_shader_parameter("warrior_last",d.frames.size()-1);view.material.set_shader_parameter("warrior_frame",pair_index(elapsed));view.material.set_shader_parameter("warrior_weight",1.0);view.material.set_shader_parameter("fall_weight",0.0);view.material.set_shader_parameter("rko_return_yaw",0.0);view.gathering.hide();return true
func present_return(delta:float,view):
 var paired:bool=return_key=="rko"
 super.present_return(delta,view)
 if paired:view.material.set_shader_parameter("rko_return_yaw",0.0)
func finish_naturally():
 if not active or move!="rko":super.finish_naturally();return
 var sample:float=pair_index(elapsed)
 super.finish_naturally();return_sample=sample;getting_up=false;prone=false

func cancel():
 if is_instance_valid(actor):
  var audio=actor.get_node_or_null("LocalAudioPolish")
  if audio:audio.stop_move()
 super.cancel()

func receiver_clock(t:float)->float:
 if is_instance_valid(receiver) and receiver.get("corkscrew_lane")!=null:return t
 if t<=PAIR_CATCH_END:return t
 if t<=PAIR_IMPACT:return lerpf(PAIR_CATCH_END,1.0,inverse_lerp(PAIR_CATCH_END,PAIR_IMPACT,t))
 return lerpf(1.0,3.683333333,inverse_lerp(PAIR_IMPACT,1.4,t))
