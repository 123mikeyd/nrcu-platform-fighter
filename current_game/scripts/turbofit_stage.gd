extends RefCounted

const Hurt = preload("res://scripts/body_hurtboxes.gd")
const Clank = preload("res://scripts/ssb_clank.gd")
# Timing in 60 Hz frames: contact, release, damage, push, center x/y, radius.
const KIT = {
    "JAB": [5, 16, 3, 0.65, 1.04, 1.48, .33],
    "ELBOW": [6, 18, 4, .85, 1.01, 1.39, .36],
    "HEADBUTT": [9, 29, 7, 4.8, 1.05, 1.47, .41],
    "PIT CHECK": [7, 34, 10, 4.7, .84, 1.34, .43],
}
var move := ""
var face := 1.0
var frame := 0.0
var queued := false
var victims := []
var rig
var idle_clock := 0.0
var nodding := false

func chainable():
    return move in ["JAB", "ELBOW"]

# Keep directional attacks on the original guitar and goalkeeper paths.
func handles(f, aim):
    return absf(aim.y) <= .1 and (absf(aim.x) <= .1 or f.velocity.x * signf(aim.x) >= 4.0)  # "running" threshold tracks run speed 5.0 (was 6.0 @ 7.5)

func press(f, aim):
    if move != "":
        if chainable() and aim.length_squared() < .01:
            queued = true
        return
    face = signf(aim.x) if absf(aim.x) > .1 else f.facing
    begin(f, "PIT CHECK" if f.velocity.x * face >= 4.0 else "JAB")  # "running" threshold tracks run speed 5.0 (was 6.0 @ 7.5)

func begin(f, action):
    frame = 0
    move = action
    victims.clear()
    queued = false
    f.last_move = move
    f.facing = face
    f.attack_cooldown = KIT[move][1] / 60.0
    f.attack_flash_time = 0
    if f._attack_flash: f._attack_flash.visible = false

func clear():
    if (move != "" or nodding) and is_instance_valid(rig):
        rig.skeleton.clear_bones_global_pose_override()
    move = ""
    queued = false
    nodding = false
    victims.clear()
    rig = null

func tick(f, delta):
    if move == "": return
    if not f.is_grounded() or f.hitstun > 0 or not f.controls_enabled or f.stocks <= 0 or f.freeze_remaining > 0 or f.magic_locked() or f.shielding or f.sleep_remaining > 0 or (f.tumble and f.tumble.active):
        clear()
        return
    frame += delta * 60.0
    var data = KIT[move]
    if chainable() and queued and frame >= data[1] - 4:
        begin(f, "ELBOW" if move == "JAB" else "HEADBUTT")
        return
    if frame >= data[1]:
        clear()
        return
    f.facing = face
    f.velocity.x = 0
    if move == "PIT CHECK":
        f.velocity.x = face * 6.2 * (1.0 - smoothstep(6, 19, frame))
    elif move in ["ELBOW", "HEADBUTT"] and frame <= 5:
        f.velocity.x = face * 1.8
    if frame >= data[0] and frame < data[0] + 4:
        strike(f, data)

func strike(f, data):
    var point: Vector3 = f.global_position + Vector3(face*data[4], data[5], 0)
    var direction := Vector3(face, .36, 0)
    Clank.strike(f, "stage:"+move, point, point, data[6], data[2])
    var query := PhysicsShapeQueryParameters3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = data[6]
    query.shape = sphere
    query.transform = Transform3D(Basis.IDENTITY, point)
    query.collision_mask = 7
    Hurt.prepare(f, query)
    for hit in f.get_world_3d().direct_space_state.intersect_shape(query, 64):
        var foe = Hurt.resolve(hit.collider)
        if foe in victims or not f.can_hit(foe): continue
        victims.append(foe)
        hit.position = point
        Hurt.deliver(foe, data[2], direction, data[3], hit, f)
        ripple(f, point, data[2])

