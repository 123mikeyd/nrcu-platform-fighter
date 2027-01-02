extends Node3D
## Flownium's receiving capsules. Each region is fitted to the mesh that is worn, so the list comes from
## the body file of the current stage (bodies/stage_N.json "hurtboxes"): bone, two bone-local points, radius.
var actor
var skeleton: Skeleton3D
var body: StaticBody3D
var shapes: Array[CollisionShape3D] = []
var regions: Array = []
var bones: Array[int] = []
var debug_visible := false

func _ready() -> void:
	actor = get_parent()
	skeleton = actor.sk
	body = StaticBody3D.new(); body.name = "DamageOnlyBody"; body.collision_layer = 4; body.collision_mask = 0
	body.set_meta("hurtbox_actor", actor)
	add_child(body)
	fit(actor.body.hurtboxes)

## Called when the body changes. Shapes are reused; only their fit changes.
func fit(list: Array) -> void:
	regions = list
	bones.clear()
	for r in regions: bones.append(skeleton.find_bone(r.bone))
	while shapes.size() < regions.size():
		var shape := CollisionShape3D.new(); shape.shape = CapsuleShape3D.new()
		body.add_child(shape); shapes.append(shape)
	for i in shapes.size():
		shapes[i].disabled = i >= regions.size()
		if i < regions.size(): shapes[i].name = str(regions[i].name)
	sync()

func sync() -> void:
	if not is_instance_valid(skeleton): return
	skeleton.force_update_all_bone_transforms()
	body.global_transform = Transform3D.IDENTITY
	body.collision_layer = 4 if actor.controls_enabled and actor.stocks > 0 else 0
	for i in regions.size():
		var r: Dictionary = regions[i]
		var bone: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(bones[i])
		var a: Vector3 = bone * Vector3(r.a[0], r.a[1], r.a[2]); var b: Vector3 = bone * Vector3(r.b[0], r.b[1], r.b[2])
		var axis := b - a
		var radius: float = float(r.radius) * maxf(bone.basis.x.length(), maxf(bone.basis.y.length(), bone.basis.z.length()))
		var cap := shapes[i].shape as CapsuleShape3D
		cap.radius = radius; cap.height = axis.length() + 2.0 * radius
		shapes[i].global_transform = Transform3D(Basis.IDENTITY if axis.length_squared() < 0.00000001 else Basis(Quaternion(Vector3.UP, axis.normalized())), (a + b) * 0.5)
		shapes[i].force_update_transform()
