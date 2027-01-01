extends "res://tests/newcomer_kit_base.gd"
# Checklist 14: G, F and side+F from every fighter against Sidbin standing and crouching.
# godot --headless --fixed-fps 60 --path . -s res://newcomers/sidbin/duck_table.gd
func attack(kind: String) -> void:
	match kind:
		"F": await hit(0)
		"side+F": await hit(KEY_D)
		"G": await special_key(0)
func trial(a, b, kind: String, gap: float, crouch: bool) -> Array:
	await place(a, b, gap, 1)
	if crouch:
		key(KEY_DOWN, true); await ticks(24)
	var low: bool = b.poses.squat > 0.9
	await attack(kind)
	for i in 80:
		await ticks(1)
		if b.damage_percent > 0: break
	var got: float = b.damage_percent
	key(KEY_DOWN, false); await ticks(20)
	return [got, low]
func run() -> void:
	for foe in Array(load("res://scripts/release_scope.gd").PLAYABLE):
		await launch(foe, "sidbin")
		var a = arena.fighters[0]; var b = arena.fighters[1]
		for kind in ["G", "F", "side+F"]:
			for gap in ([1.12, 2.6] if kind == "G" else [1.12]):
				var stand: Array = await trial(a, b, kind, gap, false)
				var move: String = a.last_move
				var low: Array = await trial(a, b, kind, gap, true)
				var verdict := "hits both" if stand[0] > 0 and low[0] > 0 else "DUCKED" if stand[0] > 0 else "misses both" if low[0] <= 0 else "only hits the crouch"
				print("DUCK | %s | %s at %.2f m | %s | standing %.1f | crouching %.1f%s | %s" % [foe, kind, gap, move, stand[0], low[0], "" if low[1] else " (NOT CROUCHED)", verdict])
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("DUCK_DONE"); quit()
