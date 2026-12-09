extends MeshInstance3D
var clock:=0.0
func _ready():
 var q:=QuadMesh.new();q.size=Vector2(2,2);mesh=q
 var s:=Shader.new();s.code="""shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float age=0.0;
uniform bool full_charge=false;
void vertex(){float s=length(MODEL_MATRIX[0].xyz); MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*s,INV_VIEW_MATRIX[1]*s,INV_VIEW_MATRIX[2]*s,MODEL_MATRIX[3]); }
void fragment(){vec2 p=UV*2.0-1.0;float r=length(p);float a=atan(p.y,p.x);float haze=exp(-r*r*5.0);float fil=pow(max(0.0,sin(a*9.0+r*23.0-age*3.0)),7.0);float rim=exp(-pow((r-0.65)*13.0,2.0));float v=haze*.6+rim*(.3+fil*.5);ALBEDO=mix(vec3(.04,.42,1.0),vec3(.65,.95,1.0),haze);if(full_charge){ALBEDO=mix(ALBEDO,vec3(1.0,1.0,.25),rim);v+=rim*.8;}ALPHA=v*smoothstep(1.0,.82,r);}
"""
 var mat:=ShaderMaterial.new();mat.shader=s;material_override=mat
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func display(point:Vector3,radius:float,t:float):
 global_position=point;scale=Vector3.ONE*maxf(.001,radius);material_override.set_shader_parameter("age",t);show()
