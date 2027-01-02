extends "res://tests/newcomer_kit_base.gd"
# Nous Girl's costume 05, the Hermes armour: another body on the same skeleton, with a caduceus.
#   1. one skeleton: the first 70 bones of both bodies, bone by bone; the armour adds one, mixamorig_Staff
#   2. the same play: the same real key presses on costume 01, on 05 and on 01 again, in separate matches. Every tick it
#      records where both fighters are, how fast they move, their damage, her Groove and her move, and the 22 bones of her body (the 48 skirt bones carry nothing on the armour).
#   3. the staff rule, measured on 05 in every tick of every play: gone from the first hit frame of every move, never under
#      the floor, never through her body or head
#   4. the costume picker (real V and C keys on the select screen), the preview picture and the results-screen body
# -- record=<file>  also writes every record of the first run (costume 01) to a file, to compare two versions of the game.
var looks := ["01", "05", "01"]      # the third run is the control: costume 01 against itself
const H := "mixamorig_"
const THEIRS := [2, 3, 6, 7]         # the opponent's position and speed
const STATE := 15                    # numbers in a record before the bones
var costume := "01"
var book := {}
var order := []
var body_bones := []                 # the 22 bones of her body (the 48 skirt bones carry nothing on the armour and are not compared)
var arm_bones := []                  # places in body_bones of her right arm: the only bones allowed to differ
var rule := {"ticks": 0, "out_ticks": 0, "pierced": 0, "worst_floor": 9.0, "closest": 9.0, "late": 0, "late_size": 0.0, "far": 0.0, "where": "", "near": ""}
var gauge := {}                      # per body: what is needed to skin it by hand
var parts := {}                      # which part of her the staff passed through, if it ever did
var odd := {}
var odd_bone := -1
var nearest := ""                    # the part of her that was nearest the shaft in the last measurement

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
		a.damage_percent, b.damage_percent, float(a.groove), a.hitstun, b.hitstun, a.facing, float(a.step_links)])
	for i in body_bones:
		var t: Transform3D = a.skeleton.get_bone_global_pose(i)
		out.append_array(PackedFloat32Array([t.origin.x, t.origin.y, t.origin.z, t.basis.x.x, t.basis.x.y, t.basis.y.y, t.basis.y.z, t.basis.z.z]))
	return out

# ---------------- measuring the staff against the drawn body ----------------
func gauge_of(sk: Skeleton3D) -> Dictionary:
	if gauge.has(sk.get_instance_id()): return gauge[sk.get_instance_id()]
	var body: MeshInstance3D = sk.get_parent().find_children("*", "MeshInstance3D", true, false)[0]
	var data: Array = body.mesh.surface_get_arrays(0); var skin: Skin = body.skin
	var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]; var per: int = data[Mesh.ARRAY_BONES].size() / verts.size()
	var binds := []; var kind := []          # kind of each bind: 0 body, 1 staff, 2 right hand
	for i in skin.get_bind_count():
		var bone: int = sk.find_bone(skin.get_bind_name(i)) if skin.get_bind_bone(i) < 0 else skin.get_bind_bone(i)
		var name := sk.get_bone_name(bone)
		binds.append([bone, skin.get_bind_pose(i)]); kind.append(1 if name == H + "Staff" else (2 if name == H + "RightHand" else 0))
	var owner := PackedInt32Array(); owner.resize(verts.size()); var lead := PackedInt32Array(); lead.resize(verts.size())
	for v in verts.size():
		var best := 0.0; var who := 0; var held := false
		for j in per:
			var w: float = data[Mesh.ARRAY_WEIGHTS][v * per + j]
			if w > best: best = w; who = kind[data[Mesh.ARRAY_BONES][v * per + j]]; lead[v] = binds[data[Mesh.ARRAY_BONES][v * per + j]][0]
			if w > 0.02 and kind[data[Mesh.ARRAY_BONES][v * per + j]] == 2: held = true
		owner[v] = 2 if held and who != 1 else who      # the hand that holds it, wrist included
	var tris := PackedInt32Array(); var index: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	for t in range(0, index.size(), 3):
		if owner[index[t]] == 0 or owner[index[t + 1]] == 0 or owner[index[t + 2]] == 0:
			if owner[index[t]] != 1: tris.append_array(PackedInt32Array([index[t], index[t + 1], index[t + 2]]))
	var g := {"sk": sk, "verts": verts, "bones": data[Mesh.ARRAY_BONES], "weights": data[Mesh.ARRAY_WEIGHTS], "per": per, "binds": binds, "owner": owner, "tris": tris, "top": 0.0, "cloth": 0, "lead": lead}
	for s in body.mesh.get_surface_count():      # height without the staff, and how many vertices ride a skirt bone: every surface
		var d: Array = body.mesh.surface_get_arrays(s); var n: int = d[Mesh.ARRAY_VERTEX].size(); var q: int = d[Mesh.ARRAY_BONES].size() / n
		for v in n:
			var staff_vertex := false; var cloth := false
			for j in q:
				if d[Mesh.ARRAY_WEIGHTS][v * q + j] <= 0.0: continue
				var name := sk.get_bone_name(binds[d[Mesh.ARRAY_BONES][v * q + j]][0])
				staff_vertex = staff_vertex or name == H + "Staff"; cloth = cloth or "Skirt" in name
			if not staff_vertex: g.top = maxf(g.top, d[Mesh.ARRAY_VERTEX][v].y)
			if cloth: g.cloth += 1
	gauge[sk.get_instance_id()] = g
	return g

