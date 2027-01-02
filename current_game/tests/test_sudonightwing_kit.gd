extends "res://tests/newcomer_kit_base.gd"
# SudoNightwing through real keys in real matches: every move on both facings against every fighter, then the
# rules of FLIP THE RECORD (the two sides measured as a table, projectiles cut, the commit point, what the side
# survives, flip spam), the record, Fast Forward, the recovery, the body, cleanup and the CPU.
# Optional: -- [@foes] [@table] [@shots] [@rules] [@cpu] [<foe id> ...]   to run some parts, or a few fighters only.
const ME := "sudonightwing"
const DT := 1.0 / 60.0
const DRAW := "Flip to B-Side"
const SHEATH := "Flip to A-Side"
const PAIRS := [["F", 0, "CROSSFADE", "SCRATCH"], ["side + F", 1, "BOOGIE SHOE", "LONG PLAY"], ["up + F", KEY_W, "FEVER POINT", "HIGH CUT"], ["down + F", KEY_S, "FLOOR SPLIT", "LOW END"]]

func roster() -> Array:
	var ids: Array = FOES.duplicate()
	for id in ["bobo"] + load("res://newcomers/index.gd").ready_ids():
		if not id in ids: ids.append(id)
	return ids
# Stand the opponent still at `gap` in front of him without resetting anybody (a reset puts him back on the A-Side).
func pin(a, b, gap: float, height := 0.0) -> void:
	b.set_physics_process(false)
	b.velocity = Vector3.ZERO; b.hitstun = 0.0; b.damage_percent = 0.0
	b.global_position = Vector3(a.global_position.x + gap * a.facing, a.global_position.y + height, 0)
	await ticks(2)
func unpin(b) -> void:
	b.set_physics_process(true)
func idle(a) -> void:      # wait until he can act again
	for i in 240:
		if a.move_name == "" and a.attack_cooldown <= 0.0 and a.hitstun <= 0.0 and a.landing_lag <= 0.0 and a.is_grounded(): return
		await ticks(1)
func move_to(a, x: float, face: int) -> void:      # put him somewhere without a reset
	a.global_position.x = x; a.velocity = Vector3.ZERO; a.facing = face
	await ticks(2)
func flip(a) -> void:      # real down + G, then wait it out
	await special_key(KEY_S); await ticks(3); await idle(a)
func to_side(a, side: int) -> void:
	if a.side != side: await flip(a)
func dir_key(d: int, face: int) -> int:
	return fwd(face) if d == 1 else d
# One press; returns [separate hits, damage, tick of the first hit, ticks he was busy].
func strike(a, b, dir: int, special := false, wait := 70, follow = null) -> Array:
	var was: float = b.damage_percent; var hits := 0; var first := -1; var busy := 0
	key(KEY_G if special else KEY_F, true)
	if dir: key(dir, true)
	for i in wait:
		if follow != null: b.global_position = a.global_position + (follow as Vector3)
		await ticks(1)
		if i == 2:
			key(KEY_F, false); key(KEY_G, false)
			if dir: key(dir, false)
		if b.damage_percent > was + 0.01:
			hits += 1; was = b.damage_percent
			if first < 0: first = i + 1
		if a.move_name != "" or a.attack_cooldown > 0.0: busy = i + 1
	return [hits, b.damage_percent, first, busy]
func own_shots(who) -> Array:
	var out := []
	for g in ["projectiles", "don_trial_projectiles"]:
		for p in root.get_tree().get_nodes_in_group(g):
			if is_instance_valid(p) and not p.is_queued_for_deletion() and p.get("source") == who: out.append(p)
	return out
# Run at the opponent and press F at `gap`. Returns how far he is past them at the end (negative: short of them).
func run_attack(a, b, face: int, gap: float) -> float:
	key(fwd(face), true)
	for i in 90:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < gap: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(36)
	return (a.global_position.x - b.global_position.x) * face

