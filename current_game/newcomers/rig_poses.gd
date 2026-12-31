extends "res://quark/poses.gd"
# Quark's code-posed body for any newcomer rig. Each fighter supplies its own stance and
# moves; bone lengths, ankle height and hand direction are read from the rig itself.
var stand := STAND.duplicate()
var run := RUN.duplicate()
var rise := RISE.duplicate()
var fall := FALL.duplicate()
var hurt := HURT.duplicate()
var crouch := CROUCH.duplicate()
var land := CROUCH.duplicate()     # the dip after a landing; shallower than a held crouch
var low_moves := []                # moves that start and end in the crouch while down is held
var dip := 0.0
var moves := {}
var bounce := 0.0          # idle bob in metres, for fighters who never stand still
var bounce_rate := 2.4
var reach_scale := 1.0     # her leg length over Quark's, so steps and crouches keep proportion
var ankle_lift := 0.0
var hand_dir := {}
var skirt                  # hinged skirt panels, when the rig has them
var body_feet := {}        # moves whose feet turn with the body (spins)
var _now := ""
var _yaw := 0.0
var _dt := 0.0
var _pose_feet := {}
# How she travels. Lengths in metres for a 0.70 m leg. "jog" is the held-direction speed.
var gait := {"jog": 8.8, "sprint": 11.4, "bounce": 1.0, "sway": 1.0, "arm": 1.0}
var _pelvis := Vector2.ZERO     # (turn, side tilt) this frame
# One hand resting on something worn on the head. Empty for most fighters.
var ear := {}                   # {"at": rest-space wrist, "point": rest-space fingertip, "free": [moves that need the hand]}
var ear_hold := 1.0

func setup(a) -> void:
	super(a)
	var leg: float = rest.LeftUpLeg.origin.distance_to(rest.LeftLeg.origin) + rest.LeftLeg.origin.distance_to(rest.LeftFoot.origin)
	reach_scale = leg / 0.69
	ankle_lift = rest.LeftFoot.origin.y - 0.148
	if preload("res://newcomers/skirt.gd").fits(sk):
		skirt = preload("res://newcomers/skirt.gd").new()
		skirt.setup(a, sk)
	for side in ["Left", "Right"]:
		hand_dir[side] = (rest[side + "Hand"].basis.inverse() * (rest[side + "Hand"].origin - rest[side + "ForeArm"].origin)).normalized()

func base_pose(delta: float) -> Dictionary:
	var grounded: bool = actor.is_grounded()
	var speed := absf(actor.velocity.x)
	pace = move_toward(pace, clampf(speed / 6.0, 0, 1) if grounded else 0.0, delta * 9.0)
	airy = move_toward(airy, 0.0 if grounded else 1.0, delta * 12.0)
	var ducking: bool = grounded and actor.crouch_held and (actor.move_name in low_moves or (speed < 0.5 and actor.move_name == ""))
	squat = move_toward(squat, 1.0 if ducking else 0.0, delta * 9.0)
	dip = move_toward(dip, 1.0 if grounded and actor.landing_lag > 0 else 0.0, delta * 11.0)
	ouch = move_toward(ouch, 1.0 if actor.hitstun > 0 else 0.0, delta * (30.0 if actor.hitstun > 0 else 7.0))
	var pose := stand.duplicate()
	pose.merge({"LP": 0.0, "RP": 0.0, "GW": 0.0})
	_pelvis = Vector2.ZERO
	var breath := sin(actor.frame_clock * bounce_rate)
	pose.lean += 0.018 * breath
	pose.hip += Vector2(0, -bounce * absf(sin(actor.frame_clock * bounce_rate)))
	pose.RF += Vector3(0, 0.035 * breath, 0)
	if grounded and speed > 0.15:
		pose = blend(pose, _gait(delta, speed), smoothstep(0.1, 1.6, speed))
	if dip > 0.0: pose = blend(pose, land, dip * 0.6)
	if squat > 0.0:
		pose = blend(pose, crouch, smoothstep(0.0, 1.0, squat))
		var nod := absf(sin(actor.frame_clock * bounce_rate)) * squat    # still on the beat down there
		pose.hip += Vector2(0, -bounce * 0.8 * nod)
		pose.head += 0.10 * nod if bounce > 0.0 else 0.0
	if airy > 0.0: pose = blend(pose, blend(rise, fall, smoothstep(2.5, -5.0, actor.velocity.y)), airy)
	if ouch > 0.0: pose = blend(pose, hurt, ouch)
	return air_shape(pose, delta)   # launched, or the second jump (quark/poses.gd)

