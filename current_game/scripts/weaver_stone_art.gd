extends "res://scripts/weaver_gap_art.gd"


const LIVE_STONE_MOTION = true
const DUST_ORIGINS = [
 Vector3(-2.30563163757,5.95178031921,-1.42378628254),
 Vector3(-5.17968130112,6.12272644043,-1.86825323105),
 Vector3(-6.95764732361,8.74931716919,-1.31413209438),
 Vector3(-2.40886878967,5.85293388367,-1.43048799038),
 Vector3(-5.12994241714,6.26587486267,-1.46099078655),
 Vector3(-5.91961193085,9.10555458069,-1.06373560429),
 Vector3(2.42638587952,5.90984535217,-1.31431043148),
 Vector3(5.07891702652,6.06684303284,-1.89122152328),
 Vector3(7.02133369446,8.64560127258,-1.39501965046),
 Vector3(2.36504983902,5.96866035461,-1.38833236694),
 Vector3(5.23798036575,6.23709869385,-1.50532019138),
 Vector3(6.33614444733,9.00354957581,-1.55165815353),
 Vector3(-2.55868625641,5.31684875488,-1.39411079884),
 Vector3(-5.09880781174,3.5322599411,-1.58934533596),
 Vector3(-7.7161231041,3.20121574402,-0.455133408308),
 Vector3(-2.29119682312,4.24144744873,-1.2274800539),
 Vector3(-4.01369094849,1.98356056213,-1.18310368061),
 Vector3(-2.41849327087,3.51346588135,1.41406619549),
 Vector3(2.32835960388,4.07411003113,-1.30312800407),
 Vector3(4.07804918289,2.01214027405,-1.25485110283),
 Vector3(2.44258022308,3.3696937561,1.20809686184),
 Vector3(2.46917486191,5.18741798401,-1.32166671753),
 Vector3(5.01071739197,3.55760860443,-1.58402490616),
 Vector3(7.67658090591,3.20473003387,-0.469626754522),
 Vector3(-2.55868625641,5.31684875488,-1.39411079884),
 Vector3(-5.06045389175,3.44983386993,-1.65017998219),
 Vector3(-7.70162916183,3.2370595932,-0.503708660603),
 Vector3(2.46917486191,5.18741798401,-1.32166671753),
 Vector3(4.97315216064,3.47743797302,-1.64329886436),
 Vector3(7.66209316254,3.23927402496,-0.518479764462),
 Vector3(-2.47100067139,5.40571212769,-1.38232922554),
 Vector3(-5.39233970642,4.87263298035,-1.02795565128),
 Vector3(-7.67694664001,6.59153556824,-0.26029381156),
 Vector3(2.40426778793,5.26494598389,-1.30781066418),
 Vector3(5.38415145874,4.87812805176,-1.04136145115),
 Vector3(7.65055751801,6.57021522522,-0.296535819769),
 Vector3(-2.47100067139,5.40571212769,-1.38232922554),
 Vector3(-5.39233970642,4.87263298035,-1.02795565128),
 Vector3(-7.67694664001,6.59153556824,-0.26029381156),
 Vector3(2.40426778793,5.26494598389,-1.30781066418),
 Vector3(5.38415145874,4.87812805176,-1.04136145115),
 Vector3(7.65055751801,6.57021522522,-0.296535819769)
]
var motion_time=0.0
var motion_loss=0
var legacy_mode=false
var model_origin=Vector3.ZERO
func presentation_shift():
 return god.model.global_position-model_origin if is_instance_valid(god) else Vector3.ZERO
const LENGTH = 80.0
var prepared=false
var initial=[]
var events=[]
var puffs=[]
var wave_detach=0.0
var wave_collect=0.0
var lower_release=0.0
var peace=0.0
var prayer=0.0
var audit_time=0.0
var start_right=Vector3.ZERO
var start_lower=[]
var start_middle=[]
var middle_release=[0.0,0.0]
func _process(_delta): pass
func update_scene(t):
 if not prepared: super.update_scene(0.0)
 elif legacy_mode:
  super.update_scene(t)
  for p in puffs: p.visible=false
 else: sample_motion(motion_time)
