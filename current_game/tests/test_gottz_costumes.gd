extends "res://tests/newcomer_kit_base.gd"
# GottZ's two costumes must play the same. The same real key presses are made in separate matches on costume 01
# (Street Rider), on costume 02 (the earlier outfit) and on 01 again as a control. Every tick it records where both
# fighters are, how fast they move, their damage, his move and X marks, and every bone of his skeleton. The records
# of the three runs are then compared tick by tick. A reach sweep (does it hit at this distance?) is compared too.
const TEST_COSTUMES := ["01", "02", "01"]
var costume := "01"
var book := {}          # run -> tag -> {"frames", "moves", "hit", "damage"}
var order := []

func launch(who: String, foe: String, kind := "human") -> void:
	var config = load("res://scripts/match_config.gd")
	if arena: arena.free()
	arena = load("res://scenes/main.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	var slots = config.default_slots()
	slots[0].character = who; slots[0].kind = kind; slots[0].costume = costume
	slots[1].character = foe; slots[1].kind = "human"; slots[1].costume = config.default_costume(foe)
	slots[2].kind = "empty"; slots[3].kind = "empty"
	if not arena.start_match(slots, false):
		check(false, "match starts: %s vs %s" % [who, foe]); quit(1); return
	arena._cancel_ready()
	await ticks(8)
	for f in arena.fighters: f.controls_enabled = true

func snap(a, b) -> PackedFloat32Array:
	var out := PackedFloat32Array([a.global_position.x, a.global_position.y, b.global_position.x, b.global_position.y, a.velocity.x, a.velocity.y, b.velocity.x, b.velocity.y,
		a.damage_percent, b.damage_percent, float(a.marks), a.hitstun, b.hitstun, a.facing])
	for i in a.skeleton.get_bone_count():
		var t: Transform3D = a.skeleton.get_bone_global_pose(i)
		out.append_array(PackedFloat32Array([t.origin.x, t.origin.y, t.origin.z, t.basis.x.x, t.basis.x.y, t.basis.y.y, t.basis.y.z, t.basis.z.z]))
	return out

# Both fighters exactly where the play starts, clocks at zero, the same random numbers.
func stage(a, b, gap: float, face: int, height := 0.0) -> void:
	await place(a, b, gap, face, height)
	a.marks = 0; a.damage_percent = 0.0; b.damage_percent = 0.0
	if height == 0.0: await ticks(30)
	a.global_position = Vector3(-face * gap, height if height > 0 else a.global_position.y, 0); b.global_position = Vector3(0, b.global_position.y, 0)
	a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO
	a.frame_clock = 0.0; a.poses.stride = 0.0
	seed(20261231)

func watch(run: int, tag: String, a, b, n: int) -> void:
	var frames := []; var moves := []; var hit := -1; var start: float = b.damage_percent
	for i in n:
		await ticks(1)
		frames.append(snap(a, b)); moves.append(a.move_name)
		if hit < 0 and b.damage_percent > start: hit = i
	book[run][tag] = {"frames": frames, "moves": moves, "hit": hit, "damage": b.damage_percent - start}
	if run == 0: order.append(tag)

func one_run(run: int) -> void:
	costume = TEST_COSTUMES[run]; book[run] = {}
	await launch("gottz", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for face in [1, -1]:
		var side := "right" if face == 1 else "left"
		for row in [["SWAT", 0, 1.12, 0.0, 40], ["STIFF ARM", 1, 1.12, 0.0, 45], ["TIME CHECK", KEY_W, 1.12, 0.0, 50], ["DOORSTOP", KEY_S, 1.12, 0.0, 45],
				["CANNONBALL", 0, 1.12, 0.8, 55], ["BOTH BOOTS", 1, 1.12, 0.6, 55], ["DEAD WEIGHT", KEY_S, 0.12, 3.0, 75]]:
			await stage(a, b, row[2], face, row[3])
			hit(fwd(face) if row[1] == 1 else row[1])
			await watch(run, "%s %s" % [row[0], side], a, b, row[4])
		await stage(a, b, -1.12, face, 0.7)
		hit(back(face), 14)
		await watch(run, "TRUST FALL %s" % side, a, b, 50)
		await stage(a, b, 1.12, face)
		press_string()
		await watch(run, "Swat, Forearm, Dome %s" % side, a, b, 90)
		# running attack
		await stage(a, b, 5.0, face)
		run_boot(a, b, face)
		await watch(run, "BIG BOOT %s" % side, a, b, 110)
		# up air, with the target held overhead
		await stage(a, b, 6.0, face); b.set_physics_process(false)
		a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1 * face, 4.9, 0); await ticks(2)
		header(a, b)
		await watch(run, "HEADER %s" % side, a, b, 45)
		b.set_physics_process(true)
		# specials
		for row in [["Haymaker tapped", 0, 3, 0, 1.2, 65], ["Haymaker full", 0, 70, 0, 1.2, 130], ["Haymaker full with three X", 0, 70, 3, 1.2, 130], ["Shoulder Check", 1, 3, 0, 1.8, 50], ["Rising Knee", KEY_W, 3, 0, 1.12, 90]]:
			await stage(a, b, row[4], face); a.marks = row[3]
			special_key(fwd(face) if row[1] == 1 else row[1], row[2])
			await watch(run, "%s %s" % [row[0], side], a, b, row[5])
		# Brace takes a hit, then one hit outside it
		await stage(a, b, 4.0, face)
		brace_and_hits(a, face)
		await watch(run, "Brace soaks a hit %s" % side, a, b, 110)
		# launched hard enough to tumble
		await stage(a, b, 4.0, face)
		a.hit_source = b; a.damage_percent = 65.0
		a.receive_contact_hit(15.0, Vector3(-face * 0.25, 1, 0), 5.5, a.global_position + Vector3(0, 1.0, 0), "body")
		await watch(run, "launched %s" % side, a, b, 120)
		# the taunt
		await stage(a, b, 4.0, face)
		key(KEY_E, true); await ticks(2); key(KEY_E, false)
		await watch(run, "taunt %s" % side, a, b, 175)
		# two jumps
		await stage(a, b, 4.0, face)
		jumps()
		await watch(run, "jump and mid-air jump %s" % side, a, b, 90)
	# reach: the same distances, hit or miss
	for row in [["SWAT", "F", 0], ["STIFF ARM", "F", 1], ["TIME CHECK", "F", KEY_W], ["DOORSTOP", "F", KEY_S], ["Haymaker", "G", 0], ["Shoulder Check", "G", 1]]:
		for step in 12:
			var gap := 1.1 + 0.2 * step
			await stage(a, b, gap, 1)
			if row[1] == "F": hit(KEY_D if row[2] == 1 else row[2])
			else: special_key(KEY_D if row[2] == 1 else row[2])
			await watch(run, "reach %s %.1f" % [row[0], gap], a, b, 60)

func press_string() -> void:
	for i in 3:
		await hit(0, 2); await ticks(9)
func run_boot(a, b, face: int) -> void:
	key(fwd(face), true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.1: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false)
func header(a, b) -> void:
	key(KEY_W, true); key(KEY_F, true)
	for i in 30:
		if i == 3: key(KEY_W, false); key(KEY_F, false)
		b.global_position = a.global_position + Vector3(0.1 * a.facing, 1.9, 0); await ticks(1)
func brace_and_hits(a, face: int) -> void:
	key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false)
	await ticks(5)
	a.receive_hit(10, Vector3(-face, 0.4, 0), 6.0)
	await ticks(60)
	a.receive_hit(8, Vector3(-face, 0.4, 0), 5.0)
