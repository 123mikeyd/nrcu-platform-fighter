extends "res://newcomers/rig_poses.gd"
# Each arm is upper, lower, then the edge of the glove. Keep the coat below the hips.
const REST := [Vector3(-.12,-1,.35),Vector3(.5,-.84,.15),Vector3(.64,-.7,.1)]
const LOCK := [Vector3(.15,-.9,.36),Vector3(.63,.7,-.14),Vector3(.48,.8,0)]
const LENS := [Vector3(.62,-.75,.41),Vector3(-.23,.87,-.34),Vector3(-.13,.94,-.2)]
const LINE := [Vector3(.98,-.28,.2),Vector3(1,.16,-.2),Vector3(1,.2,0)]
const FALLING := [Vector3(.8,-.58,.2),Vector3(.9,-.46,-.12),Vector3(.7,-.68,0)]
const ARC := [Vector3(.75,.58,.25),Vector3(.26,1,-.22),Vector3(.1,1,0)]
const WING := [Vector3(-.83,-.5,.45),Vector3(-.98,.06,.18),Vector3(-1,.22,0)]
const FLARE := [Vector3(.16,-.46,.8),Vector3(.51,.53,.62),Vector3(.48,.62,.45)]
const REAR := [Vector3(-.88,-.33,.42),Vector3(-.82,-.5,.25),Vector3(-.92,-.3,.14)]
const TUCK := [Vector3(-.45,-.82,.31),Vector3(.92,.22,-.14),Vector3(1,0,0)]
const DROP := [Vector3(.34,-1,.25),Vector3(.12,-1,-.14),Vector3(0,-1,0)]
# Sword arm (his camera-side right) and the hand that steadies the hilt.
const GUARD := [Vector3(.28,-.9,.32),Vector3(.9,-.4,-.08),Vector3(.9,-.2,0)]
const STEADY := [Vector3(.35,-.88,.3),Vector3(.86,-.3,-.4),Vector3(.9,-.1,-.3)]
const HIGH := [Vector3(.12,.93,.34),Vector3(-.5,.84,.14),Vector3(-.6,.7,0)]
const CUT := [Vector3(.8,-.5,.25),Vector3(.95,-.3,.02),Vector3(1,-.2,0)]
const LOW := [Vector3(.2,-.95,.25),Vector3(.5,-.85,.1),Vector3(.5,-.8,0)]
const SKY := [Vector3(.55,.8,.25),Vector3(.3,.95,.1),Vector3(.2,1,0)]
const HILT := [Vector3(.3,-.85,-.22),Vector3(.55,-.4,-.72),Vector3(.3,-.3,-.9)]
const SWEEP_BACK := [Vector3(-.4,-.85,.36),Vector3(-.7,-.6,.4),Vector3(-.8,-.5,.3)]
const SWEEP := [Vector3(.6,-.75,.25),Vector3(.92,-.38,.02),Vector3(1,-.2,0)]
const THRUST := [Vector3(.9,.1,.35),Vector3(1,.15,.1),Vector3(1,.1,0)]
const POINT_DOWN := [Vector3(.3,-.9,.3),Vector3(.3,-.95,.02),Vector3(.1,-1,0)]
# Mecha and chibi.
const HEAVY := [Vector3(-.08,-.95,.5),Vector3(.3,-.9,.3),Vector3(.3,-.9,.2)]
const COCK := [Vector3(-.62,-.5,.52),Vector3(.62,-.28,.3),Vector3(.9,0,0)]
const SLAM := [Vector3(.5,-.85,.22),Vector3(.52,-.85,.0),Vector3(.4,-.9,0)]
const TOT := [Vector3(-.05,-.8,.6),Vector3(.2,-.82,.52),Vector3(.3,-.7,.5)]
const BACKSWEPT := [Vector3(-.75,-.4,.55),Vector3(-.9,-.1,.4),Vector3(-1,.1,.2)]
# The artist at work: sighting along a thumb, a viewfinder made of two hands.
const THUMB := [Vector3(.98,-.08,.2),Vector3(1,.1,-.1),Vector3(.12,1,0)]
const FRAME_TOP := [Vector3(.88,.12,.3),Vector3(.93,.36,-.12),Vector3(.3,-.95,0)]
const FRAME_LOW := [Vector3(.86,-.42,.3),Vector3(.97,-.2,-.12),Vector3(.2,1,0)]
const NEAR_TOP := [Vector3(.3,-.3,.6),Vector3(.5,.7,.2),Vector3(.6,.2,0)]
const NEAR_LOW := [Vector3(.2,-.8,.5),Vector3(.75,.2,.1),Vector3(.3,1,0)]
const STROKE_UP := [Vector3(.78,.5,.25),Vector3(.9,.42,0),Vector3(1,.3,0)]
# Painting the Ink Stroke.
const BRUSH_UP := [Vector3(.1,.9,.42),Vector3(-.42,.85,.3),Vector3(-.5,.8,0)]
const BRUSH_DOWN := [Vector3(.85,-.35,.32),Vector3(.95,-.3,.1),Vector3(1,-.2,0)]

