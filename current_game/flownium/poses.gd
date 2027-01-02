extends RefCounted
## Flownium's body, posed in code by BONE NAME on the shared 24-bone skeleton (no clips).
## Nothing here knows which mesh is worn: sizes that belong to a mesh (fist, scale) come from the
## body file of the stage (flownium/bodies/stage_N.json) through actor.body.
##
## A pose is a Dictionary of channels, all in the fighter's own frame:
##   x = toward the way he faces, y = up, z = toward the camera (his right side).
##   turn        how far the chest is opened to the camera (0 = pure profile)
##   spin        whole-body turn about the vertical, limbs turn with it (spins)
##   flip        whole-body forward somersault angle about the hips (tumbles)
##   hip         Vector3 pelvis offset in metres (forward, up, to camera) from the standing rest
##   hipr        Vector3 pelvis (pitch forward, turn to camera, tilt to camera)
##   lean twist side   chest against the pelvis: forward, turned to camera, tilted to camera
##   head        Vector3 (nod down, turn to camera, tilt to camera)
##   LK RK       ankle targets: (forward, height above the floor, to camera)
##   LP RP       toes pointed down (radians) when the foot is planted
##   LA LF RA RF upper-arm and forearm directions;  LH RH optional hand direction (ZERO = follows forearm)
##   air         1 = do not hold him on the floor
const DIRS := ["LA", "LF", "RA", "RF", "LH", "RH"]
const BASE := {"turn": 0.42, "spin": 0.0, "flip": 0.0, "hip": Vector3.ZERO, "hipr": Vector3.ZERO, "lean": 0.0, "twist": 0.0, "side": 0.0,
	"head": Vector3.ZERO, "LK": Vector3(0.22, 0, -0.13), "RK": Vector3(-0.22, 0, 0.15), "LP": 0.0, "RP": 0.0,
	"LA": Vector3(0.1, -1, -0.3), "LF": Vector3(0.3, -1, -0.1), "RA": Vector3(-0.1, -1, 0.3), "RF": Vector3(0.3, -1, 0.1),
	"LH": Vector3.ZERO, "RH": Vector3.ZERO, "air": 0.0}
var actor
var sk: Skeleton3D
var model: Node3D
var id := {}
var rest: Array[Transform3D] = []
var local: Array[Transform3D] = []
var parent: Array[int] = []
var G: Array[Transform3D] = []
var sk_in_model := Transform3D.IDENTITY
var conv := Transform3D.IDENTITY     # skeleton space -> fighter frame, before spin and flip
var thigh := 0.4
var shin := 0.4
var ankle := 0.15
var toe := 0.06
var last := {}                         # the pose that was written this frame
var floor_shift := 0.0
var unit := 0.01                       # skeleton units to metres
var size := 1.0                        # the worn body's scale

func setup(a, m: Node3D, s: Skeleton3D) -> void:
	actor = a; model = m; sk = s
	for i in sk.get_bone_count():
		id[sk.get_bone_name(i)] = i
		rest.append(sk.get_bone_global_rest(i)); local.append(sk.get_bone_rest(i)); parent.append(sk.get_bone_parent(i))
	G.resize(rest.size())
	sk_in_model = model.global_transform.affine_inverse() * sk.global_transform if model.is_inside_tree() else _chain()
	unit = sk_in_model.basis.get_scale().y
	var u := unit
	thigh = rest[id.LeftUpLeg].origin.distance_to(rest[id.LeftLeg].origin) * u
	shin = rest[id.LeftLeg].origin.distance_to(rest[id.LeftFoot].origin) * u
	ankle = rest[id.LeftFoot].origin.y * u
	toe = rest[id.LeftToeBase].origin.y * u

func _chain() -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = sk
	while n != model: t = (n as Node3D).transform * t; n = n.get_parent()
	return t

static func full(over: Dictionary, from := BASE) -> Dictionary:
	var p := from.duplicate()
	for k in over: p[k] = over[k]
	return p

