extends Node

const RELEASE := 0.24
const DURATION := 0.52
func source_time() -> float:
    return 2.0 * elapsed / RELEASE if elapsed <= RELEASE else lerpf(2.0,4.3,clampf((elapsed-RELEASE)/(DURATION-RELEASE),0,1))
var actor
var active := false
var elapsed := 0.0
var cast_facing := 1.0
var released := false
var release_count := 0
var air_cast := false
var air_return := 0.0
var air_sample := 0.0
const AIR_CACHE = preload("res://scripts/don_approved_cache.gd")
func release_time()->float:
    return 19.0/24.0 if air_cast else RELEASE
func duration()->float:
    return 63.0/24.0 if air_cast else DURATION
func present_air(delta:float,view)->bool:
    if active and air_cast:
        air_sample=elapsed*96.0
        AIR_CACHE.present(view.material,"warrior","ki_air",air_sample,1.0)
        view.material.set_shader_parameter("fall_weight",0.0)
        view.material.set_shader_parameter("jump_weight",0.0)
        view.gathering.hide()
        view.was_casting=false
        return true
    if air_return>0:
        var safe:bool=actor.controls_enabled and actor.stocks>0 and actor.hitstun<=0 and actor.freeze_remaining<=0 and actor.sleep_remaining<=0 and not actor.magic_locked() and not is_instance_valid(actor.caught_by) and not (actor.tumble and actor.tumble.active) and not (actor.don_selected_kit and actor.don_selected_kit.active) and not (actor.don_hurricane and actor.don_hurricane.active) and not actor.don_reflect.active
        if not safe:air_return=0;return false
        AIR_CACHE.present(view.material,"return","ki_air",air_sample,air_return/.18)
        air_return=maxf(0,air_return-delta)
    return false
func _ready() -> void:
    actor = get_parent()
func start(aim: Vector2) -> void:
    if active: return
    active = true
    air_cast = not actor.is_grounded()
    air_return = 0
    air_sample = 0
    elapsed = 0
    released = false
    cast_facing = signf(aim.x) if absf(aim.x) > 0.1 else actor.facing
    actor.facing = cast_facing
    actor.velocity.x = 0
    actor.attack_cooldown = duration()
    actor.last_move = "KI BLAST"
func cancel() -> void:
    if is_instance_valid(actor) and is_instance_valid(actor._visual_root):
        var view=actor._visual_root.get_node_or_null("DonPiedroVisual")
        if view and view.ground_jump.has_method("cancel"):view.ground_jump.cancel()
    if active: actor.attack_cooldown = 0
    active = false
    air_return = 0
    elapsed = 0
    released = false
func filter_controls(input: Dictionary) -> Dictionary:
    if not active: return input
    var filtered := input.duplicate()

    for key in ["left", "right"]: filtered[key] = false
    return filtered
var shoulder_ids:Array=[]
var air_bytes:PackedByteArray
var last_shoulder:=Vector3.ZERO
var last_muzzle:=Vector3.ZERO
func shoulder_origin(view)->Vector3:
    if shoulder_ids.is_empty():shoulder_ids=JSON.parse_string(FileAccess.get_file_as_string("res://assets/don_v006/shoulder.json")).ids
    if air_cast and air_bytes.is_empty():air_bytes=FileAccess.get_file_as_bytes("res://assets/don_piedro/complete_kit/ki_air/positions.bin")
    var center:=Vector3.ZERO
    for id in shoulder_ids:
        if air_cast:
            var offset:int=(76*8192+int(id))*12
            center+=Vector3(air_bytes.decode_float(offset),air_bytes.decode_float(offset+4),air_bytes.decode_float(offset+8))
        else:center+=view.sample_position(int(id),2.0)
    return view.to_global(center/shoulder_ids.size())
func _physics_process(delta: float) -> void:
    if not active: return
    if not actor.controls_enabled or actor.stocks <= 0 or actor.hitstun > 0 or actor.freeze_remaining > 0 or actor.sleep_remaining > 0 or actor.magic_locked() or (actor.tumble and actor.tumble.active) or (actor.revival and actor.revival.phase != "idle"):
        cancel()
        return
    if actor.counter_hitstop > 0: return
    if air_cast and actor.is_grounded():
        var retained:float=air_sample
        cancel()
        air_sample=retained;air_return=.18
        return
    elapsed = minf(duration(), elapsed + delta)
    actor.facing = cast_facing
    actor.velocity.x = 0
    if not released and elapsed + 0.000001 >= release_time():
        released = true
        release_count += 1
        var fireball = preload("res://scripts/don_fireball_projectile.gd").new()
        fireball.source = actor
        fireball.direction = cast_facing
        actor.get_parent().add_child(fireball)
        var view = actor.get_node("VisualRoot/DonPiedroVisual")
        last_muzzle = view.to_global(AIR_CACHE.socket("ki_air",19.0*4.0)) if air_cast else view.release_socket_world(cast_facing)
        last_shoulder = shoulder_origin(view)
        fireball.global_position = last_shoulder
        fireball.initial_muzzle = Vector3(last_muzzle.x,last_muzzle.y,actor.global_position.z)
        fireball.initial_pending = true
    if elapsed >= duration():
        active = false
        if air_cast:air_return=.18;actor.attack_cooldown=0
