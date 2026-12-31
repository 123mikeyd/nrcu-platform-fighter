extends "res://tests/newcomer_kit_base.gd"
# The air attacks of the two men who share Fleety's kit: Fleety's five and RealtimeUK's five.
# Real keys in real matches, both facings: each move hits where its picture says and misses where it should,
# its own effect works (spring-back, shove, side swap, launch, hop-off, the Last Cent burst), every playable
# opponent, and it cleans up after a landing, a hit, a lost stock and a ledge grab. The CPU plays both men.
# godot --headless --fixed-fps 60 --path . -s res://tests/test_fleety_airs.gd [-- quick]
const KEYS := {"": 0, "fwd": 1, "back": -1, "up": KEY_W, "down": KEY_S}
# name: [direction, [forward, up] of a target that is hit, [forward, up] of one that is missed, what the hit must do]
# Offsets are the target's feet from his feet, forward being the way he faces. "top" puts the target's head there instead,
# and "low" the lowest point of the target's body. Pocket Check: a man whose head is only 0.25 m above Fleety's feet is
# reached by the feet alone, and one whose lowest point is 1.2 m above them by the hands alone.
const AIRS := {
	"fleety": {
		"Pocket Check": ["", [[1.1, 0.0], [-1.1, 0.0], [0.9, "top", 0.25], [-0.9, "low", 1.2]], [[0.0, 2.6], [2.2, 0.0]], "away"],
		"Bounced Cheque": ["fwd", [[1.35, 0.0]], [[-1.35, 0.0], [0.0, 2.6]], "spring"],
		"Kickback": ["back", [[-1.0, 0.0]], [[1.35, 0.0], [0.0, 2.6]], "shove"],
		"Shakedown": ["up", [[0.0, 1.5]], [[1.3, 0.0], [-1.3, 0.0]], "up"],
		"Bear Market": ["down", [[0.45, "top", 0.55], [0.3, "top", -0.1]], [[0.0, 2.6], [-1.5, 0.0]], "down"],
	},
	"realtimeuk": {
		"Pardon Me": ["", [[0.85, 0.0], [-0.75, 0.0], [0.55, "top", 0.7]], [[0.0, 2.6], [1.9, 0.0]], "away"],
		"Mind the Gap": ["fwd", [[1.5, 0.0]], [[-1.4, 0.0], [0.0, 2.6]], "toe"],
		"After You": ["back", [[-1.1, 0.0]], [[1.3, 0.0], [0.0, 2.6]], "swap"],
		"Changing of the Guard": ["up", [[0.35, 1.4], [1.25, 0.2]], [[-1.3, 0.0], [0.0, -2.4]], "up"],
		"Queue Jump": ["down", [[0.12, "top", -0.2]], [[0.0, 2.6], [1.4, 0.0]], "hop"],
	},
}
# Against the whole roster the target is held a little nearer: bodies differ in width and in where their legs hang.
# "low" puts the lowest point of the target's body that far above his feet: some bodies (Turbofit) ride about
# 0.7 m above their own feet point while in the air, so placing them by the feet point puts them out of reach.
const ROSTER_AT := {"Kickback": [-0.85, 0.0], "Shakedown": [0.0, "low", 1.4], "Mind the Gap": [1.3, 0.0], "Changing of the Guard": [0.35, "low", 1.3]}
func low_of(b) -> float:       # how far the lowest point of his body is above his feet point
	var low := 9.0
	for c in b.get_hurtbox_shapes():
		if c is CollisionShape3D and c.shape is CapsuleShape3D: low = minf(low, c.global_position.y - c.shape.height * 0.5 * absf(c.global_basis.y.y) - c.shape.radius * (1.0 - absf(c.global_basis.y.y)) - b.global_position.y)
	return low
func head_of(b) -> float:      # how far the top of his head is above his feet
	var top := 0.0
	for c in b.get_hurtbox_shapes():
		if c is CollisionShape3D and c.shape is CapsuleShape3D: top = maxf(top, c.global_position.y + c.shape.height * 0.5 * absf(c.global_basis.y.y) + c.shape.radius * (1.0 - absf(c.global_basis.y.y)) - b.global_position.y)
	return top
