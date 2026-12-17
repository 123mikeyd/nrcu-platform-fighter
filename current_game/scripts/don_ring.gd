extends "res://scripts/don_rko_2k23.gd"

# Borrow the extended arm from the authored chest chop. Its pose clock
# holds through the run instead of swinging back like the standing chop.
const LINE_END := .65
var running_line := false
var line_time := 0.0

func start(aim: Vector2, air: bool):
    if active: return
    var running: bool = not air and absf(aim.y) <= .1 and absf(aim.x) > .1 and actor.velocity.x * signf(aim.x) >= 6.0
    super.start(Vector2.ZERO if running else aim, air)
    if not active or move != "neutral": return
    running_line = running
    line_time = 0.0
    if running:
        actor.last_move = "CLOTHESLINE"
        direction = signf(aim.x)
        actor.attack_cooldown = LINE_END

func press_combo():
    if not running_line: super.press_combo()

func before_move():
    if not running_line:
        super.before_move()
        return
    guard()
    if not running_line: return
    actor.facing = direction
    actor.velocity.x = direction * 7.5 * (1.0 - smoothstep(.18, .46, line_time))

func after_tick(delta: float):
    if not running_line:
        super.after_tick(delta)
        return
    guard()
    if not running_line: return
    line_time += delta
    if line_time >= LINE_END:
        elapsed = CHOP_SECONDS
        finish_naturally()
        return
    elapsed = 1.07 * smoothstep(0, .13, line_time) + .09 * smoothstep(.13, .31, line_time) + .84 * smoothstep(.31, LINE_END, line_time)
    if line_time < .12 or line_time > .32: return
    var center: Vector3 = actor.global_position + Vector3(direction*.86, 1.52, 0)
    var shape := CapsuleShape3D.new()
    shape.radius = .24
    shape.height = 1.26
    var q := PhysicsShapeQueryParameters3D.new()
    q.shape = shape
    q.transform = Transform3D(Basis(Vector3.BACK, PI/2), center)
    q.collision_mask = 7
    HURT.prepare(actor,q)
    var arm := Vector3.RIGHT*.39
    preload("res://scripts/ssb_clank.gd").strike(actor,"don:clothesline",center-arm,center+arm,.24,10)
    for hit in actor.get_world_3d().direct_space_state.intersect_shape(q,64):
        var victim = HURT.resolve(hit.collider)
        if victim in targets or not actor.can_hit(victim): continue
        targets.append(victim)
        hit.position = center
        HURT.deliver(victim,10.0,Vector3(direction,.55,0).normalized(),5.1,hit,actor)
        contact_slap()

func finish_naturally():
    running_line = false
    super.finish_naturally()

func cancel():
    running_line = false
    super.cancel()
