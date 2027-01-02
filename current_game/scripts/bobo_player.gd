extends "res://scripts/fighter.gd"


var motion_origin := Vector3.ZERO
var down_air
func ground_speed_multiplier() -> float:
    var inherited := super.ground_speed_multiplier()
    if not is_grounded(): return inherited
    if is_instance_valid(_visual_root):
        var v = _visual_root.get_node_or_null("BoboVisual")
        if v and (v.landing >= 0 or v.airborne) and landing_holds_movement(): return 0.0

    return inherited * walk_speed() / MOVE_SPEED
# Mike 12-18: "Flownium should not be slow, Bobo should be slow" -- Bobo ~25% slower and ~12% stronger than Flownium.
# Flownium walks at the roster-standard MOVE_SPEED (7.5). Bobo was 2.0, then 5.625 (0.75x); Mike 12-18 set 4.2, still the slowest in
# the roster (Don 6.0). Every Bobo hit is x1.12 via attack_damage_scale(), read in body_hurtboxes.deliver*.
const WALK_SPEED := 4.2 # Mike 12-18: "around 4.2" (56% of Flownium); slowest in the roster
const DAMAGE_SCALE := 1.12
func walk_speed() -> float: return WALK_SPEED
# Bobo stands still while his landing plays (11/30 s). Flownium overrides this and keeps moving, like the other fighters.
func landing_holds_movement() -> bool: return true
func attack_damage_scale() -> float: return DAMAGE_SCALE
var ground_attacks
var bomb_drop
var cannon_airs
var look # cosmetic model following the shared skeleton (null = Bobo look). Never read by contacts.
func _ready() -> void:
    character_id = "bobo"
    fighter_name = roster_title()
    super._ready()
    # Match the shared movement capsule to the new player rig, not the boss.
    for node in get_children():
        if node is CollisionShape3D and node.shape is CapsuleShape3D:
            node.shape.radius = .48
            node.shape.height = 1.76
            node.position.y = .88
            break

    down_air = load("res://scripts/bobo_down_air.gd").new()
    down_air.name = "BoboDownAir"
    add_child(down_air)
    ground_attacks = load("res://scripts/bobo_ground_attacks.gd").new()
    ground_attacks.name = "BoboGroundAttacks"
    add_child(ground_attacks)
    bomb_drop = load("res://scripts/bobo_bomb_drop.gd").new()
    bomb_drop.name = "BoboBombDrop"
    add_child(bomb_drop)
    cannon_airs = load("res://scripts/bobo_cannon_airs.gd").new()
    cannon_airs.name = "BoboCannonAirs"
    add_child(cannon_airs)
func roster_title() -> String: return "BOBO"
func _build_visuals() -> void:
    super._build_visuals()
    for child in _visual_root.get_children():
        _visual_root.remove_child(child)
        child.queue_free()
    var visual = load("res://scripts/bobo_player_visual.gd").new()
    visual.name = "BoboVisual"
    # Flownium (flownium_player.gd) picks one of his looks with the costume slot; Bobo's costumes 01-04 are his own palettes.
    var Look = load("res://scripts/flownium_look.gd")
    visual.costume_id = costume_id if not Look.has_model(costume_id) else "01"
    _visual_root.add_child(visual)
    look = null
    if Look.has_model(costume_id):
        var node = Look.new()
        node.name = "FlowniumLook"
        visual.add_child(node)
        if node.setup(visual, costume_id): look = node
        else: node.queue_free()
    get_node("PlayerLabel").position.y = 2.26
