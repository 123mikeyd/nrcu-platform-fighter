extends Node3D
## Root of nous_girl_hermes.glb (set in the model's import options, nodes/root_script).
## Wherever the armour body is shown WITHOUT her fighter (the results screen plays recorded clips on it), this keeps the
## caduceus in her right hand with its foot on the floor. In a match her fighter does that (hermes_poses.gd) and sets `driven`.
var driven := false
var staff

func _ready() -> void:
	process_priority = 100      # after the AnimationPlayer has written this frame's bones
	var found := find_children("*", "Skeleton3D", true, false)
	if found.is_empty(): return
	staff = preload("res://newcomers/nous_girl/staff.gd").new()
	if not staff.setup(found[0]): staff = null
	else: staff.hold = 1.0

func _process(_delta: float) -> void:
	if driven or staff == null or not (get_parent() is Node3D): return
	staff.place((get_parent() as Node3D).global_transform)
