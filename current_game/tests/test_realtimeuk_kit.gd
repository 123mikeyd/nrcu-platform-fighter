extends "res://tests/newcomer_kit_base.gd"
# RealtimeUK plays Fleety's ground kit and specials (fleet/runner.gd, fleet/kit.json) on his own body.
# His five air attacks are his own (newcomers/realtimeuk/airs.json); tests/test_fleety_airs.gd covers both men's.
# 1. every move by real keys, both facings   2. the same inputs at the same distances on Fleety and on RealtimeUK:
# move, damage, the tick the hit lands and the path of the striking limb must be equal   3. reach: a distance sweep
# on both   4. every playable opponent   5. specials, Last Cent, recovery limit, cleanup, CPU play.
# godot --headless --fixed-fps 60 --path . -s res://tests/test_realtimeuk_kit.gd [-- quick]
const KIT_MOVES := ["Business Casual", "Double Kick", "Low Kick", "Spinning Back Kick", "Executive Decision", "Promotion", "Budget Cuts", "Late for Work",
	"Loose Change", "Overdraft", "Corporate Ladder", "Insufficient Funds"]
const HIS_AIRS := {"Pardon Me": 0, "Mind the Gap": 1, "After You": -1, "Changing of the Guard": KEY_W, "Queue Jump": KEY_S}
# label: [button, direction (0 none, 1 toward, -1 away, or a key), start height, preparation, gap that hits]
const PLAYS := {
	"Business Casual": [KEY_F, 0, 0.0, "", 1.05],
	"Double Kick": [KEY_F, 0, 0.0, "second", 1.05],
	"Low Kick": [KEY_F, 0, 0.0, "second low", 1.05],
	"Spinning Back Kick": [KEY_F, 0, 0.0, "third", 1.05],
	"Executive Decision": [KEY_F, 1, 0.0, "", 1.05],
	"Promotion": [KEY_F, KEY_W, 0.0, "", 1.05],
	"Budget Cuts": [KEY_F, KEY_S, 0.0, "", 1.05],
	"Late for Work": [KEY_F, 1, 0.0, "run", 2.4],      # runs in from 7 m and presses F this far away
	"Loose Change": [KEY_G, 0, 0.0, "", 1.0],
	"Overdraft": [KEY_G, 1, 0.0, "", 1.6],
	"Corporate Ladder": [KEY_G, KEY_W, 0.0, "", 1.0],
	"Insufficient Funds": [KEY_G, KEY_S, 0.0, "counter", 1.1],
}
func dir_key(d: int, face: int) -> int:
	return fwd(face) if d == 1 else back(face) if d == -1 else d
# Plays one move with real keys and returns [last_move, damage, tick of first damage, limb path, where he ends up].
func play(a, b, label: String, face: int, gap: float) -> Array:
	var p: Array = PLAYS[label]
	var prep: String = p[3]
	var from: float = 7.0 if prep == "run" else gap
	await place(a, b, from, face, p[2])
	# The same start to the last digit on both men: where they settle after place() varies by a millimetre from
	# match to match, and so does the idle sway. Neither belongs to the fighter.
	await ticks(3)
	a.global_position = Vector3(-face * from, p[2] if p[2] > 0.0 else 0.001, 0); b.global_position = Vector3(0, 0.001, 0)
	a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO; a.facing = face; b.facing = -face
	await ticks(1)
	a.clock = 0.0; a.stride = 0.0
	if prep == "run":
		key(fwd(face), true)
		for i in 90:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) <= gap: break
	if prep == "third": a.last_cent = true
	var d: int = dir_key(p[1], face)
	if d: key(d, true)
	key(p[0], true)
	var path := PackedVector3Array(); var hit_tick := -1; var name := ""; var rows := []
	for t in 70:
		await ticks(1)
		rows.append("t%d a=%.5f,%.5f v=%.4f,%.4f b=%.5f,%.5f bv=%.4f,%.4f dmg=%.1f mv=%s %.3f step=%d stun=%.3f" % [t, a.global_position.x, a.global_position.y, a.velocity.x, a.velocity.y, b.global_position.x, b.global_position.y, b.velocity.x, b.velocity.y, b.damage_percent, a.move_name, a.move_clock, a.combo_step, b.hitstun])
		if t == 2:
			key(p[0], false)
			if d: key(d, false)
			name = a.last_move
		if prep == "run" and t == 3: key(fwd(face), false)
		if prep in ["second", "third"] and t == 8: key(KEY_F, true)
		if prep == "second low" and t == 8: key(KEY_S, true); key(KEY_F, true)
		if prep != "" and t == 11: key(KEY_F, false); key(KEY_S, false)
		if prep == "third" and t == 32: key(KEY_F, true)
		if prep == "third" and t == 35: key(KEY_F, false)
		if prep == "counter" and t == 1: key(KEY_COMMA, true)     # the opponent's ordinary attack, by its own key
		if prep == "counter" and t == 3: key(KEY_COMMA, false)
		if hit_tick < 0 and b.damage_percent > 0: hit_tick = t
		if a.move_name != "" and a.kit.has(a.move_name):
			var data: Dictionary = a.strike_data(); var window: Array = data.get("second", data.active) if a.double_second_started else data.active
			if a.move_clock >= float(window[0]) - 0.035 and a.move_clock <= float(window[1]) + 0.001:
				path.append(a._limb_at(str(data.limb)))
	if prep in ["second", "second low", "third"]: name = "%s step %d" % [a.last_move, a.combo_step]
	return [name, b.damage_percent, hit_tick, path, a.global_position, a.damage_percent, rows]
