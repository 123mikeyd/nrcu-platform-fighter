extends "res://tests/newcomer_kit_base.gd"
# New Doge Man through real keys in real matches: every normal on both sides against every
# fighter, the Six Piece string, each special (plain and big), the WOW rules, the counter
# window, recovery limits, cleanup and the CPU.
const SIX := ["JAB", "CROSS", "HOOK", "BODY SHOT", "UPPERCUT", "LIGHTS OUT"]
# Like place(), but nothing is reset: the pips survive.
func spot(a, b, gap: float, face: int, height := 0.0) -> void:
	for i in 80:
		if a.move_name == "" and a.hitstun <= 0 and b.hitstun <= 0 and a.attack_cooldown <= 0 and a.landing_lag <= 0 and a.is_grounded() and not (b.tumble and b.tumble.active): break
		await ticks(1)
	b.position = Vector3(0, 0, 0); b.velocity = Vector3.ZERO; b.damage_percent = 0.0
	a.position = Vector3(-face * 7.0 * signf(gap), 0, 0); a.velocity = Vector3.ZERO
	await ticks(12)
	a.position = Vector3(-face * gap, height if height > 0 else a.position.y, 0); b.position = Vector3(0, b.position.y if b.is_grounded() else 0.0, 0)
	a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO; b.hitstun = 0.0
	a.facing = face; b.facing = -face
	await ticks(1)
func counter() -> void:
	key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false)
# Lands one named move with real keys; returns the damage it did.
func land(a, b, face: int, what: String) -> float:
	match what:
		"JAB": await spot(a, b, 1.12, face); await hit(0); await ticks(34)
		"SHAKE": await spot(a, b, 1.12, face); await hit(fwd(face)); await ticks(40)
		"BEG": await spot(a, b, 1.12, face); await hit(KEY_W); await ticks(44)
		"BARK": await spot(a, b, 1.12, face); await hit(KEY_S); await ticks(40)
		"AIR PUNCH": await spot(a, b, 1.12, face, 0.8); await hit(0); await ticks(50)
		"SIT": await spot(a, b, 0.12, face, 3.0); await hit(KEY_S); await ticks(70)
		"PUNCH": await spot(a, b, 1.6, face); await special_key(0); await ticks(70)
		"TACKLE": await spot(a, b, 3.0, face); await special_key(fwd(face)); await ticks(60)
	return b.damage_percent
# ---------------- kept from the old Doge Man: the air idle, and the superhero landing after the Flying Tackle ----------------
func rel(a, bone: String) -> Vector3:      # a joint, from the point under his feet, forward positive
	var p: Vector3 = a.bone_at(bone) - a.global_position
	return Vector3(p.x * a.facing, p.y, p.z)
func reaching(a) -> bool:      # the take-off: both hands up in front of him, legs straight under him
	var hips := rel(a, "Hips")
	return rel(a, "RightHand").y > rel(a, "Head").y and rel(a, "LeftHand").y > rel(a, "Spine2").y + 0.15 and rel(a, "RightHand").x > hips.x + 0.15 and rel(a, "LeftFoot").y < hips.y - 0.75 and rel(a, "RightFoot").y < hips.y - 0.75
func hanging(a) -> bool:       # the air idle: near knee up in front, far foot trailing, both hands down
	var hips := rel(a, "Hips")
	return rel(a, "RightLeg").y > hips.y - 0.22 and rel(a, "RightLeg").x > hips.x + 0.25 and rel(a, "LeftFoot").x < hips.x - 0.20 and rel(a, "RightHand").y < rel(a, "Spine2").y and rel(a, "LeftHand").y < rel(a, "Head").y
func coming_down(a) -> bool:   # after an air tackle: far arm up behind his head, near arm reaching ahead, near leg trailing
	var hips := rel(a, "Hips")
	return rel(a, "LeftHand").y > rel(a, "Spine2").y + 0.2 and rel(a, "RightHand").x > hips.x + 0.35 and rel(a, "RightHand").y < rel(a, "Spine2").y and rel(a, "RightFoot").x < hips.x - 0.4
func kneeling(a) -> bool:      # the superhero landing: near fist and near knee on the floor, far foot planted ahead, far arm up behind, hips low
	var hips := rel(a, "Hips")
	return rel(a, "RightHand").y < 0.24 and rel(a, "RightLeg").y < 0.22 and rel(a, "LeftFoot").y < 0.20 and rel(a, "LeftFoot").x > hips.x and rel(a, "LeftHand").y > rel(a, "Head").y + 0.2 and rel(a, "LeftHand").x < rel(a, "Head").x - 0.3 and hips.y < 0.70
func fall_probe(a, count: Dictionary) -> void:
	if a.hero_phase != "fall" or a.is_grounded(): return
	count.air += 1
	count.pose += int(coming_down(a))