# [tumble job] Hermes Crab's curled ball (TumbleHold) turns over once on a plain launch. Timing is the shared
# scripts/tumble_turn.gd; the turn waits until his own flinch has handed over to the ball. Looks only; the reel
# roll (TumbleRoll), the flinch and Flownium (who borrows this script) are untouched.
var ball_turn = preload("res://scripts/tumble_turn.gd").new()
func _turn_ball(sk: Skeleton3D) -> void:
    if absf(ball_turn.angle) < 0.0005: return
    var hips := sk.find_bone("Hips")
    var t := sk.get_bone_global_pose(hips)
    var world := sk.global_basis.orthonormalized()
    var roll: Basis = (world.inverse() * Basis(Vector3.BACK, -ball_turn.way * ball_turn.angle) * world).orthonormalized()
    var centre: Vector3 = t.origin.lerp(sk.get_bone_global_pose(sk.find_bone("Spine01")).origin, 0.5)
    sk.set_bone_global_pose(hips, Transform3D(roll * t.basis, centre + roll * (t.origin - centre)))
    sk.force_update_all_bone_transforms()

func _update_move_visuals(delta := 0.0, interrupted := false) -> void:
    super._update_move_visuals(delta, interrupted)
    if accepted_taunt and accepted_taunt.active: return
    if summon_warmup and summon_warmup.active: return
    if not _visual_root: return
    var visual = _visual_root.get_node_or_null("BoboVisual")
    if not visual: return
    _visual_root.scale = Vector3.ONE
    if tumble and character_id == "bobo" and look == null:   # [tumble job] keep the ball's turn in step with the flight
        if ball_turn.actor == null: ball_turn.setup(self); ball_turn.hold = tumble.BOBO_TUMBLE_ENTRY
        ball_turn.update(delta)
    if freeze_remaining <= 0:
        visual.model.rotation.y = (thrust_facing if thrust_active else facing) * PI / 2
    if interrupted or not controls_enabled or stocks <= 0:
        visual.cancel_locomotion()
        visual.react("Idle")
        return
    if tumble and tumble.active and freeze_remaining <= 0 and not is_instance_valid(caught_by) and tumble.clock >= tumble.BOBO_TUMBLE_ENTRY:

        if fitted_reaction and fitted_reaction.active: fitted_reaction.clear()
        visual.cancel_locomotion()
        visual.present_tumble(tumble.clock - tumble.BOBO_TUMBLE_ENTRY, tumble.reeling)
        if character_id == "bobo" and look == null and not tumble.reeling: _turn_ball(visual.contact.sk)   # [tumble job]
        return
    visual.end_tumble()
    if freeze_remaining > 0 or is_instance_valid(caught_by) or hitstun > 0 or (tumble and tumble.active):
        visual.cancel_locomotion()
        return
    if fitted_reaction and fitted_reaction.active:
        visual.cancel_locomotion()
        return
    if down_air and down_air.active:
        down_air.present()
        return
    if ground_attacks and ground_attacks.active:
        ground_attacks.present()
        return
    if bomb_drop and bomb_drop.active:
        bomb_drop.present()
        return
    if cannon_airs and cannon_airs.active:
        cannon_airs.present()
        return
    if not special_move.is_empty():
        present_bobo_special()
        return
    if down_a_active:
        present_down_a()
        return
    if thrust_active:
        visual.cancel_locomotion()
        visual.seek_thrust(thrust_source_time())
        return
    if visual.present_crouch(self,delta): return
    visual.locomotion(self, delta)

var special_move := ""
var special_time := 0.0
var special_facing := 1.0
var special_power := 0.0
var special_fired := false
var special_serial := 0
var special_shots: Array = []
var special_effect
var special_targets: Array = []
var special_nozzles:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/bobo/special_nozzles.json"))
func reset_air_resources() -> void:
    if special_move == "up": return
    super.reset_air_resources()
func special_allowed() -> bool:
    return controls_enabled and stocks > 0 and hitstun <= 0 and freeze_remaining <= 0 and not magic_locked() and not (tumble and tumble.active) and (not revival or revival.phase == "idle")
