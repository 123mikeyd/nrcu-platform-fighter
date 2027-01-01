extends SceneTree
# Standalone Flownium's whole kit by real key events, on all three looks and in both directions:
# the four Doge air attacks, every ground attack, all four specials and one clean miss for each strike.
# A look is cosmetic, so damage, timing and contact point must be identical on every one of them.
# (Until 12-18 Flownium was a Bobo costume with cannon air attacks. Bobo is hidden and is not covered here.)
var failed := 0
var checks := 0
var game
var baseline := {}
const LOOKS := ["flownium", "suit", "jacket"]
# label, damage, where the held opponent is (forward, up), and a spot just out of reach
const AIRS := {
	"neutral_air": ["AIR SUPERMAN", 8.0, Vector2(0.95, 0.0), Vector2(2.6, 0.0)],
	"side_air": ["AIR DROP KICK", 8.0, Vector2(1.0, 0.0), Vector2(2.8, 0.0)],
	"up_air": ["AIR BACKFLIP", 8.0, Vector2(0.0, 1.1), Vector2(0.0, 3.6)],
	"down_air": ["AIR DOWN KICK", 14.0, Vector2(0.35, -1.3), Vector2(2.6, -1.3)],
}

func check(ok: bool, label: String) -> void:
	checks += 1
	print("PASS " if ok else "FAIL ", label)
	if not ok: failed += 1
