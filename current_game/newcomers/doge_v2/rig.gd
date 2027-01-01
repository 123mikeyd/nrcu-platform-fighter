extends "res://newcomers/rig_poses.gd"
# New Doge Man's body on the shared newcomer rig. On top of the shared pose vocabulary:
#   roll    the whole body pitched forward about the hips (tackle, all fours, dig)
#   barrel  the whole body spun about its own long axis (Roll Over)
#   body    0-1: arms and ankles are given in his own frame and turn with roll and barrel
#           (0 = the world's frame, as in quark/poses.gd: planted feet stay planted)
#   neck    chin down at the neck joint, on top of "head"
#   jaw     mouth open in radians: 0.35 (20 degrees) is a bark, clean to 0.6
#   LS RS   shoulder shrug in radians
# Three habits live here too: the near glove stays up by his cheek while he moves (guard),
# the sprint drops to all fours (gallop), and his mouth moves while he says his taunt.
# And two things kept from the old Doge Man: his take-off and air idle (air), and the
# superhero landing that ends the Flying Tackle (hero).
const EXTRA := {"roll": 0.0, "barrel": 0.0, "body": 0.0, "neck": 0.0, "jaw": 0.0, "LS": 0.0, "RS": 0.0}
var hip_height := 0.98
var cape
var guard := {}              # {"RA","RF","RH"}: where the near glove lives
var guard_hold := 1.0
var gallop := {}             # {"from": speed, "gather": pose, "stretch": pose, "length": metres per bound}
var gallop_phase := 0.0
var gallop_weight := 0.0
# In the air with nothing else going on: {"takeoff", "a", "b": poses, "lead": seconds of take-off after a jump,
# "period": seconds for the idle to drift from a to b and back}. Empty = the shared rise and fall poses.
var air := {}
var air_clock := 0.0         # seconds since he left the floor
var air_jumped := false      # he left it by jumping (the take-off plays), not by falling or being sent
var _was_grounded := true
var _air_last := {}
# After the Flying Tackle: {"fall": pose while he comes down, "land": the superhero landing}. The fighter says
# which one is wanted (hero_phase, hero_clock); these are how far each is laid over the body.
var hero := {}
var hero_fall := 0.0
var hero_land := 0.0
const HERO_HOLD := 0.38      # seconds on one knee before he starts to get up
var _roll := 0.0
var _body := 0.0
var _hip := Vector2.ZERO
var _frame := Basis.IDENTITY

func setup(a) -> void:
	super(a)
	cape = preload("res://newcomers/doge_v2/gold_cape.gd").new()
	a._visual_root.add_child(cape)
	cape.dye(a.costume_id)
	for n in ["Spine2", "Neck", "LeftShoulder", "RightShoulder", "Jaw"]:
		var id := sk.find_bone(H + n)
		if id >= 0:
			bones[n] = id
			rest[n] = sk.get_bone_global_rest(id)
	hip_height = rest.Hips.origin.y
	fill()

# Every base pose carries every channel, so any move may key any of them.
func fill() -> void:
	for pose in [stand, run, rise, fall, hurt, crouch, land, thrown, tumble, open_out, hop_up, hop_down]:
		for key in EXTRA:
			if not pose.has(key): pose[key] = EXTRA[key]

# What he looks like in the air when nothing else is posing him. After a jump: the take-off, then the idle
# from its first pose. Falling off something or coming out of a move: straight into the idle.
func air_pose(delta: float, grounded: bool) -> Dictionary:
	if grounded:      # landed: the pose he came down in fades out, it does not start again
		_was_grounded = true
		return _air_last if not _air_last.is_empty() else air.a
	if _was_grounded:
		air_clock = 0.0
		air_jumped = actor.velocity.y > 2.0 and actor.hitstun <= 0.0 and actor.move_name == ""
	_was_grounded = false
	air_clock += delta
	var lead: float = float(air.lead) if air_jumped else 0.0
	var pose: Dictionary = blend(air.a, air.b, 0.5 - 0.5 * cos(TAU * maxf(0.0, air_clock - lead) / float(air.period)))
	if air_clock < lead: pose = blend(pose, air.takeoff, 1.0 - smoothstep(lead * 0.45, lead, air_clock))
	_air_last = pose
	return pose

