extends CanvasLayer
# Capture the actual contact and first few launch frames, never predict the result.
# Each camera renders once to GPU memory; no viewport readback or global time scaling.
# [shader mode, signature, core color]. Costume and team tint never change ownership.
const STYLES := {
    "nous_girl": [1, "equalizer", Color("57f4ff")],
    "don_piedro": [2, "wildfire", Color("ff6527")],
    "mephisto": [3, "eclipse", Color("9c55ff")],
    "quark": [4, "fracture", Color("57ebff")],
    "teknium": [5, "sanctum", Color("8dffb8")],
    "arts_bro": [6, "paint", Color("ff49bf")],
    "glitchwave": [7, "desync", Color("22efff")],
    "tinuviel": [8, "starlight", Color("ffe59e")],
    "coffeeblender": [9, "espresso", Color("d47a39")],
    "bobo": [10, "pincers", Color("ff4844")],
    "turbofit": [11, "strings", Color("ff48a6")],
    "witcheer": [12, "royal_flush", Color("ffca56")],
    "ggb": [13, "goo", Color("83eb55")],
    "doge_man": [14, "comet", Color("ffcc38")],
    "doge_v2": [15, "knockout", Color("ffa339")],
    "don_v2": [16, "ki", Color("fff165")],
    "adolan": [17, "horn", Color("ffce5b")],
    "gottz": [18, "crosscheck", Color("ff9736")],
    "flownium": [19, "reactor", Color("62efff")],
    "fleety": [20, "coin_rush", Color("57ffb0")],
    "realtimeuk": [21, "ticker", Color("71cfff")],
    "sahil": [22, "multiverse", Color("bd81ff")],
    "sidbin": [23, "mirrors", Color("c9aaff")],
    "gille": [24, "signal", Color("4dffac")],
    "cthulhu": [25, "abyss", Color("46edbc")],
    "sudonightwing": [26, "vinyl", Color("ff743c")],
    "emo": [27, "quake", Color("e483ff")],
    "tunacookie": [28, "checkered", Color("ffffef")],
    "user123321": [29, "lantern", Color("ffb543")],
}
# Explicit dependencies keep these one-shots in exported builds.
const SOUNDS := {
    "equalizer": preload("res://assets/final_blows/equalizer.wav"),
    "wildfire": preload("res://assets/final_blows/wildfire.wav"),
    "eclipse": preload("res://assets/final_blows/eclipse.wav"),
    "fracture": preload("res://assets/final_blows/fracture.wav"),
    "sanctum": preload("res://assets/final_blows/sanctum.wav"),
    "paint": preload("res://assets/final_blows/paint.wav"),
    "desync": preload("res://assets/final_blows/desync.wav"),
    "starlight": preload("res://assets/final_blows/starlight.wav"),
    "espresso": preload("res://assets/final_blows/espresso.wav"),
    "pincers": preload("res://assets/final_blows/pincers.wav"),
    "strings": preload("res://assets/final_blows/strings.wav"),
    "royal_flush": preload("res://assets/final_blows/royal_flush.wav"),
    "goo": preload("res://assets/final_blows/goo.wav"),
    "comet": preload("res://assets/final_blows/comet.wav"),
    "knockout": preload("res://assets/final_blows/knockout.wav"),
    "ki": preload("res://assets/final_blows/ki.wav"),
    "horn": preload("res://assets/final_blows/horn.wav"),
    "crosscheck": preload("res://assets/final_blows/crosscheck.wav"),
    "reactor": preload("res://assets/final_blows/reactor.wav"),
    "coin_rush": preload("res://assets/final_blows/coin_rush.wav"),
    "ticker": preload("res://assets/final_blows/ticker.wav"),
    "multiverse": preload("res://assets/final_blows/multiverse.wav"),
    "mirrors": preload("res://assets/final_blows/mirrors.wav"),
    "signal": preload("res://assets/final_blows/signal.wav"),
    "abyss": preload("res://assets/final_blows/abyss.wav"),
    "vinyl": preload("res://assets/final_blows/vinyl.wav"),
    "quake": preload("res://assets/final_blows/quake.wav"),
    "checkered": preload("res://assets/final_blows/checkered.wav"),
    "lantern": preload("res://assets/final_blows/lantern.wav"),
}
static func impact_sound(id: String) -> AudioStream:
    return SOUNDS.get(signature(id), preload("res://assets/local_audio_polish/slam.wav"))

