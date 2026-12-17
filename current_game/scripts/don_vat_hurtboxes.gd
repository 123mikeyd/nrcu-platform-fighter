extends Node3D
class PreparedLayer:
 extends RefCounted
 var points_a:PackedVector3Array
 var points_b:PackedVector3Array
 var fraction:float
 var weight:float
 var return_yaw:float
 var c0:float
 var s0:float
 var c1:float
 var s1:float


var actor
var view
var body:StaticBody3D
var shapes:Array[CollisionShape3D]=[]
var regions:Array=[]
var debug_visible:=false
var buffers:Dictionary={}
var signature:Array=[]
var layers:Array=[]
var samples:Dictionary={}
var sync_count:=0
var sync_usec:=0
func _ready():
 actor=get_parent();view=actor._visual_root.get_node("DonPiedroVisual")
 process_priority=5000
 regions=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/don_vat_hurtbox_fit.json")).regions
 body=StaticBody3D.new();body.name="DamageOnlyBody";body.collision_layer=4;body.collision_mask=0;body.set_meta("hurtbox_actor",actor);add_child(body)
 for r in regions:
  var s:=CollisionShape3D.new();s.name=r.name;s.shape=CapsuleShape3D.new();body.add_child(s);shapes.append(s)
 sync()
func scalar(name:String,default:float=0)->float:
 var v=view.material.get_shader_parameter(name)
 return default if v==null else float(v)
func buffer(tex:Texture2D)->PackedByteArray:
 var id:int=tex.get_instance_id()
 if not buffers.has(id):
  # WebGL readback can clamp float positions; sample the atlas source instead.
  var image:Image=tex.get_meta("web_source_image") if OS.has_feature("web") and tex.has_meta("web_source_image") else tex.get_image()
  buffers[id]=image.get_data()
 return buffers[id]
func point_at(bytes:PackedByteArray,id:int,f:float,last:int)->Vector3:
 f=clampf(f,0,last);var lo:int=int(f);var hi:int=mini(lo+1,last)
 var a:int=(lo*8192+id)*12;var b:int=(hi*8192+id)*12
 return Vector3(bytes.decode_float(a),bytes.decode_float(a+4),bytes.decode_float(a+8)).lerp(Vector3(bytes.decode_float(b),bytes.decode_float(b+4),bytes.decode_float(b+8)),f-lo)


func point_frame(f:float,last:int)->Array:
 f=clampf(f,0,last);var lo:int=int(f);var hi:int=mini(lo+1,last)
 return [lo*8192*12,hi*8192*12,f-lo]
func shader_frame(f:float,last:int)->Array:
 var lo:int=int(floor(f));var hi:int=mini(lo+1,last)
 return [lo*8192*12,hi*8192*12,f-floor(f)]
func sample_prepared(bytes:PackedByteArray,id:int,frame:Array)->Vector3:
 var a:int=frame[0]+id*12;var b:int=frame[1]+id*12
 return Vector3(bytes.decode_float(a),bytes.decode_float(a+4),bytes.decode_float(a+8)).lerp(Vector3(bytes.decode_float(b),bytes.decode_float(b+4),bytes.decode_float(b+8)),frame[2])
func yaw_prepared(point:Vector3,c:float,s:float)->Vector3:
 return Vector3(c*point.x+s*point.z,point.y,-s*point.x+c*point.z)
var prepared_a:Array=[]
var prepared_b:Array=[]
var prepared_ready:Array=[]
var prepared_entry_a:Array=[]
var prepared_entry_b:Array=[]
var base_pose_key:Array=[]
var base_pose_points:Dictionary={}
var entry_pose_key:Array=[]
var entry_pose_points:Dictionary={}

var entry_layers:Array=[]
var entry_weight:float
var return_yaw:float
var entry_a:float
var entry_b:float
var entry_fraction:float
var entry_ready:float
var fit_bytes:PackedByteArray
var fit_last:int
var fit_a:float
var fit_b:float
var fit_fraction:float
var fit_return:float
func add_layer(prefix:String,weight:float,target:Array,texture_prefix:String,last:int):
 if weight<=0:return
 var tex:Texture2D=view.material.get_shader_parameter(texture_prefix+"_positions")
 if tex:
  var frame:float=scalar(prefix+"_frame")
  var angle:float=return_yaw if prefix=="return" else (scalar("entry_rko_return_yaw") if prefix=="entry_return" else 0.0)
  var sample:Array=shader_frame(frame,last)
  var layer:=PreparedLayer.new()


  var bytes:PackedByteArray=buffer(tex)
  layer.points_a=bytes.slice(sample[0],sample[0]+8192*12).to_vector3_array()
  layer.points_b=bytes.slice(sample[1],sample[1]+8192*12).to_vector3_array()
  layer.fraction=sample[2]
  layer.weight=weight;layer.return_yaw=angle
  layer.c0=cos(-angle);layer.s0=sin(-angle);layer.c1=cos(angle*weight);layer.s1=sin(angle*weight)
  target.append(layer)