# The staff against her body right now. Returns [triangles of her body the staff passes through, metres between the shaft
# and the nearest part of her that is not the hand holding it, metres the lowest point of the staff is above `floor_y`].
func staff_now(sk: Skeleton3D, staff, floor_y: float) -> Array:
	var g := gauge_of(sk)
	var pose := []
	for b in g.binds: pose.append(sk.global_transform * sk.get_bone_global_pose(b[0]) * b[1])
	var verts: PackedVector3Array = g.verts; var per: int = g.per; var at := PackedVector3Array(); at.resize(verts.size())
	var ends: Array = staff.points()
	var closest := 9.0
	for v in verts.size():
		if g.owner[v] == 1: continue
		var p := Vector3.ZERO
		for j in per:
			var w: float = g.weights[v * per + j]
			if w > 0.0: p += w * (pose[g.bones[v * per + j]] * verts[v])
		at[v] = p
		if g.owner[v] == 0:
			var gap := Geometry3D.get_closest_point_to_segment(p, ends[0], ends[1]).distance_to(p)
			if gap < closest: closest = gap; nearest = sk.get_bone_name(g.lead[v]).trim_prefix(H)
	var pierced := 0; var tris: PackedInt32Array = g.tris
	for t in range(0, tris.size(), 3):
		var a := at[tris[t]]; var b := at[tris[t + 1]]; var c := at[tris[t + 2]]
		if Geometry3D.segment_intersects_triangle(ends[0], ends[1], a, b, c) != null or Geometry3D.segment_intersects_triangle(ends[2], ends[3], a, b, c) != null:
			pierced += 1; var part := sk.get_bone_name(g.lead[tris[t]]).trim_prefix(H) + (" (full size)" if staff.size > 0.99 else " (changing size)")
			parts[part] = parts.get(part, 0) + 1
	var low := 9.0
	for e in ends: low = minf(low, e.y - floor_y)
	return [pierced, closest, low]

func judge(a, tag: String, tick: int) -> void:
	var staff = a.poses.staff
	rule.ticks += 1
	if a.move_name != "" and staff.size > 0.002:
		# still folding away as the move starts: allowed for the first three ticks, and never where it could reach anyone
		var first_hit := 9.0
		if a.kit.normals.has(a.move_name): first_hit = float(a.kit.normals[a.move_name].hits[0][0])
		if a.move_clock >= minf(first_hit, 0.065): rule.late += 1; rule.late_size = maxf(rule.late_size, staff.size)
	if staff.size <= 0.02: return
	rule.out_ticks += 1
	var m := staff_now(a.skeleton, staff, a.global_position.y)
	if m[0] > 0:
		rule.pierced += m[0]; rule.where = "%s tick %d (size %.2f)" % [tag, tick, staff.size]
		var kind: String = tag.trim_prefix("reach ").rsplit(" ", true, 1)[0]; odd[kind] = odd.get(kind, 0) + 1
	if m[1] < rule.closest: rule.closest = m[1]; rule.near = "%s, in %s tick %d" % [nearest, tag, tick]
	rule.worst_floor = minf(rule.worst_floor, m[2])
	for e in staff.points(): rule.far = maxf(rule.far, absf(e.x - a.global_position.x))

