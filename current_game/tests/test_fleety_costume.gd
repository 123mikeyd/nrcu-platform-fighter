extends "res://tests/newcomer_kit_base.gd"
# Fleety's costume 05 is a second body on his own skeleton (fleet/fleety_05.glb). It must play exactly like costumes
# 01 to 04: same moves, reach, timing and damage. This test checks
#   1. the registration: five looks, the picker on the select screen, the preview picture, the results-screen body;
#   2. the skeleton: both GLBs have the same 24 bones, names, order, parents, rest poses and skin binds (difference 0);
#   3. the play: the same real key presses are made in separate matches on costume 01, on 05 and on 01 again as a
#      control. Every tick it records where both fighters are, how fast they move, their damage, his move, his Last
#      Cent, his model's own offset and turn, and every bone of his skeleton. The three records are compared tick by
#      tick, and a reach sweep (does it hit at this distance?) is compared too.
# godot --headless --fixed-fps 60 --path . -s res://tests/test_fleety_costume.gd
# Other use:  -- record <fighter id> <costume id> <file>   plays the same script once and saves every tick to a file.
#             Two such files made before and after a change to fleet/runner.gd must be byte for byte the same.
const C := preload("res://scripts/match_config.gd")
const INDEX := preload("res://newcomers/index.gd")
const NEW_BODY := "res://fleet/fleety_05.glb"
const OLD_BODY := "res://fleet/fleety.glb"
var who := "fleety"
var costume := "01"
var book := {}          # run -> tag -> {"frames", "moves", "hit", "damage"}
var order := []
var sweep := true       # the reach sweep at the end of a run (the picture tools switch it off)

