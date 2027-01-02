extends "res://newcomers/rig_poses.gd"
# Cthulhu's body: 1.35 m, a huge head on a round belly, legs 17 cm long. The shared pose
# vocabulary (quark/poses.gd) plus the parts only he has. All lengths here are real metres:
# his legs are a quarter of Quark's, so nothing is scaled from Quark's poses.
#   roll    whole body pitched forward about the hips (1.5 = flat on his belly)
#   barrel  whole body turned about the line he travels along
#   top     whole body spun about the vertical, like a top, whatever else it is doing
#   body    0-1: arms and ankles are given in his own frame and turn with roll, barrel and top
#   neck    chin down at the neck, on top of "head"
#   LW RW   a wing: (up, forward, fold) in radians.  wspan  extra wing length (0.3 = 30 % longer)
#   TI TO   inner / outer face tentacles: (lift forward, spread sideways, curl of the tip)
#   TS      cheek and back tentacles: (lift outward, swing forward, curl)
#   reach   extra length of the four face tentacles (1.0 = twice as long)
#   tail    (up, sideways)          hab  0-1: the near tentacle is held out to his near hand
const EXTRA := {"roll": 0.0, "barrel": 0.0, "top": 0.0, "body": 0.0, "neck": 0.0,
	"LW": Vector3.ZERO, "RW": Vector3.ZERO, "wspan": 0.0, "wtip": 0.0,      # wtip: both wings tipped up about his shoulders' line (for wings swept back)
	"TI": Vector3.ZERO, "TO": Vector3.ZERO, "TS": Vector3.ZERO, "reach": 0.0,
	"tail": Vector2.ZERO, "hab": 0.0, "tall": 0.0}      # tall: squash (-) and stretch (+) of the whole body
const G := 0.046            # a planted ankle
const WING_PARTS := ["Wing1", "Wing2"]
var hip_height := 0.242
var bound := {}             # {"length": metres per bound at a run, "sprint": at a sprint, "from": sprint speed}
var tug_length := 0.0       # metres the face tentacles must reach this frame (Tentacle Tug); 0 = as posed
var still := false          # the Figurine: no breathing, no twitching
var face_rest := 0.30       # rest length of a face tentacle, root to tip
var _roll := 0.0
var _body := 0.0
var _hip := Vector2.ZERO
var _frame := Basis.IDENTITY

func setup(a) -> void:
	super(a)
	reach_scale = 1.0       # poses are in his own metres
	ankle_lift = 0.0
	for n in ["Spine2", "Neck", "Tail1"]: _own(n)
	for side in ["Left", "Right"]:
		for n in ["Wing1", "Wing2", "TentInner1", "TentInner2", "TentInner3", "TentOuter1", "TentOuter2", "TentOuter3", "TentSide1", "TentSide2", "TentSide3", "TentBack1", "TentBack2"]: _own(side + n)
	hip_height = rest.Hips.origin.y
	fill()

func _own(n: String) -> void:
	var id := sk.find_bone(H + n)
	if id >= 0:
		bones[n] = id
		rest[n] = sk.get_bone_global_rest(id)

# The stance carries every channel, so any move may key any of them.
func fill() -> void:
	for pose in [stand, run, rise, fall, hurt, crouch, land, thrown, tumble, open_out, hop_up, hop_down]:
		for key in EXTRA:
			if not pose.has(key): pose[key] = EXTRA[key]