func shader_sample(bytes:PackedByteArray,id:int,f:float,last:int)->Vector3:

 var lo:int=int(floor(f));var hi:int=mini(lo+1,last)
 var a:int=(lo*8192+id)*12;var b:int=(hi*8192+id)*12
 return Vector3(bytes.decode_float(a),bytes.decode_float(a+4),bytes.decode_float(a+8)).lerp(Vector3(bytes.decode_float(b),bytes.decode_float(b+4),bytes.decode_float(b+8)),f-floor(f))
func yaw(point:Vector3,angle:float)->Vector3:
 return Vector3(cos(angle)*point.x+sin(angle)*point.z,point.y,-sin(angle)*point.x+cos(angle)*point.z)
func blend_layers(point:Vector3,stack:Array,id:int)->Vector3:
 for layer:PreparedLayer in stack:
  var endpoint:Vector3=layer.points_a[id].lerp(layer.points_b[id],layer.fraction)

  if layer.return_yaw==0.0:point=point.lerp(endpoint,layer.weight)
  else:point=yaw_prepared(point.lerp(yaw_prepared(endpoint,layer.c0,layer.s0),layer.weight),layer.c1,layer.s1)
 return point
func receiving_vat():
 if is_instance_valid(actor.caught_by):
  var r=actor.caught_by.get("receiver")
  if is_instance_valid(r) and r.get("native_vat")==true and r.get("sampling_ready")==true:return r
 return null
func vertex(id:int)->Vector3:
 var receiving=receiving_vat()
 if receiving:return receiving.world_vertex(id)


 if not base_pose_points.has(id):
  base_pose_points[id]=sample_prepared(fit_bytes,id,prepared_a).lerp(sample_prepared(fit_bytes,id,prepared_b),fit_fraction).lerp(sample_prepared(fit_bytes,id,prepared_ready),fit_return)
 var point:Vector3=base_pose_points[id]
 point=blend_layers(point,layers,id)
 if entry_weight>0:
  if not entry_pose_points.has(id):
   entry_pose_points[id]=sample_prepared(fit_bytes,id,prepared_entry_a).lerp(sample_prepared(fit_bytes,id,prepared_entry_b),entry_fraction).lerp(sample_prepared(fit_bytes,id,prepared_ready),entry_ready)
  var frozen:Vector3=entry_pose_points[id]
  point=point.lerp(blend_layers(frozen,entry_layers,id),entry_weight)
 point=blend_layers(point,tumble_layers,id)
 return view.to_global(point)
var tumble_layers:Array=[]
func fit_vertex(id:int)->Vector3:
 if not samples.has(id):samples[id]=vertex(id)
 return samples[id]
func centroid(ids:Array)->Vector3:
 var result:=Vector3.ZERO
 for id in ids:result+=fit_vertex(int(id))
 return result/maxi(1,ids.size())
