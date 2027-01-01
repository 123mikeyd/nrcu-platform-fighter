extends "res://tests/newcomer_kit_base.gd"
# Checklist 14: G, F and side+F from every fighter against Emo standing and lying down (his crouch), at each of
# his three sizes.  godot --headless --fixed-fps 60 --path . -s res://newcomers/emo/duck_table.gd
func roster() -> Array:
	var ids: Array = FOES.duplicate()
	for id in ["bobo"] + load("res://newcomers/index.gd").ready_ids():
		if not id in ids: ids.append(id)
	return ids
func attack(kind: String) -> void:
	match kind:
		"F": await hit(0)
		"side+F": await hit(KEY_D)
		"G": await special_key(0)
func trial(a, b, kind: String, gap: float, stage: int, crouch: bool) -> Array:
	await place(a, b, 6.5, 1)
	var pct: float = [0.0, 50.0, 100.0][stage - 1]
	b.damage_percent = pct
	for i in 90:
		await ticks(1)
		if b.stage == b.want_stage() and b.grow_clock < 0.0: break
	a.position.x = -gap; a.velocity = Vector3.ZERO; await ticks(2)
	if crouch:
		key(KEY_DOWN, true); await ticks(24)
	var low: bool = b.poses.squat > 0.9
	var top := 0.0
	for shape in b.get_hurtbox_shapes():
		var cap := shape.shape as CapsuleShape3D
		var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
		top = maxf(top, maxf(shape.to_global(half).y, shape.to_global(-half).y) + cap.radius - b.global_position.y)
	await attack(kind)
	for i in 80:
		await ticks(1)
		if b.damage_percent > pct: break
	var got: float = b.damage_percent - pct
	key(KEY_DOWN, false); await ticks(20)
	return [got, low, top]
func run() -> void:
	var only := Array(OS.get_cmdline_user_args())
	for foe in (roster() if only.is_empty() else only):
		await launch(foe, "emo")
		var a = arena.fighters[0]; var b = arena.fighters[1]
		for stage in [1, 2, 3]:
			var wide: float = float(b.kit.zilla.pill[stage - 1][0]) - 0.55
			for kind in ["G", "F", "side+F"]:
				for gap in ([1.12 + wide, 2.6 + wide] if kind == "G" else [1.12 + wide]):
					var stand: Array = await trial(a, b, kind, gap, stage, false)
					var move: String = a.last_move
					var low: Array = await trial(a, b, kind, gap, stage, true)
					var verdict := "hits both" if stand[0] > 0 and low[0] > 0 else "DUCKED" if stand[0] > 0 else "misses both" if low[0] <= 0 else "only hits him lying down"
					print("DUCK | %s | size %d | %s at %.2f m | %s | standing (top %.2f m) %.1f | lying (top %.2f m) %.1f%s | %s" % [foe, stage, kind, gap, move, stand[2], stand[0], low[2], low[0], "" if low[1] else " (NOT DOWN)", verdict])
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("DUCK_DONE"); quit()
