extends Node3D

var view
var model:Node3D
var donor_model:Node3D
var donor_skeleton:Skeleton3D
var adapter=preload("res://scripts/mephisto_rebuilt_adapter.gd").new()
var skeleton:Skeleton3D
var player:AnimationPlayer
var clock=0.0
var lore
var clips={}
var body_materials:Array[ShaderMaterial]=[]
var backhand_light:=0.0
var mist=[]
var mist_history:Array[Vector3]=[]
@export var mist_density=.32
@export var mist_spread=.22
@export var mist_speed=.65
const BODY_SCALE=1.5
const RUST_PALETTE=false # true: draw the guardian in the old flat rust colour instead of his own skin texture
const OWN_TINT=Color(1,1,1) # multiplies his own texture when RUST_PALETTE is false
const RUST_TINT=Color(.444,.227,.039) # the old body colour (average of the donor texture), used flat when RUST_PALETTE is true
# Mike 12-31: "It should be golden brown, and rust colored", then "a bit darker, he is a shadow beast after all".
# His own skin keeps its detail and is recoloured in two tones.
const GOLDEN_RUST=true # false: his own grey skin
const GOLDEN_BROWN=Color("663522") # lit edges; never dyed with the sweater
const RUST=Color("251714") # shaded and dark parts
func setup(owner_view):
 view=owner_view
 setup_rig()
 setup_effects()

# The selection screen needs only the same animated rig and materials.
func setup_rig():
 var scene=load("res://assets/mephisto03/mephisto03.glb") as PackedScene
 assert(scene!=null,"Mephisto03 asset missing")
 donor_model=scene.instantiate();add_child(donor_model);donor_model.visible=false
 donor_skeleton=donor_model.find_children("*","Skeleton3D",true,false)[0]
 player=donor_model.find_children("*","AnimationPlayer",true,false)[0]
 model=preload("res://assets/shadow_beast_rev003/shadow_beast_rev003.glb").instantiate();add_child(model) # rev002 is still in assets/ for rollback
 skeleton=model.find_children("*","Skeleton3D",true,false)[0]
 adapter.setup(donor_skeleton,skeleton);model.position=adapter.offset
 for key in ["Idle","Grasp","Swipe"]:
  for name in player.get_animation_list():
   if str(name)==key or str(name).ends_with("/"+key):clips[key]=name
  assert(clips.has(key),"Missing Mephisto03 clip "+key)
 for mesh in model.find_children("*","MeshInstance3D",true,false):
  for i in mesh.mesh.get_surface_count():
   var source=donor_model.find_children("*","MeshInstance3D",true,false)[0].get_active_material(0)
   var mat=ShaderMaterial.new();mat.shader=preload("res://scripts/mephisto_proud_body.gdshader")
   if source is StandardMaterial3D:
    mat.set_shader_parameter("albedo_tex",source.albedo_texture);mat.set_shader_parameter("tint",source.albedo_color)
   var own=mesh.mesh.surface_get_material(i)
   if own is BaseMaterial3D and own.albedo_texture: # rev003 carries his own skin, glowing eyes and normal map
    if not RUST_PALETTE:mat.set_shader_parameter("albedo_tex",own.albedo_texture);mat.set_shader_parameter("tint",OWN_TINT);mat.set_shader_parameter("backhand_core",.02);mat.set_shader_parameter("backhand_rim",4.5) # grey skin: glow on the edges only, a flood turns him flat brown
    if not RUST_PALETTE and GOLDEN_RUST:
     mat.set_shader_parameter("grade_dark",RUST);mat.set_shader_parameter("grade_light",GOLDEN_BROWN);mat.set_shader_parameter("grade_amount",1.0)
     mat.set_shader_parameter("backhand_core",.06);mat.set_shader_parameter("backhand_rim",3.0) # a little more flood than on grey; more turns him flat orange
    else:mat.set_shader_parameter("albedo_tex",null);mat.set_shader_parameter("tint",RUST_TINT) # the donor texture does not fit his UVs (blotches), so flat rust
    mat.set_shader_parameter("eye_tex",own.emission_texture);mat.set_shader_parameter("eye_glow",1.0)
    mat.set_shader_parameter("normal_tex",own.normal_texture);mat.set_shader_parameter("normal_depth",1.0 if own.normal_texture else 0.0)

   mat.set_shader_parameter("fade_bottom",.64);mat.set_shader_parameter("fade_top",1.06)
   mesh.set_surface_override_material(i,mat)
   body_materials.append(mat)

