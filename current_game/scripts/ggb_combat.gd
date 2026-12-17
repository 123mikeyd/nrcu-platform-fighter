extends Node

const HURT=preload("res://scripts/body_hurtboxes.gd")
var actor
var view
var cues
var phase=""
var elapsed=0.0
var facing=1.0
var targets={}
var contacts=[]
var previous_center=Vector3.ZERO
var landing_origin=Vector3.ZERO
var ignored=[]
var landed=false
var gust
func committed():return phase in ["up","up_land","steel","steel_land","gust"]

func start_gust(aim):
 if phase in ["steel","steel_land"]:return
 cancel()
 if absf(aim.x)>.1:actor.facing=signf(aim.x)
 facing=actor.facing;phase="gust";elapsed=0
 gust.begin(facing)
 actor.attack_cooldown=.22;actor.last_move="WING GUST";actor.attack_flash_time=0
func reserve_air():return phase=="up"
func start_special(aim):
 if phase in ["steel","steel_land"]:
  if aim.y>.1:cancel();actor.last_move="NORMAL FORM"
  return
 if aim.y<-.1 and actor.recovery_spent:return
 cancel();facing=actor.facing;landed=false
 if aim.y>.1:
  phase="steel";actor.drop_committed=true;actor._ggb_impact_pending=false
  actor.velocity=Vector3(0,-24,0);actor.last_move="STEEL FORM"
  for other in actor.get_tree().get_nodes_in_group("fighters"):
   if other!=actor:actor.add_collision_exception_with(other);ignored.append(other)
 else:
  phase="up";actor.recovery_spent=true;actor.velocity=Vector3.ZERO
  actor.last_move="WING RISE / FLIP / DIVE"
  for other in actor.get_tree().get_nodes_in_group("fighters"):
   if other!=actor:actor.add_collision_exception_with(other);ignored.append(other)
 actor.attack_cooldown=.22;actor._update_move_visuals()
 previous_center=view.body_center_world()
func resistance():return .6 if phase in ["steel","steel_land"] and elapsed<3.0 else 1.0
func before_move(delta):
 if not committed():return
 if phase=="gust":gust.before_move(delta);return
 previous_center=view.body_center_world()
 if phase=="steel":actor.velocity=Vector3(0,-24,0)
 elif phase in ["up_land","steel_land"]:actor.velocity=Vector3(0,-1,0)
 elif phase=="up":
  if elapsed<.22:actor.velocity=Vector3.ZERO
  elif elapsed<1.05:
   var u=clampf((elapsed-.22)/.83,0,1)
   actor.velocity=Vector3(facing*.45/.83,3.25*PI/(2*.83)*cos(u*PI/2),0)
  elif elapsed<1.63:actor.velocity=Vector3(facing*.65/.58,0,0)
  else:actor.velocity=Vector3(facing*.75/.41,-minf(24,5+24*(elapsed-1.63)),0)

 if phase=="steel":
  var sphere=SphereShape3D.new();sphere.radius=.39
  var q=PhysicsShapeQueryParameters3D.new();q.shape=sphere;q.transform=Transform3D(Basis.IDENTITY,previous_center);q.motion=actor.velocity*delta;q.collision_mask=2;q.margin=0;q.exclude=[actor.get_rid()]
  var fractions=actor.get_world_3d().direct_space_state.cast_motion(q)
  var safe=fractions[0] if not fractions.is_empty() else 1.0
  swept_body(previous_center,previous_center+q.motion*safe,12.0,"activation")
func swept_body(a,b,damage,strike):
 var shape=CapsuleShape3D.new();shape.radius=.39;shape.height=a.distance_to(b)+.78
 var basis=Basis.IDENTITY if a.distance_squared_to(b)<.000001 else Basis(Quaternion(Vector3.UP,(b-a).normalized()))
 query(shape,(a+b)*.5,damage,4.0,strike,basis)
