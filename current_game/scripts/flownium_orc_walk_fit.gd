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
var force_blend:=0.0
var speed:=0.0 # ground speed and frame time, set by flownium_look.gd before apply()
var step:=0.0
var gait:Dictionary={}
var gait_rows:={}
var gait_bones:Array=[]
var gait_time:=0.0
var gait_clip:=''
func load_gait(sk:Skeleton3D):
 if not gait.is_empty():return
 gait=JSON.parse_string(FileAccess.get_file_as_string('res://assets/flownium/walk_run.json'))
 for name in gait.bones:gait_bones.append(sk.find_bone(name))
 for key in gait.clips:
  var rows:Array=[]
  for row in gait.clips[key].samples:
   var poses:Array=[]
   for p in row:poses.append(Transform3D(Basis(Quaternion(p[3],p[4],p[5],p[6])),Vector3(p[0],p[1],p[2])))
   rows.append(poses)
  gait_rows[key]=rows
var force:=false # set by flownium_look.gd: moving on the ground while the shared skeleton is still in its landing
func clip_of(visual)->String:
 return 'OrcWalk' if force else visual.current_clip
func prepare(sk:Skeleton3D,visual):
 var mode:String=clip_of(visual) if clip_of(visual) in ['Idle','OrcWalk'] else ''
 if mode!=previous_mode:
  blend_from.clear()
  if mode!='' and (previous_mode!='' or force):
   for i in sk.get_bone_count():blend_from.append(sk.get_bone_pose(i))
  previous_mode=mode
func apply(sk:Skeleton3D,visual):
 if enabled and clip_of(visual)=='OrcWalk':
  # Mike 12-19: "Lets go with Doge walk and Witcheer run for now." Same rule as Doge: run above 4.0, walk below;
  # the clip plays at ground speed / 7.5 (run) or / 2.5 (walk), kept between 0.55x and 1.6x.
  # The Orc walk above (advanced by distance, 15x too fast at his 7.5 speed) is no longer drawn.
  load_gait(sk)
  var clip:String='run' if speed>4.0 else 'walk'
  var length:float=gait.clips[clip].length
  if clip!=gait_clip:
   if gait_clip!='':gait_time=gait_time/float(gait.clips[gait_clip].length)*length
   gait_clip=clip
  gait_time=fposmod(gait_time+step*clampf(speed/(7.5 if clip=='run' else 2.5),.55,1.6),length)
  var rows:Array=gait_rows[clip]
  var t:float=gait_time/length*(rows.size()-1)
  var lo:int=int(t);var hi:int=mini(lo+1,rows.size()-1)
  for j in gait_bones.size():sk.set_bone_pose(gait_bones[j],rows[lo][j].interpolate_with(rows[hi][j],t-lo))
 elif clip_of(visual)!='OrcWalk':
  gait_time=0.0;gait_clip=''
 var duration:float=.18 if clip_of(visual)=='OrcWalk' else .28
 force_blend=force_blend+step if force else 0.0
 if force and force_blend>=duration:blend_from.clear() # done; the later switch to the real walk state must not blend again
 var blend_time:float=force_blend if force else visual.blend_time
 if clip_of(visual) in ['Idle','OrcWalk'] and blend_time<duration and not blend_from.is_empty():
  var u:float=clampf(blend_time/duration,0,1)
  var weight:float=u*u*u*(u*(u*6.-15.)+10.)
  for i in sk.get_bone_count():sk.set_bone_pose(i,blend_from[i].interpolate_with(sk.get_bone_pose(i),weight))
 sk.force_update_all_bone_transforms()