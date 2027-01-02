extends Node3D
# Glitchwave's Echo: a second copy of his body that replays, a fixed time late, every pose he
# held and every strike he threw. It records one frame per physics tick and shows the oldest.
var actor
var pivot: Node3D
var model: Node3D
var sk: Skeleton3D
var look: ShaderMaterial
var knife: Node3D                     # the Echo's copy of the blade in his hand
var frames: Array[Dictionary] = []
var hits: Array[Dictionary] = []     # strikes thrown this tick, waiting to be recorded
var shots: Array[Dictionary] = []
var delay := 72
var apart := 1.5
var lit := false                      # far enough from him to act
var struck: Array = []
var key := -1

func setup(a) -> void:
	actor = a
	name = "GlitchEcho"
	top_level = true
	delay = int(round(float(a.kit.echo.delay) * 60.0))
	apart = float(a.kit.echo.apart)
	pivot = Node3D.new(); add_child(pivot)
	model = load(a.INDEX.FIGHTERS[a.character_id].model).instantiate()
	pivot.add_child(model)
	sk = model.find_children("*", "Skeleton3D", true, false)[0]
	look = ShaderMaterial.new()
	look.shader = preload("res://newcomers/glitchwave/echo.gdshader")
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = look
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	knife = Node3D.new(); sk.add_child(knife)
	var blade := MeshInstance3D.new(); var shape := PrismMesh.new()
	shape.size = Vector3(0.052, 0.27, 0.016); blade.mesh = shape; blade.position = Vector3(0, 0.165, 0)
	blade.material_override = look; blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	knife.add_child(blade)
	hide()

func ready_now() -> bool:
	return frames.size() > delay

func where() -> Vector3:
	return frames[0].at if ready_now() else actor.global_position

func clear() -> void:
	frames.clear(); hits.clear(); shots.clear(); struck.clear()
	lit = false
	hide()

# Called once per physics tick, after he has been posed.
func tick(live: bool) -> void:
	# A respawn or any other jump in place starts the recording again.
	if not frames.is_empty() and (frames[-1].at as Vector3).distance_to(actor.global_position) > 1.2: clear()
	var bones := []
	for i in actor.skeleton.get_bone_count(): bones.append(actor.skeleton.get_bone_pose(i))
	frames.append({"at": actor.global_position, "face": actor.facing, "turn": actor.model.transform, "bones": bones,
		"shown": actor._visual_root.visible, "hits": hits.duplicate(), "shots": shots.duplicate(),
		"knife": actor.poses.knife.transform, "armed": actor.poses.knife.visible})
	hits.clear(); shots.clear()
	while frames.size() > delay + 1: frames.pop_front()
	if not live or not ready_now():
		lit = false; hide(); return
	var f := frames[0]
	var gap: float = (f.at as Vector3).distance_to(actor.global_position)
	lit = gap >= apart
	visible = f.shown and gap > 0.12
	global_transform = Transform3D(Basis.IDENTITY, f.at)
	pivot.scale.x = f.face
	model.transform = f.turn
	for i in sk.get_bone_count():
		var t: Transform3D = f.bones[i]
		sk.set_bone_pose_position(i, t.origin); sk.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion())
	knife.transform = f.knife; knife.visible = f.armed
	look.set_shader_parameter("power", 1.0 if lit else 0.30 * smoothstep(0.12, apart, gap))
	if not lit: return
	for h in f.hits: actor.echo_strike(h, f.at)
	for s in f.shots: actor.echo_throw(s)