func special_tick(delta):
 elapsed+=delta;cues.hide_all()
 if phase=="gust":
  actor.attack_cooldown=maxf(actor.attack_cooldown,.05)
  if not gust.tick(delta):cancel()
  return
 if elapsed>=3.0 and phase in ["steel","steel_land"]:cancel();return
 if elapsed>=5.0 and phase=="up":cancel();return
 if phase=="up":
  var squash=1.0
  if elapsed<.22:squash=1-.18*sin(elapsed/.22*PI)
  elif elapsed<1.05:squash=1.06
  elif elapsed<1.63:
   var u=(elapsed-1.05)/.58
   view.rotation.z=-facing*TAU*smoothstep(0,1,u);squash=1-.20*sin(u*PI)
  else:
   view.rotation.z=0;squash=1.16
   swept_body(previous_center,view.body_center_world(),10.0,"activation")
  view.scale=Vector3(1/sqrt(squash),squash,1)*view.PRESENTATION_SCALE
  for i in view.wings.size():view.wings[i].rotation.z=(-1 if i==0 else 1)*(.38+.62*sin(elapsed*48))
  if elapsed>1.63 and actor.is_grounded():
   phase="up_land";elapsed=0;landing_origin=actor.global_position;actor.landing_lag=.38
 elif phase=="steel" and actor.is_grounded():
  phase="steel_land";landing_origin=actor.global_position;actor.landing_lag=.38
  var shape=BoxShape3D.new();shape.size=Vector3(2.2,.28,1.0)
  query(shape,landing_origin+Vector3(0,.14,0),12.0,4.0,"activation")
 if phase in ["up_land","steel_land"]:
  cues.ripple.visible=true
  var r=clampf(elapsed/.58,0,1) if phase=="up_land" else 1.0
  cues.ripple.global_position=landing_origin+Vector3(facing*.75*r if phase=="up_land" else 0,.03,0)
  cues.ripple.scale=Vector3(.55+1.20*r,1,.55+.35*r)
  if phase=="up_land":
   var squash=1-.32*sin(clampf(elapsed/.38,0,1)*PI)
   view.rotation.z=0;view.scale=Vector3(1/sqrt(squash),squash,1)*view.PRESENTATION_SCALE
   var shape=BoxShape3D.new();shape.size=Vector3(1.12*cues.ripple.scale.x,.18,1.12*cues.ripple.scale.z)
   query(shape,cues.ripple.global_position+Vector3(0,.09,0),6.0,2.4,"activation")
   if elapsed>=.58:cancel()
  else:cues.ripple.visible=actor.landing_lag>0
func _ready():
 actor=get_parent();view=actor.get_node("VisualRoot/GGBVisual")
 cues=preload("res://scripts/ggb_cues.gd").new();actor.add_child(cues)
 gust=preload("res://scripts/ggb_wing_gust.gd").new();gust.actor=actor;gust.view=view;add_child(gust)
const CHOMP_TIME = .68
const STING_TIME = .52
func start_basic(aim):
 cancel();phase="chomp" if absf(aim.x)<=.1 else "sting"
 if absf(aim.x)>.1:actor.facing=signf(aim.x)
 facing=actor.facing;actor.attack_cooldown=CHOMP_TIME if phase=="chomp" else STING_TIME
 actor.last_move="DOUBLE CHOMP" if phase=="chomp" else "SHORT STING"
 actor.attack_flash_time=0
func cancel():
 for other in ignored:
  if is_instance_valid(other):actor.remove_collision_exception_with(other)
 ignored.clear()
 if is_instance_valid(actor) and phase in ["steel","steel_land"]:
  actor.drop_committed=false;actor._ggb_impact_pending=false
  view.set_lead(false)
 if gust:gust.clear()
 phase="";elapsed=0;targets.clear()
 if is_instance_valid(cues):cues.hide_all()
 if is_instance_valid(view):
  view.scale=Vector3.ONE*view.PRESENTATION_SCALE;view.rotation.z=0;view.position=Vector3(0,view.NORMAL_HOVER,0)
func before_tick():
 if gust and actor.is_grounded():gust.on_ground()
 if not phase.is_empty() and (not actor.controls_enabled or actor.stocks<=0 or actor.hitstun>0 or actor.freeze_remaining>0 or actor.magic_locked() or (actor.tumble and actor.tumble.active) or (actor.revival and actor.revival.phase!="idle")):cancel()
