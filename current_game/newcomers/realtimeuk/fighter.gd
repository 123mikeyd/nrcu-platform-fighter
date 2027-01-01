extends "res://fleet/runner.gd"
# RealtimeUK: a British man in a navy blazer over a blue hoodie. He shares Fleety's kit (fleet/runner.gd,
# fleet/kit.json) move for move. This file gives him his own body, colours and bearing: he stands tall with
# his hands clasped behind his back, where Fleety crouches behind a boxing guard. The camera-side hand stays
# there through every kick that does not need it; the other one joins it whenever his feet are on the floor.
# Nothing here touches hips, legs, the model's place or any timing, and the elbow arm and spine are handed
# back to Fleety's pose before Business Casual can connect, so reach, hit points and damage stay Fleety's.
const BODY := preload("res://newcomers/realtimeuk/realtimeuk.glb")
const NAVY := Color(0.20, 0.38, 1.0)   # his blazer, lit: trails are drawn by adding light, so true navy would not show
# Moves whose own pose uses his hands; through every other kick they stay behind his back.
const HANDS_BUSY := ["Business Casual", "Loose Change", "Overdraft", "Insufficient Funds", "Late for Work", "Corporate Ladder",
	"Pardon Me", "Mind the Gap", "After You", "Changing of the Guard"]
var skeleton: Skeleton3D               # the name the shared newcomer tools use
var behind := 1.0                      # camera-side (right) hand at the small of his back
var joined := 1.0                      # the left hand clasped over it
var tall := 1.0                        # straight back, chin level

func _body() -> PackedScene: return BODY
func _cloth() -> Color: return look.get("trail", NAVY)

# His own five air attacks (airs.json) in place of Fleety's; the ground kit and the specials are Fleety's.
func _load_kit() -> Dictionary:
	var shared: Dictionary = super()
	for move in shared.keys():
		if shared[move].has("air"): shared.erase(move)
	shared.merge(JSON.parse_string(FileAccess.get_file_as_string("res://newcomers/realtimeuk/airs.json")))
	return shared
func _air_move(aim: Vector2, side: float) -> String:
	if aim.y > 0.1: return "Queue Jump"
	if aim.y < -0.1: return "Changing of the Guard"
	if side > 0.1: return "Mind the Gap"
	if side < -0.1: return "After You"
	return "Pardon Me"
func _air_touchdown(landed: String) -> void:
	if landed == "Queue Jump": fx.dust(global_position, 0.0, 6)