# ---------------- the plays ----------------
func stage(a, b, gap: float, face: int, height := 0.0) -> void:
	await place(a, b, gap, face, height)
	a.groove = 0; a.damage_percent = 0.0; b.damage_percent = 0.0
	if height == 0.0: await ticks(40)          # long enough for the staff to be back in her hand on costume 05
	a.global_position = Vector3(-face * gap, height if height > 0 else a.global_position.y, 0); b.global_position = Vector3(0, b.global_position.y, 0)
	a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO
	a.frame_clock = 0.2; a.poses.stride = 0.0       # 0.2 s into a beat: every press below is off the beat unless it says otherwise
	seed(20261231)

func watch(run: int, tag: String, a, b, n: int) -> void:
	var frames := []; var moves := []; var hit := -1; var start: float = b.damage_percent; var away := []
	var armour: bool = a.get("hermes") == true
	for i in n:
		await ticks(1)
		frames.append(snap(a, b)); moves.append(a.move_name)
		away.append(not armour or a.poses.staff.size <= 0.002)
		if hit < 0 and b.damage_percent > start: hit = i
		if armour: judge(a, tag, i)
	book[run][tag] = {"frames": frames, "moves": moves, "hit": hit, "damage": b.damage_percent - start, "away": away}
	if run == 0: order.append(tag)