func sync():
 if not is_instance_valid(view):return
 body.collision_layer=4 if actor.controls_enabled and actor.stocks>0 else 0
 var key:Array=[view.global_transform,view.material,view.material.shader]
 var receiving=receiving_vat()
 if receiving:key.append([receiving.get_instance_id(),receiving.source_time,receiving.global_transform,actor.global_position])
 for prefix in ["pose","warrior","fall","walk","jump","return","tumble"]:
  key.append(view.material.get_shader_parameter(prefix+"_positions"));key.append(scalar(prefix+"_frame"));key.append(scalar(prefix+"_weight"))
 for prop in ["frame_a","frame_b","fraction","return_to_ready","warrior_last","jump_last","return_last","rko_return_yaw","entry_rko_return_yaw","entry_weight","entry_frame_a","entry_frame_b","entry_fraction","entry_return_to_ready"]:key.append(scalar(prop))
 for prefix in ["warrior","fall","walk","jump","return","tumble"]:
  for prop in ["frame","weight","last"]:key.append(scalar("entry_"+prefix+"_"+prop))
  if prefix not in ["fall","walk"]:key.append(view.material.get_shader_parameter("entry_"+prefix+"_positions"))
 if key==signature:return
 signature=key
 var start:int=Time.get_ticks_usec()
 layers.clear();entry_layers.clear();tumble_layers.clear()
 return_yaw=scalar("rko_return_yaw")
 for prefix in ["warrior","fall","walk","jump","return"]:
  var last:int=128 if prefix=="fall" else (200 if prefix=="walk" else int(scalar(prefix+"_last")))
  add_layer(prefix,scalar(prefix+"_weight"),layers,prefix,last)
 entry_weight=scalar("entry_weight")
 entry_a=scalar("entry_frame_a");entry_b=scalar("entry_frame_b");entry_fraction=scalar("entry_fraction");entry_ready=scalar("entry_return_to_ready")
 if entry_weight>0:
  for prefix in ["warrior","fall","walk","jump","return","tumble"]:
   var frozen:String="entry_"+prefix
   add_layer(frozen,scalar(frozen+"_weight"),entry_layers,prefix if prefix in ["fall","walk"] else frozen,int(scalar(frozen+"_last")))
 add_layer("tumble",scalar("tumble_weight"),tumble_layers,"tumble",96)
 body.global_transform=Transform3D.IDENTITY
 samples.clear()
 var base:Texture2D=view.material.get_shader_parameter("pose_positions")
 fit_bytes=buffer(base);fit_last=base.get_height()/4-1
 fit_a=scalar("frame_a");fit_b=scalar("frame_b");fit_fraction=scalar("fraction");fit_return=scalar("return_to_ready")
 prepared_a=point_frame(fit_a,fit_last);prepared_b=point_frame(fit_b,fit_last);prepared_ready=point_frame(0,fit_last)
 var base_key:Array=[base,fit_last,fit_a,fit_b,fit_fraction,fit_return]
 if base_key!=base_pose_key:
  base_pose_key=base_key;base_pose_points.clear()
 if entry_weight>0:
  prepared_entry_a=point_frame(entry_a,fit_last);prepared_entry_b=point_frame(entry_b,fit_last)
  var entry_key:Array=[base,fit_last,entry_a,entry_b,entry_fraction,entry_ready]
  if entry_key!=entry_pose_key:
   entry_pose_key=entry_key;entry_pose_points.clear()
 for i in regions.size():
  var pts:PackedVector3Array=[];var center:=Vector3.ZERO
  for id in regions[i].ids:
   var point:Vector3=fit_vertex(int(id));pts.append(point);center+=point
  center/=pts.size()
  var axis:Vector3
  if regions[i].has("axis_a"):
   axis=(centroid(regions[i].axis_b)-centroid(regions[i].axis_a)).normalized()
  else:
   axis=(pts[0]-center).normalized()
   for iteration in 7:
    var next:=Vector3.ZERO
    for point in pts:
     var offset:Vector3=point-center;next+=offset*offset.dot(axis)
    if next.length_squared()>.0000000001:axis=next.normalized()
  if axis.length_squared()<.5:axis=Vector3.UP
  if regions[i].get("coverage_fit",false):

   var u:Vector3=axis.cross(Vector3.FORWARD).normalized()
   if u.length_squared()<.5:u=axis.cross(Vector3.RIGHT).normalized()
   var w:Vector3=axis.cross(u).normalized()
   for basis_axis in [axis,u,w]:
    var values:Array[float]=[]
    for point in pts:values.append(point.dot(basis_axis))
    values.sort()
    var midpoint:float=(values[int((values.size()-1)*.02)]+values[int((values.size()-1)*.98)])*.5
    center+=basis_axis*(midpoint-center.dot(basis_axis))
  var longitudinal:Array[float]=[];var radial:Array[float]=[]
  for point in pts:
   var offset:Vector3=point-center;var along:float=offset.dot(axis)
   longitudinal.append(along);radial.append((offset-axis*along).length())
  longitudinal.sort();radial.sort()
  var radius:float=maxf(float(regions[i].get("radius_min",.015)),minf(float(regions[i].radius_cap),radial[int((radial.size()-1)*float(regions[i].radial_quantile))]))
  var lo:float=longitudinal[int((longitudinal.size()-1)*.10)]
  var hi:float=longitudinal[int((longitudinal.size()-1)*.90)]

  var half:float=maxf(0,(hi-lo)*.5-radius)
  var mid:Vector3=center+axis*(hi+lo)*.5
  if regions[i].get("coverage_fit",false):
   lo=longitudinal[int((longitudinal.size()-1)*.02)]
   hi=longitudinal[int((longitudinal.size()-1)*.98)]
   var end_inset:float=.8 if regions[i].name=="Chest" else (.65 if regions[i].name=="Head" else .5)
   half=maxf(0,(hi-lo)*.5-radius*end_inset)
   mid=center+axis*(hi+lo)*.5
  elif regions[i].name=="Head":
   mid=center;half=minf(half,maxf(0,.42*.5-radius))
  shapes[i].shape.radius=radius;shapes[i].shape.height=half*2+radius*2
  shapes[i].global_transform=Transform3D(Basis(Quaternion(Vector3.UP,axis)),mid)
  shapes[i].force_update_transform()
 body.force_update_transform();sync_count+=1;sync_usec+=Time.get_ticks_usec()-start
func _process(_delta:float):sync()
