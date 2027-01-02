extends "res://scripts/fighter.gd"
## Quark, the ring tinkerer. Specials place and use circular constructs; normals strike
## with sparks shaped by his bare hands. No staff, and no fictional lore is implied.
## Values are in moves.json, poses in poses.gd, sounds and effects are presentation only.

const MODEL = preload("res://quark/quark.glb")
const BEHAVIORS = preload("res://quark/behaviors.gd")
const POSES = preload("res://quark/poses.gd")
const FX = preload("res://scripts/kit_fx.gd")
const SOUND = preload("res://scripts/fighter_sound.gd")
const CYAN := Color(0.16, 0.86, 1.0)
const AMBER := Color(1.0, 0.62, 0.20)
const RUN_ATTACK_SPEED := 6.0   # his top speed is about 8
const TURN_MEMORY := 0.20       # how long a fresh turn in the air still counts as a back attack
var kit_values: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://quark/moves.json"))
const H := "mixamorig_" # Godot's glTF importer sanitizes source colons.
var model: Node3D
var skeleton: Skeleton3D
var poses
var fx
var move_name := ""
var move_clock := 0.0
var move_length := 0.0
var move_heading := 1.0
var move_connected := false
var move_beat := -1            # which damage window is open
var struck: Array = []
var chain_presses := 0
var chain_grace := 0.0
var chain_from := ""
var turn_from := 1.0
var turn_age := 9.0
var held_axis := 0.0
var crouch_held := false
var frame_clock := 0.0
var live_rings: Array[Dictionary] = []
var _ring_pool: Array[MeshInstance3D] = []
var _ring_fx: MeshInstance3D
var _echoes: Array[Dictionary] = []
var _echo_clock := 0.0
var _phase_distance := 0.0
var _phase_crossed: Array[int] = []
var _phase_exceptions: Array[CollisionObject3D] = []

func _stop_phase() -> void:
    for other in _phase_exceptions:
        if is_instance_valid(other): remove_collision_exception_with(other)
    _phase_exceptions.clear()

func _begin_phase() -> void:
    _stop_phase()
    for other in get_tree().get_nodes_in_group("fighters"):
        if other != self and other is CollisionObject3D:
            add_collision_exception_with(other)
            _phase_exceptions.append(other)

func _make_ring_mesh() -> TorusMesh:
    var ring := TorusMesh.new()
    ring.inner_radius = 0.41
    ring.outer_radius = 0.56
    ring.rings = 24
    ring.ring_segments = 8
    return ring

func _make_ring_material() -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.13, 0.85, 1.0, 0.86)
    mat.emission_enabled = true
    mat.emission = Color(0.13, 0.78, 1.0)
    mat.emission_energy_multiplier = 3.0
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return mat

func _make_ring_node(name_: String, mesh: TorusMesh, mat: StandardMaterial3D) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = name_
    node.mesh = mesh
    node.material_override = mat.duplicate()   # each ring fades on its own clock
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.rotation.x = PI * 0.5 # ring faces the combat camera, not a floor disc
    node.visible = false
    get_parent().add_child(node)
    return node

func ring_visual_count() -> int:
    var count := 0
    for node in _ring_pool:
        if node.visible: count += 1
    return count

func _sync_ring_visuals() -> void:
    for i in _ring_pool.size():
        _ring_pool[i].visible = i < live_rings.size()
        if i < live_rings.size():
            var left: float = live_rings[i].ttl
            var age: float = float(kit_values.rings.lifetime) - left
            _ring_pool[i].global_position = live_rings[i].pos
            _ring_pool[i].scale = Vector3.ONE * smoothstep(-0.02, 0.16, age) * (1.0 + 0.035 * sin(age * 5.0 + i))
            # The last second and a half blinks, so a ring never just vanishes.
            _ring_pool[i].material_override.albedo_color.a = 0.86 if left > 1.5 else (0.75 if fmod(left, 0.24) > 0.12 else 0.22)

