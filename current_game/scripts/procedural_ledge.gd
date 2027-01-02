extends "res://scripts/ledge_grab.gd"
# Ledge grab for fighters posed in code (Fleety, Quark) instead of by ledge clips.
# Rules, timing and input come from ledge_grab.gd. This file places the body around the
# corner and solves arms and legs, so hands stay on the lip and feet land on the floor.

const OWN := {
	"fleety": {"skeleton": "sk", "prefix": "", "spine": ["Spine02", "Spine01"], "neck": ["neck", "Head"], "out": 0.31, "yaw": 1.25, "catch": 0.3, "climb": 1.25},
	"quark": {"skeleton": "skeleton", "prefix": "mixamorig_", "spine": ["Spine", "Spine1"], "neck": ["Neck", "Head"], "out": 0.31, "yaw": 1.35, "catch": 0.3, "climb": 1.25},
	"nous_girl": {"skeleton": "skeleton", "prefix": "mixamorig_", "spine": ["Spine", "Spine1"], "neck": ["Neck", "Head"], "out": 0.27, "yaw": 1.35, "catch": 0.3, "climb": 1.15},
	"flownium": {"skeleton": "sk", "prefix": "", "spine": ["Spine02", "Spine01"], "neck": ["neck", "Head"], "out": 0.31, "yaw": 1.25, "catch": 0.3, "climb": 1.25},
}
static var BODIES: Dictionary = preload("res://newcomers/index.gd").table(OWN, "ledge")
const GRIP := Vector2(0.03, 0.045)   # wrist: a little outside and above the corner
const FADE := 0.13

var body: Dictionary
var shoulder_height := 1.4
var arm_reach := 0.6
var ankle_height := 0.1
var hang_drop := 1.9
var grab_from := Vector3.ZERO
var fade_left := 0.0
var fade_pose := []
var fade_model := Transform3D.IDENTITY

func _ready() -> void:
	actor = get_parent()
	body = BODIES[actor.character_id]
	skeleton = actor.get(body.skeleton)
	cfg = {"catch": [0.0, 1.0, body.catch], "climb": [0.0, 1.0, body.climb]}
	var arm := rest("LeftArm"); var fore := rest("LeftForeArm"); var hand := rest("LeftHand")
	var to_model: Transform3D = actor.model.global_transform.affine_inverse() * skeleton.global_transform
	shoulder_height = (to_model * arm).y
	ankle_height = (to_model * rest("LeftFoot")).y
	var size: float = to_model.basis.get_scale().y
	arm_reach = (arm.distance_to(fore) + fore.distance_to(hand)) * size
	hang_drop = shoulder_height + sqrt(maxf(0.01, pow(arm_reach * 0.96, 2) - pow(float(body.out) - GRIP.x, 2))) - GRIP.y

func rest(bone: String) -> Vector3:
	return skeleton.get_bone_global_rest(id(bone)).origin

func id(bone: String) -> int:
	return skeleton.find_bone(body.prefix + bone)

func edge_offset(_clip: String, f: float) -> Vector3:
	return Vector3(f * float(body.out), hang_drop, 0)

func grab(l: Dictionary) -> void:
	grab_from = actor.global_position
	snapshot()
	actor.cancel_for_ledge()
	super(l)

# The parent calls this to move the body; the fighter calls pose() once its tick is done.
func present() -> void:
	actor.facing = -side
	actor.global_position = body_position()
	actor.velocity = Vector3.ZERO
	if actor.crouch_pose: actor.crouch_pose.sync_receivers()

func climb_time() -> float:
	return clampf(elapsed / float(cfg.climb[2]), 0, 1) if phase == "climb" else 0.0