func setup_effects():
 for i in 32:
  var card=MeshInstance3D.new();card.name="Mist"+str(i);card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var quad=QuadMesh.new();quad.size=Vector2(1.05,.82);card.mesh=quad
  var mat=ShaderMaterial.new();mat.shader=preload("res://scripts/mephisto03_mist.gdshader");card.material_override=mat
  add_child(card);mist.append(card)
 lore=preload("res://scripts/mephisto_lore_shadow.gd").new();lore.name="LoreShadow";add_child(lore);lore.setup(self)
 curl(0.0)
 sync_pose()
func attack_duration()->float:
 return player.get_animation(clips.Swipe).length
func sample(clip:String,time:float):
 adapter.elbow_weight_left=1.0
 adapter.elbow_weight_right=1.0
 if clip=="Swipe":
  adapter.elbow_weight_right=clampf(1.0-smoothstep(.02,.20,time)+smoothstep(.67,.96,time),0,1)
 player.play(clips[clip],0);player.seek(clampf(time,0,player.get_animation(clips[clip]).length),true);player.pause()
 donor_skeleton.force_update_all_bone_transforms();adapter.apply()
 skeleton.force_update_all_bone_transforms()
func sync_pose():
 if not view:return
 skeleton.clear_bones_global_pose_override()
 var actor=view.actor();var moves=actor.mephisto_moves
 var cue:=0.0
 if moves and moves.move=="Guardian's Backhand":
  var tick:float=moves.elapsed*60
  cue=smoothstep(1,5,tick)*(1-smoothstep(21,28,tick))
 cue=maxf(cue,view.taunt_loom*.8)
 if cue!=backhand_light:
  backhand_light=cue
  for mat in body_materials:mat.set_shader_parameter("backhand_light",cue)
 if moves and moves.move=="DuskCutter" and moves.playable and moves.playable.four:
  moves.playable.four.present_guardian(moves.elapsed);return
 var direction=actor.facing

 basis=Basis(Vector3.UP,PI/2)*Basis.from_scale(Vector3(BODY_SCALE,BODY_SCALE,BODY_SCALE*direction))
 var advance=0.0
 var grasping=moves!=null and moves.move=="DreamGrasp"
 if moves and moves.move=="CompanionPalm":
  advance=smoothstep(.12,.333,moves.elapsed)*(1.0-smoothstep(.583,.9,moves.elapsed))
 elif grasping:advance=moves.grasp().advance(moves.elapsed)

 position=Vector3(direction*lerpf(-.30,.12+(moves.grasp().lunge if grasping else 0.0),advance),.72,lerpf(-.80,-.27,advance))


 position.x-=direction*view.girl_ground.z

 if lore and grasping:lore.posture()
 if moves and moves.move=="CompanionPalm":sample("Swipe",moves.elapsed)
 elif grasping:
  sample("Swipe",moves.grasp().swipe_time(moves.elapsed));curl(moves.grasp().finger_close(moves.elapsed))
  var g=moves.grasp()
  if g.caught():hoist(g.held_arm_angle(self,moves.elapsed))
  else:g.apply_reach_aim(self,moves.elapsed)
 else:sample("Idle",fmod(clock,player.get_animation(clips.Idle).length))

 var girl_axis=view.to_local(view.shadow_anchor("Hips")).x
 var demon_axis=view.to_local(point("Chest")).x
 position.x+=(girl_axis-demon_axis)*(1.0-advance)
 if lore:lore.posture()

 preload("res://scripts/mephisto_guardian_clearance.gd").apply(self,moves)
 if not has_meta("review_disable_shared_lean"):
  preload("res://scripts/mephisto_shared_lean.gd").apply(self,moves)



 var separation=1.0
 if moves and moves.move=="DreamPalm" and moves.playable:

  var end:float=moves.playable.DATA.DreamPalm.end
  separation=1.0-smoothstep(0.0,.12,moves.elapsed)*(1.0-smoothstep(end-.12,end,moves.elapsed))
 elif moves and not moves.move.is_empty() and not moves.move in ["MoonArc","LowGleam"]:
  separation=1.0-smoothstep(0.0,.12,moves.elapsed)
 if moves and moves.Night.DATA.has(moves.move):
  separation=1.0
  global_position.z-=.80
  moves.night.guardian(self,moves)
 else:
  global_position.z-=.80*separation
  if moves and moves.move.is_empty() and actor.is_grounded() and view.current_clip in ["Idle","Girl2/Idle"]:
   moves.night.watch(self)
 if view.taunt_loom>0:
  scale*=1.0+.22*view.taunt_loom
  position+=Vector3(direction*.12,.22,0)*view.taunt_loom
 visible=actor.stocks>0