func _ready():
 super._ready()
 set_process(false)
 model_origin=god.model.global_position
 for i in sk.get_bone_count(): initial.append(sk.get_bone_pose_rotation(i))
 start_right=hand_point("top_","R")
 for side in ["R","L"]:
  start_lower.append(hand_point("low_",side)); start_middle.append(hand_point("",side))
 for d in dust: d.visible=false

 god.body_mi.material_override.set_shader_parameter("tint",Color(0.70,0.63,0.58))   # warm stone: the yellow key and blue sky light turned the old grey-green tint khaki
 god.body_mi.material_override.set_shader_parameter("grain",0.22)
 god.body_mi.material_override.shader.code=god.body_mi.material_override.shader.code.replace("ROUGHNESS = 0.32 + 0.25*veins; SPECULAR = 0.6;","ROUGHNESS = 0.94; SPECULAR = 0.16;")
 god.body_mi.material_override.set_shader_parameter("vein",Color(0.20,0.14,0.10))
 for base in [[15.0,"top_","R"],[22.0,"top_","R"],[29.0,"top_","L"],[35.0,"top_","L"],[38.5,"","R"],[47.0,"low_","R"],[47.0,"low_","L"],[54.5,"","L"],[59.8,"","R"],[59.8,"","L"],[65.0,"","R"],[67.8,"","L"],[70.6,"","R"],[73.4,"","L"]]:
  for j in 3:
   events.append({"time":base[0]+j*0.65,"bone":base[1]+["upper_arm.","forearm.","hand."][j]+base[2],"origin":Vector3.ZERO})
 var gradient=Gradient.new()
 gradient.colors=PackedColorArray([Color(1,1,1,0.9),Color(1,1,1,0.0)])
 var soft_disc=GradientTexture2D.new(); soft_disc.gradient=gradient
 soft_disc.width=32; soft_disc.height=32; soft_disc.fill=GradientTexture2D.FILL_RADIAL
 soft_disc.fill_from=Vector2(0.5,0.5); soft_disc.fill_to=Vector2(0.5,1.0)
 for i in 144:
  var d=MeshInstance3D.new(); var m=QuadMesh.new(); m.size=Vector2.ONE*(0.32+0.05*(i%3))
  d.mesh=m; d.material_override=mat(Color(0.72,0.67,0.56,0.0),0.0,1.0)
  d.material_override.albedo_texture=soft_disc
  d.material_override.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
  d.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  d.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  d.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(d); puffs.append(d)
 prepared=true
 var owners=[2,2,3,3,4,5,5,6,7,7,7,7,7,7]
 for i in events.size():
  events[i].origin=DUST_ORIGINS[i]
  events[i].loss=owners[i/3]
 for i in 2:
  motion_loss=4 if i==0 else 6
  pose(40.2 if i==0 else 56.2)
  start_middle[i]=hand_point("","R" if i==0 else "L")
 motion_loss=0
 pose(0)
func heavy(a,b,t): return soft_ease(float(a),float(b),float(t))
func envelope(a,b,c,d,t): return heavy(a,b,t)*(1.0-heavy(c,d,t))
func joint(bn): return sk.global_transform*sk.get_bone_global_pose(sk.find_bone(bn)).origin
func aim_world(bn,direction,w):
 aim_bone(bn,sk.global_basis.inverse()*direction,w)
func solve_arm(prefix,side,target,pole,wu,wf):
 var un=prefix+"upper_arm."+side; var fn=prefix+"forearm."+side; var hn=prefix+"hand."+side
 sk.force_update_all_bone_transforms()
 var a=joint(un); var b=joint(fn); var c=joint(hn)
 var l1=a.distance_to(b); var l2=b.distance_to(c)
 var delta=target-a; var distance=clampf(delta.length(),absf(l1-l2)+0.01,l1+l2-0.01); var direction=delta.normalized()
 var x=(l1*l1-l2*l2+distance*distance)/(2*distance)
 var y=sqrt(maxf(0,l1*l1-x*x))
 var normal=(pole-direction*pole.dot(direction)).normalized()
 var elbow=a+direction*x+normal*y
 aim_world(un,elbow-a,wu)
 sk.force_update_all_bone_transforms()
 aim_world(fn,target-joint(fn),wf)
func dance_value(t,i,delay):
 var value=0.0
 for start in [65.0,70.6]:
  var offset=(2.8 if i==1 else 0.0)+delay
  value+=envelope(start+offset,start+1.65+offset,start+2.5+offset,start+4.6+offset,t)
 return value