func start_special(aim: Vector2) -> void:
    cancel_presentation_taunt("special")
    if not special_allowed() or not special_move.is_empty() or thrust_active or down_a_active or (ground_attacks and ground_attacks.active) or (bomb_drop and bomb_drop.active) or (cannon_airs and cannon_airs.active) or attack_cooldown > 0 or landing_lag > 0 or counter_hitstop > 0: return
    if aim.y > 0.1:
        bomb_drop.begin() # REVIEW CANDIDATE: Flownium's bomb drop
        return
    if aim.y < -0.1:
        if recovery_spent: return
        recovery_spent = true
        jumps_used = 2
        special_move = "up"
    elif absf(aim.x) > 0.1:
        special_move = "side"
        facing = signf(aim.x)
    else: special_move = "neutral_charge"
    special_time = 0
    special_facing = facing
    special_fired = false
    special_serial += 1
    charging = special_move == "neutral_charge"
    charge_time = 0
    velocity.x = 0
    special_targets.clear()
    if not special_effect:
        special_effect = load("res://scripts/bobo_thruster_effect.gd").new()
        add_child(special_effect)
    _cancel_locomotion_episode()
    last_move = "CLAW BLAST — HOLD / RELEASE"
func release_special() -> void:
    if special_move != "neutral_charge": return
    special_power = clampf(charge_time / MAX_CHARGE_TIME,0,1)
    charging = false
    charge_time = 0
    special_move = "neutral_release"


func cancel_bobo_special(clear_shots := true) -> void:
    if not special_move.is_empty(): attack_cooldown = 0
    special_move = ""
    special_time = 0
    charging = false
    charge_time = 0
    if clear_shots:
        for shot in special_shots:
            if is_instance_valid(shot) and shot.source == self: shot.queue_free()
        special_shots.clear()
    if special_effect: special_effect.hide()
func _tick_character_move(delta: float) -> void:
    super._tick_character_move(delta)
    if special_move.is_empty(): return
    if not special_allowed():
        cancel_bobo_special()
        return
    special_time = advance_special_time(special_time, delta)
    facing = special_facing
    velocity.x = 0
    attack_cooldown = 0.05
    if special_move == "up" and special_time >= 17.0/30.0 and special_time < 63.0/30.0:
        velocity.y = special_up_speed()
    if special_move == "side" and special_time >= 18.0/30.0 and special_time < 41.0/30.0:
        velocity.x = special_facing * special_side_speed()
    if special_move == "neutral_charge": special_time = minf(special_time,48.0/30.0)
    if special_move == "neutral_release" and special_time >= 58.0/30.0 and not special_fired:
        present_bobo_special()
        special_fired = true
        fire_charge_shot()
    if special_time >= (77.0/30.0 if special_move == "side" else 95.0/30.0): cancel_bobo_special(false)
func fire_charge_shot() -> void:
    place_charge_shot(load("res://scripts/bobo_charge_shot.gd").new())

func place_charge_shot(shot) -> void:
    shot.source = self
    shot.direction = special_facing
    shot.power = special_power
    get_parent().add_child(shot)
    shot.global_position = special_hand_world("LeftHand")
    special_shots.append(shot)

## Shared gameplay point on the shared skeleton: identical for every look.
# special_time runs on the special's source-animation clock (thrust windows, poses, jets and the end all read it).
# These hooks let a fighter play that same timeline faster or travel faster; Bobo keeps 1x, 3.7 and 7.0.
func advance_special_time(t: float, delta: float) -> float: return t + delta
func special_up_speed() -> float: return 3.7
func special_side_speed() -> float: return 7.0
func special_hand_world(bone: String) -> Vector3:
    return shared_hand_point(bone, special_move if special_move in ["up","side"] else "neutral")
func shared_hand_point(bone: String, mode: String) -> Vector3:
    var v = _visual_root.get_node("BoboVisual")
    var sk: Skeleton3D = v.model.find_children("*","Skeleton3D",true,false)[0]
    var point:Array=special_nozzles[mode][bone]
    return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)) * Vector3(point[0],point[1],point[2])
