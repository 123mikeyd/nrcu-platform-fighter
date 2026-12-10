extends RefCounted
static var clips:Dictionary={}
static func clip(key:String)->Dictionary:
    if not clips.has(key):
        var root:String="res://assets/don_piedro/complete_kit/"+key+"/"
        var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(root+"meta.json"))
        var p:PackedByteArray=FileAccess.get_file_as_bytes(root+"positions.bin")
        var n:PackedByteArray=FileAccess.get_file_as_bytes(root+"normals.bin")
        var count:int=d.frames.size()
        assert(p.size()==count*8192*12 and n.size()==count*8192*6)
        d.positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,count*4,false,Image.FORMAT_RGBF,p))
        d.normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,count*4,false,Image.FORMAT_RGBH,n))
        clips[key]=d
    return clips[key]
static func present(mat:ShaderMaterial,prefix:String,key:String,sample:float,weight:float)->void:
    var d:Dictionary=clip(key)
    mat.set_shader_parameter(prefix+"_positions",d.positions)
    mat.set_shader_parameter(prefix+"_normals",d.normals)
    mat.set_shader_parameter(prefix+"_last",d.frames.size()-1)
    mat.set_shader_parameter(prefix+"_frame",clampf(sample,0,d.frames.size()-1))
    mat.set_shader_parameter(prefix+"_weight",weight)
static func socket(key:String,sample:float)->Vector3:
    var d:Dictionary=clip(key)
    var f:float=clampf(sample,0,d.frames.size()-1)
    var a:Array=d.sockets[int(f)];var b:Array=d.sockets[mini(int(f)+1,d.frames.size()-1)]
    return Vector3(a[0],a[1],a[2]).lerp(Vector3(b[0],b[1],b[2]),f-floorf(f))