# x is metres outside the corner, y is feet height relative to the top.
func body_position() -> Vector3:
	var spot := hang_spot(edge_point, side)
	if phase == "catch":
		return grab_from.lerp(spot, smoothstep(0.0, 0.09, elapsed))
	if phase == "hang": return spot
	var keys := [
		[0.0, Vector2(body.out, -hang_drop)],
		[0.38, Vector2(float(body.out) - 0.03, -(shoulder_height - 0.22))],
		[0.58, Vector2(0.17, -0.55)],
		[0.76, Vector2(-0.42, -0.30)],
		[1.0, Vector2(-0.6, 0.01)]]
	var t := climb_time()
	var i := 0
	while i < keys.size() - 2 and t > keys[i + 1][0]: i += 1
	var a = keys[i]; var b = keys[i + 1]
	var before = keys[maxi(i - 1, 0)]; var after = keys[mini(i + 2, keys.size() - 1)]
	var span: float = b[0] - a[0]
	var p: Vector2 = a[1].cubic_interpolate_in_time(b[1], before[1], after[1], (t - a[0]) / span, span, before[0] - a[0], after[0] - a[0])
	return Vector3(edge_point.x + side * p.x, edge_point.y + minf(p.y, 0.01), 0)

func world(bone: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(id(bone)).origin

# Directions are (toward the stage, up, toward the camera).
func ahead(v: Vector3) -> Vector3:
	return Vector3(v.x * -side, v.y, v.z)

func aim(bone: String, child: String, direction: Vector3, weight := 1.0) -> void:
	var i := id(bone)
	var p := skeleton.get_bone_global_pose(i)
	var now := (skeleton.get_bone_global_pose(id(child)).origin - p.origin).normalized()
	var want := (skeleton.global_basis.inverse() * direction).normalized()
	p.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now, want), weight)) * p.basis
	skeleton.set_bone_global_pose(i, p)
	skeleton.force_update_all_bone_transforms()

func reach(upper: String, lower: String, end: String, target: Vector3, bend: Vector3) -> void:
	var from := world(upper)
	var a := from.distance_to(world(lower)); var b := world(lower).distance_to(world(end))
	var line := target - from
	var d := clampf(line.length(), absf(a - b) + 0.01, (a + b) * 0.998)
	var n := line.normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var side_way := (bend - n * bend.dot(n)).normalized()
	var joint := from + n * along + side_way * sqrt(maxf(0.0, a * a - along * along))
	aim(upper, lower, joint - from)
	aim(lower, end, from + n * d - world(lower))

func pose() -> void:
	var t := climb_time()
	var climbing := phase == "climb"
	var pull := smoothstep(0.0, 0.38, t)
	var over := smoothstep(0.36, 0.62, t)
	var stand := smoothstep(0.74, 1.0, t)
	actor._visual_root.scale = Vector3(actor.facing, 1, 1)
	actor._visual_root.rotation = Vector3.ZERO; actor._visual_root.position = Vector3.ZERO
	actor.model.position = Vector3.ZERO
	actor.model.rotation = Vector3(0, float(body.yaw), 0)
	skeleton.reset_bone_poses(); skeleton.force_update_all_bone_transforms()
	# A small swing after the catch, then slow breathing in the legs only: hands and body hold still.
	var swing := 0.0
	if phase == "catch": swing = sin(elapsed * 13.0) * 0.34 * exp(-elapsed * 3.0)
	elif phase == "hang": swing = sin((hang_time + float(body.catch)) * 13.0) * 0.34 * exp(-(hang_time + float(body.catch)) * 3.0) + sin(hang_time * 2.1) * 0.05
	var lean := lerpf(0.04, 0.16, pull) + 0.62 * over * (1.0 - stand)
	aim(body.spine[0], body.spine[1], ahead(Vector3(lean, 1, 0)))
	aim(body.neck[0], body.neck[1], ahead(Vector3(lerpf(0.02, 0.3, over * (1.0 - stand)), 1, 0)), 0.7)
	var feet := {}
	for name in ["Left", "Right"]:
		var z := 1.0 if name == "Left" else -1.0
		var lead: bool = name == "Left"
		var thigh := Vector3(0.06 + (0.12 if lead else -0.04) + swing, -1, 0.09 * z)
		var shin := Vector3(-0.28 + (-0.16 if lead else 0.06) + swing * 1.3, -1, 0.03 * z)
		thigh = thigh.lerp(Vector3(0.75 if lead else 0.3, -0.75, 0.12 * z), pull)
		shin = shin.lerp(Vector3(-0.35, -1, 0.03 * z), pull)
		if lead: thigh = thigh.lerp(Vector3(1.0, 0.25, 0.16), over)
		aim(name + "UpLeg", name + "Leg", ahead(thigh))
		aim(name + "Leg", name + "Foot", ahead(shin))
		if climbing:
			var planted := smoothstep(0.44, 0.58, t) if lead else smoothstep(0.62, 0.78, t)
			var spot := Vector3(edge_point.x - side * (0.74 if lead else 0.48), edge_point.y + ankle_height, world(name + "UpLeg").z + 0.05 * z)
			var free := world(name + "Foot")
			var target := free.lerp(spot, planted)
			target.y += 0.16 * sin(planted * PI)
			if planted > 0: reach(name + "UpLeg", name + "Leg", name + "Foot", target, ahead(Vector3(1, 0.35, 0.1 * z)))
			feet[name] = planted
		aim(name + "Foot", name + "ToeBase", ahead(Vector3(1.0, lerpf(-0.75, -0.3, float(feet.get(name, 0.0))), 0.1 * z)))
	var let_go := smoothstep(0.62, 0.80, t)
	for name in ["Left", "Right"]:
		var z := 1.0 if name == "Left" else -1.0
		aim(name + "Arm", name + "ForeArm", ahead(Vector3(0.2, -1, 0.3 * z)))
		aim(name + "ForeArm", name + "Hand", ahead(Vector3(0.5, -0.8, 0.12 * z)))
		var grip := Vector3(edge_point.x + side * GRIP.x, edge_point.y + GRIP.y, world(name + "Arm").z + 0.03 * z)
		var target := grip.lerp(world(name + "Hand"), let_go)
		# Elbows hang down and out, then swing up behind him as he pushes over the top.
		reach(name + "Arm", name + "ForeArm", name + "Hand", target, ahead(Vector3(-0.35 - 0.6 * over, lerpf(-0.6, 0.35, over), 0.55 * z)))
		lay_hand(name, 1.0 - let_go)
	fade()

