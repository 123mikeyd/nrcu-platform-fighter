extends Node3D
## Visible Flownium rig. Shared combat scripts own ground/special contacts; this
## skeleton owns his fitted receiver and Doge aerials. Never copy a whole donor body.
const LOOKS_PATH := "res://assets/flownium/looks.json"
const SKIN_SCALE := 0.919263552286035 # fitted height of the Flownium models on the shared skeleton
const STANCE_PATH := "res://assets/flownium/stance_c.json" # standing loop, same on every look
static var _table: Dictionary = {}
var look_id := ""
var source: Skeleton3D
var target: Skeleton3D
var skin: Node3D
var mapped: Array[int] = []
var missing := 0
var walk_fit
var feet
var breath := 0.0
var stance: Array = []
var stance_bones: Array[int] = []
var stance_fps := 24.0
var owner_visual
var actor
var emitters := {}   # bone -> hand-bone-local point (measured or from looks.json)
var emitter_source := "measured"
var emitter_counts := {}

static func table() -> Dictionary:
	if _table.is_empty(): _table = JSON.parse_string(FileAccess.get_file_as_string(LOOKS_PATH))
	return _table
static func ids() -> Array: return table().order.duplicate()
static func display_name(id: String) -> String: return str(table().looks.get(id, {}).get("name", "Bobo"))
## True when this costume id is drawn by a separate model (everything except the Bobo look).
static func has_model(id: String) -> bool: return str(table().looks.get(id, {}).get("scene", "")) != ""

func setup(visual, id: String) -> bool:
	look_id = id
	var entry: Dictionary = table().looks[id]
	var packed = load(entry.scene)
	if packed == null:
		push_error("Flownium look scene missing: " + str(entry.scene)); return false
	owner_visual = visual; actor = visual.get_parent().get_parent()
	source = visual.model.find_children("*", "Skeleton3D", true, false)[0]
	for m in visual.model.find_children("*", "MeshInstance3D", true, false): m.hide()
	skin = packed.instantiate(); skin.name = "FlowniumSkin"; visual.model.add_child(skin)
	target = skin.find_children("*", "Skeleton3D", true, false)[0]
	for i in target.get_bone_count():
		var s := source.find_bone(target.get_bone_name(i))
		if s < 0: missing += 1
		mapped.append(s)
	skin.scale = Vector3.ONE * SKIN_SCALE
	process_priority = 100
	if bool(entry.get("own_walk", false)):
		walk_fit = load("res://scripts/flownium_orc_walk_fit.gd").new()
		walk_fit.setup(target)
		feet = load("res://scripts/flownium_foot_contact.gd").new(); feet.setup({"model": skin})
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STANCE_PATH))
		stance_fps = float(data.fps)
		for name in data.bones: stance_bones.append(target.find_bone(name))
		for row in data.samples:
			var poses: Array = []
			for p in row: poses.append(Transform3D(Basis(Quaternion(p[3], p[4], p[5], p[6])).scaled(Vector3(p[7], p[8], p[9])), Vector3(p[0], p[1], p[2])))
			stance.append(poses)
	_measure_emitters(entry)
	if actor.get_script() and actor.get_script().resource_path == "res://scripts/flownium_player.gd":
		var ink = load("res://scripts/flownium_melee_ink.gd").new()
		ink.name = "FlowniumMeleeInk"; add_child(ink)
	return true

