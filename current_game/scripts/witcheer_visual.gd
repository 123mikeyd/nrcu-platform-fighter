extends Node3D
const CostumeMaterials = preload("res://scripts/costume_materials.gd")
var costume_id := "01"
const COSTUME_ATLASES := {"01":"Burgundy_BurntOak", "02":"Midnight_Violet", "03":"Emerald_Forest", "04":"Mango_Eggshell"}

const WALK_V002 = preload("res://assets/witcheer/locomotion_v002/WalkRelaxedV002.tres")
const HURT_V002 = preload("res://assets/witcheer/locomotion_v002/HurtCaneReturnV002.tres")
var hurt_start_remaining := 0.0
var hurt_last_remaining := 0.0
const CANE_IDLE = preload("res://assets/witcheer/idle/dapper_cane_idle_v004.tres")
const CANE_SCENE = preload("res://assets/witcheer/idle/dapper_cane_v004.scn")

const CANE_FLOOR_OFFSET := 0.028282813727855682 * VISUAL_SCALE
var cane: Node3D
var cane_idle_transform: Transform3D
var cane_away := false

func cane_world() -> Vector3:
    var total := Vector3.ZERO
    var count := 0
    for mesh in cane.find_children("*", "MeshInstance3D", true, false):
        total += mesh.global_transform * mesh.get_aabb().get_center()
        count += 1
    return total / count if count > 0 else hand_world()
const CANE_ATTACKS := ["CaneNeutralV003", "CaneUpV002", "CaneDownPokeV002", "CrouchBreathingV001"]
const MODEL = preload("res://assets/witcheer/witcheer_run.glb")
const VISUAL_SCALE := 1.2
const FLOOR_OFFSET := 0.13


@export var idle_review_enabled := true
const IDLE_REVIEW = preload("res://assets/witcheer/idle/relaxed_idle.tres")
var model: Node3D
var animation_player: AnimationPlayer
var current_clip := "Run"
var fallback_label := ""
var accent: MeshInstance3D
var accent_material: StandardMaterial3D
var timings: Dictionary
const SWIM_GENTLE_RATE := 0.65
const SWIM_MOVING_RATE := 1.25
var swim_rate := SWIM_GENTLE_RATE
var swim_target_rate := SWIM_GENTLE_RATE

func _process(delta: float) -> void:
    if cane and cane_away: cane.visible = false


    if cane and cane.visible:
        var fighter = get_parent().get_parent()
        var owner_interrupted: bool = fighter != null and fighter.get("character_id") == "witcheer" and (fighter.freeze_remaining > 0 or fighter.hitstun > 0 or is_instance_valid(fighter.caught_by) or fighter.magic_locked() or not fighter.controls_enabled or fighter.stocks <= 0)
        if (current_clip != "DapperCaneIdleV004" and current_clip not in CANE_ATTACKS) or animation_player.assigned_animation != current_clip or owner_interrupted:
            cane.visible = false
            cane.transform = cane_idle_transform
            position.y = FLOOR_OFFSET
    if not animation_player or current_clip != "DefaultSwim": return
    if animation_player.assigned_animation != "DefaultSwim" or not animation_player.is_playing(): return
    swim_rate=move_toward(swim_rate,swim_target_rate,2.0*delta)


    animation_player.play("DefaultSwim",-1,swim_rate)

