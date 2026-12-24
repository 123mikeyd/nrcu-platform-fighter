extends Node3D
## Minimal Quark-specific receiving capsules bound to the visible approved rig.
var actor
var skeleton: Skeleton3D
var body: StaticBody3D
var shapes: Array[CollisionShape3D] = []
var debug_visible := false
const H := "mixamorig_"

func _ready() -> void:
    actor = get_parent()
    skeleton = actor.skeleton
    body = StaticBody3D.new()
    body.name = "DamageOnlyBody"
    body.collision_layer = 4
    body.collision_mask = 0
    body.set_meta("hurtbox_actor", actor)
    add_child(body)
    for region in ["Head", "Torso", "LeftLeg", "RightLeg", "LeftArm", "RightArm"]:
        var node := CollisionShape3D.new()
        node.name = region
        node.shape = CapsuleShape3D.new()
        body.add_child(node)
        shapes.append(node)
    sync()

func _point(name: String) -> Vector3:
    return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(H + name)).origin

func _fit(index: int, a: Vector3, b: Vector3, radius: float) -> void:
    var axis := b - a
    var cap := shapes[index].shape as CapsuleShape3D
    cap.radius = radius
    cap.height = maxf(radius * 2.0, axis.length() + radius * 2.0)
    shapes[index].global_transform = Transform3D(Basis.IDENTITY if axis.length_squared() < 0.00001 else Basis(Quaternion(Vector3.UP, axis.normalized())), (a + b) * 0.5)
    shapes[index].force_update_transform()

func sync() -> void:
    if not is_instance_valid(skeleton): return
    skeleton.force_update_all_bone_transforms()
    body.global_transform = Transform3D.IDENTITY
    body.collision_layer = 4 if actor.controls_enabled and actor.stocks > 0 else 0
    var hips := _point("Hips")
    var neck := _point("Neck")
    var head := _point("Head")
    _fit(0, head + Vector3.UP * 0.16, head + Vector3.UP * 0.26, 0.19)
    _fit(1, hips.lerp(neck, 0.18), hips.lerp(neck, 0.77), 0.28)
    for n in 2:
        var side := "Left" if n == 0 else "Right"
        _fit(2+n, _point(side+"UpLeg"), _point(side+"Foot"), 0.16)
        _fit(4+n, _point(side+"Arm"), _point(side+"Hand"), 0.14)
