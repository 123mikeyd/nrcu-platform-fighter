extends "res://scripts/don_rko_contact_debug.gd"
var export_tick:=-1
func catch_swept(view,d:Dictionary,t0:float,t1:float,old:float,end:float):
 if OS.get_environment("RKO_EXPORT_NATIVE")=="1" and export_tick!=Engine.get_physics_frames():
  export_tick=Engine.get_physics_frames()
  var folder:String=OS.get_environment("REVIEW_OUT")+"/native/"+str(export_tick);DirAccess.make_dir_recursive_absolute(folder)
  var doc:Dictionary={"from":old,"to":end,"old_xf":xf_array(previous_view),"new_xf":xf_array(view.global_transform),"meshes":[]}
  var n:=0
  for id in sweep.current:
   for path in sweep.current[id]:
    var mesh:Dictionary=sweep.current[id][path];var prior:Dictionary=sweep.previous.get(id,{}).get(path,mesh)
    mesh=sweep.materialize(mesh);prior=sweep.materialize(prior)
    var f=FileAccess.open(folder+"/"+str(n)+"_now.bin",FileAccess.WRITE);f.store_buffer(mesh.v.to_byte_array());f.close()
    f=FileAccess.open(folder+"/"+str(n)+"_old.bin",FileAccess.WRITE);f.store_buffer(prior.v.to_byte_array());f.close()
    f=FileAccess.open(folder+"/"+str(n)+"_indices.bin",FileAccess.WRITE);f.store_buffer(mesh.i.to_byte_array());f.close()
    doc.meshes.append({"index":n,"path":path});n+=1
  var f=FileAccess.open(folder+"/meta.json",FileAccess.WRITE);f.store_string(JSON.stringify(doc));f.close()
 super.catch_swept(view,d,t0,t1,old,end)
func xf_array(xf:Transform3D)->Array:
 return [[xf.basis.x.x,xf.basis.x.y,xf.basis.x.z],[xf.basis.y.x,xf.basis.y.y,xf.basis.y.z],[xf.basis.z.x,xf.basis.z.y,xf.basis.z.z],[xf.origin.x,xf.origin.y,xf.origin.z]]
