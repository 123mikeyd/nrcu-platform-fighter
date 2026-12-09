extends RefCounted

const ROOT := "res://assets/don_walk/"
static var pos: ImageTexture
static var nor: ImageTexture
static var meta: Dictionary
var phase := 0.0
var weight := 0.0
var distance := 0.0
var previous := Vector3.ZERO
var initialized := false
var active := false
func setup(material: ShaderMaterial):
    if pos == null:
        meta = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"meta.json"))
        pos=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,804,false,Image.FORMAT_RGBF,FileAccess.get_file_as_bytes(ROOT+"positions.bin")))
        nor=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,804,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(ROOT+"normals.bin")))
    material.set_shader_parameter("walk_positions",pos)
    material.set_shader_parameter("walk_normals",nor)
func eligible(actor)->bool:
    if not actor.is_grounded() or not actor.controls_enabled or actor.stocks<=0:return false
    if actor.hitstun>0 or actor.sleep_remaining>0 or actor.attack_cooldown>0 or actor.landing_lag>0 or actor.charging or actor.shielding or actor.recovery_active>0 or actor.drop_committed or actor.is_ledge_intangible() or actor.magic_locked():return false
    if actor.tumble and actor.tumble.active:return false
    if actor.revival and actor.revival.phase!="idle":return false
    if actor.reaction_recovery and (not actor.reaction_recovery.knockdown_phase.is_empty() or not actor.reaction_recovery.lab_move.is_empty()):return false
    if actor.don_selected_kit and (actor.don_selected_kit.active or actor.don_selected_kit.crouch_weight>0):return false
    if actor._down_was_down or actor.don_fireball.active or actor.don_hurricane.active:return false
    return true
func update(delta:float,actor,material:ShaderMaterial):
    var step:float=absf(actor.global_position.x-previous.x) if initialized else 0.0
    previous=actor.global_position;initialized=true
    if actor.freeze_remaining>0 or actor.counter_hitstop>0:return
    var allowed:bool=eligible(actor)
    active=allowed and absf(actor.velocity.x)>.05
    if not allowed:
        weight=0.0
    else:
        weight=move_toward(weight,1.0 if active else 0.0,delta/.14)
        if active and step<1.0:
            distance+=step
            phase=fposmod(phase+step/float(meta.cycle_distance),1.0)
    material.set_shader_parameter("walk_frame",phase*200.0)

    material.set_shader_parameter("walk_weight",0.0)
func finish(material:ShaderMaterial):
    material.set_shader_parameter("walk_weight",weight)
