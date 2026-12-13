extends Node3D

var actor
var skeleton: Skeleton3D
var body: StaticBody3D
var shapes: Array[CollisionShape3D] = []
var regions: Array = []
var _shape_cache := {}
func _ready() -> void:
 actor=get_parent()
 skeleton=actor._visual_root.find_children("*","Skeleton3D",true,false)[0]
 regions=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/doge_hurtbox_fit.json")).regions
 body=StaticBody3D.new();body.name="DamageOnlyBody";body.collision_layer=4;body.collision_mask=0
 body.set_meta("hurtbox_actor",actor);add_child(body)
 for region in regions:
  region["index"]=skeleton.find_bone(region.bone)
  assert(region.index>=0,"Doge anatomy bone missing: "+region.bone)
  var shape=CollisionShape3D.new();shape.name=region.name;shape.shape=CapsuleShape3D.new();body.add_child(shape);shapes.append(shape)
 sync()
func vector(v) -> Vector3:return Vector3(v[0],v[1],v[2])
func sync() -> void:
 if not is_instance_valid(skeleton):return
 skeleton.force_update_all_bone_transforms()
 body.global_transform=Transform3D.IDENTITY
 body.collision_layer=4 if actor.controls_enabled and actor.stocks>0 else 0
 for i in regions.size():
  var r=regions[i];var bone=skeleton.global_transform*skeleton.get_bone_global_pose(r.index)
  var a=bone*vector(r.a);var b=bone*vector(r.b);var axis=b-a
  var radius=r.radius*maxf(bone.basis.x.length(),maxf(bone.basis.y.length(),bone.basis.z.length()))
  if is_instance_valid(actor.caught_by) and actor.caught_by.has_method("classic_hurtbox"):
   var paired:Dictionary=actor.caught_by.classic_hurtbox(i,a,b,radius)
   if not paired.is_empty():a=paired.a;b=paired.b;radius=paired.radius;axis=b-a
  var s=shapes[i];var h=axis.length()+2*radius
  var xf=Transform3D(Basis.IDENTITY if axis.length_squared()<.00000001 else Basis(Quaternion(Vector3.UP,axis.normalized())),(a+b)*.5)

  var key=[body.global_transform,radius,h,xf]
  if _shape_cache.get(i)!=key:
   s.shape.radius=radius;s.shape.height=h
   s.global_transform=xf
   s.force_update_transform()
   _shape_cache[i]=key
 body.force_update_transform()