## Where effects are DRAWN for the current look (fist / nozzle of the visible model). Visual only.
func visual_emitter(bone: String, mode: String) -> Vector3:
    if look and is_instance_valid(look): return look.emitter_world(bone, mode)
    return shared_hand_point(bone, mode)
## Called by the look after it has posed its model each frame, so drawn effects sit on the visible hands.
func place_look_effects() -> void:
    if special_effect and special_effect.visible: special_effect.place_visuals(self)
    if cannon_airs and cannon_airs.active: cannon_airs.place_glows()
func present_bobo_special() -> void:
    var v = _visual_root.get_node("BoboVisual")
    v.model.rotation.y = special_facing * PI/2
    if special_move == "up":
        v.model.rotation.y += TAU * clampf((special_time-17.0/30.0)/(46.0/30.0),0,1)
    v.pose_at("ThrusterUp" if special_move == "up" else "RocketSide" if special_move == "side" else "ChargeBlast",special_time)
    if special_effect: special_effect.present(self)


const SWEEP_RATE := 6.0
const DOWN_A_DURATION := 89.0/30.0
var down_a_manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/bobo/down_a_v003.json"))
var down_a_active := false
var down_a_elapsed := 0.0
var down_a_facing := 1.0
var down_a_serial := 0
var down_a_targets: Array = []
func down_a_allowed() -> bool:
    return controls_enabled and stocks > 0 and is_grounded() and hitstun <= 0 and freeze_remaining <= 0 and not magic_locked() and not (tumble and tumble.active) and (not revival or revival.phase == "idle")
func sweep_entry() -> float:
    return (24.0 if look else 37.0) / 30.0
func begin_down_a() -> bool:
    if not down_a_allowed() or down_a_active or thrust_active or attack_cooldown > 0 or counter_hitstop > 0 or landing_lag > 0: return false
    var v = _visual_root.get_node("BoboVisual")

    var entry: float = maxf(0,sweep_entry()-v.crouch_time)
    v.cancel_locomotion()
    down_a_elapsed = -entry
    down_a_active = true
    down_a_facing = facing
    down_a_serial += 1
    down_a_targets.clear()
    velocity.x = 0
    attack_cooldown = (DOWN_A_DURATION + entry) / SWEEP_RATE
    last_move = "HYDRAULIC SWEEP"
    present_down_a()
    return true
func present_down_a() -> void:
    var v = _visual_root.get_node("BoboVisual")
    facing = down_a_facing
    v.model.rotation.y = facing*PI/2
    if down_a_elapsed < 0:
        v.pose_at("TuckedCrouch",sweep_entry()+down_a_elapsed)
    else:
        v.pose_at("DownA",minf(down_a_elapsed,DOWN_A_DURATION))
        var sk:Skeleton3D=v.contact.sk
        var weight:=smoothstep(.1,.75,down_a_elapsed)*(1.-smoothstep(1.22,2.58,down_a_elapsed))
        var arc:=smoothstep(.54,1.22,down_a_elapsed)
        ground_attacks.guide(sk,"LeftArm","LeftForeArm",Vector3(.5,-.6,-.4),weight)
        ground_attacks.guide(sk,"LeftForeArm","LeftHand",Vector3(-.35,.28,1),weight)
        ground_attacks.guide(sk,"LeftUpLeg","LeftLeg",Vector3(.72-arc,-.35,1),weight)
        ground_attacks.guide(sk,"LeftLeg","LeftFoot",Vector3(.56-arc,-.42,1),weight)
        ground_attacks.guide(sk,"LeftFoot","LeftToeBase",Vector3(.55-arc,.04,1),weight)
        sk.force_update_all_bone_transforms()
func cancel_down_a() -> void:
    if not down_a_active: return
    down_a_active = false
    down_a_elapsed = 0.0
    down_a_targets.clear()
    attack_cooldown = 0.0
