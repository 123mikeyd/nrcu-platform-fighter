extends "res://scripts/weaver_stone_art.gd"


var backdrop_open=0.0
var rear_material: ShaderMaterial
var solid_deck: Node3D
func background():
 super.background()
 for child in get_children():
  if child is MeshInstance3D and child.mesh is QuadMesh and child.position.z==-12:
   child.name="ScenicBackdropTear_NoCollision"
   var code: String=child.material_override.shader.code
   rear_material=ShaderMaterial.new()
   code=code.replace("void fragment(){", "uniform float tear = 0.0;\nvoid fragment(){")
   code=code.replace("ALBEDO=col;", """
 // Same backdrop geometry and palette; retract its field into two ragged lips.
 vec2 world=(UV-vec2(0.5))*vec2(80.0,45.0);
 float jag=0.20*sin(world.y*2.1)+0.10*sin(world.y*5.7);
 float opening=tear*1.9*(0.75+0.25*sin(clamp((world.y+10.0)/30.0,0.0,1.0)*3.14159));
 float boundary=abs(world.x+jag*min(tear,1.0))-opening;
 float inside=1.0-smoothstep(-0.06,0.03,boundary);
 float lip=exp(-abs(boundary)*13.0)*min(tear,1.0);
 col=mix(col,vec3(0.001,0.003,0.008),inside);
 col+=lip*vec3(0.36,0.24,0.10);
 ALBEDO=col;
 """)
   var sh=Shader.new(); sh.code=code
   rear_material.shader=sh
   child.material_override=rear_material
func _ready():
 super._ready()
 for deck in decks: deck.visible=false
 solid_deck=slab(16.0,3.8,1)
 solid_deck.name="ContinuousMarbleDeck_NoSeam"
func pose(t):
 super.pose(t)
 if t>=44.0:


  for i in 2:
   var side="R" if i==0 else "L"; var s=-1.0 if i==0 else 1.0
   var pull=heavy(45.6,49.8,t)
   solve_arm("low_",side,Vector3(s*lerpf(1.7,4.6,pull),3.3,1.5)+presentation_shift(),Vector3(s,-0.7,0.1),heavy(44,47,t),heavy(44.65,47.65,t))
   orient_hand("low_hand."+side,Vector3(0,0,1),Vector3(s,0.5,0),heavy(45.3,48.3,t))
  sk.force_update_all_bone_transforms()
func sample_motion(t):
 external_gap=0.0
 super.sample_motion(t)
 for deck in decks: deck.visible=false
 if rear_material: rear_material.set_shader_parameter("tear",backdrop_open)
func draw_strings(t):
 super.draw_strings(t)

