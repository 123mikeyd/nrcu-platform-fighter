extends "res://scripts/weaver_stone_art.gd"


var backdrop_open=0.0
var rear_material: ShaderMaterial
var solid_deck: Node3D
# Mike 12-23: "the weaver level also needs a sky background". Dusk above the clouds, light breaking from behind Hermes'
# sun face. When he pulls the backdrop apart he now tears the sky itself, with the night behind it.
const SKY = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float tear = 0.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable; // r soft drift, g cumulus lumps; tiles
float hash(vec2 p){ p=fract(p*vec2(0.1031,0.1030)); p+=dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x); }
float lumps(vec2 p){ return texture(noise,p).g*0.60+texture(noise,p*2.7+0.31).g*0.27+texture(noise,p*6.9+0.77).g*0.13; }
float drift(vec2 p){ return texture(noise,p).r*0.65+texture(noise,p*2.9+0.4).r*0.35; }
float stars(vec2 w,float cell,float keep){
 vec2 g=w/cell; vec2 id=floor(g); vec2 f=fract(g)-0.5; float r=hash(id+17.0);
 vec2 o=(vec2(hash(id+3.0),hash(id+5.0))-0.5)*0.7;
 return step(keep,r)*smoothstep(0.10,0.0,length(f-o))*(0.65+0.35*sin(TIME*1.4+r*90.0)); }
// One bank of cumulus. Its outline is a row of rounded heaps; light from the sun face catches the tops.
vec4 bank(vec2 w,float base,float rise,float scale,float speed,vec3 lit,vec3 dark){
 float x=w.x*scale+TIME*speed+base*0.37;
 float big=texture(noise,vec2(x*0.45,base*0.13)).r;
 float mid=texture(noise,vec2(x*1.1,base*0.31+0.2)).g; float small=texture(noise,vec2(x*3.1,base*0.17+0.6)).g; float tiny=texture(noise,vec2(x*8.0,w.y*0.10+base)).g;
 float top=base+(big-0.45)*rise*2.6+(mid-0.5)*rise*1.5+(small-0.5)*rise*0.60+(tiny-0.5)*rise*0.22;
 float under=top-w.y;
 float a=smoothstep(-0.02,0.34,under);
 float body=lumps(vec2(x*1.15,w.y*scale*1.7+base*0.21));
 float crest=exp(-max(under,0.0)*0.62);
 float near=exp(-abs(w.x)*0.034);
 float k=(crest*(0.45+0.75*body)+0.20*smoothstep(0.42,0.75,body)*exp(-max(under,0.0)*0.22))*(0.38+0.62*near);
 return vec4(mix(dark,lit,clamp(k,0.0,1.0)),a); }
