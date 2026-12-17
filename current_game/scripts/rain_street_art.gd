extends Node3D
# Rain Street art (decorative only), copied from Studio_Projects/Street_Brawl_Sustained_Crowd_v003/game/refinement_v008/rain_street.gd
# with asset paths repointed. Collision, actors and camera are owned by rain_street_match_stage.gd / main.gd.
var clock := 0.0
var canal_material: ShaderMaterial
const CANAL_Y := -11.0
var rain_material: ShaderMaterial
var wet: ShaderMaterial
var impact_material: ShaderMaterial
var batches: Dictionary = {}
var stone: Material
var concrete: Material
var iron: Material
var soil: Material
func mat(c: Color, rough := 0.7, glow := 0.0):
    var m := StandardMaterial3D.new()
    m.albedo_color=c; m.roughness=rough
    if glow>0:
        m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=glow
    return m
func box(p: Vector3,s: Vector3,m: Material,rotation := Vector3.ZERO):
    if not batches.has(m):batches[m]=[]
    batches[m].append(Transform3D(Basis.from_euler(rotation).scaled(s),p))
func flush_boxes():
    for m in batches:
        var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
        var cube:=BoxMesh.new();cube.size=Vector3.ONE;cube.material=m;mm.mesh=cube
        mm.instance_count=batches[m].size()
        for i in mm.instance_count:mm.set_instance_transform(i,batches[m][i])
        var n:=MultiMeshInstance3D.new();n.multimesh=mm;add_child(n)
    batches.clear()
func masonry(c: Color,brick: bool):
    return sourced("Bricks059" if brick else "Concrete034",c,Vector2(1.05,1.05) if brick else Vector2(1.1,0.55))
func sourced(id: String,tint: Color,meters: Vector2,metal := false):
    var sh:=Shader.new();sh.code="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