func spawn_ring(at: Vector3) -> void:
    var max_live: int = int(kit_values.rings.max_live)
    if live_rings.size() >= max_live: live_rings.pop_front()
    live_rings.append({"pos": Vector3(at.x, at.y, 0), "ttl": float(kit_values.rings.lifetime)})
    _sync_ring_visuals()

func _clear_rings() -> void:
    _stop_phase()
    live_rings.clear()
    _phase_crossed.clear()
    _phase_distance = 0
    if not _ring_pool.is_empty(): _sync_ring_visuals()

func _end_move() -> void:
    move_name = ""
    move_beat = -1
    struck.clear()

func _reset_kit() -> void:
    _clear_rings()
    _end_move()
    chain_presses = 0
    chain_grace = 0.0
    turn_age = 9.0
    SOUND.stop_loop(self)

func receive_hit(hit_damage: float, direction: Vector3, base_knockback: float) -> void:
    var before := damage_percent
    super(hit_damage, direction, base_knockback)
    if damage_percent > before:
        _reset_kit()
        charging = false
        charge_time = 0

func lose_stock() -> void:
    _reset_kit()
    super()

func reset_fighter(new_spawn: Vector3, reset_stocks := false) -> void:
    _reset_kit()
    if fx: fx.clear()
    for echo in _echoes: echo.root.hide()
    super(new_spawn, reset_stocks)

func _exit_tree() -> void:
    _clear_rings()
    for node in _ring_pool:
        if is_instance_valid(node): node.queue_free()
    if is_instance_valid(_ring_fx): _ring_fx.queue_free()
    super()

func _ready() -> void:
    super()
    var receivers := preload("res://quark/hurtboxes.gd").new()
    receivers.name = "BodyHurtboxes"
    add_child(receivers)
    fx = FX.of(self)
    var ring_mesh := _make_ring_mesh()
    var ring_mat := _make_ring_material()
    for i in int(kit_values.rings.max_live):
        _ring_pool.append(_make_ring_node("QuarkRing%d" % i, ring_mesh, ring_mat))
    _ring_fx = _make_ring_node("QuarkChargeSpark", ring_mesh, ring_mat)
    _ring_fx.scale = Vector3.ONE * 0.3
    _build_echoes()

func _build_visuals() -> void:
    super()
    for child in _visual_root.get_children():
        _visual_root.remove_child(child)
        child.queue_free()
    model = MODEL.instantiate()
    model.name = "QuarkApprovedRig"
    _visual_root.add_child(model)
    skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
    # He turns left by mirroring. A double-sided material then lights him inside out (dark blue),
    # so draw front faces only.
    for mesh in model.find_children("*", "MeshInstance3D", true, false):
        for i in mesh.mesh.get_surface_count():
            var mat = mesh.get_active_material(i)
            if mat is BaseMaterial3D:
                mat = mat.duplicate()
                mat.cull_mode = BaseMaterial3D.CULL_BACK
                preload("res://scripts/legacy_palettes.gd").dye(mat, "quark", costume_id)
                mesh.set_surface_override_material(i, mat)
    # Keep the approved source silhouette close to Teknium's visible height.
    model.scale = Vector3.ONE
    model.rotation.y = PI * 0.5
    poses = POSES.new()
    poses.setup(self)

func ground_speed_multiplier() -> float:
    return super() * 0.95

# ---------------- light echoes: frozen copies of his pose left behind by a phase ----------------
func _build_echoes() -> void:
    for i in 3:
        var root := Node3D.new()
        root.name = "PhaseEcho%d" % i
        root.top_level = true
        root.visible = false
        var copy: Node3D = MODEL.instantiate()
        root.add_child(copy)
        add_child(root)
        var light: StandardMaterial3D = FX.material(Color(CYAN, 0.0))
        light.cull_mode = BaseMaterial3D.CULL_BACK
        for mesh in copy.find_children("*", "MeshInstance3D", true, false):
            mesh.material_override = light
            mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _echoes.append({"root": root, "model": copy, "sk": copy.find_children("*", "Skeleton3D", true, false)[0], "mat": light, "age": 9.0})

