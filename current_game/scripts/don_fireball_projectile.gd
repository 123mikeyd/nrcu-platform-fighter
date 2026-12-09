extends "res://scripts/projectile.gd"
var impact_done := false
var artwork
func _ready() -> void:
    super._ready()
    _visual.hide()
    artwork = preload('res://scripts/don_ki_visual.gd').new()
    artwork.direction = direction
    add_child(artwork)
const HURT=preload("res://scripts/body_hurtboxes.gd")
var initial_muzzle:=Vector3.ZERO
var initial_pending:=false
func prepare_query(query):
    var excluded:Array[RID]=[]
    for fighter in get_tree().get_nodes_in_group("fighters"):
        if not source.can_hit(fighter):excluded.append(fighter.get_rid())
    query.exclude=excluded;query.collision_mask=7;HURT.prepare(source,query)
func sweep_to(end:Vector3)->bool:

    var shape:=SphereShape3D.new();shape.radius=.015
    var overlap:=PhysicsShapeQueryParameters3D.new();overlap.shape=shape;overlap.margin=0;overlap.transform=Transform3D(Basis.IDENTITY,global_position);prepare_query(overlap)
    var hits:Array=get_world_3d().direct_space_state.intersect_shape(overlap,64)
    for hit in hits:
        var body=HURT.resolve(hit.collider)
        if not body.is_in_group("fighters"):queue_free();return true
    for hit in hits:
        var body=HURT.resolve(hit.collider)
        if source.can_hit(body):contact_hit=hit;contact_hit.position=global_position;_hit_target(body);queue_free();return true
    var ray:=PhysicsRayQueryParameters3D.create(global_position,end);ray.hit_from_inside=true;prepare_query(ray)
    var hit:Dictionary=get_world_3d().direct_space_state.intersect_ray(ray)
    if not hit.is_empty():
        contact_hit=hit;var body=HURT.resolve(hit.collider)
        if body.is_in_group("fighters") and source.can_hit(body):_hit_target(body)
        queue_free();return true
    global_position=end;return false
func _physics_process(delta: float) -> void:
    if is_queued_for_deletion():return
    if not is_instance_valid(source) or source.stocks<=0 or not source.controls_enabled:queue_free();return
    lifetime-=delta
    if lifetime<=0:queue_free();return
    if initial_pending:
        initial_pending=false


        if sweep_to(initial_muzzle):return
    sweep_to(global_position+_travel_step(delta))
func _travel_step(delta: float) -> Vector3:

    return Vector3(direction * SPEED * delta, 0, move_toward(global_position.z, 0.0, 6.2 * delta) - global_position.z)
func _hit_target(target: Node3D) -> void:
    if impact_done or not is_instance_valid(source) or not source.can_hit(target): return
    impact_done = true
    if _try_absorb(target): return
    var blocked: bool = target.shielding
    preload("res://scripts/body_hurtboxes.gd").deliver(target, payload_damage(), Vector3(direction, 0.2, 0), 4.5, contact_hit, source)
    var flash = preload('res://scripts/don_ki_visual.gd').new()
    flash.is_impact = true
    get_parent().add_child(flash)
    flash.global_position = contact_hit.get('position',global_position)
func reflect(new_source: Node3D, new_color: Color) -> void:
    super.reflect(new_source, new_color)
    if artwork: artwork.direction = direction
