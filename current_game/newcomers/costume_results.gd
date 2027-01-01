extends "res://scripts/posed_results.gd"
# Results-screen body for a newcomer with costumes (newcomers/index.gd): the body or the recolour that played the match.
# The results screen sets costume_id before this enters the tree. The recorded clips drive bones by name, so every
# costume of a fighter plays the same clips. This is posed_results.gd's own _ready() for a code-posed fighter, with
# the model and the texture taken from the costume (it does not call the parent, which would load the default body
# first and swap its materials a second time).
var costume_id := "01"

func _ready() -> void:
	var look: Dictionary = preload("res://newcomers/index.gd").costume(character_id, costume_id)
	var model: Node3D = load(look.get("model", MODELS[character_id])).instantiate()
	model.name = "Model"
	add_child(model)
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh: continue
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if not mat is BaseMaterial3D: continue
			mat = mat.duplicate()
			mat.cull_mode = BaseMaterial3D.CULL_BACK
			if look.has("albedo") and mat.albedo_texture: mat.albedo_texture = load(look.albedo)
			mesh.set_surface_override_material(i, mat)
	animation_player = AnimationPlayer.new()
	add_child(animation_player)