func _leave_echo() -> void:
    var oldest: Dictionary = _echoes[0]
    for echo in _echoes:
        if echo.age > oldest.age: oldest = echo
    oldest.age = 0.0
    oldest.root.global_transform = _visual_root.global_transform
    oldest.root.global_position.z = -0.12   # just behind him
    oldest.model.transform = model.transform
    for i in skeleton.get_bone_count(): oldest.sk.set_bone_pose(i, skeleton.get_bone_pose(i))
    oldest.root.show()

func _fade_echoes(dt: float) -> void:
    for echo in _echoes:
        if not echo.root.visible: continue
        echo.age += dt
        echo.mat.albedo_color.a = 0.24 * (1.0 - smoothstep(0.0, 0.30, echo.age))
        if echo.age >= 0.30: echo.root.hide()

# ---------------- normals ----------------
func normal() -> Dictionary:
    return kit_values.normals.get(move_name, {})

func _chain_open() -> bool:
    return (normal().has("next") or chain_grace > 0.0) and hitstun <= 0 and controls_enabled

func _short_eligible(action: String) -> bool:
    if action == "attack" and _chain_open() and freeze_remaining <= 0 and sleep_remaining <= 0 and not magic_locked(): return true
    return super(action)

# Count string presses as they arrive. Hitlag merges everything pressed during it into one
# sample, so three quick taps used to come out as two strikes.
var _counted := 0
func _unhandled_input(event: InputEvent) -> void:
    if _short_action(event) == "attack" and event.is_pressed() and not event.is_echo() and not _short_down.has("attack") and normal().has("next") and _chain_open():
        var raw := _read_raw_controls(0)
        if not raw.up and not raw.down:
            chain_presses = mini(chain_presses + 1, 2)
            _counted += 1
    super(event)

func _busy() -> bool:
    return not controls_enabled or stocks <= 0 or hitstun > 0 or freeze_remaining > 0 or sleep_remaining > 0 or magic_locked() or landing_lag > 0 or charging or (tumble != null and tumble.active)

func basic_attack(aim: Vector2, air: bool) -> void:
    if _chain_open() and not air:
        if absf(aim.y) <= 0.1:
            if move_name == "" and chain_grace > 0.0: _begin_normal(chain_from)   # a slightly late press still continues
            elif _counted > 0: _counted -= 1   # already counted above
            else: chain_presses = mini(chain_presses + 1, 2)
            return
        if move_name != "": return
    if _busy() or attack_cooldown > 0 or move_name != "": return
    if revival and not revival.permit_attack(): return
    var name := "PALM STRIKE"
    if air:
        if aim.y > 0.1: name = "PHASE DIVE"
        elif aim.y < -0.1: name = "ENERGY POP"
        elif absf(aim.x) > 0.1:
            var turned: bool = turn_age < TURN_MEMORY and turn_from * aim.x < 0
            name = "BACK-PHASE ELBOW" if turned else "PHASE SLASH"
            facing = turn_from if turned else signf(aim.x)
        else: name = "CRACKLING FIELD"
    elif aim.y > 0.1: name = "ENERGY SWEEP"
    elif aim.y < -0.1: name = "SPARK UPPERCUT"
    elif absf(aim.x) > 0.1:
        facing = signf(aim.x)
        name = "PHASE LUNGE" if velocity.x * facing > RUN_ATTACK_SPEED else "PHASE SWIPE"
    chain_presses = 0
    _begin_normal(name)

