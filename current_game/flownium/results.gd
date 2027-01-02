extends Node3D
## Flownium on the results screen: the body he finished the match in (suit_stage is independent of his palette),
## posed by his own poser. A winner does his taunt, a loser stands with his head down.
## The screen switches _process off on its visuals, so this one follows the tree's frame signal.
const MOTION = preload("res://flownium/motion.gd")
const MOVES = preload("res://flownium/moves.gd")
const LOSS := {"lean": 0.20, "hip": Vector3(-0.02, -0.03, 0), "head": Vector3(0.50, 0.0, 0.0), "twist": 0.0,
	"LA": Vector3(0.05, -0.98, -0.20), "LF": Vector3(0.14, -0.98, -0.10), "RA": Vector3(0.05, -0.98, 0.22), "RF": Vector3(0.14, -0.98, 0.12)}
## What the poser asks of a fighter, for a body that only stands.
class Stand extends RefCounted:
	var stage := 1
	var body := {}
	var kit := {}
	var velocity := Vector3.ZERO
	var hitstun := 0.0
	var crouch_held := false
	var move_name := ""
	var charging := false
	var land_clock := 9.0
	var hovering := false
	var dj_clock := 9.0
	var hurt_side := 1.0
	var armour_flash := 0.0
	var suit_locked := false
	var tumble = null
	var accepted_taunt = null
	var summon_warmup = null
	func is_grounded() -> bool: return true
	func normal() -> Dictionary: return {}
	func tier() -> Dictionary: return kit.stages[str(stage)]
	func body_scale() -> float: return float(body.scale)
	func habit_fx(_which: int) -> void: pass

var suit_stage := 1
var costume_id := "01"
var character_id := "flownium"
var animation_player: AnimationPlayer = null
var poses
var stand := Stand.new()
var clock := 0.0

func _ready() -> void:
	stand.stage = clampi(suit_stage, 1, 3)
	stand.kit = JSON.parse_string(FileAccess.get_file_as_string("res://flownium/kit.json"))
	stand.body = JSON.parse_string(FileAccess.get_file_as_string("res://flownium/bodies/stage_%d.json" % stand.stage))
	var model: Node3D = load(stand.body.scene).instantiate()
	model.name = "Model"
	add_child(model)
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if mat is BaseMaterial3D:
				mat = mat.duplicate()
				mat.cull_mode = BaseMaterial3D.CULL_BACK
				preload("res://scripts/legacy_palettes.gd").dye(mat, "flownium_s%d" % stand.stage, costume_id)
				mesh.set_surface_override_material(i, mat)
	poses = MOTION.new()
	poses.setup(stand, model, model.find_children("*", "Skeleton3D", true, false)[0])
	get_tree().process_frame.connect(_frame)
	_frame()

func _exit_tree() -> void:
	if get_tree().process_frame.is_connected(_frame): get_tree().process_frame.disconnect(_frame)

func _frame() -> void:
	if not is_visible_in_tree(): return
	var dt := get_process_delta_time()
	clock += dt
	var won := str(get_parent().name).begins_with("winner")
	var pose: Dictionary = poses.base_pose(dt)
	var stance := float(pose.turn)
	if won: pose = poses.keyed(pose, MOVES.TAUNT, fmod(clock, 3.6))
	else:
		poses.idle_time = 0.0
		MOTION.blend_into(pose, LOSS, 1.0)
	# In a match he stands side on; here he faces the room.
	pose.turn = PI * 0.5 - 0.20 + (float(pose.turn) - stance) * 0.5
	poses.write(pose)
