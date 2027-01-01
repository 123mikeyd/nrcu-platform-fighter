extends RefCounted
# Local coordinates on the 1280 x 720 temple and on each 720 x 54 sash.
static func mount(host: Control, centre: float, gap: float, sash := false) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/select_temple/hermes_plume.gdshader")
	mat.set_shader_parameter("lift", 4.5 if sash else 6.0)
	mat.set_shader_parameter("delay", 0.38 if sash else 0.0)
	for side in [-1, 1]:
		var wing := Sprite2D.new()
		wing.name = "GoldWingL" if side < 0 else "GoldWingR"
		wing.texture = preload("res://assets/select_temple/hermes_plume.png")
		wing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		wing.centered = false
		wing.material = mat
		wing.position = Vector2(centre + gap * side, 7.0 if sash else 14.0)
		wing.scale = Vector2(side * (86.0 if sash else 139.0)/190.0, (42.0 if sash else 53.0)/90.0)
		host.add_child(wing)