func _begin_normal(label: String) -> void:
    move_name = label
    last_move = label
    move_clock = 0.0
    move_connected = false
    move_beat = -1
    struck.clear()
    chain_grace = 0.0
    _counted = 0
    move_heading = facing
    move_length = float(normal().duration)
    attack_cooldown = move_length
    if normal().has("dash"):
        velocity.x = move_heading * float(normal().dash)
        fx.dust(global_position - Vector3(move_heading * 0.25, 0, 0), -move_heading)
    elif not normal().get("air", false): velocity.x = 0.0
    SOUND.play(self, {"PALM STRIKE": "quark_spark", "SPARK CROSS": "quark_spark_up", "RING BREAKER": "quark_break", "PHASE SWIPE": "quark_blade", "SPARK UPPERCUT": "quark_spark_up", "ENERGY SWEEP": "quark_ripple", "PHASE LUNGE": "quark_phase", "CRACKLING FIELD": "quark_field", "PHASE SLASH": "quark_blade", "BACK-PHASE ELBOW": "quark_break", "ENERGY POP": "quark_spark_up", "PHASE DIVE": "quark_dive"}[label], -9.0, maxf(0.0, float(normal().hits[0][0]) - 0.07))

# While he is planted in a ground normal the stick aims; it does not walk or turn him.
func read_controls(delta: float) -> Dictionary:
    var input: Dictionary = super(delta)
    crouch_held = input.down
    if move_name != "" and kit_values.normals.has(move_name) and not normal().get("air", false):
        input = input.duplicate()
        input.left = false
        input.right = false
    return input

# The mid-air jump animation starts with the cushion effect. Looks only: scripts/tumble_turn.gd.
func _fire_air_cushion() -> void:
    super()
    if poses: poses.aerial.second_jump()

func try_jump() -> bool:
    if move_name != "" and move_name != "Quantum Leap": return false
    return super()

func _drive_normal() -> void:
    var d := normal()
    if d.is_empty() or hitstun > 0: return
    if d.has("dash"): velocity.x = move_heading * float(d.dash) * (1.0 - smoothstep(0.22, 0.42, move_clock))
    elif not d.get("air", false):
        var step: Array = d.get("step", [0, 0, 0])
        velocity.x = move_heading * float(step[2]) if move_clock >= float(step[0]) and move_clock < float(step[1]) and _floor_ahead(move_heading) else 0.0
    elif d.has("dive"):
        if move_clock < 0.12: velocity.y = maxf(velocity.y, 1.2)
        else: velocity = Vector3(velocity.x * 0.9, -float(d.dive), 0)

func _floor_ahead(side: float) -> bool:
    var from := global_position + Vector3(side * 0.5, 0.35, 0)
    var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.85, collision_mask)
    ray.exclude = [get_rid()]
    return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _tick_normal(dt: float) -> void:
    var d := normal()
    move_clock += dt
    var air: bool = d.get("air", false)
    if air and is_grounded() and velocity.y <= 0.0:
        if move_name == "PHASE DIVE" and move_clock > 0.12:
            fx.ring(global_position + Vector3.UP * 0.05, 0.25, 1.15, 0.30, CYAN, true)
            fx.dust(global_position, 0.0, 6)
            SOUND.play(self, "quark_ripple", -10.0)
            _strike(d, d.hits[0])   # feet already on the floor still count for this landing tick
        landing_lag = maxf(landing_lag, float(d.land))
        attack_cooldown = 0.0
        _end_move()
        return
    if not air and not is_grounded() and not d.has("dash"):
        attack_cooldown = 0.0
        _end_move()
        return
    facing = move_heading
    if d.has("next") and chain_presses > 0 and move_clock >= float(d.next_at):
        chain_presses -= 1
        _begin_normal(d.next)
        return
    if move_clock >= move_length:
        if d.has("next"):
            chain_grace = 0.10
            chain_from = d.next
        _end_move()

func _strike_point(d: Dictionary) -> Vector3:
    var way := -move_heading if d.get("back", false) else move_heading
    var joint: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(H + str(d.limb))).origin
    return Vector3(joint.x + way * float(d.offset[0]), joint.y + float(d.offset[1]), 0.0)

func _check_strike() -> void:
    var d := normal()
    if d.is_empty(): return
    var point := _strike_point(d)
    for i in d.hits.size():
        var hit: Array = d.hits[i]
        if move_clock < float(hit[0]) or move_clock > float(hit[1]): continue
        if i != move_beat:
            move_beat = i
            struck.clear()
            _show_strike(d, point, i)
        _strike(d, hit)
    _trail(d, point)

