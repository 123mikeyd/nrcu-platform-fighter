extends Node3D
## Cosmetic look for the merged Flownium/Bobo fighter: a skinned model that follows the fighter's own skeleton.
## Looks only. Contacts, hurtboxes, reach, speed and jump always come from the shared skeleton, never from this node.
const LOOKS_PATH := "res://assets/flownium/looks.json"
const SKIN_SCALE := 0.919263552286035 # fitted height of the Flownium models on the shared skeleton
const STANCE_SAMPLE := 260           # one fixed two-feet-down sample of the fitted walk, same on every look
static var _table: Dictionary = {}
var look_id := ""
var source: Skeleton3D
var target: Skeleton3D
var skin: Node3D
var mapped: Array[int] = []
var deltas: Array[Vector3] = []
var missing := 0
var walk_fit
var feet
var breath := 0.0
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
		mapped.append(s); deltas.append(target.get_bone_rest(i).origin - (source.get_bone_rest(s).origin if s >= 0 else Vector3.ZERO))
	skin.scale = Vector3.ONE * SKIN_SCALE
	process_priority = 100
	if bool(entry.get("own_walk", false)):
		walk_fit = load("res://scripts/flownium_orc_walk_fit.gd").new()
		walk_fit.setup(target)
		feet = load("res://scripts/flownium_foot_contact.gd").new(); feet.setup({"model": skin})
	_measure_emitters(entry)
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

## World position of this look's visual emitter (fist / nozzle) for effects only.
func emitter_world(bone: String, mode: String) -> Vector3:
	var set: Dictionary = emitters[mode] if emitters.has(mode) else emitters
	var p: Array = set[bone]
	return target.global_transform * target.get_bone_global_pose(target.find_bone(bone)) * Vector3(p[0], p[1], p[2])

func _process(delta: float) -> void:
	if not is_instance_valid(source) or not is_instance_valid(target): return
	if walk_fit: walk_fit.prepare(target, owner_visual)
	skin.position.y = 0.0
	source.force_update_all_bone_transforms()
	for i in target.get_bone_count():
		var s: int = mapped[i]
		if s < 0: continue
		var p := source.get_bone_parent(s)
		var local := source.get_bone_global_pose(s)
		if p >= 0: local = source.get_bone_global_pose(p).affine_inverse() * local
		local.origin += deltas[i]
		target.set_bone_pose(i, local)
	if walk_fit:
		target.force_update_all_bone_transforms()
		if owner_visual.current_clip == "Idle":
			breath += delta
			for j in walk_fit.indices.size(): target.set_bone_pose(walk_fit.indices[j], walk_fit.samples[STANCE_SAMPLE][j])
			var sp := target.find_bone("Spine01")
			if sp >= 0:
				var t := target.get_bone_pose(sp); t.basis = t.basis * Basis(Vector3.RIGHT, deg_to_rad(1.6) * sin(breath * TAU / 2.6)); target.set_bone_pose(sp, t)
		walk_fit.apply(target, owner_visual)
		if owner_visual.current_clip in ["Idle", "OrcWalk"] and actor.is_grounded():
			var low: float = minf(feet.sample("Left").y, feet.sample("Right").y)
			skin.global_position.y += actor.global_position.y + 0.008 - low
	target.force_update_all_bone_transforms()
	if actor.has_method("place_look_effects"): actor.place_look_effects()
