extends MeshInstance3D
# A single planted shoe scuff. World-anchored; it never follows the fighter.
const LIFE := 0.29
var age := LIFE
var direction := 1.0
var wisps: Array[MeshInstance3D] = []
func _ready():
 name = "TakeoffDust"
 top_level = true
 visible = false
 var puff := SphereMesh.new(); puff.radial_segments=10; puff.rings=5
 for i in 7:
  var part := MeshInstance3D.new(); part.mesh=puff; part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var mat := StandardMaterial3D.new(); mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.albedo_color=Color('ddd5c9') if i%2==0 else Color('aa9e90');part.material_override=mat;add_child(part);wisps.append(part)
func burst(at:Vector3, face:float):
 global_position=at;direction=face;age=0.0;visible=true;advance(0.0)
func advance(dt:float):
 if not visible:return
 age+=dt
 var t:=clampf(age/LIFE,0,1)
 if t>=1:visible=false;return
 for i in wisps.size():
  var depth:=float(i)/6;var part:=wisps[i];var drift:=1.0-pow(1.0-t,2.2)
  part.position=Vector3(-direction*(0.04+0.20*depth+drift*(0.18+0.58*depth)),0.045+0.045*(i%3)+t*(0.07+depth*0.22),0.08*sin(i*2.3))
  var size:= (0.09+0.15*(1.0-depth))*(0.8+0.8*t);part.scale=Vector3(size*(1.8-depth*0.6),size*(0.42+0.39*t),size)
  var mat:StandardMaterial3D=part.material_override;var col:=mat.albedo_color;col.a=(0.78-0.18*depth)*(1.0-smoothstep(0.12,1,t));mat.albedo_color=col