func _strike(d: Dictionary, hit: Array) -> void:
    var way := -move_heading if d.get("back", false) else move_heading
    var point := _strike_point(d)
    var radius := float(d.radius)
    for target in get_tree().get_nodes_in_group("fighters"):
        if target in struck or not can_hit(target): continue
        var side: float = target.global_position.x - global_position.x
        if not d.get("around", false) and side * way <= 0: continue
        for shape in target.get_hurtbox_shapes():
            if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
            var cap := shape.shape as CapsuleShape3D
            var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
            # An uppercut comes up from the waist, so it covers the whole path, not just the fist.
            var from := Vector3(point.x, minf(point.y, global_position.y + float(d.get("column", 99.0))), 0.0)
            var pair := Geometry3D.get_closest_points_between_segments(from, point, shape.to_global(-half), shape.to_global(half))
            var nearest: Vector3 = pair[1]
            var strike_at: Vector3 = pair[0]
            if strike_at.distance_to(nearest) > radius + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
            move_connected = true
            struck.append(target)
            var toward := (signf(side) if absf(side) > 0.05 else move_heading) if d.get("around", false) else way
            preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target, float(hit[2]), Vector3(toward, float(hit[4]), 0), float(hit[3]), shape, nearest, strike_at, self)
            fx.burst(strike_at.lerp(nearest, 0.5) + Vector3(0, 0, 0.4), 7, 0.55, 0.20, AMBER)
            break

# The ring drawn at the strike is the damage area: same centre, same radius.
func _show_strike(d: Dictionary, at: Vector3, beat: int) -> void:
    var r := float(d.radius)
    var near := at + Vector3(0, 0, 0.30)
    match move_name:
        "CRACKLING FIELD":
            fx.ring(near, r * 0.35, r, 0.22, CYAN)
            for i in 5:
                var angle := TAU * i / 5.0 + beat * 0.6
                fx.bolt(near, near + Vector3(cos(angle), sin(angle), 0) * r, 0.16, CYAN if i % 2 == 0 else AMBER, i + beat * 5)
        "ENERGY SWEEP":
            fx.ring(Vector3(at.x, global_position.y + 0.05, 0), 0.18, r * 1.5, 0.26, CYAN, true)
            fx.streak(near + Vector3(-move_heading * 0.75, -0.16, 0), near + Vector3(move_heading * r, -0.16, 0), 0.09, 0.18, CYAN)
        "RING BREAKER":
            fx.ring(near, r * 0.3, r, 0.24, CYAN)
            fx.ring(near, r * 0.2, r * 0.66, 0.20, AMBER, false, 0.03)
            fx.flash(near, r * 0.55, 0.12, CYAN)
            fx.burst(near, 9, r * 1.7, 0.24, CYAN, Vector3(move_heading, 0.1, 0), 2.2)
        "ENERGY POP":
            fx.ring(near, r * 0.3, r, 0.22, CYAN)
            fx.burst(near, 7, r * 1.35, 0.22, AMBER, Vector3.UP, 2.6)
        "PHASE LUNGE", "PHASE DIVE":
            fx.ring(near, r * 0.6, r, 0.24, CYAN)
        _:
            fx.ring(near, r * 0.45, r, 0.18, CYAN)
            fx.flash(near, r * 0.42, 0.09, CYAN)

func _trail(d: Dictionary, point: Vector3) -> void:
    var first := float(d.hits[0][0]); var last := float(d.hits[-1][1])
    if move_clock < first - 0.035 or move_clock > last + 0.02: return
    if move_name in ["PHASE SWIPE", "SPARK UPPERCUT", "ENERGY SWEEP", "PHASE SLASH", "BACK-PHASE ELBOW"]:
        var way := (point - (global_position + Vector3.UP * 1.0)).normalized()
        fx.ribbon_point(point - way * float(d.radius) * 0.5 + Vector3(0, 0, 0.3), point + way * float(d.radius) * 0.7 + Vector3(0, 0, 0.3), CYAN, 0.10)
    elif move_name in ["PHASE LUNGE", "PHASE DIVE"]:
        _echo_clock -= get_physics_process_delta_time()
        if _echo_clock <= 0:
            _echo_clock = 0.055
            _leave_echo()

