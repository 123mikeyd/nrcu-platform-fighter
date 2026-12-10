extends "res://scripts/don_rko_active_hands.gd"

var fitted:Array=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/rko_hand_capsules.json"))
var profiles:Array=[]
var convex:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/rko_hand_convex.json"))
var support_cache:Array=[{},{},{},{}]
var normals:=PackedVector3Array()
func support_values(side:int,t:float)->PackedFloat64Array:
 if support_cache[side].has(t):return support_cache[side][t]
 var f:float=clampf(t*60,0,convex.supports.size()-1);var i:int=int(f);var j:int=mini(i+1,convex.supports.size()-1)
 var values:=PackedFloat64Array()
 for n in convex.normals.size():values.append(lerpf(convex.supports[i][side][n],convex.supports[j][side][n],f-i))
 if support_cache[side].size()>512:support_cache[side].clear()
 support_cache[side][t]=values
 return values
func convex_sweep(side:int,t0:float,t1:float,xf0:Transform3D,xf1:Transform3D)->Array:
 var intervals:Array=[]
 for s in 4:
  var f0:float=s/4.0;var f1:float=(s+1)/4.0
  var x0:Transform3D=xf0.interpolate_with(xf1,f0);var x1:Transform3D=xf0.interpolate_with(xf1,f1)
  var planes:Array[Plane]=[]
  var v0:PackedFloat64Array=support_values(side,lerpf(t0,t1,f0));var v1:PackedFloat64Array=support_values(side,lerpf(t0,t1,f1))
  var basis:Basis=x0.basis.orthonormalized();var scale0:float=x0.basis.x.length();var scale1:float=x1.basis.x.length()
  for i in normals.size():
   var normal:Vector3=basis*normals[i]
   var d0:float=v0[i]*scale0+normal.dot(x0.origin)
   var d1:float=v1[i]*scale1+normal.dot(x1.origin)
   planes.append(Plane(normal,d0+float(convex.skin)))
   planes.append(Plane(normal,d1+float(convex.skin)))
  intervals.append(planes)
 return intervals
func _init():
 sweep=preload("res://scripts/rko_fast_sweep.gd").new()
 for n in convex.normals:normals.append(vector(n))
 var offset:float=preload("res://scripts/rko_source_cache.gd").ATTACK_ORIGIN_X
 for frame in fitted:
  for limb in frame:
   limb.a[0]+=offset;limb.b[0]+=offset
 for frame in convex.supports:
  for limb in frame:
   for i in normals.size():limb[i]+=normals[i].x*offset
func _ready():
 super._ready()
 preload("res://scripts/rko_source_cache.gd").prewarm(hand_ids)
func clip(key:String)->Dictionary:
 if key=="rko" and caught_once:return preload("res://scripts/rko_source_cache.gd").branch(corkscrew_lane,branch_frame,hand_ids)
 return super.clip(key)
func vector(v:Array)->Vector3:return Vector3(v[0],v[1],v[2])
func hand_shape(side:int,t:float,xf:Transform3D)->Array:
 var f:float=clampf(t*60,0,fitted.size()-1);var i:int=int(f);var j:int=mini(i+1,fitted.size()-1)
 var a:Dictionary=fitted[i][side];var b:Dictionary=fitted[j][side]
 var scale:float=maxf(xf.basis.x.length(),maxf(xf.basis.y.length(),xf.basis.z.length()))
 return [xf*vector(a.a).lerp(vector(b.a),f-i),xf*vector(a.b).lerp(vector(b.b),f-i),lerpf(a.r,b.r,f-i)*scale,int(a.socket)]
func begin(key:String):
 profiles.clear();super.begin(key)
func after_tick(delta:float):
 if active and move=="rko" and not caught_once:
  var view=actor._visual_root.get_node("DonPiedroVisual");view.rotation.y=0 if direction>0 else PI
  var first:bool=true;var bounds:=AABB()

  for step in 3:
   var alpha:float=step/2.0;var t:float=lerpf(elapsed,next_source_time,alpha)
   var xf:Transform3D=previous_view.interpolate_with(view.global_transform,alpha)
   for side in fitted[0].size():
    var h:Array=hand_shape(side,t,xf);var r:Vector3=Vector3.ONE*h[2]
    var lo:Vector3=h[0].min(h[1])-r;var hi:Vector3=h[0].max(h[1])+r
    var box:=AABB(lo,hi-lo)
    bounds=box if first else bounds.merge(box);first=false
  sweep.query_bounds=bounds.grow(.03501)
 super.after_tick(delta)
 if active and move=="rko" and not sweep.profile.is_empty():profiles.append(sweep.profile.duplicate())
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
 if OS.get_environment("DENSE_DIAG")=="1":
  for id in hand_ids:record.segments.append([int(id),transform0*position_at(d,int(id),t0),transform1*position_at(d,int(id),t1)])


 var has_triangles:=false
 for victim in recipients:
  if not sweep.grids.get(victim.get_instance_id(),{}).get("triangles",[]).is_empty():has_triangles=true;break
 if not has_triangles:
  if audit_enabled:sweep_log.append(record)
  return
 for side in fitted[0].size():
  var h0:Array=hand_shape(side,t0,transform0);var h1:Array=hand_shape(side,t1,transform1)
  var id:int=h0[3]
  var shape:Array=convex_sweep(side,t0,t1,transform0,transform1)
  if audit_enabled:
   if OS.get_environment("DENSE_DIAG")!="1":record.segments.append([id,h0[0],h1[0]])
   record["convex_"+str(side)]=shape
  for victim in recipients:
   if not sweep.accepts_convex(victim,shape,alpha0,alpha1):continue
   elapsed=t1;catch_time=t1;branch_frame=clampi(int(ceil(t1*60.0-.00001)),32,48)
   victim.cancel_magic();victim.cancel_for_grab()
   if victim.character_id=="don_piedro":victim.don_selected_kit.cancel()
   corkscrew_lane="front" if victim.facing*direction<0 else "rear"
   caught=victim;caught_once=true;victim.caught_by=self;victim.velocity=Vector3.ZERO
   if not hull_exceptions.has(victim):
    actor.add_collision_exception_with(victim);victim.add_collision_exception_with(actor);hull_exceptions.append(victim)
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
   trial_events.append({"event":"catch","time":t1,"tick":Engine.get_physics_frames(),"native":victim.character_id,"point":socket,"witness":sweep.last_witness.duplicate(),"branch_frame":branch_frame,"striking_region":fitted[0][side].side})
   if audit_enabled:sweep_log.append(record)
   return
 if audit_enabled:sweep_log.append(record)
