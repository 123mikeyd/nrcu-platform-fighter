extends "res://tests/newcomer_kit_base.gd"
# Flownium through real keys in real matches: every move of every stage on both facings against every
# roster member, each special, the Suit Up rules, recovery limits, cleanup and the CPU.
#   godot --headless --fixed-fps 60 --path . -s res://tests/test_flownium_kit.gd [-- quick]
# Hits that must land at an exact tick (the lock point, the plating count) are delivered with
# receive_contact_hit; the punish check uses a real attack from a key-driven opponent.
const GROUND := {
	1: {"JAB": [0, 3.0], "GAUNTLET HOOK": [1, 9.0], "PISTON UPPERCUT": [KEY_W, 8.0], "SHIN KICK": [KEY_S, 5.0]},
	2: {"TWIN JAB": [0, 4.0], "OVERHEAD CHOP": [1, 10.0], "TWIN RISER": [KEY_W, 8.0], "HYDRAULIC SWEEP": [KEY_S, 7.0]},
	3: {"HAYMAKER": [0, 13.0], "SHOULDER CHARGE": [1, 12.0], "RISING TWO-FIST": [KEY_W, 11.0], "GROUND SLAM": [KEY_S, 10.0]}}
const STRING := {1: ["GAUNTLET CROSS", 10.0, 6], 2: ["BACKHAND", 10.0, 8]}
const RUNNING := {1: ["SHOULDER BARGE", 8.0], 2: ["THRUSTER SHOULDER", 10.0], 3: ["SHOULDER CHARGE", 12.0]}
# label, direction (0 neutral, 1 forward, -1 back, key), gap, height, damage
const AIR := {
	1: [["FLARE SPIN", 0, 1.0, 0.8, 6.0], ["DRIVE", 1, 1.25, 0.8, 8.0], ["BACK BURNER", -1, -1.2, 0.7, 7.0], ["HAMMER DROP", KEY_S, 0.12, 3.0, 10.0]],
	2: [["GYRO", 0, 0.9, 0.7, 7.0], ["DOUBLE HAMMER", 1, 1.2, 1.2, 10.0], ["BACK FIST", -1, -1.2, 0.7, 9.0], ["PILE DRIVER", KEY_S, 0.12, 3.0, 12.0]],
	3: [["METEOR FIST", 1, 1.25, 1.0, 12.0], ["DROPSHIP", KEY_S, 0.12, 3.0, 13.0]]}
const UP_AIR := {1: ["SKYHOOK", 7.0], 2: ["UPLINK", 8.0], 3: ["SKYBREAKER", 11.0]}
# label, direction, gap, damage, ticks to wait
const SPECIAL := {
	1: [["Rocket Punch", 0, 3.0, 12.0, 50], ["Burst Step", 1, -1.0, 3.0, 30]],
	2: [["Charge Shot", 0, 3.0, 5.2, 60], ["Thruster Dash", 1, 3.0, 9.0, 50]],
	3: [["Palm Beam", 0, 2.0, 12.0, 75], ["Ram Jet", 1, 4.0, 14.0, 70]]}
const UP_SPECIAL := {1: ["Gauntlet Haul", 6.0], 2: ["Thruster Lift", 5.0], 3: ["Full Burn", 7.0]}
var a; var b

func dir_key(d: int, face: int) -> int:
	return fwd(face) if d == 1 else (back(face) if d == -1 else d)
func stand(st: int, gap: float, face: int, height := 0.0) -> void:
	await place(a, b, gap, face, height)
	# After a move that carried him into the foe the body push of that overlap is still in play and shoves the
	# fresh placement apart (1.12 m became 1.42 m). The check is only fair at the gap it names: settle and place again.
	for again in 3:
		if height > 0.0 or absf(gap) < 1.0: break       # placed in the air or overhead: the gap is not a standing gap
		if absf(absf(b.global_position.x - a.global_position.x) - absf(gap)) < 0.04: break
		await ticks(20)
		await place(a, b, gap, face, height)
	a.set_stage(st, false)