func one_run(run: int) -> void:
	costume = looks[run]; book[run] = {}
	await launch("nous_girl", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	if body_bones.is_empty():
		for i in 70:
			if not "Skirt" in a.skeleton.get_bone_name(i): body_bones.append(i)
		for n in ["RightArm", "RightForeArm", "RightHand"]: arm_bones.append(body_bones.find(a.skeleton.find_bone(H + n)))
	for face in [1, -1]:
		var side := "right" if face == 1 else "left"
		for row in [["SNARE", 0, 1.12, 0.0, 40], ["TURNTABLE", 1, 1.12, 0.0, 50], ["TREBLE KICK", KEY_W, 1.12, 0.0, 50], ["BREAKBEAT", KEY_S, 1.12, 0.0, 55],
				["FEEDBACK", 0, 1.12, 0.8, 55], ["SIDE B", 1, 1.12, 0.6, 50], ["HIGH NOTE", KEY_W, 0.2, 0.6, 50], ["BASS STOMP", KEY_S, 0.12, 3.0, 70]]:
			await stage(a, b, row[2], face, row[3])
			hit(fwd(face) if row[1] == 1 else row[1])
			await watch(run, "%s %s" % [row[0], side], a, b, row[4])
		await stage(a, b, -1.12, face, 0.7)
		hit(back(face), 14)
		await watch(run, "REWIND %s" % side, a, b, 50)
		await stage(a, b, 1.12, face)
		press_string()
		await watch(run, "Snare, Hi-Hat, Kick Drum %s" % side, a, b, 95)
		await stage(a, b, 5.0, face)
		run_in(a, b, face)
		await watch(run, "CROWD SURF %s" % side, a, b, 110)
		for row in [["Bass Note", 0, 3, 0, 3.0, 70], ["Beat Step", 1, 3, 0, 1.6, 50], ["Volume Up", KEY_W, 3, 0, 1.12, 90], ["Drop the Beat", KEY_S, 3, 0, 1.2, 60], ["Drop the Beat with three Groove", KEY_S, 3, 3, 1.2, 60]]:
			await stage(a, b, row[4], face); a.groove = row[3]
			special_key(fwd(face) if row[1] == 1 else row[1], row[2])
			await watch(run, "%s %s" % [row[0], side], a, b, row[5])
		await stage(a, b, 1.12, face); a.frame_clock = 0.0     # pressed on the beat: harder, and it stores Groove
		hit(fwd(face))
		await watch(run, "TURNTABLE on the beat %s" % side, a, b, 50)
		await stage(a, b, 4.0, face)
		a.hit_source = b; a.damage_percent = 65.0
		a.receive_contact_hit(15.0, Vector3(-face * 0.25, 1, 0), 5.5, a.global_position + Vector3(0, 1.0, 0), "body")
		await watch(run, "launched %s" % side, a, b, 130)
		await stage(a, b, 4.0, face)
		a.hit_source = b
		a.receive_contact_hit(3.0, Vector3(-face, 0.2, 0), 1.0, a.global_position + Vector3(0, 1.0, 0), "body")
		await watch(run, "light hit %s" % side, a, b, 70)
		await stage(a, b, 4.0, face)
		key(KEY_E, true); await ticks(2); key(KEY_E, false)
		await watch(run, "taunt %s" % side, a, b, 175)
		await stage(a, b, 4.0, face)
		jumps()
		await watch(run, "jump and mid-air jump %s" % side, a, b, 95)
		await stage(a, b, 4.0, face)
		crouch()
		await watch(run, "crouch and stand %s" % side, a, b, 110)
		await stage(a, b, 6.0, face)
		there_and_back(face)
		await watch(run, "run, stop, run back %s" % side, a, b, 150)
		await stage(a, b, 4.0, face)
		await watch(run, "standing at rest %s" % side, a, b, 90)
	for row in [["SNARE", "F", 0], ["TURNTABLE", "F", 1], ["TREBLE KICK", "F", KEY_W], ["BREAKBEAT", "F", KEY_S], ["Bass Note", "G", 0], ["Beat Step", "G", 1], ["Drop the Beat", "G", KEY_S]]:
		for step in 12:
			var gap := 1.1 + 0.2 * step
			await stage(a, b, gap, 1)
			if row[1] == "F": hit(KEY_D if row[2] == 1 else row[2])
			else: special_key(KEY_D if row[2] == 1 else row[2])
			await watch(run, "reach %s %.1f" % [row[0], gap], a, b, 70)

func press_string() -> void:
	for i in 3:
		await hit(0, 2); await ticks(9)
func run_in(a, b, face: int) -> void:
	key(fwd(face), true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.1: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false)
func jumps() -> void:
	key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(22)
	key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false)
func crouch() -> void:
	key(KEY_S, true); await ticks(50); key(KEY_S, false)
func there_and_back(face: int) -> void:
	key(fwd(face), true); await ticks(40); key(fwd(face), false); await ticks(45)
	key(back(face), true); await ticks(30); key(back(face), false)

# Largest differences between two records: [her own state and the results, the opponent's position and speed,
# her 19 body bones that are not the right arm, her right arm while the staff is away, her right arm while it is out]
func worst(x: Dictionary, y: Dictionary, away: Array) -> Array:
	var out := [0.0, 0.0, 0.0, 0.0, 0.0]
	for i in x.frames.size():
		var p: PackedFloat32Array = x.frames[i]; var q: PackedFloat32Array = y.frames[i]
		for k in p.size():
			var d := absf(p[k] - q[k])
			if d == 0.0: continue
			if k < STATE: out[1 if k in THEIRS else 0] = maxf(out[1 if k in THEIRS else 0], d)
			elif ((k - STATE) / 8) in arm_bones:
				if (k - STATE) % 8 < 3: out[3 if away[i] else 4] = maxf(out[3 if away[i] else 4], d)
			elif d > out[2]: out[2] = d; odd_bone = body_bones[(k - STATE) / 8]
	return out

