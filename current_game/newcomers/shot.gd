extends "res://scripts/projectile.gd"
# A newcomer's projectile. Travel, reflection and absorption are the shared projectile's;
# only size, speed, damage and look come from the kit.
var speed := 11.0
var damage := 6.0
var push := 3.5
var lift := 0.2
var drawing: Node3D        # optional look, supplied by the fighter
var on_hit := Callable()   # called with the target after a confirmed hit
var _age := 0.0

func _ready() -> void:
	super()
	if drawing:
		_visual.hide()
		add_child(drawing)

func payload_damage() -> float:
	return damage

func _travel_step(delta: float) -> Vector3:
	return Vector3(direction * speed * delta, 0, 0)

func _process(delta: float) -> void:
	_age += delta
	if drawing: drawing.position.y = sin(_age * 14.0) * 0.07

func reflect(new_source: Node3D, new_color: Color) -> void:
	super(new_source, new_color)
	on_hit = Callable()   # a returned shot no longer pays its first owner

func _hit_target(target: Node3D) -> void:
	if _try_absorb(target): return
	var before: float = target.damage_percent
	preload("res://scripts/body_hurtboxes.gd").deliver(target, damage, Vector3(direction, lift, 0), push, contact_hit, source)
	if on_hit.is_valid() and target.damage_percent > before: on_hit.call(target)
