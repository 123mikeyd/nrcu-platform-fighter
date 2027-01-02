extends Node3D
# The paint Arts Bro carries: three drops, one for each colour of his mask, turning slowly over
# his open right palm. Drawn every frame from what the fighter already knows; it changes nothing.
var actor
var orbs: Array[MeshInstance3D] = []
var show_amount := 1.0

func setup(a, mesh: Mesh, colours: Array, make: Callable) -> void:
	actor = a
	top_level = true
	for i in colours.size():
		var orb := MeshInstance3D.new()
		orb.name = "Paint%d" % (i + 1)
		orb.mesh = mesh
		orb.material_override = make.call(colours[i])
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(orb)
		orbs.append(orb)

func _process(delta: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(actor.skeleton): return
	global_transform = Transform3D.IDENTITY
	var live: bool = actor.controls_enabled and actor.stocks > 0 and actor.visible
	var held: bool = actor.carrying()
	show_amount = move_toward(show_amount, 1.0 if held else 0.0, delta * (5.0 if held else 14.0))
	var hand: Vector3 = actor.bone_at("RightHand")
	var centre := hand + Vector3(actor.facing * 0.07, 0.13, 0.02)
	var clock: float = Time.get_ticks_msec() * 0.001
	for i in orbs.size():
		var have := clampf(actor.paint - i, 0.0, 1.0)
		orbs[i].visible = live and show_amount > 0.02 and have > 0.02
		var angle := clock * 2.6 + TAU * i / orbs.size()
		orbs[i].position = centre + Vector3(cos(angle) * 0.065, 0.022 * sin(clock * 2.4 + i * 2.1), sin(angle) * 0.065)
		orbs[i].scale = Vector3.ONE * 0.030 * show_amount * lerpf(0.4, 1.0, have)