func skeletons() -> void:
	var old: Node3D = load("res://newcomers/nous_girl/nous_girl.glb").instantiate(); var new: Node3D = load("res://newcomers/nous_girl/nous_girl_hermes.glb").instantiate()
	root.add_child(old); root.add_child(new)
	var a: Skeleton3D = old.find_children("*", "Skeleton3D", true, false)[0]; var b: Skeleton3D = new.find_children("*", "Skeleton3D", true, false)[0]
	var same := a.get_bone_count() == 70 and b.get_bone_count() == 71; var far := 0.0
	for i in mini(a.get_bone_count(), b.get_bone_count()):
		same = same and a.get_bone_name(i) == b.get_bone_name(i) and a.get_bone_parent(i) == b.get_bone_parent(i)
		var p := a.get_bone_rest(i); var q := b.get_bone_rest(i)
		far = maxf(far, p.origin.distance_to(q.origin))
		for k in 3: far = maxf(far, (p.basis[k] - q.basis[k]).length())
	check(same and far == 0.0, "both bodies: the armour has all %d bones of her first body with the same names, order and parents; rest poses differ by %s" % [a.get_bone_count(), far])
	var extra := b.get_bone_count() - 1
	check(b.get_bone_name(extra) == H + "Staff" and b.get_bone_parent(extra) == b.find_bone(H + "RightHand"), "the armour adds one bone after them: %s, child of %s" % [b.get_bone_name(extra), b.get_bone_name(b.get_bone_parent(extra))])
	check(str(a.get_path_to(old)) == str(b.get_path_to(new)), "the skeleton sits at the same place in both scenes, so the recorded results clips find it")
	var ga := gauge_of(a); var gb := gauge_of(b)
	check(absf(gb.top - 1.66) < 0.005, "the armour stands %.3f m to the tips of her cap wings, staff left out (her first body measures %.3f m)" % [gb.top, ga.top])
	check(gb.cloth == 0 and ga.cloth > 0, "no vertex of the armour rides a skirt bone (%d do on her first body)" % ga.cloth)
	old.free(); new.free(); gauge.clear()

func picker() -> void:
	var C = load("res://scripts/match_config.gd")
	check(C.costume_ids("nous_girl") == ["01", "02", "03", "04", "05"] and C.default_costume("nous_girl") == "01", "Nous Girl has five costumes, 01 still the default")
	check(C.costume_name("nous_girl", "05") == "Hermes Armour" and C.valid_costume("nous_girl", "05"), "costume 05 is named %s" % C.costume_name("nous_girl", "05"))
	var art: String = C.costume_portrait("nous_girl", "05")
	var own := ResourceLoader.exists(art) and FileAccess.get_md5(art) != FileAccess.get_md5(C.costume_portrait("nous_girl", "01"))
	check(own, "costume 05 has its own select-screen picture: %s" % art)
	if arena: arena.free()
	arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	arena.show_setup(); arena.setup.return_to_fighters(); arena.setup.activate_slot(0)
	await ticks(20)
	arena.setup.tiles["nous_girl"].pressed.emit(); await ticks(10)
	var box: OptionButton = arena.setup.rows[0].costume
	var seen := [box.get_selected_metadata()]
	for k in [KEY_V, KEY_V, KEY_V, KEY_V, KEY_C, KEY_V, KEY_V]:
		key(k, true); await ticks(3); key(k, false); await ticks(8)
		seen.append(box.get_selected_metadata())
	check(seen == ["01", "02", "03", "04", "05", "04", "05", "01"], "select screen, real V and C keys step through the costumes: %s" % str(seen))
	key(KEY_C, true); await ticks(3); key(KEY_C, false); await ticks(8)
	check(box.get_selected_metadata() == "05" and box.get_item_text(box.selected) == "Hermes Armour", "C from the first costume wraps to the fifth, shown as '%s'" % box.get_item_text(box.selected))
	if own:
		var shown: Texture2D = arena.setup.figure_texture("nous_girl", "05")
		check(shown != null and shown.resource_path == art, "the select card draws the armour picture for costume 05")
	arena.free(); arena = null

