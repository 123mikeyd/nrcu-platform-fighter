extends "res://scripts/rko_native_sweep.gd"


var query_bounds:=AABB()
var profile:Dictionary={"narrow_us":0,"tests":0}
func materialize(mesh:Dictionary)->Dictionary:
 return mesh
func update(actor):
 var started:int=Time.get_ticks_usec()
 previous=current;current={};grids={};old_proxies=proxies;proxies={}
 var skin_us:int=0;var triangles:int=0;var kept:int=0
 for target in actor.get_tree().get_nodes_in_group("fighters"):
  if target==actor or not actor.can_hit(target) or is_instance_valid(target.caught_by) or target.grab_immunity>0:continue
  var id:int=target.get_instance_id();var stamp:int=Time.get_ticks_usec()
  var now:Dictionary=snapshot(target);current[id]=now
  skin_us+=Time.get_ticks_usec()-stamp
  var old:Dictionary=previous.get(id,now);var candidates:Array=[]
  for path in now:
   var mesh:Dictionary=now[path];var prior:Dictionary=old.get(path,mesh)
   if mesh.has("bound") and prior.has("bound") and not query_bounds.intersects(mesh.bound.merge(prior.bound)):continue
   mesh=materialize(mesh);prior=materialize(prior)
   var v:PackedVector3Array=mesh.v;var pv:PackedVector3Array=prior.v
   if pv.size()!=v.size():pv=v
   var ix:PackedInt32Array=mesh.i
   for t in range(0,ix.size(),3):
    triangles+=1
    var a:Vector3=v[ix[t]];var b:Vector3=v[ix[t+1]];var c:Vector3=v[ix[t+2]]
    var pa:Vector3=pv[ix[t]];var pb:Vector3=pv[ix[t+1]];var pc:Vector3=pv[ix[t+2]]
    var lo:Vector3=a.min(b).min(c).min(pa).min(pb).min(pc)
    var hi:Vector3=a.max(b).max(c).max(pa).max(pb).max(pc)
    if not query_bounds.intersects(AABB(lo,hi-lo)):continue
    candidates.append([pa,pb,pc,a,b,c,path,t,AABB(lo,hi-lo)]);kept+=1
  grids[id]={"triangles":candidates}
 profile={"snapshot_us":skin_us,"bounds_us":Time.get_ticks_usec()-started-skin_us,"triangles":triangles,"retained":kept,"narrow_us":0,"tests":0}
func accepts_convex(target,intervals:Array,alpha0:float,alpha1:float)->bool:
 var started:int=Time.get_ticks_usec()
 var boxes:Array[AABB]=[];var full:=AABB()
 for s in 4:
  var lo:=Vector3(-INF,-INF,-INF);var hi:=Vector3(INF,INF,INF)
  var planes:Array=intervals[s]
  for n in range(0,planes.size(),2):
   var normal:Vector3=planes[n].normal;var d:float=maxf(planes[n].d,planes[n+1].d)
   for axis in 3:
    if normal[axis]>.99999:hi[axis]=minf(hi[axis],d/normal[axis])
    elif normal[axis]<-.99999:lo[axis]=maxf(lo[axis],d/normal[axis])
  var box:=AABB(lo,hi-lo).grow(.00001);boxes.append(box)
  full=box if s==0 else full.merge(box)
 for tri in grids.get(target.get_instance_id(),{}).get("triangles",[]):
  if tri.size()>8 and not full.intersects(tri[8]):continue
  for s in 4:
   var u0:float=lerpf(alpha0,alpha1,s/4.0);var u1:float=lerpf(alpha0,alpha1,(s+1)/4.0);var u:float=(u0+u1)*.5
   var low:Vector3=tri[0].lerp(tri[3],u0).min(tri[1].lerp(tri[4],u0)).min(tri[2].lerp(tri[5],u0)).min(tri[0].lerp(tri[3],u1)).min(tri[1].lerp(tri[4],u1)).min(tri[2].lerp(tri[5],u1))
   var high:Vector3=tri[0].lerp(tri[3],u0).max(tri[1].lerp(tri[4],u0)).max(tri[2].lerp(tri[5],u0)).max(tri[0].lerp(tri[3],u1)).max(tri[1].lerp(tri[4],u1)).max(tri[2].lerp(tri[5],u1))
   if not boxes[s].intersects(AABB(low,high-low)):continue
   var a:Vector3=tri[0].lerp(tri[3],u);var b:Vector3=tri[1].lerp(tri[4],u);var c:Vector3=tri[2].lerp(tri[5],u)
   var motion:Vector3=((tri[3]-tri[0])+(tri[4]-tri[1])+(tri[5]-tri[2]))/3.0
   var polygon:PackedVector3Array=PackedVector3Array([a,b,c])
   var planes:Array=intervals[s]
   for n in range(0,planes.size(),2):
    var normal:Vector3=planes[n].normal
    var distance:float=maxf(planes[n].d+normal.dot(motion)*(u-u0),planes[n+1].d+normal.dot(motion)*(u-u1))
    var inside:int=0
    for p in polygon:
     if normal.dot(p)<=distance:inside+=1
    if inside==polygon.size():continue
    if inside==0:polygon=PackedVector3Array();break
    var clipped:=PackedVector3Array()
    for i in polygon.size():
     var p:Vector3=polygon[i];var q:Vector3=polygon[(i+1)%polygon.size()]
     var dp:float=normal.dot(p)-distance;var dq:float=normal.dot(q)-distance
     if dp<=0:clipped.append(p)
     if (dp<0 and dq>0) or (dp>0 and dq<0):clipped.append(p.lerp(q,dp/(dp-dq)))
    polygon=clipped
    if polygon.is_empty():break
   profile.tests=int(profile.get("tests",0))+1
   if not polygon.is_empty():
    var point:=Vector3.ZERO
    for p in polygon:point+=p
    point/=polygon.size()
    last_witness={"native":point,"hand":point,"mesh":tri[6],"triangle":tri[7],"alpha":u,"skin":.035,"shape":"native_hand_convex98"}
    profile.narrow_us+=Time.get_ticks_usec()-started;return true
 profile.narrow_us+=Time.get_ticks_usec()-started;return false
