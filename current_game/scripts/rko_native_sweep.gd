extends RefCounted


const CELL:=0.20
var previous:Dictionary={}
var current:Dictionary={}
var grids:Dictionary={}
var proxies:Dictionary={}
var old_proxies:Dictionary={}
func proxy_snapshot(target)->Array:
 var pilot=target.get_node_or_null("BodyHurtboxes")
 var shapes:Array=pilot.shapes if pilot else target.find_children("*","CollisionShape3D",true,false)
 var result:Array=[]
 for shape in shapes:
  if shape.disabled or not shape.shape is CapsuleShape3D:continue
  if pilot and pilot.body.collision_layer==0:continue
  var radius:float=shape.shape.radius*maxf(shape.global_basis.x.length(),shape.global_basis.z.length())
  var axis:Vector3=shape.global_basis.y*maxf(0,shape.shape.height*.5-shape.shape.radius)
  result.append([shape.global_position-axis,shape.global_position+axis,radius])
 return result
func proxy_accepts(id:int,p:Vector3,q:Vector3,r:float,u0:float,u1:float)->bool:
 var now:Array=proxies.get(id,[]);var old:Array=old_proxies.get(id,now)
 for i in now.size():
  var prev:Array=old[i] if i<old.size() else now[i]
  var u:float=(u0+u1)*.5
  var a:Vector3=prev[0].lerp(now[i][0],u);var b:Vector3=prev[1].lerp(now[i][1],u)
  var motion:Vector3=((now[i][0]-prev[0])+(now[i][1]-prev[1]))*.5
  var pair:PackedVector3Array=Geometry3D.get_closest_points_between_segments(p+motion*(u-u0),q+motion*(u-u1),a,b)
  if pair[0].distance_to(pair[1])<=r+lerpf(prev[2],now[i][2],u):return true
 return false
var last_witness:Dictionary={}
func clear():
 previous.clear();current.clear();grids.clear();proxies.clear();old_proxies.clear();last_witness.clear()
func snapshot(target)->Dictionary:
 var result:Dictionary={}
 if target.character_id=="don_piedro":
  var h=target.get_node("BodyHurtboxes");h.sync()
  var vertices:=PackedVector3Array()
  for id in h.view.data.original_vertex_ids:vertices.append(h.vertex(int(id)))
  result["native_vat"]={"v":vertices,"i":PackedInt32Array(h.view.data.indices)}
  return result
 for node in target._visual_root.find_children("*","MeshInstance3D",true,false):
  if not node.is_visible_in_tree() or node.mesh==null:continue
  if target.character_id=="mephisto" and not "ApprovedGirl2" in str(node.get_path()):continue
  if target.character_id=="ggb" and node.name!="Gumy_Mascot":continue
  var baked:Mesh=node.bake_mesh_from_current_skeleton_pose() if node.skin!=null else node.mesh
  if baked==null:continue
  for surface in baked.get_surface_count():
   var arrays:Array=baked.surface_get_arrays(surface)
   var vs:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   for i in vs.size():vs[i]=node.global_transform*vs[i]
   if ids.is_empty():
    for i in vs.size():ids.append(i)
   result[str(node.get_path())+":"+str(surface)]={"v":vs,"i":ids}
 return result
func cell(p:Vector3)->Vector3i:return Vector3i(floor(p.x/CELL),floor(p.y/CELL),floor(p.z/CELL))
func update(actor):
 previous=current;current={};grids={};old_proxies=proxies;proxies={}
 for target in actor.get_tree().get_nodes_in_group("fighters"):
  if target==actor or not actor.can_hit(target):continue
  var id:int=target.get_instance_id()
  var now:Dictionary=snapshot(target);current[id]=now;proxies[id]=proxy_snapshot(target)
  if OS.get_environment("RKO_NATIVE_EXPORT")=="1":
   var path:String=OS.get_environment("REVIEW_OUT")+"/native/"+str(id)+"_"+str(Engine.get_physics_frames())
   DirAccess.make_dir_recursive_absolute(path)
   var manifest:Array=[];var n:int=0
   for mesh_path in now:
    var mesh:Dictionary=now[mesh_path]
    var f=FileAccess.open(path+"/"+str(n)+"_v.bin",FileAccess.WRITE);f.store_buffer(mesh.v.to_byte_array());f.close()
    f=FileAccess.open(path+"/"+str(n)+"_i.bin",FileAccess.WRITE);f.store_buffer(mesh.i.to_byte_array());f.close()
    manifest.append({"index":n,"mesh":mesh_path,"vertices":mesh.v.size(),"indices":mesh.i.size()});n+=1
   var f=FileAccess.open(path+"/meta.json",FileAccess.WRITE);f.store_string(JSON.stringify(manifest));f.close()
   f=FileAccess.open(path+"/proxies.json",FileAccess.WRITE);f.store_string(JSON.stringify(proxies[id]));f.close()
  var old:Dictionary=previous.get(id,now)
  var grid:Dictionary={}
  for path in now:
   var mesh:Dictionary=now[path];var prior:Dictionary=old.get(path,mesh)
   var v:PackedVector3Array=mesh.v;var pv:PackedVector3Array=prior.v
   if pv.size()!=v.size():pv=v
   var ix:PackedInt32Array=mesh.i
   for t in range(0,ix.size(),3):
    var a:Vector3=v[ix[t]];var b:Vector3=v[ix[t+1]];var c:Vector3=v[ix[t+2]]
    var pa:Vector3=pv[ix[t]];var pb:Vector3=pv[ix[t+1]];var pc:Vector3=pv[ix[t+2]]
    var lo:Vector3i=cell(a.min(b).min(c).min(pa).min(pb).min(pc))
    var hi:Vector3i=cell(a.max(b).max(c).max(pa).max(pb).max(pc))
    var tri:Array=[pa,pb,pc,a,b,c,path,t]
    for x in range(lo.x,hi.x+1):
     for y in range(lo.y,hi.y+1):
      for z in range(lo.z,hi.z+1):
       var key:=Vector3i(x,y,z)
       if not grid.has(key):grid[key]=[]
       grid[key].append(tri)
  grids[id]=grid
