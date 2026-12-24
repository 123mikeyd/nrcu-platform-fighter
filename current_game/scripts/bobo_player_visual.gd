extends "res://scripts/bobo_visual.gd"

const TAKEOFF_SECONDS := 0.08
const FROG_LAND_SECONDS := 11.0 / 30.0
var frog_launch_speed := 17.88854382
var frog_fall_clock := 0.0
var frog_squat_from := []
var takeoff := -1.0
var airborne := false
var landing := -1.0
const GAIT_SPEED := 0.4925375339290258
const TRAVEL_SPEED := 2.0 # fallback only; the guard reads actor.walk_speed() (Bobo 4.2, Flownium 7.5)
var gait_phase := 0.0
var contact
var ground_mode := ""
var blend_pose := []
var blend_time := 0.0
func _ready() -> void:
    super._ready()

    scale *= 0.58
    position.y *= 0.58
    animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    var library: AnimationLibrary = animation_player.get_animation_library("")
    var motions: AnimationLibrary = load("res://assets/bobo/player_locomotion.res")
    for clip in motions.get_animation_list():
        var animation: Animation = motions.get_animation(clip).duplicate(true)
        animation.loop_mode = Animation.LOOP_LINEAR if clip == "OrcWalk" else Animation.LOOP_NONE
        library.add_animation(clip,animation)
    var crouch_motions: AnimationLibrary = load("res://assets/bobo/player_crouch_down_a.res")
    for clip in crouch_motions.get_animation_list():
        library.add_animation(clip,crouch_motions.get_animation(clip).duplicate(true))
    var specials: AnimationLibrary = load("res://assets/bobo/player_specials.res")
    for clip in specials.get_animation_list():
        library.add_animation(clip,specials.get_animation(clip).duplicate(true))
    var tumble_clips: AnimationLibrary = load("res://assets/bobo/player_tumble.res")
    for clip in tumble_clips.get_animation_list():
        library.add_animation(clip,tumble_clips.get_animation(clip).duplicate(true))
    var down_air_clips: AnimationLibrary = load("res://assets/bobo/player_down_air.res")
    for clip in down_air_clips.get_animation_list():
        library.add_animation(clip,down_air_clips.get_animation(clip).duplicate(true))
    var ground_clips: AnimationLibrary = load("res://assets/bobo/player_ground_attacks.res")
    for clip in ground_clips.get_animation_list():
        library.add_animation(clip,ground_clips.get_animation(clip).duplicate(true))
    var frog: AnimationLibrary = load("res://assets/bobo/frog_jump.res")
    for clip in frog.get_animation_list():
        library.add_animation(clip,frog.get_animation(clip).duplicate(true))
    pose_at("OrcWalk",0)
    contact=load("res://scripts/bobo_foot_contact.gd").new()
    contact.setup(self)
    pose_at("Idle",0)
var crouch_time := 0.0
var crouch_exit := -1.0
func present_crouch(actor, delta: float) -> bool:
    var raw: Dictionary = actor._read_raw_controls(0)
    var allowed: bool = actor.is_grounded() and actor.velocity.y <= 0 and actor.attack_cooldown <= 0 and actor.landing_lag <= 0 and actor.counter_hitstop <= 0 and not actor.magic_locked()
    if not allowed or raw.left or raw.right or raw.up or raw.jump or raw.special:
        crouch_time = 0.0
        crouch_exit = -1.0
        return false
    if actor.look: delta *= 7.0 # Both edges; Bobo retains his original crouch clock.
    if raw.down:
        crouch_exit = -1.0
        crouch_time = minf(37.0/30.0,crouch_time+delta)
        if contact: contact.clear()
        ground_mode = ""
        pose_at("TuckedCrouch",crouch_time)
        return true
    if crouch_time <= 0: return false
    if crouch_time >= 37.0/30.0 or crouch_exit >= 0:
        if crouch_exit < 0: crouch_exit = 56.0/30.0
        crouch_exit += delta
        if crouch_exit < 89.0/30.0:
            pose_at("TuckedCrouch",crouch_exit)
            return true
        crouch_exit = -1.0
        crouch_time = 0.0
    else:

        crouch_time = maxf(0,crouch_time-delta)
        if crouch_time > 0:
            pose_at("TuckedCrouch",crouch_time)
            return true
    return false