func base_pose(delta: float) -> Dictionary:
	var pose: Dictionary = super(delta)
	for key in EXTRA:
		if not pose.has(key): pose[key] = EXTRA[key]
	if still: return pose
	var t: float = actor.frame_clock
	var grounded: bool = actor.is_grounded()
	var calm := 1.0 - clampf(absf(actor.velocity.x) / 3.0, 0.0, 1.0)
	# ---- a small creature is never still: wings twitch, feelers drift, the tail wags ----
	var twitch := maxf(0.0, sin(t * 2.1)) * maxf(0.0, sin(t * 13.0)) * 0.22 + 0.05 * sin(t * 2.6)
	pose.LW += Vector3(twitch, 0.04 * sin(t * 1.7), 0)
	pose.RW += Vector3(maxf(0.0, sin(t * 2.1 + 1.3)) * maxf(0.0, sin(t * 13.0 + 0.6)) * 0.22 + 0.05 * sin(t * 2.6 + 0.4), 0.04 * sin(t * 1.7), 0)
	pose.TI += Vector3(0.10 + 0.10 * sin(t * 2.4), 0.05 * sin(t * 1.9), 0.12 * sin(t * 2.4 - 0.8))
	pose.TO += Vector3(0.08 + 0.10 * sin(t * 2.4 + 0.9), 0.06 * sin(t * 1.9 + 0.5), 0.12 * sin(t * 2.4 + 0.2))
	pose.TS += Vector3(0.06 * sin(t * 2.0), 0.05 * sin(t * 2.6), 0.10 * sin(t * 2.0 + 1.0))
	pose.tail += Vector2(0.10 * sin(t * 3.1), 0.35 * sin(t * 6.2) * (0.4 + 0.6 * calm))
	if grounded and calm > 0.0: pose.head += 0.04 * sin(t * 2.4 + 0.6) * calm
	# ---- the taunt: wings wide, feelers flared, a tiny proud roar ----
	var taunt = actor.get("accepted_taunt")
	if taunt != null and taunt.active:
		var e: float = taunt.elapsed
		var up := smoothstep(0.25, 0.55, e) * (1.0 - smoothstep(1.75, 2.1, e))
		var shake := sin(e * 30.0) * up
		pose.LW = pose.LW.lerp(Vector3(0.45 + 0.10 * shake, 0.45, -0.25), up)
		pose.RW = pose.RW.lerp(Vector3(0.45 - 0.10 * shake, 0.45, -0.25), up)
		pose.wspan = lerpf(pose.wspan, 0.55, up)
		pose.TI = pose.TI.lerp(Vector3(1.0 + 0.12 * shake, 0.30, -0.5), up)
		pose.TO = pose.TO.lerp(Vector3(0.85 - 0.12 * shake, 0.75, -0.5), up)
		pose.TS = pose.TS.lerp(Vector3(0.55, 0.2, -0.3), up)
		pose.tail = pose.tail.lerp(Vector2(0.7, 0.3 * shake), up)
		pose.hab = lerpf(pose.hab, 0.0, smoothstep(0.0, 0.2, e))
		pose.hip += Vector2(0, 0.035 * up)
	return pose