func keys_up() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_SPACE]: key(k, false)
# Runs `limit` ticks. Once he has landed (or from tick `from` when it is 0 or more) F is pressed on alternate ticks.
# Returns what was seen: the tick he landed, the tick the jab began, the most dust puffs shown, whether he ever knelt.
func watch(a, limit: int, events: Dictionary, from := -1) -> Dictionary:
	var out := {"landed": -1, "jab": -1, "dust": 0, "knelt": false, "landings": a.hero_landings, "hung": false, "reached": false, "phases": {}}
	var flew := false; var down := false
	for t in limit:
		if events.has(t): events[t].call()
		if out.jab < 0 and ((from >= 0 and t >= from) or (from < 0 and out.landed >= 0)):
			down = not down; key(KEY_F, down)
		await ticks(1)
		if not a.is_grounded(): flew = true
		elif flew and out.landed < 0: out.landed = t
		if out.jab < 0 and a.move_name == "JAB": out.jab = t
		out.dust = maxi(out.dust, a._dust.shown())
		out.knelt = out.knelt or kneeling(a)
		out.hung = out.hung or (not a.is_grounded() and hanging(a))
		out.reached = out.reached or (not a.is_grounded() and reaching(a))
		if a.hero_phase != "": out.phases[a.hero_phase] = true
	keys_up()
	out.landings = a.hero_landings - out.landings
	return out