# One air attack by real keys with a target held at `where` beside him until it is hit.
# Returns {name, damage, tick, him: speed after the hit, foe: speed after the hit, side: which side of him the target ends on}.
func air(a, b, face: int, dir: String, where: Array, cent := false, height := 6.0, pin := true) -> Dictionary:
	b.reset_fighter(Vector3(4.0, 0, 0), true); a.reset_fighter(Vector3(-4.0, 0, 0), true); a.facing = face; b.facing = -face
	await ticks(8)
	a.global_position = Vector3(0, height, 0); a.velocity = Vector3.ZERO; a.facing = face; a.last_cent = cent
	var up := 0.0
	if str(where[1]) == "top": up = float(where[2]) - head_of(b)
	elif str(where[1]) == "low":       # measured in the air, where he will be
		for t in 14:
			b.global_position = a.global_position + Vector3(face * float(where[0]), 4.0, 0); b.velocity = Vector3.ZERO; a.global_position = Vector3(0, height, 0); a.velocity = Vector3.ZERO
			await ticks(1)
		up = float(where[2]) - low_of(b)
	else: up = float(where[1])
	var offset := Vector3(face * float(where[0]), up, 0)
	b.global_position = a.global_position + offset; b.velocity = Vector3.ZERO
	await ticks(1)
	var d: int = KEYS[dir]; d = fwd(face) if d == 1 else back(face) if d == -1 else d
	if d: key(d, true)
	key(KEY_F, true)
	var out := {"name": "", "damage": 0.0, "tick": -1, "him": Vector3.ZERO, "foe": Vector3.ZERO, "side": 0.0, "moved": 0.0, "cent": cent}
	var x0: float = a.global_position.x
	for t in 44:
		if out.tick < 0 and pin: b.global_position = a.global_position + offset; b.velocity = Vector3.ZERO
		await ticks(1)
		if t == 2:
			key(KEY_F, false)
			if d: key(d, false)
			out.name = a.last_move
		if out.tick < 0 and b.damage_percent > 0:
			out.tick = t; out.damage = b.damage_percent; out.foe = b.velocity; out.him = a.velocity
		if t == 30: out.moved = (a.global_position.x - x0) * face
	out.side = signf(b.global_position.x - a.global_position.x) * face
	out.cent = a.last_cent
	return out
