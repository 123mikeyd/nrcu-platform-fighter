extends "res://tests/newcomer_kit_base.gd"
# Cthulhu through real keys in real matches: every normal on both sides against every fighter,
# each special, the Figurine's rules, the ink's slow, the tug's pull, recovery limits, cleanup and the CPU.
# Optional: -- <foe id> ...   (a quick run against a few; the rules section always runs)
const ME := "cthulhu"
func stone_key(hold := 3) -> void:
	key(KEY_S, true); key(KEY_G, true); await ticks(hold); key(KEY_G, false); key(KEY_S, false)
# Like place(), but nothing is reset (the Figurine's wait survives).
func spot(a, b, gap: float, face: int, height := 0.0) -> void:
	for i in 120:
		if a.move_name == "" and a.hitstun <= 0 and b.hitstun <= 0 and a.attack_cooldown <= 0 and a.landing_lag <= 0 and a.is_grounded() and not (b.tumble and b.tumble.active): break
		await ticks(1)
	b.position = Vector3(0, 0, 0); b.velocity = Vector3.ZERO; b.damage_percent = 0.0
	a.position = Vector3(-face * 7.0 * signf(gap), 0, 0); a.velocity = Vector3.ZERO
	await ticks(12)
	a.position = Vector3(-face * gap, height if height > 0 else a.position.y, 0); b.position = Vector3(0, b.position.y if b.is_grounded() else 0.0, 0)
	a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO; b.hitstun = 0.0
	a.facing = face; b.facing = -face
	await ticks(1)
# The opponent's own speed over the ground, holding its own direction key (player two: the arrow keys).
func run_speed(b, dir: int, warm := 24, span := 20) -> float:
	var code := KEY_RIGHT if dir > 0 else KEY_LEFT
	key(code, true); await ticks(warm)
	var from: float = b.global_position.x
	await ticks(span)
	var v: float = absf(b.global_position.x - from) / (span / 60.0)
	key(code, false)
	return v
func upright(f) -> bool:
	var r: Node3D = f._visual_root
	return r.global_basis.y.normalized().y > 0.99 and is_equal_approx(absf(r.scale.x), 1.0) and r.scale.y > 0.99
# ---------------- the look of the wait: helpers ----------------
func skin_is_stone(f) -> bool:      # the statue's material is on his body (false: he is drawn by his own)
	return f._skins[0][0].get_surface_override_material(f._skins[0][1]) == f._stone_mat
func own_skin(f) -> bool:
	return f._skins[0][0].get_surface_override_material(f._skins[0][1]) == f._skins[0][2]
func amount(f) -> float:            # what the shader is really told: the share of him drawn as stone
	var told = f._stone_mat.get_shader_parameter("amount")
	return float(told) if told != null else -1.0
func head_top(f) -> float:          # the top of his head in the world: the highest of his receiving capsules and of his mesh's crown
	var top: float = (f.model.global_transform * Vector3(0, f._crown, 0)).y
	for shape in f.get_hurtbox_shapes():
		if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
		var cap := shape.shape as CapsuleShape3D
		var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
		top = maxf(top, maxf(shape.to_global(half).y, shape.to_global(-half).y) + cap.radius)
	return top
# Everything of his that is visible and drawn above the top of his head, by name. His own body is not
# counted and the shared player tag is allowed. The flakes that fall off his stone (and the passing sparks of
# the shared effect pool) stay where they were shed: a flake counts if it starts above his head (as his head
# was on the tick it was shed, or the tick before) or if it rises. One he has ducked or dropped away from
# since is not over his head.
var top_before := [-1, -1.0e9]      # [physics tick, the top of his head then]
func over_head(f) -> Array:
	var now: int = Engine.get_physics_frames()
	var top := head_top(f) + 0.02
	var start_top: float = maxf(top, float(top_before[1]) + 0.02) if int(top_before[0]) == now - 1 or int(top_before[0]) == now else top
	if int(top_before[0]) != now: top_before = [now, top - 0.02]
	var bad := []
	for n in f.find_children("*", "", true, false):
		if not (n is VisualInstance3D) or not n.is_visible_in_tree() or n.name == "PlayerLabel": continue
		if n == f.model or f.model.is_ancestor_of(n) or n == f.fx or f.fx.is_ancestor_of(n): continue
		if n.has_meta("shed"):      # a flake of his stone
			var from: Vector3 = n.get_meta("from"); var to: Vector3 = n.get_meta("to")
			if (int(n.get_meta("shed")) >= now - 1 and from.y + 0.05 > start_top) or to.y > from.y + 0.001: bad.append("%s shed at %.2f m, falling to %.2f m" % [n.name, from.y - f.global_position.y, to.y - f.global_position.y])
			continue
		var y := -1.0e9
		if n is Label3D:
			if n.text != "": y = n.global_position.y
		elif n is GeometryInstance3D: y = (n.global_transform * n.get_aabb()).end.y
		if y > top: bad.append("%s at %.2f m" % [n.name, y - f.global_position.y])
	for item in f.fx.live:
		var size: float = maxf(maxf(item.s0.x, item.s0.y), maxf(item.s1.x, item.s1.y)) if item.kind != "puff" else maxf(item.s0.y, item.s1.y)
		var fresh: bool = item.age <= 0.0171
		if (fresh and item.at.y + size > start_top) or (item.to.y > item.at.y + 0.001 and item.to.y + size > top): bad.append("effect %s from %.2f to %.2f m" % [item.kind, item.at.y + size - f.global_position.y, item.to.y + size - f.global_position.y])
	return bad
func note(list: Array, found: Array) -> void:
	for x in found:
		if not x in list: list.append(x)
# Through the rest of a wait, every tick: the stone on him is the wait's share, the shader is told the same, and nothing is over his head.
# Returns [followed every tick, fell every tick it was counted, ticks taken, things seen over his head].
func follow_wait(f, limit := 400, quiet_from := 0) -> Array:
	var wait: float = float(f.kit.figurine.wait)
	var followed := true; var fell := true; var n := 0; var over := []
	while f.stone_wait > 0.0 and n < limit:
		var last: float = f.stone_wait
		await ticks(1); n += 1
		var share: float = f.stone_wait / wait
		followed = followed and absf(f.stone_look - share) < 0.0001 and absf(amount(f) - share) < 0.0001 and (skin_is_stone(f) or share == 0.0)
		fell = fell and (f.stone_wait < last or f.stone_wait == last)
		if n >= quiet_from: note(over, over_head(f))
	return [followed, fell, n, over]