var owner_id := ""

static func signature(id: String) -> String:
    return STYLES[id][1] if STYLES.has(id) else "default"

const COUNT := 9
const LENGTH := 0.92
var frames: Array[SubViewport] = []
var attacker: Node3D
var victim: Node3D
var locked := false
var playing := false
var elapsed := 0.0
var screen: TextureRect
var focus: Vector3
var tint: Color
signal completed

static func arm(v, a) -> void:
    var old = v.get_node_or_null("ImpactTake")
    if old: old.discard()
    var host = v.get_parent()
    if not host or not host.has_method("_on_fighter_eliminated") or host.story_state != "": return
    if v.stocks != 1 or v.shielding or v.hitstun < 0.28 or not is_instance_valid(a) or a == v or a not in host.fighters: return
    if host.teams_enabled and a.team_id == v.team_id: return
    for other in host.fighters:
        if other != v and other != a and other.stocks > 0 and (not host.teams_enabled or other.team_id != a.team_id): return
    var take = new()
    take.name = "ImpactTake"
    take.victim = v
    take.attacker = a
    take.owner_id = a.character_id
    take.tint = STYLES[take.owner_id][2] if STYLES.has(take.owner_id) else a.body_color.lightened(0.14)
    take.focus = v.global_position + Vector3.UP * 1.0 + (a.global_position - v.global_position).limit_length(1.6) * 0.45
    v.add_child(take)
    take.layer = 65
    take.process_priority = 90

func discard() -> void:
    name = "Discarded" + str(get_instance_id())
    queue_free()

func _physics_process(_delta: float) -> void:
    if locked or playing: return
    if victim.hitstun <= 0 or not victim.controls_enabled or not is_instance_valid(attacker): discard()

func finish() -> void:
    if not playing: return
    playing = false
    discard()
    completed.emit()

func _process(delta: float) -> void:
    if playing:
        elapsed += delta
        if elapsed >= LENGTH:
            finish()
            return
        screen.material.set_shader_parameter("age", elapsed)
        if frames.size():
            var index := clampi(int((elapsed - 0.30) * 16.0), 0, frames.size()-1)
            screen.texture = frames[index].get_texture()
        return
    if locked or frames.size() >= COUNT or DisplayServer.get_name() == "headless": return
    if frames.size() and victim.counter_hitstop > 0: return
    var view := SubViewport.new()
    view.size = Vector2i(960,540)
    view.render_target_update_mode = SubViewport.UPDATE_ONCE
    view.world_3d = victim.get_world_3d()
    add_child(view)
    var camera := Camera3D.new()
    camera.set_cull_mask_value(20,false)
    view.add_child(camera)
    var t := float(frames.size()) / (COUNT - 1)
    var target := focus.lerp(victim.global_position + Vector3.UP, smoothstep(0.0,0.86,t) * 0.96)
    # Keep a fast uppercut inside the letterbox even halfway through camera follow.
    var rise := victim.global_position.y + 1.0 - focus.y
    var vertical := clampf(absf(rise) / 2.6,0.0,1.0)
    target.y = lerpf(target.y,focus.y + rise * 0.72,vertical)
    camera.fov = 35.0
    camera.look_at_from_position(target + Vector3(0.0,0.55,5.3 + t * 3.0 + absf(rise) * vertical * 1.4),target)
    frames.append(view)

func play() -> void:
    playing = true
    name = "FinalBlow"
    reparent(victim.get_parent(),false)
    screen = TextureRect.new()
    screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
    screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://scripts/final_blow.gdshader")
    mat.set_shader_parameter("accent", tint)
    mat.set_shader_parameter("motif", STYLES[owner_id][0] if STYLES.has(owner_id) else 0)
    screen.material = mat
    add_child(screen)
    if frames.size(): screen.texture = frames[0].get_texture()
    play_impact()

func play_impact() -> void:
    var sound := AudioStreamPlayer.new()
    sound.name = "SignatureSound"
    sound.bus = "SFX"
    sound.stream = impact_sound(owner_id)
    if not STYLES.has(owner_id): sound.pitch_scale = 0.72
    sound.volume_db = -3.0
    add_child(sound)
    sound.play()