func point_triangle(p:Vector3,a:Vector3,b:Vector3,c:Vector3)->Vector3:
 var n:Vector3=(b-a).cross(c-a).normalized();var q:Vector3=p-n*(p-a).dot(n)
 if n.length_squared()>.5 and (b-a).cross(q-a).dot(n)>=0 and (c-b).cross(q-b).dot(n)>=0 and (a-c).cross(q-c).dot(n)>=0:return q
 var best:Vector3=a;var dist:float=INF
 for e in [[a,b],[b,c],[c,a]]:
  var v:Vector3=Geometry3D.get_closest_point_to_segment(p,e[0],e[1]);var d:float=p.distance_squared_to(v)
  if d<dist:dist=d;best=v
 return best
func segment_triangle(p:Vector3,q:Vector3,a:Vector3,b:Vector3,c:Vector3,r:float)->Dictionary:
 var hit=Geometry3D.segment_intersects_triangle(p,q,a,b,c)
 if hit!=null:return {"distance":0.0,"native":hit,"hand":hit}
 var best:Dictionary={"distance":INF}
 for v in [p,q]:
  var w:Vector3=point_triangle(v,a,b,c);var distance:float=v.distance_to(w)
  if distance<best.distance:best={"distance":distance,"native":w,"hand":v}
 for e in [[a,b],[b,c],[c,a]]:
  var pair:PackedVector3Array=Geometry3D.get_closest_points_between_segments(p,q,e[0],e[1]);var distance:float=pair[0].distance_to(pair[1])
  if distance<best.distance:best={"distance":distance,"native":pair[1],"hand":pair[0]}
 return best if best.distance<=r else {}
func accepts(target,p:Vector3,q:Vector3,r:float,alpha0:float,alpha1:float)->bool:
 var intervals:Array=[]
 for s in 4:
  var f0:float=s/4.0;var f1:float=(s+1)/4.0
  if proxy_accepts(target.get_instance_id(),p.lerp(q,f0),p.lerp(q,f1),r,lerpf(alpha0,alpha1,f0),lerpf(alpha0,alpha1,f1)):intervals.append(s)
 if intervals.is_empty():return false
 var grid:Dictionary=grids.get(target.get_instance_id(),{})
 var lo:Vector3i=cell(p.min(q)-Vector3.ONE*r);var hi:Vector3i=cell(p.max(q)+Vector3.ONE*r)
 for x in range(lo.x,hi.x+1):
  for y in range(lo.y,hi.y+1):
   for z in range(lo.z,hi.z+1):
    for tri in grid.get(Vector3i(x,y,z),[]):

     for s in intervals:
      var f0:float=s/4.0;var f1:float=(s+1)/4.0

      var u:float=lerpf(alpha0,alpha1,(f0+f1)*.5)
      var a:Vector3=tri[0].lerp(tri[3],u);var b:Vector3=tri[1].lerp(tri[4],u);var c:Vector3=tri[2].lerp(tri[5],u)
      var motion:Vector3=((tri[3]-tri[0])+(tri[4]-tri[1])+(tri[5]-tri[2]))/3.0
      var pp:Vector3=p.lerp(q,f0)+motion*(u-lerpf(alpha0,alpha1,f0))
      var qq:Vector3=p.lerp(q,f1)+motion*(u-lerpf(alpha0,alpha1,f1))
      var witness:Dictionary=segment_triangle(pp,qq,a,b,c,r)
      if not witness.is_empty():
       witness.mesh=tri[6];witness.triangle=tri[7];witness.alpha=u;witness.radius=r
       last_witness=witness;return true
 return false
