extends RefCounted










const KoBeatScript = preload("res://scripts/ssb_ko_beat.gd")
const FxScript = preload("res://scripts/ssb_fx.gd")
const KnockbackMath = preload("res://scripts/combat_math.gd")


static var KO_BEAT_ENABLED := true          # side/bottom explosion + 0.75 s delay before Return to Sender
static var STAR_KO_ENABLED := true          # top KO -> star KO / screen KO (off = top KOs use the side/bottom beat)
static var SCREEN_KO_ENABLED := true        # 1-in-6 "hit the camera" gag on top KOs
static var KO_SHAKE_ENABLED := true         # short camera shake on KO explosion / screen-KO thud
static var RUMBLE_ENABLED := true           # gamepad rumble on hits and KOs (human pad players only)
static var HIT_SPARK_ENABLED := true        # in-world hit spark that scales with damage
static var CAMERA_FAST_ZOOM := true         # near-instant zoom out, SSB-rate zoom in
static var CAMERA_LOOK_AHEAD := true        # more room in front of each fighter than behind (smoothed)
static var CAMERA_PLAYER_PADDING := true    # 1.5 / 1.32 / 1.16 / 1.0 framing for 1-4 fighters


static var CAMERA_PUSH_IN := true            # heavy hit with two fighters left -> short camera push-in (follows the shake setting)
const PUSH_IN_STRENGTH := 12.0               # knockback strength that counts as heavy
static var CAMERA_DYNAMIC_ON_THEMED_STAGES := true   # 2026-12-14 (Mike): the follow camera runs on every stage that uses the shared camera


static var FORCE_TOP_KO := ""


static var KO_BOOM_SFX := ""
static var STAR_KO_SFX := ""
static var SCREEN_KO_SFX := ""


const DEAD_WAIT := 45.0 / 60.0              # [FACT] FTCOMMON_DEAD_WAIT 45 f: side/bottom KO -> respawn
const SCREEN_KO_CHANCE := 1.0 / 6.0         # [FACT] ftcommondead.c:637


const STAR_FLIGHT := 1.45
const STAR_TWINKLE := 0.40
const STAR_TAIL := 0.45
const SCREEN_FLY_IN := 0.28                 # [CAL] fighter rushes at the lens
const SCREEN_HOLD := 0.30                   # [CAL] splat against the glass
const SCREEN_SLIDE := 1.27                  # [CAL] slides down out of frame (fly+hold+slide+tail = star total)
const SCREEN_TAIL := 0.45




const KO_SHAKE := 0.28
const KO_SHAKE_SECONDS := 0.32
const SCREEN_KO_SHAKE := 0.18
const SHAKE_REF_DISTANCE := 23.0


const KO_RUMBLE_VICTIM := 30.0 / 60.0
const KO_RUMBLE_OTHERS := 15.0 / 60.0


const SPARK_BASE_RADIUS := 0.26             # [CAL] 10% hit spark ~0.5 m across next to a ~2 m fighter
const SPARK_MAX_SCALE := 3.6                # [CAL] SSB 30% hit = 3.6x; cap there so 40%+ moves stay readable


const HEAVY_SPARK_STRENGTH := 13.0


const CAM_PLAYER_ZOOM := [1.0, 1.50, 1.32, 1.16, 1.00]   # [FACT] gmcamera.c:40-47 (index = fighters framed)
const CAM_BOX_FRONT := 1000.0                            # [FACT] box in front of facing
const CAM_BOX_BACK := 700.0                              # [FACT] box behind
const CAM_ZOOM_IN_RATE := 4.68                           # [FACT] 7.5 %/frame -> -ln(0.925)*60 = 4.68 /s
const CAM_ZOOM_OUT_RATE := 30.0                          # [CAL] SSB snaps out; 30 /s (~40 %/frame) closes a

const CAM_LOOK_AHEAD_RATE := 3.0                         # [CAL] look-ahead side swaps over ~0.5 s, no whip pans

static func _rng() -> RandomNumberGenerator:
    var r := RandomNumberGenerator.new()
    r.randomize()
    return r


static func spark_scale(dmg: float) -> float:
    var s: float = 1.0 - 0.05 * (10.0 - dmg) if dmg < 10.0 else 1.0 + 0.13 * (dmg - 10.0)
    return clampf(s, 0.5, SPARK_MAX_SCALE)

static func victim_rumble_seconds(dmg: float) -> float:
    return float(int(0.75 * dmg + 4.0)) / 60.0          # [FACT] ftmain.c:3920

static func attacker_rumble_seconds(dmg: float) -> float:
    return float(int(0.5 * dmg + 2.0)) / 60.0           # [FACT] ftmain.c:3960

static func camera_padding(count: int) -> float:
    if not CAMERA_PLAYER_PADDING: return 1.32           # old framing == today's 2-player box
    return CAM_PLAYER_ZOOM[clampi(count, 1, 4)]

static func is_pad_human(f) -> bool:
    return is_instance_valid(f) and f.get("control_type") != "bot" and int(f.get("input_device") if f.get("input_device") != null else -1) >= 0

static func rumble(f, weak: float, strong: float, seconds: float) -> void:
    if not RUMBLE_ENABLED or seconds <= 0.0 or not is_pad_human(f): return
    Input.start_joy_vibration(int(f.input_device), clampf(weak, 0, 1), clampf(strong, 0, 1), seconds)

static func shake(node: Node, amount: float, seconds: float) -> void:
    if not KO_SHAKE_ENABLED or not is_instance_valid(node) or not node.is_inside_tree(): return
    var cam := node.get_viewport().get_camera_3d()
    if cam and cam.has_method("add_shake"): cam.add_shake(amount, seconds)