# ---------------- getting about ----------------
# His legs are too short to run on. He bounds: both feet push, the wings beat once, and he skims
# a long way before the next push. Speed is gained with longer bounds, not faster ones. At a
# walk (only seen while he speeds up) he waddles, rocking from foot to foot.
func _gait(delta: float, speed: float) -> Dictionary:
	var jog := smoothstep(1.2, 5.5, speed)
	var sprint := smoothstep(float(gait.jog) + 0.3, float(gait.sprint), speed)
	var length := lerpf(lerpf(0.5, 0.9, clampf(speed / 1.2, 0, 1)), lerpf(float(bound.get("length", 2.5)), float(bound.get("sprint", 3.3)), sprint), jog)
	stride = fposmod(stride + speed * delta / length, 1.0)
	var u := stride
	var out := {"GW": 1.0}
	# ---- the waddle ----
	var rock := sin(TAU * u)
	var walk := {"hip": Vector2(0, 0.012 * absf(rock)), "lean": 0.10, "twist": 0.12 * rock, "yaw": -0.50, "head": -0.03, "roll": 0.0, "body": 0.0,
		"LK": Vector3(0.05 * rock, G + 0.035 * maxf(0.0, cos(TAU * u)), 0.147), "RK": Vector3(-0.05 * rock, G + 0.035 * maxf(0.0, -cos(TAU * u)), 0.147),
		"LW": Vector3(0.10 - 0.18 * rock, 0, 0.1), "RW": Vector3(0.10 + 0.18 * rock, 0, 0.1), "tail": Vector2(0.1, 0.5 * rock)}
	_pelvis = Vector2(0.10 * rock, 0.16 * rock) * (1.0 - jog)
	if jog <= 0.0:
		out.merge(walk)
		return out
	# ---- the bound: 0-0.22 the push, then the skim ----
	var push := 0.22
	var air := clampf((u - push) / (1.0 - push), 0.0, 1.0)
	var on := clampf(u / push, 0.0, 1.0)
	var lift := sin(PI * air) if u >= push else 0.0                       # height of the skim
	var wing_up := lerpf(1.30, -0.60, smoothstep(0.0, 0.26, air)) if u >= push else lerpf(0.10, 1.30, smoothstep(0.0, 1.0, on))      # up as he gathers, snapped down as he leaves the floor
	if u >= push: wing_up = lerpf(wing_up, 0.10, smoothstep(0.55, 1.0, air))
	var pitch := lerpf(0.50, 0.85, sprint)                               # how far he tips forward
	var tip := (0.22 * (1.0 - on) - 0.10) if u < push else lerpf(-0.10, -0.24, sin(PI * air)) + 0.36 * smoothstep(0.6, 1.0, air)
	var feet_x := lerpf(0.10, -0.11, on) if u < push else lerpf(-0.14, 0.10, smoothstep(0.35, 1.0, air))
	var feet_y := G if u < push else G + 0.03 + 0.10 * lift
	var hop := lerpf(0.20, 0.27, sprint) * lift
	var run_pose := {"hip": Vector2(0.02, hop - (0.03 * sin(PI * on) if u < push else 0.0)), "lean": 0.10 + 0.10 * lift, "twist": 0.0, "yaw": lerpf(-0.42, -0.30, sprint),
		"roll": pitch + tip, "body": 0.0, "head": -0.60 * pitch - 0.5 * tip, "neck": -0.25 * pitch, "tall": (-0.10 * sin(PI * on) if u < push else 0.08 * lift),
		"LK": Vector3(feet_x - 0.02, feet_y, 0.147), "RK": Vector3(feet_x + 0.02, feet_y + (0.012 if u >= push else 0.0), 0.147), "LP": 0.6 * lift, "RP": 0.6 * lift,
		"LW": Vector3(wing_up, 0.15 - 0.25 * sprint, -0.10), "RW": Vector3(wing_up, 0.15 - 0.25 * sprint, -0.10), "wspan": 0.40 + 0.15 * sprint,
		"TI": Vector3(-0.30 - 0.35 * lift, 0.0, 0.25), "TO": Vector3(-0.30 - 0.35 * lift, 0.15, 0.25), "TS": Vector3(0.2, -0.4, 0.2),
		"tail": Vector2(0.45 + 0.45 * lift, 0.0),
		# arms swept back like a penguin's flippers; the near hand keeps hold of its tentacle until he sprints
		"LA": Vector3(-0.62, -0.50, 0.60), "LF": Vector3(-0.85, -0.40, 0.30), "LH": Vector3(-0.9, -0.3, 0.2),
		"RA": (stand.RA as Vector3).lerp(Vector3(-0.62, -0.50, 0.60), sprint), "RF": (stand.RF as Vector3).lerp(Vector3(-0.85, -0.40, 0.30), sprint), "RH": (stand.RH as Vector3).lerp(Vector3(-0.9, -0.3, 0.2), sprint), "hab": 1.0 - sprint}
	out.merge(blend_any(walk, run_pose, jog), true)
	return out