func pose(t):
 audit_time=t
 for i in initial.size(): sk.set_bone_pose_rotation(i,initial[i])
 var bow=envelope(4.6,8.2,10.0,12.8,t)
 var vtime=t if motion_loss==3 else (39.0 if motion_loss>3 else 0.0)
 var middle_t=minf(t,38.5) if motion_loss<4 else t
 var head=sk.find_bone("spine.006")
 sk.set_bone_pose_rotation(head,initial[head]*Quaternion(Vector3.RIGHT,deg_to_rad(22)*bow))

 var wu=envelope(15,17.2,22,24.6,t)
 var we=envelope(15.65,18.1,22.65,25.25,t)
 var ww=envelope(16.3,18.6,23.3,25.9,t)
 aim_world("top_upper_arm.R",Vector3(-0.98,0.20,0.10),wu)
 aim_world("top_forearm.R",Vector3(-0.20,0.96,0.28),we)
 var rock=0.0
 rock+=0.46*envelope(18.6,19.65,20.0,21.1,t)
 rock-=0.40*envelope(21.15,22.2,22.55,23.6,t)
 orient_hand("top_hand.R",Vector3(0,0,1),Vector3(rock,1,0),ww)
 wave_detach=heavy(13,14.5,t); wave_collect=heavy(25.9,27.8,t)
 peace=envelope(29,32,35,38,vtime)
 aim_world("top_upper_arm.L",Vector3(0.98,0.18,0.10),envelope(29,31.2,35,37.6,vtime))
 aim_world("top_forearm.L",Vector3(0.35,0.94,0.1),envelope(29.65,32,35.65,38.2,vtime))
 orient_hand("top_hand.L",Vector3(0,0,1),Vector3(0,1,0),envelope(30.3,32.8,36.3,38.8,vtime))
 lower_release=heavy(44,45.6,t)
 prayer=heavy(47,53.8,t)
 for i in 2:
  var side="R" if i==0 else "L"; var s=-1.0 if i==0 else 1.0
  solve_arm("low_",side,Vector3(s*lerpf(1.7,0.90,heavy(50.8,53.8,t)),2.5,2.45)+presentation_shift(),Vector3(s,-0.7,0.1),heavy(47,50.8,t),heavy(47.65,51.8,t))
  orient_hand("low_hand."+side,Vector3(-s,0,0),Vector3(0,1,0),heavy(48.3,50.8,t))
  middle_release[i]=heavy(38.5 if i==0 else 54.5,40.2 if i==0 else 56.2,middle_t)
  var shrug=heavy(59.8,62.4,t)
  var elbow_weight=heavy(60.45,63.1,t)
  var wrist_weight=heavy(61.1,63.8,t)
  var onset=38.5 if i==0 else 54.5
  aim_world("upper_arm."+side,Vector3(s*0.85,-0.4,0.1),envelope(onset,onset+1.7,onset+2.4,onset+3.2,middle_t))
  aim_world("forearm."+side,Vector3(s*0.9,-0.15,0.35),envelope(onset+0.65,onset+2.2,onset+2.65,onset+3.35,middle_t))
  orient_hand("hand."+side,Vector3(0,0,1),Vector3(s,0,0),envelope(onset+1.3,onset+2.7,onset+2.8,onset+3.5,middle_t))
  var dance=dance_value(t,i,0)
  var elbow_dance=dance_value(t,i,0.65)
  var wrist_dance=dance_value(t,i,1.3)
  aim_world("upper_arm."+side,Vector3(s*0.98,-0.28+0.22*dance,0.18),shrug)
  aim_world("forearm."+side,Vector3(s*0.80,0.48+0.35*elbow_dance,0.35),elbow_weight)
  orient_hand("hand."+side,Vector3(0,wrist_dance* -0.65+1.0,wrist_dance*0.8),Vector3(s,0,0.1+0.6*wrist_dance),wrist_weight)
 for f in fingers:
  var closure=0.82; var spread=0.0
  if f.prefix=="top_" and f.name.ends_with(".R"): closure=0.82*(1.0-wave_detach+wave_collect)
  if f.prefix=="top_" and f.name.ends_with(".L"):
   closure=lerpf(0.82,0.0 if f.finger in ["f_index","f_middle"] else 1.0,peace)
   if f.joint==1: spread=(0.22 if f.finger=="f_index" else (-0.22 if f.finger=="f_middle" else 0.0))*peace
  if f.prefix=="low_": closure=0.86*(1.0-lower_release)
  if f.prefix=="": closure=0.82*(1.0-middle_release[0 if f.name.ends_with(".R") else 1])
  var delay={"f_pinky":0.0,"f_ring":0.07,"f_middle":0.14,"f_index":0.21,"thumb":0.36}[f.finger]
  var angle=[0,0.92,1.20,0.83][f.joint]*smoothstep(float(delay),1.0,closure)
  if f.finger=="thumb": angle*=0.72
  sk.set_bone_pose_rotation(f.id,f.rest*Quaternion(f.spread_axis,spread)*Quaternion(f.axis,angle))
 sk.force_update_all_bone_transforms()
