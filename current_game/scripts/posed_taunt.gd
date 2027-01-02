extends RefCounted
# Taunts for the fighters without an accepted taunt clip. Fleety and Quark are posed
# here in code; GGB and Mephisto reuse the gestures from their 3D intros ("whole").
# Hand targets are measured from the middle of the shoulders in arm lengths:
# x = his left, y = up, z = in front of him. The model's own turn does the rest.
const OWN := {
	"nous_girl": {"duration": 2.6, "line": "Try to keep up.", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
		"keys": [
			[0.00, 1.10, 0.00, Vector3(0, -0, -0), Vector3(0.35, -0.7, 0.35), Vector3(-0.35, -0.7, 0.35), 0.0, 0.0],
			[0.35, 0.60, 0.02, Vector3(0.12, -0, -0.1), Vector3(0.45, -0.8, 0.15), Vector3(-0.34, 0.42, 0.14), 0.0, 0.0],
			[0.60, 0.60, 0.05, Vector3(0.28, -0, -0.12), Vector3(0.5, -0.7, 0.25), Vector3(-0.34, 0.42, 0.14), 0.0, 0.0],
			[0.85, 0.60, 0.00, Vector3(0.02, -0, -0.12), Vector3(0.45, -0.8, 0.15), Vector3(-0.34, 0.42, 0.14), 0.0, 0.0],
			[1.10, 0.60, 0.05, Vector3(0.28, -0, -0.12), Vector3(0.5, -0.7, 0.25), Vector3(-0.34, 0.42, 0.14), 0.0, 0.0],
			[1.35, 0.70, 0.00, Vector3(0, 0.1, -0.05), Vector3(0.3, -0.1, 0.85), Vector3(-0.34, 0.42, 0.14), 0.6, 0.0],
			[2.05, 0.80, -0.02, Vector3(-0.06, 0.2, -0.05), Vector3(0.22, 0.05, 0.92), Vector3(-0.34, 0.42, 0.14), 1.0, 0.0],
			[2.60, 1.10, 0.00, Vector3(0, -0, -0), Vector3(0.35, -0.7, 0.35), Vector3(-0.35, -0.7, 0.35), 0.0, 0.0]]},
	"flownium": {"duration": 2.4, "line": "Suit up.", "prefix": "", "spine": "Spine02", "head": "Head", "neck": "neck", "keys": []},   # posed by flownium/motion.gd
	"ggb": {"duration": 2.18, "line": "Your problem.", "whole": true},
	"mephisto": {"duration": 1.9, "line": "You're outnumbered.", "whole": true},
	"fleety": {"duration": 3.0, "line": "This better be billable.", "prefix": "", "spine": "Spine02", "head": "Head", "neck": "neck",
		"keys": [
			# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up (0-1)
			[0.00, 0.85, 0.05, Vector3(0, 0, 0), Vector3(0.25, -0.55, 0.55), Vector3(-0.30, -0.60, 0.50), 0.0, 0.0],
			[0.35, 0.45, 0.06, Vector3(0.42, 0.12, 0), Vector3(0.02, -0.22, 0.62), Vector3(-0.52, -0.84, 0.12), 0.0, 0.0],
			[0.95, 0.45, 0.06, Vector3(0.46, 0.12, 0), Vector3(0.02, -0.20, 0.62), Vector3(-0.52, -0.84, 0.12), 0.0, 0.0],
			[1.20, 0.35, 0.10, Vector3(0.35, 0, 0), Vector3(0.40, -0.90, 0.16), Vector3(-0.40, -0.90, 0.16), 0.0, 0.0],
			[1.45, 0.30, 0.04, Vector3(0.20, 0, 0), Vector3(0.68, -0.74, 0.26), Vector3(-0.68, -0.74, 0.26), 0.0, 0.0],
			[1.75, 0.30, -0.03, Vector3(-0.05, 0, 0.20), Vector3(0.80, -0.30, 0.42), Vector3(-0.80, -0.30, 0.42), 0.4, 0.4],
			[2.15, 0.30, -0.03, Vector3(-0.05, 0, 0.22), Vector3(0.80, -0.27, 0.42), Vector3(-0.80, -0.27, 0.42), 0.4, 0.4],
			[2.38, 1.03, 0.16, Vector3(0.10, -0.25, 0), Vector3(0.16, 0.04, 0.66), Vector3(-0.14, 0.0, 0.46), 0.0, 0.0],
			[3.00, 1.03, 0.14, Vector3(0.10, -0.25, 0), Vector3(0.16, 0.02, 0.64), Vector3(-0.14, 0.0, 0.46), 0.0, 0.0]]},
	"quark": {"duration": 2.8, "line": "You never saw my face.", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
		"keys": [
			[0.00, 1.10, 0.00, Vector3(0, 0, 0), Vector3(0.35, -0.75, 0.30), Vector3(-0.35, -0.75, 0.30), 0.0, 0.0],
			[0.30, 0.70, 0.00, Vector3(0.18, 0, 0), Vector3(0.20, -0.18, 0.46), Vector3(-0.20, -0.18, 0.46), 0.0, 0.0],
			[0.55, 0.70, 0.00, Vector3(0.18, 0, 0), Vector3(0.20, -0.18, 0.46), Vector3(-0.20, -0.18, 0.46), 0.0, 0.0],
			[0.75, 0.70, -0.04, Vector3(-0.10, 0, 0), Vector3(0.22, -0.48, 0.44), Vector3(-0.22, -0.48, 0.44), 0.0, 0.0],
			[1.05, 0.95, -0.03, Vector3(-0.16, -0.25, 0), Vector3(0.40, -0.90, 0.08), Vector3(-0.40, -0.90, 0.10), 0.0, 0.0],
			[1.30, 0.95, 0.00, Vector3(0.28, -0.25, 0), Vector3(0.40, -0.90, 0.08), Vector3(-0.40, -0.90, 0.10), 0.0, 0.0],
			[1.50, 1.05, -0.03, Vector3(-0.12, -0.25, 0), Vector3(0.38, -0.88, 0.02), Vector3(-0.30, -0.45, 0.60), 0.0, 0.5],
			[1.70, 1.10, -0.02, Vector3(-0.10, -0.25, 0), Vector3(0.38, -0.88, 0.0), Vector3(-0.18, -0.12, 0.88), 0.0, 1.0],
			[1.90, 1.10, -0.02, Vector3(-0.10, -0.25, 0), Vector3(0.38, -0.88, 0.0), Vector3(-0.28, 0.12, 0.46), 0.0, 1.0],
			[2.10, 1.10, -0.02, Vector3(-0.10, -0.25, 0), Vector3(0.38, -0.88, 0.0), Vector3(-0.18, -0.12, 0.88), 0.0, 1.0],
			[2.30, 1.10, -0.02, Vector3(-0.10, -0.25, 0), Vector3(0.38, -0.88, 0.0), Vector3(-0.28, 0.12, 0.46), 0.0, 1.0],
			[2.55, 1.20, 0.00, Vector3(0, -0.2, 0), Vector3(0.38, -0.85, 0.10), Vector3(-0.30, -0.60, 0.50), 0.0, 0.4],
			[2.80, 1.40, 0.00, Vector3(0, 0, 0), Vector3(0.35, -0.80, 0.20), Vector3(-0.35, -0.80, 0.20), 0.0, 0.0]]},
}
static var DATA: Dictionary = preload("res://newcomers/index.gd").table(OWN, "taunt")
var actor
var info: Dictionary
var sk: Skeleton3D
var label: Label3D
var liners: Array[MeshInstance3D] = []
var gesture   # GGB's flight from his 3D intro
var pollen: CPUParticles3D