func base_pose(delta: float) -> Dictionary:
	var grounded: bool = actor.is_grounded()
	if not air.is_empty():      # the shared code blends rise into fall by his speed; both are the same pose here
		rise = air_pose(delta, grounded)
		fall = rise
	var old_squat := squat
	if grounded and actor.move_name == "" and (actor.crouch_held or squat > 0):
		var sign_down := 1.0 if actor.crouch_held and absf(actor.velocity.x)<0.5 else -1.0
		squat = old_squat + sign_down*delta*(1.0/0.18-9.0)
	var pose: Dictionary = super(delta)
	for key in EXTRA:
		if not pose.has(key): pose[key] = EXTRA[key]
	var speed := absf(actor.velocity.x)
	var free: bool = actor.move_name == "" and actor.hitstun <= 0.0 and not aerial.on
	# ---- the sprint: down on all fours, bounding ----
	var bounding: bool = not gallop.is_empty() and free and grounded and actor.landing_lag <= 0.0 and speed > float(gallop.from)
	gallop_weight = move_toward(gallop_weight, 1.0 if bounding else 0.0, delta * (7.0 if bounding else 9.0))
	if gallop_weight > 0.0:
		gallop_phase = fposmod(gallop_phase + speed * delta / float(gallop.length), 1.0)
		var u := 0.5 - 0.5 * cos(TAU * gallop_phase)
		pose = blend(pose, blend(gallop.gather, gallop.stretch, u), smoothstep(0.0, 1.0, gallop_weight))
		_pelvis *= 1.0 - gallop_weight
	else: gallop_phase = 0.12
	# ---- the near glove stays up while he walks and runs ----
	if not guard.is_empty():
		var up: bool = free and grounded and squat < 0.2 and gallop_weight < 0.05 and actor.landing_lag <= 0.0
		guard_hold = move_toward(guard_hold, 1.0 if up else 0.0, delta * (6.0 if up else 14.0))
		if guard_hold > 0.0: pose = blend(pose, guard, smoothstep(0.0, 1.0, guard_hold) * smoothstep(0.3, 2.0, speed))
	# ---- after the Flying Tackle: coming down, then the superhero landing ----
	if not hero.is_empty():
		var phase := str(actor.get("hero_phase"))
		var falling: bool = phase == "fall"
		var kneeling: bool = phase == "land" and float(actor.get("hero_clock")) < HERO_HOLD
		hero_fall = move_toward(hero_fall, 1.0 if falling else 0.0, delta * (10.0 if falling else 16.0))
		# down in four ticks; up again in fifteen when it has run its course, or four when he is cut short
		hero_land = move_toward(hero_land, 1.0 if kneeling else 0.0, delta * (16.0 if kneeling else (4.0 if phase == "land" else 15.0)))
		if actor.hitstun > 0.0:      # hit: the flinch shows at once, as it does out of any other pose
			hero_fall = 0.0
			hero_land = 0.0
		if hero_fall > 0.0: pose = blend(pose, hero.fall, smoothstep(0.0, 1.0, hero_fall))
		if hero_land > 0.0:
			pose = blend(pose, hero.land, smoothstep(0.0, 1.0, hero_land))
			_pelvis *= 1.0 - hero_land
	# ---- he says his line ----
	var taunt = actor.get("accepted_taunt")
	if taunt != null and taunt.active: pose.jaw = maxf(0.0, 0.16 + 0.24 * sin(actor.frame_clock * 15.0))
	return pose

