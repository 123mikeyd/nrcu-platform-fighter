extends "res://newcomers/rig_poses.gd"
# Adolan's body: two discs on noodle legs, carrying a horn as long as he is tall. Poses are
# written in real metres for his own proportions. Besides the shared pose words he has:
#   SD  where the bell of the horn points (forward, up, toward the camera)
#   SS  metres the shaft has slid through his fist, bell-ward       SM  0-1, mouthpiece brought to his mouth
#   BT  belly and head tipped toward the opponent, in the picture   HT  the head alone, the same way
#   T   all of him tipped toward the opponent about his hips, feet staying where they are
#   W   the whole of him turned like a wheel, forward is +          LT RT  toes turned the way he travels, 0-1
#   HY  his eye turned toward the crowd
const G := 0.078       # planted ankle
const TAIL := 0.744    # fist to the narrow end, when the horn is carried
const BELL := 1.006    # fist to the rim of the bell
var size := 1.0        # his brothers are the same rig, smaller
var hub := 0.86        # the height he wheels about
var spear := -1
var belly := -1
var spin := 0.0        # how far the spiral on his belly has turned
var grip_axis := Vector3.UP
var grip_at := Vector3.ZERO
var spear_rest := Transform3D.IDENTITY
var mouth := Vector3(-0.16, 0.95, 0.09)    # rest space: the low rim of his face, on the horn's side
var plant = null                       # a point in the world the narrow end stays on (the vault)
var _p := {}
var _level := Basis.IDENTITY           # undoes T, so planted feet stay flat

func setup(a) -> void:
	super(a)
	reach_scale = 1.0
	ankle_lift = 0.0
	spear = sk.find_bone(H + "Spear")
	spear_rest = sk.get_bone_rest(spear)
	belly = sk.find_bone(H + "Belly")
	var hand: Transform3D = rest.RightHand
	var s := sk.get_bone_global_rest(spear)
	grip_axis = (hand.basis.inverse() * s.basis.y).normalized()
	grip_at = hand.affine_inverse() * s.origin

func _write(p: Dictionary) -> void:
	# The shared launch tumble turns him as his own wheel does, once the horn is in his fist, so the horn turns with him.
	if absf(float(p.get("spin", 0.0))) > 0.0005:
		p = p.duplicate()
		p.W = float(p.get("W", 0.0)) + float(p.spin)
		p.spin = 0.0
	_p = p
	super(p)
	_carry(p)
	if belly >= 0: sk.set_bone_pose_rotation(belly, sk.get_bone_rest(belly).basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, spin * actor.facing))
	var w: float = p.get("W", 0.0)
	if absf(w) > 0.0005:
		var m: Node3D = actor.model
		var pivot := Vector3(m.position.x, hub + m.position.y, 0)
		m.transform = Transform3D(Basis(Vector3.BACK, -w), pivot) * Transform3D(Basis.IDENTITY, -pivot) * m.transform
		if aerial.on: _horn_off_floor()

# Turning over close to the ground, the low end of the horn would dip under it: the shaft slides
# through his fist toward the high end until it clears.
func _horn_off_floor() -> void:
	var t := sk.global_transform * sk.get_bone_global_pose(spear)
	var axis := t.basis.y.normalized()
	if absf(axis.y) < 0.12: return
	var tail: float = t.origin.y - axis.y * TAIL * size
	var bell: float = t.origin.y + axis.y * BELL * size
	var under: float = aerial.floor_y + 0.03 - minf(tail, bell)
	if under <= 0.0: return
	var push: float = minf(under / absf(axis.y), 0.9 * size) * (1.0 if tail < bell else -1.0)
	sk.set_bone_pose_position(spear, sk.get_bone_pose_position(spear) + spear_rest.basis.y.normalized() * push / size)
	sk.force_update_all_bone_transforms()

func _ankle(side: String, a: Vector3) -> Vector3:
	var out := -1.0 if side == "Left" else 1.0
	var p := Vector3(a.x, a.y, a.z * out)
	if body_feet.has(_now): p = p.rotated(Vector3.UP, _yaw - float(stand.yaw))
	return sk.global_transform.affine_inverse() * (actor.global_position + Vector3(p.x * actor.facing, p.y, p.z) * size)

func _tip_pelvis() -> void: pass     # his legs are far too short to need it

func _turn(bone: String, axis: Vector3, angle: float) -> void:
	if bone == "Spine" and axis == Vector3.UP:
		_level = Basis.IDENTITY
		var tip: float = _p.get("T", 0.0)
		if absf(tip) > 0.0005:
			var m: Node3D = actor.model
			var before := sk.global_basis
			var pivot := Vector3(m.position.x, (rest.Hips as Transform3D).origin.y + m.position.y, 0)
			m.transform = Transform3D(Basis(Vector3.BACK, -tip), pivot) * Transform3D(Basis.IDENTITY, -pivot) * m.transform
			_level = sk.global_basis.inverse() * before
	super(bone, axis, angle)
	if bone == "Spine1" and axis == Vector3.RIGHT and absf(_p.get("BT", 0.0)) > 0.0005: super("Spine", Vector3.BACK, -float(_p.BT))
	if bone == "Head" and axis == Vector3.RIGHT:
		if absf(_p.get("HY", 0.0)) > 0.0005: super("Head", Vector3.UP, -float(_p.HY))
		if absf(_p.get("HT", 0.0)) > 0.0005: super("Head", Vector3.BACK, -float(_p.HT))