varying vec3 wn;
uniform sampler2D color_map:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rough_map:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normal_map:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 tint:source_color;
uniform vec2 meters=vec2(1.0);
uniform bool metallic=false;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;wn=normalize(mat3(MODEL_MATRIX)*NORMAL);}
void fragment(){
 vec3 w=pow(abs(wn),vec3(8.0));w/=max(w.x+w.y+w.z,0.001);
 vec2 a=vec2(p.z,-p.y)/meters;vec2 b=p.xz/meters;vec2 c=vec2(p.x,-p.y)/meters;
 vec3 col=texture(color_map,a).rgb*w.x+texture(color_map,b).rgb*w.y+texture(color_map,c).rgb*w.z;
 float r=texture(rough_map,a).r*w.x+texture(rough_map,b).r*w.y+texture(rough_map,c).r*w.z;
 vec3 na=texture(normal_map,a).rgb*2.0-1.0;
 vec3 nb=texture(normal_map,b).rgb*2.0-1.0;
 vec3 nc=texture(normal_map,c).rgb*2.0-1.0;
 vec3 mapped=normalize(vec3(na.z*sign(wn.x),-na.y,na.x)*w.x+vec3(nb.x,nb.z*sign(wn.y),nb.y)*w.y+vec3(nc.x,-nc.y,nc.z*sign(wn.z))*w.z);
 NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(mix(wn,mapped,0.32)));
 float streak=1.0;
 col*=streak;
 float depth=smoothstep(-2.0,0.0,p.y);
 ALBEDO=col*tint.rgb*mix(0.09,1.0,depth);ROUGHNESS=clamp(r*0.83,0.38,0.95);METALLIC=metallic?0.65:0.0;SPECULAR=0.3;
}
"""
    var m:=ShaderMaterial.new();m.shader=sh
    m.set_shader_parameter("color_map",load("res://assets/stages/rain_street/textures/"+id+"_1K-JPG_Color.jpg"))
    m.set_shader_parameter("rough_map",load("res://assets/stages/rain_street/textures/"+id+"_1K-JPG_Roughness.jpg"))
    m.set_shader_parameter("normal_map",load("res://assets/stages/rain_street/textures/"+id+"_1K-JPG_NormalGL.jpg"))
    m.set_shader_parameter("tint",tint);m.set_shader_parameter("meters",meters);m.set_shader_parameter("metallic",metal)
    return m
func pipe(a: Vector3,b: Vector3,r: float,m: Material):
    var n:=MeshInstance3D.new();var mesh:=CylinderMesh.new();mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=a.distance_to(b);mesh.radial_segments=10;n.mesh=mesh;n.material_override=m;add_child(n);n.position=(a+b)*0.5
    if absf((b-a).normalized().dot(Vector3.UP))<0.999:n.look_at(b,Vector3.UP);n.rotate_object_local(Vector3.RIGHT,PI/2)
func triangles(points: PackedVector3Array,m: Material,tag: String):
    var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for p in points:st.add_vertex(p)
    st.generate_normals();var n:=MeshInstance3D.new();n.name=tag;n.mesh=st.commit();n.material_override=m;add_child(n);return n
func _ready():
    var world:=WorldEnvironment.new();var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR;env.background_color=Color(0.012,0.023,0.032)
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color(0.36,0.49,0.62);env.ambient_light_energy=0.78
    env.fog_enabled=true;env.fog_light_color=Color(0.038,0.067,0.085);env.fog_density=0.0045
    world.environment=env;add_child(world)
    var bounce:=DirectionalLight3D.new();bounce.rotation_degrees=Vector3(-22,18,0);bounce.light_color=Color(0.48,0.57,0.64);bounce.light_energy=0.48;bounce.light_cull_mask=1;add_child(bounce)
    var moon:=DirectionalLight3D.new();moon.rotation_degrees=Vector3(-48,-24,0);moon.light_color=Color(0.48,0.65,0.85);moon.light_energy=0.9;moon.shadow_enabled=true;moon.light_cull_mask=1;add_child(moon)
    var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-28,-20,0);key.light_color=Color(0.72,0.83,1);key.light_energy=1.55;key.light_cull_mask=2;add_child(key)
    var rim:=DirectionalLight3D.new();rim.rotation_degrees=Vector3(-25,155,0);rim.light_color=Color(0.42,0.7,0.85);rim.light_energy=3.4;rim.light_cull_mask=2;add_child(rim)
    var front:=DirectionalLight3D.new();front.rotation_degrees=Vector3(-8,0,0);front.light_color=Color(0.88,0.88,0.86);front.light_energy=1.85;front.light_cull_mask=2;add_child(front)
    var low_fill:=OmniLight3D.new();low_fill.position=Vector3(2,1.8,5);low_fill.light_color=Color(0.66,0.76,0.82);low_fill.light_energy=5.0;low_fill.omni_range=22;low_fill.light_cull_mask=2;add_child(low_fill)
    var shader:=Shader.new();shader.code="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
uniform float clock=0.0;
uniform sampler2D asphalt_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt_rough:filter_linear_mipmap_anisotropic,repeat_enable;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 float grain=hash(floor(wp.xz*150.0));
 float puddle=smoothstep(0.40,0.68,noise(wp.xz*0.55)+noise(wp.xz*2.8)*0.20);
 float seam=smoothstep(0.012,0.045,abs(sin(wp.x*0.72+noise(wp.xz*2.0)*0.18)));
 vec3 base=mix(vec3(0.095,0.112,0.12)*(0.80+grain*0.35),vec3(0.073,0.091,0.10),puddle);
 ALBEDO=texture(asphalt_color,wp.xz/2.5).rgb*vec3(0.37,0.43,0.47)*mix(0.65,1.0,seam);ROUGHNESS=mix(texture(asphalt_rough,wp.xz/2.5).r*0.85,0.23,puddle);METALLIC=0.02*puddle;SPECULAR=0.36;
 // Art-directed broken light footprints, NOT rendered reflections of scene objects.
 float breakup=smoothstep(0.28,0.8,noise(vec2(wp.x*13.0,wp.z*5.0)));
 float sidepool=exp(-pow((abs(wp.x)-11.0)*0.7,2.0));
 float centerpool=exp(-pow((wp.x+1.7)*0.5,2.0));
 float bands=0.45+0.55*pow(abs(sin(wp.z*8.0+noise(wp.xz*3.0)*4.0)),4.0);
 vec3 sheen=vec3(0.10,0.19,0.22)*centerpool+vec3(0.25,0.16,0.075)*sidepool;
 // Paired practical footprints follow the existing lamp positions (-390 + 14n).
 float lampz=mod(wp.z+390.0+7.0,14.0)-7.0;
 float footprint=exp(-pow((abs(wp.x)-11.8)/2.8,2.0)-pow(lampz/3.6,2.0));
 footprint*=smoothstep(-17.0,-23.0,wp.z);
 float nearpool=exp(-pow((wp.x-5.0)/3.2,2.0)-pow((wp.z+0.8)/5.5,2.0));
 EMISSION=sheen*puddle*breakup*bands*0.70+vec3(0.23,0.36,0.39)*(footprint+nearpool*0.32)*(0.14+0.86*puddle)*breakup*bands;
 ALBEDO+=vec3(0.045,0.067,0.072)*footprint;
 // Rain-dimple normals are driven by the stage's pausable clock, never global TIME.
 vec2 cell=floor(wp.xz*1.8);vec2 local=fract(wp.xz*1.8)-0.5;
 float phase=fract(clock*0.75+hash(cell));float d=length(local);
 float ring=sin((d-phase*0.68)*55.0)*exp(-abs(d-phase*0.68)*55.0)*(1.0-phase);
 // Tangent normal maps are deliberately omitted on the generated world-space road mesh.

}
"""
    wet=ShaderMaterial.new();wet.shader=shader
    wet.set_shader_parameter("asphalt_color",load("res://assets/stages/rain_street/textures/Asphalt033_1K-JPG_Color.jpg"))
    wet.set_shader_parameter("asphalt_rough",load("res://assets/stages/rain_street/textures/Asphalt033_1K-JPG_Roughness.jpg"))
    stone=masonry(Color(0.25,0.28,0.28),false);concrete=masonry(Color(0.15,0.17,0.18),false);iron=sourced("Metal046B",Color(0.55,0.62,0.65),Vector2(1,1),true);soil=masonry(Color(0.20,0.18,0.145),false)
    # A connected street recedes behind the playable cut. No scenery collision.
    box(Vector3(0,-0.16,-201.25),Vector3(30,0.22,397.5),wet)
    build_city()
    # Open floating street: no excavation bank, bed or concealment plane.
    build_road_connection()
    var paint=mat(Color(0.25,0.29,0.28),0.65)
    for z in range(-392,-4,7):box(Vector3(0,-0.035,z),Vector3(0.11,0.014,2.7),paint)
    # Same longitudinal lane paint continues onto the broken road end.
    box(Vector3(0,0.014,-0.65),Vector3(0.11,0.014,2.7),paint)
    for side in [-1,1]:
        var y:float=0.35 if side<0 else 0.65
        box(Vector3(side*10.8,y+0.012,-0.75),Vector3(0.09,0.014,3.48),paint)
        box(Vector3(side*11.65,y+0.055,-1.78),Vector3(0.20,0.11,1.35),stone)
    for x in [-10.2,10.3]:
        for j in 8:box(Vector3(x+j*0.09,0.37 if x<0 else 0.67,0.5),Vector3(0.04,0.018,0.65),iron)
    for x in range(-11,-7):box(Vector3(x,0.362,0.65),Vector3(0.028,0.012,1.0),iron)
    build_urban_accents()
    # Near storefronts face along the avenue, never across it.
    build_canal()
    flush_boxes();build_rain();build_impacts()