func look_part() -> void:
	for face in [1, -1]:
		await launch(ME, "teknium")
		var a = arena.fighters[0]; var b = arena.fighters[1]
		var wait: float = float(a.kit.figurine.wait)
		# ---- the old read-out is gone, not hidden ----
		check(not a.has_node("FigurineWait") and a.find_children("FigurineWait*", "", true, false).is_empty() and not ("_tag" in a) and not ("_bar" in a) and not ("_chip" in a) and not a.has_method("_quad"),
			"face %d: the bar and chip over his head are gone, not hidden: no FigurineWait node, no _tag, _bar or _chip, no _quad" % face)
		await place(a, b, 5.0, face); await ticks(40)
		var tag = a.get_node("PlayerLabel")
		var seen: Array = over_head(a)
		check(seen.is_empty() and a.stone_look == 0.0 and own_skin(a) and tag.is_visible_in_tree() and tag.global_position.y > head_top(a),
			"face %d at rest: nothing of his is drawn above the top of his head (%.2f m) but the shared player tag, and no stone is on him %s" % [face, head_top(a) - a.global_position.y, seen])
		# ---- the statue: all stone ----
		key(KEY_S, true); key(KEY_G, true)
		var full := true; var held := 0; seen = []
		for i in 150:
			await ticks(1)
			if not a.stone: break
			held += 1
			full = full and a.stone_look == 1.0 and amount(a) == 1.0 and skin_is_stone(a) and a._base.visible and a._stone_mat.shader == a._statue_shader
			if i >= 20: note(seen, over_head(a))
		key(KEY_G, false); key(KEY_S, false)
		check(held >= 88 and full and seen.is_empty(), "face %d the statue (%.2f s): he is all stone (1.0) on his base, and nothing is over his head %s" % [face, held / 60.0, seen])
		# ---- the tick it ends: still all stone, and the wait starts from full ----
		check(not a.stone and a.stone_wait == wait and a.stone_look == 1.0 and amount(a) == 1.0 and skin_is_stone(a) and not a._base.visible,
			"face %d the tick the statue ends: the stone is still all on him (%.3f), the base is gone, %.1f s to wait" % [face, a.stone_look, a.stone_wait])
		# ---- the statue is drawn by stone.gdshader as it is; the wait by the same code lit like his own material ----
		var file_code: String = a._statue_shader.code; var wear_code: String = a._wear_shader.code
		var own_mat = a._skins[0][2]
		check(a._statue_shader.resource_path == "res://newcomers/cthulhu/stone.gdshader" and a._stone_mat.shader == a._wear_shader and wear_code != file_code
			and wear_code == file_code.replace("render_mode cull_back;", "render_mode cull_back, diffuse_burley, specular_schlick_ggx;") and file_code.count("render_mode") == 2
			and own_mat is StandardMaterial3D and own_mat.diffuse_mode == BaseMaterial3D.DIFFUSE_BURLEY and own_mat.specular_mode == BaseMaterial3D.SPECULAR_SCHLICK_GGX
			and is_equal_approx(own_mat.roughness, 0.85) and own_mat.metallic == 0.0 and is_equal_approx(own_mat.metallic_specular, 0.5),
			"face %d the statue was drawn by stone.gdshader as it is; the wait is drawn by the same code with one line changed, so that it is lit like his own material (Burley, roughness %.2f, specular %.1f)" % [face, own_mat.roughness if own_mat is StandardMaterial3D else -1.0, own_mat.metallic_specular if own_mat is StandardMaterial3D else -1.0])
		# ---- it falls through the wait and is zero on the tick the wait is over ----
		var cues: int = a.ready_cues; var shed: int = a.flakes
		var marks := []
		var followed := true; var n := 0; var last_look := 1.0; var strictly := true; seen = []
		while a.stone_wait > 0.0 and n < 400:
			await ticks(1); n += 1
			var share: float = a.stone_wait / wait
			followed = followed and absf(a.stone_look - share) < 0.0001 and absf(amount(a) - share) < 0.0001 and (skin_is_stone(a) or share == 0.0)
			strictly = strictly and a.stone_look < last_look
			last_look = a.stone_look
			if n >= 21: note(seen, over_head(a))
			if n % 45 == 0: marks.append("%.2f s left: %.2f" % [a.stone_wait, a.stone_look])
		check(followed and strictly and n >= 179 and n <= 181 and seen.is_empty() and a.flakes - shed >= 15,
			"face %d through the wait: the stone on him is the wait's share on every one of %d ticks and less each tick %s, %d flakes fall from its edge, nothing over his head %s" % [face, n, marks, a.flakes - shed, seen])
		check(a.stone_wait == 0.0 and a.stone_look == 0.0 and amount(a) == 0.0 and a.ready_cues == cues + 1,
			"face %d the tick the wait is over: no stone is left on him (%.3f) and he gives his one ready cue" % [face, a.stone_look])
		seen = []
		for i in 16:
			await ticks(1); note(seen, over_head(a))
		check(own_skin(a) and a.stone_look == 0.0 and a.ready_cues == cues + 1 and seen.is_empty() and not a._base.visible, "face %d a moment later he is drawn by his own material again, and the cue put nothing over his head %s" % [face, seen])
		# ---- down + G just before the last stone goes is refused, and the body says so; just after, it works ----
		await stone_key(3)
		for i in 60:
			await ticks(1)
			if not a.stone and a.stone_wait > 0.0: break
		while a.stone_wait > 0.101: await ticks(1)
		var duds: int = a.duds; var count: int = a.stone_count; var look_then: float = a.stone_look; var left_then: float = a.stone_wait; shed = a.flakes
		key(KEY_S, true); key(KEY_G, true)
		var flashed := 0.0; var shook := 0.0; seen = []
		for i in 3:
			await ticks(1)
			flashed = maxf(flashed, float(a._stone_mat.get_shader_parameter("flash"))); shook = maxf(shook, (a._stone_mat.get_shader_parameter("shake") as Vector3).length())
			note(seen, over_head(a))
		key(KEY_G, false); key(KEY_S, false)
		check(a.duds == duds + 1 and a.stone_count == count and not a.stone and look_then > 0.0 and a.stone_look > 0.0 and skin_is_stone(a),
			"face %d just before: with %.2f s to go (stone %.3f) down + G is refused" % [face, left_then, look_then])
		check(flashed > 0.5 and shook > 0.01 and a.flakes - shed >= 3 and seen.is_empty(), "face %d the refused press shows on his body: the stone left on him flashes (%.2f), he shudders (%.3f m, picture only) and sheds %d flakes; nothing over his head %s" % [face, flashed, shook, a.flakes - shed, seen])
		while a.stone_wait > 0.0: await ticks(1)
		var none: bool = a.stone_look == 0.0 and amount(a) == 0.0
		key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false)
		check(none and a.stone and a.stone_count == count + 1 and a.stone_look == 1.0 and skin_is_stone(a) and a.duds == duds + 1,
			"face %d just after: on the tick the stone reads 0.000 down + G works again and he is all stone" % face)
		var live: bool = a._glint > 0.0 or a._shrug > 0.0 or a._nag > 0.0
		check(live and a._stone_mat.shader == a._statue_shader and float(a._stone_mat.get_shader_parameter("glint")) == 0.0 and (a._stone_mat.get_shader_parameter("shake") as Vector3) == Vector3.ZERO
			and is_equal_approx(float(a._stone_mat.get_shader_parameter("flash")), a._flash * 0.7),
			"face %d a statue begun while the ready blink and the refused-press shudder are still running (blink %.2f, shudder %.2f s left) is drawn as the statue always was: no blink, no shudder, only its own flash" % [face, a._glint, a._nag])
		for i in 60:
			await ticks(1)
			if not a.stone: break
		var rest: Array = await follow_wait(a)
		await ticks(16)
		check(rest[0] and own_skin(a) and float(a._stone_mat.get_shader_parameter("flash")) == 0.0 and (a._stone_mat.get_shader_parameter("shake") as Vector3) == Vector3.ZERO, "face %d and that wait wears off the same way; the flash and the shudder are over" % face)
		# ---- the stone left on him is a look only: a hit and a run in the wait are the same as without it ----
		await place(a, b, 5.0, face)
		a.hit_source = b
		a.receive_contact_hit(3.0, Vector3(-face, 0.2, 0), 1.0, a.global_position + Vector3(0, 0.7, 0), "body")
		var plain_took: float = a.damage_percent; var plain_stun: float = a.hitstun
		var from: Vector3 = a.global_position; var plain_moved := 0.0
		for i in 30:
			await ticks(1); plain_moved = maxf(plain_moved, a.global_position.distance_to(from))
		await place(a, b, 7.0, face)
		key(fwd(face), true); await ticks(30)
		var plain_run: float = absf(a.velocity.x)
		key(fwd(face), false); await ticks(30)
		await place(a, b, 5.0, face)
		await stone_key(3)
		for i in 60:
			await ticks(1)
			if not a.stone and a.stone_wait > 0.0: break
		while a.stone_wait > 2.0: await ticks(1)
		var half_stone: float = a.stone_look
		a.hit_source = b
		a.receive_contact_hit(3.0, Vector3(-face, 0.2, 0), 1.0, a.global_position + Vector3(0, 0.7, 0), "body")
		var took: float = a.damage_percent; var stun: float = a.hitstun
		from = a.global_position; var moved := 0.0; followed = true
		for i in 30:
			await ticks(1); moved = maxf(moved, a.global_position.distance_to(from))
			followed = followed and absf(a.stone_look - a.stone_wait / wait) < 0.0001 and skin_is_stone(a)
		check(half_stone > 0.5 and took == plain_took and stun == plain_stun and is_equal_approx(moved, plain_moved) and followed,
			"face %d a light hit with %.0f %% of him still stone: %.1f damage, hitstun %.2f, moved %.3f m, exactly as without it (%.1f, %.2f, %.3f m); the stone keeps wearing off" % [face, half_stone * 100.0, took, stun, moved, plain_took, plain_stun, plain_moved])
		a.position = Vector3(-face * 7.0, a.position.y, 0); a.velocity = Vector3.ZERO; a.facing = face; await ticks(20)
		var stone_then: float = a.stone_look
		key(fwd(face), true); await ticks(30)
		var run: float = absf(a.velocity.x)
		key(fwd(face), false)
		check(stone_then > 0.1 and is_equal_approx(run, plain_run), "face %d he runs at %.2f m/s with %.0f %% of him still stone, %.2f m/s without" % [face, run, stone_then * 100.0, plain_run])
		rest = await follow_wait(a)
		# ---- a launch in the wait ----
		await place(a, b, 5.0, face)
		await stone_key(3)
		for i in 60:
			await ticks(1)
			if not a.stone and a.stone_wait > 0.0: break
		while a.stone_wait > 2.4: await ticks(1)
		a.damage_percent = 60.0
		a.hit_source = b
		a.receive_contact_hit(15.0, Vector3(-face * 0.25, 1, 0), 5.5, a.global_position + Vector3(0, 0.7, 0), "body")
		var tumbled := false; followed = true; n = 0
		while a.stone_wait > 0.0 and n < 400:
			await ticks(1); n += 1
			tumbled = tumbled or (a.tumble != null and a.tumble.active)
			followed = followed and absf(a.stone_look - a.stone_wait / wait) < 0.0001 and absf(amount(a) - a.stone_look) < 0.0001
		await ticks(40)
		var adrift := 0
		for row in a._chips:
			if row[0].visible: adrift += 1
		check(tumbled and followed and a.stone_look == 0.0 and own_skin(a) and not a._base.visible and a.fx.active_count() == 0 and adrift == 0,
			"face %d launched with stone still on him: it wears off through the tumble as the wait runs, and nothing is left on him or in the air afterwards (%d effects, %d flakes)" % [face, a.fx.active_count(), adrift])
		# ---- a ledge grab in the wait ----
		var edge := Vector3.ZERO
		for l in a.ledge_grab.ledges():
			if l.side == float(face) and absf(l.edge.y) < 0.5 and absf(l.edge.x) > absf(edge.x): edge = l.edge
		await place(a, b, 5.0, face)
		await stone_key(3)
		for i in 60:
			await ticks(1)
			if not a.stone and a.stone_wait > 0.0: break
		while a.stone_wait > 2.5: await ticks(1)
		a.position = Vector3(edge.x + face * 0.45, edge.y + 2.0, 0); a.velocity = Vector3.ZERO
		var hung := false
		for i in 150:
			await ticks(1)
			if a.ledge_grab.active(): hung = true; break
		var wait_at_grab: float = a.stone_wait
		followed = true; seen = []
		for i in 30:
			await ticks(1)
			followed = followed and absf(a.stone_look - a.stone_wait / wait) < 0.0001 and absf(amount(a) - a.stone_look) < 0.0001 and skin_is_stone(a)
			note(seen, over_head(a))
		var wait_hanging: float = a.stone_wait
		key(KEY_W, true); await ticks(3); key(KEY_W, false)
		n = 0
		while (a.stone_wait > 0.0 or a.ledge_grab.active()) and n < 500:
			await ticks(1); n += 1
			followed = followed and absf(a.stone_look - a.stone_wait / wait) < 0.0001 and absf(amount(a) - a.stone_look) < 0.0001
		await ticks(20)
		check(hung and followed and seen.is_empty() and a.stone_look == 0.0 and own_skin(a) and not a.ledge_grab.active(),
			"face %d a ledge grab with stone still on him: the stone stays the wait's share while he hangs (%.2f s left at the grab, %.2f s after hanging 0.5 s) and is gone once the wait has run out; nothing over his head %s" % [face, wait_at_grab, wait_hanging, seen])
		# ---- a lost stock, through the real blast zone, in the wait and in the statue ----
		for as_statue in [false, true]:
			await place(a, b, 5.0, face)
			if as_statue:
				key(KEY_S, true); key(KEY_G, true); await ticks(20)
			else:
				await stone_key(3)
				for i in 60:
					await ticks(1)
					if not a.stone and a.stone_wait > 0.0: break
				while a.stone_wait > 2.0: await ticks(1)
			var look_was: float = a.stone_look; cues = a.ready_cues
			var stocks_before: int = a.stocks
			a.global_position = Vector3(0, -60, 0)
			for i in 600:
				await ticks(1)
				if a.stocks < stocks_before: break
			var at_once: bool = a.stone_look == 0.0 and own_skin(a) and not a._base.visible and a.stone_wait == 0.0 and not a.stone
			key(KEY_G, false); key(KEY_S, false)
			for i in 600:
				await ticks(1)
				if a.controls_enabled and a.global_position.y > -5.0: break
			await ticks(30)
			check(look_was > 0.5 and a.stocks == stocks_before - 1 and at_once and a.stone_look == 0.0 and own_skin(a) and not a._base.visible and a.ready_cues == cues,
				"face %d a stock lost %s (stone %.2f): the stone is off him at once and he comes back as himself, with no cue" % [face, "as the statue" if as_statue else "in the wait", look_was])
		# ---- a new match started in the wait ----
		await place(a, b, 5.0, face)
		await stone_key(3)
		for i in 60:
			await ticks(1)
			if not a.stone and a.stone_wait > 0.0: break
		var before_new: float = a.stone_look
		await launch(ME, "teknium")
		a = arena.fighters[0]; b = arena.fighters[1]
		await ticks(10)
		check(before_new > 0.8 and a.stone_look == 0.0 and own_skin(a) and not a._base.visible and a.stone_wait == 0.0 and a.ready_cues == 0 and over_head(a).is_empty(), "face %d a new match started with stone on him (%.2f): the new one starts as himself" % [face, before_new])
		# ---- a grab in the wait: Don's RKO ----
		if load("res://newcomers/index.gd").has("don_v2"):
			await launch(ME, "don_v2")
			a = arena.fighters[0]; b = arena.fighters[1]
			await place(a, b, 1.5, face)
			await stone_key(3)
			for i in 60:
				await ticks(1)
				if not a.stone and a.stone_wait > 0.0: break
			while a.stone_wait > 2.6: await ticks(1)
			b.facing = -face
			b.start_special(Vector2(-face, 0))
			var caught := false; followed = true
			for i in 800:
				await ticks(1)
				caught = caught or is_instance_valid(a.caught_by)
				followed = followed and absf(amount(a) - a.stone_look) < 0.0001 and (a.stone_look == 0.0 or skin_is_stone(a))
				if i > 150 and not is_instance_valid(a.caught_by) and a.stone_wait <= 0.0 and a.hitstun <= 0.0 and not (a.tumble != null and a.tumble.active) and a.is_grounded(): break
			await ticks(60)
			check(caught and followed and a.stone_look == 0.0 and own_skin(a) and upright(a) and a.stone_wait == 0.0,
				"face %d Don's RKO with stone still on him (%s): caught %s, the stone on him stays what the shader is told, and afterwards none is left and he is upright" % [face, b.last_move, caught])
	# ---- a second player's Cthulhu has his own ----
	await launch(ME, ME)
	var p1 = arena.fighters[0]; var p2 = arena.fighters[1]
	await place(p1, p2, 4.0, 1); await ticks(30)
	var apart: bool = p1._stone_mat != p2._stone_mat and p1._skins[0][0] != p2._skins[0][0]
	key(KEY_S, true); key(KEY_G, true)
	var p2_clean := true
	for i in 100:
		await ticks(1); p2_clean = p2_clean and p2.stone_look == 0.0 and own_skin(p2) and not p2._base.visible and amount(p2) != 1.0
	key(KEY_G, false); key(KEY_S, false)
	while p1.stone_wait > 2.0:
		await ticks(1); p2_clean = p2_clean and p2.stone_look == 0.0 and own_skin(p2)
	var w: float = float(p1.kit.figurine.wait)
	key(KEY_DOWN, true); key(KEY_PERIOD, true); await ticks(3); key(KEY_PERIOD, false); key(KEY_DOWN, false)
	var both: bool = p2.stone and p2.stone_look == 1.0 and skin_is_stone(p2) and absf(p1.stone_look - p1.stone_wait / w) < 0.0001 and p1.stone_look < 0.67 and p1.stone_look > 0.5
	var own := true; var gap := 0.0
	for i in 400:
		await ticks(1)
		if not p2.stone:
			own = own and absf(p1.stone_look - p1.stone_wait / w) < 0.0001 and absf(p2.stone_look - p2.stone_wait / w) < 0.0001 and absf(amount(p1) - p1.stone_look) < 0.0001 and absf(amount(p2) - p2.stone_look) < 0.0001
			gap = maxf(gap, p2.stone_look - p1.stone_look)
		if p1.stone_wait <= 0.0 and p2.stone_wait <= 0.0 and not p2.stone: break
	await ticks(16)
	check(apart and p2_clean and both and own and gap > 0.3 and own_skin(p1) and own_skin(p2) and p1.ready_cues == 1 and p2.ready_cues == 1,
		"two Cthulhus: player 2 shows no stone while player 1 is the statue and waits; then each wears off by his own wait (up to %.2f apart) and each gives his own ready cue" % gap)