func _measure_emitters(entry: Dictionary) -> void:
	if entry.has("emitters") and entry.emitters is Dictionary:
		emitters = entry.emitters; emitter_source = "looks.json"; return
	# Fist centre measured from the model itself: the outermost third-of-a-forearm of the lower arm's skin,
	# taken along the elbow-to-wrist line. Weight-led rather than bone-distance-led, because on the suit and
	# jacket derivatives the modelled hands stop 23-28 cm short of the wrist joint and carry little hand weight.
	for bone in ["LeftHand", "RightHand"]:
		var index := target.find_bone(bone); var parent := target.get_bone_parent(index)
		var forearm: Vector3 = target.get_bone_global_rest(index).affine_inverse() * target.get_bone_global_rest(parent).origin
		var outward := -forearm.normalized()
		var points: Array[Vector3] = []; var far := -INF
		for mesh in skin.find_children("*", "MeshInstance3D", true, false):
			if mesh.skin == null: continue
			var hand_bind := -1; var arm_bind := -1
			for b in mesh.skin.get_bind_count():
				var named := str(mesh.skin.get_bind_name(b))
				var bound: int = target.find_bone(named) if named != "" else mesh.skin.get_bind_bone(b)
				if bound == index: hand_bind = b
				if bound == parent: arm_bind = b
			if hand_bind < 0: continue
			var to_bone: Transform3D = mesh.skin.get_bind_pose(hand_bind)
			for surface in mesh.mesh.get_surface_count():
				var a: Array = mesh.mesh.surface_get_arrays(surface)
				var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]; var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				var stride: int = bones.size() / vertices.size()
				for i in vertices.size():
					var w := 0.0
					for j in stride:
						if bones[i * stride + j] in [hand_bind, arm_bind]: w += weights[i * stride + j]
					if w < 0.6: continue
					var p: Vector3 = to_bone * vertices[i]
					points.append(p); far = maxf(far, p.dot(outward))
		var sum := Vector3.ZERO; var count := 0
		for p in points:
			if p.dot(outward) >= far - forearm.length() * 0.35: sum += p; count += 1
		var centre := sum / count if count > 0 else Vector3.ZERO
		emitters[bone] = [centre.x, centre.y, centre.z]
		emitter_counts[bone] = count

# Mike 12-19: jump / air = "Floating", fall and landing = "Fall A Land To Standing Idle 01" (his library, fitted Dec 16),
# in place of Bobo's frog jump. Which one plays follows the shared skeleton's own jump state, so jump physics, landing
# time and contacts are unchanged. Any pre-launch squat uses his fitted landing compression.
const JUMP_PATH := "res://assets/flownium/jump_c_e.json"
const LAND_FIRST_FRAME := 2.0 # frame 0-1 of the fall clip is the airborne pose; from here on he is on the ground
const JUMP_BLEND := 0.10
static var _jump: Dictionary = {}
var jump_mode := ""
var jump_time := 0.0
var jump_blend := 0.0
var jump_from: Array = []
func _jump_mode() -> String:
	if air_clip != "" or not walk_fit: return ""
	var clip: String = owner_visual.current_clip
	if clip in ["FrogPush", "FrogRise", "AirIdle"]: return "float"
	if clip == "FrogFall": return "fall"
	if clip == "FrogLand": return "" if _moving_landing() else "land"
	return ""
## He is on the ground, moving, while the shared skeleton still plays its landing: draw the walk / run, not the landing.
func _moving_landing() -> bool:
	return walk_fit != null and owner_visual.current_clip == "FrogLand" and actor.has_method("is_grounded") and absf(actor.velocity.x) > 1.0
func _apply_jump(delta: float) -> void:
	if _jump.is_empty(): _jump = JSON.parse_string(FileAccess.get_file_as_string(JUMP_PATH))
	if air_bones.is_empty():
		for name in _jump.bones: air_bones.append(target.find_bone(name))
	var clip: Dictionary = _jump.clips["float" if jump_mode == "float" else "fall_land"]
	var rows: Array = clip.samples
	var at := 0.0
	if jump_mode == "float":
		jump_time += delta
		at = fposmod(jump_time * float(clip.fps), rows.size() - 1.0)
	elif jump_mode == "land":
		var u: float = clampf(owner_visual.landing / owner_visual.FROG_LAND_SECONDS, 0.0, 1.0)
		at = lerpf(LAND_FIRST_FRAME, rows.size() - 1.0, u)
	_apply_rows(rows, at)
	jump_blend += delta
	var limit := JUMP_BLEND * (0.5 if jump_mode == "land" else 1.0)
	if jump_blend < limit and not jump_from.is_empty():
		var w := smoothstep(0.0, 1.0, jump_blend / limit)
		for i in target.get_bone_count(): target.set_bone_pose(i, jump_from[i].interpolate_with(target.get_bone_pose(i), w))
	if jump_mode == "land" and feet:
		target.force_update_all_bone_transforms()
		var fighter: bool = actor.has_method("is_grounded")
		var low: float = minf(feet.sample("Left").y, feet.sample("Right").y)
		var floor_y: float = actor.global_position.y if fighter else owner_visual.get_parent().global_position.y
		skin.global_position.y += floor_y + 0.008 - low
