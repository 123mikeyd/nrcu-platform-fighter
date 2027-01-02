extends Node3D
# Results-screen body for the fighters whose match poses are made in code (Fleety, Quark) or cut
# from one long reel (Mephisto). The match body needs a live fighter, so the podium plays clips:
# Fleety and Quark's were recorded from their own taunt and idle in the engine.
const OWN := {"fleety": "res://fleet/fleety.glb", "quark": "res://quark/quark.glb", "nous_girl": "res://newcomers/nous_girl/nous_girl.glb", "mephisto": "res://assets/mephisto_girl2/girl2_native.glb"}
static var MODELS: Dictionary = preload("res://newcomers/index.gd").table(OWN, "model")
var character_id := "quark"
var animation_player: AnimationPlayer
var _reel: AnimationPlayer
var _clock := 0.0
const IDLE := "Idle"
const SHOW := "Barrier"
var catalog: Dictionary = {}
var resting := false   # the side that lost only idles

func _ready() -> void:
	var model: Node3D = load(MODELS[character_id]).instantiate()
	model.name = "Model"
	add_child(model)
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh: continue
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if mat is BaseMaterial3D and character_id != "mephisto":
				mat = mat.duplicate()
				mat.cull_mode = BaseMaterial3D.CULL_BACK
				mesh.set_surface_override_material(i, mat)
	if character_id == "mephisto":
		model.scale = Vector3.ONE * MephistoSize
		model.rotation.y = PI * 0.5
		catalog = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mephisto_girl2/phase_catalog.json"))
		_reel = model.find_children("*", "AnimationPlayer", true, false)[0]
		_reel.play(_reel.get_animation_list()[0], 0)
		_reel.pause()
		_seek(0.0)
	else:
		animation_player = AnimationPlayer.new()
		add_child(animation_player)

const MephistoSize := 1.034   # what she measures in a match
func _process(delta: float) -> void:
	_clock += delta
	if _reel: _seek(_clock)

# He idles, raises the barrier gesture once, and settles again.
func _seek(t: float) -> void:
	var idle: Dictionary = catalog[IDLE]; var show: Dictionary = catalog[SHOW]
	var loop: float = idle.seconds + show.seconds
	if resting:
		_reel.seek(idle.start / 24.0 + fmod(t, idle.seconds), true)
		return
	var at := fmod(t, loop)
	_reel.seek(show.start / 24.0 + at if at < show.seconds else idle.start / 24.0 + at - show.seconds, true)