static func has(id: String) -> bool:
	return DATA.has(id)

static func length(id: String) -> float:
	return DATA[id].duration

func begin(a) -> void:
	actor = a
	info = DATA[a.character_id]
	if info.has("whole"): _begin_whole()
	else: sk = a.model.find_children("*", "Skeleton3D", true, false)[0]
	label = a.get_node_or_null("TauntLine")   # READY and the button share one caption
	if not label:
		label = Label3D.new()
		label.name = "TauntLine"
		label.text = info.line
		label.font_size = 40
		label.pixel_size = 0.0145
		label.outline_size = 14
		label.no_depth_test = true
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		# Above the P1-P4 tag, one row per player so lines at READY never overlap.
		label.position = Vector3(0, 3.5 + 0.62 * ((a.player_index - 1) % 4) + (0.45 if a.character_id == "mephisto" else 0.0), 0)
		a.add_child(label)
	label.show()

func clear() -> void:
	if is_instance_valid(label): label.hide()
	for lining in liners:
		if is_instance_valid(lining): lining.hide()
	if gesture: gesture.clear()
	if is_instance_valid(pollen): pollen.emitting = false
	if info.has("whole") and actor.character_id == "mephisto":
		var view = actor._visual_root.get_node("MephistoVisual")
		view.taunt_loom = 0.0
		view.locomotion_state = ""