func tick_down_a(delta: float) -> void:
    if not down_a_active: return
    if not down_a_allowed():
        cancel_down_a()
        return
    if counter_hitstop > 0: return
    var start := down_a_elapsed
    var end := start+delta*SWEEP_RATE
    if look and start < 0: end += minf(-start*.5,delta*SWEEP_RATE)
    var lo := maxf(start,float(down_a_manifest.active_start))
    var hi := minf(end,float(down_a_manifest.active_end))
    if hi >= lo:
        var steps := maxi(1,ceili((hi-lo)*240.0))
        for step in range(steps+1):
            down_a_elapsed = lerpf(lo,hi,float(step)/steps)
            present_down_a()
            query_down_a_contact()
            if not down_a_active: return
    down_a_elapsed = end
    present_down_a()
    if end >= DOWN_A_DURATION:
        cancel_down_a()
        var v = _visual_root.get_node("BoboVisual")
        v.cancel_locomotion()
func sweep_shape() -> ConvexPolygonShape3D:
    var v = _visual_root.get_node("BoboVisual")
    var sk: Skeleton3D = v.model.find_children("*","Skeleton3D",true,false)[0]
    # Sample the visible shin and boot on the shared combat plane.
    var points := PackedVector3Array()
    for bone in ["LeftLeg","LeftFoot","LeftToeBase"]:
        var center:Vector3=sk.global_transform*ground_attacks.point(sk,bone)-global_position
        center.z=0
        for axis in [Vector3.UP,Vector3.RIGHT,Vector3.BACK]:
            points.append(center+axis*.13);points.append(center-axis*.13)
    var shape := ConvexPolygonShape3D.new()
    shape.points = points
    return shape

func query_down_a_contact() -> void:
    if not down_a_active or not down_a_allowed() or counter_hitstop > 0: return
    if down_a_elapsed < float(down_a_manifest.active_start)-0.000001 or down_a_elapsed > float(down_a_manifest.active_end)+0.000001: return
    var shape := sweep_shape()
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.transform = Transform3D(Basis.IDENTITY,global_position)
    query.collision_mask = 1 | 4
    query.exclude = [get_rid()]
    query.margin = 0
    var cv: Array = SsbClankScript.shape_volume(shape, global_position)
    SsbClankScript.strike(self, "bobo:down_a", cv[0], cv[1], cv[2], float(down_a_manifest.damage)) # SSB clank volume
    var hurt = preload("res://scripts/body_hurtboxes.gd")
    var space = get_world_3d().direct_space_state
    var hits := sweep_contacts(query)
    for result in hits:
        var target = hurt.resolve(result.collider)
        if not can_hit(target) or target in down_a_targets: continue
        if (target.global_position.x-global_position.x)*down_a_facing <= 0: continue
        down_a_targets.append(target)
        var contact = result if result.has("position") else hurt.shape_contact(space,query,result,hits)
        hurt.deliver(target,float(down_a_manifest.damage),Vector3(down_a_facing*.58,.82,0),4.5,contact,self)



func sweep_contacts(query: PhysicsShapeQueryParameters3D) -> Array:
    var hurt = preload("res://scripts/body_hurtboxes.gd")
    hurt.prepare(self,query)
    var space = get_world_3d().direct_space_state
    var hits = space.intersect_shape(query,32)
    return hits