func apply(delta: float, move: String, clock: float) -> void:
	var pose := base_pose(delta)
	if moves.has(move):
		var keys: Array = moves[move]
		var i := 0
		while i < keys.size() - 2 and clock >= keys[i + 1][0]: i += 1
		var a: Dictionary = pose if keys[i][1] == null else blend(pose, keys[i][1], 1.0)
		var b: Dictionary = pose if keys[i + 1][1] == null else blend(pose, keys[i + 1][1], 1.0)
		if keys[i][1] != null: a.GW = keys[i][1].get("GW", 0.0)
		if keys[i + 1][1] != null: b.GW = keys[i + 1][1].get("GW", 0.0)
		_pelvis *= 0.0
		var span: float = keys[i + 1][0] - keys[i][0]
		var u := clampf((clock - keys[i][0]) / span, 0, 1)
		pose = blend(a, b, 1.0 - pow(1.0 - u, 2.0) if keys[i + 1][1] != null and span < 0.12 else smoothstep(0, 1, u))
	_pose_feet = pose
	pose.hip *= reach_scale
	_now = move
	_yaw = pose.yaw
	_dt = delta
	_write(pose)

# In a spin the arms turn with the body too.
func _dir(v: Vector3, side: String) -> Vector3:
	if not body_feet.has(_now): return super(v, side)
	var w := Vector3(v.x, v.y, v.z * (-1.0 if side == "Left" else 1.0)).rotated(Vector3.UP, _yaw - float(stand.yaw))
	return (sk.global_basis.inverse() * Vector3(w.x * actor.facing, w.y, w.z)).normalized()

func _write(p: Dictionary) -> void:
	super(p)
	if not ear.is_empty(): _hold_ear()
	if skirt: skirt.solve(_dt)

func _ankle(side: String, a: Vector3) -> Vector3:
	var out := -1.0 if side == "Left" else 1.0
	var p := Vector3(a.x * reach_scale, 0.148 + (a.y - 0.148) * reach_scale + ankle_lift, a.z * out)
	if body_feet.has(_now): p = p.rotated(Vector3.UP, _yaw - float(stand.yaw))
	return sk.global_transform.affine_inverse() * (actor.global_position + Vector3(p.x * actor.facing, p.y, p.z))

# A hip only folds so far. Past that the pelvis tips with the leg, as in a real high kick.
var _tipped := false
func _turn(bone: String, axis: Vector3, angle: float) -> void:
	if bone == "Spine" and axis == Vector3.UP:
		_sway_pelvis()
		_tip_pelvis()
	super(bone, axis, angle)

func _tip_pelvis() -> void:
	if _pose_feet.is_empty(): return
	var tip := 0.0
	for side in ["Left", "Right"]:
		var line: Vector3 = _ankle(side, _pose_feet[side[0] + "K"]) - sk.get_bone_global_pose(bones[side + "UpLeg"]).origin
		if line.length() < 0.35: continue
		var swing := atan2(line.z, -line.y)     # 0 hanging, + forward, - behind
		if swing > 1.15: tip = maxf(tip, minf(swing - 1.15, 1.3))
		elif swing < -0.6 and swing > -2.4: tip = minf(tip, maxf(swing + 0.6, -0.8))
	if absf(tip) < 0.001: return
	var t := sk.get_bone_global_pose(bones.Hips)
	t.basis = Basis(Vector3.RIGHT, -tip) * t.basis
	sk.set_bone_global_pose(bones.Hips, t)
	sk.force_update_all_bone_transforms()
	# The chest keeps the lean the pose asked for.
	var s := sk.get_bone_global_pose(bones.Spine)
	s.basis = Basis(Vector3.RIGHT, tip * 0.75) * s.basis
	sk.set_bone_global_pose(bones.Spine, s)
	sk.force_update_all_bone_transforms()