# ---------------- specials ----------------
func start_special(aim: Vector2) -> void:
    if _busy() or attack_cooldown > 0 or move_name != "": return
    if revival and not revival.permit_attack(): return
    chain_grace = 0.0
    if aim.y < -0.1:
        if recovery_spent: return
        _quantum_leap(aim)
    elif aim.y > 0.1:
        _collapse(aim)
    elif absf(aim.x) > 0.1:
        move_name = "Phase Rush"
        last_move = "Phase Rush"
        move_heading = signf(aim.x)
        facing = move_heading
        move_clock = 0
        _phase_distance = minf(float(kit_values.phase_rush.max_distance), float(kit_values.phase_rush.base_distance) + live_rings.size() * float(kit_values.phase_rush.distance_per_ring))
        _phase_crossed.clear()
        _begin_phase()
        attack_cooldown = _phase_distance / float(kit_values.phase_rush.speed) + float(kit_values.phase_rush.recovery)
        _echo_clock = 0.0
        fx.ring(global_position + Vector3(0, 0.95, 0.2), 0.85, 0.35, 0.22, CYAN)
        SOUND.play(self, "quark_phase", -8.0)
    else:
        move_name = "Overload"
        last_move = "Overload"
        move_clock = 0
        charging = true
        charge_time = 0
        velocity.x = 0
        SOUND.loop(self, "quark_charge", -13.0)

func _collapse(aim: Vector2) -> void:
    move_name = "Collapse / Relocate"
    last_move = move_name
    move_clock = 0
    move_length = float(kit_values.collapse.whiff_recovery)
    attack_cooldown = move_length
    var chosen := -1
    var best := INF
    for i in live_rings.size():
        var point: Vector3 = live_rings[i].pos
        var delta := point - global_position
        if absf(delta.x) > float(kit_values.collapse.max_range) or absf(delta.y) > float(kit_values.collapse.max_rise): continue
        if absf(aim.x) > 0.1 and delta.x * aim.x < 0: continue
        var destination := point - Vector3.UP * 0.8
        if not BEHAVIORS.clear_path(self, destination): continue
        if delta.length_squared() < best:
            best = delta.length_squared()
            chosen = i
    if chosen < 0: # Whiff: no teleport to nonexistent/out-of-range rings.
        fx.ring(global_position + Vector3(facing * 0.35, 1.0, 0.3), 0.30, 0.08, 0.18, AMBER)
        SOUND.play(self, "quark_fizzle", -12.0)
        return
    var chosen_point: Vector3 = live_rings[chosen].pos
    live_rings.remove_at(chosen)
    _sync_ring_visuals()
    _leave_echo()
    var left := global_position + Vector3(0, 0.95, 0.2)
    fx.ring(left, 0.95, 0.10, 0.20, CYAN)
    fx.ring(chosen_point + Vector3(0, 0, 0.2), 0.20, 1.00, 0.28, CYAN)
    fx.burst(chosen_point + Vector3(0, 0, 0.3), 8, 0.85, 0.24, AMBER)
    fx.bolt(left, chosen_point + Vector3(0, 0, 0.2), 0.14, CYAN, live_rings.size() + 3)
    SOUND.play(self, "quark_collapse", -8.0)
    global_position = chosen_point - Vector3.UP * 0.8
    velocity = Vector3.ZERO
    move_length = float(kit_values.collapse.recovery)
    attack_cooldown = move_length