static func ready_to_taunt(a) -> bool:
	if a.get("move_name"): return false
	return not (a.mephisto_moves and (a.mephisto_moves.move != "" or a.mephisto_moves.demon_form))

func _begin_whole() -> void:
	if actor.crouch_pose: actor.crouch_pose.cancel()
	if actor.character_id != "ggb": return
	if not gesture:
		gesture = load("res://encounter/ggb/pollinate.gd").new()
		gesture.setup(actor)
		pollen = CPUParticles3D.new()
		pollen.name = "TauntPollen"
		pollen.amount = 36
		pollen.lifetime = 1.1
		pollen.emitting = false
		pollen.local_coords = false
		pollen.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		pollen.emission_sphere_radius = 0.35
		pollen.direction = Vector3.UP
		pollen.spread = 70.0
		pollen.initial_velocity_min = 0.5
		pollen.initial_velocity_max = 1.6
		pollen.gravity = Vector3(0, -1.1, 0)
		pollen.scale_amount_min = 0.03
		pollen.scale_amount_max = 0.075
		pollen.mesh = SphereMesh.new()
		pollen.mesh.radial_segments = 8
		pollen.mesh.rings = 4
		var gold := StandardMaterial3D.new()
		gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gold.albedo_color = Color("ffc331")
		pollen.mesh.material = gold
		actor.add_child(pollen)
		pollen.position = Vector3(0, 0.9, 0.2)
	gesture.begin(true)

# `share` runs 0-1 through the whole gesture, however long this showing lasts.
func present(share: float) -> bool:
	if not info.has("whole"): return true   # posed by apply(), after the fighter's own pose
	actor._visual_root.scale = Vector3.ONE
	actor._visual_root.rotation = Vector3.ZERO
	var t: float = clampf(share, 0.0, 1.0) * info.duration
	if actor.character_id == "ggb":
		gesture.elapsed = t
		gesture.present()
		pollen.emitting = t > 0.3 and t < 1.2
	else:
		var view = actor._visual_root.get_node("MephistoVisual")
		view.native_skeleton.clear_bones_global_pose_override()
		view.show_native_girl(actor.facing)
		view.native_pose("Barrier", share * view.native_catalog.Barrier.seconds)
		view.locomotion_state = ""
		view.taunt_loom = smoothstep(0.12, 0.5, share) * (1.0 - smoothstep(0.8, 1.0, share))
	return true

# `since` is time since he began; `t` is where he is in the taunt (READY starts part way in).
func pose(t: float, since: float) -> void:
	var weight := smoothstep(0.0, 0.16, since) * (1.0 - smoothstep(info.duration - 0.2, info.duration, t))
	var before: Array[Quaternion] = []
	for i in sk.get_bone_count(): before.append(sk.get_bone_pose_rotation(i))
	var keys: Array = info.keys
	var k := 0
	while k < keys.size() - 2 and t >= keys[k + 1][0]: k += 1
	var u := smoothstep(keys[k][0], keys[k + 1][0], t)
	var now := []
	for i in range(1, 8): now.append(lerp(keys[k][i], keys[k + 1][i], u))
	actor.model.rotation.y = lerpf(actor.model.rotation.y, now[0], weight)
	_turn(info.spine, Vector3.RIGHT, now[1])
	var head: Vector3 = now[2]
	_turn(info.head, Vector3.UP, head.y)
	_turn(info.head, Vector3.RIGHT, head.x)
	_turn(info.head, Vector3.BACK, head.z)
	_arm("Left", now[3], now[5])
	_arm("Right", now[4], now[6])
	if actor.character_id == "quark":
		_fingers(0.25 * smoothstep(1.4, 1.6, t) + 1.0 * (smoothstep(1.70, 1.90, t) - smoothstep(1.90, 2.10, t) + smoothstep(2.10, 2.30, t) - smoothstep(2.40, 2.60, t)))
	for i in before.size(): sk.set_bone_pose_rotation(i, before[i].slerp(sk.get_bone_pose_rotation(i), weight))
	sk.force_update_all_bone_transforms()
	if actor.character_id == "fleety": _pockets(smoothstep(1.22, 1.45, t) * (1.0 - smoothstep(2.12, 2.3, t)))

