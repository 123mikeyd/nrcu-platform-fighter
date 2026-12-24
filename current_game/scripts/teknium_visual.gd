extends Node3D
const CostumeMaterials = preload("res://scripts/costume_materials.gd")
var costume_id := "01"
const COSTUME_ATLASES := {"01":"Burgundy_Charcoal", "02":"Midnight_Violet", "03":"Emerald_Forest", "04":"Tangerine_Eggshell"}

# Presentation only: existing Fighter remains the sole gameplay clock/physics owner.
const MODEL = preload("res://assets/teknium/teknium_animations.glb")
# Evaluated skinned Idle soles are 0.225–0.228 above the fighter origin.
# Correct placement, not bones/root motion. Magic and Jump retain source space.
const IDLE_FLOOR_OFFSET := -0.224
# Constant clip baselines from 61 evaluated skin samples each. Keep the Run
# flight phase and every authored joint/bob; never clamp feet to a live floor.
const GROUNDED_OFFSETS := {"Idle": IDLE_FLOOR_OFFSET, "Walk": 0.066,
    "Run": 0.086, "Block": -0.061, "Punch": -0.106, "Kick": -0.038, "Hit": -0.112}
var placement_from := 0.0
var placement_target := 0.0
var placement_elapsed := 0.06
var model: Node3D
var animation_player: AnimationPlayer
var current_clip := ""
# Identity node for ledge_grab.gd, which reads view.flight_root (Doge's up-flight pivot).
# Tek has no flight pivot: the model is NOT parented to it, it stays at identity.
var flight_root: Node3D
var fall_time := 0.0
var fall_active := false
const FALL_TAKEOFF_SECONDS := 0.18 # Retain initial native Jump before free airborne loop.
var jump_elapsed := 0.0
var jump_active := false

# Called only after Fighter accepts a jump, including a second jump in air.
func begin_jump() -> void:
    jump_elapsed = 0.0
    jump_active = true

func magic_pose(clip: String, seconds: float, facing: float) -> void:
    position.y = 0.0 # Preserve approved source-clock hands and attack geometry.
    placement_target = 0.0
    placement_elapsed = 0.06
    model.rotation.y = facing * PI/2.0
    animation_player.speed_scale = 1.0
    if current_clip != clip:
        current_clip = clip
        animation_player.play(clip, 0.0)
    animation_player.seek(seconds, true)
    animation_player.pause()
    var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
    skeleton.force_update_all_bone_transforms()

func hand_tip(hand: String = "RightHand") -> Vector3:
    var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
    skeleton.force_update_all_bone_transforms()
    var length := 19.50612449645996 if hand == "RightHand" else 18.405174255371094
    return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(hand)) * Vector3(0,length,0)

func _ready() -> void:
    scale = Vector3.ONE * 1.25
    model = MODEL.instantiate()
    add_child(model)
    flight_root = Node3D.new()
    flight_root.name = "LedgeFlightRoot"
    add_child(flight_root)
    animation_player = model.find_children("*", "AnimationPlayer", true, false)[0]
    for library_name in animation_player.get_animation_library_list():
        var source = animation_player.get_animation_library(library_name)
        var library := AnimationLibrary.new()
        for clip in source.get_animation_list():
            var animation: Animation = source.get_animation(clip).duplicate(true)
            animation.loop_mode = Animation.LOOP_LINEAR if clip in ["Idle", "Walk", "Run", "Block"] else Animation.LOOP_NONE
            library.add_animation(clip, animation)
        animation_player.remove_animation_library(library_name)
        animation_player.add_animation_library(library_name, library)
    var selected_id: String = costume_id if COSTUME_ATLASES.has(costume_id) else "01"
    var atlas := CostumeMaterials.texture("res://assets/costumes/teknium/%s_%s.png" % [selected_id, COSTUME_ATLASES[selected_id]])
    for mesh in model.find_children("*", "MeshInstance3D", true, false):
        for surface in mesh.mesh.get_surface_count():
            var material: StandardMaterial3D = mesh.get_active_material(surface).duplicate()
            # Preserve the authored green skin/leafage and connected orange glasses.
            material.albedo_texture = atlas
            material.albedo_color = Color.WHITE
            material.metallic = 0.0
            material.roughness = 0.75
            material.emission_enabled = false
            mesh.set_surface_override_material(surface, material)
    sync_pose(true, Vector3.ZERO, false, false, "", 1.0, 0.0)
    animation_player.add_animation_library("ordinary_air",load("res://assets/teknium/fall_a_loop/fall_a_loop.tres"))
    _setup_laser()
    animation_player.add_animation_library("polish", load("res://assets/teknium/polish/crouch_kick_planted.tres"))