# The shared solver will not fold a leg shorter than 24 cm; his whole leg is 27.
func _leg(side: String, ankle: Vector3) -> void:
	var out := -1.0 if side == "Left" else 1.0
	var goal := _ankle(side, ankle)
	var up: int = bones[side + "UpLeg"]; var low: int = bones[side + "Leg"]; var foot: int = bones[side + "Foot"]
	var hip := sk.get_bone_global_pose(up).origin
	var thigh: float = rest[side + "UpLeg"].origin.distance_to(rest[side + "Leg"].origin)
	var shin: float = rest[side + "Leg"].origin.distance_to(rest[side + "Foot"].origin)
	var line := goal - hip
	var d := clampf(line.length(), 0.075, (thigh + shin) * 0.999)
	line = line.normalized()
	var pole := line.cross(Vector3.RIGHT)
	var sure := pole.length()
	pole = pole + Vector3(0, 0, 1.0 - sure) * 0.6 + Vector3(-out * 0.12, 0, 0)
	pole = (pole - line * pole.dot(line)).normalized()
	var along := (thigh * thigh - shin * shin + d * d) / (2.0 * d)
	var knee := hip + line * along + pole * sqrt(maxf(0.0, thigh * thigh - along * along))
	_aim(side + "UpLeg", side + "Leg", (knee - hip).normalized())
	_aim(side + "Leg", side + "Foot", (hip + line * d - sk.get_bone_global_pose(low).origin).normalized())
	# His curled toes point out to the sides. They droop when a foot leaves the floor, and a
	# move may turn them to point the way he is going.
	var toe: Vector3 = (rest[side + "ToeBase"].origin - rest[side + "Foot"].origin) * Vector3(1, 0, 1)
	toe = toe.normalized()
	var way := sk.global_basis.inverse() * Vector3(actor.facing, 0, 0)
	way = (way * Vector3(1, 0, 1)).normalized()
	var swing := toe.signed_angle_to(way, Vector3.UP) * float(_p.get(side[0] + "T", 0.0))
	var droop: float = float(_p.get(side[0] + "P", 0.0)) + clampf((ankle.y - G - 0.02) * 4.0, 0.0, 0.6)
	var t := sk.get_bone_global_pose(foot)
	t.basis = _level * Basis(Vector3.UP, swing) * Basis(Vector3.UP.cross(toe), droop) * rest[side + "Foot"].basis
	sk.set_bone_global_pose(foot, t)

# The horn. The fist turns until the shaft lies along SD, then the shaft slides through it.
func _carry(p: Dictionary) -> void:
	var want := _dir(p.SD, "Right")
	var slide: float = p.SS
	var hand := sk.get_bone_global_pose(bones.RightHand)
	var blow: float = p.get("SM", 0.0)
	if blow > 0.001:
		var lips: Vector3 = sk.get_bone_global_pose(bones.Head) * ((rest.Head as Transform3D).affine_inverse() * mouth)
		var to_bell := (hand * grip_at - lips)
		want = want.slerp(to_bell.normalized(), blow).normalized()
		slide = lerpf(slide, TAIL - to_bell.length(), blow)
	if plant != null:
		var to_bell: Vector3 = hand * grip_at - sk.global_transform.affine_inverse() * (plant as Vector3)
		want = to_bell.normalized()
		slide = TAIL - to_bell.length()
	var now := (hand.basis * grip_axis).normalized()
	if now.dot(want) > -0.999: hand.basis = Basis(Quaternion(now, want)) * hand.basis
	else: hand.basis = Basis(now.cross(Vector3.UP).normalized() if absf(now.y) < 0.9 else Vector3.RIGHT, PI) * hand.basis
	sk.set_bone_global_pose(bones.RightHand, hand)
	# Neither end goes into the floor: the shaft slides until it clears.
	if airy < 0.5 and absf(want.y) > 0.2:
		var world := sk.global_transform
		var at: Vector3 = world * (hand * grip_at)
		var up: Vector3 = (world.basis * want).normalized()
		var floor_y: float = actor.global_position.y + 0.012 * size
		var low := minf(at.y + up.y * (slide - TAIL) * size, at.y + up.y * (slide + BELL) * size)
		if low < floor_y: slide += (floor_y - low) / (up.y * size)
	sk.set_bone_pose_position(spear, spear_rest.origin + spear_rest.basis.y.normalized() * slide)
	sk.force_update_all_bone_transforms()

