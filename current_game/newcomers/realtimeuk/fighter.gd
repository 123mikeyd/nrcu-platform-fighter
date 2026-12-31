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
const HANDS_BUSY := ["Business Casual", "Loose Change", "Overdraft", "Insufficient Funds", "Late for Work", "Corporate Ladder"]
var skeleton: Skeleton3D               # the name the shared newcomer tools use
var behind := 1.0                      # camera-side (right) hand at the small of his back
var joined := 1.0                      # the left hand clasped over it
var tall := 1.0                        # straight back, chin level

func _body() -> PackedScene: return BODY
func _cloth() -> Color: return NAVY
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
	var hands_busy: bool = reeling or ladder_visual_clock >= 0 or move_name in HANDS_BUSY
	var afoot := clampf(run_mix * (1.0 - lift) + lift, 0.0, 1.0)      # running or in the air: the left arm swings free
	behind = move_toward(behind, 0.0 if hands_busy else 1.0, dt * (16.0 if hands_busy else 6.0))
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