func _process(delta):
 if not view:return
 var actor=view.actor()
 if actor.freeze_remaining<=0 and actor.counter_hitstop<=0:
  clock+=delta
 sync_pose()

 var shown=is_visible_in_tree() and model.is_visible_in_tree() and actor.stocks>0
 var anchor=global_position
 anchor.y=actor.global_position.y+.34
 if not shown or (not mist_history.is_empty() and mist_history[0].distance_to(anchor)>1.5):mist_history.clear()
 if shown and actor.freeze_remaining<=0:
  mist_history.push_front(anchor)
  if mist_history.size()>48:mist_history.pop_back()
 for i in mist.size():
  var card=mist[i];card.visible=shown
  if not shown:continue
  var phase=clock*.85+float(i)*2.399
  var u=fposmod(clock*.38+float(i)/20.0,1.0)
  var source=anchor
  if i>=20 and not mist_history.is_empty():source=mist_history[mini((i-20)*4,mist_history.size()-1)]
  card.global_position=source+Vector3(sin(phase)*(.20+u*.23),u*.62,cos(phase)*.18-.12)
  card.material_override.set_shader_parameter("phase",phase)
  card.material_override.set_shader_parameter("mist_color",Color(.26,.115,.055,.58*sin(u*PI)))


var finger_open={}
var finger_closed={}
const CURL_BONES=["Index.01.R","Index.02.R","Middle.01.R","Middle.02.R","Ring.01.R","Ring.02.R","Pinky.01.R","Pinky.02.R","Thumb.01.R","Thumb.02.R"]
func curl(weight:float):
 adapter.curl(weight)
var hoist_sign=0.0




func solve_hoist_angle(target_y:float,lo:float,hi:float)->float:
 var shoulder=point("UpperArm.R")
 var p=point("Hand.R").lerp(point("Middle.01.R"),.65)
 var v=p-shoulder
 var length=Vector2(v.x,v.y).length()
 if length<.05:return 0.0
 var phi=atan2(v.y,v.x*view.actor().facing)
 return clampf(asin(clampf((target_y-shoulder.y)/length,-.95,.95))-phi,lo,hi)
func hoist(angle:float):
 if absf(angle)<.0005:return
 var i=skeleton.find_bone(adapter.bone_name("UpperArm.R"))
 var B=skeleton.global_transform.basis
 var gp=skeleton.get_bone_global_pose(i)
 if hoist_sign==0.0:
  var before=point("Hand.R").y
  skeleton.set_bone_global_pose(i,Transform3D(B.inverse()*Basis(Vector3(0,0,1),.2)*B*gp.basis,gp.origin))
  skeleton.force_update_all_bone_transforms()
  var up=point("Hand.R").y>before
  skeleton.set_bone_global_pose(i,gp);skeleton.force_update_all_bone_transforms()
  hoist_sign=1.0 if up else -1.0

  set_meta("hoist_facing",view.actor().facing)
 elif get_meta("hoist_facing",0.0)!=view.actor().facing:
  hoist_sign=0.0;hoist(angle);return
 skeleton.set_bone_global_pose(i,Transform3D(B.inverse()*Basis(Vector3(0,0,1),angle*hoist_sign)*B*gp.basis,gp.origin))
 skeleton.force_update_all_bone_transforms()
func point(bone:String)->Vector3:
 var index=skeleton.find_bone(adapter.bone_name(bone))
 assert(index>=0,"Unknown native Mephisto03 bone "+bone)
 skeleton.force_update_all_bone_transforms()
 return skeleton.global_transform*skeleton.get_bone_global_pose(index).origin
func tick_contact(moves,previous:float,time:float):

 var first=1.0/3.0;var last=14.0/24.0
 if time<first or previous>last:return
 var start=maxf(previous,first);var end=minf(time,last)
 var count=maxi(1,int(ceil((end-start)*120.0)))
 for step in range(count+1):
  sample("Swipe",lerpf(start,end,float(step)/count))
  var wrist=point("Hand.R")
  for digit in ["Index.01.R","Middle.01.R","Ring.01.R","Pinky.01.R"]:
   var knuckle=point(digit)
   for part in 3:moves.query_hand(wrist.lerp(knuckle,float(part)/2.0),.09,8.0,Vector3(moves.facing,.25,0),3.6,true)
 sample("Swipe",time)