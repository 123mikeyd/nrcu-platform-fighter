extends RefCounted
## Reusable, data-driven Quark combat queries. Only real fighters receive hits.
static func overload(actor: Node3D, values: Dictionary, power: float) -> void:
    var direction := Vector3(actor.facing, 0.38, 0)
    var center := actor.global_position + Vector3(actor.facing * 0.75, 1.0, 0)
    for target in actor.get_tree().get_nodes_in_group("fighters"):
        if not actor.can_hit(target): continue
        if target.global_position.distance_to(center) > float(values.range): continue
        target.receive_hit_from(lerpf(float(values.damage_min), float(values.damage_max), power), direction, lerpf(float(values.push_min), float(values.push_max), power), actor)

static func clear_path(actor: CharacterBody3D, destination: Vector3) -> bool:
    var space := actor.get_world_3d().direct_space_state
    var from := actor.global_position + Vector3.UP * 0.9
    var to := destination + Vector3.UP * 0.9
    var excluded: Array[RID] = []
    for fighter in actor.get_tree().get_nodes_in_group("fighters"):
        if fighter is CollisionObject3D: excluded.append(fighter.get_rid())
    var query := PhysicsRayQueryParameters3D.create(from, to, 1, excluded)
    return space.intersect_ray(query).is_empty()

static func phase_hit(actor: Node3D, center: Vector3, values: Dictionary) -> void:
    for target in actor.get_tree().get_nodes_in_group("fighters"):
        if not actor.can_hit(target): continue
        var relative: Vector3 = target.global_position - center
        if absf(relative.x) > 0.85 or absf(relative.y) > 1.4 or absf(relative.z) > 0.8: continue
        target.receive_hit_from(float(values.damage), Vector3(actor.move_heading, 0.3, 0), float(values.push), actor)