func _ready() -> void:
    timings=JSON.parse_string(FileAccess.get_file_as_string("res://assets/witcheer/move_manifest.json")).moves
    accent=MeshInstance3D.new()
    accent.name="ContactAccent"
    var ring=TorusMesh.new()
    ring.inner_radius=0.43
    ring.outer_radius=0.48
    ring.rings=24
    ring.ring_segments=6
    accent.mesh=ring
    accent.rotation.x=PI/2
    accent_material=StandardMaterial3D.new()
    accent_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    accent_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    accent_material.albedo_color=Color(0.82,0.7,0.3,0.32)
    accent.material_override=accent_material
    accent.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(accent)
    accent.visible=false
    scale=Vector3.ONE*VISUAL_SCALE
    position.y=FLOOR_OFFSET
    model=MODEL.instantiate()
    add_child(model)
    animation_player=model.find_children("*","AnimationPlayer",true,false)[0]
    for name in animation_player.get_animation_library_list():
        var source=animation_player.get_animation_library(name)
        var library=AnimationLibrary.new()
        for clip in source.get_animation_list():
            var animation: Animation=source.get_animation(clip).duplicate(true)
            animation.loop_mode=Animation.LOOP_LINEAR if clip=="Run" else Animation.LOOP_NONE
            library.add_animation(clip,animation)
        animation_player.remove_animation_library(name)
        animation_player.add_animation_library(name,library)

    var idle: Animation=animation_player.get_animation("Celebration").duplicate(true)
    idle.loop_mode=Animation.LOOP_LINEAR
    animation_player.get_animation_library("").add_animation("CelebrationIdle",idle)
    animation_player.get_animation_library("").add_animation("RelaxedIdle_REVIEW",IDLE_REVIEW.get_animation("RelaxedIdle_REVIEW").duplicate(true))
    var native: AnimationLibrary=load("res://assets/witcheer/native_library.tres")
    for clip in ["NativeIdle", "TurnaroundKick"]:
        animation_player.get_animation_library("").add_animation(clip,native.get_animation(clip).duplicate(true))


    var default_swim: Animation=native.get_animation("SwimIdle_DEFERRED").duplicate(true)
    default_swim.loop_mode=Animation.LOOP_LINEAR
    animation_player.get_animation_library("").add_animation("DefaultSwim",default_swim)



    var swim: Animation=animation_player.get_animation("AirSwim")
    var paddle: Animation=swim.duplicate(true)
    paddle.length=2.0
    paddle.loop_mode=Animation.LOOP_LINEAR
    for track in paddle.get_track_count():
        for key in range(paddle.track_get_key_count(track)-1,-1,-1):
            paddle.track_remove_key(track,key)
        for sample in 121:
            var time: float=sample/60.0
            var source_time: float=0.5+0.25*(1.0-cos(PI*time))
            match swim.track_get_type(track):
                Animation.TYPE_ROTATION_3D:
                    paddle.rotation_track_insert_key(track,time,swim.rotation_track_interpolate(track,source_time))
                Animation.TYPE_POSITION_3D:
                    paddle.position_track_insert_key(track,time,swim.position_track_interpolate(track,source_time))
                Animation.TYPE_SCALE_3D:
                    paddle.scale_track_insert_key(track,time,swim.scale_track_interpolate(track,source_time))
    animation_player.get_animation_library("").add_animation("AirPaddle",paddle)

    var approved: AnimationLibrary=load("res://assets/witcheer/witcheer_neutral_hook.tres")
    animation_player.get_animation_library("").add_animation("NeutralHook",approved.get_animation("NeutralHook").duplicate(true))
    var selected_id: String = costume_id if COSTUME_ATLASES.has(costume_id) else "01"
    var atlas := CostumeMaterials.texture("res://assets/costumes/witcheer/%s_%s.png" % [selected_id, COSTUME_ATLASES[selected_id]])
    for mesh in model.find_children("*","MeshInstance3D",true,false):
        for surface in mesh.mesh.get_surface_count():
            var material: StandardMaterial3D=mesh.get_active_material(surface).duplicate()
            material.albedo_texture=atlas
            material.albedo_color=Color.WHITE
            material.metallic=0
            material.roughness=0.75
            material.emission_enabled=false
            mesh.set_surface_override_material(surface,material)
    animation_player.get_animation_library("").add_animation("DapperCaneIdleV004", CANE_IDLE.get_animation("DapperCaneIdleV004").duplicate(true))
    animation_player.get_animation_library("").add_animation("WalkRelaxedV002", WALK_V002.get_animation("WalkRelaxedV002").duplicate(true))
    animation_player.get_animation_library("").add_animation("HurtCaneReturnV002", HURT_V002.get_animation("HurtCaneReturnV002").duplicate(true))
    var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
    var attachment := BoneAttachment3D.new()
    attachment.name = "DapperCaneAttachment"
    attachment.bone_name = "LeftHand"
    skeleton.add_child(attachment)
    cane = CANE_SCENE.instantiate()
    cane.name = "Cane"
    cane_idle_transform = cane.transform
    attachment.add_child(cane)
    for clip in CANE_ATTACKS:
        var library: AnimationLibrary = load("res://assets/witcheer/cane_attacks/" + clip + ".tres")
        animation_player.get_animation_library("").add_animation(clip, library.get_animation(clip).duplicate(true))
    cane.visible = false
    sync_pose(true,Vector3.ZERO,false,false,1.0)
func show_move(clip: String, elapsed: float, facing: float) -> void:
    if cane:
        cane.visible = clip in CANE_ATTACKS and not cane_away
        if not cane.visible: cane.transform = cane_idle_transform
    position.y = FLOOR_OFFSET
    if clip in CANE_ATTACKS: position.y = CANE_FLOOR_OFFSET
    if not animation_player or not animation_player.has_animation(clip): return


    model.rotation.y = (-facing if clip == "TurnaroundKick" else facing) * PI / 2.0
    current_clip = clip
    fallback_label = "Approved cane crouch / basic" if clip in CANE_ATTACKS else ("Approved basic" if clip in ["NeutralHook","HighKick"] else "Provisional source cut")
    var age: float=elapsed-float(timings.get(clip, {}).get("contact_time", 0.0))
    accent.visible=clip not in CANE_ATTACKS and clip not in ["Celebration","NeutralHook","HighKick","TurnaroundKick"] and age>=-0.00001 and age<0.22
    accent.position=Vector3(facing*0.7,1.0,0.12)
    accent.scale=Vector3.ONE*(1.6 if clip=="CaneSweep" else 1.0)
    accent_material.albedo_color.a=0.32*clampf(1.0-age/0.22,0,1)
    animation_player.play(clip)
    animation_player.seek(minf(elapsed, animation_player.get_animation(clip).length), true)
    animation_player.pause()