# Like Quark's leg, but the knee's forward turns with the thigh. Quark's aims every knee at the
# opponent, which folds it backwards once the foot is above the hip.
func _leg(side: String, ankle: Vector3) -> void:
	var out := -1.0 if side == "Left" else 1.0
	var goal := _ankle(side, ankle)
	var up: int = bones[side + "UpLeg"]; var low: int = bones[side + "Leg"]; var foot: int = bones[side + "Foot"]
	var hip := sk.get_bone_global_pose(up).origin
	var thigh: float = rest[side + "UpLeg"].origin.distance_to(rest[side + "Leg"].origin)
	var shin: float = rest[side + "Leg"].origin.distance_to(rest[side + "Foot"].origin)
	var line := goal - hip
	var d := clampf(line.length(), 0.24, (thigh + shin) * 0.999)
	line = line.normalized()
	var pole := line.cross(Vector3.RIGHT)
	var sure := pole.length()
	pole = pole + Vector3(0, 0, 1.0 - sure) * 0.6 + Vector3(-out * 0.12, 0, 0)
	pole = (pole - line * pole.dot(line)).normalized()
	var along := (thigh * thigh - shin * shin + d * d) / (2.0 * d)
	var knee := hip + line * along + pole * sqrt(maxf(0.0, thigh * thigh - along * along))
	_aim(side + "UpLeg", side + "Leg", (knee - hip).normalized())
	_aim(side + "Leg", side + "Foot", (hip + line * d - sk.get_bone_global_pose(low).origin).normalized())
	# Planted shoes stay level; a raised foot follows its shin.
	var t := sk.get_bone_global_pose(foot)
	var level: Basis = Basis(Vector3.RIGHT, lerpf(clampf((ankle.y - 0.16) * 1.7, 0.0, 0.75), _pose_feet.get(side[0] + "P", 0.0), _pose_feet.get("GW", 0.0))) * rest[side + "Foot"].basis
	var carried := t.basis
	t.basis = Basis(level.get_rotation_quaternion().slerp(carried.get_rotation_quaternion(), smoothstep(0.25, 0.55, ankle.y)))
	sk.set_bone_global_pose(foot, t)

func _aim_hand(side: String, dir: Vector3) -> void:
	var id: int = bones[side + "Hand"]
	var t := sk.get_bone_global_pose(id)
	var bend := Quaternion((t.basis * hand_dir[side]).normalized(), dir)
	if bend.get_angle() > 1.1: bend = Quaternion(bend.get_axis(), 1.1)
	t.basis = Basis(bend) * t.basis
	sk.set_bone_global_pose(id, t)