func ripple(f, point, damage):
    var wave := MeshInstance3D.new()
    var ring := TorusMesh.new()
    ring.inner_radius = .89
    ring.outer_radius = 1.0
    ring.rings = 32
    ring.ring_segments = 6
    wave.mesh = ring
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.albedo_color = Color("ffd681") if damage < 10 else Color("79edff")
    wave.material_override = mat
    f.add_child(wave)
    wave.top_level = true
    wave.global_position = point + Vector3(0,0,.52)
    wave.rotation.x = PI/2
    wave.scale = Vector3.ONE*.08
    var tw = wave.create_tween()
    tw.tween_property(wave, "scale", Vector3.ONE*(.27+.033*damage), .19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tw.parallel().tween_property(mat, "albedo_color:a", 0.0, .19)
    tw.tween_callback(wave.queue_free)

# Rotate around a joint in the side-on combat plane, not the model's local axes.
func tilt(bone, angle):
    var t = rig.bone_world(bone)
    t.basis = Basis(Vector3.BACK, -face*angle)*t.basis
    rig.set_world_bone(bone,t)

func present(f, v, delta, interrupted):
    if nodding and is_instance_valid(rig):
        rig.skeleton.clear_bones_global_pose_override()
        nodding = false
    if interrupted or f.shielding or not f.controls_enabled or not f.is_grounded():
        clear()
        return
    if move == "":
        if v.current_clip == "MoshIdleV004" and f.attack_cooldown <= 0 and not f.charging and v.guitar_moves.mode == "":
            rig = v.guitar_moves
            face = f.facing
            idle_clock += delta
            nodding = true
            tilt("Head", .10 + .17*sin(idle_clock*TAU*1.8))
        return
    rig = v.guitar_moves
    rig.skeleton.clear_bones_global_pose_override()
    var data = KIT[move]
    var impact = data[0]
    var wind = sin(PI*smoothstep(0,impact,frame))
    var snap = smoothstep(impact*.46,impact,frame)*(1.0-smoothstep(impact+3,data[1],frame))
    var power = smoothstep(0,impact,frame)*(1.0-smoothstep(impact+5,data[1],frame))
    v.model.rotation.y = face*PI/2
    v.current_clip = "Stage"
    v.animation_player.play("BlockIdle",0)
    v.animation_player.speed_scale = 0
    v.animation_player.seek(0,true)
    rig.skeleton.force_update_all_bone_transforms()
    var origin = f.global_position
    var ahead = Vector3.RIGHT*face
    var check := move == "PIT CHECK"
    var butt := move == "HEADBUTT"
    var hips = rig.bone_world("Hips")
    var base = hips.origin
    var drop = (.25 if check else .09)*power
    hips.origin += ahead*((.33 if check or butt else .16)*power-.08*wind) - Vector3.UP*drop
    rig.set_world_bone("Hips",hips)
    for side in ["Left","Right"]:
        var foot = rig.bone_world(side+"Foot")
        var target = foot.origin-(hips.origin-base)
        var pole = hips.origin+ahead-Vector3.UP*.55
        rig.solve_limb(side+"UpLeg",side+"Leg",side+"Foot",target,foot.basis.orthonormalized(),pole)
    var lean = .32
    if check or butt: lean = .74
    tilt("Spine", lean*snap-.21*wind)
    tilt("Head", (.56 if butt else -.14)*snap-.12*wind)
    if v.hair_response and butt:
        v.hair_response.speeds[0] += (wind*15.0-snap*9.0)*delta
    if move in ["JAB", "ELBOW"]:
        var arm = "Right" if move == "JAB" else "Left"
        var hand = rig.bone_world(arm+"Hand")
        var reach = 1.23 if move == "JAB" else .43
        var goal = origin+ahead*reach+Vector3.UP*1.46+Vector3.BACK*.08
        var pole = origin+ahead*(.45 if move=="JAB" else 1.45)+Vector3.UP*(.74 if move=="JAB" else 1.54)
        rig.solve_arm(arm,hand.origin.lerp(goal,snap),hand.basis.orthonormalized(),pole)