# A taunt moves his arms after the pose is written; this stands the horn back where it belongs.
func carry_again() -> void:
	if not _p.is_empty(): _carry(_p)

# Where the two ends of the horn are, in the world.
func horn_end(bell: bool) -> Vector3:
	var t := sk.global_transform * sk.get_bone_global_pose(spear)
	return t.origin + t.basis.y.normalized() * (BELL if bell else -TAIL) * size
func horn_grip() -> Vector3:
	return (sk.global_transform * sk.get_bone_global_pose(spear)).origin

# ---------------- getting about ----------------
# His legs are a sixth of his height, so he cannot stride: he bounds. Each step is a leap with
# both feet off the ground, a quick touch, and the horn carried upright like a standard.
func _bob(at: float, down: float, dip: float, hop: float) -> float:
	var s := fposmod(at, 0.5) * 2.0
	var touch := minf(down * 2.0, 0.9)
	return -dip * sin(PI * s / touch) if s < touch else hop * sin(PI * (s - touch) / (1.0 - touch))

func _gait(delta: float, speed: float) -> Dictionary:
	speed /= size          # a brother's legs are shorter still
	var jog := smoothstep(1.6, 6.0, speed)
	var sprint := smoothstep(float(gait.jog) + 0.3, float(gait.sprint), speed)
	var length := lerpf(lerpf(0.30, 0.46, clampf(speed / 1.6, 0, 1)), lerpf(3.3, 4.3, sprint), jog)
	var front := lerpf(0.06, lerpf(0.10, 0.12, sprint), jog)
	var behind := lerpf(0.07, lerpf(0.13, 0.15, sprint), jog)
	var down := clampf((front + behind) / length, 0.10, 0.62)
	stride = fposmod(stride + speed * delta / length, 1.0)
	var dip := lerpf(0.008, 0.045, jog)
	var hop := lerpf(0.0, lerpf(0.12, 0.17, sprint), jog)
	var stretch := lerpf(0.0, lerpf(0.07, 0.10, sprint), jog)
	var kick := lerpf(0.03, 0.07, jog)
	var body := _bob(stride, down, dip, hop)
	var out := {"GW": 1.0}
	for side in ["L", "R"]:
		var p := fposmod(stride + (0.5 if side == "R" else 0.0), 1.0)
		var x: float; var y: float; var pitch: float
		if p < down:
			var u := p / down
			x = lerpf(front, -behind, u); y = G
			pitch = lerpf(-0.25 * jog, 0.5, smoothstep(0.4, 1.0, u))
		else:
			var u := (p - down) / (1.0 - down)
			x = lerpf(-behind, front, smoothstep(0.0, 1.0, u)) - stretch * sin(TAU * u)
			y = G + maxf(0.0, body) * 0.8 + kick * sin(PI * pow(u, 0.75))
			pitch = lerpf(0.5, -0.25 * jog, smoothstep(0.2, 0.9, u))
		out[side + "K"] = Vector3(x, y, 0.05)
		out[side + "P"] = pitch
	var turn := cos(TAU * stride)       # 1 as the left foot lands in front
	var air := maxf(0.0, body) / maxf(hop, 0.001)
	out.hip = Vector2(lerpf(0.0, 0.03, jog), -0.012 + body)
	out.lean = 0.0
	out.T = lerpf(0.04, lerpf(0.22, 0.36, sprint), jog) - 0.05 * air * jog
	out.HT = -lerpf(0.0, 0.08, jog) + 0.06 * air * jog
	out.yaw = lerpf(float(stand.yaw), lerpf(-0.86, -0.74, sprint), jog)
	out.twist = lerpf(0.05, 0.16, jog) * turn
	out.head = 0.0
	_pelvis = Vector2(-lerpf(0.06, 0.12, jog) * turn, 0.03 * sin(TAU * stride)) * float(gait.sway)
	out.LT = jog; out.RT = jog * 0.85
	# The free arm pumps against the legs. The other carries the horn and only rides the bounce.
	var swing := (lerpf(0.1, 0.0, jog) + lerpf(0.35, lerpf(0.85, 1.05, sprint), jog) * -turn) * float(gait.arm)
	var bend := lerpf(0.3, 1.25 - 0.3 * turn, jog)
	out.LA = Vector3(sin(swing), -cos(swing), 0.12)
	out.LF = Vector3(sin(swing + bend), -cos(swing + bend), 0.0)
	out.LH = Vector3(sin(swing + bend), -cos(swing + bend), 0.0)
	out.RA = (stand.RA as Vector3).lerp(Vector3(-0.30 + 0.12 * turn, -0.80, 0.50), jog)
	out.RF = (stand.RF as Vector3).lerp(Vector3(-0.15 + 0.10 * turn, 0.55, 0.80), jog)
	out.SD = Vector3(-lerpf(0.0, lerpf(0.16, 0.30, sprint), jog) + 0.07 * air * jog, 1.0, 0.04)
	out.SS = lerpf(float(stand.SS), 0.12, jog)
	return out