func _apply_rows(rows: Array, at: float) -> void:
	var lo := int(at); var hi := mini(lo + 1, rows.size() - 1); var w := at - lo
	for j in air_bones.size():
		var a: Array = rows[lo][j]; var b: Array = rows[hi][j]
		target.set_bone_pose_position(air_bones[j], Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), w))
		target.set_bone_pose_rotation(air_bones[j], Quaternion(a[3], a[4], a[5], a[6]).slerp(Quaternion(b[3], b[4], b[5], b[6]), w))
		target.set_bone_pose_scale(air_bones[j], Vector3.ONE)

# Doge Man's air attacks fitted to Flownium's skeleton (Mike 12-19). 60 samples a second; rows are [x,y,z, qx,qy,qz,qw] per bone.
const AIRS_PATH := "res://assets/flownium/doge_airs.json"
static var _airs: Dictionary = {}
var air_clip := ""
var air_time := 0.0
var air_bones: Array[int] = []
func pose_air(clip: String, time: float) -> void:
	if _airs.is_empty(): _airs = JSON.parse_string(FileAccess.get_file_as_string(AIRS_PATH))
	if air_bones.is_empty():
		for name in _airs.bones: air_bones.append(target.find_bone(name))
	target.clear_bones_global_pose_override()
	air_clip = clip; air_time = time
	_apply_air()
func clear_air() -> void: air_clip = ""
func _apply_air() -> void:
	var rows: Array = _airs.clips[air_clip].samples
	var at := clampf(air_time * float(_airs.fps), 0.0, rows.size() - 1.0)
	var lo := int(at); var hi := mini(lo + 1, rows.size() - 1); var w := at - lo
	for j in air_bones.size():
		var a: Array = rows[lo][j]; var b: Array = rows[hi][j]
		target.set_bone_pose_position(air_bones[j], Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), w))
		target.set_bone_pose_rotation(air_bones[j], Quaternion(a[3], a[4], a[5], a[6]).slerp(Quaternion(b[3], b[4], b[5], b[6]), w))
		target.set_bone_pose_scale(air_bones[j], Vector3.ONE)
	target.force_update_all_bone_transforms()

## World position of this look's visual emitter (fist / nozzle) for effects only.
func emitter_world(bone: String, mode: String) -> Vector3:
	var set: Dictionary = emitters[mode] if emitters.has(mode) else emitters
	var p: Array = set[bone]
	return target.global_transform * target.get_bone_global_pose(target.find_bone(bone)) * Vector3(p[0], p[1], p[2])