func air_and_landing() -> void:
	await launch("doge_v2", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var w := func(): key(KEY_W, true)
	var wu := func(): key(KEY_W, false)
	for face in [1, -1]:
		var fw: Key = fwd(face)
		var g := func(): key(fw, true); key(KEY_G, true)
		var gu := func(): key(KEY_G, false); key(fw, false)
		# ---- the air idle ----
		await place(a, b, 6.0, face); await ticks(30)
		key(KEY_W, true)
		var took_off := false; var hung := 0; var low := 9.0; var high := 0.0; var airborne := 0
		for t in 70:
			if t == 14: key(KEY_W, false)
			await ticks(1)
			if a.is_grounded(): continue
			airborne += 1
			if airborne >= 5 and airborne <= 9: took_off = took_off or reaching(a)
			if airborne >= 24:
				hung += int(hanging(a) and a.move_name == "")
				low = minf(low, rel(a, "LeftHand").y - rel(a, "Hips").y); high = maxf(high, rel(a, "LeftHand").y - rel(a, "Hips").y)
		check(took_off and a.poses.air_jumped, "face %d: a jump takes off with both arms thrown forward and up, legs straight" % face)
		check(hung >= 30 and high - low > 0.12, "face %d: in the air and idle he hangs in the old air idle (near knee up, far leg trailing) for %d ticks, far arm drifting %.2f m" % [face, hung, high - low])
		await ticks(40)
		await place(a, b, 6.0, face, 7.0)
		var fell := 0; var arms_up := false
		for t in 40:
			await ticks(1)
			if t >= 6 and not a.is_grounded():
				fell += int(hanging(a)); arms_up = arms_up or reaching(a)
		check(fell >= 30 and not arms_up and not a.poses.air_jumped, "face %d: falling without a jump goes straight to the air idle, no take-off (%d ticks)" % [face, fell])
		await ticks(60)
		# the mid-air jump still plays over it, and hands back to it
		await place(a, b, 6.0, face); await ticks(30)
		var hop := 0; var after := 0
		for t in 75:
			if t == 0 or t == 26: key(KEY_W, true)
			if t == 12 or t == 30: key(KEY_W, false)
			await ticks(1)
			if a.poses.aerial.hop >= 0.0: hop += 1
			elif t > 48 and not a.is_grounded(): after += int(hanging(a))
		check(hop >= 12 and after >= 20 and a.jumps_used == 2, "face %d: the mid-air jump animation plays for %d ticks, then he is back in the air idle (%d ticks)" % [face, hop, after])
		await ticks(90)
		# an air attack cuts in at once and comes out into it
		await place(a, b, 6.0, face, 7.5); await ticks(8)
		await hit(0)
		var rolled: bool = a.move_name == "AIR PUNCH"
		await ticks(34)
		check(rolled and a.move_name == "" and not a.is_grounded() and hanging(a), "face %d: Air Punch starts from the air idle and ends back in it" % face)
		await ticks(70)
		# ---- ordinary landings are as they were: no superhero landing, no dust, same wait ----
		for row in [["a full jump", 0.0, {2: w, 16: wu}, 5], ["a fall from 9 m", 9.0, {}, 5], ["a short hop", 0.0, {2: func(): key(KEY_SPACE, true), 4: func(): key(KEY_SPACE, false)}, 5],
				["a fast fall", 0.0, {2: w, 16: wu, 38: func(): key(KEY_S, true), 42: func(): key(KEY_S, false)}, 9]]:
			await place(a, b, 6.0, face, row[1])
			if row[1] == 0.0: await ticks(30)
			var r: Dictionary = await watch(a, 110, row[2])
			check(r.landings == 0 and r.phases.is_empty() and r.dust == 0 and not r.knelt and r.jab - r.landed == row[3], "face %d: %s lands as before: no superhero landing, no dust, first jab %d ticks after landing (was %d)" % [face, row[0], r.jab - r.landed, row[3]])
			await ticks(40)
		# ---- Flying Tackle from the ground ----
		for big in [false, true]:
			var label := "SUCH TACKLE" if big else "Flying Tackle"
			await place(a, b, 6.0, face); a.position.x = -face * 7.0; b.position.x = face * 6.5; await ticks(30)
			if big: a.wow_seen = {"A": true, "B": true, "C": true, "D": true, "E": true}; a.pips = 5; a.armed = true
			var from: float = a.global_position.x
			var seen := {"knelt_at": -1, "dust_at": -1, "dust_gone": -1, "free": -1, "up": -1, "most": 0, "held": 0}
			for t in 100:
				if t == 0: g.call()
				if t == 3: gu.call()
				await ticks(1)
				if seen.free < 0 and t > 3 and a.move_name == "": seen.free = t
				if seen.knelt_at < 0 and kneeling(a): seen.knelt_at = t
				seen.held += int(kneeling(a))
				seen.most = maxi(seen.most, a._dust.shown())
				if seen.dust_at < 0 and a._dust.shown() > 0: seen.dust_at = t
				if seen.dust_at >= 0 and seen.dust_gone < 0 and a._dust.shown() == 0: seen.dust_gone = t
				if seen.knelt_at >= 0 and seen.up < 0 and a.hero_phase == "" and rel(a, "Hips").y > 0.85: seen.up = t
			var went := absf(a.global_position.x - from)
			check(seen.knelt_at >= 26 and seen.knelt_at <= 32 and seen.held >= 18 and seen.up > 0 and a.hero_landings > 0, "face %d: %s ends in the superhero landing: on one knee from tick %d for %d ticks, standing again at tick %d" % [face, label, seen.knelt_at, seen.held, seen.up])
			check(seen.most == 12 and seen.dust_at >= 26 and seen.dust_at <= 33 and seen.dust_gone - seen.dust_at >= 14 and seen.dust_gone - seen.dust_at <= 18 and a._dust.shown() == 0, "face %d: %s: twelve dust puffs from tick %d, gone %d ticks later" % [face, label, seen.dust_at, seen.dust_gone - seen.dust_at])
			check(seen.free == 38 and b.damage_percent == 0 and (near(went, 6.125) if big else near(went, 4.254)), "face %d: %s is still over 38 ticks after the press and travels %.3f m (was %s)" % [face, label, went, "6.125" if big else "4.254"])
			# the first jab comes out exactly when it did before, and cuts the pose
			await place(a, b, 6.0, face); a.position.x = -face * 7.0; b.position.x = face * 6.5; await ticks(30)
			if big: a.wow_seen = {"A": true, "B": true, "C": true, "D": true, "E": true}; a.pips = 5; a.armed = true
			var r: Dictionary = await watch(a, 60, {0: g, 3: gu}, 8)
			check(r.jab == 39 and r.knelt and a.hero_phase == "" and a.poses.hero_land < 0.05 and rel(a, "Hips").y > 0.8, "face %d: %s: the first jab starts %d ticks after the press (was 39) and he is up: the landing never holds him" % [face, label, r.jab])
			await ticks(30)
		# it still hits for the same
		await place(a, b, 3.0, face); await ticks(30)
		var hitr: Dictionary = await watch(a, 70, {0: g, 3: gu}, 1000)
		check(near(b.damage_percent, 12.0) and hitr.knelt and hitr.dust == 12, "face %d: a Flying Tackle that hits does %.1f and still lands on one knee with the dust" % [face, b.damage_percent])
		await ticks(40)
		# walking away, crouching and jumping cut it short too
		for row in [["walking", fw], ["crouching", KEY_S], ["jumping", KEY_W]]:
			await place(a, b, 6.0, face); a.position.x = -face * 7.0; b.position.x = face * 6.5; await ticks(30)
			g.call(); await ticks(3); gu.call(); await ticks(37)
			var was: bool = kneeling(a) and a.hero_phase == "land"
			key(row[1], true); await ticks(9)
			var cut: bool = a.hero_phase == "" and a.poses.hero_land < 0.05
			key(row[1], false); await ticks(40)
			check(was and cut, "face %d: %s out of the landing cuts it short (kneeling before %s, gone after %s)" % [face, row[0], was, cut])
		# ---- Flying Tackle in the air ----
		for big in [false, true]:
			var label := "SUCH TACKLE" if big else "Flying Tackle"
			await place(a, b, 6.0, face, 4.5); a.position.x = -face * 7.0; b.position.x = face * 6.5
			if big: a.wow_seen = {"A": true, "B": true, "C": true, "D": true, "E": true}; a.pips = 5; a.armed = true
			var count := {"air": 0, "pose": 0}
			var ev := {0: g, 3: gu}
			for t in range(30, 70): ev[t] = func(): fall_probe(a, count)
			var r: Dictionary = await watch(a, 130, ev)
			check(r.phases.has("fall") and r.phases.has("land") and count.pose >= count.air - 6 and count.air >= 15, "face %d: %s in the air: he comes down leaning in, far arm up, near arm ahead (%d of %d ticks)" % [face, label, count.pose, count.air])
			check(r.landings == 1 and r.knelt and r.dust == 12 and r.jab - r.landed == 5 and a._dust.shown() == 0, "face %d: %s in the air lands on one knee with twelve dust puffs; first jab %d ticks after landing (was 5)" % [face, label, r.jab - r.landed])
			await ticks(40)
		# a mid-air jump on the way down drops the landing
		await place(a, b, 6.0, face, 6.0); a.position.x = -face * 7.0; b.position.x = face * 6.5
		g.call(); await ticks(3); gu.call(); await ticks(40)
		var was_falling: bool = a.hero_phase == "fall"
		key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(3)
		var dropped: bool = a.hero_phase == ""
		var r3: Dictionary = await watch(a, 150, {}, 1000)
		check(was_falling and dropped and r3.landings == 0 and r3.dust == 0 and not r3.knelt, "face %d: a mid-air jump after the tackle gives an ordinary landing" % face)
		await ticks(30)
		# ---- cleanup: a hit or a lost stock in the middle of it ----
		await place(a, b, 6.0, face); a.position.x = -face * 7.0; b.position.x = face * 6.5; await ticks(30)
		g.call(); await ticks(3); gu.call(); await ticks(31)
		var dusty: bool = a._dust.shown() == 12 and a.hero_phase == "land"
		a.receive_hit(5, Vector3(-face, 0.4, 0), 5.0)
		var cut_after := -1
		for t in 50:
			await ticks(1)
			if cut_after < 0 and a.hero_phase == "" and a.poses.hero_land < 0.05: cut_after = t + 1
		check(dusty and cut_after > 0 and cut_after <= 8 and a._dust.shown() == 0 and near(a.damage_percent, 5.0), "face %d: a hit on the landing ends it (gone %d ticks after the hit, dust up at the hit %s), and the dust is gone afterwards" % [face, cut_after, dusty])
		await place(a, b, 6.0, face); a.position.x = -face * 7.0; b.position.x = face * 6.5; await ticks(30)
		g.call(); await ticks(3); gu.call(); await ticks(31)
		dusty = a._dust.shown() == 12
		a.lose_stock(); await ticks(2)
		check(dusty and a._dust.shown() == 0 and a.hero_phase == "" and not a._dust.active(), "face %d: losing a stock clears the dust and the landing" % face)
		await ticks(30)
func run() -> void:
	var ground := {"JAB": [0, 3.0], "SHAKE": [1, 9.0], "BEG": [KEY_W, 8.0], "BARK": [KEY_S, 6.0]}
	var foes: Array = FOES + ["nous_girl", "gottz", "doge_v2"]
	if "@air" in OS.get_cmdline_user_args():      # only the air idle and the landing
		await air_and_landing()
		arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
		print("DOGE_V2_AIR_COMPLETE checks=%d failures=%d" % [checks, failures])
		quit(1 if failures else 0)
		return
	if not OS.get_cmdline_user_args().is_empty(): foes = Array(OS.get_cmdline_user_args())      # a quick run against a few
	for foe in foes:
		for face in [1, -1]:
			await launch("doge_v2", foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for label in ground:
				await place(a, b, 1.12, face)
				var dir: int = ground[label][0]
				await hit(fwd(face) if dir == 1 else dir); await ticks(40)
				check(a.last_move == label and near(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f did %s" % [label, foe, face, b.damage_percent, a.last_move])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "DIG" and near(b.damage_percent, 10.0) and a.facing == face, "DIG vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			await place(a, b, 1.12, face)
			for i in 6:
				await hit(0, 2); await ticks(9)
			await ticks(60)
			check(a.last_move == "LIGHTS OUT" and b.damage_percent >= 26.9, "SIX PIECE vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["AIR PUNCH", 0, 1.12, 0.8], ["CATCH", 1, 1.7, 0.6], ["SIT", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(55)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f did %s" % [row[0], foe, face, b.damage_percent, a.last_move])
			await place(a, b, 1.6, face)
			await special_key(0); await ticks(70)
			check(a.last_move == "Super Doge Punch" and near(b.damage_percent, 20.0), "Super Doge Punch vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			await place(a, b, 1.12, face)
			await special_key(KEY_W); await ticks(70)
			check(a.last_move == "Flame Uppercut" and near(b.damage_percent, 13.0), "Flame Uppercut vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			# last: the tackle carries him through the opponent, and crossing over leaves a stale body push
			await place(a, b, 3.0, face)
			await special_key(fwd(face)); await ticks(55)
			check(a.last_move == "Flying Tackle" and near(b.damage_percent, 12.0), "Flying Tackle vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
	await launch("doge_v2", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for face in [1, -1]:
		# ---- WOW: one move cannot fill the pips ----
		await place(a, b, 1.12, face)
		var barks := 0
		for i in 5:
			if await land(a, b, face, "BARK") > 0: barks += 1
		check(barks == 5 and a.pips == 1 and a.words_popped == 1 and a._pips[0].visible and not a.armed, "five Barks landed light one pip, not five: landed %d pips %d words %d" % [barks, a.pips, a.words_popped])
		var jabs := 0
		for i in 3:
			if await land(a, b, face, "JAB") > 0: jabs += 1
		check(jabs == 3 and a.pips == 2, "three Jabs add one pip: pips %d" % a.pips)
		await spot(a, b, 1.12, face)
		for i in 6:
			await hit(0, 2); await ticks(9)
		await ticks(60)
		check(a.last_move == "LIGHTS OUT" and b.damage_percent >= 26.9 and a.pips == 2, "the whole Six Piece is one move for WOW: pips %d dmg %.1f" % [a.pips, b.damage_percent])
		# ---- five different moves arm the big special ----
		var steps := []
		for what in ["SHAKE", "BEG", "AIR PUNCH"]:
			await land(a, b, face, what); steps.append(a.pips)
		var lit := 0
		for p in a._pips: lit += int(p.visible)
		check(steps == [3, 4, 5] and a.armed and a.words_popped == 5 and lit == 5 and a._belt.is_visible_in_tree(), "five different moves fill five pips and arm the big special: %s armed %s words %d shown %d" % [steps, a.armed, a.words_popped, lit])
		await land(a, b, face, "SIT")
		check(a.armed and a.pips == 5 and a.words_popped == 5, "a sixth move adds nothing once it is armed: pips %d words %d" % [a.pips, a.words_popped])
		# ---- armed survives a miss and being hit ----
		await spot(a, b, 5.0, face); await hit(0); await ticks(34)
		a.receive_hit(6, Vector3(-face, 0.4, 0), 4.0); await ticks(40)
		check(a.armed and a.pips == 5 and near(a.damage_percent, 6.0), "armed survives a miss and being hit: armed %s pips %d" % [a.armed, a.pips])
		a.damage_percent = 0.0
		# ---- the next special is the big one, and it is spent as it starts ----
		await spot(a, b, 1.6, face)
		key(KEY_G, true); await ticks(3); key(KEY_G, false); await ticks(3)
		var spent: bool = not a.armed and a.big and a.move_name == "Super Doge Punch" and a.pips == 0
		await ticks(70)
		check(spent and near(b.damage_percent, 32.0) and a.pips == 1, "armed G is MUCH PUNCH, spent on the first tick: spent %s dmg %.1f pips after %d" % [spent, b.damage_percent, a.pips])
		var plain := await land(a, b, face, "PUNCH")
		check(near(plain, 20.0) and not a.big, "the punch after it is the plain one: dmg %.1f" % plain)
		# a miss spends it too
		a.wow_seen = {"A": true, "B": true, "C": true, "D": true, "E": true}; a.pips = 5; a.armed = true
		await spot(a, b, 7.0, face); await special_key(0); await ticks(70)
		check(not a.armed and a.pips == 0 and b.damage_percent == 0, "a missed big special is still spent: armed %s pips %d" % [a.armed, a.pips])
		# an up special he may not use spends nothing
		a.wow_seen = {"A": true, "B": true, "C": true, "D": true, "E": true}; a.pips = 5; a.armed = true
		await spot(a, b, 7.0, face); a.position.y = 7.0; a.velocity = Vector3.ZERO; await ticks(2)
		await special_key(KEY_W); await ticks(45)
		var high: float = a.global_position.y
		await special_key(KEY_W); await ticks(4)
		check(not a.armed and a.move_name == "" and a.recovery_spent, "one Flame Uppercut per airtime, big or not")
		a.armed = true; a.pips = 5
		await special_key(KEY_W); await ticks(4)
		check(a.armed and a.move_name == "", "a refused up special leaves the big one armed")
		await ticks(90)
		# ---- big versions of the other three ----
		a.armed = true; a.pips = 5
		await spot(a, b, 3.0, face); await special_key(fwd(face)); await ticks(60)
		check(near(b.damage_percent, 20.0) and not a.armed, "SUCH TACKLE does 20: dmg %.1f" % b.damage_percent)
		a.armed = true; a.pips = 5
		await spot(a, b, 1.12, face); await special_key(KEY_W); await ticks(60)
		check(near(b.damage_percent, 20.0) and not a.armed, "VERY FLAME does 4 + 4 + 12: dmg %.1f" % b.damage_percent)
		await ticks(60)
		a.armed = true; a.pips = 5
		await spot(a, b, 1.12, face); await counter(); await ticks(28)
		a.receive_hit(6, Vector3(-face, 0.4, 0), 5.0); await ticks(50)
		check(near(a.damage_percent, 0.0) and near(b.damage_percent, 16.0) and not a.armed, "SO COUNTER: a longer window (hit at 0.5 s) and a 16 hook: took %.1f gave %.1f" % [a.damage_percent, b.damage_percent])
		# ---- pips are lost with a stock ----
		await place(a, b, 1.12, face)
		await land(a, b, face, "BARK"); await land(a, b, face, "JAB")
		var had: int = a.pips
		a.lose_stock(); await ticks(3)
		check(had == 2 and a.pips == 0 and not a._pips[0].visible and a._words.is_empty(), "losing a stock clears the pips: had %d now %d" % [had, a.pips])
		# ---- Tyson Counter: the window ----
		for row in [[1, false], [9, true], [22, true], [29, false]]:
			await place(a, b, 1.12, face)
			key(KEY_S, true); key(KEY_G, true)
			for t in row[0]:
				await ticks(1)
				if t == 2: key(KEY_G, false); key(KEY_S, false)
			var flashing: bool = a._meshes[0].material_overlay != null
			a.receive_hit(10, Vector3(-face, 0.4, 0), 6.0)
			key(KEY_G, false); key(KEY_S, false)
			await ticks(4)
			var slipped: bool = a.move_name == "Counter Hook"
			await ticks(50)
			if row[1]: check(slipped and flashing and a.damage_percent == 0 and near(b.damage_percent, 15.0) and a.move_name == "", "hit %d ticks into the counter: he slips it and hooks for 15: took %.1f gave %.1f flashing %s" % [row[0], a.damage_percent, b.damage_percent, flashing])
			else: check(not slipped and not flashing and near(a.damage_percent, 10.0) and b.damage_percent == 0, "hit %d ticks into the counter: outside the window, he is hit: took %.1f gave %.1f" % [row[0], a.damage_percent, b.damage_percent])
		await place(a, b, 1.12, face)
		await counter(); await ticks(6)
		a.receive_hit(2, Vector3(-face, 0.4, 0), 6.0); await ticks(50)
		check(near(b.damage_percent, 9.0), "a weak hit still earns a 9 hook: %.1f" % b.damage_percent)
		await place(a, b, 5.0, face)
		await counter(); await ticks(40)
		check(a.move_name == "" and a.attack_cooldown <= 0, "a counter nobody hits is over in 0.6 s")
		# ---- Super Doge Punch: no hold, and it works in the air ----
		await place(a, b, 6.0, face)
		key(KEY_G, true); await ticks(40)
		var threw: bool = a.move_name == "Super Doge Punch" and a.move_clock > 0.43
		await ticks(30); key(KEY_G, false)
		check(threw and a.move_name == "" and not a.charging, "holding G changes nothing: one press, one punch, 0.92 s")
		await place(a, b, 1.9, face, 2.2); b.set_physics_process(false); b.position.y = 2.2
		var top: float = a.global_position.y
		await special_key(0)
		var drop := 0.0
		for i in 60:
			await ticks(1)
			if a.move_name == "Super Doge Punch" and a.move_clock < 0.40: drop = maxf(drop, top - a.global_position.y)
		b.set_physics_process(true)
		check(a.last_move == "Super Doge Punch" and near(b.damage_percent, 20.0) and drop < 0.9, "Super Doge Punch in the air: he hangs (drops %.2f m in the wind-up) and it lands for %.1f" % [drop, b.damage_percent])
		await place(a, b, 5.0, face)
		await special_key(0); await ticks(12)
		a.receive_hit(5, Vector3(-face, 0.4, 0), 5.0); await ticks(40)
		check(a.move_name == "" and b.damage_percent == 0 and not a._badge.visible, "a hit during the wind-up stops the punch")
		# ---- Flying Tackle ----
		await place(a, b, 7.0, face)
		var from: float = a.global_position.x
		await special_key(fwd(face)); await ticks(50)
		var went := absf(a.global_position.x - from)
		check(went > 3.6 and went < 5.6 and a.move_name == "", "Flying Tackle travels %.2f m and is over in 0.64 s" % went)
		await place(a, b, 7.0, face); a.position.y = 6.0; a.velocity = Vector3.ZERO; await ticks(2)
		await special_key(fwd(face)); await ticks(45)
		var first: String = a.last_move; a.last_move = ""
		await special_key(fwd(face)); await ticks(5)
		check(first == "Flying Tackle" and a.move_name == "" and a.last_move == "" and a.tackle_spent, "one Flying Tackle per airtime")
		await ticks(90)
		await special_key(fwd(face)); await ticks(5)
		check(a.move_name == "Flying Tackle", "landing gives the tackle back")
		await ticks(60)
		# ---- normals: misses, behind, the string's buffer, interruption, running attack ----
		for dir in [0, 1, KEY_W, KEY_S]:
			await place(a, b, 3.4, face)
			await hit(fwd(face) if dir == 1 else dir); await ticks(40)
			check(b.damage_percent == 0, "%s misses at 3.4" % a.last_move)
		await place(a, b, -1.0, face)
		await hit(0); await ticks(30)
		check(b.damage_percent == 0, "JAB does not hit behind him")
		await place(a, b, 6.0, face)
		await hit(0, 2); await ticks(40)
		check(a.last_move == "JAB" and a.attack_cooldown <= 0 and a.move_name == "", "one tap is one jab and control is back in 0.26 s")
		await place(a, b, 6.0, face)
		for i in 3: await hit(0, 2)
		await ticks(80)
		check(a.last_move == "HOOK" and a.move_name == "", "three fast taps give three punches, no more: %s" % a.last_move)
		await place(a, b, 6.0, face)
		var order := []
		for i in 6:
			await hit(0, 2)
			for t in 24:
				await ticks(1)
				if a.move_name == "" : break
			order.append(a.last_move); await ticks(9)      # each press 9 ticks AFTER the last punch ended
		check(order == SIX, "a press up to 0.24 s after a punch ends still carries the string on: %s" % [order])
		await place(a, b, 6.0, face)
		await hit(0, 2); await ticks(34)
		await hit(0, 2); await ticks(30)
		check(a.last_move == "JAB", "after 0.3 s the string starts again from the jab: %s" % a.last_move)
		await place(a, b, 6.0, face)
		await hit(0, 2); await ticks(20)
		await hit(fwd(face)); await ticks(40)
		check(a.last_move == "SHAKE", "side + F after a jab is Shake, not the cross: %s" % a.last_move)
		await place(a, b, 1.12, face)
		key(KEY_F, true); await ticks(2); key(KEY_F, false)
		a.receive_hit(9, Vector3(-face, 0.4, 0), 6.0); await ticks(12)
		check(a.move_name == "" and b.damage_percent == 0, "a hit interrupts his strike")
		await place(a, b, 5.0, face); key(fwd(face), true)
		for i in 60:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) < 2.1: break
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(24)
		check(a.last_move == "SHOULDER CHECK" and near(b.damage_percent, 10.0), "running attack is Shoulder Check, dmg %.1f did %s" % [b.damage_percent, a.last_move])
		# ---- Air Punch: one forward hit, no rear hit ----
		for side in [1.0, -1.0]:
			# Isolate the falling punch from the previous Shoulder Check's residual body push.
			await launch("doge_v2", "teknium")
			a = arena.fighters[0]; b = arena.fighters[1]
			await place(a, b, 1.12 * side, face, 1.60)
			check(absf(a.position.x + 1.12 * side * face) < 0.01 and a.velocity.y < 0 and b.is_grounded(), "falling punch starts at intended gap over grounded target")
			await hit(0); await ticks(40)
			check(a.last_move == "AIR PUNCH" and near(b.damage_percent, 8.0 if side>0 else 0.0), "Air Punch, opponent %s: dmg %.1f" % ["in front" if side > 0 else "behind", b.damage_percent])
			await ticks(40)
		# ---- Sit bounces off a head and lands by itself when it misses ----
		await place(a, b, 0.12, face, 3.0)
		await hit(KEY_S)
		var bounced := false; var dived := false
		for i in 50:
			await ticks(1)
			dived = dived or (a.move_name == "SIT" and a.velocity.y < -11.0)
			bounced = bounced or (b.damage_percent > 0 and a.velocity.y > 6.0)
		check(dived and bounced and near(b.damage_percent, 10.0), "Sit drops, hits for 10 and bounces off: dived %s bounced %s dmg %.1f" % [dived, bounced, b.damage_percent])
		await place(a, b, 6.0, face, 3.0)
		await hit(KEY_S); await ticks(70)
		check(a.last_move == "SIT" and a.move_name == "" and a.is_grounded(), "a missed Sit lands and gets up")
		# ---- all fours, the sprint and the glove ----
		await place(a, b, 5.0, face); key(KEY_S, true); await ticks(40)
		var low: float = a.bone_at("Head").y - a.global_position.y
		var fists: float = minf(a.bone_at("LeftHand").y, a.bone_at("RightHand").y) - a.global_position.y
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(12)
		var jaw_open: float = a.skeleton.get_bone_pose_rotation(a.skeleton.find_bone("mixamorig_Jaw")).angle_to(a.skeleton.get_bone_rest(a.skeleton.find_bone("mixamorig_Jaw")).basis.get_rotation_quaternion())
		await ticks(30)
		var after: float = a.bone_at("Head").y - a.global_position.y
		key(KEY_S, false); await ticks(30)
		check(low < 1.05 and fists < 0.20 and after < 1.05 and a.last_move == "BARK" and jaw_open > 0.25, "all fours: head %.2f m, fists %.2f m off the floor, jaw opens %.2f rad for the bark, still down after it (%.2f)" % [low, fists, jaw_open, after])
		await place(a, b, 7.0, face)
		key(fwd(face), true); await ticks(3); key(fwd(face), false); await ticks(3); key(fwd(face), true); await ticks(24)
		var bound: float = a.poses.gallop_weight; var pace: float = absf(a.velocity.x)
		key(fwd(face), false); await ticks(40)
		check(bound > 0.95 and pace > 10.5 and a.poses.gallop_weight < 0.05, "the sprint drops to all fours: weight %.2f at %.1f m/s, up again when he stops" % [bound, pace])
		await place(a, b, 7.0, face)
		key(fwd(face), true); await ticks(26)
		var glove: float = a.bone_at("RightHand").distance_to(a.bone_at("Head"))
		key(fwd(face), false); await ticks(40)
		check(glove > 0.50 and a.poses.gallop_weight < 0.05, "running: the near arm swings free (%.2f m from his head)" % glove)
	# a real attack into a real counter
	await launch("doge_v2", "gottz")
	a = arena.fighters[0]; b = arena.fighters[1]
	await place(a, b, 1.12, 1)
	await counter(); await ticks(3)
	b.basic_attack(Vector2.ZERO, false); await ticks(50)
	check(a.damage_percent == 0 and near(b.damage_percent, 9.0) and a.counters == 1, "a real Swat into the counter: took %.1f gave %.1f" % [a.damage_percent, b.damage_percent])
	await launch("doge_v2", "teknium")
	a = arena.fighters[0]; b = arena.fighters[1]
	# recovery
	await place(a, b, 6.0, 1)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var bottom: float = a.global_position.y; var peak := bottom
	await special_key(KEY_W)
	var burning := false
	for i in 40:
		await ticks(1); peak = maxf(peak, a.global_position.y); burning = burning or a._flame.visible
	check(peak - bottom > 2.4 and peak - bottom < 4.2 and burning, "Flame Uppercut rises %.2f m, burning %s" % [peak - bottom, burning])
	await ticks(90)
	a.armed = true; a.pips = 5
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	bottom = a.global_position.y; var big_peak := bottom
	await special_key(KEY_W)
	for i in 50:
		await ticks(1); big_peak = maxf(big_peak, a.global_position.y)
	check(big_peak - bottom > peak - 2.0 + 0.8, "VERY FLAME rises higher: %.2f m" % (big_peak - bottom))
	await ticks(90)
	# up air, planted feet, cleanup
	await place(a, b, 6.0, 1); b.set_physics_process(false)
	a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 5.1, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 30:
		if i == 3: key(KEY_W, false); key(KEY_F, false)
		b.global_position = a.global_position + Vector3(0.1, 2.1, 0); await ticks(1)
	b.set_physics_process(true)
	check(a.last_move == "SNAP" and near(b.damage_percent, 8.0), "SNAP overhead, dmg %.1f" % b.damage_percent)
	await place(a, b, 5, 1); await ticks(30)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.07, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await ticks(60)
	check(a.fx.active_count() == 0 and not a._flame.visible and not a._badge.visible and a._words.is_empty(), "effects clean themselves up: %d" % a.fx.active_count())
	key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(30)
	check(a.accepted_taunt.active, "the taunt starts")
	await ticks(200)
	await air_and_landing()
	await launch("doge_v2", "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	var used := {}; var dealt := 0.0; var before := 0.0; var most := 0
	for i in 3600:
		await ticks(1); used[a.last_move] = true; most = maxi(most, a.pips)
		dealt += maxf(0.0, b.damage_percent - before); before = b.damage_percent
		if b.damage_percent > 60 or i % 900 == 899:
			b.reset_fighter(Vector3(1, 0, 0), true); before = 0.0
	used.erase("")
	check(dealt > 10, "CPU lands hits: %.1f with %s, most pips %d" % [dealt, used.keys(), most])
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("DOGE_V2_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
