extends Node3D

var actor
var view
var body:StaticBody3D
var shapes:Array[CollisionShape3D]=[]
func _ready():
 actor=get_parent();view=actor.get_node("VisualRoot/MephistoVisual")
 body=StaticBody3D.new();body.name="DamageOnlyBody";body.collision_layer=4;body.collision_mask=0
 body.set_meta("hurtbox_actor",actor);add_child(body)
 for n in ["GirlBody","GirlHead","GirlLeftLeg","GirlRightLeg","GirlLeftForearm","GirlRightForearm"]:
  var shape=CollisionShape3D.new();shape.name=n;shape.shape=CapsuleShape3D.new();body.add_child(shape);shapes.append(shape)
 sync()
var _shape_cache := {}
func fit(i:int,a:Vector3,b:Vector3,r:float):
 var c=shapes[i];var h=maxf(r*2,a.distance_to(b)+r*2)
 var axis=b-a
 var xf=Transform3D(Basis.IDENTITY if axis.length_squared()<.0000001 else Basis(Quaternion(Vector3.UP,axis.normalized())),(a+b)*.5)

 var key=[body.global_transform,r,h,xf]
 if _shape_cache.get(i)==key:return
 c.shape.radius=r;c.shape.height=h
 c.global_transform=xf
 c.force_update_transform()
 _shape_cache[i]=key
func sync():
 if not view or not view.native_skeleton:return
 body.global_transform=Transform3D.IDENTITY;body.collision_layer=4 if actor.controls_enabled and actor.stocks>0 else 0
 var k=view.GIRL_SIZE_UP
 fit(0,view.girl_point("Hips"),view.girl_point("neck"),.13*k)
 var gh=view.girl_point("Head")
 fit(1,gh,gh+Vector3.UP*.09*k,.12*k)
 fit(2,view.girl_point("LeftUpLeg"),view.girl_point("LeftFoot"),.08*k)
 fit(3,view.girl_point("RightUpLeg"),view.girl_point("RightFoot"),.08*k)



 fit(4,view.girl_point("LeftForeArm"),view.girl_point("LeftHand"),.045*k)
 fit(5,view.girl_point("RightForeArm"),view.girl_point("RightHand"),.045*k)
 body.force_update_transform()