func sample_motion(t):
 pose(t)
 gap=external_gap if external_gap>=0 else 2.35*heavy(45.6,49.8,t)
 for i in 2:
  var s=-1.0 if i==0 else 1.0
  decks[i].position=Vector3(s*(4+gap),0,0)
  var fall=side_fall[i]
  movers[i].position=Vector3(s*12.1,2.85-1.7*fall*fall,1)
  movers[i].visible=fall<4
 draw_strings(t)
 update_dust(t)
func draw_strings(t):
 rope.clear_surfaces(); routes.clear(); rope.surface_begin(Mesh.PRIMITIVE_TRIANGLES,thread_mat)
 for i in 2:
  var s=-1.0 if i==0 else 1.0; var side="R" if i==0 else "L"
  for n in 12:
   var u=float(n)/11; var offset=Vector3((u-0.5)*0.16,0,0)
   var h=hand_point("top_",side)+offset; var anchor=Vector3(s*(13+u*1.5),18,-3+u)
   if i==1 or t<13:
    routed("top_grip_"+side,h,anchor,0.08,0.014)
   elif t<15.7:
    var dt=maxf(0,t-13)
    routed("top_R_released",start_right+presentation_shift()+offset+Vector3(-dt*0.4,-dt*dt*1.2,0),anchor,0.08+dt*1.7,0.014*(1.0-heavy(14.5,15.7,t)))
   elif t>=25.9:
    var end=anchor.lerp(h,wave_collect)
    routed("top_R_fresh" if wave_collect<1 else "top_grip_R",end,anchor,0.5*(1-wave_collect)+0.08,0.014)
   var release_time=40.2 if i==0 else 56.2
   if t<release_time+2:
    var dt=maxf(0,t-release_time); var mh=hand_point("",side)+offset
    if dt>0: mh=start_middle[i]+presentation_shift()+offset+Vector3(0,-dt*dt*2,0)
    var target=Vector3(s*(20+u),18,-2)
    routed("middle_"+side,mh,target,0.08+dt,0.014*(1-heavy(release_time+1,release_time+2,t)))
    var rim=movers[i].position+Vector3(s*1.5,-0.09,-0.98+u*1.96)
    routed("side_"+side,rim,Vector3(s*(21+u*2),18-dt*10,1+u),0.08+dt,0.014*(1-heavy(release_time+1,release_time+2,t)))
   if t<47:
    var dt=maxf(0,t-45.6); var lh=hand_point("low_",side)+offset
    if dt>0: lh=start_lower[i]+presentation_shift()+offset+Vector3(s*dt*0.2,-2.8*dt*dt,0)
    routed("lower_grip" if dt==0 else "lower_released",lh,lh+Vector3(s*(2+u),-7,1+u),0.12,0.014*(1-heavy(45.6,47,t)))
 rope.surface_end()
func update_dust(t):
 for p in puffs: p.visible=false
 var slot=0
 for e in events:
  if e.loss!=motion_loss: continue
  var dt=t-e.time
  if dt<0 or dt>=1.35: continue
  for k in 8:
   var p=puffs[slot]; slot+=1; p.visible=true
   var angle=float(k)*2.399+float(events.find(e))*0.73
   var velocity=Vector3(cos(angle)*0.48,0.20+0.08*(k%3),0.72+sin(angle)*0.18)
   p.position=e.origin+presentation_shift()+velocity*dt+Vector3(0,-0.19*dt*dt,0)
   p.scale=Vector3.ONE*(0.65+dt*2.2)
   p.material_override.albedo_color.a=0.72*(1.0-dt/1.35)
func telemetry_row(t):
 var hands={}; var rotations={}; var points={}
 for pre in ["top_","","low_"]:
  for side in ["R","L"]:
   var bn=pre+"hand."+side; var p=hand_point(pre,side); hands[bn]=[p.x,p.y,p.z]
   for part in ["upper_arm.","forearm.","hand."]:
    bn=pre+part+side; var q=sk.get_bone_pose_rotation(sk.find_bone(bn)); rotations[bn]=[q.x,q.y,q.z,q.w]
    p=joint(bn); points[bn]=[p.x,p.y,p.z]
 var kinds={}
 for route in routes: kinds[route.kind]=kinds.get(route.kind,0)+1
 return {"t":t,"hands":hands,"joints":points,"rotations":rotations,"gap":gap,"movers_visible":[movers[0].visible,movers[1].visible],"middle_release":middle_release.duplicate(),"wave_detach":wave_detach,"wave_collect":wave_collect,"lower_release":lower_release,"prayer":prayer,"rope_counts":kinds,"dust_visible":puffs.filter(func(p):return p.visible).size()}