# ---------------- walking and running ----------------
# One full pair of steps. A planted foot moves back at exactly ground speed. Speed is gained
# with longer strides and time in the air, not by pedalling faster.
func _gait(delta: float, speed: float) -> Dictionary:
	var jog := smoothstep(1.6, 6.0, speed)                               # 0 walk, 1 running
	var sprint := smoothstep(float(gait.jog) + 0.3, float(gait.sprint), speed)
	var length := lerpf(lerpf(0.95, 1.35, clampf(speed / 1.6, 0, 1)), lerpf(3.25, 3.95, sprint), jog)
	var front := lerpf(0.27, lerpf(0.27, 0.32, sprint), jog)
	var behind := lerpf(0.33, lerpf(0.42, 0.47, sprint), jog)
	var down := clampf((front + behind) / length, 0.12, 0.62)
	stride = fposmod(stride + speed * delta / length, 1.0)
	var rise := lerpf(0.055, 0.12, jog)
	var kick := lerpf(0.06, lerpf(0.27, 0.36, sprint), jog)
	var out := {"GW": 1.0}
	for side in ["L", "R"]:
		var p := fposmod(stride + (0.5 if side == "R" else 0.0), 1.0)
		var x: float; var y: float; var pitch: float
		if p < down:
			var u := p / down
			x = lerpf(front, -behind, u)
			y = rise * smoothstep(0.5, 1.0, u)
			pitch = lerpf(lerpf(-0.30, -0.08, jog) * (1.0 - smoothstep(0.0, 0.18, u)), 0.75, smoothstep(0.5, 1.0, u))
		else:
			var u := (p - down) / (1.0 - down)
			var pull := -(front + behind) / down * (1.0 - down) * lerpf(0.45, 0.24, jog)   # leaves and meets the floor already moving with it
			var u2 := u * u; var u3 := u2 * u
			x = -behind * (2 * u3 - 3 * u2 + 1) + front * (3 * u2 - 2 * u3) + pull * (u3 - 2 * u2 + u) + pull * (u3 - u2)
			y = rise * (1.0 - smoothstep(0.0, 0.8, u)) + kick * sin(PI * pow(u, 0.72))
			pitch = lerpf(0.75, lerpf(-0.30, -0.08, jog), smoothstep(0.15, 0.85, u))
		out[side + "K"] = Vector3(x, 0.148 + y, lerpf(0.075, 0.055, jog))
		out[side + "P"] = pitch
	var turn := cos(TAU * stride)                      # 1 as the left foot lands in front
	var beat := cos(2.0 * TAU * (stride - down * 0.5))   # 1 with a leg straight under her
	var lift := lerpf(0.012 * beat, -0.036 * float(gait.bounce) * beat, jog)
	out.hip = Vector2(lerpf(0.0, 0.05, jog), lerpf(-0.035, -0.060, jog) + lift)
	out.lean = lerpf(0.04, lerpf(0.20, 0.36, sprint), jog) + 0.025 * beat * jog
	out.yaw = lerpf(-0.42, lerpf(-0.30, -0.18, sprint), jog)
	out.head = lerpf(0.0, lerpf(-0.06, -0.16, sprint), jog) + 0.05 * beat
	_pelvis = Vector2(-lerpf(0.13, 0.20, jog) * turn, lerpf(0.055, 0.035, jog) * sin(TAU * stride)) * float(gait.sway)
	out.twist = lerpf(0.10, 0.26, jog) * turn - _pelvis.x
	# Arms answer the opposite leg, bent more the faster she goes.
	for side in ["L", "R"]:
		var s := turn if side == "R" else -turn
		var swing := (lerpf(0.0, -0.18, jog) + lerpf(0.38, lerpf(0.72, 0.95, sprint), jog) * s) * float(gait.arm)
		var bend := lerpf(0.35 + 0.15 * s, 1.55 + 0.28 * s, jog)
		out[side + "A"] = Vector3(sin(swing), -cos(swing), lerpf(0.20, 0.30, jog))
		out[side + "F"] = Vector3(sin(swing + bend), -cos(swing + bend), lerpf(0.04, -0.16, jog))
		out[side + "H"] = Vector3(sin(swing + bend + 0.1), -cos(swing + bend + 0.1), lerpf(0.0, -0.2, jog))
	return out

func _sway_pelvis() -> void:
	if _pelvis == Vector2.ZERO: return
	var t := sk.get_bone_global_pose(bones.Hips)
	t.basis = Basis(Vector3.UP, _pelvis.x) * Basis(Vector3.BACK, _pelvis.y) * t.basis
	sk.set_bone_global_pose(bones.Hips, t)
	sk.force_update_all_bone_transforms()
	var s := sk.get_bone_global_pose(bones.Spine)
	s.basis = Basis(Vector3.BACK, -_pelvis.y * 1.3) * s.basis    # shoulders stay level
	sk.set_bone_global_pose(bones.Spine, s)
	sk.force_update_all_bone_transforms()

# ---------------- elbows ----------------
# An elbow is a hinge. Before the forearm is aimed, the upper arm rolls until the crook of
# the elbow faces the way the forearm is about to fold.
func _aim(bone: String, child: String, dir: Vector3) -> void:
	if bone.ends_with("ForeArm"): _roll_upper(bone.trim_suffix("ForeArm"), dir)
	super(bone, child, dir)

func crook(side: String) -> Vector3:   # where the inside of the elbow faces, in skeleton space
	var arm := side + "Arm"
	return (sk.get_bone_global_pose(bones[arm]).basis * (rest[arm].basis.inverse() * Vector3.BACK)).normalized()

