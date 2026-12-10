extends "res://scripts/don_leap_trial.gd"

func start(aim:Vector2,air:bool):
 if not air and absf(aim.x)>.1 and absf(aim.y)<=.1:
  if active or not eligible() or actor.attack_cooldown>0 or actor.landing_lag>0:return
  actor.facing=signf(aim.x)
  begin("rko")
  actor.last_move="LEAPING RKO"
  return
 super.start(aim,air)
func press_combo():
 if active and move=="neutral" and combo_beat<2 and eligible():next_chop=true

var beam_stopped:=false
var beam_stop_point:=Vector3.ZERO
var beam_stop_kind:=""
func start_beam():
 var was_active:bool=active
 super.start_beam()
 if not was_active and active and move=="beam":
  beam_stopped=false;beam_stop_point=Vector3.ZERO;beam_stop_kind=""
func beam_query(origin:Vector3,end:Vector3)->Array:
 var dir:Vector3=(end-origin).normalized()
 var length:float=maxf(origin.distance_to(end),.000001)
 var shape:=BoxShape3D.new();shape.size=Vector3(length,.20,.20)
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.margin=0;q.collision_mask=5
 q.transform=Transform3D(Basis(Quaternion(Vector3.RIGHT,dir)),(origin+end)*.5)
 HURT.prepare(actor,q)
 var excluded:Array[RID]=q.exclude
 for fighter in actor.get_tree().get_nodes_in_group("fighters"):
  if not actor.can_hit(fighter) or fighter.stocks<=0:
   excluded.append(fighter.get_rid())
   for body in fighter.find_children("*","CollisionObject3D",true,false):excluded.append(body.get_rid())
 q.exclude=excluded
 return actor.get_world_3d().direct_space_state.intersect_shape(q,256)
func beam_tick(time:float,view,d:Dictionary):
 if not beam_fired or time<BEAM_START or time>BEAM_END:
  if beam_fx and beam_fired:beam_fx.stop()
  if beam_turn_fx:beam_turn_fx.stop()
  return
 if not beam_anchored:
  beam_anchor=beam_origin(view,d);beam_anchored=true
  beam_bend=beam_path_point(beam_path_length())
 var travel:float=minf(beam_path_length(),maxf(.001,(time-BEAM_START)*beam_travel_speed))
 var desired:Vector3=beam_path_point(travel)
 if not beam_stopped:
  var hits:Array=beam_query(beam_anchor,desired)
  if not hits.is_empty():

   var low:=0.0;var high:=travel
   for iteration in 16:
    var mid:float=(low+high)*.5
    if beam_query(beam_anchor,beam_path_point(maxf(.000001,mid))).is_empty():low=mid
    else:high=mid
   beam_stop_point=beam_path_point(high);beam_stopped=true;beam_endpoint_time=time
   preload("res://scripts/local_audio_polish.gd").bank(actor).cue("beam",0.2)
   var first:Array=beam_query(beam_anchor,beam_stop_point)

   var chosen:Dictionary={}
   for hit in first:
    var body=HURT.resolve(hit.collider)
    if not body.is_in_group("fighters"):chosen=hit;break
    if chosen.is_empty() and actor.can_hit(body):chosen=hit
   if not chosen.is_empty():
    var victim=HURT.resolve(chosen.collider)
    beam_stop_kind="wall"
    if actor.can_hit(victim):
     beam_stop_kind=victim.character_id
     var damage:float=beam_damage(high);targets.append(victim);chosen.position=beam_stop_point
     contacts.append({"move":"beam","time":elapsed,"victim":victim.character_id,"serial":serial,"distance":high,"damage":damage,"radius":.10})
     HURT.deliver(victim,damage,(beam_direction()+Vector3.UP*.25).normalized(),4.0*damage/8.0,chosen,actor)
 beam_tip=beam_stop_point if beam_stopped else desired
 beam_points=PackedVector3Array([beam_anchor,beam_tip]);beam_widths=PackedFloat32Array([.10,.10])
 beam_fx.release_effect(beam_anchor,beam_anchor+Vector3(direction*.001,0,0),time-BEAM_START)
 beam_fx.shell.hide();beam_fx.core.hide();beam_fx.traces.hide()
 if beam_turn_fx==null:
  beam_turn_fx=preload("res://scripts/don_beam_path_fx.gd").new();actor.add_child(beam_turn_fx)
 beam_turn_fx.core.show();beam_turn_fx.shell.show()
 beam_turn_fx.draw_path(beam_points,beam_widths)
 if travel>=beam_path_length() and beam_endpoint_time<0:beam_endpoint_time=time
 beam_turn_fx.draw_endpoint(beam_tip,time-beam_endpoint_time if beam_endpoint_time>=0 else -1.0)