# British manners: a polite name on a rude move. Directions: _b() is in his own body (his left, toward his
# head, out of his chest), _w() is on the stage (toward the opponent, up, toward the camera).
func _air_pose(name: String, t: float, w: float) -> void:
	if name == "Pardon Me":
		# Knees tucked underneath, forearms folded, elbows out. He turns his back with one elbow thrust forward and
		# the other back along the stage, whips half a turn so the elbows sweep round, and shows it again from the
		# front, leaning into whichever elbow leads.
		var tuck := _ah(t, 0.0, 0.08, 0.33, 0.44) * w
		var whip := smoothstep(0.14, 0.23, t)
		var from: float = model.rotation.y
		var turn := (PI - from) * smoothstep(0.0, 0.08, t) + PI * whip + from * smoothstep(0.31, 0.42, t)
		_body_turn(0.22 * tuck * (1.0 - 2.0 * whip), lerp_angle(0.0, turn, w))
		_kick_aim("Spine02", "Spine01", _b(Vector3(0, 1, 0.16)), tuck)
		for s in [1.0, -1.0]:
			var side := "Left" if s > 0 else "Right"
			_aim2(side + "UpLeg", side + "Leg", side + "Foot", _b(Vector3(s * 0.42, -0.22, 0.88)), _b(Vector3(-s * 0.22, -0.93, -0.30)), tuck)
			_aim2(side + "Arm", side + "ForeArm", side + "Hand", _b(Vector3(s, 0.14, 0.02)), _b(Vector3(-s * 0.92, 0.02, 0.40)), tuck)
	elif name == "Mind the Gap":
		# One huge stride: the knee comes up, then the front leg snaps out flat with the toe pointed.
		var whole := _ah(t, 0.0, 0.09, 0.36, 0.50) * w
		var out := smoothstep(0.09, 0.16, t)
		_body_turn(0.36 * whole, 0.30 * whole)
		_aim2("RightUpLeg", "RightLeg", "RightFoot", _w(Vector3(0.80, 0.50, 0.05).lerp(Vector3(1, 0.03, 0.05), out)), _w(Vector3(0.30, -1, 0).lerp(Vector3(1, 0.0, 0.02), out)), whole)
		_kick_aim("RightFoot", "RightToeBase", _w(Vector3(1, -0.12, 0)), whole)
		_aim2("LeftUpLeg", "LeftLeg", "LeftFoot", _w(Vector3(-0.72, -0.68, -0.05)), _w(Vector3(-0.92, -0.36, 0)), whole)
		_kick_aim("LeftFoot", "LeftToeBase", _w(Vector3(-0.8, -0.6, 0)), whole)
		_aim2("LeftArm", "LeftForeArm", "LeftHand", _w(Vector3(0.80, -0.10, -0.30)), _w(Vector3(0.90, 0.35, -0.10)), whole)
		_aim2("RightArm", "RightForeArm", "RightHand", _w(Vector3(-0.78, -0.45, 0.30)), _w(Vector3(-0.92, -0.10, 0.20)), whole)
	elif name == "After You":
		# One-sided: the torso twists hard round to look behind him and the camera-side arm goes out straight behind
		# at shoulder height, palm open. The other arm folds across his chest and the legs scissor with the turn.
		var whole := _ah(t, 0.0, 0.10, 0.32, 0.46) * w
		var sweep := smoothstep(0.09, 0.17, t)
		_body_turn(lerpf(0.22, -0.26, sweep) * whole, -0.70 * whole * lerpf(0.3, 1.0, sweep))
		for bone in ["Spine02", "Spine01", "Spine", "neck", "Head"]:
			var i := sk.find_bone(bone); var p := sk.get_bone_global_pose(i)
			p.basis = Basis(p.basis.y.normalized(), (-0.32 if bone.begins_with("Spine") else -0.45) * whole * sweep) * p.basis
			sk.set_bone_global_pose(i, p); sk.force_update_all_bone_transforms()
		_aim2("RightArm", "RightForeArm", "RightHand", _b(Vector3(0.60, -0.10, 0.80)).lerp(_w(Vector3(-1, -0.04, 0.16)), sweep), _b(Vector3(0.90, 0.25, 0.30)).lerp(_w(Vector3(-1, -0.02, 0.12)), sweep), whole)
		# the other arm folded across his chest, hand on the far side of his tie
		var top := sk.find_bone("Spine")
		var chest := sk.get_bone_global_pose(top) * sk.get_bone_global_rest(top).affine_inverse()
		var far := sk.get_bone_global_rest(sk.find_bone("RightArm")).origin
		var before := _keep(["LeftArm", "LeftForeArm", "LeftHand"])
		_reach("Left", chest * Vector3(far.x * 0.55, far.y - 0.16, 0.20), chest.basis * Vector3(0.55, -0.80, 0.20))
		_blend(["LeftArm", "LeftForeArm", "LeftHand"], before, whole)
		# the legs scissor: the far leg swings forward as the near one goes back with the arm
		_aim2("LeftUpLeg", "LeftLeg", "LeftFoot", _w(Vector3(0.52, -0.85, -0.08)), _w(Vector3(0.32, -0.95, -0.05)), whole)
		_kick_aim("LeftFoot", "LeftToeBase", _w(Vector3(0.75, -0.66, 0)), whole)
		_aim2("RightUpLeg", "RightLeg", "RightFoot", _w(Vector3(-0.40, -0.92, 0.10)), _w(Vector3(-0.66, -0.75, 0.05)), whole)
		_kick_aim("RightFoot", "RightToeBase", _w(Vector3(-0.35, -0.94, 0)), whole)
	elif name == "Changing of the Guard":
		# A guardsman's high kick: one leg snaps straight up past his head, the rest of him stays at attention.
		var whole := _ah(t, 0.0, 0.07, 0.38, 0.48) * w
		var swing := lerpf(-0.75, 1.64, smoothstep(0.06, 0.24, t) * (1.0 - smoothstep(0.31, 0.45, t)))
		_body_turn(-0.10 * whole, 0.30 * whole)
		_kick_aim("Spine02", "Spine01", _w(Vector3(-0.04, 1, 0)), whole)
		_kick_aim("neck", "Head", _w(Vector3(0, 1, 0)), whole)
		var leg := _w(Vector3(cos(swing), sin(swing), 0.10))
		_aim2("RightUpLeg", "RightLeg", "RightFoot", leg, leg, whole)
		_kick_aim("RightFoot", "RightToeBase", leg, whole)
		_aim2("LeftUpLeg", "LeftLeg", "LeftFoot", _w(Vector3(0.0, -1, -0.04)), _w(Vector3(-0.03, -1, 0)), whole)
		_kick_aim("LeftFoot", "LeftToeBase", _w(Vector3(0.35, -1, 0)), whole)
		for s in [1.0, -1.0]:
			var side := "Left" if s > 0 else "Right"
			_aim2(side + "Arm", side + "ForeArm", side + "Hand", _b(Vector3(s * 0.14, -1, 0.0)), _b(Vector3(s * 0.04, -1, 0.06)), whole)
	elif name == "Queue Jump":
		# Feet first, bolt upright, heels together. His hands stay clasped behind his back (see _bearing).
		var whole := _ah(t, 0.0, 0.06, 0.46, 0.56) * w
		var drop := smoothstep(0.08, 0.14, t)
		_body_turn(-0.03 * whole, 0.22 * whole)
		_kick_aim("Spine02", "Spine01", _w(Vector3(0, 1, 0)), whole)
		_kick_aim("neck", "Head", _w(Vector3(0, 1, 0)), whole)
		for s in [1.0, -1.0]:
			var side := "Left" if s > 0 else "Right"
			_aim2(side + "UpLeg", side + "Leg", side + "Foot", _b(Vector3(s * 0.06, -0.80, 0.60).lerp(Vector3(-s * 0.03, -1, 0.02), drop)), _b(Vector3(s * 0.03, -0.75, -0.65).lerp(Vector3(-s * 0.02, -1, 0.0), drop)), whole)
			_kick_aim(side + "Foot", side + "ToeBase", _b(Vector3(0, -0.9, 0.45)), whole * drop)
