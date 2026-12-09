extends "res://scripts/don_piedro_visual.gd"

func _ready() -> void:
    super._ready()
    _process(0.0)
func _process(delta: float) -> void:
    idle_time = fposmod(idle_time + delta, IDLE_DURATION)
    material.set_shader_parameter("warrior_last",344)
    material.set_shader_parameter("warrior_frame",idle_time*30.0)
    material.set_shader_parameter("warrior_weight",1.0)
