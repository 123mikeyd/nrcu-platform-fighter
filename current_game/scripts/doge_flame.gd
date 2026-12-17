extends Node

const HURT=preload("res://scripts/body_hurtboxes.gd")
var actor
var base_view
var view
var upper:Dictionary
var upper_regions:Dictionary
var active:=false
var move:=""
var elapsed:=0.0
var next_time:=0.0
var direction:=1.0
var observed_tick:=-1
var observed_queries:Array=[]
var upper_targets:Array=[]
var upper_flight:=false
var upper_step:=0.0
var upper_started_air:=false
var trial_events:Array=[]
var fx
const UPPER_SHRINK:=.88
const UPPER_MARGIN:=.02
func _ready():
 actor=get_parent();base_view=actor._visual_root.get_node("DogeVisual")
 var p="res://assets/doge_flame/"
 upper=JSON.parse_string(FileAccess.get_file_as_string(p+"meta.json"));upper.bytes=FileAccess.get_file_as_bytes(p+"positions.bin")
 upper_regions=JSON.parse_string(FileAccess.get_file_as_string(p+"regions.json")).regions
 upper.positions=ImageTexture.create_from_image(Image.create_from_data(2048,upper.frames.size()*int(upper.rows),false,Image.FORMAT_RGBF,upper.bytes))
 upper.normals=ImageTexture.create_from_image(Image.create_from_data(2048,upper.frames.size()*int(upper.rows),false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(p+"normals.bin")))
 view=load("res://scripts/doge_flame_view.gd").new();view.name="DogeFlameVisual";actor._visual_root.add_child(view);view.setup(self)
 fx=load("res://scripts/doge_flame_fx.gd").new();actor.add_child(fx);fx.setup(self)
func eligible()->bool:
 return actor.controls_enabled and actor.stocks>0 and actor.hitstun<=0 and actor.freeze_remaining<=0 and not actor.magic_locked() and not is_instance_valid(actor.caught_by) and not (actor.tumble and actor.tumble.active)
func filter_input(input:Dictionary)->Dictionary:
 if active:actor._sample_short.clear()
 return input
func position_at(d:Dictionary,id:int,t:float)->Vector3:
 var f:float=clampf(t*60,0,d.frames.size()-1);var i:int=int(f);var j:int=mini(i+1,d.frames.size()-1);var a:int=(i*int(d.stride)+id)*12;var b:int=(j*int(d.stride)+id)*12
 return Vector3(d.bytes.decode_float(a),d.bytes.decode_float(a+4),d.bytes.decode_float(a+8)).lerp(Vector3(d.bytes.decode_float(b),d.bytes.decode_float(b+4),d.bytes.decode_float(b+8)),f-i)
func begin_uppercut(aim:Vector2):
 if active or not eligible() or actor.recovery_spent or actor.attack_cooldown>0 or actor.landing_lag>0:return
 actor.cancel_for_grab();upper_started_air=not actor.is_grounded();actor.recovery_spent=true;actor.jumps_used=2
 if absf(aim.x)>.1:actor.facing=signf(aim.x)
 direction=actor.facing;active=true;move="uppercut";elapsed=19.0/60.0 if upper_started_air else 0.0;next_time=elapsed;upper_flight=false;upper_step=0;upper_targets.clear()
 actor.velocity=Vector3(4*direction,13.5,0) if upper_started_air else Vector3.ZERO
 actor.attack_cooldown=upper.duration;actor.last_move="DOGE UP SPECIAL: FLAME UPPERCUT"
 base_view.hide();present_upper();trial_events.append({"event":"upper_start","tick":Engine.get_physics_frames(),"air":upper_started_air})
func advance(t:float,dt:float)->float:
 var spent:float=minf(dt,maxf(0,23.0/60.0-t)/1.25)
 return t+spent*1.25+(dt-spent)