func _build_visuals():
	super()
	skeleton = sk
func bone_at(bone: String) -> Vector3:
	return _limb_at({"Neck": "neck", "Spine2": "Spine", "Spine1": "Spine01"}.get(bone, bone))
func reset_fighter(new_spawn: Vector3, reset_stocks := false) -> void:
	super(new_spawn, reset_stocks)
	behind = 1.0; joined = 1.0; tall = 1.0

func pose():
	super()
	_knees()
	_floor()
	_bearing()

# Hip to ankle with the knee toward `pole`; the shoe keeps the direction it had.
func _leg(side: String, ankle: Vector3, pole: Vector3) -> void:
	var up := sk.find_bone(side + "UpLeg"); var lo := sk.find_bone(side + "Leg"); var ft := sk.find_bone(side + "Foot")
	var H := sk.get_bone_global_pose(up).origin; var K := sk.get_bone_global_pose(lo).origin; var foot := sk.get_bone_global_pose(ft)
	var a := H.distance_to(K); var b := K.distance_to(foot.origin)
	var d := clampf(H.distance_to(ankle), absf(a - b) + 0.001, (a + b) * 0.9995)
	var line := (ankle - H).normalized()
	var out := pole - line * pole.dot(line)
	if out.length() < 0.0005: return
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var knee := H + line * along + out.normalized() * sqrt(maxf(0.0, a * a - along * along))
	var t := sk.get_bone_global_pose(up)
	t.basis = Basis(Quaternion((K - H).normalized(), (knee - H).normalized())) * t.basis
	sk.set_bone_global_pose(up, t); sk.force_update_all_bone_transforms()
	t = sk.get_bone_global_pose(lo)
	t.basis = Basis(Quaternion((sk.get_bone_global_pose(ft).origin - t.origin).normalized(), (H + line * d - t.origin).normalized())) * t.basis
	sk.set_bone_global_pose(lo, t); sk.force_update_all_bone_transforms()
	sk.set_bone_global_pose(ft, Transform3D(foot.basis, sk.get_bone_global_pose(ft).origin)); sk.force_update_all_bone_transforms()

