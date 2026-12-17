extends RefCounted
var samples:Array=[]
var indices:Array=[]
var enabled:=true
var previous_mode:=""
var blend_from:Array=[]
func setup(sk:Skeleton3D):
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string('res://assets/flownium/orc_walk_fitted.json'))
 for name in d.bones:indices.append(sk.find_bone(name))
 for row in d.samples:
  var poses:Array=[]
  for p in row:poses.append(Transform3D(Basis(Quaternion(p[3],p[4],p[5],p[6])).scaled(Vector3(p[7],p[8],p[9])),Vector3(p[0],p[1],p[2])))
  samples.append(poses)
func prepare(sk:Skeleton3D,visual):
 var mode:String=visual.current_clip if visual.current_clip in ['Idle','OrcWalk'] else ''
 if mode!=previous_mode:
  blend_from.clear()
  if mode!='' and previous_mode!='':
   for i in sk.get_bone_count():blend_from.append(sk.get_bone_pose(i))
  previous_mode=mode
func apply(sk:Skeleton3D,visual):
 if enabled and visual.current_clip=='OrcWalk':
  var t:float=clampf(visual.gait_phase*120,0,660)
  var lo:int=int(t);var hi:int=mini(lo+1,660)
  for j in indices.size():sk.set_bone_pose(indices[j],samples[lo][j].interpolate_with(samples[hi][j],t-lo))
 var duration:float=.18 if visual.current_clip=='OrcWalk' else .28
 if visual.current_clip in ['Idle','OrcWalk'] and visual.blend_time<duration and not blend_from.is_empty():
  var u:float=clampf(visual.blend_time/duration,0,1)
  var weight:float=u*u*u*(u*(u*6.-15.)+10.)
  for i in sk.get_bone_count():sk.set_bone_pose(i,blend_from[i].interpolate_with(sk.get_bone_pose(i),weight))
 sk.force_update_all_bone_transforms()