func results() -> void:
	costume = "05"
	await launch("nous_girl", "nous_girl")
	var entries := [{"id": "nous_girl", "color": arena.fighters[0].body_color, "costume": "05"}, {"id": "nous_girl", "color": arena.fighters[1].body_color, "costume": "01"}]
	arena.victory_screen.show_results(entries.slice(0, 1), entries.slice(1), "TEST"); await ticks(45)
	var found := {}
	for n in arena.victory_screen.find_children("*", "Node3D", true, false):
		if "costume_id" in n and "character_id" in n and n.character_id == "nous_girl": found[n.costume_id] = n
	check(found.has("05") and found.has("01"), "the results screen shows both costumes")
	if found.has("05") and found.has("01"):
		var body: Node3D = found["05"].get_node("Model"); var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
		check(body.scene_file_path.get_file() == "nous_girl_hermes.glb" and found["01"].get_node("Model").scene_file_path.get_file() == "nous_girl.glb", "results screen: costume 05 is drawn with %s, costume 01 with %s" % [body.scene_file_path.get_file(), found["01"].get_node("Model").scene_file_path.get_file()])
		var worst_low := 9.0; var pierced := 0; var closest := 9.0; var low_max := -9.0; var near := ""
		for i in 150:      # the idle clip and into the taunt clip
			await ticks(1)
			if body.staff == null: break
			var m := staff_now(sk, body.staff, found["05"].global_position.y)
			pierced += m[0]; worst_low = minf(worst_low, m[2]); low_max = maxf(low_max, m[2])
			if m[1] < closest: closest = m[1]; near = "%s, tick %d" % [nearest, i]
		check(body.staff != null and body.staff.size > 0.99 and pierced == 0 and worst_low > 0.0 and low_max < 0.03 and closest > 0.012,
			"results screen, 150 ticks: the staff is full size in her right hand, its foot %.1f to %.1f cm above the podium, through her body %d times, the shaft never nearer than %.1f cm to anything but the hand holding it (nearest: her %s)" % [worst_low * 100, low_max * 100, pierced, closest * 100, near])
	arena.victory_screen.clear(); await ticks(5)