var thrust_active := false
var thrust_elapsed := 0.0
var thrust_sample_elapsed := 0.0
var thrust_facing := 1.0
var thrust_targets: Array = [[], []]
var thrust_serial := 0
var thrust_rest := 0.0
func begin_thrust_slash(direction: float) -> bool:
    if thrust_active or thrust_rest > 0 or not controls_enabled or stocks <= 0 or hitstun > 0 or freeze_remaining > 0 or magic_locked(): return false
    if attack_cooldown > 0 or landing_lag > 0 or not is_grounded() or (tumble and tumble.active): return false
    if revival and not revival.permit_attack(): return false
    thrust_active = true
    thrust_elapsed = 0
    thrust_sample_elapsed = 0.0
    thrust_facing = signf(direction) if direction != 0 else facing
    facing = thrust_facing
    thrust_targets = [[], []]
    thrust_serial += 1
    velocity.x = 0
    attack_cooldown = THRUST_DURATION
    last_move = "TWO-HIT CLAWS"
    _visual_root.get_node("BoboVisual").react("ThrustSlash")
    return true


const THRUST_SPEED := 2.0
const THRUST_DURATION := 4.4 / THRUST_SPEED
func thrust_timing_time() -> float:
    return thrust_elapsed * THRUST_SPEED
func thrust_source_time() -> float:
    var time := thrust_timing_time()
    return clampf(time * 0.5 if time <= 1.2 else time - 0.6, 0, 3)
func cancel_thrust_slash() -> void:
    thrust_active = false
    thrust_elapsed = 0
    thrust_sample_elapsed = 0.0
    thrust_targets = [[], []]
    thrust_rest = 1.0
    attack_cooldown = 0
    if _visual_root:
        var v = _visual_root.get_node_or_null("BoboVisual")
        if v and v.current_clip == "ThrustSlash": v.react("Idle")
func _cancel_locomotion_episode() -> void:
    if is_instance_valid(_visual_root):
        var v = _visual_root.get_node_or_null("BoboVisual")
        if v: v.cancel_locomotion()
func cancel_magic() -> void:
    if down_air: down_air.cancel()
    if ground_attacks: ground_attacks.cancel()
    if bomb_drop: bomb_drop.cancel()
    if cannon_airs: cannon_airs.cancel()
    cancel_bobo_special()
    cancel_down_a()
    _cancel_locomotion_episode()
    cancel_thrust_slash()
    super.cancel_magic()
func cancel_for_grab() -> void:
    if down_air: down_air.cancel()
    if ground_attacks: ground_attacks.cancel()
    if bomb_drop: bomb_drop.cancel()
    if cannon_airs: cannon_airs.cancel()
    cancel_bobo_special()
    cancel_down_a()
    _cancel_locomotion_episode()
    cancel_thrust_slash()
    super.cancel_for_grab()
func tick_thrust_slash(delta: float) -> void:
    if not thrust_active: return
    if not controls_enabled or stocks <= 0 or hitstun > 0 or freeze_remaining > 0 or magic_locked() or not is_grounded():
        cancel_thrust_slash()
        return
    thrust_elapsed += delta
    var v = _visual_root.get_node("BoboVisual")
    v.seek_thrust(thrust_source_time())
    if thrust_elapsed >= THRUST_DURATION:
        cancel_thrust_slash()


        thrust_rest = 0.0
var thrust_manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/bobo/thrust_slash.json"))
func can_hit(target: Node) -> bool:
    return controls_enabled and stocks > 0 and super.can_hit(target)
func thrust_bone_transform(hit: int) -> Transform3D:
    var v = _visual_root.get_node("BoboVisual")
    v.model.rotation.y = thrust_facing * PI / 2
    v.seek_thrust(thrust_source_time())
    var sk: Skeleton3D = v.model.find_children("*", "Skeleton3D", true, false)[0]
    return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(str(thrust_manifest.hits[hit].bone)))
func thrust_claw_center(hit: int) -> Vector3:
    var p: Array = thrust_manifest.hits[hit].centroid
    return thrust_bone_transform(hit) * Vector3(p[0], p[1], p[2])
