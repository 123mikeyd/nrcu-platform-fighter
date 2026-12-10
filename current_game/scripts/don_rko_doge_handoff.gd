extends "res://scripts/don_rko_accepted_receiver.gd"

const DURATION:=.18
var clock:=0.0
func point(image:Image,id:int,frame:int)->Vector3:
 var c:Color=image.get_pixel(id%2048,frame*8+id/2048);return Vector3(c.r,c.g,c.b)
func _ready():pass
func bind(target,source):
 name="DogeRKOVisualHandoff";native_target=target;process_priority=200
 mesh=source.mesh;material_override=source.material_override.duplicate()
 frames_count=source.frames_count;times=source.times;roots=source.roots
 global_transform=source.global_transform

 var poses_image:Image=source.material_override.get_shader_parameter("poses").get_image()
 var normal_image:Image=source.material_override.get_shader_parameter("normals").get_image()
 var sample:float=source.material_override.get_shader_parameter("sample_frame")
 var i:int=int(sample);var j:int=mini(i+1,frames_count-1)
 var old_weight=source.material_override.get_shader_parameter("recovery_weight")
 var weight:float=0.0 if old_weight==null else float(old_weight)
 var recovery_image:Image;var recovery_normal:Image;var offset:=Vector3.ZERO
 if weight>0:
  recovery_image=source.material_override.get_shader_parameter("recovery").get_image()
  recovery_normal=source.material_override.get_shader_parameter("recovery_normals").get_image()
  offset=source.material_override.get_shader_parameter("recovery_offset")
 var bytes:=PackedByteArray();bytes.resize(16384*12);var normals:=bytes.duplicate()
 for id in 16384:
  var p:Vector3=point(poses_image,id,i).lerp(point(poses_image,id,j),sample-i)
  var n:Vector3=point(normal_image,id,i).lerp(point(normal_image,id,j),sample-i)
  if weight>0:p=p.lerp(point(recovery_image,id,0)+offset,weight);n=n.lerp(point(recovery_normal,id,0),weight)
  n=n.normalized()
  for axis in 3:bytes.encode_float(id*12+axis*4,p[axis]);normals.encode_float(id*12+axis*4,n[axis])
 frames_count=1
 material_override.set_shader_parameter("poses",ImageTexture.create_from_image(Image.create_from_data(2048,8,false,Image.FORMAT_RGBF,bytes)))
 material_override.set_shader_parameter("normals",ImageTexture.create_from_image(Image.create_from_data(2048,8,false,Image.FORMAT_RGBF,normals)))
 material_override.set_shader_parameter("sample_frame",0.0);material_override.set_shader_parameter("count",1)
 material_override.set_shader_parameter("recovery_weight",0.0)
 material_override.set_shader_parameter("recovery_offset",Vector3.ZERO)
 native_target._visual_root.hide()
func _process(delta:float):
 if not is_instance_valid(native_target):queue_free();return
 clock+=delta
 if clock>=DURATION or native_target.stocks<=0 or not native_target.controls_enabled or is_instance_valid(native_target.caught_by):
  native_target._visual_root.show();queue_free();return

 prepare_recovery()
 material_override.set_shader_parameter("recovery_weight",smoothstep(0,DURATION,clock))
 material_override.set_shader_parameter("recovery_offset",Vector3.ZERO)
 native_target._visual_root.hide()
func restore():pass
func _exit_tree():
 if is_instance_valid(native_target) and is_instance_valid(native_target._visual_root):native_target._visual_root.show()