func build_city():
    var walls=[masonry(Color(0.36,0.39,0.39),false),masonry(Color(0.52,0.43,0.37),true),masonry(Color(0.25,0.31,0.33),false),masonry(Color(0.44,0.42,0.37),false)]
    var recess=mat(Color(0.016,0.027,0.032),0.36)
    var glass=[mat(Color(0.035,0.063,0.075),0.23),mat(Color(0.15,0.22,0.24),0.3,0.32),mat(Color(0.30,0.255,0.17),0.38,0.45)]
    var lampmat=mat(Color(0.64,0.76,0.79),0.3,2.0)
    for side in [-1,1]:
        # The trench crosses the sidewalks too: no apparent landing beside fall-death edges.
        box(Vector3(side*15.2,0.06,-202),Vector3(3.4,0.3,396),stone)
        for z in range(-400,-4,2):
            if z> -4 and z<5:continue
            box(Vector3(side*15.2,0.217,z),Vector3(3.35,0.014,0.025),iron)
        box(Vector3(side*13.5,0.18,-202),Vector3(0.18,0.24,396),stone)
        var z:float=32.0
        var first_retained:=true
        for k in 35:
            var width:float=[11.5,14.0,9.5,12.0][(k+(1 if side>0 else 0))%4]
            # Remove only near bays; distant architecture retains exact original placement.
            if z> -24.0:
                z-=width+0.6
                continue
            var h:float=[24.0,33.0,21.0,29.0,38.0][(k+(2 if side>0 else 0))%5]
            var face:float=16.8+([0.0,0.35,0.0,0.7][k%4])
            var style:int=(k+(1 if side>0 else 0))%4
            var center_z:float=z-width/2.0
            var wall:Material=walls[(k+(1 if side>0 else 0))%4]
            # Solid core starts behind deeply recessed glazing, not on its face.
            box(Vector3(side*(face+4.5),h/2.0,center_z),Vector3(8.2,h,width-0.22),wall)
            if first_retained:
                # Finish the newly exposed row ends without moving distant buildings.
                for row in range(1,int((h-2.0)/3.2)):
                    var ey:float=4.8+(row-1)*3.2
                    if ey+2.2>h:continue
                    for col in 3:
                        var ex:float=side*(face+1.8+col*2.6)
                        box(Vector3(ex,ey+0.9,z-0.02),Vector3(1.75,2.25,0.16),recess)
                        box(Vector3(ex,ey+0.9,z+0.07),Vector3(1.40,1.95,0.06),glass[1 if (row+col)%7==0 else 0])
                        box(Vector3(ex,ey-0.20,z+0.12),Vector3(2.0,0.18,0.40),stone)
                        box(Vector3(ex,ey+2.05,z+0.06),Vector3(1.95,0.17,0.28),stone)
                        box(Vector3(ex,ey+0.9,z+0.13),Vector3(0.06,1.95,0.08),iron)
                    box(Vector3(side*(face+4.5),ey-0.55,z+0.02),Vector3(8.2,0.15,0.18),stone)
                for col in 3:
                    var ex:float=side*(face+1.8+col*2.6)
                    box(Vector3(ex,1.9,z+0.02),Vector3(1.7,2.9,0.15),recess)
                    box(Vector3(ex,1.9,z+0.12),Vector3(1.35,2.5,0.08),glass[0])
                    for dx in [-0.92,0.92]:box(Vector3(ex+dx,1.9,z+0.16),Vector3(0.18,3.2,0.32),stone)
                first_retained=false
            for y in [0.55,3.9,h-0.4,h]:box(Vector3(side*(face+3.9),y,center_z),Vector3(9.6,0.24 if y<h else 0.40,width+0.2),stone)
            var bays:int=int(width/(3.8 if style==2 else 2.8))
            var spacing:float=(width-0.8)/bays
            # Ground storefronts: portal jambs / recessed glazed doors / masonry base.
            for j in bays:
                var bz:float=z-0.4-spacing*(j+0.5)
                box(Vector3(side*(face+0.22),1.85,bz),Vector3(0.12,2.9,spacing-0.45),recess)
                box(Vector3(side*(face-0.17),1.85,bz-spacing/2.0),Vector3(0.65,3.5,0.34),stone)
                box(Vector3(side*(face-0.13),3.3,bz),Vector3(0.55,0.38,spacing),wall)
                box(Vector3(side*(face+0.1),1.7,bz),Vector3(0.08,2.55,0.82),glass[0])
                for dz in [-0.44,0.44]:box(Vector3(side*(face-0.02),1.7,bz+dz),Vector3(0.1,2.7,0.065),iron)
                box(Vector3(side*(face-0.1),1.55,bz+0.29),Vector3(0.11,0.30,0.035),stone)
                box(Vector3(side*(face-0.08),0.31,bz),Vector3(0.6,0.16,spacing-0.35),stone)
            # Upper floors have actual shadowed reveals, mullions, sills and lintels.
            for floor_i in range(1,int((h-1)/(4.0 if style==2 else 3.2))):
                var y:float=4.8+(floor_i-1)*(4.0 if style==2 else 3.2)
                if y+2.5>h:continue
                box(Vector3(side*(face-0.1),y-0.22,center_z),Vector3(0.7,0.38,width),wall)
                for j in bays:
                    var bz:float=z-0.4-spacing*(j+0.5)
                    var win_w:float=2.0 if style==2 else 1.24
                    box(Vector3(side*(face-0.05),y+1.2,bz-spacing/2),Vector3(0.65,2.85,spacing-win_w),wall)
                    box(Vector3(side*(face+0.20),y+1.1,bz),Vector3(0.1,2.25,win_w),recess)
                    var g:int=0
                    if (floor_i*13+j*7+k*11+side*3)%17>12:g=1
                    if (floor_i*7+j+k*2)%23==0:g=2
                    box(Vector3(side*(face+0.12),y+1.1,bz),Vector3(0.09,1.95,win_w-0.22),glass[g])
                    box(Vector3(side*(face-0.10),y+0.05,bz),Vector3(0.55,0.14,win_w+0.21),stone)
                    box(Vector3(side*(face-0.04),y+2.2,bz),Vector3(0.44,0.18,win_w+0.16),stone)
                    box(Vector3(side*(face+0.02),y+1.1,bz),Vector3(0.1,1.95,0.055),iron)
                    box(Vector3(side*(face+0.02),y+1.65,bz),Vector3(0.1,0.045,win_w-0.19),iron)
                    if style==1:
                        # Masonry bow-window shell, front glass and paired chamfered wings.
                        box(Vector3(side*(face-0.65),y+1.0,bz),Vector3(0.12,1.85,1.1),glass[g])
                        for dz in [-0.72,0.72]:
                            box(Vector3(side*(face-0.35),y+1.0,bz+dz),Vector3(0.75,1.95,0.16),stone,Vector3(0,side*signf(dz)*0.5,0))
                        box(Vector3(side*(face-0.45),y-0.05,bz),Vector3(1.1,0.25,1.9),stone)
                    if style==3 and floor_i%2==0:
                        # Tall paired floors with projecting fluted vertical piers.
                        box(Vector3(side*(face-0.40),y+0.8,bz-spacing/2),Vector3(0.9,6.2,0.42),stone)
            if style==2:
                for j in bays:
                    arch(side*(face-0.45),2.5,z-0.4-spacing*(j+0.5),spacing*0.42,0.35,stone)
                for dy in [h-0.8,h-0.35,h+0.15]:box(Vector3(side*(face-0.35),dy,center_z),Vector3(1.4,0.22,width+0.5),stone)
            # Selective canvas canopies and corner pilasters break the floor-grid rhythm.
            if k%3==0:
                var canvas:Material=walls[1 if side<0 else 2]
                box(Vector3(side*(face-0.7),3.3,center_z),Vector3(1.8,0.12,width*0.65),canvas,Vector3(0,0,side*0.15))
                box(Vector3(side*(face-1.55),3.12,center_z),Vector3(0.10,0.28,width*0.65),canvas)
                for dz in [-width*0.30,width*0.30]:box(Vector3(side*(face-0.6),3.05,center_z+dz),Vector3(1.3,0.07,0.07),iron)
            if k%4==2:
                for dz in [-width/2+0.3,width/2-0.3]:
                    box(Vector3(side*(face-0.4),h/2,center_z+dz),Vector3(0.75,h,0.55),stone)
            # Distinct roof silhouettes and grounded, bracketed drain stacks.
            box(Vector3(side*(face+3.5),h+1.0,center_z+1.3),Vector3(4.0,2.0,width*0.38),wall)
            pipe(Vector3(side*(face-0.44),0.3,z-0.2),Vector3(side*(face-0.44),h,z-0.2),0.09,iron)
            for y in range(2,int(h),4):box(Vector3(side*(face-0.2),y,z-0.2),Vector3(0.65,0.08,0.3),iron)
            # A few iron fire-escape landings, visibly tied into their facade.
            if k%3==1:
                for y in [7.8,11.0,14.2]:
                    box(Vector3(side*(face-0.65),y,center_z),Vector3(1.25,0.12,3.3),iron)
                    box(Vector3(side*(face-1.22),y+0.9,center_z),Vector3(0.06,0.06,3.3),iron)
                    for dz in [-1.6,-0.8,0.0,0.8,1.6]:box(Vector3(side*(face-1.22),y+0.45,center_z+dz),Vector3(0.05,0.9,0.05),iron)
                    for dz in [-1.65,1.65]:box(Vector3(side*(face-0.65),y+0.9,center_z+dz),Vector3(1.2,0.06,0.06),iron)
                for dz in [-0.40,0.40]:box(Vector3(side*(face-0.95),10.9,center_z+dz),Vector3(0.06,6.4,0.06),iron)
                for y in range(17):box(Vector3(side*(face-0.95),7.8+y*0.4,center_z),Vector3(0.06,0.04,0.8),iron)
            z-=width+0.6
        for z_lamp in range(-390,-18,14):
            if z_lamp> -4 and z_lamp<5:continue
            var x:float=side*13.8
            pipe(Vector3(x,0.3,z_lamp),Vector3(x,5.7,z_lamp),0.075,iron)
            box(Vector3(x,0.5,z_lamp),Vector3(0.25,0.65,0.25),iron)
            box(Vector3(x-side*0.5,5.7,z_lamp),Vector3(1.0,0.1,0.12),iron)
            box(Vector3(x-side*0.9,5.66,z_lamp),Vector3(0.65,0.07,0.35),lampmat)
            var lamp:=OmniLight3D.new();lamp.position=Vector3(x-side,5.3,z_lamp);lamp.light_color=Color(0.55,0.72,0.78);lamp.light_energy=6.5;lamp.omni_range=12;lamp.light_cull_mask=1;add_child(lamp)
