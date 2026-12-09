extends Node



var target
var visual:Node3D
var skeleton:Skeleton3D
var start:Transform3D
var destination:Transform3D
var source_poses:Array=[]
var elapsed:=0.0
var root_start:=Vector3.ZERO
var stock_start:int
const DURATION:=.18
var source_sk_world:Transform3D
var source_root:Vector3
func bind(victim,node:Node3D,sk:Skeleton3D,from:Transform3D,to:Transform3D,poses:Array,sk_world:Transform3D,body_root:Vector3):
 source_sk_world=sk_world;source_root=body_root
 target=victim;visual=node;skeleton=sk;start=from;destination=to;source_poses=poses
 root_start=target.global_position;stock_start=target.stocks;process_priority=200
func _process(delta:float):
 if not is_instance_valid(target) or not is_instance_valid(visual) or not is_instance_valid(skeleton):queue_free();return
 if is_instance_valid(target.caught_by):queue_free();return
 if not target.controls_enabled or target.stocks!=stock_start or target.global_position.distance_to(root_start)>2.5:
  visual.transform=destination;queue_free();return
 elapsed+=delta
 var weight:float=smoothstep(0,DURATION,elapsed)
 visual.transform=start.interpolate_with(destination,weight)
 var moved_source:Transform3D=source_sk_world;moved_source.origin+=target.global_position-source_root
 var from_space:Transform3D=skeleton.global_transform.affine_inverse()*moved_source


 skeleton.clear_bones_global_pose_override()
 for b in skeleton.get_bone_count():
  var native:Transform3D=skeleton.get_bone_pose(b)
  var source:Transform3D=source_poses[b]
  if skeleton.get_bone_parent(b)<0:source=from_space*source
  skeleton.set_bone_pose(b,source.interpolate_with(native,weight))
 skeleton.force_update_all_bone_transforms()
 if elapsed>=DURATION:visual.transform=destination;queue_free()
