extends Node
const HURT = preload("res://scripts/body_hurtboxes.gd")
const CACHE = preload("res://scripts/don_hurricane_visual.gd")
const DURATION := 0.58
const ACTIVE_START := 0.0


const CONTACT_RADIUS := 0.09
const ACTIVE_END := 0.49
var actor
var view
var original
var active := false
var elapsed := 0.0
var direction := 1.0
var grounded_entry := false
var left_floor := false
var serial := 0
var targets := []
var contacts := []
var ids := []
func _ready():
    actor = get_parent()
func start():
    if active or actor.recovery_spent: return
    if view == null:
        view = CACHE.new()
        actor._visual_root.add_child(view)
        original = actor._visual_root.get_node("DonPiedroVisual")
        var all_ids: Array = CACHE.data.contact_vertex_ids
        for i in range(96): ids.append(all_ids[mini(all_ids.size()-1,int(i*all_ids.size()/96.0))])
    active = true
    elapsed = 0
    grounded_entry = actor.is_grounded()
    left_floor = not grounded_entry
    direction = actor.facing
    targets.clear(); contacts.clear(); serial += 1
    actor.recovery_spent = true
    actor.jumps_used = 2
    actor.attack_cooldown = DURATION
    actor.velocity.y = 12.0 if grounded_entry else 11.0
    actor.last_move = "HURRICANE KICK"
    present()


    for id in ids: query(view.to_global(CACHE.sample_position(id,0.0)),0.0)
func cancel():
    var was_active: bool = active
    if active: actor.attack_cooldown = 0
    active = false
    targets.clear()
    if view != null:
        view.hide()
        if was_active: original.refresh_recovery_exit()
        original.show()
func guard():
    if not active: return
    if not actor.controls_enabled or actor.stocks <= 0 or actor.hitstun > 0 or actor.freeze_remaining > 0 or actor.sleep_remaining > 0 or actor.magic_locked() or (actor.tumble and actor.tumble.active) or (actor.revival and actor.revival.phase != "idle") or (actor.ledge_grab and actor.is_ledge_intangible()): cancel()
func before_move(delta: float, input: Dictionary):
    if not active: return
    actor.facing = direction

    var gravity := 16.0
    var ordinary_gravity: float = actor.ssb_movement.gravity() if actor.ssb_movement else 25.0
    if elapsed > 0: actor.velocity.y += (ordinary_gravity-gravity)*delta
    var axis := float(input.right)-float(input.left)
    actor.velocity.x = clampf(move_toward(actor.velocity.x,axis*4.6,18.0*delta),-4.6,4.6)
func present():
    actor._visual_root.scale = Vector3.ONE
    view.rotation.y = 0 if direction > 0 else PI
    view.show(); original.hide()
    view.seek_source(elapsed/DURATION*(55.0/30.0))
func query(point: Vector3, time: float):
    var shape := SphereShape3D.new(); shape.radius = CONTACT_RADIUS
    var q := PhysicsShapeQueryParameters3D.new()
    q.shape = shape; q.transform = Transform3D(Basis.IDENTITY,point); q.collision_mask = 7; q.margin = 0
    HURT.prepare(actor,q)
    for hit in actor.get_world_3d().direct_space_state.intersect_shape(q,64):
        var target = HURT.resolve(hit.collider)
        if actor.can_hit(target) and target not in targets:
            targets.append(target)
            contacts.append({"elapsed":time,"point":[point.x,point.y,point.z],"radius":CONTACT_RADIUS,"victim":target.character_id,"serial":serial,"shape":hit.shape,"receiver":"fitted" if hit.collider.has_meta("hurtbox_actor") else "legacy capsule"})
            hit.position = point
            HURT.deliver(target,8.0,Vector3(direction,0.6,0).normalized(),3.8,hit,actor)
func after_tick(delta: float):
    if not active: return
    guard()
    if not active: return
    if not actor.is_grounded(): left_floor = true
    if left_floor and actor.is_grounded(): cancel(); return
    var end := minf(DURATION,elapsed+delta)
    var time := elapsed
    while time < end-0.000001:
        time = minf(time+1.0/120.0,end)
        if time >= ACTIVE_START and time <= ACTIVE_END:
            for id in ids:
                var point: Vector3 = view.to_global(CACHE.sample_position(id,time/DURATION*(55.0/30.0)))
                query(point,time)
    elapsed = end
    present()
    if elapsed >= DURATION: cancel()