func street_lamp(p: Vector3,side: int,amber: bool):
    var col:=Color(1,0.63,0.31) if amber else Color(0.53,0.75,0.81)
    pipe(p,p+Vector3(0,6,0),0.07,iron)
    pipe(p+Vector3(0,6,0),p+Vector3(-side*1.3,6,0),0.06,iron)
    box(p+Vector3(-side*1.3,5.97,0),Vector3(0.65,0.10,0.45),mat(col,0.3,2))
    var l:=OmniLight3D.new();l.position=p+Vector3(-side*1.2,5.6,0);l.light_color=col;l.light_energy=5.5 if amber else 4.5;l.omni_range=13;l.light_cull_mask=1;add_child(l)
func build_road_connection():
    # Feather the original shoulder heights back into the avenue. Decorative only,
    # wholly behind z=-2.5; no new apparent floor beyond recovery edges at z=0.
    var xs=[-12.0,-7.0,-5.0,4.0,7.0,12.0]
    var ys=[0.35,0.35,0.0,0.0,0.65,0.65]
    var pts:=PackedVector3Array()
    for i in 5:
        var a:=Vector3(xs[i],-0.045,-18)
        var b:=Vector3(xs[i+1],-0.045,-18)
        var c:=Vector3(xs[i+1],ys[i+1],-2.5)
        var d:=Vector3(xs[i],ys[i],-2.5)
        pts.append_array(PackedVector3Array([a,c,b,a,d,c]))
    triangles(pts,wet,"RoadShoulderConnection")
    var paint=mat(Color(0.25,0.29,0.28),0.65)
    for side in [-1,1]:
        var x:float=side*10.8
        var y:float=0.35 if side<0 else 0.65
        triangles(PackedVector3Array([Vector3(x-0.045,-0.032,-18),Vector3(x+0.045,y+0.012,-2.5),Vector3(x+0.045,-0.032,-18),Vector3(x-0.045,-0.032,-18),Vector3(x-0.045,y+0.012,-2.5),Vector3(x+0.045,y+0.012,-2.5)]),paint,"ContinuousShoulderPaint")
        box(Vector3(x,-0.034,-209),Vector3(0.09,0.014,382),paint)