func query_thrust_contacts() -> void:
    if not thrust_active or not controls_enabled or stocks <= 0 or hitstun > 0 or freeze_remaining > 0 or magic_locked(): return
    var end := thrust_elapsed
    var start := minf(thrust_sample_elapsed, end)
    thrust_sample_elapsed = end
    var overlaps_window := false
    for event in thrust_manifest.hits:
        if end * THRUST_SPEED >= float(event.active_start) and start * THRUST_SPEED <= float(event.active_end):
            overlaps_window = true
    if not overlaps_window: return



    var steps := maxi(1, ceili((end - start) * THRUST_SPEED * 240.0 - 0.00001))
    for step in range(steps + 1):
        thrust_elapsed = lerpf(start, end, float(step) / steps)
        _query_thrust_pose_contacts()
        if not thrust_active: return
    thrust_elapsed = end

    _visual_root.get_node("BoboVisual").seek_thrust(thrust_source_time())
func _query_thrust_pose_contacts() -> void:
    if not thrust_active or not controls_enabled or stocks <= 0 or hitstun > 0 or freeze_remaining > 0 or magic_locked(): return
    var time := thrust_timing_time()
    for hit in 2:
        var event: Dictionary = thrust_manifest.hits[hit]
        if time + 0.000001 < float(event.active_start) or time > float(event.active_end) + 0.000001: continue
        var transform := thrust_bone_transform(hit)
        var points := PackedVector3Array()


        for p in event.hull_points:
            points.append(transform * Vector3(p[0], p[1], p[2]) - global_position)
        var shape := ConvexPolygonShape3D.new()
        shape.points = points
        var query := PhysicsShapeQueryParameters3D.new()
        query.shape = shape
        query.transform = Transform3D(Basis.IDENTITY, global_position)
        query.collision_mask = 1 | 4
        query.exclude = [get_rid()]
        query.margin = 0
        preload("res://scripts/body_hurtboxes.gd").prepare(self, query)
        var tcv: Array = SsbClankScript.shape_volume(shape, global_position)
        SsbClankScript.strike(self, "bobo:thrust:%s" % str(hit), tcv[0], tcv[1], tcv[2], float(event.damage)) # SSB clank volume
        var space = get_world_3d().direct_space_state
        var hits = space.intersect_shape(query, 32)
        for result in hits:
            var target = preload("res://scripts/body_hurtboxes.gd").resolve(result.collider)
            if not can_hit(target) or target in thrust_targets[hit]: continue
            if (target.global_position.x - global_position.x) * thrust_facing <= 0: continue
            thrust_targets[hit].append(target)
            var contact = preload("res://scripts/body_hurtboxes.gd").shape_contact(space,query,result,hits)
            preload("res://scripts/body_hurtboxes.gd").deliver(target,float(event.damage), Vector3(thrust_facing,0,0), float(event.knockback),contact, self)


            if hit == 0:
                target.velocity = target.velocity.limit_length(0.15)

                if target.tumble: target.tumble.clear()
func basic_attack(aim: Vector2, airborne: bool) -> void:
    cancel_presentation_taunt("attack")
    if not special_move.is_empty() or (bomb_drop and bomb_drop.active) or (cannon_airs and cannon_airs.active): return
    if down_air and down_air.active: return # flip and settle are not attack-cancelable
    if airborne and aim.y > 0.5:
        down_air.start()
        return
    if not airborne and aim.y > 0.5:
        begin_down_a()
        return
    if airborne:
        # Mike 12-15 kit merger: Flownium's cannon air attacks fill the three open air slots.
        if aim.y < -0.5: cannon_airs.begin("up_air")
        elif absf(aim.x) > 0.5 and absf(aim.y) <= 0.5:
            if not cannon_airs.active: facing = signf(aim.x)
            cannon_airs.begin("side_air")
        elif aim.length() < 0.1: cannon_airs.begin("neutral_air")
        return
    if down_a_active or thrust_active: return
    # Mike 12-12: up = sky poke, side = overhead chop, neutral = quick jab then backhand (one press each).
    # The old 2.2 s two-hit claws (begin_thrust_slash) are no longer on an input.
    if aim.y < -0.5:
        ground_attacks.start("sky_poke")
    elif absf(aim.x) >= 0.5:
        if not ground_attacks.active: facing = signf(aim.x)
        ground_attacks.start("shoulder" if run_time >= .20 and velocity.x * facing > 1.6 else "chop")
    else:
        ground_attacks.neutral_press()