static func blend_any(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var o := {}
	for key in b: o[key] = lerp(a[key], b[key], w) if a.has(key) else b[key]
	for key in a:
		if not o.has(key): o[key] = a[key]
	return o

# ---------------- writing the pose ----------------
func _write(p: Dictionary) -> void:
	_roll = p.get("roll", 0.0)
	_body = clampf(p.get("body", 0.0), 0.0, 1.0)
	_hip = p.hip
	var barrel: float = p.get("barrel", 0.0)
	var top: float = p.get("top", 0.0)
	sk.reset_bone_poses()
	var model: Node3D = actor.model
	# he pitches over his own toes and barrels about his own length, whichever way he is turned
	var across := Vector3.BACK.rotated(Vector3.UP, p.yaw); var along := Vector3.RIGHT.rotated(Vector3.UP, p.yaw)
	var turn := Basis(Vector3.UP, top) * Basis(along, barrel) * Basis(across, -_roll)
	_frame = Basis(Vector3.UP, top * _body) * Basis(along, barrel * _body) * Basis(across, -_roll * _body)
	var pivot := Vector3(0, hip_height, 0)
	var tall: float = p.get("tall", 0.0)
	model.basis = turn * Basis(Vector3.UP, PI * 0.5 + p.yaw) * Basis.from_scale(Vector3(1.0 - 0.45 * tall, 1.0 + tall, 1.0 - 0.45 * tall))
	model.position = Vector3(p.hip.x, p.hip.y, 0) + pivot - turn * pivot * (1.0 + tall)
	sk.force_update_all_bone_transforms()
	_turn("Spine", Vector3.UP, p.twist * 0.5)
	_turn("Spine", Vector3.RIGHT, p.lean * 0.6)
	_turn("Spine1", Vector3.UP, p.twist * 0.5)
	_turn("Spine1", Vector3.RIGHT, p.lean * 0.4)
	_turn_in("Neck", "Spine2", Vector3.RIGHT, p.get("neck", 0.0))
	_turn("Head", Vector3.UP, -p.twist * 0.55)
	_turn("Head", Vector3.RIGHT, p.head - p.lean * 0.35)
	for side in ["Left", "Right"]:
		var s: String = side[0]
		_aim(side + "Arm", side + "ForeArm", _dir(p[s + "A"], side))
		_aim(side + "ForeArm", side + "Hand", _dir(p[s + "F"], side))
		_aim_hand(side, _dir(p[s + "H"], side))
		_leg(side, p[s + "K"])
	_extras(p)
	sk.force_update_all_bone_transforms()
	_spin_body(p)    # the shared launch tumble (quark/poses.gd)

func _extras(p: Dictionary) -> void:
	var hab: float = p.get("hab", 0.0)
	var span: float = p.get("wspan", 0.0)
	var reach: float = p.get("reach", 0.0)
	for side in ["Left", "Right"]:
		var s := 1.0 if side == "Left" else -1.0
		var w: Vector3 = p[side[0] + "W"]
		_turn_in(side + "Wing1", "Spine2", Vector3.UP, -w.y * s)
		_turn_in(side + "Wing1", "Spine2", Vector3.BACK, w.x * s)
		_turn_in(side + "Wing1", "Spine2", Vector3.RIGHT, float(p.get("wtip", 0.0)))
		_turn_in(side + "Wing2", side + "Wing1", Vector3.UP, w.z * s)
		var near := hab if side == "Right" else 0.0
		var ti: Vector3 = p.TI; var to: Vector3 = p.TO; var ts: Vector3 = p.TS
		_feeler(side + "TentInner", ti.x, ti.y * s, ti.z)
		_feeler(side + "TentOuter", to.x + 0.35 * near, (to.y + 0.55 * near) * s, to.z - 0.5 * near)
		_turn_in(side + "TentSide1", "Head", Vector3.BACK, ts.x * s)
		_turn_in(side + "TentSide1", "Head", Vector3.UP, -ts.y * s)
		_turn_in(side + "TentSide2", "Head", Vector3.BACK, ts.z * s)
		_turn_in(side + "TentSide3", "Head", Vector3.BACK, ts.z * s)
		_turn_in(side + "TentBack1", "Spine2", Vector3.BACK, ts.x * 0.8 * s)
		_turn_in(side + "TentBack2", "Spine2", Vector3.BACK, ts.z * s)
	var tail: Vector2 = p.tail
	_turn_in("Tail1", "Hips", Vector3.RIGHT, tail.x)
	_turn_in("Tail1", "Hips", Vector3.UP, tail.y)
	# lengths last: a stretched bone carries its children with it
	var stretch := 1.0 + reach
	if tug_length > 0.0: stretch = maxf(1.0, tug_length / face_rest)
	for side in ["Left", "Right"]:
		if absf(span) > 0.001: sk.set_bone_pose_scale(bones[side + "Wing1"], Vector3.ONE * (1.0 + span))
		if absf(stretch - 1.0) > 0.001:
			for chain in ["TentInner1", "TentOuter1"]: sk.set_bone_pose_scale(bones[side + chain], Vector3(1.0, stretch, 1.0))

func _feeler(chain: String, lift: float, spread: float, curl: float) -> void:
	_turn_in(chain + "1", "Head", Vector3.BACK, spread)
	_turn_in(chain + "1", "Head", Vector3.RIGHT, -lift)
	_turn_in(chain + "2", "Head", Vector3.RIGHT, -curl)
	_turn_in(chain + "3", "Head", Vector3.RIGHT, -curl)

# Arms: the world's frame, or his own once "body" is up.
func _dir(v: Vector3, side: String) -> Vector3:
	var w := Vector3(v.x, v.y, v.z * (-1.0 if side == "Left" else 1.0))
	if _body > 0.0: w = _frame * w
	return (sk.global_basis.inverse() * Vector3(w.x * actor.facing, w.y, w.z)).normalized()

func _ankle(side: String, a: Vector3) -> Vector3:
	var out := -1.0 if side == "Left" else 1.0
	var p := Vector3(a.x, a.y, a.z * out).rotated(Vector3.UP, _yaw)      # feet are placed in his own frame: they turn with him
	if _body > 0.0: p = Vector3(_hip.x * _body, hip_height + _hip.y * _body, 0) + _frame * (p - Vector3(0, hip_height, 0))
	if actor.is_grounded(): p.y = maxf(p.y, G + 0.004)      # on the floor a foot is never asked to go under it
	return sk.global_transform.affine_inverse() * (actor.global_position + Vector3(p.x * actor.facing, p.y, p.z))

# The shared leg keeps a knee at least 24 cm from the hip, which is longer than his whole leg.
func _leg(side: String, ankle: Vector3) -> void:
	var goal := _ankle(side, ankle)
	var up: int = bones[side + "UpLeg"]; var low: int = bones[side + "Leg"]; var foot: int = bones[side + "Foot"]
	var hip := sk.get_bone_global_pose(up).origin
	var thigh: float = rest[side + "UpLeg"].origin.distance_to(rest[side + "Leg"].origin)
	var shin: float = rest[side + "Leg"].origin.distance_to(rest[side + "Foot"].origin)
	var line := goal - hip
	var d := clampf(line.length(), (thigh + shin) * 0.42, (thigh + shin) * 0.999)
	line = line.normalized()
	var out := -1.0 if side == "Left" else 1.0
	# the knee's forward turns with the thigh (as in rig_poses.gd), so it never folds backwards
	var pole := line.cross(Vector3.RIGHT)
	var sure := pole.length()
	pole = pole + Vector3(0, 0, 1.0 - sure) * 0.6 + Vector3(-out * 0.10, 0, 0)
	pole = (pole - line * pole.dot(line)).normalized()
	var along := (thigh * thigh - shin * shin + d * d) / (2.0 * d)
	var knee := hip + line * along + pole * sqrt(maxf(0.0, thigh * thigh - along * along))
	_aim(side + "UpLeg", side + "Leg", (knee - hip).normalized())
	_aim(side + "Leg", side + "Foot", (hip + line * d - sk.get_bone_global_pose(low).origin).normalized())
	# A planted foot lies flat on the floor; a raised one follows its shin.
	var t := sk.get_bone_global_pose(foot)
	var level: Basis = Basis(Vector3.RIGHT, float(_pose_feet.get(side[0] + "P", 0.0))) * rest[side + "Foot"].basis
	var carried := t.basis
	var free := maxf(_body, smoothstep(0.05, 0.16, ankle.y - G))
	t.basis = Basis(level.get_rotation_quaternion().slerp(carried.get_rotation_quaternion(), free))
	sk.set_bone_global_pose(foot, t)

# His hand is a mitten on a stub: it follows the forearm.
func _aim_hand(_side: String, _dir_: Vector3) -> void:
	pass

func _fingers(_curl: float) -> void:
	pass

# Turn a bone about an axis that is fixed to another bone.
func _turn_in(bone: String, frame: String, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0005: return
	var f: Basis = (sk.get_bone_global_pose(bones[frame]).basis.orthonormalized()) * (rest[frame].basis as Basis).inverse()
	_turn(bone, (f * axis).normalized(), angle)

# Where the tips of the face tentacles are, in the world (for the Tug and the Flick).
func feeler_tip() -> Vector3:
	var a: Vector3 = sk.get_bone_global_pose(bones.LeftTentInner3).origin
	var b: Vector3 = sk.get_bone_global_pose(bones.RightTentInner3).origin
	var root: Vector3 = (sk.get_bone_global_pose(bones.LeftTentInner1).origin + sk.get_bone_global_pose(bones.RightTentInner1).origin) * 0.5
	var mid := (a + b) * 0.5
	return sk.global_transform * (mid + (mid - root).normalized() * 0.08 * maxf(1.0, (mid - root).length() / 0.21))

func feeler_root() -> Vector3:
	return sk.global_transform * ((sk.get_bone_global_pose(bones.LeftTentInner1).origin + sk.get_bone_global_pose(bones.RightTentInner1).origin) * 0.5)