func _quantum_leap(aim: Vector2) -> void:
    var values: Dictionary = kit_values.quantum_leap
    var origin := global_position
    var side := signf(aim.x) if absf(aim.x) > 0.1 else facing
    var preferred := int(values.ring_count) - (1 if absf(aim.x) > 0.1 else 2)
    var selected := Vector3.ZERO
    var found := false
    var trace := origin + Vector3(0, 0.95, 0.2)
    for i in int(values.ring_count):
        var fraction := float(i + 1) / float(values.ring_count)
        var point := origin + Vector3(side * float(values.reach) * fraction, float(values.rise) * fraction + 0.8, 0)
        var destination := point - Vector3.UP * 0.8
        if not BEHAVIORS.clear_path(self, destination): continue
        spawn_ring(point)
        if not found or i == preferred: selected = destination
        found = true
    if not found: return # Blocked arc does not grant free recovery.
    _leave_echo()
    fx.ring(trace, 0.90, 0.12, 0.20, CYAN)
    fx.bolt(trace, selected + Vector3(0, 0.95, 0.2), 0.16, CYAN, 2)
    fx.ring(selected + Vector3(0, 0.95, 0.2), 0.25, 1.05, 0.28, CYAN)
    fx.burst(selected + Vector3(0, 0.95, 0.3), 8, 0.9, 0.24, AMBER)
    SOUND.play(self, "quark_leap", -8.0)
    global_position = selected
    velocity = Vector3(0, 1.0, 0)
    recovery_spent = true
    jumps_used = 2
    move_name = "Quantum Leap"
    last_move = move_name
    move_clock = 0
    move_length = float(values.recovery)
    attack_cooldown = move_length

func release_special() -> void:
    if not charging or move_name != "Overload": return
    charging = false
    var values: Dictionary = kit_values.overload
    var full := charge_time >= float(values.charge_seconds) - 0.0001
    var power := clampf(charge_time / float(values.charge_seconds), 0.0, 1.0)
    charge_time = 0
    move_clock = 0
    move_length = float(values.recovery)
    attack_cooldown = move_length
    # Drawn to the true reach of the blast.
    var heart := global_position + Vector3(facing * 0.75, 1.0, 0.25)
    var reach := float(values.range)
    fx.ring(heart, 0.35, reach, lerpf(0.24, 0.42, power), CYAN)
    fx.ring(heart, 0.20, reach * 0.62, lerpf(0.20, 0.36, power), AMBER, false, 0.04)
    fx.flash(heart, lerpf(0.30, 1.05, power), lerpf(0.12, 0.26, power), CYAN)
    fx.burst(heart, 8 + int(8 * power), lerpf(1.2, reach, power), lerpf(0.22, 0.42, power), CYAN if power < 0.99 else AMBER)
    if full:
        fx.ring(global_position + Vector3.UP * 0.05, 0.3, reach, 0.45, AMBER, true)
        preload("res://scripts/ssb_presentation.gd").shake(self, 0.16, 0.24)
    SOUND.stop_loop(self)
    SOUND.play(self, "quark_overload_full" if full else "quark_overload", -5.0 if full else -8.0)
    BEHAVIORS.overload(self, values, power)
    if full: apply_status_damage(float(values.full_self_damage))

# ---------------- each tick ----------------
func _physics_process(dt: float) -> void:
    var held := counter_hitstop > 0   # both fighters hold still through hitlag
    _note_turn(dt)
    if not held: _drive_normal()
    super(dt)
    if ledge_grab and ledge_grab.active():
        _tick_rings(dt)
        _ring_fx.visible = false
        ledge_grab.pose()
        return
    if held: return
    frame_clock += dt
    chain_grace = maxf(0.0, chain_grace - dt)
    _tick_rings(dt)
    _fade_echoes(dt)
    _show_charge(dt)
    if move_name == "Phase Rush" and hitstun <= 0 and controls_enabled: _tick_phase(dt)
    if move_name != "" and (hitstun > 0.0 or not controls_enabled): _end_move()
    if kit_values.normals.has(move_name): _tick_normal(dt)
    elif move_name != "":
        move_clock += dt
        if not charging and move_name != "Phase Rush" and move_clock >= move_length: _end_move()
    _visual_root.scale.x = facing
    _pose(dt)
    preload("res://scripts/posed_taunt.gd").apply(self)
    if ledge_grab and move_name == "": ledge_grab.fade()
    _check_strike()