static func play_sfx(node: Node, path: String, at: Vector3) -> void:
    if path.is_empty() or not ResourceLoader.exists(path) or not is_instance_valid(node): return
    var player := AudioStreamPlayer3D.new()
    player.stream = load(path)
    var host: Node = node.get_parent() if node.get_parent() else node
    host.add_child(player)
    player.global_position = at
    player.finished.connect(player.queue_free)
    player.play()

static func fx_host(f: Node) -> Node:
    var p: Node = f.get_parent()
    return p if p else f




static func uses_stock_ko(f) -> bool:
    if not is_instance_valid(f) or f.has_method("is_heavy_bag"): return false
    var path: String = f.get_script().resource_path if f.get_script() else ""
    return not path.ends_with("bobo_fighter.gd") and not path.ends_with("heavy_bag.gd")

static func ko_kind(pos: Vector3) -> String:

    var bounds := preload("res://scripts/stage_bounds.gd")
    if pos.y < bounds.bottom: return "bottom"
    if absf(pos.x) > bounds.side: return "side"
    return "top"

static func in_ko(f) -> bool:
    if not is_instance_valid(f): return false
    var beat = f.get_node_or_null("SsbKoBeat")
    return beat != null and beat.active




static func begin_ko(f) -> bool:
    if not KO_BEAT_ENABLED or not uses_stock_ko(f) or f.stocks <= 0: return false
    var beat = f.get_node_or_null("SsbKoBeat")
    if beat == null:
        beat = KoBeatScript.new()
        beat.name = "SsbKoBeat"
        f.add_child(beat)
    if beat.active: return true
    var kind := ko_kind(f.global_position)
    if kind == "top":
        if not STAR_KO_ENABLED: kind = "side"
        elif FORCE_TOP_KO in ["star", "screen"]: kind = FORCE_TOP_KO
        elif SCREEN_KO_ENABLED and _rng().randf() < SCREEN_KO_CHANCE: kind = "screen"
        else: kind = "star"
        if kind == "screen" and not SCREEN_KO_ENABLED: kind = "star"
    preload("res://scripts/local_audio_polish.gd").stop_owned(f)
    var take = f.get_node_or_null("ImpactTake")
    if take and not take.is_queued_for_deletion(): take.locked = true
    beat.start(f, kind)
    preload("res://scripts/local_audio_polish.gd").bank(f).cue("ko",0.25)
    return true

static func cancel_ko(f) -> void:
    if not is_instance_valid(f): return
    preload("res://scripts/local_audio_polish.gd").stop_owned(f)
    var beat = f.get_node_or_null("SsbKoBeat")
    if beat and beat.active: beat.cancel()

static func ko_rumble(victim) -> void:
    rumble(victim, 0.9, 1.0, KO_RUMBLE_VICTIM)
    if not victim.is_inside_tree(): return
    for other in victim.get_tree().get_nodes_in_group("fighters"):
        if other != victim and other.get("stocks") != null and other.stocks > 0:
            rumble(other, 0.55, 0.0, KO_RUMBLE_OTHERS)



static func _push_in(victim, damage: float, base_knockback: float) -> void:
    if not CAMERA_PUSH_IN: return
    if float(KnockbackMath.knockback_strength(victim.damage_percent, damage, base_knockback)) < PUSH_IN_STRENGTH: return
    var settings = victim.get_node_or_null("/root/GameSettings")
    if settings and not settings.values.shake: return
    var arena = victim.get_parent()
    var list = arena.get("fighters") if arena else null
    if not list is Array: return
    var left := 0
    for f in list:
        if is_instance_valid(f) and f.stocks > 0 and f.is_visible_in_tree(): left += 1
    if left == 2: preload("res://scripts/stage_bounds.gd").push()

static func on_hit(victim, source, damage: float, base_knockback: float) -> void:
    if damage <= 0.0 or not is_instance_valid(victim) or not victim.is_inside_tree(): return
    preload("res://scripts/local_audio_polish.gd").shared_hit(victim, source, damage, base_knockback)
    rumble(victim, 0.7, 0.85, victim_rumble_seconds(damage))
    if is_instance_valid(source) and source != victim and source.get("input_device") != null:
        rumble(source, 0.5, 0.0, attacker_rumble_seconds(damage))
    preload("res://scripts/final_blow.gd").arm(victim, source)
    _push_in(victim, damage, base_knockback)
    if not HIT_SPARK_ENABLED: return


    if is_instance_valid(source):
        var punch = source.get("doge_super_punch")
        if punch and punch.feedback_target == victim: return

    var strength: float = maxf(victim.velocity.length(), float(KnockbackMath.knockback_strength(victim.damage_percent, damage, base_knockback)))
    var center: Vector3 = victim.global_position + Vector3.UP * 1.05
    var point := center
    var color := Color(1, 0.95, 0.75)
    if is_instance_valid(source) and source is Node3D and source != victim:

        var src: Vector3 = (source as Node3D).global_position + Vector3.UP * 1.05
        var offset := (src - center) * 0.5
        point = center + offset.limit_length(0.65)
        if source.get("body_color") != null: color = source.body_color
    point.z = 0.35   # just in front of the fighter plane so the body doesn't hide it
    var fx = FxScript.new()
    fx.setup_spark(color, SPARK_BASE_RADIUS * spark_scale(damage), strength >= HEAVY_SPARK_STRENGTH)
    fx_host(victim).add_child(fx)
    fx.global_position = point
