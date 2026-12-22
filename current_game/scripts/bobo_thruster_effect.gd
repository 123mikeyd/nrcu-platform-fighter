extends Node3D

const HURT=preload("res://scripts/body_hurtboxes.gd")
const LENGTH:=0.9
const RADIUS:=0.16
var jets: Array[MeshInstance3D]=[]
var orb:MeshInstance3D
const Energy = preload("res://scripts/flownium_energy.gd")
var links := []
var charge_link = Energy.new("ChargeLink",.12)
var contact_xforms: Array[Transform3D]=[Transform3D.IDENTITY,Transform3D.IDENTITY] # shared gameplay jets; the meshes are look-aligned visuals
func _ready():
 for i in 2:
  var mesh=MeshInstance3D.new();var cylinder=CylinderMesh.new()
  cylinder.height=LENGTH;cylinder.top_radius=RADIUS;cylinder.bottom_radius=RADIUS
  mesh.mesh=cylinder;add_child(mesh);jets.append(mesh)
  var mat=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.albedo_color=Color(.25,.8,1,.26);mesh.material_override=mat
  var link = Energy.new("JetLink%d"%i,RADIUS,LENGTH)
  add_child(link);links.append(link)
 add_child(charge_link)
 orb=MeshInstance3D.new();var sphere=SphereMesh.new();sphere.radius=.2;sphere.height=.4;orb.mesh=sphere;add_child(orb)
 var material=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.albedo_color=Color(.7,.95,1);orb.material_override=material
 hide()
func powered(actor) -> bool:
 return (actor.special_move=="up" and actor.special_time>=17.0/30.0 and actor.special_time<63.0/30.0) or (actor.special_move=="side" and actor.special_time>=18.0/30.0 and actor.special_time<41.0/30.0)
func present(actor):
 show()
 orb.visible=actor.special_move=="neutral_charge" or (actor.special_move=="neutral_release" and not actor.special_fired)
 if orb.visible:
  var power:float=actor.special_power if actor.special_move=="neutral_release" else actor.charge_time/actor.MAX_CHARGE_TIME
  orb.scale=Vector3.ONE*lerpf(.5,1.8,power)
 for i in 2:
  var jet=jets[i];jet.visible=powered(actor)
  if not jet.visible:continue
  var direction=Vector3.DOWN if actor.special_move=="up" else Vector3(-actor.special_facing,0,0)
  contact_xforms[i]=Transform3D(Basis.IDENTITY if actor.special_move=="up" else Basis(Vector3.FORWARD,PI/2),actor.special_hand_world("LeftHand" if i==0 else "RightHand")+direction*LENGTH*.5)
 place_visuals(actor)
## Drawn jets and charge orb follow the visible look's hands; contact_xforms never do.
func place_visuals(actor):
 var mode:String=actor.special_move if actor.special_move in ["up","side"] else "neutral"
 charge_link.visible=orb.visible
 if orb.visible:
  orb.global_position=actor.visual_emitter("LeftHand",mode)
  charge_link.place(orb.global_position,Transform3D(Basis.IDENTITY,actor.special_hand_world("LeftHand")))
 for i in 2:
  var jet=jets[i]
  links[i].visible=jet.visible
  if not jet.visible:continue
  var direction=Vector3.DOWN if actor.special_move=="up" else Vector3(-actor.special_facing,0,0)
  var hand:Vector3=actor.visual_emitter("LeftHand" if i==0 else "RightHand",mode)
  links[i].place(hand,contact_xforms[i])
  jet.global_position=hand+direction*LENGTH*.5
  jet.global_basis=contact_xforms[i].basis
func contact(actor):
 if not visible or not powered(actor) or not actor.special_allowed() or actor.counter_hitstop>0:return
 var space=actor.get_world_3d().direct_space_state
 for i in 2:
  if not jets[i].visible:continue
  var jet_xform:Transform3D=contact_xforms[i]
  var shape=CylinderShape3D.new();shape.height=LENGTH;shape.radius=RADIUS
  var q=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=jet_xform;q.collision_mask=5;q.margin=0
  HURT.prepare(actor,q)
  var hits=space.intersect_shape(q,32)
  for hit in hits:
   var target=HURT.resolve(hit.collider)
   if not actor.can_hit(target) or target in actor.special_targets:continue
   var contact=HURT.shape_contact(space,q,hit,hits)

   var ray=PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP,jet_xform.origin,3)
   ray.exclude=[actor.get_rid(),target.get_rid()]
   if not space.intersect_ray(ray).is_empty():continue
   actor.special_targets.append(target)
   HURT.deliver(target,5.0,Vector3(actor.special_facing*.2,-1,0) if actor.special_move=="up" else Vector3(-actor.special_facing,.2,0),2.0,contact,actor)