func dress_surface(x1: float,x2: float,y1: float,y2: float):
    # Render-only road skin, exact original top and edge coordinates.
    var top:=PackedVector3Array([Vector3(x1,y1,-2.5),Vector3(x1,y1,1),Vector3(x2,y2,1),Vector3(x1,y1,-2.5),Vector3(x2,y2,1),Vector3(x2,y2,-2.5)])
    triangles(top,wet,"AcceptedStreetTop")
    var rng:=RandomNumberGenerator.new();rng.seed=int((x1+15)*817)
    var n:int=int(ceil((x2-x1)/0.42));var rock:=PackedVector3Array()
    var prev_bottom:float=y1-0.32
    for i in n:
        var a:float=lerpf(x1,x2,float(i)/n);var b:float=lerpf(x1,x2,float(i+1)/n)
        var ya:float=lerpf(y1,y2,float(i)/n);var yb:float=lerpf(y1,y2,float(i+1)/n)
        var bottom:float=yb-rng.randf_range(0.22,0.46)
        var v1:=Vector3(a,ya-0.10,1);var v2:=Vector3(b,yb-0.10,1)
        var v3:=Vector3(b,bottom,0.68);var v4:=Vector3(a,prev_bottom,0.68)
        rock.append_array(PackedVector3Array([v1,v3,v2,v1,v4,v3]))
        prev_bottom=bottom
        box(Vector3((a+b)/2,(ya+yb)/2-0.05,0.97),Vector3(b-a+0.004,0.10,0.08),wet)
    var fracture=concrete.duplicate();fracture.set_shader_parameter("tint",Color(0.45,0.46,0.43))
    triangles(rock,fracture,"BrokenAggregateFascia")
    for j in int((x2-x1)*2):
        var xx:float=x1+(j+0.5)*0.5
        var yy:float=lerpf(y1,y2,(xx-x1)/(x2-x1))-0.19-rng.randf()*0.3
        box(Vector3(xx,yy,1.005),Vector3(rng.randf_range(0.16,0.43),0.025,0.012),iron,Vector3(0,0,rng.randf_range(-0.20,0.20)))
    # Thin fractured side cap; native ledge-catch volume remains untouched.
    if x1==-12 or x2==12:
        var x:float=x1 if x1==-12 else x2;var y:float=y1 if x1==-12 else y2
        var e:=PackedVector3Array([Vector3(x,y,-2.5),Vector3(x,y,1),Vector3(x,y-0.65,0.5),Vector3(x,y,-2.5),Vector3(x,y-0.65,0.5),Vector3(x,y-0.48,-2.5)])
        var edge_material=concrete.duplicate();edge_material.set_shader_parameter("tint",Color(0.32,0.34,0.33))
        # Winding must be visible from either recovery side.
        triangles(e,edge_material,"RecoveryEdgeFracture")
    flush_boxes()
