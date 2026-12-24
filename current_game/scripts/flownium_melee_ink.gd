extends MeshInstance3D
## Short stroke behind the *displayed* glove or boot. No strike, hit-confirm or input logic.
var look
var stroke := ImmediateMesh.new()
var paint := StandardMaterial3D.new()
var history: Array[Vector3] = []
var previous := ""
var last_t := -1.0

func _ready() -> void:
    look = get_parent(); process_priority = look.process_priority + 1
    top_level = true; global_transform = Transform3D.IDENTITY
    mesh = stroke; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.cull_mode = BaseMaterial3D.CULL_DISABLED
    paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    paint.vertex_color_use_as_albedo = true
    hide()

func clear_stroke() -> void:
    if previous != "": stroke.clear_surfaces()
    previous = ""; last_t = -1.; history.clear(); hide()

func _process(_delta: float) -> void:
    var a = look.actor
    var clip: String = look.owner_visual.current_clip
    if not a.controls_enabled or a.hitstun > 0 or a.freeze_remaining > 0:
        clear_stroke(); return
    var boot := clip == "DownA" and bool(a.down_a_active)
    var t: float
    var anchor: Vector3
    if boot:
        t = a.down_a_elapsed
        if t < .45 or t > 1.40: clear_stroke(); return
        var sk: Skeleton3D = look.target
        anchor = sk.to_global(sk.get_bone_global_pose(sk.find_bone("LeftToeBase")).origin)
    elif clip in ["Jab", "Backhand"] and a.ground_attacks and a.ground_attacks.active:
        t = a.ground_attacks.elapsed
        if t > (.30 if clip == "Jab" else .20): clear_stroke(); return
        anchor = look.emitter_world("RightHand", "neutral")
    else: clear_stroke(); return
    if clip != previous or t < last_t: clear_stroke()
    if is_equal_approx(t, last_t): return # do not accumulate duplicates during hitstop
    last_t = t; previous = clip
    history.append(anchor + Vector3(0,.03 if boot else .015,.08)); if history.size() > 5: history.pop_front()
    stroke.clear_surfaces(); hide()
    if history.size() < 2 or history[0].distance_to(history.back()) < .045: return
    stroke.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, paint)
    for i in history.size():
        var u := float(i) / (history.size()-1)
        var tangent := history[mini(i+1,history.size()-1)] - history[maxi(i-1,0)]
        var side := Vector3(-tangent.y,tangent.x,0).normalized() * (.004 + .025*u)
        stroke.surface_set_color(Color(.30,.96,1.,.12+.70*u)); stroke.surface_add_vertex(history[i]+side)
        stroke.surface_set_color(Color(.72,.46,1.,.08+.55*u)); stroke.surface_add_vertex(history[i]-side)
    stroke.surface_end(); show()