# Works for keys, pads and touch alike: remember which way he faced before a fresh direction.
func _note_turn(dt: float) -> void:
    turn_age += dt
    var axis := 0.0
    if control_type == "human":
        var raw: Dictionary = _read_raw_controls(0)
        axis = float(int(raw.right or _pending_short.has("right")) - int(raw.left or _pending_short.has("left")))
    if axis != held_axis:
        held_axis = axis
        if axis != 0.0:
            turn_from = facing
            turn_age = 0.0

func _show_charge(dt: float) -> void:
    if not is_instance_valid(_ring_fx): return
    _ring_fx.visible = charging and move_name == "Overload" and hitstun <= 0
    if not _ring_fx.visible: return
    var power := clampf(charge_time / float(kit_values.overload.charge_seconds), 0, 1)
    var heart := global_position + Vector3(facing * 0.58, 1.06, 0.12)
    _ring_fx.global_position = heart
    _ring_fx.scale = Vector3.ONE * lerpf(0.23, 0.78, power) * (1.0 + 0.05 * sin(frame_clock * lerpf(14.0, 46.0, power)))
    _ring_fx.material_override.albedo_color = Color(CYAN.lerp(AMBER, smoothstep(0.55, 1.0, power)), 0.86)
    _ring_fx.material_override.emission = _ring_fx.material_override.albedo_color
    _echo_clock -= dt
    if _echo_clock <= 0.0:
        _echo_clock = lerpf(0.16, 0.05, power)
        var angle := frame_clock * 9.0
        var rim := heart + Vector3(cos(angle), sin(angle), 0.1) * lerpf(0.5, 1.0, power)
        fx.streak(rim, heart.lerp(rim, 0.45), 0.03, 0.12, AMBER if power >= 1.0 else CYAN)

func _tick_phase(dt: float) -> void:
    var prior := global_position.x
    var travel := minf(_phase_distance, float(kit_values.phase_rush.speed) * dt)
    var next := global_position + Vector3(move_heading * travel, 0, 0)
    var advanced := travel if BEHAVIORS.clear_path(self, next) else 0.0
    if advanced > 0: global_position.x = next.x # Phase past fighters, not through level terrain.
    _phase_distance -= advanced
    _echo_clock -= dt
    if _echo_clock <= 0:
        _echo_clock = 0.05
        _leave_echo()
    for i in live_rings.size():
        var ring_x: float = live_rings[i].pos.x
        if i in _phase_crossed or (ring_x - prior) * move_heading < -0.05 or (ring_x - global_position.x) * move_heading > 0.05: continue
        _phase_crossed.append(i)
        fx.ring(live_rings[i].pos + Vector3(0, 0, 0.2), 0.5, 1.0, 0.22, AMBER)
        SOUND.play(self, "quark_ring", -12.0)
        BEHAVIORS.phase_hit(self, live_rings[i].pos, kit_values.phase_rush)
    if advanced < travel or _phase_distance < 0.01:
        _phase_distance = 0
        _end_move()
        _stop_phase()

func _tick_rings(dt: float) -> void:
    for i in range(live_rings.size() - 1, -1, -1):
        live_rings[i].ttl -= dt
        if live_rings[i].ttl <= 0: live_rings.remove_at(i)
    _sync_ring_visuals()

func cancel_for_ledge() -> void:
    _stop_phase()
    _phase_distance = 0
    _end_move()
    chain_presses = 0
    chain_grace = 0.0
    charging = false
    charge_time = 0
    attack_cooldown = 0
    SOUND.stop_loop(self)

func _pose(dt: float) -> void:
    poses.apply(dt, "Overload hold" if charging and move_name == "Overload" else move_name, move_clock)
