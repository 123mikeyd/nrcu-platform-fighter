extends Node3D
# Local +X runs screen-right; local Z runs toward the opening camera.
var stems=[]
var dust=[]
var sphere=SphereMesh.new()
var mats={}
var honey=OmniLight3D.new()
const SEEDS=[[-1.79,.28,.41],[-1.30,.51,.35],[-1.04,-.08,.55],[-.65,.68,.23],[.69,.73,.28],[1.16,-.15,.59],[1.41,.39,.37],[1.83,-.03,.55],[1.73,.82,.27],[-2.09,.48,.44],[-1.32,-.98,.54],[1.84,-.94,.56]]
func gem(parent,at,shape,tint,energy=0.0):
    if not mats.has(tint):
        var mat=StandardMaterial3D.new()
        mat.albedo_color=Color(tint)
        mat.roughness=.58
        mat.emission_enabled=true
        mat.emission=Color(tint)
        mat.emission_energy_multiplier=energy
        mats[tint]=mat
    var mesh=MeshInstance3D.new()
    mesh.layers=4
    mesh.mesh=sphere
    mesh.material_override=mats[tint]
    mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(mesh)
    mesh.position=at
    mesh.scale=shape
    return mesh

func _ready():
    sphere.radial_segments=12
    sphere.rings=6
    position=Vector3(4,-.048,0)
    rotation.y=-.36
    for i in SEEDS.size():
        var s=SEEDS[i]
        var stem=Node3D.new()
        add_child(stem)
        stem.position=Vector3(s[0],0,s[1]*.67)
        stems.append(stem)
        var h=s[2]
        gem(stem,Vector3.UP*h*.49,Vector3(.036,h*1.11,.036),"60b944",.48)
        for side in [-1,1]:
            var leaf=gem(stem,Vector3(.089*side,h*(.37+.09*side),0),Vector3(.24,.067,.1),"a2d93a" if side==1 else "4fb361",.51)
            leaf.rotation.z=side*.63
        var flower=Node3D.new()
        stem.add_child(flower)
        flower.name="Crown"
        flower.position.y=h
        flower.rotation=Vector3(-.55-.11*(i%3),-.24*sin(i),i*.41)
        for k in 8:
            var angle=TAU*k/8
            var tint=["fff5d8","ffc331","ff8572","fff4cb"][i%4]
            var petal=gem(flower,Vector3(cos(angle)*.113,sin(angle)*.113,-.018),Vector3(.172,.097,.084),tint,.52)
            petal.rotation.z=angle
        gem(flower,Vector3(0,0,.02),Vector3(.15,.15,.095),"f7760c",.78)
        for j in 6:
            gem(flower,Vector3(.044*cos(j*TAU/6),.044*sin(j*TAU/6),.06),Vector3.ONE*.025,"fff394",2.0)
    var falloff=Image.create(64,64,false,Image.FORMAT_RGBA8)
    for x in 64:
        for y in 64:
            var radius=Vector2(x-31.5,y-31.5).length()/31.5
            falloff.set_pixel(x,y,Color(1,.69,.16,pow(maxf(0.,1.-radius),3.0)*.68))
    var halo=StandardMaterial3D.new()
    halo.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    halo.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
    halo.billboard_keep_scale=true
    halo.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    halo.albedo_texture=ImageTexture.create_from_image(falloff)
    var quad=QuadMesh.new()
    quad.size=Vector2.ONE*.19
    for i in 65:
        var mote=Node3D.new()
        add_child(mote)
        dust.append(mote)
        gem(mote,Vector3.ZERO,Vector3.ONE*.018,"ffe287",3.)
        var glow=MeshInstance3D.new()
        glow.mesh=quad
        glow.material_override=halo
        glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mote.add_child(glow)
    var sun=DirectionalLight3D.new()
    sun.light_cull_mask=4
    sun.rotation_degrees=Vector3(-52,42,0)
    sun.light_color=Color("ffebbe")
    sun.light_energy=1.15
    add_child(sun)
    honey.name="Honey"
    honey.light_color=Color("ffbd54")
    honey.omni_range=4.3
    honey.light_cull_mask=3
    honey.light_energy=0
    add_child(honey)
    honey.position=Vector3(.1,1.85,1.46)
    sample_at(0.)

func sample_at(t):
    var fade=1.-smoothstep(6.41,7.45,t)
    var amount=smoothstep(3.20,3.97,t)*fade
    honey.light_energy=amount*.72
    for i in stems.size():
        var age=t-(3.31+.148*i)
        var stem=stems[i]
        var opened=smoothstep(.105,.475,age)
        var growth=smoothstep(0.,.36,age)*fade
        stem.visible=growth>.001
        stem.scale=Vector3.ONE*maxf(.001,growth)
        stem.rotation.z=.09*sin(t*3.1+i*2.86)
        var crown=stem.get_node("Crown")
        var size=.86+.15*sin(i*1.7)
        crown.scale=Vector3.ONE*maxf(.001,size*(opened+.14*sin(PI*opened)))
        for j in 8:
            var petal=crown.get_child(j)
            petal.rotation.y=-1.2*(1.-opened)
    for i in dust.size():
        var p=dust[i]
        var u=fposmod(i*.618+t*(.17+.04*sin(i*7)),1.)
        var x=sin(i*4.27)*2.16+.24*sin(u*6+i)
        p.position=Vector3(x,.21+2.66*u,.84*cos(i*2.53)-.14)
        var size=amount*sin(PI*u)*(.85+.35*cos(4*t+i))
        p.visible=size>.02
        p.scale=Vector3.ONE*maxf(.001,size)