func same_path(x: PackedVector3Array, y: PackedVector3Array) -> float:
	if x.size() != y.size(): return 99.0
	var worst := 0.0
	for i in x.size(): worst = maxf(worst, x[i].distance_to(y[i]))
	return worst
func gaps_for(label: String) -> Array:
	var out := []
	if label == "Late for Work":
		for i in 12: out.append(1.2 + 0.3 * i)
	else:
		for i in 16: out.append(0.5 + 0.2 * i)
	return out
func run() -> void:
	var quick: bool = "quick" in OS.get_cmdline_user_args()
	var book := {}      # fighter -> label -> results
	# ---- 1-3: routes, equality with Fleety, reach sweep (against Teknium, both facings)
	for who in ["fleety", "realtimeuk", "fleety again"]:     # the second Fleety run shows how exactly the test repeats itself
		await launch(who.trim_suffix(" again"), "teknium")
		var a = arena.fighters[0]; var b = arena.fighters[1]
		book[who] = {"kit": a.kit.duplicate(true)}
		var cap: CollisionShape3D = a._body_capsule(a)
		book[who]["body"] = [cap.shape.radius, cap.shape.height, cap.position, a.ground_speed_multiplier(), a.get_hurtbox_shapes().size()]
		if who == "realtimeuk":
			check(a.get_script().resource_path == "res://newcomers/realtimeuk/fighter.gd" and a.character_id == "realtimeuk", "RealtimeUK runs his own script")
			check(a.sk.get_bone_count() == 24 and a.kit.size() == 17, "24-bone body, 12 shared moves and 5 air attacks of his own (%d bones, %d moves)" % [a.sk.get_bone_count(), a.kit.size()])
			var shared := 0
			for move in KIT_MOVES:
				if a.kit.has(move) and a.kit[move] == book["fleety"]["kit"][move]: shared += 1
			check(shared == KIT_MOVES.size(), "all %d ground moves and specials use Fleety's own numbers" % KIT_MOVES.size())
		for face in [1, -1]:
			for label in PLAYS:
				book[who]["%s %d" % [label, face]] = await play(a, b, label, face, PLAYS[label][4])
	# The reach sweep runs in matches of its own, in the same order for both men. What a move does at a given
	# distance depends a little on what was played just before it (Fleety against himself: a few centimetres of
	# limb path, and Budget Cuts missing at 1.05 m straight after a sweep), so the two men are only ever compared
	# on identical sequences, and the "control" checks below show a sequence repeats exactly.
	if not quick:
		for who in ["fleety", "realtimeuk"]:
			await launch(who, "teknium")
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for face in [1, -1]:
				for label in PLAYS:
					var sweep := []
					for gap in gaps_for(label):
						var r: Array = await play(a, b, label, face, gap)
						# Closer than the two bodies can stand, one is pushed up onto the other and the press comes out as
						# an air attack. The men's air attacks differ, so that distance is marked and not compared.
						sweep.append(r[1] if a.kit.has(a.last_move) and not a.kit[a.last_move].has("air") else -1.0)
					book[who]["%s %d sweep" % [label, face]] = sweep
	check(book["fleety"]["body"] == book["realtimeuk"]["body"], "same body capsule, hurtbox and ground speed as Fleety: radius %.3f height %.3f speed x%.2f" % [book["realtimeuk"]["body"][0], book["realtimeuk"]["body"][1], book["realtimeuk"]["body"][3]])
	for face in [1, -1]:
		for label in PLAYS:
			var f: Array = book["fleety"]["%s %d" % [label, face]]; var r: Array = book["realtimeuk"]["%s %d" % [label, face]]
			var want: String = label if not label in ["Double Kick", "Low Kick", "Spinning Back Kick"] else "Business Casual step %d" % (3 if label == "Spinning Back Kick" else 2)
			check(r[0] == want, "%s face %d: real keys route to %s" % [label, face, r[0]])
			check(r[1] > 0, "%s face %d connects at %.2f m (%.1f)" % [label, face, PLAYS[label][4], r[1]])
			var drift: float = same_path(f[3], r[3])
			for i in f[6].size():
				if f[6][i] != r[6][i]:
					print("TRACE first difference %s face %d\n  fleety     %s\n  realtimeuk %s\n  before     %s" % [label, face, f[6][i], r[6][i], f[6][maxi(i - 1, 0)]]); break
			check(r[0] == f[0] and is_equal_approx(r[1], f[1]) and r[2] == f[2] and drift < 0.0005 and r[4].distance_to(f[4]) < 0.0005 and is_equal_approx(r[5], f[5]),
				"%s face %d equals Fleety: damage %.1f/%.1f, hit tick %d/%d, %d limb samples differ by at most %.5f m, he ends %.5f m apart" % [label, face, r[1], f[1], r[2], f[2], r[3].size(), drift, r[4].distance_to(f[4])])
			var c: Array = book["fleety again"]["%s %d" % [label, face]]
			check(c[0] == f[0] and is_equal_approx(c[1], f[1]) and c[2] == f[2] and same_path(f[3], c[3]) < 0.0005, "control: %s face %d repeats on Fleety (limb path differs by %.5f m)" % [label, face, same_path(f[3], c[3])])
			if quick: continue
			var fs: Array = book["fleety"]["%s %d sweep" % [label, face]]; var rs: Array = book["realtimeuk"]["%s %d sweep" % [label, face]]
			var far := 0.0; var gaps: Array = gaps_for(label)
			for i in gaps.size():
				if rs[i] > 0: far = maxf(far, absf(gaps[i]))
			var aired := []
			for i in gaps.size():
				if fs[i] < 0 or rs[i] < 0: aired.append(gaps[i])
			check(fs == rs, "%s face %d reach sweep equals Fleety at %d distances, farthest hit %.1f m" % [label, face, gaps.size() - aired.size(), far] + ("" if fs == rs else " fleety=%s realtimeuk=%s" % [fs, rs]))
			if not aired.is_empty(): print("NOTE %s face %d: at %s m the bodies overlap and the press comes out as an air attack on both men; not compared" % [label, face, aired])
	# ---- 4: every playable opponent, both facings, every move: same result as Fleety
	var foes: Array = Array(preload("res://scripts/release_scope.gd").PLAYABLE)
	if quick: foes = ["doge_man", "witcheer"]
	for foe in foes:
		var got := {}
		for who in ["fleety", "realtimeuk"]:
			await launch(who, foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			got[who] = []
			for face in [1, -1]:
				for label in PLAYS:
					var r: Array = await play(a, b, label, face, PLAYS[label][4])
					got[who].append([r[0], snappedf(r[1], 0.01), r[2]])
		var misses := []; var differ := []; var i := 0
		for face in [1, -1]:
			for label in PLAYS:
				if got["realtimeuk"][i] != got["fleety"][i]: differ.append("%s face %d %s vs %s" % [label, face, got["realtimeuk"][i], got["fleety"][i]])
				if got["realtimeuk"][i][1] <= 0: misses.append("%s face %d" % [label, face])
				i += 1
		check(differ.is_empty(), "vs %s: all %d plays equal Fleety's%s" % [foe, i, "" if differ.is_empty() else " DIFFER " + str(differ)])
		if not misses.is_empty(): print("NOTE vs %s these miss for both men at the standard distance: %s" % [foe, misses])
	# ---- 5: the kit's rules on RealtimeUK
	await launch("realtimeuk", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	# his own air attacks, by real keys (a match of their own: the ground plays above follow the same sequence on both men)
	for move in HIS_AIRS:
		check(a.kit.has(move) and not book["fleety"]["kit"].has(move), "%s is his and not Fleety's" % move)
		for face in [1, -1]:
			await place(a, b, 6.0, face, 2.5); await ticks(2)
			await hit(dir_key(HIS_AIRS[move], face)); await ticks(2)
			check(a.last_move == move, "air %s face %d: real keys route to %s" % [move, face, a.last_move])
			await ticks(50)
	await place(a, b, 3.8, 1); await special_key(0); await ticks(30)
	check(a.last_move == "Loose Change" and b.damage_percent == 0, "Loose Change is a push kick, not a projectile")
	await place(a, b, 1.3, 1)
	key(KEY_F, true); await ticks(18); check(a.last_move == "Business Casual" and a.combo_step == 1, "held F is one elbow")
	key(KEY_F, false); await ticks(4); await hit(0, 2); await ticks(15); await hit(0, 2)
	check(a.combo_step == 2 and not a.last_cent, "without a Last Cent the string ends on the double kick")
	await ticks(25); check(b.damage_percent >= 12, "elbow and double kick connect (%.1f)" % b.damage_percent)
	# Last Cent: earned by running, kept by plain moves, spent once, shown by the coin
	await place(a, b, 10.0, 1); a.position.x = -5; b.position.x = 5
	check(not a.last_cent and not a.cent_tell.visible, "no coin to start with")
	key(KEY_D, true); await ticks(52); key(KEY_D, false)
	check(a.last_cent, "running earns the Last Cent"); await ticks(2); check(a.cent_tell.visible, "the coin shows by his shoulder")
	await special_key(0); await ticks(5); check(a.last_cent, "Loose Change keeps it"); await ticks(35)
	await special_key(KEY_D); check(a.last_move == "Overdraft", "side G dashes")
	await special_key(KEY_A); check(not a.last_cent and a.last_move == "Overdraft" and a.facing == -1, "reversing the dash spends it and turns him")
	await ticks(35); check(not a.last_cent and not a.cent_tell.visible, "not earned again without running; coin gone")
	await place(a, b, 10.0, 1); a.position.x = -5; b.position.x = 5
	key(KEY_D, true); await ticks(52); key(KEY_D, false)
	a.position.x = -1.3; a.velocity = Vector3.ZERO; b.position.x = 0; b.velocity = Vector3.ZERO; await ticks(5)
	await hit(0, 2); await ticks(15); await hit(0, 2); await ticks(15)
	check(a.last_cent and a.combo_step == 2, "elbow and double kick keep the optional cent")
	await hit(0, 2); await ticks(20); check(a.combo_step == 3 and not a.last_cent, "a third F spends it on the spinning back kick")
	await ticks(28); check(b.damage_percent >= 26, "all four strikes connect (%.1f)" % b.damage_percent)
	var rise := []
	for cent in [false, true]:
		await place(a, b, 6.0, 1); a.last_cent = cent; await ticks(2)
		var top := 0.0
		await special_key(KEY_W)
		for i in 60:
			await ticks(1); top = maxf(top, a.global_position.y)
		rise.append(top); check(not a.last_cent, "Corporate Ladder %s" % ("spends the cent" if cent else "needs no cent"))
	check(rise[1] > rise[0] + 0.3, "a Last Cent buys a higher Corporate Ladder: %.2f m against %.2f m" % [rise[1], rise[0]])
	# recovery limit
	await place(a, b, 6.0, 1); a.position.y = 1.5; a.velocity.y = -1; await ticks(2)
	await special_key(KEY_W); check(a.last_move == "Corporate Ladder" and a.velocity.y > 0, "air up G stops the fall and climbs")
	await ticks(35); check(not a.is_grounded(), "still airborne")
	a.attack_cooldown = 0; a.move_name = ""; a.last_move = ""
	await special_key(KEY_W); check(a.recovery_used and a.last_move == "", "only one Corporate Ladder per airtime")
	await ticks(90); check(a.is_grounded() and not a.recovery_used, "landing gives it back")
	var lip := 0.0
	for i in range(20, 130):
		var x := i * 0.1
		if arena.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 0.35, 0), Vector3(x, -0.6, 0))).is_empty(): lip = x - 0.1; break
	a.reset_fighter(Vector3(lip + 0.65, -0.32, 0), true); b.reset_fighter(Vector3.ZERO, true); a.facing = 1; a.velocity.y = -4; await ticks(2)
	key(KEY_A, true); await special_key(KEY_W); await ticks(75); key(KEY_A, false)
	check(a.is_grounded() and a.position.x < lip and a.stocks == 3, "Corporate Ladder brings him back from below the lip (x=%.2f)" % a.position.x)
	# Insufficient Funds
	await place(a, b, 1.1, 1); await special_key(KEY_S); await ticks(35)
	check(a.damage_percent == 0 and b.damage_percent == 0 and not a.last_cent, "an empty check does nothing and earns nothing")
	await place(a, b, 1.1, 1); await special_key(KEY_S, 2); key(KEY_COMMA, true); await ticks(2); key(KEY_COMMA, false); await ticks(12)
	check(a.damage_percent == 0 and a.last_cent and b.damage_percent > 0, "a timed check blocks Teknium's strike, kicks back (%.1f) and earns the cent" % b.damage_percent)
	# cleanup after being hit and after losing a stock
	await place(a, b, 1.1, 1); a.last_cent = true; await special_key(KEY_D); await ticks(4)
	a.receive_hit(6, Vector3(-1, 0.4, 0), 4); await ticks(3)
	check(a.move_name == "" and not a.ghost.visible and not a.cent_tell.visible, "a hit ends the move, hides the dust and the coin while he reels")
	await ticks(90); check(a.last_cent, "being hit does not take the cent")
	await special_key(KEY_D); await ticks(3)
	a._handle_blast_zone(); await ticks(3)     # what the blast zone does: lose a stock, begin the return
	print("NOTE at the instant a stock is lost the shared kit leaves the move running: move '%s', coin shown %s (this is fleet/runner.gd, so Fleety does the same)" % [a.move_name, a.cent_tell.visible])
	await ticks(60)
	check(a.stocks == 2 and a.move_name == "" and not a.ghost.visible and a.damage_percent == 0 and a.combo_window == 0 and a.counter_window == 0, "after a lost stock the move, dust and windows are over (move '%s')" % a.move_name)
	print("NOTE a saved Last Cent survives a lost stock on the shared kit: ", a.last_cent)
	await ticks(150); check(a.fx.active_count() == 0, "effects clean themselves up: %d" % a.fx.active_count())
	check(a.NAVY != a.CLOTH and a._cloth() == a.NAVY, "kick trails are his navy, not Fleety's green")
	for n in arena.find_children("*", "", true, false):
		if "card" in str(n.name).to_lower(): check(false, "no cards anywhere: found %s" % n.name)
	check(not ResourceLoader.exists("res://newcomers/realtimeuk/moves.json") and not ResourceLoader.exists("res://newcomers/realtimeuk/poses.gd"), "the card kit's files are gone")
	# Teknium's ordinary strike still reaches him
	await place(a, b, 1.1, 1); key(KEY_COMMA, true); await ticks(2); key(KEY_COMMA, false); await ticks(22)
	check(a.damage_percent > 0, "Teknium's ordinary F damages him")
	# idle: feet planted, habit hand on the lapel
	await place(a, b, 5, 1); await ticks(60)
	var drift := 0.0; var start: Vector3 = a._limb_at("LeftFoot"); var sink := 9.0; var apart := 0.0; var gap := 0.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a._limb_at("LeftFoot"))); sink = minf(sink, a._limb_at("LeftFoot").y - a.global_position.y)
		apart = maxf(apart, a._limb_at("RightHand").distance_to(a._limb_at("LeftHand")))
		gap = maxf(gap, (a.sk.get_bone_global_pose(a.sk.find_bone("Hips")).origin.z - a.sk.get_bone_global_pose(a.sk.find_bone("RightHand")).origin.z))
	check(drift < 0.012 and sink > 0.07, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	check(apart < 0.16 and gap > 0.12 and a.behind > 0.99 and a.joined > 0.99, "habit: hands clasped behind his back in idle (wrists %.2f m apart, %.2f m behind the hip joint)" % [apart, gap])
	await hit(KEY_W); await ticks(8)
	check(a.move_name == "Promotion" and a.behind > 0.99, "the camera-side hand stays behind his back through a plain kick")
	await ticks(40); await hit(0); await ticks(4)
	check(a.move_name == "Business Casual" and a.joined == 0.0 and a.tall == 0.0, "the elbow arm and spine are back in Fleety's pose 0.07 s into Business Casual, before it can connect at 0.08 s")
	# the shared kit has no crouch: holding down does not lower him, so he ducks nothing Fleety does not
	await place(a, b, 5, 1); await ticks(30)
	var stood: float = a._limb_at("Head").y; key(KEY_S, true); await ticks(40)
	check(absf(a._limb_at("Head").y - stood) < 0.03, "holding down does not lower him (no crouch in this kit): head moves %.3f m" % absf(a._limb_at("Head").y - stood))
	key(KEY_S, false); await ticks(10)
	# CPU play
	await launch("realtimeuk", "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	var used := {}; var dealt := 0.0; var was := 0.0
	for i in 3600:
		await ticks(1); used[a.last_move] = true
		dealt += maxf(0.0, b.damage_percent - was); was = b.damage_percent
		if b.damage_percent > 60 or i % 900 == 899:
			a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true); was = 0.0
	used.erase("")
	check(dealt > 10, "CPU lands hits: %.1f with %s" % [dealt, used.keys()])
	print("REALTIMEUK_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