func launch(id: String, foe: String, kind := "human") -> void:
	if arena: arena.free()
	arena = load("res://scenes/main.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	var slots = C.default_slots()
	slots[0].character = id; slots[0].kind = kind; slots[0].costume = costume
	slots[1].character = foe; slots[1].kind = "human"; slots[1].costume = C.default_costume(foe)
	slots[2].kind = "empty"; slots[3].kind = "empty"
	if not arena.start_match(slots, false):
		check(false, "match starts: %s %s vs %s: %s" % [id, costume, foe, C.validate(slots, false)]); quit(1); return
	arena._cancel_ready()
	await ticks(8)
	for f in arena.fighters: f.controls_enabled = true

const OWN := 19         # numbers in a record before the bones
func snap(a, b) -> PackedFloat32Array:
	var out := PackedFloat32Array([a.global_position.x, a.global_position.y, b.global_position.x, b.global_position.y, a.velocity.x, a.velocity.y, b.velocity.x, b.velocity.y,
		a.damage_percent, b.damage_percent, float(a.last_cent), a.hitstun, b.hitstun, a.facing, a.move_clock, float(a.combo_step),
		a.model.position.x, a.model.position.y, a.model.rotation.y])
	for i in a.sk.get_bone_count():
		var t: Transform3D = a.sk.get_bone_global_pose(i)
		out.append_array(PackedFloat32Array([t.origin.x, t.origin.y, t.origin.z, t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z]))
	return out

# Both fighters exactly where the play starts, clocks at zero, the same random numbers.
func stage(a, b, gap: float, face: int, height := 0.0) -> void:
	await place(a, b, gap, face, height)
	a.damage_percent = 0.0; b.damage_percent = 0.0
	if height == 0.0: await ticks(30)
	a.global_position = Vector3(-face * gap, height if height > 0 else a.global_position.y, 0); b.global_position = Vector3(0, b.global_position.y, 0)
	a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO
	a.clock = 0.0; a.stride = 0.0; a.last_cent = false; a.run_credit = 0.0; a.direction_face = face
	seed(20261231)

func watch(run_no: int, tag: String, a, b, n: int, each := Callable()) -> void:
	var frames := []; var moves := []; var hit_at := -1; var start: float = b.damage_percent
	for i in n:
		if each.is_valid(): each.call(i)
		await ticks(1)
		frames.append(snap(a, b)); moves.append(a.move_name)
		if hit_at < 0 and b.damage_percent > start: hit_at = i
	book[run_no][tag] = {"frames": frames, "moves": moves, "hit": hit_at, "damage": b.damage_percent - start}
	if not order.has(tag): order.append(tag)

func code(k: String, face: int) -> Key:
	return {"D": fwd(face), "A": back(face), "W": KEY_W, "S": KEY_S, "F": KEY_F, "G": KEY_G}[k]
# presses: [[tick, direction, button], ...]; each is held for three ticks, as a player's tap is.
func presser(presses: Array, face: int) -> Callable:
	return func(t: int) -> void:
		for p in presses:
			if p[0] == t:
				if p[1] != "": key(code(p[1], face), true)
				key(code(p[2], face), true)
			if p[0] + 3 == t:
				key(code(p[2], face), false)
				if p[1] != "": key(code(p[1], face), false)

func head_of(b) -> float:      # how far the top of his head is above his feet
	var top := 0.0
	for c in b.get_hurtbox_shapes():
		if c is CollisionShape3D and c.shape is CapsuleShape3D: top = maxf(top, c.global_position.y + c.shape.height * 0.5 * absf(c.global_basis.y.y) + c.shape.radius * (1.0 - absf(c.global_basis.y.y)) - b.global_position.y)
	return top

const GROUND := [      # name, presses, ticks watched, gap, starts with a Last Cent
	["Business Casual (F)", [[0, "", "F"]], 45, 1.12, false],
	["Double Kick (F, F)", [[0, "", "F"], [8, "", "F"]], 70, 1.12, false],
	["Low Kick (F, down+F)", [[0, "", "F"], [8, "S", "F"]], 60, 1.12, false],
	["Spinning Back Kick (F, F, F with a Last Cent)", [[0, "", "F"], [8, "", "F"], [30, "", "F"]], 100, 1.12, true],
	["Executive Decision (side+F)", [[0, "D", "F"]], 55, 1.12, false],
	["Promotion (up+F)", [[0, "W", "F"]], 50, 1.12, false],
	["Budget Cuts (down+F)", [[0, "S", "F"]], 50, 1.12, false],
	["Loose Change (G)", [[0, "", "G"]], 45, 1.12, false],
	["Overdraft (side+G)", [[0, "D", "G"]], 55, 3.0, false],
	["Overdraft turned round (side+G, back+G with a Last Cent)", [[0, "D", "G"], [6, "A", "G"]], 65, -2.6, true],
	["Corporate Ladder (up+G)", [[0, "W", "G"]], 100, 1.0, false],
	["Corporate Ladder with a Last Cent", [[0, "W", "G"]], 110, 1.0, true],
	["Insufficient Funds, nothing to check (down+G)", [[0, "S", "G"]], 45, 1.12, false],
]
const AIRS := [        # name, direction, where the target is held: forward, up (or "top" and the height of his head)
	["air F", "", [1.1, 0.0]], ["air forward+F", "D", [1.35, 0.0]], ["air back+F", "A", [-1.0, 0.0]], ["air up+F", "W", [0.0, 1.5]], ["air down+F", "S", [0.45, "top", 0.55]],
]
const REACH := [["Business Casual", "", "F"], ["Executive Decision", "D", "F"], ["Promotion", "W", "F"], ["Budget Cuts", "S", "F"], ["Loose Change", "", "G"], ["Overdraft", "D", "G"]]

func one_run(run_no: int, id: String, look: String) -> void:
	who = id; costume = look; book[run_no] = {}
	await launch(id, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for face in [1, -1]:
		var side := "facing right" if face == 1 else "facing left"
		await stage(a, b, 6.0, face)
		await watch(run_no, "idle, %s" % side, a, b, 60)
		await stage(a, b, 6.0, face); a.global_position.x = -face * 5.0; b.global_position.x = face * 9.0
		await watch(run_no, "run, then stop, %s" % side, a, b, 110, func(t):
			if t == 0: key(fwd(face), true)
			elif t == 70: key(fwd(face), false))
		await stage(a, b, 6.0, face)
		await watch(run_no, "crouch held, %s" % side, a, b, 60, func(t):
			if t == 0: key(KEY_S, true)
			elif t == 40: key(KEY_S, false))
		for row in GROUND:
			await stage(a, b, row[3], face); a.last_cent = row[4]
			await watch(run_no, "%s, %s" % [row[0], side], a, b, row[2], presser(row[1], face))
		# the shin check, timed: his down+G, then the opponent's own F on his own key
		await stage(a, b, 1.1, face)
		await watch(run_no, "Insufficient Funds, timed against a real hit, %s" % side, a, b, 70, func(t):
			if t == 0: key(KEY_S, true); key(KEY_G, true)
			elif t == 2: key(KEY_G, false); key(KEY_S, false); key(KEY_COMMA, true)
			elif t == 4: key(KEY_COMMA, false))
		# the running dropkick
		await stage(a, b, 7.0, face)
		var pressed := [false, 0]
		await watch(run_no, "Late for Work (running F), %s" % side, a, b, 130, func(t):
			if t == 0: key(fwd(face), true)
			if not pressed[0] and absf(a.global_position.x - b.global_position.x) <= 2.4: pressed[0] = true; pressed[1] = t; key(KEY_F, true)
			elif pressed[0] and t == pressed[1] + 3: key(KEY_F, false); key(fwd(face), false))
		key(KEY_F, false); key(fwd(face), false)
		# the five air attacks, with the target held where the move reaches until it is hit
		for row in AIRS:
			await stage(a, b, 6.0, face, 6.0); await ticks(8)
			a.global_position = Vector3(0, 6.0, 0); a.velocity = Vector3.ZERO; a.facing = face
			var where: Array = row[2]
			var up: float = float(where[2]) - head_of(b) if str(where[1]) == "top" else float(where[1])
			var offset := Vector3(face * float(where[0]), up, 0)
			b.global_position = a.global_position + offset; b.velocity = Vector3.ZERO
			await ticks(1)
			var tap := presser([[0, row[1], "F"]], face)
			await watch(run_no, "%s on a held target, %s" % [row[0], side], a, b, 50, func(t):
				if b.damage_percent == 0.0: b.global_position = a.global_position + offset; b.velocity = Vector3.ZERO
				tap.call(t))
		# the same five from 1.6 m, so each one lands part-way through
		for row in AIRS:
			await stage(a, b, 6.0, face, 1.6); b.global_position.x = face * 9.0
			await watch(run_no, "%s, landing in the middle of it, %s" % [row[0], side], a, b, 60, presser([[0, row[1], "F"]], face))
		# a real light hit from the opponent's own F
		await stage(a, b, 1.1, face)
		await watch(run_no, "taking a light hit, %s" % side, a, b, 60, func(t):
			if t == 0: key(KEY_COMMA, true)
			elif t == 3: key(KEY_COMMA, false))
		# launched hard enough to tumble
		await stage(a, b, 4.0, face)
		a.hit_source = b; a.damage_percent = 65.0
		a.receive_contact_hit(15.0, Vector3(-face * 0.25, 1, 0), 5.5, a.global_position + Vector3(0, 1.0, 0), "body")
		await watch(run_no, "launched, %s" % side, a, b, 130)
		await stage(a, b, 4.0, face)
		await watch(run_no, "taunt, %s" % side, a, b, 175, func(t):
			if t == 0: key(KEY_E, true)
			elif t == 2: key(KEY_E, false))
		await stage(a, b, 4.0, face)
		await watch(run_no, "jump and mid-air jump, %s" % side, a, b, 100, func(t):
			if t == 0 or t == 25: key(KEY_SPACE, true)
			elif t == 3 or t == 28: key(KEY_SPACE, false))
	# reach: the same distances, hit or miss
	if not sweep: return
	for row in REACH:
		for step in 12:
			var gap := 1.1 + 0.2 * step
			await stage(a, b, gap, 1)
			await watch(run_no, "reach %s %.1f" % [row[0], gap], a, b, 60, presser([[0, row[1], row[2]]], 1))

const THEIRS := [2, 3, 6, 7, 12]      # the opponent's position, speed and hitstun; everything else is Fleety's own or a result
func worst(x: Dictionary, y: Dictionary) -> Vector2:
	var out := Vector2.ZERO
	if x.frames.size() != y.frames.size(): return Vector2(INF, INF)
	for i in x.frames.size():
		var p: PackedFloat32Array = x.frames[i]; var q: PackedFloat32Array = y.frames[i]
		if p.size() != q.size(): return Vector2(INF, INF)
		for k in p.size():
			if k in THEIRS: out.y = maxf(out.y, absf(p[k] - q[k]))
			else: out.x = maxf(out.x, absf(p[k] - q[k]))
	return out

func save_record(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	for tag in order:
		var r: Dictionary = book[0][tag]
		f.store_pascal_string(tag); f.store_32(r.frames.size()); f.store_32(r.hit); f.store_float(r.damage)
		for i in r.frames.size():
			f.store_pascal_string(str(r.moves[i])); f.store_buffer((r.frames[i] as PackedFloat32Array).to_byte_array())
	f.close()

func bones_of(scene: Node) -> Dictionary:
	var sk: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var mesh: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var rows := []
	for i in sk.get_bone_count(): rows.append([sk.get_bone_name(i), sk.get_bone_parent(i), sk.get_bone_rest(i), sk.get_bone_global_rest(i)])
	var binds := []
	for i in mesh.skin.get_bind_count(): binds.append([mesh.skin.get_bind_name(i), mesh.skin.get_bind_bone(i), mesh.skin.get_bind_pose(i)])
	var box: AABB = mesh.get_aabb()
	return {"rows": rows, "binds": binds, "at": sk.transform, "mesh_at": mesh.transform, "box": box, "verts": mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size(), "surfaces": mesh.mesh.get_surface_count()}
func gap_of(x: Transform3D, y: Transform3D) -> float:
	var d := (x.origin - y.origin).abs(); var out := maxf(d.x, maxf(d.y, d.z))
	for k in 3:
		var e: Vector3 = (x.basis[k] - y.basis[k]).abs(); out = maxf(out, maxf(e.x, maxf(e.y, e.z)))
	return out

func static_checks() -> void:
	# ---- 1. registration
	var looks: Array = INDEX.costumes("fleety")
	check(C.costume_ids("fleety") == ["01", "02", "03", "04", "05"] and C.default_costume("fleety") == "01" and C.valid_costume("fleety", "05") and not C.valid_costume("fleety", "06"), "five looks, 01 the default: %s" % [C.costume_ids("fleety")])
	var five: Dictionary = INDEX.costume("fleety", "05")
	check(five.get("model", "") == NEW_BODY and not five.has("albedo") and ResourceLoader.exists(NEW_BODY), "look 05 '%s' names the body %s" % [five.get("name", "?"), five.get("model", "none")])
	check(C.costume_name("fleety", "05") == five.get("name", "") and str(five.get("name", "")) != "" and ResourceLoader.exists(C.costume_portrait("fleety", "05")), "look 05 has a name and a preview picture: %s, %s" % [C.costume_name("fleety", "05"), C.costume_portrait("fleety", "05")])
	check(not looks[0].has("model") and not looks[0].has("albedo") and looks[0].name == "Money Green", "look 01 is still the plain original body (Money Green)")
	var kept := true
	for i in [1, 2, 3]: kept = kept and not looks[i].has("model") and looks[i].albedo == "res://fleet/fleety_0%d.jpg" % (i + 1) and looks[i].has("trail")
	check(kept and [looks[1].name, looks[2].name, looks[3].name] == ["Burgundy Red", "Mustard Gold", "Royal Plum"], "looks 02 to 04 are still recolours of the original body with their own trail colours")
	check(not INDEX.costumes("realtimeuk").any(func(l): return l.has("model")) and C.costume_ids("realtimeuk") == ["01", "02", "03", "04"], "RealtimeUK's four looks are untouched and none names a body")
	# ---- 2. the skeleton, bone by bone
	var old_scene: Node = load(OLD_BODY).instantiate(); var new_scene: Node = load(NEW_BODY).instantiate()
	var o := bones_of(old_scene); var n := bones_of(new_scene)
	var same_names: bool = o.rows.size() == n.rows.size(); var rest := 0.0; var bind := 0.0
	for i in mini(o.rows.size(), n.rows.size()):
		same_names = same_names and o.rows[i][0] == n.rows[i][0] and o.rows[i][1] == n.rows[i][1]
		rest = maxf(rest, maxf(gap_of(o.rows[i][2], n.rows[i][2]), gap_of(o.rows[i][3], n.rows[i][3])))
		print("  bone %2d %-14s parent %2d | %-14s parent %2d | rest differs by %s" % [i, o.rows[i][0], o.rows[i][1], n.rows[i][0], n.rows[i][1], maxf(gap_of(o.rows[i][2], n.rows[i][2]), gap_of(o.rows[i][3], n.rows[i][3]))])
	var same_binds: bool = o.binds.size() == n.binds.size()
	for i in mini(o.binds.size(), n.binds.size()):
		same_binds = same_binds and o.binds[i][0] == n.binds[i][0] and o.binds[i][1] == n.binds[i][1]; bind = maxf(bind, gap_of(o.binds[i][2], n.binds[i][2]))
	check(same_names and o.rows.size() == 24, "both bodies: %d and %d bones, same names, order and parents" % [o.rows.size(), n.rows.size()])
	check(rest == 0.0 and gap_of(o.at, n.at) == 0.0 and gap_of(o.mesh_at, n.mesh_at) == 0.0, "both bodies: rest poses (local and global), skeleton and mesh node transforms differ by %s" % maxf(rest, maxf(gap_of(o.at, n.at), gap_of(o.mesh_at, n.mesh_at))))
	check(same_binds and bind == 0.0, "both bodies: %d skin binds, same names and bones, bind poses differ by %s" % [n.binds.size(), bind])
	check(absf(o.box.size.y - n.box.size.y) < 0.005 and absf(o.box.position.y - n.box.position.y) < 0.005, "both bodies stand the same height at rest: %.3f and %.3f m (soles at %.3f and %.3f)" % [o.box.size.y, n.box.size.y, o.box.position.y, n.box.position.y])
	print("INFO old body %d vertices in %d surface, new body %d vertices in %d surface; rest box old %s new %s" % [o.verts, o.surfaces, n.verts, n.surfaces, o.box.size, n.box.size])
	old_scene.free(); new_scene.free()

func worn(f) -> Array:      # [body file, texture file, front faces only] of a fighter in a match
	var tex := "none"; var culled := true
	for m in f.model.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat = m.get_active_material(i)
			if mat is BaseMaterial3D:
				culled = culled and mat.cull_mode == BaseMaterial3D.CULL_BACK
				if mat.albedo_texture: tex = mat.albedo_texture.resource_path
	return [f.model.scene_file_path, tex, culled]

func match_checks() -> void:
	# ---- a match of Fleety 01, 04, 05 and RealtimeUK: who wears what, and what the results screen shows
	if arena: arena.free()
	arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	var slots = C.default_slots(); var ids := ["fleety", "fleety", "fleety", "realtimeuk"]; var wear := ["01", "04", "05", "01"]
	for i in 4: slots[i].character = ids[i]; slots[i].kind = "human" if i < 2 else "bot"; slots[i].costume = wear[i]
	var began: bool = arena.start_match(slots, false)
	check(began, "a match of Fleety 01, 04, 05 and RealtimeUK starts %s" % C.validate(slots, false))
	if not began: return
	await ticks(20)
	var f = arena.fighters
	var w := [worn(f[0]), worn(f[1]), worn(f[2]), worn(f[3])]
	check(w[0][0] == OLD_BODY and w[0][1].get_file().begins_with("fleety_texture_0") and w[0][2], "costume 01 wears the original body and texture: %s, %s" % [w[0][0].get_file(), w[0][1].get_file()])
	check(w[1][0] == OLD_BODY and w[1][1] == "res://fleet/fleety_04.jpg" and w[1][2], "costume 04 wears the original body recoloured: %s, %s" % [w[1][0].get_file(), w[1][1].get_file()])
	check(w[2][0] == NEW_BODY and w[2][1].get_file().begins_with("fleety_05") and w[2][2] and f[2].sk.get_bone_count() == 24, "costume 05 wears the new body and its own texture, front faces only: %s, %s" % [w[2][0].get_file(), w[2][1].get_file()])
	check(w[3][0] == "res://newcomers/realtimeuk/realtimeuk.glb" and w[3][2], "RealtimeUK wears his own body through the same script: %s" % w[3][0].get_file())
	check(f[2]._cloth() == f[0]._cloth() and f[2]._cloth() == f[0].CLOTH and f[1]._cloth() != f[0]._cloth(), "costume 05 keeps the green kick trail of costume 01 (04 has its own)")
	check(f[2].get_script() == f[0].get_script() and f[2].kit == f[0].kit, "costume 05 runs the same script and the same kit data as costume 01")
	var boxes := [f[0].get_hurtbox_shapes().size(), f[2].get_hurtbox_shapes().size()]
	check(boxes[0] == boxes[1], "the same number of hurtboxes on 01 and 05: %d, %d" % boxes)
	var entries: Array = f.map(func(x): return {"id": x.character_id, "color": x.body_color, "costume": x.costume_id})
	arena.victory_screen.show_results(entries.slice(0, 2), entries.slice(2), "TEST"); await ticks(30)
	var shown := {}
	for node in arena.victory_screen.find_children("*", "Node3D", true, false):
		if "costume_id" in node and "character_id" in node and node.character_id == "fleety" and node.has_node("Model"): shown[node.costume_id] = node.get_node("Model").scene_file_path
	check(shown.get("05", "") == NEW_BODY and shown.get("01", "") == OLD_BODY and shown.get("04", "") == OLD_BODY, "the results screen shows the body that played: 01 %s, 04 %s, 05 %s" % [str(shown.get("01", "not shown")).get_file(), str(shown.get("04", "not shown")).get_file(), str(shown.get("05", "not shown")).get_file()])
	arena.victory_screen.clear(); await ticks(5)
	# ---- the costume picker on the select screen, with the real keys (V next, C previous)
	arena.free()
	arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	arena.show_setup(); arena.setup.return_to_fighters(); arena.setup.activate_slot(0); await ticks(10)
	arena.setup.tiles["fleety"].pressed.emit(); await ticks(5)
	var picker: OptionButton = arena.setup.rows[0].costume; var names := []
	for i in picker.item_count: names.append(picker.get_item_text(i))
	check(picker.item_count == 5 and picker.get_selected_metadata() == "01", "the picker lists five looks and starts on 01: %s" % [names])
	var walked := []
	for i in 5:
		key(KEY_V, true); await ticks(3); key(KEY_V, false); await ticks(3); walked.append(picker.get_selected_metadata())
	check(walked == ["02", "03", "04", "05", "01"], "V steps through the looks and wraps: %s" % [walked])
	key(KEY_C, true); await ticks(3); key(KEY_C, false); await ticks(3)
	check(picker.get_selected_metadata() == "05" and picker.get_item_text(picker.selected) == C.costume_name("fleety", "05"), "C steps back to 05: the picker shows '%s'" % picker.get_item_text(picker.selected))
	var art: Texture2D = arena.setup.figure_texture("fleety", "05")
	check(art != null and art.resource_path == C.costume_portrait("fleety", "05") and art != arena.setup.figure_texture("fleety", "01"), "the select card shows the 05 preview picture: %s" % (art.resource_path if art else "none"))
	arena.free(); arena = null

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 4 and args[0] == "record":
		await one_run(0, args[1], args[2])
		save_record(args[3])
		arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
		print("FLEETY_COSTUME_RECORD %s %s plays=%d file=%s" % [args[1], args[2], order.size(), args[3]]); quit(0); return
	static_checks()
	await match_checks()
	var runs := ["01", "05", "01"]
	for r in runs.size(): await one_run(r, "fleety", runs[r])
	var reach := {}; var own := 0.0; var theirs := 0.0; var theirs_at := ""; var plays := 0
	for tag in order:
		var one: Dictionary = book[0][tag]; var two: Dictionary = book[1][tag]; var again: Dictionary = book[2][tag]
		var d := worst(one, two); var noise := worst(one, again)
		own = maxf(own, d.x)
		if d.y > theirs: theirs = d.y; theirs_at = tag
		# Fleety himself and every result must be exactly equal. The opponent may land within a centimetre of the same place.
		var same: bool = one.moves == two.moves and one.hit == two.hit and one.damage == two.damage and d.x == 0.0 and d.y < 0.01
		if tag.begins_with("reach "):
			var name: String = tag.trim_prefix("reach ").rsplit(" ", true, 1)[0]; var gap := float(tag.rsplit(" ", true, 1)[1])
			if not reach.has(name): reach[name] = {"same": true, "far": [0.0, 0.0], "n": 0}
			reach[name].same = reach[name].same and same; reach[name].n += 1
			if one.damage > 0: reach[name].far[0] = gap
			if two.damage > 0: reach[name].far[1] = gap
			if not same: print("  differs: %s  01 dmg %.1f hit tick %d, 05 dmg %.1f hit tick %d, his own state differs by %s, the opponent by %s" % [tag, one.damage, one.hit, two.damage, two.hit, d.x, d.y])
			continue
		plays += 1
		check(same, "%s: costumes 01 and 05 give the same %d ticks. His position, speed, damage, Last Cent, model offset and all 24 bones differ by %s, the opponent by %s (two runs of 01: %s, %s). Hit on tick %d for %.1f" % [tag, one.frames.size(), d.x, d.y, noise.x, noise.y, one.hit, one.damage])
	for name in reach:
		check(reach[name].same and reach[name].far[0] == reach[name].far[1], "reach of %s: same hit or miss, damage and hit tick at all %d distances from 1.1 to 3.3 m; farthest hit %.1f m on 01, %.1f m on 05" % [name, reach[name].n, reach[name].far[0], reach[name].far[1]])
	check(own == 0.0, "over all %d plays Fleety's own state is identical on both costumes to the last bit (largest difference %s)" % [order.size(), own])
	print("INFO the opponent's position differs by at most %.5f m, in '%s'" % [theirs, theirs_at])
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("FLEETY_COSTUME_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
