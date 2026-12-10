extends RefCounted

const CLIP=preload("res://assets/mephisto_girl2/axe_approved.res")


const FIRST_TICK=83
const ACTIVE_TICKS=2
const RADIUS=.06
const LEG=preload("res://scripts/mephisto_striking_leg.gd")
var _basics:WeakRef
var basics:
 set(value):_basics=weakref(value)
 get:return _basics.get_ref() if _basics else null
var tick_index=0
var active_tick_count=0
var active_tick_log=[]
var ribbon:MeshInstance3D
var arc_points:Array[Vector3]=[]
var binding=[]
var previous_world_foot=[]
var previous_leg=[]
var balance
func view():return basics.view()
func begin():
 var entry=view().locomotion_snapshot()
 previous_leg.clear()
 tick_index=0;active_tick_count=0;active_tick_log.clear();arc_points.clear();binding.clear();previous_world_foot.clear()
 for name in CLIP.get_meta("names"):binding.append(view().native_skeleton.find_bone(name))
 balance=preload("res://scripts/mephisto_phrase_balance.gd").new()
 balance.begin(view(),"axe",entry,CLIP.get_meta("names"),{"chamber":source_poses(.95),"landing":source_poses(1.8),"recover":source_poses(1.85)})
 ribbon=MeshInstance3D.new();ribbon.name="AxeFootArc";ribbon.mesh=ImmediateMesh.new()
 var mat=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.albedo_color=Color(.78,.65,1,.8);mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 ribbon.material_override=mat;basics.moves.actor.get_parent().add_child(ribbon)
func source_poses(t:float)->Array:
 var data=CLIP.get_meta("globals");var sample=clampf(t*120,0,data.size()-1)
 var lo=int(sample);var hi=mini(lo+1,data.size()-1);var u=sample-lo;var result=[]
 for i in binding.size():
  var a:Transform3D=data[lo][i];var b:Transform3D=data[hi][i]
  result.append(Transform3D(Basis(a.basis.x.lerp(b.basis.x,u),a.basis.y.lerp(b.basis.y,u),a.basis.z.lerp(b.basis.z,u)),a.origin.lerp(b.origin,u)))
 return result
func present(t:float):
 var v=view();var f=basics.moves.facing
 v.native_skeleton.clear_bones_global_pose_override();v.locomotion_state=""
 v.pose_frame(704,f);v.show_native_girl(f);v.native_player.pause()
 var data=CLIP.get_meta("globals");var sample=clampf(t*120,0,data.size()-1)
 var lo=int(floor(sample));var hi=mini(lo+1,data.size()-1);var u=sample-lo
 for i in binding.size():
  var a:Transform3D=data[lo][i];var b:Transform3D=data[hi][i]

  var pose=Transform3D(Basis(a.basis.x.lerp(b.basis.x,u),a.basis.y.lerp(b.basis.y,u),a.basis.z.lerp(b.basis.z,u)),a.origin.lerp(b.origin,u))
  v.native_skeleton.set_bone_global_pose_override(binding[i],pose,1,true)
 v.native_skeleton.force_update_all_bone_transforms()
 if balance:balance.apply(v,t)
 v.current_clip="ApprovedAxeKick";v.source_frame=1+t*30
 if v.companion:v.companion.sync_pose()
 if is_instance_valid(ribbon):ribbon.visible=not arc_points.is_empty() and t<1.34+10.0/60
func foot()->Array:
 return [view().girl_point("LeftFoot"),view().girl_point("LeftToeBase")]
func tick(previous:float,t:float):
 tick_index+=1
 if tick_index<FIRST_TICK or tick_index>=FIRST_TICK+ACTIVE_TICKS:
  previous_world_foot=foot();previous_leg=LEG.segments(view(),"L");return
 active_tick_count+=1;active_tick_log.append({"tick":tick_index,"from":previous,"to":t})
 var steps=maxi(1,int(ceil((t-previous)*120)))
 present(previous)

 var old=previous_leg if not previous_leg.is_empty() else LEG.segments(view(),"L")
 for i in range(1,steps+1):
  present(lerpf(previous,t,float(i)/steps));var now=LEG.segments(view(),"L")
  for segment in LEG.sweep(old,now):query(segment.a,segment.b,segment.radius,segment.part)
  var shoe=foot();arc_points.append(shoe[0].lerp(shoe[1],.65));old=now
 previous_leg=old;previous_world_foot=foot()
 draw_arc();present(t)
func query(a:Vector3,b:Vector3,radius:float=RADIUS,part:String="foot"):
 var m=basics.moves
 preload("res://scripts/ssb_clank.gd").strike(m.actor,"axe:"+str(m.serial),a,b,radius,8.0)
 for target in m.get_tree().get_nodes_in_group("fighters"):
  if target in m.targets or not m.actor.can_hit(target):continue
  for shape in target.get_hurtbox_shapes():
   if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D:continue
   var xf:Transform3D=shape.global_transform
   var half=maxf(0,shape.shape.height*.5-shape.shape.radius)
   var r=shape.shape.radius*maxf(xf.basis.x.length(),xf.basis.z.length())
   var pair=Geometry3D.get_closest_points_between_segments(a,b,xf*Vector3(0,-half,0),xf*Vector3(0,half,0))
   if pair[0].distance_to(pair[1])>radius+r:continue
   m.targets.append(target)
   m.contacts.append({"move":"MoonArc","tick":tick_index,"elapsed":m.elapsed,"point":str(pair[0]),"target":target.character_id,"region":str(shape.name),"damage":8.0,"radius":radius,"striking_part":part,"striking_side":"L","distance":pair[0].distance_to(pair[1]),"receiver_radius":r})
   preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target,8.0,Vector3(m.facing*.22,1,0),3.4,shape,pair[1],pair[0],m.actor)
   break
func draw_arc():
 if not is_instance_valid(ribbon):return
 var mesh:ImmediateMesh=ribbon.mesh;mesh.clear_surfaces()
 if arc_points.size()<2:return
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
 for p in arc_points:
  mesh.surface_add_vertex(p+Vector3.UP*.018)
  mesh.surface_add_vertex(p-Vector3.UP*.018)
 mesh.surface_end()
func cancel():
 previous_leg.clear()
 if is_instance_valid(ribbon):ribbon.queue_free()
 ribbon=null;arc_points.clear();previous_world_foot.clear()