func strike(who, amount: float, way: float, lift := 0.2, push := 1.5) -> void:
	who.hit_source = b if who == a else a
	who.receive_contact_hit(amount, Vector3(way, lift, 0), push, who.global_position + Vector3(0, 1.0, 0), "body")
## The foe held above his head while an upward move is thrown.
func under(st: int, face: int, button: Key, height: float) -> void:
	await stand(st, 0.25, face, height)
	key(KEY_W, true); key(button, true)
	for i in 26:
		if b.damage_percent <= 0.0:
			b.position = Vector3(a.position.x, a.position.y + 1.7, 0); b.velocity = Vector3.ZERO
		if i == 3: key(button, false); key(KEY_W, false)
		await ticks(1)
	await ticks(30)

func run() -> void:
	var quick := "quick" in OS.get_cmdline_user_args()
	var foes: Array = ["teknium", "quark"] if quick else Array(load("res://scripts/roster.gd").ids())
	print("foes ", foes)
	for foe in foes:
		for face in [1, -1]:
			await launch("flownium", foe)
			a = arena.fighters[0]; b = arena.fighters[1]
			for st in [1, 2, 3]:
				var who := "%s face %d stage %d" % [foe, face, st]
				for label in GROUND[st]:
					var row: Array = GROUND[st][label]
					await stand(st, 1.12, face)
					await hit(dir_key(row[0], face)); await ticks(56)
					check(a.last_move == label and near(b.damage_percent, row[1]), "%s vs %s dmg %.1f did %s" % [label, who, b.damage_percent, a.last_move])
				if STRING.has(st):
					await stand(st, 1.12, face)
					for i in 3:
						await hit(0, 2); await ticks(STRING[st][2])
					await ticks(50)
					check(a.last_move == STRING[st][0] and near(b.damage_percent, STRING[st][1]), "two-hit string (three presses) vs %s dmg %.1f did %s" % [who, b.damage_percent, a.last_move])
				await stand(st, 5.0, face)
				key(fwd(face), true)
				for i in 90:
					await ticks(1)
					if absf(a.global_position.x - b.global_position.x) < 2.5: break
				key(KEY_F, true); await ticks(3); key(KEY_F, false); key(fwd(face), false); await ticks(56)
				check(a.last_move == RUNNING[st][0] and near(b.damage_percent, RUNNING[st][1]), "running %s vs %s dmg %.1f did %s" % [RUNNING[st][0], who, b.damage_percent, a.last_move])
				await place(a, b, 4.0, face); await ticks(20)      # let the body push from the collision settle
				for row in AIR[st]:
					await stand(st, row[2], face, row[3])
					await hit(dir_key(row[1], face), 14 if row[1] == -1 else 3); await ticks(60)
					check(a.last_move == row[0] and near(b.damage_percent, row[4]) and a.facing == face, "%s vs %s dmg %.1f did %s" % [row[0], who, b.damage_percent, a.last_move])
				await under(st, face, KEY_F, 1.2)
				check(a.last_move == UP_AIR[st][0] and near(b.damage_percent, UP_AIR[st][1]), "%s vs %s dmg %.1f did %s" % [UP_AIR[st][0], who, b.damage_percent, a.last_move])
				for row in SPECIAL[st]:
					await stand(st, row[2], face)
					await special_key(dir_key(row[1], face)); await ticks(row[4])
					check(a.last_move == row[0] and absf(b.damage_percent - row[3]) < 0.45, "%s vs %s dmg %.1f did %s" % [row[0], who, b.damage_percent, a.last_move])
				await under(st, face, KEY_G, 0.0)
				check(a.last_move == UP_SPECIAL[st][0] and near(b.damage_percent, UP_SPECIAL[st][1]), "%s vs %s dmg %.1f did %s" % [UP_SPECIAL[st][0], who, b.damage_percent, a.last_move])
	await launch("flownium", "teknium")
	a = arena.fighters[0]; b = arena.fighters[1]
	var rules: Dictionary = a.kit.rules
	check(a.character_id == "flownium" and a.get_script().resource_path == "res://scripts/flownium_player.gd" and not (a.get_script().get_base_script().resource_path.contains("bobo")), "he is his own fighter (id %s)" % a.character_id)
	check(a.stage == 1 and a.plating == 0.0 and a.skins[1].visible and not a.skins[2].visible and not a.skins[3].visible, "a match starts in stage 1, jacket shown")
	for face in [1, -1]:
		# ---- Suit Up: the lock point
		await stand(1, 6.0, face)
		await special_key(KEY_S)
		var lock1 := int(round(float(rules.lock["1"]) * 60.0))
		await ticks(lock1 - 6)
		check(a.move_name == "Suit Up" and a.stage == 1 and a.suit.flying.size() > 0, "face %d Suit Up: pieces in flight, still stage 1 before the lock" % face)
		await ticks(10)
		check(a.stage == 2 and near(a.plating, rules.plating) and a.skins[2].visible and not a.skins[1].visible, "face %d locks into stage 2 with full plating %.0f" % [face, a.plating])
		await ticks(30)
		check(a.move_name == "", "face %d Suit Up ends" % face)
		await special_key(KEY_S); await ticks(60)
		check(a.stage == 3 and near(a.plating, rules.plating) and a.skins[3].visible, "face %d second Suit Up reaches stage 3" % face)
		# hit just before the lock: nothing changes
		await stand(1, 6.0, face)
		await special_key(KEY_S); await ticks(lock1 - 6)
		strike(a, 4.0, -face); await ticks(40)
		check(a.stage == 1 and a.move_name == "" and near(a.damage_percent, 4.0) and a.suit.flying.is_empty(), "face %d hit 2 ticks before the lock: still stage 1, pieces dropped" % face)
		await ticks(40)
		check(a.suit.active_pieces() == 0, "face %d the dropped pieces are gone" % face)
		# hit just after the lock: the stage is kept and the plating pays
		await stand(1, 6.0, face)
		await special_key(KEY_S); await ticks(lock1 + 1)
		check(a.stage == 2, "face %d locked" % face)
		strike(a, 4.0, -face); await ticks(30)
		check(a.stage == 2 and near(a.plating, float(rules.plating) - 4.0), "face %d hit just after the lock: stage 2 kept, plating %.1f" % [face, a.plating])
		# ---- plating count and the drop
		await stand(2, 6.0, face)
		strike(a, 10.0, -face); await ticks(40); strike(a, 10.0, -face); await ticks(40)
		check(a.stage == 2 and near(a.plating, 5.0), "face %d 20 damage in stage 2 leaves 5 plating" % face)
		strike(a, 6.0, -face); await ticks(2)
		check(a.stage == 1 and a.rearm > 2.8 and a.suit.loose.size() > 0 and a.skins[1].visible, "face %d plating breaks: pieces burst off, down to stage 1, re-arm %.1f s" % [face, a.rearm])
		await ticks(50)
		await special_key(KEY_S); await ticks(30)
		check(a.stage == 1 and a.last_move == "Suit Up (no answer)", "face %d no Suit Up while the pieces are scattered" % face)
		await ticks(140)
		await special_key(KEY_S); await ticks(50)
		check(a.stage == 2, "face %d Suit Up answers again after the re-arm" % face)
		await stand(3, 6.0, face)
		a.plating = 5.0; strike(a, 9.0, -face); await ticks(40)
		check(a.stage == 2 and near(a.plating, rules.plating), "face %d stage 3 breaks down to stage 2 with fresh plating" % face)
		await stand(1, 6.0, face)
		strike(a, 30.0, -face); await ticks(40)
		check(a.stage == 1 and near(a.damage_percent, 30.0), "face %d stage 1 has nothing to lose" % face)
		# ---- the heavy suit and light hits
		await stand(3, 6.0, face)
		await hit(0); await ticks(4)
		strike(a, float(rules.armour) - 0.5, -face); await ticks(3)
		check(a.hitstun <= 0.0 and a.move_name == "HAYMAKER" and near(a.damage_percent, 7.5) and near(a.plating, float(rules.plating) - 7.5), "face %d stage 3 does not flinch under %.0f: move carries on, damage and plating count" % [face, rules.armour])
		await ticks(50)
		await stand(3, 6.0, face)
		await hit(0); await ticks(4)
		strike(a, float(rules.armour), -face); await ticks(3)
		check(a.hitstun > 0.0 and a.move_name == "", "face %d stage 3 flinches at %.0f and the move is cancelled" % [face, rules.armour])
		await stand(2, 6.0, face)
		strike(a, 3.0, -face); await ticks(2)
		check(a.hitstun > 0.0, "face %d stage 2 flinches on a light hit" % face)
		# ---- Purge
		await stand(3, 1.2, face)
		await special_key(KEY_S); await ticks(50)
		check(a.stage == 1 and a.rearm > 0.0 and near(b.damage_percent, rules.purge.damage) and a.last_move == "Purge", "face %d Purge: suit blown off, %.0f damage around him, back in stage 1" % [face, b.damage_percent])
		# ---- Suit Up in the air
		await stand(1, 6.0, face)
		key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(14)
		await special_key(KEY_S); await ticks(34)
		check(a.stage == 2, "face %d Suit Up works in the air" % face)
		await ticks(40)
		# ---- recovery: once per airtime, in every stage
		var gains := {}
		for st in [1, 2, 3]:
			await stand(st, 6.0, face)
			key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(18)
			var y0: float = a.global_position.y; var top: float = y0
			await special_key(KEY_W)
			for i in 50:
				await ticks(1); top = maxf(top, a.global_position.y)
			gains[st] = top - y0
			var y1: float = a.global_position.y
			await special_key(KEY_W); await ticks(6)
			check(a.recovery_spent and a.velocity.y < 1.0 and a.last_move == UP_SPECIAL[st][0], "face %d stage %d recovery rises %.2f m, once per airtime" % [face, st, gains[st]])
			for i in 200:
				await ticks(1)
				if a.is_grounded(): break
			await ticks(20)
			check(not a.recovery_spent and a.stage == st, "face %d stage %d recovery returns on landing" % [face, st])
			# the forward special: once per airtime too
			await stand(st, 6.0, face)
			key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(14)
			await special_key(fwd(face)); await ticks(70)
			var x1: float = a.global_position.x
			if not a.is_grounded():
				await special_key(fwd(face)); await ticks(6)
				check(a.move_name == "" and a.air_side_spent, "face %d stage %d forward special once per airtime" % [face, st])
		check(gains[3] > gains[2] and gains[2] > gains[1], "face %d recovery height grows with the suit: %.2f < %.2f < %.2f" % [face, gains[1], gains[2], gains[3]])
		# ---- hover
		await stand(3, 6.0, face)
		key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(24)
		key(KEY_SPACE, true); await ticks(30)
		var held := 0; var y_hold: float = a.global_position.y; var drift := 0.0
		for i in 120:
			if a.hovering: held += 1; drift = maxf(drift, absf(a.global_position.y - y_hold))
			await ticks(1)
		check(held > 20 and held <= int(float(rules.hover) * 60.0) and drift < 0.4 and not a.hovering, "face %d hover holds him for %d more ticks (limit %.1f s), drift %.2f m" % [face, held, rules.hover, drift])
		key(KEY_SPACE, false); await ticks(2); key(KEY_SPACE, true); await ticks(6)
		check(not a.hovering or a.is_grounded(), "face %d hover is once per airtime" % face)
		key(KEY_SPACE, false)
		await stand(3, 6.0, face)
		key(KEY_SPACE, true); var first := false      # held from the ground: he hovers at the top of the jump
		for i in 50:
			await ticks(1); first = first or a.hovering
		key(KEY_SPACE, false); await ticks(3)
		key(KEY_SPACE, true); var again := false      # the next press is the mid-air jump, and no second hover follows
		for i in 40:
			await ticks(1); again = again or a.hovering
		key(KEY_SPACE, false)
		check(first and not again and a.jumps_used == 2, "face %d a released hover cannot be restarted (the next press is the mid-air jump)" % face)
		for st in [1, 2]:
			await stand(st, 6.0, face)
			key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(24)
			key(KEY_SPACE, true); await ticks(40)
			check(not a.hovering, "face %d stage %d cannot hover" % [face, st])
			key(KEY_SPACE, false); await ticks(40)
		# ---- stock loss, KO, cleanup
		await stand(3, 6.0, face)
		a.lose_stock(); await ticks(5)
		check(a.stage == 1 and a.plating == 0.0 and a.rearm == 0.0, "face %d a lost stock starts again in stage 1" % face)
		await stand(2, 3.0, face)
		key(KEY_G, true); await ticks(20)
		check(a.charging and a.move_name == "Charge Shot", "face %d Charge Shot holds" % face)
		strike(a, 5.0, -face); await ticks(3); key(KEY_G, false); await ticks(50)
		check(not a.charging and a.move_name == "" and b.damage_percent == 0.0, "face %d hit while charging: no shot leaves" % face)
		await stand(2, 3.0, face)
		key(KEY_G, true); await ticks(64); key(KEY_G, false); await ticks(50)
		check(near(b.damage_percent, 14.0), "face %d full Charge Shot does %.1f" % [face, b.damage_percent])
		await stand(1, 1.3, face)
		await special_key(fwd(face)); await ticks(30)
		check(b.damage_percent == 0.0 and a.last_move == "Burst Step", "face %d Burst Step itself does not hit what is in front" % face)
		await stand(1, 6.0, face)
		var from_x: float = a.global_position.x
		await special_key(fwd(face)); await ticks(30)
		check((a.global_position.x - from_x) * face > 1.6, "face %d Burst Step carries him %.2f m" % [face, absf(a.global_position.x - from_x)])
		# ---- crouch
		for st in [1, 2, 3]:
			await stand(st, 6.0, face); await ticks(20)
			var tall: float = a.bone_at("head_end").y - a.global_position.y
			key(KEY_S, true); await ticks(30)
			var low: float = a.bone_at("head_end").y - a.global_position.y
			key(KEY_S, false); await ticks(10)
			check(low < tall - 0.3, "face %d stage %d crouch lowers the head from %.2f to %.2f m" % [face, st, tall, low])
	# ---- weight and speed by stage
	var flown := {}; var speeds := {}
	for st in [1, 2, 3]:
		await stand(st, 6.0, 1)
		a.damage_percent = 60.0; strike(a, 9.0, -1.0, 0.5, 5.0); await ticks(2)
		flown[st] = a.velocity.length()
		await stand(st, 6.0, 1)
		key(KEY_D, true); await ticks(30); speeds[st] = absf(a.velocity.x); key(KEY_D, false); await ticks(10)
	check(flown[1] > flown[2] and flown[2] > flown[3], "the same hit throws stage 1 hardest: %.1f > %.1f > %.1f m/s" % [flown[1], flown[2], flown[3]])
	# ---- launched: he rolls (his skeleton node is scaled 0.01, which test_newcomer_reactions cannot measure)
	await stand(1, 6.0, 1)
	a.damage_percent = 60.0; strike(a, 15.0, -0.3, 1.0, 5.0)
	var turned := 0.0; var prev_up: Vector3 = a.model.global_transform.basis.y.normalized(); var rolling := 0
	for i in 200:
		await ticks(1)
		var up: Vector3 = a.model.global_transform.basis.y.normalized()
		turned += rad_to_deg(prev_up.angle_to(up)); prev_up = up
		if a.tumble and a.tumble.active: rolling += 1
		elif rolling > 0 and a.is_grounded(): break
	check(rolling > 10 and turned > 300.0, "launched, he rolls: the body turns %.0f deg over %d ticks of tumble" % [turned, rolling])
	check(speeds[1] > speeds[2] and speeds[2] > speeds[3], "run speed falls with the suit: %.1f > %.1f > %.1f m/s" % [speeds[1], speeds[2], speeds[3]])
	# ---- ledge: the suit stays on
	var g = a.ledge_grab
	check(g != null, "he has a ledge grab")
	if g:
		for st in [1, 2, 3]:
			await stand(st, 6.0, 1)
			var l
			for each in g.ledges():
				if each.side == 1.0: l = each
			a.plating = 11.0 if st > 1 else 0.0
			a.global_position = Vector3(l.side * 0.5 + g.hang_spot(l.edge, l.side).x, g.hang_spot(l.edge, l.side).y + 0.9, 0); a.velocity = Vector3.ZERO
			var caught := false
			for i in 120:
				if g.phase == "hang": caught = true; break
				await ticks(1)
			await ticks(12)
			var worst := 0.0
			for h in ["LeftHand", "RightHand"]:
				var p: Vector3 = g.world(h)
				worst = maxf(worst, Vector2(p.x - l.edge.x, p.y - l.edge.y).length())
			check(caught and a.stage == st and near(a.plating, 11.0 if st > 1 else 0.0) and worst < 0.2, "stage %d hangs on the ledge with the suit on, hands %.2f m from the edge" % [st, worst])
			key(KEY_W, true); await ticks(3); key(KEY_W, false)
			var home := false
			for i in 150:
				await ticks(1)
				if not g.active() and a.is_grounded(): home = true; break
			check(home and a.stage == st, "stage %d climbs up" % st)
	# ---- suiting up next to an opponent is punishable (a real attack from the other player)
	await launch("teknium", "flownium")
	var tek = arena.fighters[0]; var flow = arena.fighters[1]
	a = tek; b = flow
	await place(tek, flow, 1.05, 1)
	flow.start_special(Vector2(0, 1)); await ticks(2)
	check(flow.move_name == "Suit Up", "he starts a Suit Up beside Teknium")
	await hit(0); await ticks(40)
	check(flow.stage == 1 and flow.damage_percent > 0.0 and flow.move_name == "", "Teknium's jab stops the Suit Up: still stage 1, %.1f damage taken" % flow.damage_percent)
	await place(tek, flow, 1.05, 1)
	flow.set_stage(2, false); flow.start_special(Vector2(0, 1)); await ticks(20)
	await hit(0); await ticks(40)
	check(flow.stage == 2 and flow.damage_percent > 0.0, "the longer second Suit Up is stopped the same way")
	# ---- every roster member can hit him in every stage, and his plating pays
	for foe in foes:
		await launch(foe, "flownium")
		var hitter = arena.fighters[0]; flow = arena.fighters[1]
		for st in [1, 2, 3]:
			var took := 0.0; var kept := true
			for dir in [0, KEY_D]:
				await place(hitter, flow, 1.12, 1)
				flow.set_stage(st, false)
				await hit(dir); await ticks(60)
				took = flow.damage_percent
				kept = st == 1 or flow.stage < st or near(flow.plating, float(rules.plating) - took)
				if took > 0.0: break
			check(took > 0.0 and kept, "%s hits him in stage %d for %.1f, plating %.1f, stage now %d" % [foe, st, took, flow.plating, flow.stage])
	# ---- CPU
	await launch("flownium", "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	var seen := {}; var top_stage := 1; var suited := 0
	for i in 1500:
		await ticks(1)
		if a.last_move != "": seen[a.last_move] = true
		if a.stage > top_stage: top_stage = a.stage
		if b.stocks <= 0 or a.stocks <= 0: break
	check(top_stage >= 2 and seen.size() >= 4, "the CPU suits up (reached stage %d) and uses %d different moves: %s" % [top_stage, seen.size(), ", ".join(seen.keys())])
	arena.free(); arena = null      # leave nothing alive at exit
	await process_frame; await process_frame
	print("FLOWNIUM_KIT_COMPLETE checks=%d failures=%d" % [checks, failures]); quit(1 if failures else 0)