func root_value(values:Array,t:float)->float:
 var f:float=clampf(t*120,0,values.size()-1);var i:int=int(f)
 return lerpf(float(values[i]),float(values[mini(i+1,values.size()-1)]),f-i)
func guard():
 if active and not eligible():cancel()
func before_move():
 if active:actor._visual_root.scale=Vector3.ONE
 guard()
 if not active:return
 var dt:float=actor.get_physics_process_delta_time();next_time=minf(upper.duration,advance(elapsed,dt));actor.facing=direction
 if elapsed<19.0/60.0 and next_time>=19.0/60.0:actor.velocity.y=13.5
 actor.velocity.x=direction*4.0 if next_time>=19.0/60.0 else 0.0
 upper_flight=next_time>=19.0/60.0 # Ground load preserved; airborne skips grounded preparation.
func present_upper():
 view.rotation.y=0 if direction>0 else PI;view.display(upper,elapsed);view.position.y=0
func after_tick(delta:float):
 guard()
 if not active:return
 if elapsed>20.0/60.0 and (actor.is_on_ceiling() or (actor.velocity.y<=0 and actor.is_grounded())):finish("upper_collision_end");return
 if upper_flight and elapsed>=65.0/60.0 and not actor.is_grounded():finish("upper_flight_end");return
 var t:float=elapsed
 while t<next_time-.000001:
  t=minf(t+1.0/120,next_time)
  if t<19.0/60 or t>35.0/60:continue

  for region in ["RightHand","RightForeArm"]:
   var points:=PackedVector3Array()
   for id in upper_regions[region]:points.append(view.to_global(position_at(upper,int(id),t))-actor.global_position)
   var mid:=Vector3.ZERO
   for p in points:mid+=p
   mid/=maxf(1,points.size())
   for i in points.size():points[i]=mid+(points[i]-mid)*UPPER_SHRINK # slightly tighter than the raw glove/forearm hull
   var shape:=ConvexPolygonShape3D.new();shape.points=points
   var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,actor.global_position);q.collision_mask=7;q.margin=UPPER_MARGIN;q.set_meta('region',region);HURT.prepare(actor,q)
   if OS.get_environment("OBSERVE")=="1":
    if observed_tick!=Engine.get_physics_frames():observed_queries.clear();observed_tick=Engine.get_physics_frames()
    observed_queries.append({"tick":observed_tick,"source":t,"region":region,"shape":shape,"transform":q.transform,"mask":q.collision_mask,"margin":q.margin})
   preload("res://scripts/combat_lab_observer.gd").hull(actor,q) # LAB_OBSERVER_ONLY
   var hits=preload("res://scripts/scoped_planar_contacts.gd").sample(actor,q,64)
   for hit in hits:
    var point:Vector3=hit.position
    var victim=HURT.resolve(hit.collider)
    if not actor.can_hit(victim) or victim in upper_targets:continue
    upper_targets.append(victim);hit.position=point
    HURT.deliver(victim,7.0,Vector3(direction,.85,0).normalized(),3.5,hit,actor)
    trial_events.append({"event":"upper_hit","recipient":victim.character_id,"source_time":t,"tick":Engine.get_physics_frames(),"point":[point.x,point.y,point.z]})
 elapsed=next_time;actor.attack_cooldown=.1;present_upper()
 if elapsed>=upper.duration:finish("upper_complete")
func finish(reason:String):
 if not active:return
 upper_flight=false;upper_step=0;observed_queries.clear();fx.hide()
 trial_events.append({"event":reason,"time":elapsed,"tick":Engine.get_physics_frames()})
 active=false;move="";actor.attack_cooldown=0;view.hide();base_view.show()
 if reason!="interrupted" and not actor.is_grounded() and eligible():
  actor.air_doge.phase="fall";actor.air_doge.elapsed=0;actor.air_doge.facing=direction;actor.air_doge.actor_stock=actor.stocks
func cancel():finish("interrupted")
func _exit_tree():
 if active:finish("interrupted")