static func blend(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	if w <= 0.0: return a
	var out := a.duplicate()
	for k in b:
		if not a.has(k) or w >= 1.0: out[k] = b[k]; continue
		var x = a[k]; var y = b[k]
		if k in DIRS:
			var xv: Vector3 = x; var yv: Vector3 = y
			if xv == Vector3.ZERO or yv == Vector3.ZERO: out[k] = yv if w > 0.5 else xv
			else: out[k] = xv.normalized().slerp(yv.normalized(), w) if xv.normalized().dot(yv.normalized()) > -0.999 else xv.lerp(yv, w)
		elif x is Vector3: out[k] = (x as Vector3).lerp(y, w)
		else: out[k] = lerpf(float(x), float(y), w)
	return out

## A move is [[time, {channels}], ...]; null means "whatever the body was doing". Channels a key does not
## name keep the body's own motion (stance, air pose), so the feet stay where the stance put them.
static func keyed(base: Dictionary, keys: Array, clock: float) -> Dictionary:
	var i := 0
	while i < keys.size() - 2 and clock >= keys[i + 1][0]: i += 1
	var a: Dictionary = base if keys[i][1] == null else blend(base, keys[i][1], 1.0)
	var b: Dictionary = base if keys[i + 1][1] == null else blend(base, keys[i + 1][1], 1.0)
	var span: float = keys[i + 1][0] - keys[i][0]
	var u := clampf((clock - keys[i][0]) / maxf(span, 0.0001), 0, 1)
	var ease_kind: String = keys[i + 1][2] if keys[i + 1].size() > 2 else ("snap" if keys[i + 1][1] != null and span < 0.12 else "smooth")
	match ease_kind:
		"snap": u = 1.0 - pow(1.0 - u, 2.4)
		"wind": u = u * u
		"line": pass
		_: u = smoothstep(0, 1, u)
	return blend(a, b, u)

# ---------------- frames ----------------
func _rot(pitch: float, yaw: float, roll: float) -> Basis:   # fighter-frame turn, as a skeleton-space rotation
	var r := Basis(Vector3.UP, -yaw) * Basis(Vector3.BACK, -pitch) * Basis(Vector3.RIGHT, roll)
	var c := conv.basis.orthonormalized()
	return c.inverse() * r * c

func _d(v: Vector3) -> Vector3:
	return (conv.basis.orthonormalized().inverse() * v).normalized()

func _p(v: Vector3) -> Vector3:
	return conv.affine_inverse() * v

func at(bone: String) -> Vector3:            # this frame, in the fighter's frame (before spin and flip)
	return conv * G[id[bone]].origin

func _carry(i: int) -> void:
	G[i] = G[parent[i]] * local[i] if parent[i] >= 0 else local[i]

static func _frame(d: Vector3, h: Vector3) -> Basis:
	h = (h - d * h.dot(d)).normalized()
	return Basis(d, h, d.cross(h))

# Two segments and their hinge. The upper bone rolls so the crook of the joint faces the fold.
func _two(up: int, low: int, end: int, d1: Vector3, d2: Vector3, hinge: Vector3) -> Basis:
	var r1 := (rest[low].origin - rest[up].origin).normalized()
	var r2 := (rest[end].origin - rest[low].origin).normalized()
	var rh := r1.cross(r2).normalized()
	var turn1 := _frame(d1, hinge) * _frame(r1, rh).inverse()
	var turn2 := _frame(d2, hinge) * _frame(r2, rh).inverse()
	G[up] = Transform3D(turn1 * rest[up].basis, (G[parent[up]] * local[up]).origin)
	G[low] = Transform3D(turn2 * rest[low].basis, G[up] * local[low].origin)
	G[end] = Transform3D(turn2 * rest[end].basis, G[low] * local[end].origin)
	return turn2

func _arm(side: String, upper: Vector3, fore: Vector3, hand: Vector3) -> void:
	var s := -1.0 if side == "Left" else 1.0
	_carry(id[side + "Shoulder"])
	var d1 := _d(upper); var d2 := _d(fore)
	var cross := d1.cross(d2)
	# A straight arm has no fold: keep the elbow pointing down and out, crook up and forward.
	var hint := _d(Vector3(0.5, 0.75, -0.35 * s))
	var spare := d1.cross(hint - d1 * hint.dot(d1)).normalized()
	var hinge := spare
	if cross.length() > 0.02:
		var w := smoothstep(0.03, 0.30, cross.length())
		hinge = spare.lerp(cross.normalized(), w).normalized() if spare.dot(cross.normalized()) > -0.3 else cross.normalized()
	var turn := _two(id[side + "Arm"], id[side + "ForeArm"], id[side + "Hand"], d1, d2, hinge)
	if hand != Vector3.ZERO:
		var h: int = id[side + "Hand"]
		var bend := Quaternion(d2, _d(hand))
		if bend.get_angle() > 1.25: bend = Quaternion(bend.get_axis(), 1.25)
		G[h] = Transform3D(Basis(bend) * G[h].basis, G[h].origin)

func _leg(side: String, goal_at: Vector3, point: float) -> void:
	var s := -1.0 if side == "Left" else 1.0
	var up: int = id[side + "UpLeg"]; var low: int = id[side + "Leg"]; var foot: int = id[side + "Foot"]; var tip: int = id[side + "ToeBase"]
	var hip := (G[id.Hips] * local[up]).origin
	var goal := _p(goal_at + Vector3(0, ankle * size, 0))
	var a := thigh / unit; var b := shin / unit
	var line := goal - hip
	var d := clampf(line.length(), absf(a - b) + 0.3 * a, (a + b) * 0.999)
	line = line.normalized()
	var lateral := (G[id.Hips].basis * (rest[id.Hips].basis.inverse() * Vector3.RIGHT)).normalized()
	var pole := line.cross(lateral)
	var sure := pole.length()
	pole = pole + _d(Vector3(1, 0, 0)) * (1.0 - sure) * 0.6 + lateral * (-s * 0.14)
	pole = (pole - line * pole.dot(line)).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var knee := hip + line * along + pole * sqrt(maxf(0.0, a * a - along * along))
	var d1 := (knee - hip).normalized(); var d2 := (hip + line * d - knee).normalized()
	var turn := _two(up, low, foot, d1, d2, pole.cross(line).normalized())
	# A planted boot stays level; a raised foot is carried by its shin.
	var flat := Basis(Vector3.RIGHT, point) * rest[foot].basis
	var raised := smoothstep(0.22, 0.50, goal_at.y)
	G[foot] = Transform3D(Basis(flat.get_rotation_quaternion().slerp(G[foot].basis.orthonormalized().get_rotation_quaternion(), raised)), G[foot].origin)
	_carry(tip)
	# With the heel lifted the toes stay flat on the floor (he rolls onto the ball of the foot).
	if point > 0.0:
		G[tip] = Transform3D(Basis(rest[tip].basis.get_rotation_quaternion().slerp(G[tip].basis.orthonormalized().get_rotation_quaternion(), raised)), G[tip].origin)

# ---------------- writing a pose ----------------
func write(p: Dictionary) -> void:
	last = p
	size = actor.body_scale()
	var yaw: float = PI * 0.5 - float(p.turn)
	conv = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3.ZERO) * sk_in_model
	var hip: Vector3 = p.hip; var hr: Vector3 = p.hipr
	G[id.Hips] = Transform3D(_rot(hr.x, hr.y, hr.z) * rest[id.Hips].basis, rest[id.Hips].origin + conv.basis.inverse() * (hip * size))
	var part := _rot(float(p.lean) / 3.0, float(p.twist) / 3.0, float(p.side) / 3.0)
	for n in ["Spine02", "Spine01", "Spine"]:
		_carry(id[n]); G[id[n]] = Transform3D(part * G[id[n]].basis, G[id[n]].origin)
	var head: Vector3 = p.head
	_carry(id.neck); G[id.neck] = Transform3D(_rot(head.x * 0.4, head.y * 0.4, head.z * 0.4) * G[id.neck].basis, G[id.neck].origin)
	_carry(id.Head); G[id.Head] = Transform3D(_rot(head.x * 0.6, head.y * 0.6, head.z * 0.6) * G[id.Head].basis, G[id.Head].origin)
	_carry(id.head_end); _carry(id.headfront)
	_arm("Left", p.LA, p.LF, p.LH)
	_arm("Right", p.RA, p.RF, p.RH)
	_leg("Left", (p.LK as Vector3) * size, float(p.LP))
	_leg("Right", (p.RK as Vector3) * size, float(p.RP))
	# Nothing goes under the floor: boots, toes, knees, fists, elbows and head are held above it.
	floor_shift = 0.0
	if float(p.air) < 0.5 and actor.is_grounded() and absf(float(p.flip)) < 0.01:
		var low := 0.0
		for row in [["LeftFoot", ankle * size - 0.003], ["RightFoot", ankle * size - 0.003], ["LeftToeBase", toe * size - 0.003], ["RightToeBase", toe * size - 0.003],
				["LeftLeg", 0.085 * size], ["RightLeg", 0.085 * size], ["LeftForeArm", 0.07 * size], ["RightForeArm", 0.07 * size], ["Head", 0.13 * size]]:
			low = minf(low, at(row[0]).y - float(row[1]))
		for side in ["Left", "Right"]:
			var fist: Dictionary = actor.body.hands[side]
			low = minf(low, (conv * (G[id[side + "Hand"]] * Vector3(fist.at[0], fist.at[1], fist.at[2]))).y - float(fist.radius) * size)
		floor_shift = -low
	for i in G.size():
		var t: Transform3D = G[i] if parent[i] < 0 else G[parent[i]].affine_inverse() * G[i]
		sk.set_bone_pose_position(i, t.origin)
		sk.set_bone_pose_rotation(i, t.basis.orthonormalized().get_rotation_quaternion())
		sk.set_bone_pose_scale(i, Vector3.ONE)
	# The whole body: spin about the vertical, flip about the hips.
	var whole := Transform3D(Basis(Vector3.UP, yaw - float(p.spin)).scaled(Vector3.ONE * size), Vector3(0, floor_shift, 0))
	if absf(float(p.flip)) > 0.0001:
		var pivot := Vector3(0, 1.02 * size + hip.y * size, 0)
		whole = Transform3D(Basis(Vector3.BACK, -float(p.flip)), pivot) * Transform3D(Basis.IDENTITY, -pivot) * whole
	model.transform = whole
	sk.force_update_all_bone_transforms()