func build_rain():
    var shader:=Shader.new();shader.code="""
shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
uniform float clock=0.0;
varying float rain_depth;
void vertex(){rain_depth=-(MODEL_MATRIX*vec4(VERTEX,1.0)).z;VERTEX.y+=mod(INSTANCE_CUSTOM.y-clock*18.0,28.0)-14.0;VERTEX.x+=sin(INSTANCE_CUSTOM.x)*0.1;}
void fragment(){ALBEDO=vec3(0.52,0.68,0.77);ALPHA=mix(0.22,0.07,smoothstep(10.0,150.0,rain_depth));}
"""
    rain_material=ShaderMaterial.new();rain_material.shader=shader
    var mesh:=QuadMesh.new();mesh.size=Vector2(0.014,0.42);mesh.material=rain_material
    var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=mesh;mm.instance_count=3400
    var rng:=RandomNumberGenerator.new();rng.seed=5281
    for i in mm.instance_count:
        mm.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(0,0,-0.08)),Vector3(rng.randf_range(-36,36),7,(rng.randf_range(-150,-40) if i%3==0 else rng.randf_range(-45,6)))))
        mm.set_instance_custom_data(i,Color(rng.randf()*6.28,rng.randf()*28,0,1))
    var n:=MultiMeshInstance3D.new();n.name="RainStreaks";n.multimesh=mm;n.custom_aabb=AABB(Vector3(-40,-10,-160),Vector3(80,45,170));n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n)