func jumps() -> void:
	key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(22)
	key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false)

const THEIRS := [2, 3, 6, 7]      # the opponent's position and speed; everything else in a record is GottZ's own or a result
# Largest difference between two records: [GottZ's own state and the results, the opponent's position and speed]
func worst(x: Dictionary, y: Dictionary) -> Vector2:
	var out := Vector2.ZERO
	for i in x.frames.size():
		var p: PackedFloat32Array = x.frames[i]; var q: PackedFloat32Array = y.frames[i]
		for k in p.size():
			if k in THEIRS: out.y = maxf(out.y, absf(p[k] - q[k]))
			else: out.x = maxf(out.x, absf(p[k] - q[k]))
	return out

func run() -> void:
	for r in TEST_COSTUMES.size(): await one_run(r)
	var reach := {}; var own := 0.0; var theirs := 0.0; var theirs_at := ""
	for tag in order:
		var one: Dictionary = book[0][tag]; var two: Dictionary = book[1][tag]; var again: Dictionary = book[2][tag]
		var d := worst(one, two); var noise := worst(one, again)
		own = maxf(own, d.x)
		if d.y > theirs: theirs = d.y; theirs_at = tag
		# GottZ himself and every result must be exactly equal. The opponent may land within a centimetre of the same place.
		var same: bool = one.moves == two.moves and one.hit == two.hit and one.damage == two.damage and d.x == 0.0 and d.y < 0.01
		if tag.begins_with("reach "):
			var name: String = tag.trim_prefix("reach ").rsplit(" ", true, 1)[0]; var gap := float(tag.rsplit(" ", true, 1)[1])
			if not reach.has(name): reach[name] = {"same": true, "far": [0.0, 0.0], "n": 0}
			reach[name].same = reach[name].same and same; reach[name].n += 1
			if one.damage > 0: reach[name].far[0] = gap
			if two.damage > 0: reach[name].far[1] = gap
			if not same: print("  differs: %s  01 dmg %.1f hit tick %d, 02 dmg %.1f hit tick %d, his own state differs by %s, the opponent by %s" % [tag, one.damage, one.hit, two.damage, two.hit, d.x, d.y])
			continue
		check(same, "%s: costumes 01 and 02 give the same %d ticks. His position, speed, damage, X marks and all 22 bones differ by %s, the opponent's position and speed by %s (two runs of 01: %s, %s). Hit on tick %d for %.1f" % [tag, one.frames.size(), d.x, d.y, noise.x, noise.y, one.hit, one.damage])
	for name in reach:
		check(reach[name].same and reach[name].far[0] == reach[name].far[1], "reach of %s: same hit or miss, damage and hit tick at all %d distances from 1.1 to 3.3 m; farthest hit %.1f m on 01, %.1f m on 02" % [name, reach[name].n, reach[name].far[0], reach[name].far[1]])
	check(own == 0.0, "over all %d plays GottZ's own state is identical on both costumes to the last bit (largest difference %s)" % [order.size(), own])
	print("INFO the opponent's position differs by at most %.5f m, in '%s'" % [theirs, theirs_at])
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("GOTTZ_COSTUMES_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
