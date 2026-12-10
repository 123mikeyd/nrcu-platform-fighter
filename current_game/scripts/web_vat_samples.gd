extends Node

const PAIRS=["pose","warrior","fall","return","walk","tumble","jump","entry_warrior","entry_jump","entry_return","entry_tumble"]
static var image_cache:Dictionary={}
static var users:int=0
var material:ShaderMaterial
var atlas:Image
var texture:ImageTexture
var bound_keys:Dictionary={}
static func create_source_texture(image:Image)->ImageTexture:
 var result=ImageTexture.create_from_image(image)
 result.set_meta("web_source_image",image)
 return result
func number(name:String,fallback:float=0.0)->float:
 var v=material.get_shader_parameter(name)
 return float(v) if v!=null else fallback
func rows_for(prefix:String)->Array:
 if prefix=="pose":return [int(number("frame_a")),int(number("frame_b")),0,int(number("entry_frame_a")),int(number("entry_frame_b"))]
 var frame=int(floor(number(prefix+"_frame")))
 var last=int(number(prefix+"_last",344 if prefix=="warrior" else 128 if prefix=="fall" else 200 if prefix=="walk" else 96 if prefix=="tumble" else 0))
 if prefix in ["fall","walk"]:
  var entry=int(floor(number("entry_"+prefix+"_frame")))
  return [frame,mini(frame+1,last),entry,mini(entry+1,int(number("entry_"+prefix+"_last")))]
 return [frame,mini(frame+1,last)]
func setup(value:ShaderMaterial)->void:
 material=value;users+=1
 atlas=Image.create(2048,232,false,Image.FORMAT_RGBF)
 texture=ImageTexture.create_from_image(atlas)
 material.set_shader_parameter("web_samples",texture)
 RenderingServer.frame_pre_draw.connect(sync_parameters)
 sync_parameters()
func sync_parameters()->void:
 if material==null:return
 var slot=0;var dirty=false
 for prefix in PAIRS:
  var rows=rows_for(prefix)
  if rows.size()>=4:
   material.set_shader_parameter(prefix+"_rows",Vector4i(rows[0],rows[1],rows[2],rows[3]))
   if prefix=="pose":material.set_shader_parameter("pose_row4",rows[4])
  else:material.set_shader_parameter(prefix+"_rows",Vector2i(rows[0],rows[1]))
  for suffix in ["_positions","_normals"]:
   var source:Texture2D=material.get_shader_parameter(prefix+suffix)
   if not image_cache.has(source):
    assert(not source or source.has_meta("web_source_image"),"Missing exact CPU VAT image")
    var im:Image=source.get_meta("web_source_image") if source else Image.create(1,1,false,Image.FORMAT_RGBF)
    if not source:im.fill(Color.WHITE)
    assert(im.get_format() in [Image.FORMAT_RGBF,Image.FORMAT_RGBH,Image.FORMAT_RGBAF,Image.FORMAT_RGBAH])
    im.convert(Image.FORMAT_RGBF);image_cache[source]=im
   var image:Image=image_cache[source]
   for row in rows:
    var key=str(source.get_instance_id() if source else 0)+":"+str(row)
    if bound_keys.get(slot)!=key:
     atlas.fill_rect(Rect2i(0,slot*4,2048,4),Color.BLACK)
     atlas.blit_rect(image,Rect2i(0,row*4,2048,4),Vector2i(0,slot*4))
     bound_keys[slot]=key;dirty=true
    slot+=1
 assert(slot==58)
 if dirty:texture.update(atlas)
func _exit_tree()->void:
 if RenderingServer.frame_pre_draw.is_connected(sync_parameters):RenderingServer.frame_pre_draw.disconnect(sync_parameters)
 users-=1
 if users<=0:image_cache.clear();users=0