func lay_hand(name: String, weight: float) -> void:
	var finger := id(name + "HandMiddle1")
	if finger >= 0:
		aim(name + "Hand", name + "HandMiddle1", ahead(Vector3(1, -0.12, 0)), weight)
		return
	var i := id(name + "Hand")
	var p := skeleton.get_bone_global_pose(i)
	var want := (skeleton.global_basis.inverse() * ahead(Vector3(1, -0.12, 0))).normalized()
	p.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion((p.basis * Vector3.UP).normalized(), want), weight)) * p.basis
	skeleton.set_bone_global_pose(i, p)
	skeleton.force_update_all_bone_transforms()

# Short crossfade into and out of the ledge, so no pose change pops.
func snapshot() -> void:
	fade_pose.clear()
	for i in skeleton.get_bone_count(): fade_pose.append(skeleton.get_bone_pose_rotation(i))
	fade_model = actor.model.transform
	fade_left = FADE

func fade() -> void:
	if fade_left <= 0 or fade_pose.is_empty(): return
	fade_left -= actor.get_physics_process_delta_time()
	var old := clampf(fade_left / FADE, 0, 1)
	for i in skeleton.get_bone_count():
		skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i).slerp(fade_pose[i], old))
	actor.model.transform = actor.model.transform.interpolate_with(fade_model, old)
	skeleton.force_update_all_bone_transforms()

func _release(reason: String) -> void:
	snapshot()
	var p: Vector3 = actor.global_position
	if (p.x - edge_point.x) * side < WALL_CLEAR: p.x = edge_point.x + side * WALL_CLEAR
	actor.global_position = p
	free_ledge()
	last_event = reason

func finish_climb() -> void:
	snapshot()
	actor.global_position = Vector3(edge_point.x - side * 0.6, edge_point.y + 0.01, 0)
	actor.velocity = Vector3.ZERO
	free_ledge()
	actor.apply_floor_snap()
	climbs += 1; last_event = "climbed"
	actor.last_move = ""

func cancel() -> void:
	jump_assist = 0.0
	if phase != "idle": free_ledge()

func free_ledge() -> void:
	if occupied.get(ledge_key) == self: occupied.erase(ledge_key)
	phase = "idle"; elapsed = 0.0; intangible = 0.0
