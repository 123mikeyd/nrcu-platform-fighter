extends Node3D

var companion
var pool:MeshInstance3D
var emergence:MeshInstance3D
var contact_weight=0.0
var palm_error=0.0
var ground_point=Vector3.ZERO
var clock=0.0
var presence=0.0
var dream_sequence_height=0.16
var dream_phase="idle"
var skin_materials=[]
func setup(c):
 companion=c
 process_priority=100
 top_level=true;global_transform=Transform3D.IDENTITY
 pool=MeshInstance3D.new();pool.name="LivingShadow";add_child(pool)
 var plane=PlaneMesh.new();plane.size=Vector2(2.0,1.8);pool.mesh=plane
 var mat=ShaderMaterial.new();mat.shader=load("res://scripts/mephisto_lore_pool.gdshader");pool.material_override=mat
 pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 emergence=MeshInstance3D.new();emergence.name="ShadowEmergence";add_child(emergence)
 var sm=ShaderMaterial.new();sm.shader=preload("res://scripts/mephisto_lore_base.gdshader")
 emergence.material_override=sm;emergence.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for mesh in c.model.find_children("*","MeshInstance3D",true,false):
  for i in mesh.mesh.get_surface_count():skin_materials.append(mesh.get_active_material(i))
func _process(delta):
 if companion.view.actor().freeze_remaining<=0:clock+=delta
 update_shadow()
 if visible:presence=move_toward(presence,1.0,delta/.38)
 else:presence=0.0
 for mat in skin_materials:mat.set_shader_parameter("emergence_presence",presence)
func posture():
 var actor=companion.view.actor();var moves=actor.mephisto_moves
 var active=moves!=null and not moves.move.is_empty()
 var attack_weight=1.0
 if active:

  attack_weight=1.0-smoothstep(0,.16,moves.elapsed)
 var grounded=actor.is_grounded()
 var speed=absf(actor.velocity.x)
 var settled=(1.0-smoothstep(.1,2.0,speed))*(1.0 if grounded else 0.0)
 var phase=fmod(clock,6.0)

 contact_weight=0.0

 dream_sequence_height=.16*attack_weight
 dream_phase="idle"
 if moves!=null and moves.move=="DreamGrasp":
  dream_sequence_height=dream_root_height(moves.elapsed,moves.grasp().retract_start())
 companion.model.position=companion.adapter.offset+Vector3.UP*dream_sequence_height
 if contact_weight>.0001:rest_hand(contact_weight)
func dream_root_height(t:float,retract:float)->float:


 if t<.075:
  dream_phase="gather";return lerpf(.16,-.18,smoothstep(0,.075,t))
 if t<.22:
  dream_phase="emerge";return lerpf(-.18,0.0,smoothstep(.075,.22,t))
 if t<=retract:
  dream_phase="act";return 0.0


 if t<retract+.13:
  dream_phase="withdraw";return lerpf(0.0,.28,smoothstep(retract,retract+.13,t))
 dream_phase="settle";return lerpf(.28,.16,smoothstep(retract+.13,retract+.45,t))