func _write(p: Dictionary) -> void:
	_roll = p.get("roll", 0.0)
	_body = clampf(p.get("body", 0.0), 0.0, 1.0)
	_hip = p.hip
	var barrel: float = p.get("barrel", 0.0)
	sk.reset_bone_poses()
	var model: Node3D = actor.model
	var turn := Basis(Vector3.RIGHT, barrel) * Basis(Vector3.BACK, -_roll)
	_frame = Basis(Vector3.RIGHT, barrel * _body) * Basis(Vector3.BACK, -_roll * _body)
	var pivot := Vector3(0, hip_height, 0)
	model.basis = turn * Basis(Vector3.UP, PI * 0.5 + p.yaw)
	model.position = Vector3(p.hip.x, p.hip.y, 0) + pivot - turn * pivot
	sk.force_update_all_bone_transforms()
	_turn("Spine", Vector3.UP, p.twist * 0.5)
	_turn("Spine", Vector3.RIGHT, p.lean * 0.6)
	_turn("Spine1", Vector3.UP, p.twist * 0.5)
	_turn("Spine1", Vector3.RIGHT, p.lean * 0.4)
	if bones.has("Neck"): _turn_in("Neck", "Spine2", Vector3.RIGHT, p.get("neck", 0.0))
	_turn("Head", Vector3.UP, -p.twist * 0.55)
	_turn("Head", Vector3.RIGHT, p.head - p.lean * 0.35)
	if bones.has("Jaw"): _turn_in("Jaw", "Head", Vector3.RIGHT, p.get("jaw", 0.0))
	for side in ["Left", "Right"]:
		var s: String = side[0]
		if bones.has(side + "Shoulder"): _turn_in(side + "Shoulder", "Spine2", Vector3.BACK, p.get(s + "S", 0.0) * (1.0 if side == "Left" else -1.0))
		_aim(side + "Arm", side + "ForeArm", _dir(p[s + "A"], side))
		_aim(side + "ForeArm", side + "Hand", _dir(p[s + "F"], side))
		_aim_hand(side, _dir(p[s + "H"], side))
		_leg(side, p[s + "K"])
	sk.force_update_all_bone_transforms()
	_spin_body(p)
	cape.drape(actor, _roll)    # the shared launch tumble (quark/poses.gd)

# Arms: the world's frame, or his own once "body" is up.
func _dir(v: Vector3, side: String) -> Vector3:
	var w := Vector3(v.x, v.y, v.z * (-1.0 if side == "Left" else 1.0))
	if _body > 0.0: w = _frame * w
	return (sk.global_basis.inverse() * Vector3(w.x * actor.facing, w.y, w.z)).normalized()

func _ankle(side: String, a: Vector3) -> Vector3:
	var out := -1.0 if side == "Left" else 1.0
	var p := Vector3(a.x * reach_scale, 0.148 + (a.y - 0.148) * reach_scale + ankle_lift, a.z * out)
	if _body > 0.0: p = Vector3(_hip.x * _body, hip_height + _hip.y * _body, 0) + _frame * (p - Vector3(0, hip_height, 0))
	return sk.global_transform.affine_inverse() * (actor.global_position + Vector3(p.x * actor.facing, p.y, p.z))

# A planted foot stays flat on the floor when the body is rolled over it (all fours); the shared
# code keeps it flat to the body instead. A raised foot still follows its shin.
func _leg(side: String, ankle: Vector3) -> void:
	super(side, ankle)
	var planted := 1.0 - smoothstep(0.25, 0.55, ankle.y)
	var tip := _roll * (1.0 - _body)
	if absf(tip) < 0.0005 or planted <= 0.0: return
	var id: int = bones[side + "Foot"]
	var t := sk.get_bone_global_pose(id)
	t.basis = Basis((sk.global_basis.inverse() * Vector3.BACK).normalized(), tip * planted) * t.basis
	sk.set_bone_global_pose(id, t)

# Turn a bone about an axis that is fixed to another bone (the jaw's hinge is fixed to the head).
func _turn_in(bone: String, frame: String, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0005: return
	var f: Basis = sk.get_bone_global_pose(bones[frame]).basis * (rest[frame].basis as Basis).inverse()
	_turn(bone, (f * axis).normalized(), angle)

# Classic 25-frame walk and 16-frame run at 24fps, with planted feet from the new rig.
var classic_phase := 0.0
func _gait(delta: float, speed: float) -> Dictionary:
	var jog := smoothstep(3.5,4.5,speed)
	var period := lerpf(25.0,16.0,jog)/24.0
	classic_phase = fposmod(classic_phase+delta*clampf(speed/lerpf(2.5,7.5,jog),0.55,1.6)/period,1.0)
	stride = classic_phase
	var out := super(0.0,speed)
	var wave := cos(TAU*classic_phase)
	for side in ["R","L"]:
		var swing := wave if side=="R" else -wave
		var arm := -0.24*jog+(0.49+0.48*jog)*swing
		var fore := arm+lerpf(0.35,1.06+0.32*swing,jog)
		out[side+"A"] = Vector3(sin(arm),-cos(arm),0.22)
		out[side+"F"] = Vector3(sin(fore),-cos(fore),0.10)
		out[side+"H"] = out[side+"F"]
	out.lean = lerpf(0.04,0.33,jog)
	out.head = -out.lean*0.55
	return out