# Tek-only derivative of his native Kick: exact approved crouch endpoints,
# planted support ankle, untouched native contact joint rotations. No physics writes.
func present_crouch_kick(time: float, facing: float) -> void:
    position.y = 0.0
    placement_from = 0.0
    placement_target = 0.0
    placement_elapsed = 0.06
    model.rotation.y = facing * PI / 2.0
    current_clip = "polish/CrouchKick"
    animation_player.speed_scale = 1.0
    animation_player.play(current_clip, 0.0)
    animation_player.seek(clampf(time, 0.0, 0.32), true)
    animation_player.pause()

# ---- Optic Blast: clip library + the beam origin on his glasses (no prop) ----
const OPTIC_LIB := preload("res://assets/teknium/optic/optic_blast_v001.tres")
# Centre of the glasses' front face in Head-bone space (bone units), measured on the real mesh.
const OPTIC_EYE_LOCAL := Vector3(-1.2821, 13.1213, 9.1525)
func _setup_laser() -> void:
    if not animation_player.has_animation_library("optic"):
        animation_player.add_animation_library("optic", OPTIC_LIB.duplicate(true))
func optic_eye() -> Vector3:
    var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
    skeleton.force_update_all_bone_transforms()
    return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head")) * OPTIC_EYE_LOCAL

func choose_clip(grounded: bool, motion: Vector3, interrupted: bool, shielding: bool, active_move: String) -> String:
    if interrupted: return "Hit"
    if shielding or active_move == "CHARGING": return "Block"
    match active_move:
        "PROJECTILE": return "Projectile"
        "CHARGE RELEASE": return "MageSpell"
        "RISING STRIKE": return "RaiseWall"
        "LOW SWEEP", "DOWN STRIKE": return "Kick"
        "SIDE STRIKE", "AIR STRIKE", "UPPERCUT", "UP AIR": return "Punch"
    if not grounded: return "Jump"
    if grounded and absf(motion.x) > 0.2:
        return "Run" if absf(motion.x) >= 4.0 else "Walk"
    return "Idle"

func sync_pose(grounded: bool, motion: Vector3, interrupted: bool, shielding: bool, active_move: String, facing: float, delta: float) -> void:
    if animation_player == null: return
    model.rotation.y = facing * PI / 2.0
    if grounded:
        jump_active = false
        jump_elapsed = 0.0
    elif jump_active:
        jump_elapsed = minf(jump_elapsed + maxf(delta, 0.0), animation_player.get_animation("Jump").length)
    var clip := choose_clip(grounded, motion, interrupted, shielding, active_move)
    fall_active = false
    var actor = get_parent().get_parent()
    var free_air: bool = clip == "Jump" and (not jump_active or jump_elapsed >= FALL_TAKEOFF_SECONDS)
    if actor is CharacterBody3D:
        free_air = free_air and actor.controls_enabled and actor.stocks > 0 and actor.attack_cooldown <= 0 and not actor.charging and actor.hitstun <= 0 and actor.recovery_active <= 0 and not actor.recovery_spent and not actor.drop_committed and not actor.magic_locked() and not actor.is_ledge_intangible()
        if actor.tumble and actor.tumble.active: free_air = false
        if actor.revival and actor.revival.phase != "idle": free_air = false
        if actor.reaction_recovery and (not actor.reaction_recovery.knockdown_phase.is_empty() or not actor.reaction_recovery.lab_move.is_empty()): free_air = false
    if free_air:
        clip = "ordinary_air/FallALoop"
        fall_active = true
        fall_time = fposmod(fall_time + maxf(delta,0.0),32.0/30.0)
    else:
        fall_time = 0.0
    var offset: float = GROUNDED_OFFSETS.get(clip, 0.0) if grounded else 0.0
    if offset != placement_target:
        placement_from = position.y
        placement_target = offset
        placement_elapsed = 0.0
    placement_elapsed = minf(placement_elapsed + maxf(delta, 0.0), 0.06)
    # Match the existing 0.06s animation crossfade. Jump uses a hard source cut;
    # zero-delta frozen poses are exact, including setup and numerical reviews.
    if delta <= 0.0 or clip == "Jump":
        placement_from = offset
        placement_elapsed = 0.06
        position.y = offset
    else:
        position.y = lerpf(placement_from, offset, placement_elapsed / 0.06)
    var animation := animation_player.get_animation(clip)
    if clip == "Jump":
        # No animation root travel; physics owns height. Walking off a ledge
        # holds the final approved pose rather than inventing a fall clip.
        if current_clip != clip: animation_player.play(clip, 0.0)
        current_clip = clip
        animation_player.speed_scale = 1.0
        animation_player.seek(jump_elapsed if jump_active else animation.length, true)
        animation_player.pause()
        return
    var duration: float = {"Projectile": 0.55, "MageSpell": 0.7, "RaiseWall": 0.65, "Punch": 0.32, "Kick": 0.32}.get(clip, animation.length)
    animation_player.speed_scale = animation.length / maxf(duration, 0.001)
    if current_clip == clip:
        if not animation_player.is_playing(): animation_player.play(clip)
        return
    current_clip = clip
    animation_player.play(clip, 0.06)
    animation_player.advance(maxf(delta, 0.0))