func rest_hand(weight:float):
 var sk:Skeleton3D=companion.skeleton
 var ui=sk.find_bone("DEF-upper_arm.R");var fi=sk.find_bone("DEF-forearm.R");var hi=sk.find_bone("DEF-hand.R")
 var u=sk.get_bone_global_pose(ui);var f=sk.get_bone_global_pose(fi);var h=sk.get_bone_global_pose(hi)
 var world_target:Vector3=companion.view.girl_point("Hips")+Vector3(-companion.view.actor().facing*.10,.18,-.19)
 var palm_dir=sk.global_transform.basis.inverse()*Vector3(0,-1,0)
 palm_dir=palm_dir.normalized()
 var mid=sk.get_bone_global_pose(sk.find_bone("finger_middle.02.R"))
 var palm_vec=mid.origin-h.origin
 var hand_basis=Basis(Quaternion(palm_vec.normalized(),palm_dir))*h.basis
 var wrist=sk.to_local(world_target)-palm_dir*palm_vec.length()*.5
 wrist=h.origin.lerp(wrist,weight)
 var length_a=u.origin.distance_to(f.origin);var length_b=f.origin.distance_to(h.origin)
 var direction=(wrist-u.origin).normalized()
 var distance=clampf(u.origin.distance_to(wrist),.03,length_a+length_b-.002)
 wrist=u.origin+direction*distance
 var pole=(f.origin-u.origin)-direction*(f.origin-u.origin).dot(direction)
 if pole.length()<.001:pole=Vector3.FORWARD-direction*Vector3.FORWARD.dot(direction)
 pole=pole.normalized()
 var along=(length_a*length_a-length_b*length_b+distance*distance)/(2.0*distance)
 var elbow=u.origin+direction*along+pole*sqrt(maxf(0,length_a*length_a-along*along))
 var ub=Basis(Quaternion((f.origin-u.origin).normalized(),(elbow-u.origin).normalized()))*u.basis
 var fb=Basis(Quaternion((h.origin-f.origin).normalized(),(wrist-elbow).normalized()))*f.basis
 companion.adapter.put("DEF-upper_arm.R",Transform3D(ub,u.origin));companion.adapter.put("DEF-upper_arm.R.001",Transform3D(ub,u.origin.lerp(elbow,.5)))
 companion.adapter.put("DEF-forearm.R",Transform3D(fb,elbow));companion.adapter.put("DEF-forearm.R.001",Transform3D(fb,elbow.lerp(wrist,.5)))
 var hb=Basis(h.basis.get_rotation_quaternion().slerp(hand_basis.get_rotation_quaternion(),weight))
 companion.adapter.put("DEF-hand.R",Transform3D(hb,wrist));sk.force_update_all_bone_transforms()
 var palm=sk.global_transform*(wrist+hb*h.basis.inverse()*palm_vec*.5)
 palm_error=palm.distance_to(world_target)
func update_shadow():
 if not companion or not companion.view:return
 var actor=companion.view.actor()
 visible=companion.is_visible_in_tree() and companion.model.is_visible_in_tree()
 if not visible:return
 var foot=(companion.view.shadow_anchor("LeftFoot")+companion.view.shadow_anchor("RightFoot"))*.5
 var query=PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.3,foot+Vector3.DOWN*2.8,1,[actor.get_rid()])
 var hit=actor.get_world_3d().direct_space_state.intersect_ray(query)
 pool.visible=not hit.is_empty()
 if hit.is_empty():emergence.visible=false;return
 ground_point=hit.position+Vector3.UP*.018
 pool.global_position=ground_point+Vector3(0,0,-.35)
 pool.material_override.set_shader_parameter("clock",clock)
 var end:Vector3=companion.skeleton.to_global(Vector3(0,.98,0))
 var start=ground_point
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var verts=[];var colors=[]
 for ring in 9:
  var t=float(ring)/8.0
  var center=start.lerp(end,t);center.y=lerpf(start.y,end.y,smoothstep(0,1,t))
  var radius=lerpf(.39,.17,t)+sin(t*PI)*.04
  for j in 16:
   var angle=TAU*j/16.0
   var ripple=1.0+.08*sin(angle*3.0+clock*1.4+t*5)
   verts.append(center+Vector3(cos(angle)*radius*ripple,0,sin(angle)*radius*ripple*.7))
   colors.append(Color(.045+.06*t,.025+.025*t,.028+.015*t,.52*(1.0-smoothstep(.65,1.0,t))))
 for ring in 8:
  for j in 16:
   var a=ring*16+j;var b=ring*16+(j+1)%16;var c=(ring+1)*16+j;var d=(ring+1)*16+(j+1)%16
   for index in [a,c,b,b,c,d]:st.set_color(colors[index]);st.add_vertex(verts[index])
 st.generate_normals();emergence.mesh=st.commit();emergence.visible=true