func tick(delta):
 if phase.is_empty():return
 if committed():special_tick(delta);return
 elapsed+=delta
 if elapsed>=(CHOMP_TIME if phase=="chomp" else STING_TIME):cancel();return
 cues.hide_all()

 var center=actor.global_position+Vector3(0,.77,.30)
 if phase=="chomp":
  var bite=0 if elapsed<.26 else 1
  var clock=elapsed-.26*bite
  var reach=smoothstep(.025,.12,clock)*(1.0-smoothstep(.15,.25,clock))
  var recoil=sin(PI*smoothstep(.15,.26,clock))
  var stretch=(.20+.07*bite)*reach-.13*recoil
  view.scale=Vector3(1+stretch,1-.64*stretch,1)*view.PRESENTATION_SCALE
  view.position=Vector3(facing*stretch,view.NORMAL_HOVER-.12*stretch,0)
  if clock<.25:
   var gap=.49-.30*reach
   for j in 2:
    cues.jaws[j].visible=true
    cues.jaws[j].global_position=center+Vector3(facing*(.73+.17*reach),(1 if j==0 else -1)*gap,0)
   if clock>=.115 and clock<=.17:
    var point=center+Vector3(facing*.90,0,0)
    cues.spark.visible=true;cues.spark.global_position=point+Vector3(0,0,.15);cues.spark.scale=Vector3.ONE*.32
    var shape=BoxShape3D.new();shape.size=Vector3(.96,.14,.20)
    point.z=actor.global_position.z
    query(shape,point,4.0,1.4,str(bite))
 elif phase=="sting":
  var extension=smoothstep(.075,.21,elapsed)*(1.0-smoothstep(.24,.34,elapsed))
  var rebound=sin(PI*smoothstep(.25,.41,elapsed))
  var stretch=.34*extension-.17*rebound-.16*sin(PI*smoothstep(0,.11,elapsed))
  view.scale=Vector3(1+stretch,1-.62*stretch,1)*view.PRESENTATION_SCALE
  view.position=Vector3(facing*.85*stretch,view.NORMAL_HOVER-.1*stretch,0)
  if elapsed>=.075 and elapsed<.34:
   var point=center+Vector3(facing*lerpf(.58,1.22,extension),.06,0)
   cues.needle.visible=true;cues.needle.global_position=point;cues.needle.rotation.z=0 if facing>0 else PI
   if extension>.80:
    cues.spark.visible=true;cues.spark.global_position=point+Vector3(facing*.24,0,0);cues.spark.scale=Vector3.ONE*.28
   if extension>.5:
    var shape=BoxShape3D.new();shape.size=Vector3(.48,.09,.06)
    # Render the needle in front, but strike on the gameplay plane.
    point.z=actor.global_position.z
    query(shape,point,7.0,3.2,"sting")
func query(shape,point,damage,push,strike,basis=Basis.IDENTITY):
 var cv:Array=preload("res://scripts/ssb_clank.gd").shape_volume(shape,point,basis)
 preload("res://scripts/ssb_clank.gd").strike(actor,"ggb:"+str(phase)+":"+str(strike),cv[0],cv[1],cv[2],float(damage)) # SSB clank volume
 var ray=PhysicsRayQueryParameters3D.create(view.body_center_world(),point,2);ray.exclude=[actor.get_rid()]
 var space=actor.get_world_3d().direct_space_state
 if not space.intersect_ray(ray).is_empty():return
 var q=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(basis,point);q.collision_mask=7;q.margin=0
 HURT.prepare(actor,q)
 var hits=space.intersect_shape(q,64)
 for hit in hits:
  var target=HURT.resolve(hit.collider)
  if not actor.can_hit(target):continue
  var key=strike+":"+str(target.get_instance_id())
  if targets.has(key):continue
  targets[key]=true
  var witness=HURT.shape_contact(space,q,hit,hits)
  contacts.append({"phase":phase,"strike":strike,"target":target.character_id,"point":str(point),"time":elapsed,"damage":damage})
  HURT.deliver(target,damage,Vector3(facing,.3,0),push,witness,actor)
