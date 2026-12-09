extends "res://scripts/don_trial_kit.gd"



var leap_time:=0.0
var prone:=false
var getting_up:=false
var move_held:={}
var tick_start:=Vector3.ZERO
var next_source_time:=0.0
var root_y:Array=[]
const LAND_SOURCE:=63.0/30.0 # native frame217: back contact
const REST_SOURCE:=70.0/30.0 # native frame224: same back pose
func clip(key:String)->Dictionary:
 var d:Dictionary=super.clip(key)
 if key=="rko" and not d.get("leap_prepared",false):


  var ids:Array=actor._visual_root.get_node("DonPiedroVisual").data.original_vertex_ids
  var bytes:PackedByteArray=d.bytes.duplicate()
  for frame in d.frames.size():
   var low:=100.0
   for id in ids:low=minf(low,bytes.decode_float((frame*8192+int(id))*12+4))
   var lift:float=maxf(0.0,low-.004)
   root_y.append(lift*.85)
   for id in range(8192):
    var offset:int=(frame*8192+id)*12+4
    bytes.encode_float(offset,bytes.decode_float(offset)-lift)
  d.bytes=bytes
  d.positions=ImageTexture.create_from_image(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBF,bytes))
  d.ids=d.contact_vertex_ids # actual native hands/forearms, not prior pelvis catch
  d.leap_prepared=true
 return d
func begin(key:String):
 super.begin(key)
 if key=="rko":
  leap_time=0;prone=false;getting_up=false;move_held={}
  var raw:Dictionary=actor.read_controls(0)
  for name in ["left","right","up","down"]:move_held[name]=raw.get(name,false)
  actor.last_move="LEAPING RKO (v004 TRIAL)"
func filter_input(input:Dictionary)->Dictionary:
 if not active or move!="rko":return input
 var fresh:=false
 for name in ["left","right","up","down"]:
  var down:bool=input.get(name,false)
  if down and not move_held.get(name,false):fresh=true
  move_held[name]=down
 if prone and fresh:
  prone=false;getting_up=true;elapsed=REST_SOURCE
  trial_events.append({"event":"movement_getup","tick":Engine.get_physics_frames()})
 var blocked:Dictionary=input.duplicate()
 for name in ["left","right","up","down","attack","special","jump"]:blocked[name]=false
 actor._sample_short.clear()
 return blocked
func source_at(t:float)->float:

 if t<=.26:return t/.26*(25.0/30)
 return minf(LAND_SOURCE,25.0/30+(t-.26)/.55*(38.0/30))
func sample(values:Array,t:float)->float:
 var f:float=clampf(t*60,0,values.size()-1);var i:int=int(f)
 return lerpf(float(values[i]),float(values[mini(i+1,values.size()-1)]),f-i)
func height_at(t:float,source:float)->float:

 var entry:float=.24*sin(PI*clampf(t/.40,0,1)) if t<.40 else 0.0
 return sample(root_y,source)+entry
func travel_at(t:float)->float:
 return 1.25*clampf(t/.43,0,1)
func before_move():
 if not active or move!="rko":super.before_move();return
 var dt:float=actor.get_physics_process_delta_time()
 tick_start=actor.global_position
 actor.facing=direction
 if hull_exceptions.is_empty() and not prone and not getting_up:
  for body in actor.get_tree().get_nodes_in_group("fighters"):
   if body!=actor:actor.add_collision_exception_with(body);body.add_collision_exception_with(actor);hull_exceptions.append(body)
 if prone:
  actor.velocity.x=0;next_source_time=elapsed;return
 if getting_up:
  next_source_time=minf(float(clip("rko").duration),elapsed+dt*4.0)
  actor.velocity.x=(sample(clip("rko").root_x,next_source_time)-sample(clip("rko").root_x,elapsed))*direction/dt
  return
 next_source_time=source_at(leap_time+dt)
 actor.velocity.x=0.0 if caught_once else (travel_at(leap_time+dt)-travel_at(leap_time))*direction/dt

 actor.velocity.y=(height_at(leap_time+dt,next_source_time)-height_at(leap_time,elapsed))/dt
 if leap_time>=.81:actor.velocity.y=minf(actor.velocity.y,-.2)
func after_tick(delta:float):
 if not active or move!="rko":super.after_tick(delta);return
 guard()
 if not active:return
 var view=actor._visual_root.get_node("DonPiedroVisual")
 actor._visual_root.scale=Vector3.ONE;view.rotation.y=0 if direction>0 else PI
 var old:float=elapsed
 elapsed=next_source_time
 if not prone and not getting_up:leap_time+=delta

 if not caught_once and not prone and not getting_up:
  var end:float=elapsed
  var t:float=maxf(old,26.0/30)
  while t<=minf(end,40.0/30)+.000001:
   elapsed=t
   catch_contact(view,clip("rko"))
   if caught_once:break
   t+=1.0/120
  elapsed=end
 if not caught_once and leap_time>=.49 and not has_whiff():
  trial_events.append({"event":"whiff","tick":Engine.get_physics_frames()})
 if is_instance_valid(receiver):receiver.display(maxf(0,elapsed-25.0/30))
 if caught_once and not slam and elapsed>=61.0/30:
  slam=true
  if is_instance_valid(caught):
   caught.caught_by=null
   HURT.deliver(caught,8.0,Vector3(direction,.25,0).normalized(),0.0,{"position":caught.global_position},actor)
   caught.caught_by=self
   trial_events.append({"event":"slam","tick":Engine.get_physics_frames(),"damage":8.0})
 if not prone and not getting_up and elapsed>=LAND_SOURCE and actor.is_grounded():
  elapsed=LAND_SOURCE
  release_receiver();clear_hulls();actor.velocity.x=0
  if caught_once:getting_up=true;elapsed=REST_SOURCE
  else:
   prone=true;actor.last_move="RKO MISS — MOVE TO GET UP"
   trial_events.append({"event":"prone","tick":Engine.get_physics_frames()})
 actor.attack_cooldown=.1
 if getting_up and elapsed>=float(clip("rko").duration):finish_naturally()
func has_whiff()->bool:
 for event in trial_events:
  if event.event=="whiff":return true
 return false
func present_return(delta:float,view):
 view.material.set_shader_parameter("rko_return_yaw",PI if return_key=="rko" else 0.0)
 super.present_return(delta,view)
func present(delta:float,view)->bool:
 view.material.set_shader_parameter("rko_return_yaw",0.0)
 var result:bool=super.present(delta,view)
 if active and move=="rko":view.material.set_shader_parameter("warrior_frame",minf(elapsed*60,float(clip("rko").frames.size()-1)))
 return result
func cancel():
 prone=false;getting_up=false;move_held.clear();leap_time=0
 super.cancel()
