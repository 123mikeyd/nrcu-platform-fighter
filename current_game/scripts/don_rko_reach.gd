extends "res://scripts/don_rko_simple_hands.gd"


var anatomical_step:=0.0
var anatomical_target:=""
func begin(key:String):
 anatomical_step=0;anatomical_target=""
 super.begin(key)
 if key!="rko" or not actor.is_grounded():return
 var best:float=INF
 for body in actor.get_tree().get_nodes_in_group("fighters"):
  if body==actor or body.character_id not in ["witcheer","mephisto"] or not actor.can_hit(body) or not body.is_grounded():continue
  var gap:float=(body.global_position.x-actor.global_position.x)*direction
  if gap<=0 or gap>1.15 or body.facing*direction<0 or gap>=best:continue
  for skeleton in body._visual_root.find_children("*","Skeleton3D",true,false):
   if body.character_id=="mephisto" and not "ApprovedGirl2" in str(skeleton.get_path()):continue
   var bone:int=skeleton.find_bone("DEF-spine.003" if body.character_id=="mephisto" else "Spine")
   if bone<0:continue
   var chest:Vector3=skeleton.global_transform*skeleton.get_bone_global_pose(bone).origin
   var clearance:float=.10 if body.character_id=="mephisto" else .06
   anatomical_step=clampf((chest.x-body.global_position.x)*direction+clearance,0,.85)
   anatomical_target=body.character_id;best=gap
 if anatomical_step>0:trial_events.append({"event":"visible_anatomical_approach","target":anatomical_target,"distance":anatomical_step,"start":.12,"end":.55})
func before_move():
 super.before_move()
 if not active or move!="rko" or caught_once or prone or getting_up or anatomical_step<=0:return
 var dt:float=actor.get_physics_process_delta_time()
 var step:float=anatomical_step*(smoothstep(.12,.55,next_source_time)-smoothstep(.12,.55,elapsed))
 actor.velocity.x+=direction*step/maxf(dt,.00001)