# Human guard and support leg always come from a fitted human pose. Only select
# gesture channels from the authored shared attacks; their combat rig is untouched.
const ARMS := ["LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]
const TRUNK := ["Spine02", "Spine01", "Spine", "neck", "Head"]
const SWEEP_LEG := ["LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase"]
var gesture_bones := {}
func _copy_gesture(names: Array) -> void:
	for name in names:
		if not gesture_bones.has(name): gesture_bones[name] = target.find_bone(name)
		var i: int = gesture_bones[name]
		if i < 0 or mapped[i] < 0: continue
		# Keep the human joint origins and lengths. The source owns rotations only.
		target.set_bone_pose_rotation(i, source.get_bone_pose_rotation(mapped[i]))

# A shared gesture's first joint may sit directly below a different pelvis.
# Preserve its authored skeleton-space direction, not its rotation relative to Bobo's hips.
func _orient_root(name: String, rotation: Quaternion) -> void:
	var i := target.find_bone(name)
	var parent := target.get_bone_parent(i)
	var p := target.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
	target.set_bone_pose_rotation(i, (p.inverse() * rotation).normalized())

func _source_direction(name: String) -> void:
	_orient_root(name,source.get_bone_global_pose(source.find_bone(name)).basis.orthonormalized().get_rotation_quaternion())

func _reacting() -> bool:
	return actor.has_method("is_grounded") and actor.fitted_reaction != null and actor.fitted_reaction.active

func _stance(delta: float) -> void:
	breath += delta
	var at := fposmod(breath * stance_fps, float(stance.size()))
	var lo := int(at); var hi := (lo + 1) % stance.size()
	for j in stance_bones.size():
		if stance_bones[j] >= 0: target.set_bone_pose(stance_bones[j], stance[lo][j].interpolate_with(stance[hi][j], at - lo))

var crouch_depth := 0.0
func _human_base(clip: String, grounded: bool) -> void:
	var guard := target.get_bone_global_pose(target.find_bone("Spine02")).basis.orthonormalized().get_rotation_quaternion()
	var weight := 0.0
	if clip == "TuckedCrouch":
		if actor.down_a_active: weight = clampf(1.0 + actor.down_a_elapsed / actor.sweep_entry(), 0.0, 1.0)
		elif owner_visual.crouch_exit >= 0: weight = 1.0 - smoothstep(56.0/30, 89.0/30, owner_visual.crouch_exit)
		else: weight = smoothstep(0.0, 37.0/30, owner_visual.crouch_time)
	elif clip == "DownA": weight = 1.0 - smoothstep(1.4, 89.0/30, actor.down_a_elapsed)
	elif clip == "FrogLoad": weight = clampf(float(actor.ssb_movement.squat_elapsed) / maxf(1.,actor.ssb_movement.squat_frames_for(actor.character_id)),0.,1.)
	if not grounded or weight > 0:
		if _jump.is_empty(): _jump = JSON.parse_string(FileAccess.get_file_as_string(JUMP_PATH))
		var row: Array = _jump.clips.fall_land.samples[5 if grounded else 0]
		if not grounded and actor.velocity.y > 0: row = _jump.clips.float.samples[0]
		# C/E has the same named bone order as stance C. Keep the raised guard
		# on crouch and sweep: reuse the planted compression of E's landing.
		for j in stance_bones.size():
			var i := stance_bones[j]
			if grounded and (target.get_bone_name(i) in ARMS or target.get_bone_name(i) in TRUNK): continue
			var p: Array = row[j]
			var end := Transform3D(Basis(Quaternion(p[3],p[4],p[5],p[6])),Vector3(p[0],p[1],p[2]))
			target.set_bone_pose(i,target.get_bone_pose(i).interpolate_with(end, weight) if grounded else end)
	if grounded and weight > 0:
		_orient_root("Spine02", guard)
		# E already bends the knees. Lower the guard into the crouch by the
		# remaining hip travel of that same landing, keeping the support boot planted.
		var e: Array = _jump.clips.fall_land.samples
		crouch_depth = absf(float(e[0][0][1])-float(e[5][0][1])) * target.global_basis.y.length() * weight
	if clip == "DownA":
		_copy_gesture(SWEEP_LEG); _source_direction("LeftUpLeg")
	elif clip in ["Jab", "Backhand", "OverheadChop", "SkyPoke", "ShoulderRush", "ChargeBlast", "RocketSide", "ThrusterUp", "BombDrop", "AcceptedTaunt", "ThrustSlash"]:
		_copy_gesture(TRUNK); _copy_gesture(ARMS); _source_direction("Spine02")
	# Unknown/cleared clips and cancelled moves keep the human base, never Bobo.

func _ground_feet(sweep: bool) -> void:
	target.force_update_all_bone_transforms()
	var low: float = feet.sample("Right").y
	if not sweep: low = minf(low, feet.sample("Left").y)
	var floor_y: float = actor.global_position.y if actor.has_method("is_grounded") else owner_visual.get_parent().global_position.y
	skin.global_position.y += floor_y + 0.008 - low
	if crouch_depth > 0.00001:
		var support := ["Right"] if sweep else ["Left", "Right"]
		var ankles := {}
		for side in support:
			ankles[side] = target.to_global(target.get_bone_global_pose(target.find_bone(side+"Foot")).origin)
		skin.global_position.y -= crouch_depth
		for side in support: feet.solve_leg(side, ankles[side])

# The earlier stance-C audition used a 0.20s return from actions and a
# short entry from idle. Blend the actual displayed arms, never the hidden Idle.
var last_action := ""
var edge_from: Array[Transform3D] = []
var edge_time := 0.0
var edge_span := 0.0
func _begin_edge(clip: String) -> void:
	if clip == last_action: return
	var previous := last_action
	last_action = clip
	edge_from.clear()
	if previous.is_empty() or previous == "OrcWalk" or clip == "OrcWalk": return
	# A reset/grab can cut a turn at inversion. Do not blend that old
	# rotation onto a new stock or an unrelated move.
	if previous == "HumanRoll": return
	if clip == "Idle": edge_span = 0.20
	elif previous == "Idle" and clip == "Jab": edge_span = 0.06 # done by the accelerated active frames
	else: return
	edge_time = 0.0
	for i in target.get_bone_count(): edge_from.append(target.get_bone_pose(i))

func _blend_edge(delta: float) -> void:
	if edge_from.is_empty(): return
	edge_time += delta
	var w := smoothstep(0.0, edge_span, edge_time)
	for i in edge_from.size(): target.set_bone_pose(i, edge_from[i].interpolate_with(target.get_bone_pose(i), w))
	if edge_time >= edge_span: edge_from.clear()

# The fighter's tumble and hitstun are the only clocks. Never advance a pose
# from render delta: an impact can be drawn repeatedly during intentional hitlag.
var roll_pending := false
var roll_twice := false
var roll_side := 1.0
var roll_span := 0.0
var roll_hit: Dictionary = {} # hit_feel replaces this record on each received hit

func _hit_mode() -> String:
	if not actor.has_method("is_grounded"): return ""
	if actor.controls_enabled and actor.stocks > 0 and actor.freeze_remaining <= 0 and actor.sleep_remaining <= 0 and not actor.magic_locked() and not actor.shielding:
		if actor.tumble and actor.tumble.active:
			if not roll_pending or not is_same(roll_hit, actor.hit_feel.last):
				roll_hit = actor.hit_feel.last
				roll_side = signf(actor.velocity.x) if absf(actor.velocity.x) > 0.01 else -actor.facing
				roll_twice = actor.tumble.reeling
				roll_span = actor.hitstun + actor.tumble.clock
			roll_pending = true
			return "HumanRoll"
		# A low launch can touch down mid-turn. Finish on the shoulder only
		# within its remaining hitstun. A replacement impact always wins.
		if roll_pending and actor.hitstun > 0 and is_same(roll_hit, actor.hit_feel.last) and not _reacting():
			return "HumanRoll"
		roll_pending = false
		if actor.hitstun > 0 and actor.hit_feel and actor.hit_feel.last.get("damage", 0) > 0: return "HumanRecoil"
	roll_pending = false
	return ""

# Increment a joint in the combat plane, leaving its native bind position and
# length intact. Apply distal joints first so the shoulder/hip carries the chain.
func _turn(name: String, axis: Vector3, degrees: float) -> void:
	var i := target.find_bone(name)
	var parent := target.get_bone_parent(i)
	var basis := target.global_basis
	if parent >= 0: basis *= target.get_bone_global_pose(parent).basis
	var local := (basis.inverse() * axis).normalized()
	target.set_bone_pose_rotation(i, (Quaternion(local, deg_to_rad(degrees)) * target.get_bone_pose_rotation(i)).normalized())

# Set the swing of a human segment without changing its twist, origin or length.
func _aim_segment(name: String, child: String, toward: Vector3, amount: float) -> void:
	var i := target.find_bone(name)
	var bone := target.get_bone_global_pose(i)
	var segment := target.get_bone_global_pose(target.find_bone(child)).origin - bone.origin
	var desired := (target.global_basis.inverse() * toward).normalized()
	var swing := Quaternion(segment.normalized(), desired)
	var rotation := bone.basis.orthonormalized().get_rotation_quaternion()
	_orient_root(name, Quaternion.IDENTITY.slerp(swing, amount) * rotation)

func _armour_pose(mode: String, grounded: bool) -> void:
	var face: float = actor.facing
	var side := roll_side
	var arc := 0.0
	var coil := 0.0
	var strike := 0.0
	var reach := 0.0
	if mode == "HumanRoll":
		var t: float = actor.tumble.clock if actor.tumble.active else maxf(0.0, roll_span - actor.hitstun)
		var span := clampf(roll_span * (0.94 if roll_twice else 0.80), 0.12, actor.tumble.MAX_TIME)
		var u := clampf(t / span, 0, 1)
		var phase := u * (2.0 if roll_twice else 1.0)
		# Shoulder leads into the turn; open the outside leg before planting.
		var beat := sin(PI * fposmod(phase, 1.0))
		coil = beat * beat
		reach = sin(TAU * phase)
		strike = (1.0 - smoothstep(0.0, 0.24, u))
		arc = TAU * (floorf(phase) + smoothstep(0, 1, fposmod(phase, 1.0)))
	else:
		var t: float = actor.fitted_reaction.clock if _reacting() else maxf(0.0, actor.hit_feel.last.get("hitstun_f", 0)/60.0 - actor.hitstun)
		side = actor.fitted_reaction.incoming_side if _reacting() else signf(actor.velocity.x)
		if is_zero_approx(side): side = -face
		strike = (0.82 + 0.18 * smoothstep(0.0, 0.055, t)) * (1.0 - smoothstep(0.055, 0.30, t))
	# Unequal folding legs, a closing elbow and a boxing guard, all on stance C.
	_turn("RightLeg", Vector3.BACK, -face * (57*coil + 12*reach))
	_turn("RightUpLeg", Vector3.BACK, face * (52*coil + 13*reach))
	_turn("LeftLeg", Vector3.BACK, -face * (32*coil - 13*reach))
	_turn("LeftUpLeg", Vector3.BACK, face * (21*coil - 16*reach))
	_turn("RightForeArm", Vector3.BACK, face * (47*coil + 29*strike))
	_turn("RightArm", Vector3.BACK, face * (-33*coil - 12*strike + 12*reach))
	_turn("LeftForeArm", Vector3.BACK, face * (25*coil + 14*strike))
	_turn("LeftArm", Vector3.BACK, face * (23*coil - 10*reach))
	_turn("Head", Vector3.BACK, -face*14*coil - side*8*strike)
	_turn("Spine02", Vector3.UP, face * (24*coil + 12*strike))
	_turn("Spine02", Vector3.BACK, -face*23*coil - side*32*strike)
	if mode == "HumanRoll":
		# Throw the outside elbow into the launch; bring the heavy gauntlet
		# above the temple, so it (not the skull) bears the inverted turnover.
		var cover := smoothstep(0.0, 0.82, coil)
		_aim_segment("RightArm", "RightForeArm", Vector3(side*0.80,0.48,face*0.30), cover)
		_aim_segment("RightForeArm", "RightHand", Vector3(-side*0.28,0.96,-face*0.15), cover)
	_turn("Hips", Vector3.BACK, -side * (rad_to_deg(arc) + 5*strike))
	if grounded:
		_ground_feet(false)
		if mode == "HumanRoll" and absf(sin(arc * 0.5)) > 0.01:
			# The leading glove/shoulder can be below both boots on a low roll.
			var floor_y: float = actor.global_position.y
			for part in [["Head",0.17],["RightHand",0.12],["LeftHand",0.12],["RightArm",0.13],["LeftArm",0.13]]:
				var low := target.to_global(target.get_bone_global_pose(target.find_bone(part[0])).origin).y - float(part[1])
				skin.global_position.y += maxf(0.0, floor_y - low)

func _process(delta: float) -> void:
	if not is_instance_valid(source) or not is_instance_valid(target): return
	var hit := _hit_mode()
	_begin_edge(hit if hit != "" else owner_visual.current_clip)
	target.clear_bones_global_pose_override()
	crouch_depth = 0.0
	if hit != "":
		jump_mode = ""; jump_from.clear()
		walk_fit.force = false
		walk_fit.blend_from.clear()
		skin.position.y = 0.0
		_stance(0.0)
		_armour_pose(hit, actor.is_grounded())
		target.force_update_all_bone_transforms()
		if actor.has_method("place_look_effects"): actor.place_look_effects()
		return
	var mode := _jump_mode()
	if mode != jump_mode:
		jump_from.clear()
		if mode != "":
			for i in target.get_bone_count(): jump_from.append(target.get_bone_pose(i))
		jump_mode = mode; jump_blend = 0.0
		if mode == "float": jump_time = 0.0
	if air_clip != "":
		# One of Doge's air attacks, fitted to this skeleton (flownium_airs.gd). Nothing is copied from the shared skeleton.
		skin.position.y = 0.0
		_apply_air()
		if actor.has_method("place_look_effects"): actor.place_look_effects()
		return
	var clip: String = owner_visual.current_clip
	var fighter: bool = actor.has_method("is_grounded")
	var grounded: bool = not fighter or actor.is_grounded()
	walk_fit.force = _moving_landing()
	walk_fit.prepare(target, owner_visual)
	skin.position.y = 0.0
	_stance(delta if clip == "Idle" else 0.0)
	if jump_mode == "" and not walk_fit.force: _human_base(clip, grounded)
	walk_fit.speed = absf(actor.velocity.x) if fighter else 0.0
	walk_fit.step = delta
	walk_fit.apply(target, owner_visual)
	_blend_edge(delta)
	if grounded and jump_mode == "": _ground_feet(clip == "DownA")
	if jump_mode != "": _apply_jump(delta)
	target.force_update_all_bone_transforms()
	if actor.has_method("place_look_effects"): actor.place_look_effects()