const TUMBLE_KEY0 := 1.0/30.0
const TUMBLE_PERIOD := {"TumbleHold": 0.8, "TumbleRoll": 0.4}
const TUMBLE_BLEND := 0.12
var tumble_on := false
var tumble_from := []
func present_tumble(t: float, reeling: bool) -> void:
    var clip := "TumbleRoll" if reeling else "TumbleHold"
    if not tumble_on:
        tumble_on = true
        tumble_from.clear()
        for i in contact.sk.get_bone_count(): tumble_from.append(contact.sk.get_bone_pose(i))
    pose_at(clip, TUMBLE_KEY0 + fposmod(t, TUMBLE_PERIOD[clip]))
    if t < TUMBLE_BLEND and not tumble_from.is_empty():
        var w := smoothstep(0.0, TUMBLE_BLEND, t)
        for i in contact.sk.get_bone_count():
            contact.sk.set_bone_pose(i, tumble_from[i].interpolate_with(contact.sk.get_bone_pose(i), w))
        contact.sk.force_update_all_bone_transforms()
func end_tumble() -> void:
    tumble_on = false



const AIR_IDLE_PERIOD := 48.0/30.0
var down_air_from := []
var air_idle_on := false
var air_idle_time := 0.0
func begin_down_air() -> void:
    air_idle_on = false
    down_air_from.clear()
    for i in contact.sk.get_bone_count(): down_air_from.append(contact.sk.get_bone_pose(i))
func present_down_air(time: float, e: float) -> void:
    pose_at("DownAir", time)
    if e < 0.05 and not down_air_from.is_empty():
        var w := smoothstep(0.0, 0.05, e)
        for i in contact.sk.get_bone_count():
            contact.sk.set_bone_pose(i, down_air_from[i].interpolate_with(contact.sk.get_bone_pose(i), w))
        contact.sk.force_update_all_bone_transforms()
func begin_air_idle() -> void:
    air_idle_on = true
    air_idle_time = 0.0
    airborne = true
    takeoff = -1.0
    landing = -1.0
    pose_at("AirIdle", TUMBLE_KEY0)
func begin_jump(launch_speed: float = 17.88854382) -> void:
    frog_launch_speed = maxf(launch_speed, 0.01)
    frog_fall_clock = 0.0
    frog_squat_from.clear()
    air_idle_on = false
    if contact: contact.clear()
    ground_mode=""
    takeoff = 0.0
    landing = -1.0
    airborne = true
    pose_at("FrogPush",0.0)
func cancel_locomotion() -> void:

    if contact: contact.clear(true)
    air_idle_on = false
    crouch_time = 0.0
    crouch_exit = -1.0
    frog_fall_clock=0.0
    frog_squat_from.clear()
    gait_phase=0.0
    ground_mode=""
    takeoff = -1.0
    landing = -1.0
    airborne = false
func pose_at(clip: String, time: float) -> void:
    if contact:contact.sk.clear_bones_global_pose_override()
    if current_clip != clip:
        current_clip = clip
        animation_player.stop()
        animation_player.play(clip,0)
    animation_player.seek(time,true)
    animation_player.pause()
    if clip.begins_with("Frog"):

        translate_frog_root(0.108)
    model.find_children("*","Skeleton3D",true,false)[0].force_update_all_bone_transforms()
func translate_frog_root(world_y: float) -> void:
    var sk: Skeleton3D = model.find_children("*","Skeleton3D",true,false)[0]
    var hip := sk.find_bone("Hips")
    var parent := sk.get_bone_parent(hip)
    var basis := sk.global_transform.basis
    if parent >= 0: basis *= sk.get_bone_global_pose(parent).basis
    sk.set_bone_pose_position(hip,sk.get_bone_pose_position(hip)+basis.inverse()*Vector3(0,world_y,0))
    sk.force_update_all_bone_transforms()
func fit_frog_floor(actor) -> void:
    var low: float = minf(contact.sample("Left").y,contact.sample("Right").y)
    translate_frog_root(maxf(0.0,actor.global_position.y+0.008-low))