# Fleety's kicking foot swings a few centimetres through the floor on its way out and back (Double Kick,
# Low Kick, Loose Change). Before its first hit window opens and after its last one has closed, the foot is
# lifted back onto the floor by bending its own knee. From two frames before it can hit until it no longer
# can, it is not touched.
func _floor() -> void:
	if not is_grounded(): return
	var busy := ""
	if move_name != "" and kit.has(move_name):
		var data: Dictionary = strike_data(); var last: Array = data.get("second", data.active)
		if move_clock >= float(data.active[0]) - 0.035 and move_clock <= float(last[1]) + 0.02: busy = str(data.limb)
	sk.force_update_all_bone_transforms()
	var hips := sk.find_bone("Hips")
	var front: Vector3 = sk.get_bone_global_pose(hips).basis * (sk.get_bone_global_rest(hips).basis.inverse() * Vector3.BACK)
	for side in ["Left", "Right"]:
		if busy.begins_with(side): continue
		var under := _sole_err(side)
		if under >= -0.001: continue
		var ft := sk.find_bone(side + "Foot"); var tr := sk.get_bone_global_pose(ft)
		tr.basis = tr.basis.orthonormalized().slerp(sk.get_bone_global_rest(ft).basis.orthonormalized(), clampf(-under / 0.02, 0.0, 1.0))   # sole flat as it meets the floor
		sk.set_bone_global_pose(ft, tr); sk.force_update_all_bone_transforms()
		under = _sole_err(side)
		if under >= -0.001: continue
		var K := sk.get_bone_global_pose(sk.find_bone(side + "Leg")).origin; var H := sk.get_bone_global_pose(sk.find_bone(side + "UpLeg")).origin
		var line := (tr.origin - H).normalized()
		var off := (K - H) - line * (K - H).dot(line)
		_leg(side, tr.origin + Vector3(0, -under, 0), off if off.length() > 0.01 else front)

# Fleety's kick poses aim thigh and shin separately, and several fold the knee backwards (Promotion most of
# all). On a fitted trouser leg that reads as a broken knee, so the knee is put on the front of the leg here.
# Hip and ankle stay exactly where Fleety's pose put them, and the shoe keeps its direction, so the foot that
# carries the hit point does not move. A leg whose knee is itself the hit point (Overdraft) is left alone.
func _knees() -> void:
	sk.force_update_all_bone_transforms()
	var hips := sk.find_bone("Hips")
	var lateral: Vector3 = sk.get_bone_global_pose(hips).basis * (sk.get_bone_global_rest(hips).basis.inverse() * Vector3.RIGHT)
	var struck := str(strike_data().limb) if move_name != "" and kit.has(move_name) else ""
	for side in ["Left", "Right"]:
		if struck == side + "Leg": continue
		var up := sk.find_bone(side + "UpLeg"); var lo := sk.find_bone(side + "Leg"); var ft := sk.find_bone(side + "Foot")
		var H := sk.get_bone_global_pose(up).origin; var K := sk.get_bone_global_pose(lo).origin; var foot := sk.get_bone_global_pose(ft)
		var F := foot.origin
		var d := H.distance_to(F)
		if d < 0.05: continue
		var line := (F - H) / d
		var front := line.cross(lateral)
		var sure := smoothstep(0.2, 0.4, front.length())      # a leg pointing straight out sideways has no clear front
		if sure <= 0.0: continue
		front = front.normalized()
		var off := (K - H) - line * (K - H).dot(line)
		var back := off.dot(front)
		var least := 0.3 * off.length()                       # a knee poking out sideways is turned to the front as well
		if back >= least: continue
		var pole := off + (maxf(-back, least) - back) * sure * front
		if pole.length() < 0.0005: continue
		_leg(side, F, pole)

# Everything below works in the skeleton's own space: x = his left, y = up, z = in front of him.
func _at(bone: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(bone)).origin
func _aim(bone: String, child: String, to: Vector3) -> void:
	var i := sk.find_bone(bone); var p := sk.get_bone_global_pose(i)
	p.basis = Basis(Quaternion((_at(child) - p.origin).normalized(), (to - p.origin).normalized())) * p.basis
	sk.set_bone_global_pose(i, p); sk.force_update_all_bone_transforms()
func _turn(bone: String, axis: Vector3, angle: float) -> void:
	var i := sk.find_bone(bone); var p := sk.get_bone_global_pose(i)
	p.basis = Basis(axis.normalized(), angle) * p.basis
	sk.set_bone_global_pose(i, p); sk.force_update_all_bone_transforms()
# Wrist to a point, elbow toward `pole`.
func _reach(side: String, wrist: Vector3, pole: Vector3) -> void:
	var root := _at(side + "Arm")
	var upper := root.distance_to(_at(side + "ForeArm")); var lower := _at(side + "ForeArm").distance_to(_at(side + "Hand"))
	var line := wrist - root
	var d := clampf(line.length(), absf(upper - lower) + 0.02, (upper + lower) * 0.995)
	var n := line.normalized()
	var out := (pole - n * pole.dot(n)).normalized()
	var along := (upper * upper - lower * lower + d * d) / (2.0 * d)
	_aim(side + "Arm", side + "ForeArm", root + n * along + out * sqrt(maxf(0.0, upper * upper - along * along)))
	_aim(side + "ForeArm", side + "Hand", root + n * d)