func run() -> void:
	var args: Array = Array(OS.get_cmdline_user_args())
	var parts: Array = args.filter(func(x): return str(x).begins_with("@") and x != "@debug")
	var named: Array = args.filter(func(x): return not str(x).begins_with("@"))
	var foes: Array = roster() if named.is_empty() else named
	if parts.is_empty() or "@foes" in parts: await every_fighter(foes)
	if parts.is_empty() or "@table" in parts: await two_sides()
	if parts.is_empty() or "@shots" in parts: await projectiles()
	if parts.is_empty() or "@rules" in parts: await rules()
	if parts.is_empty() or "@cpu" in parts: await cpu()
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("SUDONIGHTWING_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)

# ---------------- every move, both facings, every fighter ----------------
func every_fighter(foes: Array) -> void:
	var dmg_a := {"CROSSFADE": 7.0, "BOOGIE SHOE": 8.0, "FEVER POINT": 7.0, "FLOOR SPLIT": 6.0}
	var dmg_b := {"SCRATCH": 10.0, "LONG PLAY": 12.0, "HIGH CUT": 10.0, "LOW END": 9.0}
	for foe in foes:
		for face in [1, -1]:
			await launch(ME, foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			var tag := "vs %s face %d" % [foe, face]
			# A-Side ground
			for row in PAIRS:
				await place(a, b, 1.05, face)
				await hit(dir_key(row[1], face)); await ticks(40)
				check(a.last_move == row[2] and near(b.damage_percent, dmg_a[row[2]]), "%s %s dmg %.1f did %s" % [row[2], tag, b.damage_percent, a.last_move])
			await place(a, b, -1.1, face)
			await hit(KEY_S); await ticks(40)
			check(a.last_move == "FLOOR SPLIT" and near(b.damage_percent, 6.0), "FLOOR SPLIT behind him %s dmg %.1f" % [tag, b.damage_percent])
			await place(a, b, 5.0, face); await ticks(20); await place(a, b, 5.0, face)
			var past: float = await run_attack(a, b, face, 2.1)
			check(a.last_move == "KNEE SLIDE" and near(b.damage_percent, 8.0), "KNEE SLIDE %s dmg %.1f did %s" % [tag, b.damage_percent, a.last_move])
			# B-Side ground: the same four inputs are sword cuts
			for row in PAIRS:
				await place(a, b, 6.0, face); await flip(a)
				await move_to(a, b.global_position.x - face * 1.45, face)
				await hit(dir_key(row[1], face)); await ticks(50)
				check(a.side == 1 and a.last_move == row[3] and near(b.damage_percent, dmg_b[row[3]]), "%s %s dmg %.1f did %s (side %d)" % [row[3], tag, b.damage_percent, a.last_move, a.side])
			await place(a, b, 6.5, face); await flip(a)
			past = await run_attack(a, b, face, 2.4)
			await ticks(20)
			check(a.last_move == "CUT THE TRACK" and near(b.damage_percent, 11.0) and a.passing.is_empty(), "CUT THE TRACK %s dmg %.1f did %s, ends %.2f m past them, solid again: %s" % [tag, b.damage_percent, a.last_move, past, a.passing.is_empty()])
			# air
			await place(a, b, 0.6, face, 1.3)
			await hit(0); await ticks(50)
			check(a.last_move == "MIRROR BALL" and b.damage_percent > 0, "MIRROR BALL %s dmg %.1f did %s" % [tag, b.damage_percent, a.last_move])
			await place(a, b, 1.12, face, 0.7)
			await hit(fwd(face)); await ticks(50)
			check(a.last_move == "DROP THE BASS" and near(b.damage_percent, 10.0), "DROP THE BASS %s dmg %.1f did %s" % [tag, b.damage_percent, a.last_move])
			await place(a, b, -1.1, face, 0.8)
			await hit(back(face), 14); await ticks(40)
			check(a.last_move == "BACKSPIN" and near(b.damage_percent, 10.0) and a.facing == face, "BACKSPIN %s dmg %.1f did %s" % [tag, b.damage_percent, a.last_move])
			await place(a, b, 6.0, face); b.set_physics_process(false)
			a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1 * face, 4.8, 0); await ticks(2)
			key(KEY_W, true); key(KEY_F, true)
			for i in 30:
				if i == 3: key(KEY_W, false); key(KEY_F, false)
				b.global_position = a.global_position + Vector3(0.1 * face, 1.8, 0); await ticks(1)
			b.set_physics_process(true)
			check(a.last_move == "TREBLE" and near(b.damage_percent, 8.0), "TREBLE overhead %s dmg %.1f did %s" % [tag, b.damage_percent, a.last_move])
			await place(a, b, 5.0, face); await ticks(40)
			await place(a, b, 0.12, face, 3.0)
			key(KEY_S, true); key(KEY_F, true); var up := 0.0
			for i in 55:
				if i == 3: key(KEY_S, false); key(KEY_F, false)
				await ticks(1)
				if b.damage_percent > 0: up = maxf(up, a.velocity.y)
			check(a.last_move == "NEEDLE DROP" and near(b.damage_percent, 10.0) and up > 5.0, "NEEDLE DROP %s dmg %.1f, bounces off them at %.1f m/s" % [tag, b.damage_percent, up])
			# specials
			await place(a, b, 5.0, face); await ticks(30)
			await place(a, b, 3.0, face)
			await special_key(0); await ticks(50)
			check(a.last_move == "Spin a Record" and near(b.damage_percent, 5.0), "Spin a Record %s dmg %.1f" % [tag, b.damage_percent])
			await place(a, b, 2.6, face)
			await special_key(fwd(face)); await ticks(70)
			check(a.last_move == "Fast Forward" and near(b.damage_percent, 9.0), "Fast Forward %s dmg %.1f" % [tag, b.damage_percent])
			await place(a, b, 5.0, face); await ticks(20)
			await place(a, b, 1.0, face)
			await special_key(KEY_W); await ticks(60)
			check(a.last_move == "45 RPM" and b.damage_percent > 3.9 and b.damage_percent < 8.1, "45 RPM catches %s dmg %.1f" % [tag, b.damage_percent])
			await place(a, b, 5.0, face); await ticks(30)
			await place(a, b, 1.25, face)
			await special_key(KEY_S); await ticks(50)
			check(a.last_move == DRAW and near(b.damage_percent, 6.0) and a.side == 1, "the draw cut %s dmg %.1f, now on side %d" % [tag, b.damage_percent, a.side])
			await place(a, b, 6.0, face); await flip(a)
			await move_to(a, b.global_position.x - face * 1.2, face)
			await special_key(KEY_S); await ticks(50)
			check(a.last_move == SHEATH and near(b.damage_percent, 5.0) and a.side == 0, "the sheathing spin kick %s dmg %.1f, now on side %d" % [tag, b.damage_percent, a.side])

# ---------------- helpers for the measured parts ----------------
var reach := {}      # move -> farthest standing Teknium it still hits, centre to centre
func fresh(a, b, gap: float, height := 0.0) -> void:      # a clean opponent, stood still in front of him
	b.set_physics_process(true)
	b.reset_fighter(Vector3(a.global_position.x + gap * a.facing, 0, 0), true)
	await ticks(3)
	await pin(a, b, gap, height)
func open_after(a, move: String) -> float:      # seconds from the end of the last hit frame until he can act
	var d: Dictionary = a.kit.normals[move]
	return float(d.duration) - float(d.hits[-1][1])
func reach_of(a, b, dir: int) -> float:
	var lo := 0.5; var hi := 4.7
	for i in 8:
		var mid := (lo + hi) * 0.5
		await move_to(a, -3.0, 1)
		await fresh(a, b, mid)
		await hit(dir_key(dir, 1)); await ticks(46)
		if b.damage_percent > 0: lo = mid
		else: hi = mid
		await idle(a)
	unpin(b)
	return lo
func run_reach(a, b) -> float:      # how far away he can press the run attack and still connect
	var lo := 1.2; var hi := 7.0
	for i in 7:
		var mid := (lo + hi) * 0.5
		await move_to(a, 3.0 - mid - 1.6, 1)
		b.set_physics_process(true); b.reset_fighter(Vector3(3.0, 0, 0), true); await ticks(3)
		b.set_physics_process(false); b.global_position = Vector3(3.0, a.global_position.y, 0); b.damage_percent = 0.0; await ticks(1)
		key(KEY_D, true)
		for k in 60:
			await ticks(1)
			if b.global_position.x - a.global_position.x <= mid: break
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(36)
		if b.damage_percent > 0: lo = mid
		else: hi = mid
		await idle(a)
	unpin(b)
	return lo
func air_reach(a, b, dir: int, way: Vector3) -> float:      # the opponent held `way` from him, origin to origin
	var lo := 0.2; var hi := 4.2
	a.add_collision_exception_with(b); b.add_collision_exception_with(a)
	for i in 8:
		var mid := (lo + hi) * 0.5
		await idle(a)
		b.set_physics_process(true); b.reset_fighter(Vector3(5, 0, 0), true); await ticks(3); b.set_physics_process(false); b.damage_percent = 0.0
		a.global_position = Vector3(-3, 7.0, 0); a.velocity = Vector3.ZERO; a.facing = 1; b.global_position = a.global_position + way * mid
		await ticks(2)
		var got: Array = await strike(a, b, dir, false, 60, way * mid)
		if got[1] > 0: lo = mid
		else: hi = mid
	a.remove_collision_exception_with(b); b.remove_collision_exception_with(a)
	unpin(b)
	return lo
func top_speed(a, sprint := false) -> float:
	var top := 0.0
	if sprint:
		key(KEY_D, true); await ticks(3); key(KEY_D, false); await ticks(3)
	key(KEY_D, true)
	for i in 40:
		await ticks(1); top = maxf(top, absf(a.velocity.x))
	key(KEY_D, false); await ticks(10)
	return top

# ---------------- the two sides, measured ----------------
func two_sides() -> void:
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	print("TABLE input | side | move | reach m | damage | first hit frame | busy frames | open after the last hit frame s")
	for row in PAIRS:
		var got := {}
		for side in [0, 1]:
			var move: String = row[2 + side]
			await place(a, b, 6.0, 1); await to_side(a, side)
			var far: float = await reach_of(a, b, row[1])
			reach[move] = far
			await move_to(a, -3.0, 1); await fresh(a, b, 1.25)
			var hitting: Array = await strike(a, b, dir_key(row[1], 1))
			unpin(b)
			got[side] = [far, hitting[1], hitting[2], hitting[3], open_after(a, move)]
			print("TABLE %s | %s | %s | %.2f | %.0f | %d | %d | %.2f" % [row[0], "AB"[side], move, far, hitting[1], hitting[2], hitting[3], open_after(a, move)])
			check(a.last_move == move, "%s on the %s-Side is %s" % [row[0], "AB"[side], a.last_move])
		check(got[1][0] > got[0][0] + 0.25 and got[1][1] > got[0][1] and got[1][3] > got[0][3] and got[1][4] > got[0][4] and got[1][2] >= got[0][2],
			"%s: the B-Side cut reaches %.2f m further (%.2f against %.2f), does %.0f more damage (%.0f against %.0f), starts %d frame(s) later and keeps him busy %d frames longer (%d against %d)" % [row[0], got[1][0] - got[0][0], got[1][0], got[0][0], got[1][1] - got[0][1], got[1][1], got[0][1], got[1][2] - got[0][2], got[1][3] - got[0][3], got[1][3], got[0][3]])
	# the run attack
	var run := {}
	for side in [0, 1]:
		var move: String = ["KNEE SLIDE", "CUT THE TRACK"][side]
		await place(a, b, 6.0, 1); await to_side(a, side)
		var far: float = await run_reach(a, b)
		await idle(a)
		b.set_physics_process(true); b.reset_fighter(Vector3(6.5, 0, 0), true); await ticks(3)
		await move_to(a, -6.5, 1)
		key(KEY_D, true); await ticks(12)
		var from: float = a.global_position.x
		key(KEY_F, true); var busy := 0
		for i in 80:
			await ticks(1)
			if i == 2: key(KEY_F, false)
			if i == 20: key(KEY_D, false)
			if a.move_name != "" or a.attack_cooldown > 0.0: busy = i + 1
		run[side] = [far, float(a.kit.normals[move].hits[0][2]), busy, a.global_position.x - from, open_after(a, move)]
		print("TABLE run + side + F | %s | %s | %.2f | %.0f | %d | %d | %.2f   (travels %.2f m)" % ["AB"[side], move, far, run[side][1], int(float(a.kit.normals[move].hits[0][0]) * 60.0 + 1), busy, run[side][4], run[side][3]])
		check(a.last_move == move, "run + side + F on the %s-Side is %s" % ["AB"[side], a.last_move])
	check(run[1][0] > run[0][0] + 0.25 and run[1][1] > run[0][1] and run[1][2] > run[0][2] and run[1][4] > run[0][4],
		"run attack: Cut the Track connects from %.2f m (Knee Slide %.2f), does %.0f (against %.0f) and keeps him busy %d frames (against %d)" % [run[1][0], run[0][0], run[1][1], run[0][1], run[1][2], run[0][2]])
	# the air attacks reach further with the blade
	for row in [["MIRROR BALL", 0, Vector3(1, 0, 0)], ["DROP THE BASS", 1, Vector3(0.8, -0.6, 0)], ["BACKSPIN", -1, Vector3(-1, 0, 0)], ["TREBLE", KEY_W, Vector3(0, 1, 0)], ["NEEDLE DROP", KEY_S, Vector3(0.87, -0.5, 0)]]:
		var far := [0.0, 0.0]
		for side in [0, 1]:
			await place(a, b, 6.0, 1); await to_side(a, side)
			var dir: int = row[1]
			if dir == 1: dir = KEY_D
			if dir == -1:      # back air: the opponent held behind him, back + F
				far[side] = await air_reach_back(a, b)
			else:
				far[side] = await air_reach(a, b, dir, (row[2] as Vector3).normalized())
			check(a.last_move == row[0], "%s came out on the %s-Side (%s)" % [row[0], "AB"[side], a.last_move])
		print("TABLE air | %s | A-Side %.2f m | B-Side %.2f m" % [row[0], far[0], far[1]])
		check(far[1] > far[0] + 0.2, "%s reaches %.2f m further with the blade in his hand (%.2f against %.2f)" % [row[0], far[1] - far[0], far[1], far[0]])
	# how each side moves
	await place(a, b, 6.0, 1); await move_to(a, -7.0, 1)
	var hips_a: float = a.bone_at("Hips").y - a.global_position.y
	await ticks(40)
	var hold_a: float = a.poses.habit_hold
	var run_a: float = await top_speed(a)
	await move_to(a, -7.0, 1)
	var sprint_a: float = await top_speed(a, true)
	await move_to(a, -7.0, 1); await flip(a); await ticks(30)
	var hips_b: float = a.bone_at("Hips").y - a.global_position.y
	var tip: Vector3 = a.poses.gear.tip_point(); var hand: Vector3 = a.bone_at("RightHand")
	var run_b: float = await top_speed(a)
	await move_to(a, -7.0, 1)
	var sprint_b: float = await top_speed(a, true)
	print("TABLE run speed | A-Side %.2f m/s, sprint %.2f | B-Side %.2f m/s, sprint %.2f" % [run_a, sprint_a, run_b, sprint_b])
	check(run_a > run_b + 0.6 and sprint_a > run_a * 1.2 and sprint_b > run_b * 1.2, "the A-Side runs faster: %.2f m/s against %.2f (sprint %.2f against %.2f)" % [run_a, run_b, sprint_a, sprint_b])
	check(hips_b < hips_a - 0.10 and tip.x - hand.x > 0.45 and hold_a > 0.95 and a.poses.habit_hold == 0.0, "the stances differ: hips %.2f m up on the A-Side with a hand on the headphones, %.2f on the B-Side with the blade %.2f m out in front" % [hips_a, hips_b, tip.x - hand.x])

func air_reach_back(a, b) -> float:
	var lo := 0.2; var hi := 4.2
	a.add_collision_exception_with(b); b.add_collision_exception_with(a)
	for i in 8:
		var mid := (lo + hi) * 0.5
		await idle(a)
		b.set_physics_process(true); b.reset_fighter(Vector3(5, 0, 0), true); await ticks(3); b.set_physics_process(false); b.damage_percent = 0.0
		a.global_position = Vector3(-3, 7.0, 0); a.velocity = Vector3.ZERO; a.facing = 1
		var way := Vector3(-0.35, 0.94, 0) * mid      # behind and above: where the blade trails
		b.global_position = a.global_position + way; await ticks(2)
		var was := 0.0
		key(KEY_A, true); key(KEY_F, true)
		for k in 60:
			b.global_position = a.global_position + way
			await ticks(1)
			if k == 13: key(KEY_F, false); key(KEY_A, false)
		if b.damage_percent > was: lo = mid
		else: hi = mid
	a.remove_collision_exception_with(b); b.remove_collision_exception_with(a)
	unpin(b)
	return lo

# ---------------- a sword cut destroys a projectile; an A-Side attack does not ----------------
# [owner, what it is, player-two direction key (0 none, 1 toward him), optional distance: lobbed shots land short], fired with the owner's real keys.
const KEY_SHOTS := [["ggb", "goo ball", 0, 3.2], ["turbofit", "sound wave", 1], ["don_piedro", "fireball", 1], ["don_piedro", "trial spirit", KEY_DOWN],
	["witcheer", "cane boomerang", 0], ["witcheer", "card", 1], ["bobo", "charge shot", 0], ["nous_girl", "shot", 0], ["arts_bro", "paint shot", 0],
	["glitchwave", "shot", 0], ["tinuviel", "star", 0, 2.6], ["sahil", "ink stroke", 0], ["coffeeblender", "espresso shot", 0], ["don_v2", "orb", 0], ["sudonightwing", "record", 0]]
# These need a charge or a mode the keys do not reach in a short test, so they are made the way their owner's code makes them.
const MADE_SHOTS := [["teknium", "charge shot", "res://scripts/teknium_charge_shot.gd", {"power": 0.6}, 1.25], ["teknium", "force push", "res://scripts/teknium_force_projectile.gd", {}, 1.25],
	["mephisto", "frost bolt", "res://scripts/projectile.gd", {"freeze_bolt": true}, 1.5], ["quark", "plain energy shot", "res://scripts/projectile.gd", {}, 1.25],
	["flownium", "charge shot", "res://newcomers/shot.gd", {"speed": 12.0, "damage": 8.0, "push": 4.0, "lifetime": 1.4}, 1.2], ["flownium", "thruster charge shot", "res://scripts/flownium_charge_shot.gd", {"power": 0.5}, 1.2]]

# One shot comes at him; he answers with an attack timed to meet it. Returns [cuts, damage he took, saw a shot, it outlived the attack].
func meet_shot(a, b, side: int, fire: Callable, gap := 5.5) -> Array:
	await place(a, b, gap, 1)
	await to_side(a, side)
	await move_to(a, b.global_position.x - gap, 1)
	var cuts_before: int = a.cuts
	await fire.call()
	var shot = null; var last_x := 0.0; var pressed := -1; var outlived := false; var seen := false
	var debug: bool = "@debug" in OS.get_cmdline_user_args(); var gone_said := false; var last_ahead := 0.0; var last_up := 0.0
	for i in 330:
		await ticks(1)
		if not seen:
			var mine: Array = own_shots(b)
			if mine.is_empty(): continue
			shot = mine[0]; last_x = shot.global_position.x; seen = true
			continue
		if not is_instance_valid(shot) or shot.is_queued_for_deletion() or not shot.visible:
			if debug and not gone_said:
				gone_said = true; print("SHOTDBG gone at tick %d, last seen %.2f m ahead, %.2f up, pressed %d, cuts %d, his damage %.1f" % [i, last_ahead, last_up, pressed, a.cuts - cuts_before, a.damage_percent])
			if pressed >= 0 and i - pressed > 40: break
			if pressed < 0: break
			continue
		var per_tick: float = maxf(0.0, last_x - shot.global_position.x); last_x = shot.global_position.x
		var ahead: float = shot.global_position.x - a.global_position.x
		var up: float = shot.global_position.y - a.global_position.y
		last_ahead = ahead; last_up = up
		if pressed < 0:
			var dir := 1; var lead := 10.0; var span := 2.3
			if up > 1.45: dir = KEY_W; lead = 10.0; span = 1.35
			elif up < 0.55: dir = KEY_S; lead = 12.0; span = 1.6
			if side == 0: span -= 0.7
			if ahead <= per_tick * lead + span:
				pressed = i
				if debug: print("SHOTDBG press at tick %d: shot %.2f m ahead, %.2f m up, %.3f m a tick" % [i, ahead, up, per_tick])
				key(dir_key(dir, 1), true); key(KEY_F, true)
		elif i == pressed + 3:
			key(KEY_F, false); key(KEY_D, false); key(KEY_W, false); key(KEY_S, false)
		if pressed >= 0 and i - pressed > 30: outlived = true
		if pressed >= 0 and i - pressed > 70: break
	key(KEY_F, false); key(KEY_D, false); key(KEY_W, false); key(KEY_S, false)
	var out := [a.cuts - cuts_before, a.damage_percent, seen, outlived, a.last_move]
	for p in own_shots(b): p.queue_free()
	await ticks(2)
	return out

func projectiles() -> void:
	var names := []
	var last := ""
	var a; var b
	var only: Array = Array(OS.get_cmdline_user_args()).filter(func(x): return not str(x).begins_with("@"))
	for row in KEY_SHOTS + MADE_SHOTS:
		if not only.is_empty() and not row[0] in only: continue
		if row[0] != last:
			await launch(ME, row[0]); last = row[0]
			a = arena.fighters[0]; b = arena.fighters[1]
		var label := "%s's %s" % [row[0], row[1]]
		var fire: Callable
		var keyed: bool = row[2] is int
		var gap: float = row[3] if keyed and row.size() > 3 else 5.5
		if keyed:
			var dir: int = KEY_LEFT if row[2] == 1 else row[2]
			fire = func():
				if dir: key(dir, true)
				key(KEY_PERIOD, true); await ticks(3); key(KEY_PERIOD, false)
				if dir: key(dir, false)
		else:
			fire = func():
				var shot = load(row[2]).new()
				shot.source = b; shot.direction = -1.0
				for k in row[3]: shot.set(k, row[3][k])
				arena.add_child(shot)
				shot.global_position = b.global_position + Vector3(-0.85, row[4], 0)
				await ticks(1)
		var cut: Array = await meet_shot(a, b, 1, fire, gap)
		check(cut[2] and cut[0] >= 1 and cut[1] == 0.0, "B-Side %s destroys %s: cuts %d, damage taken %.1f (%s)" % [cut[4], label, cut[0], cut[1], "fired with its owner's keys" if keyed else "made as its owner makes it"])
		var miss: Array = await meet_shot(a, b, 0, fire, gap)
		check(miss[2] and miss[0] == 0 and (miss[1] > 0.0 or miss[3]), "A-Side %s does not stop %s: cuts %d, damage taken %.1f, the shot lived on: %s" % [miss[4], label, miss[0], miss[1], miss[3]])
		names.append(label)
	print("SHOTS tested (%d): %s" % [names.size(), ", ".join(names)])

# ---------------- the rules of the flip, the record, Fast Forward, the recovery, the body ----------------
func rules() -> void:
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var gear = a.poses.gear
	await place(a, b, 6.0, 1); await ticks(30)
	var home: float = (gear.sword.transform.origin - gear.seat.origin).length()
	check(a.side == 0 and not gear.in_hand and home < 0.01 and gear.scabbard.visible and gear.sword.visible, "a stock starts on the A-Side with the ninjato sheathed on his back (%.3f m from its seat)" % home)
	await flip(a); await ticks(20)
	var held: float = (a.skeleton.global_transform * gear.sword.transform.origin).distance_to(a.bone_at("RightHand"))
	check(a.side == 1 and gear.in_hand and held < 0.16 and gear.scabbard.visible, "down + G: B-Side, the ninjato in his hand (%.2f m from the wrist), the empty scabbard still on his back" % held)
	await flip(a); await ticks(20)
	check(a.side == 0 and not gear.in_hand, "down + G again: back on the A-Side, the blade home")
	# the commit point: a hit just before it leaves him where he was, a hit just after it has turned him over
	if not reach.has("CROSSFADE"):
		await place(a, b, 6.0, 1); reach["CROSSFADE"] = await reach_of(a, b, 0)
		await place(a, b, 6.0, 1); await flip(a); reach["SCRATCH"] = await reach_of(a, b, 0)
	var between: float = (float(reach["CROSSFADE"]) + float(reach["SCRATCH"])) * 0.5
	for row in [[DRAW, 0, a.kit.flip.draw], [SHEATH, 1, a.kit.flip.sheath]]:
		for when in ["before", "after"]:
			await place(a, b, 6.0, 1)
			await to_side(a, row[1])
			key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false)
			var commit := float(row[2].commit)
			for i in 40:
				if when == "before" and a.move_clock >= commit - 0.02: break
				if when == "after" and a.flipped: break
				await ticks(1)
			var clock: float = a.move_clock; var doing: String = a.move_name
			a.hit_source = b; a.receive_contact_hit(6.0, Vector3(-1, 0.3, 0), 3.0, a.global_position + Vector3(0, 0.8, 0), "body")
			await ticks(4)
			var in_hand: bool = gear.in_hand; var stopped: bool = a.move_name == ""
			await idle(a); await ticks(6)
			var want: int = row[1] if when == "before" else 1 - int(row[1])
			await move_to(a, -3.0, 1); await fresh(a, b, between)
			var got: Array = await strike(a, b, 0)
			unpin(b)
			check(doing == row[0] and stopped and a.side == want and in_hand == (want == 1) and a.last_move == ["CROSSFADE", "SCRATCH"][want] and (got[1] > 0) == (want == 1),
				"%s hit %.3f s in (%s its commit point at %.2f s): side %s, sword %s, the next F is %s and %s at %.2f m" % [row[0], clock, when, commit, "AB"[a.side], "in his hand" if in_hand else "on his back", a.last_move, "hits" if got[1] > 0 else "misses", between])
	# what the side survives
	await place(a, b, 6.0, 1); await flip(a)
	a.hit_source = b; a.receive_contact_hit(4.0, Vector3(-1, 0.2, 0), 2.0, a.global_position + Vector3(0, 0.8, 0), "body")
	await ticks(6)
	var flinch_hand: bool = gear.in_hand
	await idle(a)
	check(a.side == 1 and flinch_hand and gear.in_hand and a.damage_percent > 0, "the B-Side survives a light hit")
	await move_to(a, -2.0, 1)
	a.damage_percent = 70.0
	a.hit_source = b; a.receive_contact_hit(14.0, Vector3(0.25, 1.0, 0), 9.0, a.global_position + Vector3(0, 0.8, 0), "body")
	var top := 0.0; var always := true; var tumbled := false
	for i in 400:
		await ticks(1)
		top = maxf(top, a.global_position.y); always = always and gear.in_hand
		tumbled = tumbled or (a.tumble != null and a.tumble.active)
		if i > 20 and a.is_grounded() and a.hitstun <= 0.0: break
	await idle(a)
	check(a.side == 1 and always and top > 1.5 and tumbled, "the B-Side survives a launch: thrown %.1f m up (tumbled: %s), the sword in his hand the whole way: %s" % [top, tumbled, always])
	var grab = a.ledge_grab; var lip = null
	for l in grab.ledges():
		if l.side == 1: lip = l
	var spot: Vector3 = grab.hang_spot(lip.edge, lip.side)
	a.global_position = Vector3(lip.side * 0.5 + spot.x, spot.y + 0.9, 0); a.velocity = Vector3.ZERO
	for i in 160:
		if grab.phase == "hang": break
		await ticks(1)
	await ticks(14)
	var hung: bool = grab.phase == "hang"; var hang_hand: bool = gear.in_hand
	key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); key(KEY_A, true)      # jump off the ledge and back onto the stage
	for i in 240:
		await ticks(1)
		if a.is_grounded() and a.global_position.x < lip.edge.x - 1.0: break
	key(KEY_A, false); await idle(a); await ticks(10)
	var back_on: bool = a.is_grounded() and grab.phase != "hang"
	await move_to(a, -3.0, 1); await fresh(a, b, 1.3)
	var after_ledge: Array = await strike(a, b, 0)
	unpin(b)
	check(hung and hang_hand and back_on and a.side == 1 and a.last_move == "SCRATCH" and after_ledge[1] > 0, "the B-Side survives a ledge grab (hanging: %s), and the next F is %s" % [hung, a.last_move])
	a.lose_stock(); await ticks(3)
	check(a.side == 0 and not gear.in_hand, "a new stock starts on the A-Side again")
	a.reset_fighter(Vector3(-3, 0, 0), true); await ticks(10)

	# flipping over and over is worse than attacking
	var flips := [0.0, 0]
	await place(a, b, 6.0, 1)
	for i in 10:
		await move_to(a, -3.0, 1); await fresh(a, b, 1.2)
		var got: Array = await strike(a, b, KEY_S, true, 60)
		flips[0] += got[1]; flips[1] += got[3]
		await idle(a)
	unpin(b)
	var loops := {}
	for row in [["CROSSFADE", 0, 1.05], ["SCRATCH", 1, 1.45]]:
		await place(a, b, 6.0, 1); await to_side(a, row[1])
		var sum := [0.0, 0]
		for i in 10:
			await move_to(a, -3.0, 1); await fresh(a, b, row[2])
			var got: Array = await strike(a, b, 0, false, 50)
			sum[0] += got[1]; sum[1] += got[3]
			await idle(a)
		unpin(b)
		loops[row[0]] = sum
	var n: Dictionary = a.kit.normals; var f: Dictionary = a.kit.flip
	var draw_open := float(f.draw.duration) - float(f.draw.hits[-1][1]); var sheath_open := float(f.sheath.duration) - float(f.sheath.hits[-1][1])
	var worst_b := 0.0; var least_b := 99.0; var worst_a := 0.0; var least_a := 99.0
	for move in ["SCRATCH", "LONG PLAY", "HIGH CUT", "LOW END", "CUT THE TRACK"]:
		worst_b = maxf(worst_b, open_after(a, move)); var total := 0.0
		for h in n[move].hits: total += float(h[2])
		least_b = minf(least_b, total)
	for move in ["CROSSFADE", "BOOGIE SHOE", "FEVER POINT", "FLOOR SPLIT", "KNEE SLIDE"]:
		worst_a = maxf(worst_a, open_after(a, move)); var total := 0.0
		for h in n[move].hits: total += float(h[2])
		least_a = minf(least_a, total)
	var rate_flip: float = flips[0] / (flips[1] * DT); var rate_a: float = loops["CROSSFADE"][0] / (loops["CROSSFADE"][1] * DT); var rate_b: float = loops["SCRATCH"][0] / (loops["SCRATCH"][1] * DT)
	print("INFO ten flips in a row: %.0f damage in %.2f s (%.1f a second). Ten Crossfades: %.0f in %.2f s (%.1f a second). Ten Scratches: %.0f in %.2f s (%.1f a second)." % [flips[0], flips[1] * DT, rate_flip, loops["CROSSFADE"][0], loops["CROSSFADE"][1] * DT, rate_a, loops["SCRATCH"][0], loops["SCRATCH"][1] * DT, rate_b])
	print("INFO the draw cut does %.0f and leaves him open %.2f s after its last hit frame (B-Side cuts: at least %.0f damage, at most %.2f s open); the sheathing kick does %.0f and leaves him open %.2f s (A-Side attacks: at least %.0f, at most %.2f s)" % [float(f.draw.hits[0][2]), draw_open, least_b, worst_b, float(f.sheath.hits[0][2]), sheath_open, least_a, worst_a])
	check(near(flips[0], 55.0) and rate_flip < rate_a * 0.7 and rate_flip < rate_b * 0.7, "ten flips in a row do %.0f damage in %.2f s: %.1f a second against %.1f for Crossfade and %.1f for Scratch" % [flips[0], flips[1] * DT, rate_flip, rate_a, rate_b])
	check(float(f.draw.hits[0][2]) < least_b and draw_open > worst_b and float(f.sheath.hits[0][2]) < least_a and sheath_open > worst_a, "each flip does less damage and leaves him open longer than any ground attack of the side it turns to (draw %.2f s open, sheath %.2f s)" % [draw_open, sheath_open])

	# the record: its range, and only one at a time
	await place(a, b, 6.0, 1); await move_to(a, -6.0, 1)
	b.set_physics_process(false); b.global_position = Vector3(0, 9, 0)
	await special_key(0)
	var from_x: float = a.global_position.x; var far := 0.0; var most := 0; var second := ""; var in_hand_seen := false
	for i in 70:
		await ticks(1)
		var mine: Array = own_shots(a)
		most = maxi(most, mine.size())
		in_hand_seen = in_hand_seen or gear.disc.visible
		for p in mine: far = maxf(far, p.global_position.x - from_x)
		if i == 28:
			await special_key(0); second = a.move_name
	check(far > 7.6 and far < 8.6 and most == 1 and second == "" and in_hand_seen and own_shots(a).is_empty() and not gear.disc.visible, "the record flies %.2f m and is gone; a second G while it is out does nothing (%d on screen at most)" % [far, most])
	await special_key(0); await ticks(12)
	check(own_shots(a).size() == 1, "once it is gone he can throw another")
	await ticks(60); unpin(b)
	for row in [[7.2, true], [9.4, false]]:
		await place(a, b, 6.0, 1); await fresh(a, b, row[0])
		await special_key(0); await ticks(60); unpin(b)
		check((b.damage_percent > 0) == row[1], "the record %s at %.1f m (dmg %.1f)" % ["hits" if row[1] else "falls short", row[0], b.damage_percent])

	# Fast Forward
	await place(a, b, 6.0, 1); await move_to(a, -6.0, 1)
	b.set_physics_process(false); b.global_position = Vector3(0, 9, 0)
	var start: float = a.global_position.x
	var lengths := [0.0, 0.0]
	await special_key(KEY_D)
	for i in 80:
		await ticks(1)
		if a.move_name == "Fast Forward": lengths[0] = a.move_length
	var flat: float = a.global_position.x - start
	unpin(b)
	await place(a, b, 2.6, 1)
	await special_key(KEY_D)
	for i in 80:
		await ticks(1)
		if a.move_name == "Fast Forward": lengths[1] = a.move_length
	check(flat > 3.6 and flat < 5.6 and near(b.damage_percent, 9.0) and lengths[0] - lengths[1] > 0.15, "Fast Forward carries him %.2f m on flat ground; the move lasts %.2f s on a miss and %.2f s when the kick lands" % [flat, lengths[0], lengths[1]])
	# a running start, pressed on the very lip
	await place(a, b, 6.0, -1)
	await move_to(a, lip.edge.x - 3.5, 1)
	key(KEY_D, true)
	var run_low := 0.0; var run_far := -99.0; var pressed_at := -99.0
	for i in 200:
		await ticks(1); run_low = minf(run_low, a.global_position.y); run_far = maxf(run_far, a.global_position.x)
		if pressed_at < -90.0 and a.global_position.x >= lip.edge.x - 0.3:
			pressed_at = a.global_position.x
			key(KEY_G, true)
		elif pressed_at > -90.0 and i % 4 == 0: key(KEY_G, false); key(KEY_D, false)
	key(KEY_G, false); key(KEY_D, false)
	check(pressed_at > -90.0 and a.last_move == "Fast Forward" and a.is_grounded() and run_low > -0.1 and run_far <= lip.edge.x + 0.3 and a.stocks == 3, "Fast Forward pressed at a full run %.2f m from the lip: furthest %.2f m past it, lowest %.2f, still on the stage (last move %s)" % [lip.edge.x - pressed_at, run_far - lip.edge.x, run_low, a.last_move])
	for back_off in [1.0, 3.0]:
		await place(a, b, 6.0, -1)      # the opponent out of the way behind him
		await move_to(a, lip.edge.x - back_off, 1)
		await special_key(KEY_D)
		var lowest := 0.0; var furthest := -99.0
		for i in 150:
			await ticks(1); lowest = minf(lowest, a.global_position.y); furthest = maxf(furthest, a.global_position.x)
		check(a.is_grounded() and lowest > -0.1 and furthest <= lip.edge.x + 0.05 and a.stocks == 3, "Fast Forward from %.1f m inside the ledge stops at the edge: furthest %.2f m short of it, still on the stage" % [back_off, lip.edge.x - furthest])
	await place(a, b, 6.0, -1); await move_to(a, -6.0, 1); a.global_position.y = 7.0; a.velocity = Vector3.ZERO; await ticks(2)
	start = a.global_position.x
	await special_key(KEY_D); await ticks(44)
	var flown: float = a.global_position.x - start; var airborne: bool = not a.is_grounded(); var spent: bool = a.ff_spent
	var x_then: float = a.global_position.x
	await special_key(KEY_D); await ticks(6)
	check(airborne and flown > 3.0 and spent and a.move_name == "" and a.global_position.x - x_then < 1.2, "in the air Fast Forward carries him %.2f m, once per airtime" % flown)
	await idle(a)
	await special_key(KEY_D); await ticks(4)
	check(a.move_name == "Fast Forward", "and it is back after landing")
	await idle(a)

	# 45 RPM: the same rise on both sides, once per airtime
	var rises := [0.0, 0.0]
	for side in [0, 1]:
		await place(a, b, 6.0, -1); await to_side(a, side); await move_to(a, 0.0, 1)
		var low: float = a.global_position.y; var peak := low
		await special_key(KEY_W)
		for i in 70:
			await ticks(1); peak = maxf(peak, a.global_position.y)
		rises[side] = peak - low
		await idle(a)
	check(rises[0] > 2.6 and rises[0] < 5.2 and absf(rises[0] - rises[1]) < 0.02, "45 RPM rises %.2f m on the A-Side and %.2f m on the B-Side" % [rises[0], rises[1]])
	await place(a, b, 6.0, -1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(44)
	var was_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(was_move == "" and a.move_name == "" and a.recovery_spent, "one 45 RPM per airtime")
	await idle(a)

	# the body: the crouch on each side, a hit ends his move, cleanup
	for side in [0, 1]:
		await place(a, b, 6.0, 1); await to_side(a, side); await ticks(30)
		var stand_head: float = a.bone_at("Head").y - a.global_position.y
		key(KEY_S, true); await ticks(40)
		var duck_head: float = a.bone_at("Head").y - a.global_position.y
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(50)
		var after_head: float = a.bone_at("Head").y - a.global_position.y
		key(KEY_S, false); await ticks(30)
		check(duck_head < stand_head - 0.35 and after_head < stand_head - 0.35 and a.last_move == ["FLOOR SPLIT", "LOW END"][side], "%s-Side crouch: head from %.2f to %.2f m, and he stays down (%.2f) after %s with down held" % ["AB"[side], stand_head, duck_head, after_head, a.last_move])
	await place(a, b, 1.05, 1)
	key(KEY_F, true); key(KEY_D, true); await ticks(2); key(KEY_F, false); key(KEY_D, false)
	a.hit_source = b; a.receive_contact_hit(6.0, Vector3(-1, 0.3, 0), 3.0, a.global_position + Vector3(0, 0.8, 0), "body"); await ticks(14)
	check(a.move_name == "" and b.damage_percent == 0, "a hit interrupts his attack")
	await place(a, b, 5.0, 1); await ticks(120)
	check(a.fx.active_count() == 0 and own_shots(a).is_empty() and not gear.disc.visible and a.passing.is_empty() and not b in a.get_collision_exceptions(), "effects and props clean themselves up: %d effects, %d shots" % [a.fx.active_count(), own_shots(a).size()])

# ---------------- the CPU ----------------
func cpu() -> void:
	await launch(ME, "teknium", "bot")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	var used := [{}, {}]; var dealt := 0.0; var was := 0.0; var turns := 0; var doing := ""; var on_b := 0
	for i in 3600:
		await ticks(1)
		if a.move_name != "": used[a.side][a.move_name] = true
		dealt += maxf(0.0, b.damage_percent - was); was = b.damage_percent
		if a.move_name != doing and a.move_name in [DRAW, SHEATH]: turns += 1
		doing = a.move_name; on_b += a.side
		if b.damage_percent > 60 or i % 900 == 899:
			b.reset_fighter(Vector3(1, 0, 0), true); was = 0.0
			if a.global_position.y < -2.0 or a.stocks < 3: a.reset_fighter(Vector3(-3, 0, 0), true)
	print("INFO CPU, one minute against a still Teknium: %.0f damage, flipped %d time(s), %.0f s of it on the B-Side. A-Side moves: %s. B-Side moves: %s" % [dealt, turns, on_b * DT, used[0].keys(), used[1].keys()])
	check(dealt > 10, "CPU lands hits: %.1f damage, and it flipped %d time(s)" % [dealt, turns])