func hand_world() -> Vector3:
    var skeleton: Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
    skeleton.force_update_all_bone_transforms()
    return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("RightHand")).origin

func sync_pose(grounded: bool, motion: Vector3, interrupted: bool, shielding: bool, facing: float) -> void:
    if cane:
        cane.visible = false
        cane.transform = cane_idle_transform
    position.y = FLOOR_OFFSET
    current_clip = "Run"
    if accent: accent.visible=false
    if not animation_player: return
    model.rotation.y=facing*PI/2.0
    var fighter = get_parent().get_parent() if get_parent() else null
    var remaining: float = float(fighter.get("hitstun")) if fighter and fighter.get("character_id") == "witcheer" else 0.0


    if grounded and remaining > 0.0 and fighter.controls_enabled and fighter.stocks > 0 and fighter.freeze_remaining <= 0 and not is_instance_valid(fighter.caught_by) and not (fighter.tumble and fighter.tumble.active) and not (fighter.fitted_reaction and fighter.fitted_reaction.active):
        if animation_player.assigned_animation != "HurtCaneReturnV002" or remaining > hurt_last_remaining + 0.0001:
            hurt_start_remaining = remaining
        hurt_last_remaining = remaining
        current_clip = "HurtCaneReturnV002"
        position.y = CANE_FLOOR_OFFSET
        fallback_label = "Reviewed grounded recoil; cane stowed; finite hitstun clock"
        animation_player.play(current_clip)
        animation_player.seek(clampf(1.0 - remaining / maxf(hurt_start_remaining, 0.0001), 0.0, 1.0), true)
        animation_player.pause()
        return
    hurt_start_remaining = 0.0
    hurt_last_remaining = 0.0
    if idle_review_enabled and grounded and absf(motion.x) > 0.2 and not interrupted and not shielding:
        current_clip = "WalkRelaxedV002"
        fallback_label = "Reviewed relaxed walk v002; source tempo; cane stowed"
        position.y = CANE_FLOOR_OFFSET
        if animation_player.assigned_animation != current_clip or not animation_player.is_playing():
            animation_player.speed_scale = 1.0
            animation_player.play(current_clip, 0.0, 1.0)
        return
    if idle_review_enabled and grounded and absf(motion.x) <= 0.2 and not interrupted and not shielding:
        current_clip = "DapperCaneIdleV004"
        fallback_label = "Approved dapper cane idle v004"
        position.y = CANE_FLOOR_OFFSET
        cane.visible = not cane_away
        if animation_player.assigned_animation != current_clip or not animation_player.is_playing():
            animation_player.play(current_clip, 0.0, 1.0)
        return
    if idle_review_enabled and not interrupted:
        current_clip="DefaultSwim"
        fallback_label="Native Swim Idle — full forward 0.8–72.8"
        swim_target_rate=SWIM_MOVING_RATE if absf(motion.x)>0.2 and not shielding else SWIM_GENTLE_RATE
        if animation_player.assigned_animation != current_clip or not animation_player.is_playing():
            animation_player.play(current_clip,-1,swim_rate)
        return
    var running=grounded and absf(motion.x)>0.2 and not interrupted and not shielding
    var idling=grounded and not running and not interrupted and not shielding
    current_clip="CelebrationIdle" if idling else "Run"
    fallback_label="Reused Celebration idle" if idling else ("" if running else "Held Run pose (no installed fall clip)")
    if idling and idle_review_enabled:
        current_clip="NativeIdle"
        fallback_label="Native Idle 8 — source 0.8–192.8"




    var passive = not running and not idling and not interrupted
    if passive:
        current_clip="NativeIdle" if shielding else "AirPaddle"
        fallback_label="Provisional native Idle 8 balance — shield" if shielding else "Air paddle — native swim 0.50–1.00s eased return / 2s loop"
    if running or idling or passive:
        if animation_player.assigned_animation != current_clip or not animation_player.is_playing(): animation_player.play(current_clip)
    else:
        animation_player.play("Run")
        animation_player.seek(0,true)
        animation_player.pause()