# Fingers along `fingers`, palm facing `palm`. At rest his fingers run along the hand bone and the palm faces down.
func _hand(side: String, fingers: Vector3, palm: Vector3) -> void:
	var i := sk.find_bone(side + "Hand"); var p := sk.get_bone_global_pose(i)
	var rest := sk.get_bone_global_rest(i).basis.orthonormalized()
	var f0 := rest.y.normalized(); var p0 := (Vector3.DOWN - f0 * Vector3.DOWN.dot(f0)).normalized()
	var f1 := fingers.normalized(); var p1 := (palm - f1 * palm.dot(f1)).normalized()
	p.basis = (Basis(f1, p1, f1.cross(p1)) * Basis(f0, p0, f0.cross(p0)).inverse()) * rest
	sk.set_bone_global_pose(i, p); sk.force_update_all_bone_transforms()
func _blend(bones: Array, before: Array, weight: float) -> void:
	for k in bones.size():
		var i := sk.find_bone(bones[k])
		sk.set_bone_pose_rotation(i, before[k].slerp(sk.get_bone_pose_rotation(i), weight))
	sk.force_update_all_bone_transforms()
func _keep(bones: Array) -> Array:
	return bones.map(func(b): return sk.get_bone_pose_rotation(sk.find_bone(b)))

func _bearing() -> void:
	var dt := get_physics_process_delta_time()
	var reeling: bool = hitstun > 0 or (not controls_enabled and stocks <= 0)
	var hands_busy: bool = reeling or ladder_visual_clock >= 0 or move_name in HANDS_BUSY or air_name in HANDS_BUSY
	var afoot := clampf(run_mix * (1.0 - lift) + lift, 0.0, 1.0)      # running or in the air: the left arm swings free
	behind = move_toward(behind, 0.0 if hands_busy else 1.0, dt * (16.0 if hands_busy else 6.0))
	if air_name == "Queue Jump": afoot = 0.0      # both hands clasped all the way down
	joined = move_toward(joined, 0.0 if hands_busy else 1.0 - afoot, dt * (16.0 if hands_busy else 7.0))
	tall = move_toward(tall, 0.0 if hands_busy else 1.0, dt * (16.0 if hands_busy else 5.0))
	if move_name == "Business Casual":   # Fleety's own arm and spine, exactly, before the elbow's first active frame (0.08 s)
		var hand_back := clampf(1.0 - move_clock / 0.04, 0.0, 1.0)
		joined = minf(joined, hand_back); tall = minf(tall, hand_back)
	sk.force_update_all_bone_transforms()
	if tall > 0.001:
		var keep := _keep(["Spine02", "neck", "Head"])
		var run := run_mix * (1.0 - lift)
		_turn("Spine02", Vector3.RIGHT, -lerpf(0.13, 0.09, run))      # straighter back than Fleety's crouch
		_turn("neck", Vector3.RIGHT, -lerpf(0.05, 0.12, run))
		_turn("Head", Vector3.RIGHT, -lerpf(0.05, 0.10, run))         # chin level, eyes forward
		_blend(["Spine02", "neck", "Head"], keep, tall)
	# The small of his back rides on the pelvis, so the hands are placed in the hip bone's frame.
	var h := sk.find_bone("Hips")
	var waist := sk.get_bone_global_pose(h) * sk.get_bone_global_rest(h).affine_inverse()
	var ease := 0.006 * sin(clock * 2.1)
	if joined > 0.001:
		var keep := _keep(["LeftArm", "LeftForeArm", "LeftHand"])
		_reach("Left", waist * Vector3(0.035, 1.185 + ease, -0.235), waist.basis * Vector3(1.0, -0.15, -0.75))
		_hand("Left", waist.basis * Vector3(-0.90, -0.42, 0.05), waist.basis * Vector3(0.0, 0.1, -1.0))
		_blend(["LeftArm", "LeftForeArm", "LeftHand"], keep, joined)
	if behind > 0.001:
		var keep := _keep(["RightArm", "RightForeArm", "RightHand"])
		_reach("Right", waist * Vector3(-0.045, 1.165 + ease, -0.225), waist.basis * Vector3(-1.0, -0.15, -0.75))
		_hand("Right", waist.basis * Vector3(0.90, -0.42, 0.05), waist.basis * Vector3(0.0, 0.1, -1.0))
		_blend(["RightArm", "RightForeArm", "RightHand"], keep, behind)
