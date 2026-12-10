extends RefCounted


static var positions: ImageTexture
static var normals: ImageTexture
var active := false
var exiting := 0.0
var sample := 0.0
var weight := 0.0
var damage_seen := 0.0
var weak_clock := 0.0
func setup(material: ShaderMaterial) -> void:
    if positions == null:
        var path := "res://assets/don_piedro/tumble/"
        positions = preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,388,false,Image.FORMAT_RGBF,FileAccess.get_file_as_bytes(path+"positions.bin")))
        normals = preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,388,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(path+"normals.bin")))
    material.set_shader_parameter("tumble_positions",positions)
    material.set_shader_parameter("tumble_normals",normals)
func update(delta: float, actor, visual) -> bool:
    var was := active
    var damage_changed: bool = actor.damage_percent != damage_seen
    damage_seen = actor.damage_percent
    var launched: bool = actor.tumble != null and actor.tumble.active


    active = actor.character_id == "don_piedro" and (launched or not actor.is_grounded()) and actor.hitstun > 0 and actor.controls_enabled and actor.stocks > 0 and actor.freeze_remaining <= 0 and not is_instance_valid(actor.caught_by)
    visual.material.set_shader_parameter("tumble_weight",0.0)
    if active:
        exiting = 0.0
        if damage_changed or not was: weak_clock = 0.0
        if actor.counter_hitstop <= 0: weak_clock += delta
        sample = fposmod(actor.tumble.clock,0.8)*120.0 if launched else minf(weak_clock,.12)*120.0
        weight = smoothstep(0.0,0.07,actor.tumble.clock) if launched else 1.0
        visual.material.set_shader_parameter("tumble_frame",sample)
        visual.material.set_shader_parameter("tumble_weight",weight)
        visual.gathering.hide()
        return true
    if was: exiting = 0.12

    if not actor.controls_enabled or actor.stocks <= 0 or (actor.hitstun > 0 and (not actor.is_grounded() or damage_changed)) or damage_changed or not visual.ground_jump.phase.is_empty() or actor.don_selected_kit.active or actor.don_fireball.active or actor.don_hurricane.active or (actor.revival != null and actor.revival.phase != "idle") or actor.velocity.length_squared() < 0.00001:
        exiting = 0.0
    elif exiting > 0:
        exiting = maxf(0.0,exiting-delta)
    weight = 0.0
    return false
func finish(material: ShaderMaterial) -> void:
    if exiting <= 0: return
    weight = smoothstep(0.0,0.12,exiting)
    material.set_shader_parameter("tumble_frame",sample)
    material.set_shader_parameter("tumble_weight",weight)