func _bone(id: String) -> int:
	return sk.find_bone(info.prefix + id)

func _at(id: String) -> Vector3:
	return sk.get_bone_global_pose(_bone(id)).origin

func _turn(id: String, axis: Vector3, angle: float) -> void:
	var i := _bone(id)
	var p := sk.get_bone_global_pose(i)
	p.basis = Basis(axis.normalized(), angle) * p.basis
	sk.set_bone_global_pose(i, p)
	sk.force_update_all_bone_transforms()

func _aim(id: String, child: String, to: Vector3) -> void:
	var i := _bone(id)
	var p := sk.get_bone_global_pose(i)
	p.basis = Basis(Quaternion((_at(child) - p.origin).normalized(), (to - p.origin).normalized())) * p.basis
	sk.set_bone_global_pose(i, p)
	sk.force_update_all_bone_transforms()

func _arm(side: String, hand: Vector3, palm_up: float) -> void:
	var s := 1.0 if side == "Left" else -1.0
	var root := _at(side + "Arm")
	var upper := root.distance_to(_at(side + "ForeArm"))
	var lower := _at(side + "ForeArm").distance_to(_at(side + "Hand"))
	var middle := (_at("LeftArm") + _at("RightArm")) * 0.5
	var goal := middle + hand * (upper + lower)
	var reach := goal - root
	var d := clampf(reach.length(), 0.12, (upper + lower) * 0.995)
	var line := reach.normalized()
	# Elbows hang down and out, never back through the ribs.
	var out := Vector3(s * 0.75, -1.0, -0.15)
	out = (out - line * out.dot(line)).normalized()
	var along := (upper * upper - lower * lower + d * d) / (2.0 * d)
	_aim(side + "Arm", side + "ForeArm", root + line * along + out * sqrt(maxf(0.0, upper * upper - along * along)))
	_aim(side + "ForeArm", side + "Hand", root + line * d)
	if palm_up > 0.01:
		var f := _bone(side + "ForeArm")
		var axis := (_at(side + "Hand") - _at(side + "ForeArm")).normalized()
		var palm := sk.get_bone_global_pose(f).basis * (sk.get_bone_global_rest(f).basis.inverse() * Vector3.DOWN)
		palm = (palm - axis * palm.dot(axis)).normalized()
		var up := (Vector3.UP - axis * axis.y).normalized() if absf(axis.y) < 0.95 else palm
		_turn(side + "ForeArm", axis, palm.signed_angle_to(up, axis) * palm_up)

func _fingers(curl: float) -> void:
	# Right hand beckons. In the rest pose the fingers point along -X, palm down.
	for finger in ["Index", "Middle", "Ring", "Pinky"]:
		for joint in [1, 2, 3]:
			var i := _bone("RightHand%s%d" % [finger, joint])
			var axis := (sk.get_bone_global_rest(i).basis.inverse() * Vector3.BACK).normalized()
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(axis, curl * 0.9))

func _pockets(amount: float) -> void:
	# The white linings of two very empty pockets.
	if liners.is_empty():
		var shape := PrismMesh.new()
		shape.size = Vector3(0.13, 0.17, 0.035)
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color("eeeadf")
		cloth.roughness = 1.0
		cloth.cull_mode = BaseMaterial3D.CULL_BACK   # double-sided goes blue when he mirrors
		for i in 2:
			var lining := MeshInstance3D.new()
			lining.mesh = shape
			lining.material_override = cloth
			sk.add_child(lining)
			liners.append(lining)
	var hips := sk.get_bone_global_pose(_bone("Hips"))
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		liners[i].visible = amount > 0.02
		liners[i].transform = Transform3D(Basis(Vector3.BACK, s * 0.55) * Basis(Vector3.UP, s * 0.9), hips.origin + Vector3(s * (0.15 + 0.06 * amount), -0.13 - 0.03 * amount, 0.09)).scaled_local(Vector3.ONE * maxf(amount, 0.02))

# Called by the fighter after its normal pose.
static func apply(a) -> void:
	for taunt in [a.summon_warmup, a.accepted_taunt]:
		if taunt and taunt.active and taunt.get("posed"):
			taunt.posed.pose(taunt.elapsed, taunt.elapsed - taunt.started_at)
			return
