extends RefCounted


static var documents:Dictionary={}
static var branches:Dictionary={}
static var vat:Dictionary={}




const ATTACK_ORIGIN_X:=1.679999828338623
static func attacker_bytes(path:String)->PackedByteArray:
 var points:=FileAccess.get_file_as_bytes(path).to_vector3_array()
 return (Transform3D(Basis.IDENTITY,Vector3(ATTACK_ORIGIN_X,0,0))*points).to_byte_array()
static func document(path:String)->Dictionary:
 if not documents.has(path):documents[path]=JSON.parse_string(FileAccess.get_file_as_string(path))
 return documents[path]
static func branch(lane:String,frame:int,ids:Array)->Dictionary:
 var key:String=lane+"_"+str(frame)
 if not branches.has(key):
  var path:String="res://assets/rko_active_branches/"+key+"/"
  var d:Dictionary=document(path+"meta.json").duplicate()
  d.bytes=attacker_bytes(path+"positions.bin")
  d.positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBF,d.bytes))
  d.normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(path+"normals.bin")))
  d.ids=ids;branches[key]=d
 return branches[key]
static func native_vat()->Dictionary:
 if vat.is_empty():
  var path:String="res://assets/rko_receiving/don_native/"
  vat.meta=document(path+"meta.json");vat.bytes=FileAccess.get_file_as_bytes(path+"positions.bin")
  vat.positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,vat.meta.times.size()*4,false,Image.FORMAT_RGBF,vat.bytes))
  vat.normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,vat.meta.times.size()*4,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(path+"normals.bin")))
 return vat
static func prewarm(ids:Array):
 document("res://assets/rko_receiving/source_rotations.json")
 for id in ["bobo","mephisto","teknium","turbofit","witcheer"]:document("res://assets/rko_receiving/"+id+"_getup.json")
 for lane in ["front","rear"]:
  for frame in range(32,49):branch(lane,frame,ids)
 native_vat()