void fragment(){
 vec2 w=(UV-vec2(0.5))*vec2(80.0,-45.0)+vec2(0.0,5.0);
 float h=clamp((w.y+8.0)/30.0,0.0,1.0);
 vec3 col=mix(vec3(0.470,0.250,0.130),vec3(0.055,0.165,0.330),smoothstep(0.05,0.46,h));
 col=mix(col,vec3(0.008,0.034,0.125),smoothstep(0.36,1.0,h));
 col+=vec3(0.75,0.80,0.95)*(stars(w,0.9,0.86)*0.55+stars(w+40.0,2.3,0.80)*0.9)*smoothstep(0.42,0.9,h);
 // Light from behind the sun face
 vec2 s=(w-vec2(0.0,10.0)); float r=length(s*vec2(0.85,1.0)); float a=atan(s.y,s.x);
 float turn=a/6.2831853;
 float shafts=0.35+0.75*texture(noise,vec2(turn*2.0,TIME*0.004)).r+0.45*texture(noise,vec2(turn*5.0,0.5-TIME*0.003)).r;
 col+=vec3(0.640,0.390,0.130)*exp(-r*0.190)*shafts;
 col+=vec3(0.130,0.074,0.030)*exp(-r*0.070);
 // High thin cloud, then three banks rolling below the marble
 float veil=drift(vec2(w.x*0.009+TIME*0.0006,w.y*0.042)); col=mix(col,vec3(0.560,0.350,0.240),smoothstep(0.50,0.74,veil)*0.40*smoothstep(1.0,0.30,h));
 vec4 b=bank(w,3.4,2.5,0.0120,0.0005,vec3(0.720,0.450,0.260),vec3(0.150,0.170,0.260)); col=mix(col,b.rgb,b.a*0.80);
 b=bank(w,-0.6,2.2,0.0170,0.0010,vec3(0.690,0.400,0.235),vec3(0.085,0.110,0.200)); col=mix(col,b.rgb,b.a*0.92);
 b=bank(w,-4.6,1.9,0.0240,0.0018,vec3(0.400,0.250,0.200),vec3(0.036,0.058,0.130)); col=mix(col,b.rgb,b.a*0.96);
 b=bank(w,-8.4,1.6,0.0320,0.0028,vec3(0.170,0.130,0.150),vec3(0.014,0.028,0.076)); col=mix(col,b.rgb,b.a);
 col+=(hash(FRAGCOORD.xy)-0.5)*0.006;
 // Hermes pulls it open: two ragged gold lips and the night beyond
 float jag=0.20*sin(w.y*2.1)+0.10*sin(w.y*5.7);
 float opening=tear*1.9*(0.75+0.25*sin(clamp((25.0-w.y)/30.0,0.0,1.0)*3.14159));
 float boundary=abs(w.x+jag*min(tear,1.0))-opening;
 float inside=(1.0-smoothstep(-0.06,0.03,boundary))*step(0.0001,tear);
 vec3 night=vec3(0.001,0.003,0.010)+vec3(0.8,0.85,1.0)*(stars(w,0.55,0.80)*0.8+stars(w+9.0,1.4,0.70));
 col=mix(col,night,inside);
 col+=exp(-abs(boundary)*9.0)*min(tear,1.0)*vec3(0.62,0.40,0.15);
 ALBEDO=col;
}"""
static var sky_noise: ImageTexture
static func _sky_noise() -> ImageTexture:
 if sky_noise: return sky_noise
 var soft=FastNoiseLite.new(); soft.seed=7; soft.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH; soft.frequency=0.016; soft.fractal_octaves=4
 var lump=FastNoiseLite.new(); lump.seed=21; lump.noise_type=FastNoiseLite.TYPE_CELLULAR; lump.frequency=0.030
 lump.cellular_return_type=FastNoiseLite.RETURN_DISTANCE; lump.fractal_type=FastNoiseLite.FRACTAL_FBM; lump.fractal_octaves=3
 var a=soft.get_seamless_image(256,256); var b=lump.get_seamless_image(256,256,true)
 a.convert(Image.FORMAT_L8); b.convert(Image.FORMAT_L8)
 var ra=a.get_data(); var rb=b.get_data(); var data=PackedByteArray(); data.resize(256*256*2)
 for i in 256*256: data[i*2]=ra[i]; data[i*2+1]=rb[i]
 var both=Image.create_from_data(256,256,false,Image.FORMAT_RG8,data); both.generate_mipmaps()
 sky_noise=ImageTexture.create_from_image(both)
 return sky_noise
func background():
 super.background()
 for child in get_children():
  if not (child is MeshInstance3D and child.mesh is QuadMesh): continue
  if child.position.z==-12:
   child.name="ScenicBackdropTear_NoCollision"
   rear_material=ShaderMaterial.new()
   var sh=Shader.new(); sh.code=SKY
   rear_material.shader=sh
   rear_material.set_shader_parameter("noise",_sky_noise())
   child.material_override=rear_material
   child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  elif child.position.z==-10:
   remove_child(child); child.queue_free() # 95 separate star nodes; the sky draws its own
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