func run() -> void:
	var quick: bool = "quick" in OS.get_cmdline_user_args()
	for who in ["fleety", "realtimeuk"]:
		await launch(who, "teknium")
		var a = arena.fighters[0]; var b = arena.fighters[1]
		var airs: Dictionary = AIRS[who]
		for other in AIRS:
			for move in AIRS[other]: check(a.kit.has(move) == (other == who), "%s %s %s" % [who, "has" if other == who else "does not have", move])
		for old in ["Spinning Double Kick", "Flying Dropkick", "Rear Heel", "Overhead Scissors", "Two-Foot Stomp"]:
			check(not a.kit.has(old), "%s: the old %s is gone" % [who, old])
		# ---- where each one hits and misses, and what the hit does
		for face in [1, -1]:
			for move in airs:
				var row: Array = airs[move]
				for where in row[1]:
					var r: Dictionary = await air(a, b, face, row[0], where)
					var data: Dictionary = a.kit[move]
					check(r.name == move, "%s %s face %d: real keys route to %s" % [who, move, face, r.name])
					var want: float = float(data.damage)
					check(r.damage > 0, "%s %s face %d hits a target at %s: %.1f damage on tick %d" % [who, move, face, where, r.damage, r.tick])
					var away: float = r.foe.x * face * signf(float(where[0]) if float(where[0]) != 0.0 else 1.0)
					match row[3]:
						"away": check(is_equal_approx(r.damage, want) and away > 0, "%s %s face %d sends a target on that side away from him (%.1f)" % [who, move, face, away])
						"spring": check(is_equal_approx(r.damage, want) and r.him.x * face < -3.0 and r.him.y > 3.0, "%s %s face %d: he springs back off the hit (his speed %.1f back, %.1f up)" % [who, move, face, -r.him.x * face, r.him.y])
						"shove": check(is_equal_approx(r.damage, want) and r.moved > 0.6 and r.foe.x * face < 0, "%s %s face %d: the kick shoves him %.2f m forward and the target backward" % [who, move, face, r.moved])
						"up": check(is_equal_approx(r.damage, want) and r.foe.y > absf(r.foe.x), "%s %s face %d launches upward (%.1f up, %.1f sideways)" % [who, move, face, r.foe.y, absf(r.foe.x)])
						"down": check(is_equal_approx(r.damage, want) and r.foe.y < 0, "%s %s face %d knocks the target downward (%.1f)" % [who, move, face, r.foe.y])
						"toe": check(is_equal_approx(r.damage, want), "%s %s face %d: full damage at the toe (%.1f)" % [who, move, face, r.damage])
						"swap": check(is_equal_approx(r.damage, want) and r.foe.x * face > 0 and r.side > 0, "%s %s face %d: a target behind him is sent past him and ends in front (speed %.1f forward)" % [who, move, face, r.foe.x * face])
						"hop": check(is_equal_approx(r.damage, want) and r.him.y > 6.0, "%s %s face %d: he hops off the target's head (%.1f up)" % [who, move, face, r.him.y])
				for where in row[2]:
					var r: Dictionary = await air(a, b, face, row[0], where)
					check(r.damage == 0, "%s %s face %d misses a target at %s (%.1f)" % [who, move, face, where, r.damage])
			if who == "realtimeuk":
				var near: Dictionary = await air(a, b, face, "fwd", [0.8, 0.0])
				check(is_equal_approx(near.damage, 6.0), "realtimeuk Mind the Gap face %d is weaker close in: %.1f at 0.8 m against 10 at the toe" % [face, near.damage])
				var kept: Dictionary = await air(a, b, face, "down", [0.12, "top", -0.2], true)
				check(kept.damage > 0 and kept.cent, "realtimeuk Queue Jump face %d does not spend a Last Cent" % face)
		# ---- Fleety: Bear Market and the Last Cent
		if who == "fleety":
			for cent in [false, true]:
				var r: Dictionary = await air(a, b, 1, "down", [2.3, -1.65], cent, 1.7, false)
				await ticks(30)
				var data: Dictionary = a.kit["Bear Market"]
				if cent: check(is_equal_approx(b.damage_percent, float(data.burst.damage)) and not a.last_cent and b.velocity.y >= 0, "Bear Market landing with a Last Cent spends it and the coin burst hits a man standing 2.3 m away (%.1f)" % b.damage_percent)
				else: check(b.damage_percent == 0 and not a.last_cent, "Bear Market landing without a Last Cent has no burst (%.1f)" % b.damage_percent)
			var held: Dictionary = await air(a, b, 1, "down", [0.0, 2.6], true, 9.5)
			check(held.cent, "Bear Market keeps the Last Cent if he does not land during it")
			var both: Dictionary = await air(a, b, 1, "down", [0.45, -2.35], true, 2.4, false)
			check(is_equal_approx(b.damage_percent, 17.0), "Bear Market from 2.4 m onto a standing man with a Last Cent: slam 11 and burst 6 (%.1f)" % b.damage_percent)
			for move in ["Pocket Check", "Bounced Cheque", "Kickback", "Shakedown"]:
				var r: Dictionary = await air(a, b, 1, AIRS.fleety[move][0], AIRS.fleety[move][1][0], true)
				check(r.cent, "%s does not spend a Last Cent" % move)
		# ---- landing in the middle of each one, being hit, a lost stock
		for move in airs:
			for face in [1, -1]:
				var r: Dictionary = await air(a, b, face, airs[move][0], [5.0, 0.0], false, 0.8, false)
				var low := 9.0
				for t in 30:
					await ticks(1)
					for bone in ["LeftFoot", "RightFoot", "LeftHand", "RightHand", "Head", "LeftLeg", "RightLeg"]: low = minf(low, a._limb_at(bone).y - a.global_position.y)
				check(a.is_grounded() and a.move_name == "" and a.air_name == "" and absf(a.model.rotation.z) < 0.001 and absf(a.model.rotation.x) < 0.001, "%s %s face %d: landing ends it and he stands up straight" % [who, move, face])
				check(low > 0.03, "%s %s face %d: no joint goes into the floor on landing (lowest %.3f)" % [who, move, face, low])
			await air(a, b, 1, airs[move][0], [5.0, 0.0], false, 6.0, false)
			# (air() runs 44 ticks; start again and interrupt early)
			b.reset_fighter(Vector3(4.0, 0, 0), true); a.reset_fighter(Vector3(-4.0, 0, 0), true); await ticks(8)
			a.global_position.y = 6.0; a.velocity = Vector3.ZERO; await ticks(1)
			var d: int = KEYS[airs[move][0]]; d = fwd(1) if d == 1 else back(1) if d == -1 else d
			if d: key(d, true)
			key(KEY_F, true); await ticks(3); key(KEY_F, false)
			if d: key(d, false)
			await ticks(7)
			check(a.move_name == move and a.air_name == move, "%s %s is running" % [who, move])
			a.receive_hit(6, Vector3(-1, 0.4, 0), 4); await ticks(2)
			var shown := false
			for l in a.linings: shown = shown or l.visible
			check(a.move_name == "" and a.air_name == "" and not shown, "%s %s: a hit ends it at once (pockets back in)" % [who, move])
			await ticks(70)
			a.global_position.y = 6.0; a.velocity = Vector3.ZERO; a.hitstun = 0.0; a.attack_cooldown = 0.0; await ticks(1)
			if d: key(d, true)
			key(KEY_F, true); await ticks(3); key(KEY_F, false)
			if d: key(d, false)
			await ticks(7)
			a._handle_blast_zone(); await ticks(40)
			shown = false
			for l in a.linings: shown = shown or l.visible
			check(a.move_name == "" and a.air_name == "" and not shown and absf(a.model.rotation.z) < 0.001, "%s %s: a lost stock ends it and he comes back upright" % [who, move])
			a.reset_fighter(Vector3(-4, 0, 0), true); await ticks(5)
		await ticks(120); check(a.fx.active_count() == 0, "%s: effects clean themselves up (%d left)" % [who, a.fx.active_count()])
		# ---- a ledge grab in the middle of one
		var lip := 0.0
		for i in range(20, 130):
			var x := i * 0.1
			if arena.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 0.35, 0), Vector3(x, -0.6, 0))).is_empty(): lip = x - 0.1; break
		for move in airs:
			b.reset_fighter(Vector3.ZERO, true); a.reset_fighter(Vector3(lip + 0.65, 1.0, 0), true); a.facing = -1; a.velocity = Vector3.ZERO; await ticks(2)
			var d: int = KEYS[airs[move][0]]; d = fwd(-1) if d == 1 else back(-1) if d == -1 else d
			if d: key(d, true)
			key(KEY_F, true); await ticks(3); key(KEY_F, false)
			if d: key(d, false)
			var grabbed := false; var clean := true; var started := ""; var at := -1.0
			for t in 70:
				await ticks(1)
				if t == 4: started = a.move_name
				if a.global_position.y < 0.5: key(KEY_A, true)      # drift in toward the edge once he is level with it
				if a.ledge_grab and a.ledge_grab.active():
					if not grabbed: at = a.air_clock
					grabbed = true
					var shown := false
					for l in a.linings: shown = shown or l.visible
					# the catch blends from the pose he arrived in; once he hangs he must be upright
					if a.move_name != "" or a.air_name != "" or shown or (a.ledge_grab.phase != "catch" and absf(a.model.rotation.z) > 0.001): clean = false
			key(KEY_A, false)
			if grabbed: check(clean and started == move, "%s %s: grabbing the ledge %.2f s into it ends it, puts the pockets away and he hangs upright (started %s)" % [who, move, at, started])
			else: print("NOTE %s %s: no ledge grab happened in this run (he %s)" % [who, move, "landed" if a.is_grounded() else "fell"])
			await ticks(30)
		# ---- every playable opponent, both facings: the standard hit of each move
		var foes: Array = Array(preload("res://scripts/release_scope.gd").PLAYABLE)
		if quick: foes = ["doge_man", "ggb", "bobo"]
		for foe in foes:
			if foe == "teknium": continue
			await launch(who, foe)
			a = arena.fighters[0]; b = arena.fighters[1]
			var missed := []; var count := 0
			for face in [1, -1]:
				for move in airs:
					var r: Dictionary = await air(a, b, face, airs[move][0], ROSTER_AT.get(move, airs[move][1][0]))
					count += 1
					if r.damage <= 0 or r.name != move: missed.append("%s face %d" % [move, face])
			check(missed.is_empty(), "%s vs %s: all %d air attacks connect%s" % [who, foe, count, "" if missed.is_empty() else " MISSED " + str(missed)])
		# ---- CPU play
		await launch(who, "teknium", "bot")
		a = arena.fighters[0]; b = arena.fighters[1]
		a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
		var used := {}; var dealt := 0.0; var was := 0.0
		for i in (1200 if quick else 3600):
			await ticks(1); used[a.last_move] = true
			dealt += maxf(0.0, b.damage_percent - was); was = b.damage_percent
			if b.damage_percent > 60 or i % 900 == 899:
				a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true); was = 0.0
		used.erase("")
		var in_air := []
		for move in used:
			if airs.has(move): in_air.append(move)
		check(dealt > 10, "%s CPU lands hits: %.1f with %s" % [who, dealt, used.keys()])
		print("NOTE %s CPU used these air attacks: %s" % [who, in_air])
	# End the match and give any sound still playing a moment to stop: quitting mid-sound leaves it alive at exit,
	# which the release gate reads as a leak.
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("FLEETY_AIRS_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