func run() -> void:
	var record := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("record="): record = arg.trim_prefix("record=")
	skeletons()
	for r in looks.size(): await one_run(r)
	if record != "":
		var f := FileAccess.open(record, FileAccess.WRITE)
		for tag in order:
			f.store_line(tag); f.store_line(str(book[0][tag].moves)); f.store_line(str([book[0][tag].hit, book[0][tag].damage]))
			for fr in book[0][tag].frames: f.store_buffer((fr as PackedFloat32Array).to_byte_array())
		f.close()
		print("RECORD ", record, " md5 ", FileAccess.get_md5(record), " plays ", order.size())
	var reach := {}; var own := 0.0; var bones := 0.0; var theirs := 0.0; var theirs_at := ""; var arm_away := 0.0; var arm_out := 0.0; var out_in_move := 0; var control := 0.0
	for tag in order:
		var one: Dictionary = book[0][tag]; var two: Dictionary = book[1][tag]; var again: Dictionary = book[2][tag]
		var d := worst(one, two, two.away); var noise := worst(one, again, two.away)
		own = maxf(own, d[0]); bones = maxf(bones, d[2]); arm_away = maxf(arm_away, d[3]); arm_out = maxf(arm_out, d[4]); control = maxf(control, maxf(noise[0], maxf(noise[2], maxf(noise[3], noise[4]))))
		if d[1] > theirs: theirs = d[1]; theirs_at = tag
		var same: bool = one.moves == two.moves and one.hit == two.hit and one.damage == two.damage and d[0] == 0.0 and d[2] == 0.0 and d[1] < 0.01
		if tag.begins_with("reach "):
			var name: String = tag.trim_prefix("reach ").rsplit(" ", true, 1)[0]; var gap := float(tag.rsplit(" ", true, 1)[1])
			if not reach.has(name): reach[name] = {"same": true, "far": [0.0, 0.0], "n": 0}
			reach[name].same = reach[name].same and same; reach[name].n += 1
			if one.damage > 0: reach[name].far[0] = gap
			if two.damage > 0: reach[name].far[1] = gap
			if not same: print("  differs: %s  01 dmg %.1f hit tick %d, 05 dmg %.1f hit tick %d, her own state differs by %s, bones by %s, the opponent by %s" % [tag, one.damage, one.hit, two.damage, two.hit, d[0], d[2], d[1]])
			continue
		if d[2] > 0.0: print("INFO %s: the bone that differs most is %s" % [tag, arena.fighters[0].skeleton.get_bone_name(odd_bone)])
		check(same, "%s: costumes 01 and 05 give the same %d ticks. Her position, speed, damage, Groove and 19 body bones differ by %s, the opponent by %s; her right arm by %.3f m (staff away) and %.3f m (staff out). Hit on tick %d for %.1f" % [tag, one.frames.size(), maxf(d[0], d[2]), d[1], d[3], d[4], one.hit, one.damage])
	for name in reach:
		check(reach[name].same and reach[name].far[0] == reach[name].far[1], "reach of %s: same hit or miss, damage and hit tick at all %d distances from 1.1 to 3.3 m; farthest hit %.1f m on 01, %.1f m on 05" % [name, reach[name].n, reach[name].far[0], reach[name].far[1]])
	check(own == 0.0 and bones == 0.0, "over all %d plays her position, speed, damage, Groove and the 19 body bones outside her right arm are identical on both costumes to the last bit (largest difference %s)" % [order.size(), maxf(own, bones)])
	check(control == 0.0, "two runs of costume 01 are identical in everything of hers (largest difference %s)" % control)
	check(arm_away < 0.12, "with the staff put away her right wrist is at most %.3f m from where it is on costume 01 (her fist rests under the cap wing instead of on a headphone)" % arm_away)
	print("INFO with the staff in her hand her right arm is up to %.3f m from costume 01's (hand on the staff instead of on the headphone); the opponent's position differs by at most %.5f m, in '%s'" % [arm_out, theirs, theirs_at])
	check(rule.late == 0, "staff rule, %d ticks on costume 05: the staff is gone from the first hit frame of every move (ticks where it was not: %d, largest size then %.2f)" % [rule.ticks, rule.late, rule.late_size])
	check(rule.pierced == 0, "staff rule: in the %d ticks it was out or folding away it passed through her body or head %d times %s" % [rule.out_ticks, rule.pierced, rule.where])
	if rule.pierced > 0: print("INFO passed through: ", parts, "  ticks per play: ", odd)
	check(rule.worst_floor > 0.0, "staff rule: its lowest point is never under the floor (lowest %.1f cm above it)" % (rule.worst_floor * 100))
	check(rule.closest > 0.012, "staff rule: the shaft (1.2 cm thick) is never nearer than %.1f cm to any part of her but the hand that holds it (nearest: her %s)" % [rule.closest * 100, rule.near])
	check(rule.far < 0.75 and rule.far < reach.get("SNARE", {"far": [0.0]}).far[0], "staff rule: no part of it is ever more than %.2f m ahead of or behind her; Snare, her shortest attack, still hits from %.1f m" % [rule.far, reach.get("SNARE", {"far": [0.0]}).far[0]])
	var a = arena.fighters[0]
	check(a.poses.skirt != null, "costume 01 keeps her skirt solver")
	costume = "05"; await launch("nous_girl", "teknium"); a = arena.fighters[0]
	check(a.hermes and a.poses.skirt == null and a.skeleton.get_bone_count() == 71, "costume 05 runs no skirt code: the solver is off and nothing is weighted to the 48 skirt bones")
	# standing in the staff does nothing to an opponent
	var b = arena.fighters[1]
	await place(a, b, 1.12, 1); await ticks(90)
	key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(170)
	check(a.poses.staff.size > 0.99 or a.poses.staff.hold > 0.0, "the staff is out while she stands and taunts")
	check(b.damage_percent == 0.0 and absf(b.velocity.x) < 0.01, "an opponent 1.12 m away through her rest and taunt takes no damage and is not pushed (%.1f%%)" % b.damage_percent)
	await results()
	await picker()
	if arena: arena.queue_free()
	await ticks(3); OS.delay_msec(500); await ticks(2)
	print("NOUS_GIRL_COSTUME_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