func run() -> void:
	var ground := {"FEELER FLICK": [0, 7.0], "BIG HEAD": [1, 12.0], "WING CLAP": [KEY_W, 8.0], "TAIL SPIN": [KEY_S, 8.0]}
	var foes: Array = Array(load("res://scripts/roster.gd").ids())
	if not OS.get_cmdline_user_args().is_empty(): foes = Array(OS.get_cmdline_user_args())
	print("ROSTER ", foes)
	var pulls := []; var slows := []
	for foe in foes:
		if foe == "none": break
		for face in [1, -1]:
			await launch(ME, foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for label in ground:
				await place(a, b, 1.12, face)
				var dir: int = ground[label][0]
				await hit(fwd(face) if dir == 1 else dir); await ticks(44)
				check(a.last_move == label and near(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f did %s" % [label, foe, face, b.damage_percent, a.last_move])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "WING SLAP" and near(b.damage_percent, 10.0) and a.facing == face, "WING SLAP vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["WHIRL", 0, 1.12, 0.8], ["REACH", 1, 1.7, 0.6], ["PLOP", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(55)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f did %s" % [row[0], foe, face, b.damage_percent, a.last_move])
			# ---- Ink Spit: hits, stains, slows the run, wears off ----
			await place(a, b, 2.6, face); await ticks(20)
			var away: int = face      # the opponent runs away from him
			var before: float = await run_speed(b, away)
			await place(a, b, 2.6, face)
			await special_key(0)
			var inked := false
			for i in 50:
				await ticks(1)
				if b.damage_percent > 0: inked = true; break
			var marked: bool = a.stained(b)
			for i in 40:
				if b.hitstun <= 0 and not (b.tumble and b.tumble.active): break
				await ticks(1)
			var during: float = await run_speed(b, away, 14, 14)
			var still_marked: bool = a.stained(b)
			await ticks(70)
			var gone: bool = not a.stained(b)
			var after: float = await run_speed(b, away)
			slows.append("%s %d: %.1f -> %.1f -> %.1f m/s" % [foe, face, before, during, after])
			check(a.last_move == "Ink Spit" and inked and near(b.damage_percent, 5.0) and marked and still_marked and gone and during < before * 0.72 and after > before * 0.9,
				"Ink Spit vs %s face %d dmg %.1f stained %s: run %.1f m/s, inked %.1f, after %.1f" % [foe, face, b.damage_percent, marked, before, during, after])
			# ---- Tentacle Tug: takes hold at range and hauls them in to just in front of him ----
			await place(a, b, 2.25, face)
			await special_key(fwd(face))
			for i in 60:
				await ticks(1)
				if a.move_name == "": break
			var ended: float = absf(b.global_position.x - a.global_position.x)
			pulls.append("%s %d: 2.25 -> %.2f m" % [foe, face, ended])
			check(a.last_move == "Tentacle Tug" and near(b.damage_percent, 4.0) and a.tug_pulled >= 1 and ended > 0.85 and ended < 1.55 and (b.global_position.x - a.global_position.x) * face > 0,
				"Tentacle Tug vs %s face %d dmg %.1f: pulled from 2.25 m to %.2f m in front of him" % [foe, face, b.damage_percent, ended])
			await ticks(40)
			# ---- the falling Figurine lands on them ----
			await place(a, b, 0.12, face, 3.2)
			await stone_key()
			var was_stone := false; var fell := 0.0
			for i in 60:
				await ticks(1)
				was_stone = was_stone or a.stone
				fell = minf(fell, a.velocity.y)
			check(a.last_move == "Figurine" and was_stone and b.damage_percent >= 11.9 and fell < -20.0 and not a.stone and a.stone_wait > 0.0,
				"Figurine dropped on %s face %d: dmg %.1f, fell at %.1f m/s" % [foe, face, b.damage_percent, -fell])
			# ---- from every height, centred and off centre: the 12 lands, exactly once ----
			for off in [0.0, 0.2, 0.4]:
				var bad := []; var tried := 0
				for step in 17:
					var height: float = 2.4 + 0.1 * step
					# place() cannot put him at exactly the same x (both would be reset onto one spot and thrown upward): dead centre is 1 mm off
					await place(a, b, maxf(off, 0.001), face, height)
					var standing: bool = b.is_grounded() and absf(b.global_position.y) < 0.05 and absf(absf(a.global_position.x - b.global_position.x) - maxf(off, 0.001)) < 0.01
					await stone_key()
					var hits := 0; var last := 0.0; var done := 0
					for i in 90:
						await ticks(1)
						if b.damage_percent > last + 0.01: hits += 1; last = b.damage_percent
						if not a.stone and a.is_grounded(): done += 1
						if done > 14: break
					tried += 1
					if not (standing and near(b.damage_percent, 12.0) and hits == 1 and done > 0 and a.last_move == "Figurine"): bad.append("%.1f m: dmg %.1f in %d hits, opponent standing under him %s" % [height, b.damage_percent, hits, standing])
				check(bad.is_empty() and tried == 17, "Figurine dropped on %s face %d, %.1f m off centre, from 2.4 to 4.0 m: %d of %d drops hit for 12 exactly once %s" % [foe, face, off, tried - bad.size(), tried, bad])
			# ---- a Figurine made on the ground beside them is not a drop: no hit at all ----
			await place(a, b, 0.75, face)
			key(KEY_S, true); key(KEY_G, true)
			var ground_stone := false
			for i in 110:
				await ticks(1); ground_stone = ground_stone or (a.stone and a.is_grounded())
			key(KEY_G, false); key(KEY_S, false); await ticks(20)
			check(ground_stone and b.damage_percent == 0.0 and not a._stone_drop, "a Figurine held on the ground %.2f m from %s face %d does no drop hit: dmg %.1f" % [absf(a.global_position.x - b.global_position.x), foe, face, b.damage_percent])
	print("PULLS ", pulls)
	print("SLOWS ", slows)
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var v: Dictionary = a.kit.figurine
	for face in [1, -1]:
		# ---- FIGURINE: half damage, no flinch, no launch ----
		var rows := [["a light hit", 3.0, Vector3(-face, 0.2, 0), 1.0, 0.0], ["a heavy launcher", 15.0, Vector3(-face * 0.25, 1, 0), 5.5, 65.0]]
		for row in rows:
			# first unstoned, for comparison
			await place(a, b, 5.0, face); a.damage_percent = row[4]
			var spot0: Vector3 = a.global_position
			a.hit_source = b
			a.receive_contact_hit(row[1], row[2], row[3], a.global_position + Vector3(0, 0.7, 0), "body")
			var plain_stun: float = a.hitstun; var plain_took: float = a.damage_percent - float(row[4])
			var plain_moved := 0.0
			for i in 30:
				await ticks(1); plain_moved = maxf(plain_moved, a.global_position.distance_to(spot0))
			await place(a, b, 5.0, face); a.damage_percent = row[4]
			key(KEY_S, true); key(KEY_G, true); await ticks(8)      # held: he is stone for the whole test
			spot0 = a.global_position
			var is_stone: bool = a.stone and a._base.visible
			a.hit_source = b
			a.receive_contact_hit(row[1], row[2], row[3], a.global_position + Vector3(0, 0.7, 0), "body")
			var took: float = a.damage_percent - float(row[4]); var stun: float = a.hitstun
			var moved := 0.0; var tumbled := false
			for i in 20:
				await ticks(1); moved = maxf(moved, a.global_position.distance_to(spot0)); tumbled = tumbled or (a.tumble != null and a.tumble.active)
			var still_stone: bool = a.stone
			key(KEY_G, false); key(KEY_S, false); await ticks(30)
			check(is_stone and near(took, float(row[1]) * 0.5) and stun <= 0.0 and moved < 0.02 and not tumbled and still_stone and a.stone_hits > 0,
				"Figurine takes %s face %d: %.1f damage (unstoned %.1f), hitstun %.2f (unstoned %.2f), moved %.2f m (unstoned %.2f m), tumble %s" % [row[0], face, took, plain_took, stun, plain_stun, moved, plain_moved, tumbled])
			check(near(plain_took, row[1]) and plain_stun > 0.0, "the same hit unstoned: %.1f damage, hitstun %.2f, moved %.2f m" % [plain_took, plain_stun, plain_moved])
		# a real projectile
		for stoned in [false, true]:
			await place(a, b, 5.0, face)
			if stoned:
				key(KEY_S, true); key(KEY_G, true); await ticks(8)
			var shot = load("res://scripts/projectile.gd").new()
			shot.source = b; shot.direction = -face
			arena.add_child(shot); shot.global_position = a.global_position + Vector3(face * 2.0, 0.7, 0)
			var stun := 0.0; var moved := 0.0; var spot0: Vector3 = a.global_position
			for i in 30:
				await ticks(1); stun = maxf(stun, a.hitstun); moved = maxf(moved, a.global_position.distance_to(spot0))
			key(KEY_G, false); key(KEY_S, false)
			if stoned: check(near(a.damage_percent, 5.5) and stun <= 0.0 and moved < 0.02, "Figurine takes a projectile face %d: %.1f damage, hitstun %.2f, moved %.2f m" % [face, a.damage_percent, stun, moved])
			else: check(near(a.damage_percent, 11.0) and stun > 0.0, "the same projectile unstoned: %.1f damage, hitstun %.2f, moved %.2f m" % [a.damage_percent, stun, moved])
			await ticks(40)
		# a real attack from a real opponent
		await place(a, b, 1.3, face)
		key(KEY_S, true); key(KEY_G, true); await ticks(8)
		b.basic_attack(Vector2(-face, 0), false)
		var got := 0.0; var stunned := 0.0
		for i in 50:
			await ticks(1); got = maxf(got, a.damage_percent); stunned = maxf(stunned, a.hitstun)
		key(KEY_G, false); key(KEY_S, false)
		check(got > 0.0 and stunned <= 0.0, "a real %s from Teknium on the statue face %d: %.1f damage, no flinch" % [b.last_move, face, got])
		await ticks(40)
		# ---- how long: held, and a tap ----
		await place(a, b, 5.0, face)
		key(KEY_S, true); key(KEY_G, true)
		var held_ticks := 0; var stone_seen := false
		for i in 150:
			await ticks(1)
			if a.stone: held_ticks += 1; stone_seen = stone_seen or (a.stone_look == 1.0 and skin_is_stone(a))
		key(KEY_G, false); key(KEY_S, false)
		var wait_look: bool = a.stone_look > 0.0 and absf(a.stone_look - a.stone_wait / float(v.wait)) < 0.0001 and skin_is_stone(a) and a.stone_wait > 0.0 and not a._base.visible
		check(held_ticks >= 88 and held_ticks <= 92 and stone_seen and wait_look, "held, the Figurine lasts %.2f s and no longer; the wait shows on his body as the stone still on him (%.0f %% with %.2f s to go): %s" % [held_ticks / 60.0, a.stone_look * 100.0, a.stone_wait, wait_look])
		await place(a, b, 5.0, face)
		await stone_key(3)
		var tap_ticks := 3
		for i in 80:
			await ticks(1)
			if a.stone: tap_ticks += 1
		check(tap_ticks >= 22 and tap_ticks <= 27 and a.move_name == "", "a tap gives a Figurine of %.2f s" % (tap_ticks / 60.0))
		# ---- he cannot move, attack or jump while stone ----
		await place(a, b, 5.0, face)
		key(KEY_S, true); key(KEY_G, true); await ticks(6)
		var at0: Vector3 = a.global_position
		key(fwd(face), true); await ticks(12); key(fwd(face), false)
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(6)
		key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(8)
		check(a.stone and a.move_name == "Figurine" and a.global_position.distance_to(at0) < 0.01 and a.is_grounded(), "stone: side, F and jump do nothing (moved %.3f m, move %s)" % [a.global_position.distance_to(at0), a.move_name])
		key(KEY_G, false); key(KEY_S, false); await ticks(40)
		# ---- mashing never gives two Figurines less than 3 s apart ----
		await place(a, b, 5.0, face)
		var starts := []; var ends := []; var was := false; var longest := 0; var run_now := 0
		for i in 660:      # 11 s of down + G hammered every 5 ticks
			if i % 5 == 0: key(KEY_S, true); key(KEY_G, true)
			if i % 5 == 3: key(KEY_G, false); key(KEY_S, false)
			await ticks(1)
			if a.stone and not was: starts.append(i)
			if was and not a.stone: ends.append(i)
			was = a.stone
			run_now = run_now + 1 if a.stone else 0
			longest = maxi(longest, run_now)
		key(KEY_G, false); key(KEY_S, false)
		var soonest := 999.0
		for i in range(1, starts.size()): soonest = minf(soonest, (starts[i] - ends[i - 1]) / 60.0)
		check(starts.size() >= 2 and soonest >= 2.99 and longest <= 91 and a.duds > 0, "mashed for 11 s: %d Figurines, longest %.2f s, soonest return %.2f s after the last ended, %d refused presses" % [starts.size(), longest / 60.0, soonest, a.duds])
		await ticks(200)
		# ---- the wait is lost with a stock ----
		await spot(a, b, 5.0, face)
		await stone_key(3); await ticks(40)
		var waiting: float = a.stone_wait
		a.lose_stock(); await ticks(3)
		check(waiting > 2.0 and a.stone_wait == 0.0 and not a.stone and not a._base.visible and a.stone_look == 0.0 and own_skin(a), "losing a stock clears the Figurine, its wait (was %.1f s) and the stone on his body" % waiting)
		# ---- in the air it drops like a rock ----
		await place(a, b, 6.0, face)
		a.position.y = 6.0; a.velocity = Vector3.ZERO; await ticks(1)
		var t_plain := 0; var v_plain := 0.0
		for i in 200:
			await ticks(1); t_plain += 1; v_plain = minf(v_plain, a.velocity.y)
			if a.is_grounded(): break
		await place(a, b, 6.0, face)
		a.position.y = 6.0; a.velocity = Vector3.ZERO; await ticks(1)
		await stone_key(3)
		var t_stone := 3; var v_stone := 0.0; var thud := false
		for i in 200:
			if a.is_grounded(): break
			await ticks(1); t_stone += 1; v_stone = minf(v_stone, a.velocity.y)
		await ticks(2)
		thud = not a.stone and a.stone_wait > 0.0
		check(t_stone < t_plain * 0.6 and v_stone < v_plain - 8.0 and thud, "from 6 m: a normal fall takes %.2f s (top speed %.1f m/s), the statue %.2f s (%.1f m/s), and landing ends it" % [t_plain / 60.0, -v_plain, t_stone / 60.0, -v_stone])
		await ticks(40)
		# ---- dropping past the ledge loses the stock ----
		var edge := Vector3.ZERO
		for l in a.ledge_grab.ledges():
			if l.side == float(face) and absf(l.edge.y) < 0.5 and absf(l.edge.x) > absf(edge.x): edge = l.edge
		await place(a, b, 5.0, face)
		a.position = Vector3(edge.x + face * 0.45, edge.y + 2.0, 0); a.velocity = Vector3.ZERO; await ticks(1)
		var stocks0: int = a.stocks
		var caught_ledge := false
		for i in 150:
			await ticks(1)
			caught_ledge = caught_ledge or a.ledge_grab.active()
			if a.stocks < stocks0: break
		var plain_lost: bool = a.stocks < stocks0
		await place(a, b, 5.0, face)
		a.position = Vector3(edge.x + face * 0.45, edge.y + 2.0, 0); a.velocity = Vector3.ZERO; await ticks(1)
		stocks0 = a.stocks
		await stone_key(3)
		var grabbed := false; var lost_at := -1
		for i in 150:
			await ticks(1)
			grabbed = grabbed or a.ledge_grab.active()
			if a.stocks < stocks0: lost_at = i; break
		check(lost_at >= 0 and not grabbed, "a Figurine just off the ledge at x %.1f: it drops past and the stock is lost after %.2f s (without it he %s)" % [edge.x, lost_at / 60.0, "catches the ledge" if caught_ledge else ("falls too" if plain_lost else "lands")])
		await ticks(30)
		# ---- the ink slows the drift through the air too, and never an attack ----
		var drift_speed := []
		for inked in [false, true]:
			await place(a, b, 2.6, face)
			if inked:
				await special_key(0); await ticks(40)
			b.position.y = 5.0; b.velocity = Vector3.ZERO; await ticks(2)
			var code := KEY_RIGHT if face > 0 else KEY_LEFT
			key(code, true); await ticks(14)
			var bx: float = b.global_position.x
			await ticks(12)
			drift_speed.append(absf(b.global_position.x - bx) / 0.2)
			key(code, false); await ticks(70)
		check(drift_speed[1] < drift_speed[0] * 0.65 and drift_speed[0] > 5.0, "the ink slows the opponent's air drift: %.1f m/s, inked %.1f m/s" % drift_speed)
		# ---- Tentacle Tug: reach, whiff, first opponent only, ledges ----
		await place(a, b, 2.45, face)
		await special_key(fwd(face)); await ticks(50)
		check(near(b.damage_percent, 4.0), "the Tug reaches an opponent 2.45 m away: dmg %.1f" % b.damage_percent)
		await place(a, b, 3.6, face)
		var pulled0: int = a.tug_pulled
		await special_key(fwd(face))
		var open_for := 3
		for i in 80:
			await ticks(1)
			if a.move_name == "": break
			open_for += 1
		check(b.damage_percent == 0 and open_for >= 44 and a.tug_pulled == pulled0, "the Tug misses at 3.6 m and leaves him open for %.2f s" % (open_for / 60.0))
		await place(a, b, 2.0, face)
		await special_key(fwd(face))
		var busy_for := 3
		for i in 80:
			await ticks(1)
			if a.move_name == "": break
			busy_for += 1
		var dazed: bool = b.hitstun > 0.0 or busy_for < open_for
		check(busy_for < open_for - 6 and a.tug_pulled == pulled0 + 1, "a Tug that takes hold is over sooner: %.2f s" % (busy_for / 60.0))
		await place(a, b, -1.5, face)
		await special_key(fwd(face)); await ticks(50)
		check(b.damage_percent == 0, "the Tug does not take an opponent behind him")
		# he is off the stage in the air, the opponent stands at the edge: they are not dragged off
		await place(a, b, 5.0, face)
		b.position = Vector3(edge.x - face * 0.25, edge.y, 0); b.velocity = Vector3.ZERO
		a.position = Vector3(edge.x + face * 1.7, edge.y + 0.25, 0); a.velocity = Vector3.ZERO; a.facing = -face
		await ticks(1)
		await special_key(back(face))
		var off := false
		for i in 50:
			await ticks(1)
			off = off or ((b.global_position.x - edge.x) * face > 0.05) or not b.is_grounded()
		check(near(b.damage_percent, 4.0) and not off and b.is_grounded(), "Tug from off the stage on an opponent at the ledge: hit for %.1f, they stay on the stage (x %.2f, edge %.2f) [%s at %s]" % [b.damage_percent, b.global_position.x, edge.x, a.last_move, a.global_position])
		await ticks(60)
		# he stands at the edge facing out, the opponent is in the air off the stage: they come in, not out
		await place(a, b, 5.0, face)
		a.position = Vector3(edge.x - face * 0.5, edge.y, 0); a.velocity = Vector3.ZERO; a.facing = face
		b.set_physics_process(false); b.position = Vector3(edge.x + face * 1.6, edge.y + 0.1, 0); b.velocity = Vector3.ZERO
		await ticks(2)
		key(fwd(face), true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(fwd(face), false)
		var from_x: float = b.global_position.x
		for i in 9: await ticks(1)
		b.set_physics_process(true)
		var nearest := 99.0
		for i in 40:
			await ticks(1); nearest = minf(nearest, absf(b.global_position.x - a.global_position.x))
		check(b.damage_percent > 0 and nearest < absf(from_x - a.global_position.x), "Tug from the ledge on an opponent in the air off the stage: they are pulled toward the stage (2.1 m -> %.2f m)" % nearest)
		await ticks(90)
		# ---- Flap Flap Flap ----
		await place(a, b, 6.0, face)
		a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
		var bottom: float = a.global_position.y; var peak := bottom; var beats := 0; var vy_before: float = a.velocity.y
		await special_key(KEY_W)
		for i in 70:
			await ticks(1); peak = maxf(peak, a.global_position.y)
			if a.velocity.y > vy_before + 3.0: beats += 1
			vy_before = a.velocity.y
		check(a.last_move == "Flap Flap Flap" and beats == 3 and peak - bottom > 2.4 and peak - bottom < 4.2, "Flap Flap Flap: %d beats, rises %.2f m" % [beats, peak - bottom])
		a.last_move = ""
		await special_key(KEY_W); await ticks(4)
		check(a.move_name == "" and a.last_move == "" and a.recovery_spent, "one Flap Flap Flap per airtime")
		await ticks(120)
		a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
		var x0: float = a.global_position.x
		key(fwd(face), true)
		await special_key(KEY_W); await ticks(50)
		key(fwd(face), false)
		check(a.last_move == "Flap Flap Flap" and (a.global_position.x - x0) * face > 1.5, "landing gives it back, and he drifts %.2f m sideways while he flaps" % absf(a.global_position.x - x0))
		await ticks(120)
		# ---- normals: misses, behind, interruption, running attack, both sides ----
		for dir in [0, 1, KEY_W, KEY_S]:
			await place(a, b, 3.4, face)
			await hit(fwd(face) if dir == 1 else dir); await ticks(44)
			check(b.damage_percent == 0, "%s misses at 3.4" % a.last_move)
		await place(a, b, -1.0, face)
		await hit(0); await ticks(34)
		check(b.damage_percent == 0, "FEELER FLICK does not hit behind him")
		await place(a, b, -1.0, face)
		await hit(KEY_S); await ticks(44)
		check(near(b.damage_percent, 8.0), "TAIL SPIN sweeps an opponent behind him too: dmg %.1f" % b.damage_percent)
		await place(a, b, 6.0, face)
		await hit(0, 2); await ticks(40)
		check(a.last_move == "FEELER FLICK" and a.attack_cooldown <= 0 and a.move_name == "", "one tap is one two-lash flick and control is back in 0.42 s")
		await place(a, b, 6.0, face)
		for i in 3: await hit(0, 2)
		await ticks(12)
		var one_flick: bool = a.move_name == "FEELER FLICK" and a.move_clock > 0.25
		await ticks(16)
		check(one_flick and a.move_name == "", "mashing F does not start a string: one flick of two lashes, then it is over")
		await ticks(60)
		await place(a, b, 1.12, face)
		key(KEY_F, true); await ticks(2); key(KEY_F, false)
		a.hit_source = b
		a.receive_contact_hit(9, Vector3(-face, 0.4, 0), 6.0, a.global_position + Vector3(0, 0.7, 0), "body"); await ticks(12)
		check(a.move_name == "" and b.damage_percent == 0, "a hit interrupts his strike")
		await place(a, b, 5.0, face); key(fwd(face), true)
		for i in 60:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) < 2.2: break
		var slide_from: float = a.global_position.x
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(30)
		check(a.last_move == "BELLY SLIDE" and near(b.damage_percent, 9.0), "running attack is Belly Slide, dmg %.1f did %s" % [b.damage_percent, a.last_move])
		await place(a, b, 7.0, face); key(fwd(face), true); await ticks(24)
		slide_from = a.global_position.x
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(3); key(fwd(face), false); await ticks(45)
		check(a.last_move == "BELLY SLIDE" and absf(a.global_position.x - slide_from) > 2.0, "Belly Slide travels %.2f m" % absf(a.global_position.x - slide_from))
		for side in [1.0, -1.0]:
			await place(a, b, 0.9 * side, face, 2.2); b.set_physics_process(false); b.position.y = 1.3
			await hit(0); await ticks(40); b.set_physics_process(true)
			check(a.last_move == "WHIRL" and near(b.damage_percent, 8.0), "Whirl, opponent %s: both hits land, 3 + 5: dmg %.1f" % ["in front" if side > 0 else "behind", b.damage_percent])
			await ticks(40)
		# Reach carries him forward
		await place(a, b, 7.0, face, 2.5)
		var reach_from: float = a.global_position.x
		await hit(fwd(face)); await ticks(26)
		check(a.last_move == "REACH" and (a.global_position.x - reach_from) * face > 1.8, "Reach carries him %.2f m forward" % absf(a.global_position.x - reach_from))
		await ticks(60)
		# Plop bounces off a head and lands by itself when it misses
		await place(a, b, 0.12, face, 3.0)
		await hit(KEY_S)
		var bounced := false; var dived := false
		for i in 50:
			await ticks(1)
			dived = dived or (a.move_name == "PLOP" and a.velocity.y < -11.0)
			bounced = bounced or (b.damage_percent > 0 and a.velocity.y > 6.0)
		check(dived and bounced and near(b.damage_percent, 10.0), "Plop drops, hits for 10 and bounces off: dived %s bounced %s dmg %.1f" % [dived, bounced, b.damage_percent])
		await place(a, b, 6.0, face, 3.0)
		await hit(KEY_S); await ticks(70)
		check(a.last_move == "PLOP" and a.move_name == "" and a.is_grounded(), "a missed Plop lands and gets up")
		# ---- the crouch, the run and the sprint ----
		await place(a, b, 5.0, face); await ticks(30)
		var tall: float = a.bone_at("Head").y - a.global_position.y
		key(KEY_S, true); await ticks(40)
		var low: float = a.bone_at("Head").y - a.global_position.y
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(50)
		var after_low: float = a.bone_at("Head").y - a.global_position.y
		key(KEY_S, false); await ticks(30)
		check(low < tall - 0.25 and after_low < tall - 0.25 and a.last_move == "TAIL SPIN", "the crouch: head bone %.2f m standing, %.2f m crouched, still down after Tail Spin (%.2f)" % [tall, low, after_low])
		await place(a, b, 7.0, face)
		key(fwd(face), true); await ticks(30)
		var jog: float = absf(a.velocity.x)
		key(fwd(face), false); await ticks(30)
		await place(a, b, 7.0, face)
		key(fwd(face), true); await ticks(3); key(fwd(face), false); await ticks(3); key(fwd(face), true); await ticks(24)
		var dash: float = absf(a.velocity.x)
		key(fwd(face), false); await ticks(40)
		check(jog > 8.2 and dash > jog * 1.2, "he covers the ground: run %.1f m/s, sprint %.1f m/s" % [jog, dash])
	# ---- a grab on the statue: Don's RKO ----
	if load("res://newcomers/index.gd").has("don_v2"):
		for face in [1, -1]:
			await launch(ME, "don_v2")
			a = arena.fighters[0]; b = arena.fighters[1]
			await place(a, b, 1.5, face)
			key(KEY_S, true); key(KEY_G, true); await ticks(8)
			var was_stone: bool = a.stone
			b.facing = -face
			b.start_special(Vector2(-face, 0))
			var caught := false; var broke := false
			for i in 120:
				await ticks(1)
				if is_instance_valid(a.caught_by): caught = true; broke = broke or not a.stone
			key(KEY_G, false); key(KEY_S, false)
			await ticks(150)
			var box: Vector3 = a.get_hurtbox_shapes()[0].global_position - a.global_position
			check(was_stone and caught and broke and a.damage_percent > 0 and upright(a) and not a.stone and not a._base.visible and a.move_name == "" and absf(box.x) < 0.6 and box.y > 0.3 and box.y < 1.4,
				"Don's RKO on the statue face %d (%s): caught %s, the grab breaks the stone %s, took %.1f, afterwards upright %s, head box at (%.2f, %.2f) from his feet" % [face, b.last_move, caught, broke, a.damage_percent, upright(a), box.x, box.y])
			# and he can still act
			await spot(a, b, 5.0, face)
			await hit(0); await ticks(34)
			check(a.last_move == "FEELER FLICK", "after the RKO he attacks normally")
	# ---- the wait is shown on his body, and nothing floats over his head ----
	await look_part()
	await launch(ME, "teknium")
	a = arena.fighters[0]; b = arena.fighters[1]
	# up air
	await place(a, b, 6.0, 1); b.set_physics_process(false)
	a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 5.1, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 30:
		if i == 3: key(KEY_W, false); key(KEY_F, false)
		b.global_position = a.global_position + Vector3(0.1, 1.2, 0); await ticks(1)
	b.set_physics_process(true)
	check(a.last_move == "DOME" and near(b.damage_percent, 8.0), "DOME overhead, dmg %.1f did %s" % [b.damage_percent, a.last_move])
	# planted feet, cleanup, taunt
	await place(a, b, 5, 1); await ticks(30)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.03, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await special_key(0); await ticks(150)
	var stains := 0
	for n in get_nodes_in_group("goo_puddles"): stains += 1
	check(a.fx.active_count() == 0 and not a._base.visible and stains == 0 and get_nodes_in_group("projectiles").is_empty(), "effects clean themselves up: %d effects, %d stains" % [a.fx.active_count(), stains])
	key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(30)
	check(a.accepted_taunt.active, "the taunt starts")
	await ticks(200)
	await launch(ME, "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	var used := {}; var dealt := 0.0; var before := 0.0
	for i in 3600:
		await ticks(1); used[a.last_move] = true
		dealt += maxf(0.0, b.damage_percent - before); before = b.damage_percent
		if b.damage_percent > 60 or i % 900 == 899:
			b.reset_fighter(Vector3(1, 0, 0), true); before = 0.0
	used.erase("")
	check(dealt > 10, "CPU lands hits: %.1f with %s; Figurines used by the CPU: %d" % [dealt, used.keys(), a.stone_count])
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("CTHULHU_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
