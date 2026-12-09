extends "res://scripts/don_playtest_corrections.gd"

const SUPERMAN_DURATION:=10.0/24.0
const SUPERMAN_START:=7.25/24.0
const SUPERMAN_END:=9.0/24.0
func clip(key:String)->Dictionary:
 if key!="air_side":return super.clip(key)
 if not clips.has(key):
  var folder:String=ROOT+"superman_side/"
  var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(folder+"meta.json"))
  d.bytes=FileAccess.get_file_as_bytes(folder+"positions.bin")
  d.positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBF,d.bytes))
  d.normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(folder+"normals.bin")))
  clips[key]=d
 return clips[key]
func start(aim:Vector2,air:bool):
 super.start(aim,air)
 if active and move=="air_side":actor.last_move="AIR SUPERMAN"
func present(delta:float,view)->bool:
 var result:bool=super.present(delta,view)
 if active and move=="air_side":
  presented_air_sample=sparse_index(clip("air_side"),elapsed)
  view.material.set_shader_parameter("warrior_frame",presented_air_sample)
 return result
func arm_point(d:Dictionary,index:int,t:float)->Vector3:
 var f:float=clampf(t*240,0,d.arm_points.size()-1)
 var lo:int=int(f);var hi:int=mini(lo+1,d.arm_points.size()-1)
 var p:Array=d.arm_points[lo][index];var q:Array=d.arm_points[hi][index]
 return Vector3(p[0],p[1],p[2]).lerp(Vector3(q[0],q[1],q[2]),f-lo)
func after_tick(delta:float):
 if not active or move!="air_side":super.after_tick(delta);return
 guard()
 if not active:return
 var d:Dictionary=clip("air_side")
 var end:float=minf(elapsed+delta,SUPERMAN_DURATION)
 var t:float=elapsed
 var view=actor._visual_root.get_node("DonPiedroVisual")
 actor._visual_root.scale=Vector3.ONE;view.rotation.y=0 if direction>0 else PI
 while t<end-.000001:
  t=minf(t+1.0/240,end)
  if t<SUPERMAN_START or t>SUPERMAN_END:continue
  var elbow:Vector3=view.to_global(arm_point(d,0,t));var wrist:Vector3=view.to_global(arm_point(d,1,t))
  var shape:=SphereShape3D.new();shape.radius=minf(.10,elbow.distance_to(wrist)*.25)
  var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=7;q.margin=0
  HURT.prepare(actor,q)
  for fraction in [0.0,.25,.5,.75,1.0]:
   var point:Vector3=elbow.lerp(wrist,fraction)
   q.transform=Transform3D(Basis.IDENTITY,point)
   for hit in actor.get_world_3d().direct_space_state.intersect_shape(q,64):
    var victim=HURT.resolve(hit.collider)
    if not actor.can_hit(victim) or victim in targets:continue
    targets.append(victim);hit.position=point
    contacts.append({"move":"air_side","time":t,"source_frame":25+t*24,"limb":"left_forearm_wrist","point":str(point),"radius":shape.radius,"victim":victim.character_id,"serial":serial})
    HURT.deliver(victim,8.0,Vector3(direction,0,0),3.8,hit,actor)
 elapsed=end
 if elapsed>=SUPERMAN_DURATION:finish_naturally()
