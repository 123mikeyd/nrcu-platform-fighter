extends "res://tests/test_quark_kit.gd"
# Helpers for newcomer kit tests: launch(), place(), hit(), special_key(), check(), near(). See test_nous_girl_kit.gd.
func special_key(dir: int, hold := 3) -> void:
	if dir: key(dir, true)
	key(KEY_G, true); await ticks(hold); key(KEY_G, false)
	if dir: key(dir, false)
func near(x: float, y: float) -> bool: return absf(x - y) < 0.06
