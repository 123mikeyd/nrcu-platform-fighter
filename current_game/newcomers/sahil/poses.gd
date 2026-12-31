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

func form(l:Array, r:Array, lean:float, twist:float, x:=0.0, y:=-.075, step:=.17) -> Dictionary:
	return {"hip":Vector2(x,y),"lean":lean,"head":-lean*.37,"yaw":-.39,"roll":0.0,"twist":twist,
		"LA":l[0],"LF":l[1],"LH":l[2],"RA":r[0],"RF":r[1],"RH":r[2],
		"LK":Vector3(step,.148,.12),"RK":Vector3(-step,.148,.12)}

func key(label:String, wind:Dictionary, contact:Dictionary, time:float, end:float, hold:=.08) -> void:
	moves[label]=[[0.0,null],[time*.44,wind],[time,contact],[time+hold,contact],[end,null]]

func setup(a) -> void:
	super(a)
	# The outer sole projects 3 mm below the ankle target at full squat.
	ankle_lift+=.0008
	stand=form(REST,LENS,.04,-.08,-.03,-.04,.15)
	crouch=form(TUCK,LENS,.83,-.08,-.125,-.436,.145)
	low_moves=["HORIZON","Style Switch"]
	gait.merge({"sway":.83,"arm":1.08,"bounce":.86},true)
	ear={"side":"Right","at":Vector3(.165,1.55,.128),"point":Vector3(.087,1.665,.11),"elbow":Vector3(.46,-.68,.86),
		"free":["EXPOSE","FLASH","PARALLAX","SLIPSTREAM","APERTURE","BLIND SPOT","ZENITH","BLACKOUT","Samurai Draw","Mecha Boost"]}
	var load_up:=form(TUCK,LOCK,-.08,.26,-.065,-.1)
	var brace:=form(LOCK,TUCK,.29,-.46,-.045,-.15,.22)
	key("FOCUS",load_up,form(LINE,LENS,.16,-.42,.045),.07,.29,.047)
	key("EXPOSE",brace,form(TUCK,LINE,.22,.62,.048),.075,.29,.05)
	key("FLASH",form(FLARE,FLARE,-.12,0),form(LINE,LINE,.31,.15,.08,-.11,.23),.12,.43)
	key("PARALLAX",brace,form(WING,LINE,.36,.68,.07,-.12,.25),.13,.45,.105)
	key("SKYLIGHT",form(DROP,LENS,.4,.18,-.07,-.18),form(ARC,LENS,-.06,-.52,.04,-.04),.14,.43)
	key("HORIZON",crouch,form(FALLING,LENS,.95,-.43,-.124,-.425,.14),.15,.46,.13)
	key("SLIPSTREAM",brace,form(WING,LOCK,.57,.68,.1,-.16,.255),.095,.49,.19)
	key("APERTURE",form(LOCK,LOCK,.26,.13),form(FLARE,FLARE,-.17,0,0,-.06,.24),.11,.4)
	key("VANISHING POINT",load_up,form(FALLING,LENS,.49,-.42,.08,-.1,.22),.12,.43)
	key("BLIND SPOT",form(LINE,LOCK,.27,.47),form(LOCK,WING,-.16,-.3,-.04,-.08,.22),.11,.43)
	key("ZENITH",brace,form(ARC,ARC,-.33,.13),.11,.42)
	var plunge:=form(REST,REST,.32,.17)
	plunge.LK=Vector3(-.15,.36,.11); plunge.RK=Vector3(.06,.148,.1)
	key("BLACKOUT",form(FLARE,FLARE,-.12,0),plunge,.145,.6,.31)
	key("Ink Stroke",form(FLARE,LENS,-.13,.18),form(LINE,LENS,.24,-.48,.04),.155,.47,.095)
	key("Samurai Draw",form(TUCK,TUCK,.44,-.52,-.08,-.21,.22),form(REAR,LINE,.46,.7,.08,-.16,.265),.145,.52,.14)
	key("Mecha Boost",form(LOCK,LOCK,.4,-.05,0,-.21),form(DROP,DROP,-.14,.04,0,-.025,.08),.085,.64,.32)
	key("Style Switch",crouch,form(FLARE,LENS,.74,.08,-.1,-.429,.15),.17,.4)

func base_pose(dt:float) -> Dictionary:
	stand=form(LOCK,LENS,.29,-.37,-.015,-.124,.235) if actor.drive else form(REST,LENS,.04,-.08,-.03,-.04,.15)
	return super(dt)

func _gait(dt:float, speed:float) -> Dictionary:
	var p:=super(dt,speed)
	p.lean+=.08 if actor.drive else .035
	p.yaw-=.09
	return p

func _write(p:Dictionary) -> void:
	super(p)
	actor.fit_lens()