func accepts_capsule(target,a0:Vector3,b0:Vector3,a1:Vector3,b1:Vector3,r:float,alpha0:float,alpha1:float)->bool:
 var started:int=Time.get_ticks_usec()
 var lo:Vector3=a0.min(b0).min(a1).min(b1)-Vector3.ONE*r
 var hi:Vector3=a0.max(b0).max(a1).max(b1)+Vector3.ONE*r
 var bounds:=AABB(lo,hi-lo)
 for tri in grids.get(target.get_instance_id(),{}).get("triangles",[]):
  var low:Vector3=tri[0].min(tri[1]).min(tri[2]).min(tri[3]).min(tri[4]).min(tri[5])
  var high:Vector3=tri[0].max(tri[1]).max(tri[2]).max(tri[3]).max(tri[4]).max(tri[5])
  if not bounds.intersects(AABB(low,high-low)):continue
  for s in 4:
   var f0:float=s/4.0;var f1:float=(s+1)/4.0
   var u0:float=lerpf(alpha0,alpha1,f0);var u1:float=lerpf(alpha0,alpha1,f1);var u:float=(u0+u1)*.5
   var a:Vector3=tri[0].lerp(tri[3],u);var b:Vector3=tri[1].lerp(tri[4],u);var c:Vector3=tri[2].lerp(tri[5],u)
   var motion:Vector3=((tri[3]-tri[0])+(tri[4]-tri[1])+(tri[5]-tri[2]))/3.0
   var p:Vector3=a0.lerp(a1,f0)+motion*(u-u0);var q:Vector3=b0.lerp(b1,f0)+motion*(u-u0)
   var x:Vector3=a0.lerp(a1,f1)+motion*(u-u1);var y:Vector3=b0.lerp(b1,f1)+motion*(u-u1)
   profile.tests=int(profile.get("tests",0))+1
   var witness:Dictionary={}
   for edge in [[p,q],[x,y],[p,x],[q,y]]:
    witness=segment_triangle(edge[0],edge[1],a,b,c,r)
    if not witness.is_empty():break
   if witness.is_empty():
    for edge in [[a,b],[b,c],[c,a]]:
     for face in [[p,q,x],[q,y,x]]:
      var reverse:Dictionary=segment_triangle(edge[0],edge[1],face[0],face[1],face[2],r)
      if not reverse.is_empty():witness={"distance":reverse.distance,"native":reverse.hand,"hand":reverse.native};break
     if not witness.is_empty():break
   if not witness.is_empty():
    witness.mesh=tri[6];witness.triangle=tri[7];witness.alpha=u;witness.radius=r
    last_witness=witness;profile.narrow_us+=Time.get_ticks_usec()-started;return true
 profile.narrow_us+=Time.get_ticks_usec()-started
 return false