var blade := Vector3(.78,.62,.05)          # where the katana points this frame (forward, up, toward the camera)
var stands := {}
var crouches := {}

func shape(l:Array, r:Array, lean:float, twist:float, x:=0.0, y:=-.075, step:=.17, edge:=Vector3(.78,.62,.05)) -> Dictionary:
	return {"hip":Vector2(x,y),"lean":lean,"head":-lean*.37,"yaw":-.39,"roll":0.0,"twist":twist,"blade":edge,
		"LA":l[0],"LF":l[1],"LH":l[2],"RA":r[0],"RF":r[1],"RH":r[2],
		"LK":Vector3(step,.148,.12),"RK":Vector3(-step,.148,.12)}

func key(label:String, wind:Dictionary, contact:Dictionary, time:float, end:float, hold:=.08) -> void:
	moves[label]=[[0.0,null],[time*.44,wind],[time,contact],[time+hold,contact],[end,null]]

func tucked(p:Dictionary, l:Vector3, r:Vector3) -> Dictionary:
	p.LK=l; p.RK=r
	return p

func turned(p:Dictionary, yaw:float) -> Dictionary:
	p.yaw=yaw
	return p

func setup(a) -> void:
	super(a)
	# The outer sole projects 3 mm below the ankle target at full squat.
	ankle_lift+=.0008
	stands={"":shape(REST,LENS,.04,-.08,-.03,-.04,.15),
		"samurai":shape(STEADY,GUARD,.1,.22,-.02,-.08,.21),
		"mecha":shape(HEAVY,HEAVY,.13,.0,-.02,-.11,.25),
		"chibi":shape(TOT,TOT,.0,-.05,-.02,-.03,.13)}
	stands.ink=stands[""]
	crouches={"":shape(TUCK,LENS,.83,-.08,-.125,-.436,.145),
		"samurai":shape(STEADY,GUARD,.7,.2,-.11,-.43,.2,Vector3(.9,.35,.1)),
		"mecha":shape(HEAVY,HEAVY,.75,0,-.11,-.43,.24),
		"chibi":shape(TOT,TOT,.8,0,-.12,-.43,.14)}
	crouches.ink=crouches[""]
	stand=stands[""]
	crouch=crouches[""]
	low_moves=["HORIZON","REAP","QUAKE","TANTRUM"]
	gait.merge({"sway":.83,"arm":1.08,"bounce":.86},true)
	ear={"side":"Right","at":Vector3(.165,1.55,.128),"point":Vector3(.087,1.665,.11),"elbow":Vector3(.46,-.68,.86),
		"free":["FRAME","CROSS OUT","SMUDGE","SPREAD","BLIND SPOT","ZENITH","DROP SHADOW","Ink Stroke","Samurai Draw","Mecha Boost","Chibi Pop"]}
	var load_up:=shape(TUCK,LOCK,-.08,.26,-.065,-.1)
	var brace:=shape(LOCK,TUCK,.29,-.46,-.045,-.15,.22)
	var base_crouch:Dictionary=crouches[""]
	# ---- himself: the artist's working gestures ----
	key("SIGHT",load_up,shape(THUMB,LENS,-.06,-.5,.02,-.05),.07,.29,.047)
	key("FRAME",shape(NEAR_TOP,NEAR_LOW,-.12,0),shape(FRAME_TOP,FRAME_LOW,.3,.1,.08,-.11,.23),.12,.43)
	moves["CROSS OUT"]=[[0.0,null],[.055,shape(TUCK,HIGH,-.08,-.45,-.04,-.08,.2)],[.115,shape(REAR,CUT,.34,.6,.07,-.13,.25)],[.19,shape(REAR,LOW,.4,.66,.07,-.15,.25)],
		[.255,shape(REAR,STROKE_UP,.1,.3,.07,-.09,.25)],[.34,shape(REAR,STROKE_UP,.06,.26,.07,-.08,.25)],[.5,null]]
	key("HIGHLIGHT",shape(DROP,LENS,.4,.18,-.07,-.18),shape(ARC,LENS,-.06,-.52,.04,-.04),.14,.43)
	key("HORIZON",base_crouch,shape(FALLING,LENS,.95,-.43,-.124,-.425,.14),.15,.46,.13)
	key("SMUDGE",brace,shape(WING,LOCK,.57,.68,.1,-.16,.255),.095,.49,.19)
	key("SPREAD",shape(LOCK,LOCK,.26,.13),shape(FLARE,FLARE,-.17,0,0,-.06,.24),.11,.4)
	key("VANISHING POINT",load_up,shape(FALLING,LENS,.49,-.42,.08,-.1,.22),.12,.43)
	key("BLIND SPOT",shape(LINE,LOCK,.27,.47),shape(LOCK,WING,-.16,-.3,-.04,-.08,.22),.11,.43)
	key("ZENITH",brace,shape(ARC,ARC,-.33,.13),.11,.42)
	var plunge:=tucked(shape(REST,REST,.32,.17),Vector3(-.15,.36,.11),Vector3(.06,.148,.1))
	key("DROP SHADOW",shape(FLARE,FLARE,-.12,0),plunge,.145,.6,.31)
	# ---- samurai: the same slots as sword cuts ----
	key("KESA",shape(TUCK,HIGH,-.12,-.5,-.05,-.08,.2,Vector3(-.5,.86,.05)),shape(REAR,CUT,.4,.62,.09,-.15,.27,Vector3(.92,-.38,.05)),.22,.58,.12)
	var rise_from:=shape(TUCK,LOW,.3,-.38,-.05,-.16,.2,Vector3(.82,-.56,.1))
	var rise_to:=shape(REAR,SKY,-.2,.5,.04,-.03,.2,Vector3(.25,.96,.05))
	key("MOONRISE",rise_from,rise_to,.19,.54,.12)
	key("HIGH MOON",rise_from,rise_to,.17,.5,.12)
	key("REAP",shape(TUCK,SWEEP_BACK,.7,-.5,-.11,-.42,.2,Vector3(-.9,.16,.42)),shape(REAR,SWEEP,.8,.6,-.08,-.42,.24,Vector3(.99,.04,.1)),.2,.56,.12)
	key("PASSING CUT",shape(TUCK,SWEEP_BACK,.5,-.55,0,-.16,.22,Vector3(-.92,.15,.36)),shape(REAR,THRUST,.52,.7,.1,-.17,.27,Vector3(.96,.08,.26)),.14,.55,.16)
	var whirl_from:=turned(tucked(shape(LOCK,SWEEP,.2,.3,0,-.02,.1,Vector3(.97,-.24,0)),Vector3(-.1,.3,.11),Vector3(.1,.36,.11)),-.39)
	var whirl_to:=turned(tucked(shape(LOCK,SWEEP,.2,.3,0,-.02,.1,Vector3(.97,-.24,0)),Vector3(-.1,.3,.11),Vector3(.1,.36,.11)),-.39-TAU)
	moves["CRESCENT"]=[[0.0,null],[.07,whirl_from],[.36,whirl_to],[.5,null]]
	body_feet["CRESCENT"]=true
	key("PLUNGE",shape(TUCK,HIGH,-.1,-.2,0,0,.1,Vector3(-.2,.97,0)),tucked(shape(REAR,POINT_DOWN,.25,.3,0,0,.1,Vector3(.06,-1,0)),Vector3(-.15,.38,.11),Vector3(.08,.2,.1)),.14,.6,.32)
	# ---- mecha ----
	key("PISTON",shape(LOCK,COCK,.05,-.6,-.06,-.14,.24),shape(TUCK,LINE,.3,.78,.11,-.15,.28),.21,.56,.12)
	key("QUAKE",shape(ARC,ARC,-.22,0,-.03,-.1,.24),shape(SLAM,SLAM,.82,0,-.06,-.35,.23),.25,.62,.14)
	# ---- chibi ----
	key("BONK",shape(TOT,TOT,-.3,0,-.06,-.06,.13),shape(BACKSWEPT,BACKSWEPT,1.0,0,.14,-.12,.2),.075,.3,.09)
	key("BOING",shape(DROP,DROP,.5,0,0,-.3,.13),tucked(shape(BACKSWEPT,BACKSWEPT,-.28,0,0,0,.08),Vector3(.04,.148,.1),Vector3(-.04,.148,.1)),.07,.36,.12)
	moves["TANTRUM"]=[[0.0,null],[.06,tucked(shape(ARC,DROP,.5,.3,-.1,-.4,.14),Vector3(.14,.32,.13),Vector3(-.14,.148,.13))],[.13,shape(DROP,ARC,.6,-.3,-.1,-.42,.14)],
		[.2,tucked(shape(DROP,ARC,.5,-.3,-.1,-.4,.14),Vector3(.14,.148,.13),Vector3(-.14,.32,.13))],[.27,shape(ARC,DROP,.6,.3,-.1,-.42,.14)],[.34,null]]
	var ball_from:=turned(tucked(shape(LOCK,LOCK,.7,0),Vector3(.05,.46,.1),Vector3(.1,.5,.1)),-.39)
	var ball_to:=turned(tucked(shape(LOCK,LOCK,.7,0),Vector3(.05,.46,.1),Vector3(.1,.5,.1)),-.39-TAU)
	moves["CANNONBALL"]=[[0.0,null],[.05,ball_from],[.28,ball_to],[.36,null]]
	body_feet["CANNONBALL"]=true
	key("BELLY FLOP",shape(LOCK,LOCK,.3,0),tucked(shape(FLARE,FLARE,1.15,0,0,0,.14),Vector3(-.34,.42,.15),Vector3(-.3,.46,.15)),.12,.56,.32)
	# ---- the four changes ----
	key("Ink Stroke",shape(TUCK,BRUSH_UP,-.14,-.5),shape(REAR,BRUSH_DOWN,.3,.66,.06,-.1,.24),.2,.5,.11)
	moves["Samurai Draw"]=[[0.0,null],[.1,shape(TUCK,HILT,.44,-.52,-.07,-.2,.22,Vector3(.4,.3,-.6))],[.17,shape(TUCK,HILT,.46,-.5,-.06,-.21,.22,Vector3(.6,.3,-.4))],
		[.24,shape(REAR,THRUST,.46,.72,.1,-.16,.27,Vector3(.95,.26,.2))],[.44,shape(REAR,THRUST,.44,.7,.1,-.16,.27,Vector3(.95,.3,.2))],[.62,null]]
	key("Mecha Boost",shape(LOCK,LOCK,.4,-.05,0,-.21),shape(DROP,DROP,-.14,.04,0,-.025,.08),.085,.66,.32)
	key("Chibi Pop",shape(LOCK,LOCK,.5,0,-.03,-.3,.14),shape(FLARE,FLARE,-.12,0,0,-.03,.2),.1,.36,.12)

