extends "res://scripts/crouch_pose.gd"

const CLIP=preload("res://assets/mephisto_four/proud.res")
var binding=[]
func _ready():
 actor=get_parent();view=actor._visual_root.get_node("MephistoVisual");skeleton=view.native_skeleton;duration=.18
 for n in CLIP.get_meta("names")[0]:binding.append(skeleton.find_bone(n))
func allowed()->bool:
 return super.allowed() and (not actor.mephisto_moves or actor.mephisto_moves.move.is_empty())
func skin(w:float):
 if not view or not view.companion:return
 for mat in view.companion.lore.skin_materials:
  mat.set_shader_parameter("proud_amount",w);mat.set_shader_parameter("proud_floor",actor.global_position.y)
func cancel():
 skin(0)
 if phase=="idle":return
 skeleton.clear_bones_global_pose_override();phase="idle";amount=0;hold_time=0;view.current_clip=""
 view.companion.sync_pose()
func present(delta:float,interrupted:bool)->bool:
 if interrupted or not allowed():cancel();return false
 var input=actor._read_raw_controls(0)
 if input.left or input.right or input.up or input.jump or input.attack or input.special or absf(actor.velocity.x)>.2:cancel();return false
 if phase=="idle" and not input.down:return false
 var old=amount;amount=move_toward(amount,1.0 if input.down else 0.0,maxf(delta,0)/duration)
 if amount<=0:cancel();return false
 phase="hold" if amount>=1 else ("enter" if amount>=old else "exit")
 actor._visual_root.scale=Vector3.ONE;actor._visual_root.rotation=Vector3.ZERO
 view.sync_pose(true,Vector3.ZERO,false,false,false,actor.facing);view.native_player.pause();view.locomotion_state=""
 skeleton.clear_bones_global_pose_override()
 var data=CLIP.get_meta("rigs")[0];var sample=amount*(data.size()-1);var lo=int(sample);var hi=mini(lo+1,data.size()-1);var u=sample-lo
 for i in binding.size():
  var a:Transform3D=data[lo][i];var b:Transform3D=data[hi][i]
  var pose=Transform3D(Basis(a.basis.x.lerp(b.basis.x,u),a.basis.y.lerp(b.basis.y,u),a.basis.z.lerp(b.basis.z,u)),a.origin.lerp(b.origin,u))
  skeleton.set_bone_global_pose_override(binding[i],pose,1,true)
 skeleton.force_update_all_bone_transforms();view.current_clip="ProudDown/v002";skin(smoothstep(0,1,amount));sync_receivers();return true