func _short_eligible(action: String) -> bool:
    # A quick tap during the jab must reach basic_attack to queue the backhand; the shared rule drops
    # attack taps while attack_cooldown is running unless the fighter is in a known combo.
    if action == "attack" and ground_attacks and ground_attacks.active and ground_attacks.move == "jab":
        var saved := attack_cooldown
        attack_cooldown = 0.0
        var eligible := super._short_eligible(action)
        attack_cooldown = saved
        return eligible
    return super._short_eligible(action)
func read_controls(delta: float) -> Dictionary:
    var input = super.read_controls(delta).duplicate() # Never mask the bot's cached intent in place.
    if thrust_active or down_a_active or (ground_attacks and ground_attacks.active) or (bomb_drop and bomb_drop.active and not bomb_drop.airborne) or (cannon_airs and cannon_airs.active) or not special_move.is_empty():

        for action in ["left", "right", "up", "down", "jump"]:
            input[action] = false
    return input
func try_jump() -> bool:
    if thrust_active or down_a_active or (ground_attacks and ground_attacks.active) or (bomb_drop and bomb_drop.active) or (cannon_airs and cannon_airs.active) or not special_move.is_empty(): return false
    if down_air and down_air.active: return false
    var accepted := super.try_jump()
    if accepted and velocity.y > 0: _visual_root.get_node("BoboVisual").begin_jump(velocity.y)
    return accepted
var run_time := 0.0
func _physics_process(delta: float) -> void:
    if is_grounded() and absf(velocity.x)>1.6 and attack_cooldown<=0 and controls_enabled and hitstun<=0:
        run_time += delta
    else: run_time = 0.0
    if not special_allowed(): cancel_bobo_special()
    var paused_down_a := counter_hitstop > 0
    if down_a_active and not down_a_allowed(): cancel_down_a()
    if down_air and down_air.active and not down_air.allowed(): down_air.cancel()
    if ground_attacks and ground_attacks.active and not ground_attacks.allowed(): ground_attacks.cancel()
    motion_origin=global_position
    if is_grounded() and not thrust_active and hitstun<=0 and freeze_remaining<=0:
        var v = _visual_root.get_node_or_null("BoboVisual") if _visual_root else null
        if v and (v.landing>=0 or v.airborne) and landing_holds_movement():velocity.x=0.0
    if not controls_enabled:
        var raw = _read_raw_controls(0)
        _attack_was_down = raw.attack
        _special_was_down = raw.special
        _jump_was_down = raw.jump or raw.up
    if thrust_active or down_a_active or (ground_attacks and ground_attacks.active): velocity.x = 0
    if ground_attacks and ground_attacks.active: velocity.x = ground_attacks.step_velocity()
    super._physics_process(delta)
    if ground_attacks and controls_enabled: ground_attacks.watch(_read_raw_controls(0).attack)
    if ground_attacks and not paused_down_a: ground_attacks.tick(delta)
    if bomb_drop and not paused_down_a: bomb_drop.tick(delta)
    if cannon_airs and not paused_down_a: cannon_airs.tick(delta)
    if not special_move.is_empty() and special_effect and not paused_down_a:
        special_effect.contact(self)
    if down_a_active and not paused_down_a:
        tick_down_a(delta)
    if down_air and down_air.active and not paused_down_a:
        down_air.tick(delta)
    thrust_rest = maxf(0, thrust_rest - delta)
    if thrust_active:
        facing = thrust_facing
        tick_thrust_slash(delta)
        query_thrust_contacts()
