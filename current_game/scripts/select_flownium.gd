extends "res://flownium/results.gd"
# Flownium on a select card. The results screen shows him either taunting in a loop (winner) or with his head down
# (loser); a card needs him idling, with one taunt when he is picked. Same poser, same taunt keys.
var taunt_clock := -1.0

func _frame() -> void:
	if not is_visible_in_tree(): return
	var dt := get_process_delta_time()
	clock += dt
	var pose: Dictionary = poses.base_pose(dt)
	var stance := float(pose.turn)
	if taunt_clock >= 0.0:
		taunt_clock += dt
		pose = poses.keyed(pose, MOVES.TAUNT, taunt_clock)
		if taunt_clock >= 2.4: taunt_clock = -1.0
	# In a match he stands side on; here he faces the room (as on the results screen).
	pose.turn = PI * 0.5 - 0.20 + (float(pose.turn) - stance) * 0.5
	poses.write(pose)