func _roll_upper(side: String, fore: Vector3) -> void:
	var id: int = bones[side + "Arm"]
	var t := sk.get_bone_global_pose(id)
	var along := (sk.get_bone_global_pose(bones[side + "ForeArm"]).origin - t.origin).normalized()
	var want := fore - along * fore.dot(along)
	var have := crook(side); have = have - along * have.dot(along)
	var bent := want.length()
	if bent < 0.05 or have.length() < 0.05: return
	var roll := have.normalized().signed_angle_to(want.normalized(), along) * smoothstep(0.08, 0.40, bent)
	t.basis = Basis(along, clampf(roll, -2.2, 2.2)) * t.basis
	sk.set_bone_global_pose(id, t)
	sk.force_update_all_bone_transforms()

# ---------------- hand on the headphones ----------------
func _hold_ear() -> void:
	var rolling: bool = ear.get("tumble", false) and aerial.tuck > 0.5 and aerial.open < 0.15   # she may keep hold while she rolls
	var busy: bool = _now in ear.free or (actor.hitstun > 0.0 and not rolling) or actor.landing_lag > 0.12
	var goal := 0.0 if busy else 1.0
	ear_hold = goal if _dt <= 0.0 else move_toward(ear_hold, goal, _dt * (22.0 if busy else 7.0))
	if ear_hold <= 0.0: return
	var w := smoothstep(0.0, 1.0, ear_hold)
	var side: String = ear.get("side", "Right"); var out := 1.0 if side == "Left" else -1.0
	var arm := side + "Arm"; var fore := side + "ForeArm"; var hand := side + "Hand"
	var chain: Array = [arm, fore, hand]
	var before: Array = chain.map(func(n): return sk.get_bone_pose_rotation(bones[n]))
	# Points are written for her left side and mirrored for the right.
	var flip := Vector3(out, 1, 1)
	var head := sk.get_bone_global_pose(bones.Head) * (rest.Head as Transform3D).affine_inverse()
	var wrist: Vector3 = head * (ear.at * flip)
	var from := sk.get_bone_global_pose(bones[arm]).origin
	var a: float = rest[arm].origin.distance_to(rest[fore].origin); var b: float = rest[fore].origin.distance_to(rest[hand].origin)
	var line := wrist - from; var d := clampf(line.length(), absf(a - b) + 0.03, (a + b) * 0.99); line = line.normalized()
	var chest: Basis = sk.get_bone_global_pose(bones.Spine1).basis * rest.Spine1.basis.inverse()
	var pole: Vector3 = chest * (ear.get("elbow", Vector3(0.45, -0.80, 0.50)) * flip)
	pole = (pole - line * pole.dot(line)).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	_aim(arm, fore, (line * along + pole * sqrt(maxf(0.0, a * a - along * along))).normalized())
	_aim(fore, hand, (from + line * d - sk.get_bone_global_pose(bones[fore]).origin).normalized())
	# Turn the palm onto the cup: half in the forearm, half in the wrist.
	var inward: Vector3 = head.basis * Vector3(-out, 0, 0)
	for step in 2:
		_aim_hand(side, (head * (ear.point * flip) - sk.get_bone_global_pose(bones[hand]).origin).normalized())
		var h := sk.get_bone_global_pose(bones[hand]); var axis := (h.basis * hand_dir[side] as Vector3).normalized()
		var palm: Vector3 = h.basis * (rest[hand].basis.inverse() * Vector3(-out, 0, 0))
		palm = (palm - axis * palm.dot(axis)).normalized(); var want := (inward - axis * inward.dot(axis)).normalized()
		var roll := palm.signed_angle_to(want, axis)
		var id: int = bones[fore] if step == 0 else bones[hand]
		var t := sk.get_bone_global_pose(id)
		var about := (h.origin - t.origin).normalized() if step == 0 else axis
		t.basis = Basis(about, clampf(roll * (0.6 if step == 0 else 1.0), -1.4, 1.4)) * t.basis
		sk.set_bone_global_pose(id, t); sk.force_update_all_bone_transforms()
	for i in chain.size():
		sk.set_bone_pose_rotation(bones[chain[i]], (before[i] as Quaternion).slerp(sk.get_bone_pose_rotation(bones[chain[i]]), w))
	sk.force_update_all_bone_transforms()
