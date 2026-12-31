extends "res://newcomers/rig_poses.gd"
# Palm up, deck presented on the near side. Arm directions in forward/up/out.
const HOLD := [Vector3(-.23,-.94,.3), Vector3(.96,.26,-.08)]
const WAIT := [Vector3(-.4,-.83,.23), Vector3(.48,-.78,.25)]
const DRAW := [Vector3(-.52,-.75,.34), Vector3(.85,.22,-.37)]
const HIGH := [Vector3(.27,.92,.2), Vector3(-.12,1,.09)]
const OPEN := [Vector3(-.88,.1,.5), Vector3(-.9,.28,.18)]
const OUT := [Vector3(.88,-.33,.19), Vector3(.98,.1,-.12)]
const LOW := [Vector3(.55,-.82,.29), Vector3(.75,-.65,.14)]
const TUCK := {"LK":Vector3(-.31,.52,.12),"RK":Vector3(.25,.29,.11)}
const STANCE := {"LK":Vector3(-.24,.148,.13),"RK":Vector3(.25,.148,.11)}
func hands(left: Array, right: Array, lean: float, twist: float, hip: Vector2, feet: Dictionary) -> Dictionary:
	var p := {"lean":lean,"twist":twist,"hip":hip,"yaw":-.41,"head":-lean*.38,
		"LA":left[0],"LF":left[1],"LH":left[1],"RA":right[0],"RF":right[1],"RH":right[1]}
	p.merge(feet)
	return p

func _gait(delta: float, speed: float) -> Dictionary:
	var p := super(delta,speed)
	p.RA = p.RA.lerp(HOLD[0],.72)
	p.RF = p.RF.lerp(HOLD[1],.87)
	p.RH = HOLD[1]
	p.lean += .045
	return p

func apply(delta: float, move: String, clock: float) -> void:
	super(delta,move,clock)
	actor.arrange(move,clock)

func setup(a) -> void:
	super(a)
	stand = hands(WAIT,HOLD,.065,.15,Vector2(-.02,-.055),{"LK":Vector3(-.16,.148,.12),"RK":Vector3(.17,.148,.11),"roll":.025})
	bounce = .009
	gait.arm = 1.08
	gait.sway = .88
	crouch = hands(DRAW,HOLD,.69,.18,Vector2(-.15,-.40),{"LK":Vector3(-.075,.22,.15),"RK":Vector3(.18,.148,.13),"LP":.56,"RP":0.,"GW":1.})
	crouch.head = .08
	low_moves = ["UNDERHAND","Stack the Deck"]
	var dip_pose := hands(DRAW,DRAW,.22,-.1,Vector2(-.075,-.11),STANCE)
	var scoop := crouch.duplicate()
	scoop.merge({"RA":LOW[0],"RF":LOW[1],"RH":Vector3(.95,-.25,.04),"twist":.46,"lean":.92,"hip":Vector2(-.065,-.40)},true)
	var stack := crouch.duplicate()
	stack.merge({"LA":LOW[0],"LF":LOW[1],"LH":LOW[1],"RF":Vector3(.96,.09,.04),"lean":.86},true)
	var pitch := [Vector3(.76,-.6,.27),Vector3(.8,-.55,-.09)]
	var flick := [Vector3(.7,.41,.33),Vector3(.5,.88,.05)]
	var wide := [Vector3(.5,-.1,.87),Vector3(.95,.18,.1)]
	var attack := Vector2(.075,-.085)
	var lift := Vector2(.02,-.03)
	var reach := hands(WAIT,OUT,.24,.57,attack,STANCE)
	var air := hands(DRAW,HOLD,.16,.04,lift,TUCK)
	moves = {
		"PEEK": [[0,null],[.035,dip_pose],[.08,hands(OUT,HOLD,.17,-.47,attack,STANCE)],[.145,hands(wide,HOLD,.13,-.28,attack,STANCE)],[.30,null]],
		"PALM": [[0,null],[.045,dip_pose],[.09,reach],[.15,hands(DRAW,wide,.1,.3,attack,STANCE)],[.30,null]],
		"REVEAL": [[0,null],[.085,dip_pose],[.145,hands(OUT,OUT,.37,.15,attack,STANCE)],[.24,hands(wide,OUT,.32,.3,attack,STANCE)],[.5,null]],
		"FAN": [[0,null],[.09,hands(WAIT,flick,-.08,-.35,Vector2(-.1,-.1),STANCE)],[.16,hands(OPEN,OUT,.31,.61,attack,STANCE)],[.26,hands(OPEN,wide,.22,.72,attack,STANCE)],[.50,null]],
		"RUSH": [[0,null],[.09,hands(OUT,DRAW,.55,-.48,Vector2(.13,-.17),{"RK":Vector3(-.43,.26,.09),"LK":Vector3(.3,.148,.1)})],[.28,hands(OUT,HOLD,.42,-.3,attack,STANCE)],[.54,null]],
		"POP-UP": [[0,null],[.065,dip_pose],[.125,hands(WAIT,flick,.06,.42,lift,STANCE)],[.23,hands(OPEN,HIGH,-.09,.28,lift,STANCE)],[.46,null]],
		"UNDERHAND": [[0,null],[.08,crouch],[.13,scoop],[.26,scoop],[.34,crouch],[.5,null]],
		"ORBIT": [[0,null],[.055,air],[.12,hands(OPEN,wide,.09,.39,lift,TUCK)],[.235,hands(wide,OPEN,.2,-.58,lift,TUCK)],[.48,null]],
		"PITCH": [[0,null],[.06,hands(flick,HOLD,-.09,.35,lift,TUCK)],[.13,hands(pitch,HOLD,.36,-.47,lift,TUCK)],[.21,hands(LOW,HOLD,.41,-.53,lift,TUCK)],[.42,null]],
		"BLIND": [[0,null],[.07,air],[.125,hands(OUT,[Vector3(-.95,-.35,.28),Vector3(-.93,-.25,.21)],-.16,-.62,lift,TUCK)],[.22,hands(OUT,OPEN,-.18,-.55,lift,TUCK)],[.44,null]],
		"CROWN": [[0,null],[.06,air],[.115,hands(HIGH,flick,-.12,-.24,lift,TUCK)],[.24,hands(HIGH,HIGH,-.05,.08,lift,TUCK)],[.44,null]],
		"STAMP": [[0,null],[.105,hands(HIGH,HOLD,-.08,.1,lift,TUCK)],[.17,hands(OPEN,LOW,.28,.28,lift,{"RK":Vector3(0,.148,.08),"LK":Vector3(-.26,.47,.1)})],[.5,hands(OPEN,LOW,.36,.31,attack,STANCE)],[.62,null]],
		"Deal": [[0,null],[.095,dip_pose],[.15,reach],[.24,hands(WAIT,wide,.15,.64,attack,STANCE)],[.44,null]],
		"Cut the Deck": [[0,null],[.06,dip_pose],[.12,hands(pitch,flick,.46,.04,Vector2(.09,-.17),STANCE)],[.23,hands(flick,pitch,.32,.15,attack,STANCE)],[.43,null]],
		"House of Cards": [[0,null],[.06,air],[.17,hands(HIGH,HIGH,-.09,.1,lift,TUCK)],[.35,hands(OPEN,flick,.04,.27,lift,TUCK)],[.6,null]],
		"Stack the Deck": [[0,null],[.10,crouch],[.18,stack],[.27,crouch],[.42,null]]}