func _process(delta):
    if not is_visible_in_tree():return
    clock+=delta
    canal_material.set_shader_parameter("clock",clock)
    rain_material.set_shader_parameter("clock",clock)
    wet.set_shader_parameter("clock",clock)
    impact_material.set_shader_parameter("clock",clock)

func arch(x: float,y: float,z: float,r: float,thick: float,m: Material):
    for i in 12:
        var a:float=PI*(i+0.5)/12.0
        box(Vector3(x,y+sin(a)*r,z+cos(a)*r),Vector3(0.55,thick,r*PI/12.0+0.03),m,Vector3(-a-PI/2,0,0))
    for dz in [-r,r]:box(Vector3(x,y/2,z+dz),Vector3(0.55,y,thick),m)
func build_urban_accents():
    # Foreground civic arcade on the right, warm deep shops on the left.
    var limestone=masonry(Color(0.32,0.32,0.28),false)
    var bronze=mat(Color(0.18,0.125,0.07),0.3)
    var shop=mat(Color(0.18,0.125,0.065),0.48,0.38)
    var darkglass=mat(Color(0.018,0.038,0.046),0.2)
    var amber=mat(Color(0.68,0.43,0.20),0.3,1.4)
    for z in [-36.0,-41.0,-46.0,-51.0]:
        arch(16.0,3.0,z,2.0,0.40,limestone)
        box(Vector3(16.6,2.2,z),Vector3(0.10,3.6,3.5),shop)
        for dz in [-1.75,0.0,1.75]:box(Vector3(15.95,1.9,z+dz),Vector3(0.15,3.6,0.08),bronze)
        box(Vector3(15.9,3.0,z),Vector3(0.15,0.08,3.6),bronze)
        box(Vector3(15.8,0.5,z),Vector3(0.4,0.8,3.6),limestone)
        box(Vector3(15.65,2.8,z+2.2),Vector3(0.35,0.38,0.30),amber)
        var l:=OmniLight3D.new();l.position=Vector3(14.3,2.8,z);l.light_color=Color(1,0.64,0.33);l.light_energy=1.8;l.omni_range=6;l.light_cull_mask=1;add_child(l)
    # A restrained continuous entablature belongs to the arcade, not the entire street.
    box(Vector3(16.0,5.35,-43.5),Vector3(0.9,0.40,20.5),limestone)
    for z in [-36.0,-42.5,-49.0]:
        box(Vector3(-16.2,2.0,z),Vector3(0.15,3.2,4.8),darkglass)
        box(Vector3(-16.1,1.8,z),Vector3(0.10,2.7,3.9),shop)
        for dz in [-2.0,0.0,2.0]:box(Vector3(-15.95,1.8,z+dz),Vector3(0.20,3.2,0.12),iron)
        # Glazing transoms and uneven dark interior partitions, not luminous flat doors.
        box(Vector3(-15.94,2.6,z),Vector3(0.12,0.075,4.0),bronze)
        box(Vector3(-15.94,0.52,z),Vector3(0.12,0.66,4.0),iron)
        box(Vector3(-16.0,1.5,z+0.7),Vector3(0.12,1.9,0.60),darkglass)
        for j in 4:box(Vector3(-16.0,0.95+j*0.36,z-1.0),Vector3(0.12,0.06,1.6),bronze)
        box(Vector3(-15.4,3.65,z),Vector3(2.0,0.14,5.2),iron,Vector3(0,0,-0.12))
        box(Vector3(-14.45,3.45,z),Vector3(0.10,0.20,5.2),bronze)
        box(Vector3(-15.1,3.35,z),Vector3(0.12,0.06,4.0),amber)
        var l:=OmniLight3D.new();l.position=Vector3(-14.7,2.7,z);l.light_color=Color(1,0.68,0.39);l.light_energy=2.1;l.omni_range=7;l.light_cull_mask=1;add_child(l)