func react(clip: String) -> void:
    if contact:contact.clear()


    elapsed = 0.0
    current_clip = ""
    pose_at(clip, 0.0)
func seek_thrust(time: float) -> void:
    if contact:contact.clear()
    super.seek_thrust(time)
func locomotion(actor, delta: float) -> void:
    if delta<=0: return
    contact.sk.clear_bones_global_pose_override()

    if actor.ssb_movement and actor.ssb_movement.squat_left >= 0:
        if frog_squat_from.is_empty():
            for i in contact.sk.get_bone_count(): frog_squat_from.append(contact.sk.get_bone_pose(i))
        var phase: float = clampf(float(actor.ssb_movement.squat_elapsed) / maxf(1.0, float(actor.ssb_movement.squat_frames_for(actor.character_id))), 0.0, 1.0)
        contact.clear()
        ground_mode = ""
        pose_at("FrogLoad", phase * animation_player.get_animation("FrogLoad").length)
        for i in contact.sk.get_bone_count():
            contact.sk.set_bone_pose(i, frog_squat_from[i].interpolate_with(contact.sk.get_bone_pose(i), phase))
        contact.sk.force_update_all_bone_transforms()
        fit_frog_floor(actor)
        return
    frog_squat_from.clear()

    var grounded: bool = actor.is_grounded() and actor.velocity.y <= 0.0
    if not grounded:
        contact.clear()
        ground_mode=""
        airborne = true
        landing = -1.0
        if air_idle_on:
            air_idle_time += delta
            pose_at("AirIdle", TUMBLE_KEY0 + fposmod(air_idle_time, AIR_IDLE_PERIOD))
            return
        if takeoff >= 0 and actor.velocity.y > 0:
            takeoff += delta
            if takeoff < TAKEOFF_SECONDS:
                pose_at("FrogPush",takeoff / TAKEOFF_SECONDS * animation_player.get_animation("FrogPush").length)
                return
        takeoff = -1.0
        if actor.velocity.y > 0:

            var gravity: float = actor.ssb_movement.gravity() if actor.ssb_movement else actor.GRAVITY
            var remaining_speed: float = maxf(0.01, frog_launch_speed - gravity * TAKEOFF_SECONDS)
            frog_fall_clock = 0.0
            pose_at("FrogRise",clampf(1.0-actor.velocity.y/remaining_speed,0,1)*animation_player.get_animation("FrogRise").length)
        else:
            frog_fall_clock += delta * (1.6 if actor.ssb_movement and actor.ssb_movement.fast_falling else 1.0)
            pose_at("FrogFall",minf(frog_fall_clock,animation_player.get_animation("FrogFall").length))
        return
    takeoff = -1.0
    air_idle_on = false
    if airborne:
        airborne = false
        landing = 0.0
    if landing >= 0:
        landing += delta
        if landing < FROG_LAND_SECONDS:
            pose_at("FrogLand",landing / FROG_LAND_SECONDS * animation_player.get_animation("FrogLand").length)
            fit_frog_floor(actor)

            return
        landing = -1.0


    var distance:float=absf(actor.global_position.x-actor.motion_origin.x)
    var moving:bool=distance>0.00001
    if distance<(actor.walk_speed() if actor.has_method("walk_speed") else TRAVEL_SPEED)*delta*2.0: # teleport guard; stride length per unit travelled is unchanged
        gait_phase=fposmod(gait_phase+distance/GAIT_SPEED,5.5)
    var mode="OrcWalk" if moving else "Idle"
    if mode!=ground_mode:
        blend_pose.clear()
        for i in contact.sk.get_bone_count():blend_pose.append(contact.sk.get_bone_pose(i))
        blend_time=0.0
        ground_mode=mode
    pose_at(mode,gait_phase if moving else fposmod(elapsed,animation_player.get_animation("Idle").length))
    blend_time+=delta
    if blend_time<0.22 and not blend_pose.is_empty():
        for i in contact.sk.get_bone_count():
            contact.sk.set_bone_pose(i,blend_pose[i].interpolate_with(contact.sk.get_bone_pose(i),smoothstep(0,0.22,blend_time)))
        contact.sk.force_update_all_bone_transforms()
    contact.apply(actor,gait_phase,not moving,false)
    elapsed+=delta