# Launched in the mecha armour he braces instead of tucking: knees half up, fists in front of the chest plate.
# Knees to chest would push the thigh plates through the chest plate.
const MECHA_TUMBLE := {"hip": Vector2(0, 0), "lean": 0.55, "twist": 0.0, "yaw": -0.30, "head": 0.45,
	"LA": Vector3(0.30, -0.80, 0.52), "LF": Vector3(0.80, 0.50, -0.34), "LH": Vector3(0.6, 0.8, -0.1),
	"RA": Vector3(0.30, -0.80, 0.52), "RF": Vector3(0.80, 0.50, -0.34), "RH": Vector3(0.6, 0.8, -0.1),
	"LK": Vector3(0.12, 0.44, 0.13), "RK": Vector3(0.22, 0.52, 0.13)}

func base_pose(dt:float) -> Dictionary:
	stand=stands[actor.form]
	crouch=crouches[actor.form]
	tumble=MECHA_TUMBLE if actor.form=="mecha" else LAUNCH_TUCK      # hard plates cannot fold into a ball
	return super(dt)

func _gait(dt:float, speed:float) -> Dictionary:
	var p:=super(dt,minf(speed/float(actor.size),15.0))      # short legs take more steps
	p.lean+=.035
	p.yaw-=.09
	if actor.form=="samurai":      # the sword stays in guard while he runs
		p.RA=GUARD[0]; p.RF=GUARD[1]; p.RH=GUARD[2]
	return p

# The katana turns with him in a spin.
func blade_now() -> Vector3:
	if body_feet.has(_now): return blade.rotated(Vector3.UP, _yaw-float(stand.yaw))
	return blade

func _hold_ear() -> void:
	if actor.form in ["samurai","mecha","chibi"]:
		ear_hold=0.0
		return
	super()

# Chibi: the whole pose is the same pose, smaller.
func _ankle(side:String, a:Vector3) -> Vector3:
	var out:=-1.0 if side=="Left" else 1.0
	var p:=Vector3(a.x*reach_scale,.148+(a.y-.148)*reach_scale+ankle_lift,a.z*out)
	if body_feet.has(_now): p=p.rotated(Vector3.UP,_yaw-float(stand.yaw))
	p*=float(actor.size)
	return sk.global_transform.affine_inverse()*(actor.global_position+Vector3(p.x*actor.facing,p.y,p.z))

func _write(p:Dictionary) -> void:
	var k:float=actor.size
	blade=p.get("blade",blade)
	if k<.999:
		p=p.duplicate()
		p.hip=p.hip*k
	actor.model.scale=Vector3.ONE*k
	super(p)
	actor.fit_look()