func build_impacts():
    var sh:=Shader.new();sh.code="""
shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
uniform float clock=0.0;
varying float phase;
void vertex(){phase=fract(clock*0.9+INSTANCE_CUSTOM.r);}
void fragment(){
 float d=length(UV-0.5);float radius=phase*0.46;
 float ring=(1.0-smoothstep(0.010,0.026,abs(d-radius)))*(1.0-phase);
 ALBEDO=vec3(0.38,0.59,0.65);ALPHA=ring*0.30;
}
"""
    impact_material=ShaderMaterial.new();impact_material.shader=sh
    var mesh:=PlaneMesh.new();mesh.size=Vector2(0.48,0.48);mesh.material=impact_material
    var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=mesh;mm.instance_count=260
    var rng:=RandomNumberGenerator.new();rng.seed=75144
    for i in mm.instance_count:
        var x:float=rng.randf_range(-11.7,11.7);var z:float=rng.randf_range(-2.4,0.85) if i<100 else rng.randf_range(-35,-4.1)
        var y:float=-0.035
        if z> -2.5:
            if x< -7:y=0.35
            elif x< -5:y=lerpf(0.35,0.0,(x+7)/2)
            elif x<4:y=0.0
            elif x<7:y=lerpf(0.0,0.65,(x-4)/3)
            else:y=0.65
        elif z> -4:z=-4.1
        mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(x,y+0.018,z)))
        mm.set_instance_custom_data(i,Color(rng.randf(),0,0,1))
    var n:=MultiMeshInstance3D.new();n.name="RainImpacts";n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n)

# Decoration strictly below the native y=-8 blast plane. No body, ledge or swim logic.
func build_canal():
    canal_material=ShaderMaterial.new()
    canal_material.shader=load("res://assets/stages/rain_street/canal.gdshader")
    var mesh:=PlaneMesh.new();mesh.size=Vector2(360,600)
    var water:=MeshInstance3D.new();water.name="DecorativeCanalWater";water.mesh=mesh
    water.material_override=canal_material;water.position=Vector3(0,CANAL_Y,-180)
    water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;water.layers=1;add_child(water)
    # Far retaining walls remain below blast space, without a bright ledge lip.
    var wall_shader:=Shader.new();wall_shader.code="""
shader_type spatial;
render_mode unshaded;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 float fade=smoothstep(-16.0,-9.0,wp.y);
 float mortar=smoothstep(0.025,0.08,abs(sin(wp.y*2.4)));
 ALBEDO=vec3(0.014,0.020,0.022)*fade*mix(0.65,1.0,mortar);
}
"""
    var wm:=ShaderMaterial.new();wm.shader=wall_shader
    for side in [-1,1]:
        var wall:=MeshInstance3D.new();wall.name="DeepCanalWall"+str(side)
        var shape:=BoxMesh.new();shape.size=Vector3(2,8,600);wall.mesh=shape
        wall.position=Vector3(side*43.0,-13.0,-180);wall.material_override=wm
        wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(wall)
