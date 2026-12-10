extends Node


var actor
var view
var elapsed:=0.0
var pose:ImageTexture
var normals:ImageTexture
const DURATION:=.18
func bind(victim,receiver):
 actor=victim;view=actor._visual_root.get_node("DonPiedroVisual");process_priority=200
 var p:=PackedByteArray();p.resize(8192*12);var n:=p.duplicate()
 var image:Image=receiver.material_override.get_shader_parameter("normals").get_meta("web_source_image")
 var sample:float=receiver.index_at(receiver.source_time);var a:int=int(sample);var b:int=mini(a+1,receiver.data.times.size()-1)
 for id in 7770:
  var point:Vector3=view.to_local(receiver.world_vertex(id))
  var x:Color=image.get_pixel(id%2048,a*4+id/2048);var y:Color=image.get_pixel(id%2048,b*4+id/2048)
  var normal:Vector3=(view.global_basis.inverse()*receiver.global_basis*Vector3(x.r,x.g,x.b).lerp(Vector3(y.r,y.g,y.b),sample-a)).normalized()
  for axis in 3:p.encode_float(id*12+axis*4,point[axis]);n.encode_float(id*12+axis*4,normal[axis])
 pose=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,4,false,Image.FORMAT_RGBF,p));normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,4,false,Image.FORMAT_RGBF,n));apply()
func apply():
 view.material.set_shader_parameter("return_positions",pose);view.material.set_shader_parameter("return_normals",normals)
 view.material.set_shader_parameter("return_last",0);view.material.set_shader_parameter("return_frame",0.0);view.material.set_shader_parameter("rko_return_yaw",0.0)
 view.material.set_shader_parameter("return_weight",1.0-smoothstep(0,DURATION,elapsed))
func _process(delta):
 if not is_instance_valid(actor) or not is_instance_valid(view):queue_free();return
 if actor.stocks<=0 or not actor.controls_enabled or is_instance_valid(actor.caught_by) or actor.don_selected_kit.active:
  view.material.set_shader_parameter("return_weight",0.0);queue_free();return
 elapsed+=delta
 apply()
 if elapsed>=DURATION:view.material.set_shader_parameter("return_weight",0.0);queue_free()
