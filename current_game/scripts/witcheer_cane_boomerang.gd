extends Node3D
const Cues = preload("res://scripts/match_cues.gd")
const OUT_RANGE := 5.0
const OUT_TIME := 0.42
const BACK_SPEED := 13.0
const SPIN := 26.0
const OUT_DAMAGE := 6.0
const BACK_DAMAGE := 4.0
const PUSH := 3.0
const MAX_LIFE := 3.0

var source: Node3D
var direction := 1.0
var returning := false
var elapsed := 0.0
var origin := Vector3.ZERO
var hit_out: Array = []
var hit_back: Array = []
var pivot: Node3D
var events: Array = []

func _ready() -> void:
    add_to_group("projectiles")
    pivot = Node3D.new()
    add_child(pivot)
    var cane: Node3D = preload("res://assets/witcheer/idle/dapper_cane_v004.scn").instantiate()
    pivot.add_child(cane)
    cane.transform = Transform3D.IDENTITY
    var box := AABB()
    var first := true
    for mesh in cane.find_children("*", "MeshInstance3D", true, false):
        var local: AABB = (pivot.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
        box = local if first else box.merge(local)
        first = false
    var longest: int = box.get_longest_axis_index()
    cane.position = -box.get_center()
    if longest == 2: pivot.rotation.y = PI / 2.0
    var length: float = box.size[longest]
    if length > 0.0001: pivot.scale = Vector3.ONE * (1.25 / length)
    origin = global_position
    if is_instance_valid(source) and source.controls_enabled:
        Cues.play(source, Cues.THROW, -13.0)

func payload_damage() -> float:
    return BACK_DAMAGE if returning else OUT_DAMAGE

func reflect(_new_source: Node3D, _new_color: Color) -> void:
    returning = true

func _home() -> Vector3:
    return source.global_position + Vector3(0, 1.0, 0)

func _finish(reason: String) -> void:
    events.append({"event": reason, "time": elapsed})
    if is_instance_valid(source):
        if reason == "caught": Cues.play(source, Cues.CATCH, -10.0)
        source.witcheer_cane_returned(reason)
    queue_free()

func _physics_process(delta: float) -> void:
    if is_queued_for_deletion(): return
    if not is_instance_valid(source) or not source.controls_enabled or source.stocks <= 0:
        _finish("owner_gone")
        return
    elapsed += delta
    if elapsed > MAX_LIFE:
        _finish("timeout")
        return
    pivot.rotation.z -= direction * SPIN * delta
    var start := global_position
    var end := start
    if not returning:
        var t: float = clampf(elapsed / OUT_TIME, 0, 1)
        end = origin + Vector3(direction * OUT_RANGE * (1.0 - (1.0 - t) * (1.0 - t)), 0, 0)
        if t >= 1.0: returning = true
    else:
        var to_home: Vector3 = _home() - start
        to_home.z = 0
        if to_home.length() <= BACK_SPEED * delta + 0.35:
            _finish("caught")
            return
        end = start + to_home.normalized() * BACK_SPEED * delta
    var query := PhysicsRayQueryParameters3D.create(start, end)
    query.exclude = [source.get_rid()]
    for fighter in get_tree().get_nodes_in_group("fighters"):
        if not source.can_hit(fighter) or fighter in (hit_back if returning else hit_out):
            query.exclude += [fighter.get_rid()]
    preload("res://scripts/body_hurtboxes.gd").prepare(source, query)
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        var contact: Dictionary = hit.duplicate()
        var collider = preload("res://scripts/body_hurtboxes.gd").resolve(hit.collider)
        if collider.is_in_group("fighters") and source.can_hit(collider):
            var ledger: Array = hit_back if returning else hit_out
            if collider not in ledger:
                ledger.append(collider)
                var travel: float = signf(end.x - start.x) if absf(end.x - start.x) > 0.0001 else direction
                if (collider.doge_counter and collider.doge_counter.intercept(payload_damage(), source)) or collider.absorb_witcheer_projectile(source, payload_damage()):
                    returning = true
                else:
                    var damage_before: float = collider.damage_percent
                    preload("res://scripts/body_hurtboxes.gd").deliver(collider, payload_damage(), Vector3(travel, 0.25, 0), PUSH, contact, source)
                    if collider.damage_percent > damage_before: Cues.play(source, Cues.HIT, -9.0)
                    events.append({"event": "hit", "leg": "back" if returning else "out", "target": collider.character_id, "damage": payload_damage(), "time": elapsed})
        elif not returning:
            returning = true
            end = start
    global_position = end