func key(code: int, down: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events()
func pf(n: int) -> void:
	for i in n: await physics_frame
func press(keys: Array, hold := 2) -> void:
	for k in keys: key(k, true)
	await pf(hold)
	for k in keys: key(k, false)
func _initialize() -> void: call_deferred("run")

func open_game() -> void:
	var U = load("res://scripts/unlocks.gd")
	U.path_override = "user://flownium_kit_unlocks.json"; U.bag_path_override = "user://flownium_kit_bag.json"
	game = load("res://scenes/main.tscn").instantiate(); root.add_child(game)
	await pf(30)

## A fresh match, so nothing carries over from the last direction or look.
func start(look: String, foe := "teknium") -> Array:
	var Config = load("res://scripts/match_config.gd")
	var slots = Config.default_slots()
	slots[0].character = "flownium"; slots[0].costume = look if Config.valid_costume("flownium", look) else Config.default_costume("flownium"); slots[0].kind = "human"   # his looks are stages now, not costumes
	slots[1].character = foe; slots[1].costume = Config.default_costume(foe); slots[1].kind = "human"
	slots[2].kind = "empty"; slots[3].kind = "empty"
	var ok: bool = game.start_match(slots.duplicate(true), false)
	if not ok:
		check(false, "%s: match starts (%s)" % [look, Config.validate(slots, false)])
		return []
	game._cancel_ready()
	await pf(20)
	var p = game.player_one; var q = game.player_two
	p.controls_enabled = true; q.controls_enabled = true
	return [p, q]

## Meet from far apart, then set the gap. Teleporting through each other leaves a body push behind.
func place(p, q, face: float, gap: float) -> void:
	q.set_physics_process(true)
	q.reset_fighter(Vector3(0, 0.05, 0), true)
	p.reset_fighter(Vector3(-face * 7.0 * signf(gap), 0.05, 0), true)
	await pf(24)
	p.global_position.x = -face * gap; q.global_position.x = 0
	p.velocity = Vector3.ZERO; q.velocity = Vector3.ZERO
	p.facing = face; q.facing = -face; q.damage_percent = 0
	await pf(2)

## Hold the opponent still beside him in the air, press the keys, return what landed.
func air_case(p, q, face: float, keys: Array, offset: Vector2) -> Dictionary:
	await place(p, q, face, 6.0)
	q.set_physics_process(false)
	p.global_position = Vector3(0, 4.0, 0); p.velocity = Vector3.ZERO
	var away := Vector3(face * offset.x, offset.y, 0)
	q.global_position = p.global_position + away
	await pf(1)
	for k in keys: key(k, true)
	var label := ""
	for i in 90:
		if i == 2:
			for k in keys: key(k, false)
			label = p.last_move
		q.global_position = p.global_position + away
		await physics_frame
		if i > 3 and not p.cannon_airs.active: break
	var out := {"label": label, "damage": q.damage_percent, "contacts": p.cannon_airs.contacts.duplicate(true), "ended": not p.cannon_airs.active, "at": p.global_position}
	q.set_physics_process(true)
	return out

func forward(face: float) -> int: return KEY_D if face > 0 else KEY_A
func same_everywhere(id: String, look: String, face: float, value) -> void:
	# Mirrored: the same number on every look and in both directions.
	if not baseline.has(id): baseline[id] = value
	check(value == baseline[id], "%s %s f=%d matches the first look and side: %s" % [look, id, int(face), str(value)])

func airs(p, q, look: String, face: float) -> void:
	var keys := {"neutral_air": [KEY_F], "side_air": [forward(face), KEY_F], "up_air": [KEY_W, KEY_F], "down_air": [KEY_S, KEY_F]}
	for move in AIRS:
		var want: Array = AIRS[move]
		var id := "%s %s f=%d" % [look, move, int(face)]
		var r: Dictionary = await air_case(p, q, face, keys[move], want[2])
		check(r.label == want[0], "%s starts %s (%s)" % [id, want[0], r.label])
		check(is_equal_approx(r.damage, want[1]) and r.contacts.size() == 1, "%s hits once for %.0f (%.1f, %d contacts)" % [id, want[1], r.damage, r.contacts.size()])
		check(r.ended, id + " ends")
		if r.contacts.size() == 1: same_everywhere(move, look, face, snappedf(r.contacts[0].source_time, 0.01))
		var miss: Dictionary = await air_case(p, q, face, keys[move], want[3])
		check(miss.label == want[0] and miss.damage == 0.0, "%s misses out of reach (%.1f)" % [id, miss.damage])

func grounds(p, q, look: String, face: float) -> void:
	var side := forward(face)
	for row in [["jab", [KEY_F], "QUICK JAB", 3.0], ["chop", [side, KEY_F], "OVERHEAD CHOP", 8.0], ["sweep", [KEY_S, KEY_F], "HYDRAULIC SWEEP", float(p.down_a_manifest.damage)]]:
		var id := "%s %s f=%d" % [look, row[0], int(face)]
		await place(p, q, face, 1.15)
		await press(row[1]); await pf(60)
		check(p.last_move == row[2] and is_equal_approx(q.damage_percent, row[3]), "%s: %s for %.0f (%s, %.1f)" % [id, row[2], row[3], p.last_move, q.damage_percent])
		check(p.attack_cooldown <= 0.0 and not p.ground_attacks.active and not p.down_a_active, id + " returns control")
		await place(p, q, face, 3.4)
		await press(row[1]); await pf(60)
		check(p.last_move == row[2] and q.damage_percent == 0.0, "%s misses at 3.4 m (%.1f)" % [id, q.damage_percent])
	await place(p, q, face, 1.15)
	await press([KEY_F]); await pf(8); await press([KEY_F]); await pf(70)
	check(p.last_move == "BACKHAND SWIPE" and is_equal_approx(q.damage_percent, 8.0), "%s jab, backhand f=%d: 3 + 5 (%s, %.1f)" % [look, int(face), p.last_move, q.damage_percent])
	# The uppercut is an anti-air, so hold the opponent just above his head.
	await place(p, q, face, 6.0)
	q.set_physics_process(false); q.global_position = p.global_position + Vector3(face * 0.35, 1.5, 0)
	await press([KEY_W, KEY_F]); await pf(40)
	check(p.last_move == "PISTON UPPERCUT" and is_equal_approx(q.damage_percent, 6.0), "%s uppercut f=%d: 6 overhead (%s, %.1f)" % [look, int(face), p.last_move, q.damage_percent])
	await place(p, q, face, 6.0)
	key(side, true)
	for i in 80:
		await physics_frame
		if absf(p.global_position.x - q.global_position.x) < 2.6: break
	await press([KEY_F]); await pf(12); key(side, false); await pf(50)
	check(p.last_move == "THRUSTER SHOULDER" and is_equal_approx(q.damage_percent, 10.0), "%s running shoulder f=%d: 10 (%s, %.1f)" % [look, int(face), p.last_move, q.damage_percent])

func specials(p, q, look: String, face: float) -> void:
	var side := forward(face)
	# Side: he leaves, the exhaust hits whoever is behind him.
	await place(p, q, face, -1.3)
	var x0: float = p.global_position.x
	await press([side, KEY_G])
	var began: String = p.special_move
	for i in 120:
		await physics_frame
		if p.special_move.is_empty(): break
	var travel: float = (p.global_position.x - x0) * face
	check(began == "side" and p.special_move.is_empty() and travel > 5.0 and travel < 7.0, "%s side special f=%d travels %.2f m and ends" % [look, int(face), travel])
	check(is_equal_approx(q.damage_percent, 5.0), "%s side special f=%d exhaust hits behind once for 5 (%.1f)" % [look, int(face), q.damage_percent])
	same_everywhere("side_travel", look, face, snappedf(travel, 0.05))
	# Up: one lift per airtime.
	await place(p, q, face, 6.0)
	await press([KEY_W, KEY_G])
	began = p.special_move
	var top := 0.0
	for i in 130:
		await physics_frame
		top = maxf(top, p.global_position.y)
		if p.special_move.is_empty(): break
	check(began == "up" and top > 5.0 and top < 7.5 and p.recovery_spent, "%s up special f=%d lifts %.2f m and is spent" % [look, int(face), top])
	await pf(2); await press([KEY_W, KEY_G])
	check(p.special_move != "up", "%s up special f=%d cannot repeat in the air" % [look, int(face)])
	same_everywhere("up_height", look, face, snappedf(top, 0.05))
	# Neutral: tap and full charge.
	for row in [["tap", 2, 4.0, 5.0], ["full", 150, 13.9, 14.01]]:
		await place(p, q, face, 3.0)
		await press([KEY_G], row[1])
		var shots := 0
		for i in 170:
			await physics_frame
			shots = maxi(shots, p.special_shots.size())
			if q.damage_percent > 0.0: break
		check(shots == 1 and q.damage_percent >= row[2] and q.damage_percent <= row[3], "%s neutral special %s f=%d: one shot, %.2f" % [look, row[0], int(face), q.damage_percent])
	await pf(60)
	# Down: a bomb, and never more than two out.
	await place(p, q, face, 1.4)
	await press([KEY_S, KEY_G]); await pf(30)
	check(p.last_move == "BOMB DROP" and p.bomb_drop.live_orbs() == 1, "%s bomb f=%d is out" % [look, int(face)])
	for i in 2:
		await press([KEY_S, KEY_G]); await pf(26)
	check(p.bomb_drop.live_orbs() <= 2, "%s bomb f=%d: at most two (%d)" % [look, int(face), p.bomb_drop.live_orbs()])
	for i in 240:
		await physics_frame
		if p.bomb_drop.live_orbs() == 0: break
	check(p.bomb_drop.live_orbs() == 0 and q.damage_percent > 0.0, "%s bombs f=%d go off and hurt (%.1f)" % [look, int(face), q.damage_percent])

## His own glove and boot decide these (playtests/flownium-melee-04): no hits across visible air, no one-sided sweep.
func melee_contacts() -> void:
	for face in [1.0, -1.0]:
		for row in [["jab stops short at 1.95 m", 1.95, [KEY_F], false, 0.0], ["backhand stops short at 2.35 m", 2.35, [KEY_F], true, 0.0], ["sweep connects at 1.35 m", 1.35, [KEY_S, KEY_F], false, 4.0], ["jab, backhand both connect at 1.30 m", 1.30, [KEY_F], true, 8.0]]:
			var s: Array = await start("flownium", "doge_man")
			if s.is_empty(): return
			await place(s[0], s[1], face, row[1])
			await press(row[2])
			if row[3]:
				await pf(8); await press(row[2])
			await pf(70)
			check(is_equal_approx(s[1].damage_percent, row[4]), "vs Doge f=%d %s: want %.0f, got %.1f" % [int(face), row[0], row[4], s[1].damage_percent])

## Bodies rest about 1.05 m apart. At that distance each of the three must land on every fighter, both ways.
func whole_roster() -> void:
	for foe in load("res://scripts/roster.gd").ids():
		for face in [1.0, -1.0]:
			var s: Array = await start("flownium", foe)
			if s.is_empty(): continue
			for row in [["jab", [KEY_F], false, 3.0], ["jab, backhand", [KEY_F], true, 8.0], ["sweep", [KEY_S, KEY_F], false, 4.0]]:
				await place(s[0], s[1], face, 1.05)
				await press(row[1])
				if row[2]:
					await pf(8); await press(row[1])
				await pf(70)
				check(is_equal_approx(s[1].damage_percent, row[3]), "touching %s f=%d: %s does %.0f (%.1f)" % [foe, int(face), row[0], row[3], s[1].damage_percent])

func run() -> void:
	# The kit this file used to test (Hermes Crab's ground moves and Doge Man's air attacks on three cosmetic
	# looks) is gone: Flownium is his own fighter and tests/test_flownium_kit.gd covers him. What stays here is
	# the helper set that test_toy_room.gd and test_fortress_city.gd build on, and the facts of the change.
	await open_game()
	var Config = load("res://scripts/match_config.gd")
	check(Config.costume_ids("flownium") == ["01", "02", "03", "04"], "one card: the three looks are stages of Suit Up, not costumes")
	check("bobo" in load("res://scripts/roster.gd").ids() and "flownium" in load("res://scripts/roster.gd").ids(), "Hermes Crab and Flownium are two cards")
	for look in LOOKS + ["01"]:
		var s: Array = await start(look)
		if s.is_empty(): quit(1); return
		var p = s[0]
		check(p.get_script().resource_path == "res://scripts/flownium_player.gd" and p.fighter_name == "FLOWNIUM" and p.character_id == "flownium", look + ": his own fighter spawns")
		check(p.get_script().get_base_script().resource_path == "res://flownium/fighter.gd" and p.get("bomb_drop") == null and p.stage == 1, look + ": nothing of Hermes Crab's kit, and he starts in stage 1")
	print("MERGED_KIT checks=%d failures=%d (the kit itself: tests/test_flownium_kit.gd)" % [checks, failed])
	quit(1 if failed else 0)
