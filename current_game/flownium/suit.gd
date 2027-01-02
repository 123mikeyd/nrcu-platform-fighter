extends Node3D
## What shows the suit: the read-out over his head (stage pips, plating bar, re-arm wait) and the parts
## that fly in on Suit Up and burst off when the plating breaks: real pieces of the next body's own mesh.
const SEGMENTS := 5
var actor
var tag: Node3D
var pips: Array[MeshInstance3D] = []
var cells: Array[MeshInstance3D] = []
var wait_bar: MeshInstance3D
var title: Label3D
var flying: Array = []      # {node, bone, share, from, start, arrive, landed}
var loose: Array = []       # {node, speed, turn, age, life}
var fly_clock := 0.0
var fly_span := 0.0
var pulse := 0.0

func _ready() -> void:
	actor = get_parent()
	tag = Node3D.new(); tag.name = "SuitTag"; add_child(tag)
	_quad(1.04, 0.40, Color(0.04, 0.03, 0.08, 0.78), 1)
	for i in 3:
		var pip := _quad(0.17, 0.17, Color.WHITE, 3)
		pip.position = Vector3(-0.30 + 0.30 * i, 0.075, 0.002); pip.rotation.z = PI * 0.25
		pips.append(pip)
	for i in SEGMENTS:
		var cell := _quad(0.165, 0.075, Color.WHITE, 3)
		cell.position = Vector3(-0.37 + 0.185 * i, -0.115, 0.002)
		cells.append(cell)
	wait_bar = _quad(0.90, 0.075, Color(1.0, 0.25, 0.22), 4); wait_bar.position = Vector3(0, -0.115, 0.003)
	title = Label3D.new()
	title.pixel_size = 0.0038; title.font_size = 40; title.outline_size = 10
	title.no_depth_test = true; title.render_priority = 6; title.outline_render_priority = 5
	title.position = Vector3(0, 0.31, 0.003)
	tag.add_child(title)
	refresh()

func _quad(w: float, h: float, color: Color, order: int) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(w, h)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true; m.albedo_color = color; m.render_priority = order
	var node := MeshInstance3D.new(); node.mesh = q; node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tag.add_child(node)
	return node

func _tint(node: MeshInstance3D, color: Color) -> void:
	(node.material_override as StandardMaterial3D).albedo_color = color

## Stage: one lit diamond per stage. Plating: five cells, each worth a fifth of the plating. Re-arm: a red bar.
func refresh() -> void:
	if tag == null or actor.body.is_empty(): return
	var color := Color(str(actor.body.color))
	var hot := pulse > 0.0 and fmod(pulse, 0.12) > 0.06
	for i in 3: _tint(pips[i], (Color.WHITE if hot else color) if i < actor.stage else Color(0.32, 0.30, 0.38, 0.9))
	var full: float = actor.kit.rules.plating
	var left: float = actor.plating
	for i in SEGMENTS:
		cells[i].visible = actor.stage > 1 and actor.rearm <= 0.0
		var share := clampf((left - full / SEGMENTS * i) / (full / SEGMENTS), 0.0, 1.0)
		_tint(cells[i], Color(0.20, 0.19, 0.24, 0.9).lerp(Color.WHITE if hot else color.lightened(0.25), share))
	wait_bar.visible = actor.rearm > 0.0
	if wait_bar.visible:
		var s := clampf(actor.rearm / float(actor.kit.rules.rearm), 0.001, 1.0)
		wait_bar.scale.x = s; wait_bar.position.x = -0.45 * (1.0 - s)
	title.text = str(actor.body.name)
	title.modulate = color.lightened(0.3)

func tick(dt: float) -> void:
	pulse = maxf(0.0, pulse - dt)
	tag.visible = actor.controls_enabled and actor.stocks > 0 and actor.visible
	tag.position = Vector3(0, maxf(actor.bone_at("Head").y, actor.bone_at("Hips").y + 0.45 * actor.body_scale()) - actor.global_position.y + 0.80, 0.6)
	tag.scale = Vector3.ONE * (1.0 + 0.5 * pulse)
	refresh()
	_tick_flying(dt)
	_tick_loose(dt)

# ---------------- pieces ----------------
# The pieces are real parts of the next body: its own mesh, cut along the bones named in its body file
# (bodies/stage_N.json "pieces"). They are cut on first use and kept by this fighter only.
var parts := {}             # stage -> Array of {mesh, bone, centre}

func parts_of(st: int) -> Array:
	if parts.has(st): return parts[st]
	var out := []
	var body_mesh: MeshInstance3D = actor.skins[st]
	var sk: Skeleton3D = actor.sk
	var skin: Skin = body_mesh.skin
	var rows: Array = actor.bodies[st].pieces
	var owner := {}                       # skeleton bone -> which piece carries it
	for i in rows.size():
		for n in rows[i].bones: owner[sk.find_bone(n)] = i
	var piece_of_bind := PackedInt32Array(); var to_seat := []
	to_seat.resize(rows.size())
	for b in skin.get_bind_count():
		var named := str(skin.get_bind_name(b))
		var bone: int = sk.find_bone(named) if named != "" else skin.get_bind_bone(b)
		piece_of_bind.append(owner.get(bone, -1))
		for i in rows.size():
			if bone == sk.find_bone(rows[i].bones[0]): to_seat[i] = skin.get_bind_pose(b)      # mesh space -> the seat bone's space
	var material = body_mesh.get_active_material(0)
	if material is BaseMaterial3D:
		material = material.duplicate()
		material.cull_mode = BaseMaterial3D.CULL_DISABLED      # a loose shell is seen from inside too
	for surface in body_mesh.mesh.get_surface_count():
		var a: Array = body_mesh.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normals = a[Mesh.ARRAY_NORMAL]; var uvs = a[Mesh.ARRAY_TEX_UV]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]; var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vertices.size()))
		var per: int = bones.size() / vertices.size()
		# the piece that carries most of each vertex
		var home := PackedInt32Array(); home.resize(vertices.size())
		var share := PackedFloat32Array(); share.resize(rows.size())
		for v in vertices.size():
			share.fill(0.0)
			var best := -1; var most := 0.5
			for k in per:
				var piece := piece_of_bind[bones[v * per + k]]
				if piece < 0: continue
				share[piece] += weights[v * per + k]
				if share[piece] > most: most = share[piece]; best = piece
			home[v] = best
		var lists := []; var maps := []
		for i in rows.size(): lists.append([PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedInt32Array()]); maps.append({})
		for t in range(0, index.size(), 3):
			var votes := {}
			for c in 3: votes[home[index[t + c]]] = votes.get(home[index[t + c]], 0) + 1
			var piece := -1
			for key in votes:
				if votes[key] >= 2: piece = key
			if piece < 0 or to_seat[piece] == null: continue
			var seat_from: Transform3D = to_seat[piece]
			for c in 3:
				var v := index[t + c]
				if not maps[piece].has(v):
					maps[piece][v] = lists[piece][0].size()
					lists[piece][0].append(seat_from * vertices[v])
					lists[piece][1].append((seat_from.basis * normals[v]).normalized() if normals != null else Vector3.UP)
					lists[piece][2].append(uvs[v] if uvs != null else Vector2.ZERO)
				lists[piece][3].append(maps[piece][v])
		for i in rows.size():
			if lists[i][3].size() < 9: continue
			var arrays := []; arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = lists[i][0]; arrays[Mesh.ARRAY_NORMAL] = lists[i][1]; arrays[Mesh.ARRAY_TEX_UV] = lists[i][2]; arrays[Mesh.ARRAY_INDEX] = lists[i][3]
			var cut := ArrayMesh.new()
			cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			cut.surface_set_material(0, material)
			var centre := Vector3.ZERO
			for q in lists[i][0]: centre += q
			out.append({"mesh": cut, "bone": sk.find_bone(rows[i].bones[0]), "centre": centre / lists[i][0].size(), "name": str(rows[i].name)})
	parts[st] = out
	return out

func _part_node(part: Dictionary) -> MeshInstance3D:
	var node := MeshInstance3D.new(); node.mesh = part.mesh; node.top_level = true
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func seat(part: Dictionary) -> Transform3D:     # where a part sits on the body right now, in the world
	return actor.sk.global_transform * actor.sk.get_bone_global_pose(part.bone)

## A part drawn with its middle at `middle`, turned by `turn` from how it sits on the body.
static func _placed(seat_basis: Basis, turn: Basis, middle: Vector3, centre: Vector3, size := 1.0) -> Transform3D:
	var basis := (turn * seat_basis).scaled_local(Vector3.ONE * size)
	return Transform3D(basis, middle - basis * centre)

## Suit Up: the next stage's parts come in from all round him and seat themselves one after another.
func call_pieces(to_stage: int, span: float) -> void:
	drop_pieces()
	fly_clock = 0.0; fly_span = span
	var rows: Array = parts_of(to_stage)
	for i in rows.size():
		var node := _part_node(rows[i])
		var angle := 0.9 + i * 2.4
		var from: Vector3 = actor.global_position + Vector3(cos(angle) * 2.6, 1.1 + sin(angle) * 1.5, 0.5)
		var at := seat(rows[i])
		node.global_transform = _placed(at.basis, Basis.IDENTITY, from, rows[i].centre)
		flying.append({"node": node, "part": rows[i], "from": from, "start": span * 0.42 * i / maxf(1.0, rows.size()), "arrive": span * (0.50 + 0.46 * (i + 1) / rows.size()), "landed": false, "middle": from, "turn": Basis.IDENTITY})

func _tick_flying(dt: float) -> void:
	if flying.is_empty(): return
	fly_clock += dt
	for f in flying:
		var u := clampf((fly_clock - float(f.start)) / maxf(0.01, float(f.arrive) - float(f.start)), 0.0, 1.0)
		var goal: Transform3D = seat(f.part)
		var e := u * u * (3.0 - 2.0 * u)
		var home: Vector3 = goal * (f.part.centre as Vector3)
		f.middle = (f.from as Vector3).lerp(home, e * e) + Vector3(0, sin(PI * e) * 0.35, 0)
		f.turn = Basis(Vector3(0.3, 1, 0.2).normalized(), (1.0 - e) * 7.0)
		f.node.global_transform = _placed(goal.basis, f.turn, f.middle, f.part.centre)
		if u >= 1.0 and not f.landed:
			f.landed = true
			actor.fx.burst(home + Vector3(0, 0, 0.3), 4, 0.35, 0.14, Color(str(actor.bodies[mini(actor.stage + 1, 3)].glow)))
			actor.SOUND.play(actor, "steel", -17)

## The lock point: the parts are now the body.
func lock_pieces() -> void:
	for f in flying: f.node.queue_free()
	flying.clear()
	pulse = 0.45

func _throw(node: MeshInstance3D, part: Dictionary, middle: Vector3, basis: Basis, speed: Vector3, i: int, life: float) -> void:
	loose.append({"node": node, "part": part, "middle": middle, "basis": basis, "speed": speed, "turn": Vector3(sin(i * 1.7), cos(i * 0.9), 0.4).normalized(), "angle": 0.0, "age": 0.0, "life": life})

## Hit out of a Suit Up: whatever had arrived falls away.
func drop_pieces() -> void:
	for i in flying.size():
		var f: Dictionary = flying[i]
		_throw(f.node, f.part, f.middle, (f.turn as Basis) * seat(f.part).basis, Vector3(cos(i * 2.1) * 3.0, 2.5 + sin(i * 1.3), 0), i, 0.55)
	flying.clear()

## Plating break (or Purge): the stage's own parts burst off him.
func burst(from_stage: int, force := 1.0) -> void:
	var rows: Array = parts_of(from_stage)
	var mid: Vector3 = actor.global_position + Vector3(0, 1.0, 0)
	for i in rows.size():
		var at := seat(rows[i])
		var middle: Vector3 = at * (rows[i].centre as Vector3)
		var node := _part_node(rows[i])
		node.global_transform = _placed(at.basis, Basis.IDENTITY, middle, rows[i].centre)
		var out: Vector3 = middle - mid; out.z = 0.0
		out = (out.normalized() if out.length() > 0.05 else Vector3.UP) * (3.2 + 0.9 * sin(i * 2.3)) * force + Vector3(cos(i * 1.9) * 1.6, 2.6, 0)
		_throw(node, rows[i], middle, at.basis, out, i, 0.75)
	pulse = 0.45

func _tick_loose(dt: float) -> void:
	for i in range(loose.size() - 1, -1, -1):
		var l: Dictionary = loose[i]
		l.age += dt
		l.speed += Vector3(0, -14.0, 0) * dt
		l.middle += (l.speed as Vector3) * dt
		l.angle += 9.0 * dt
		var size := clampf(1.0 - smoothstep(0.6, 1.0, l.age / l.life), 0.02, 1.0)
		(l.node as MeshInstance3D).global_transform = _placed(l.basis, Basis(l.turn, l.angle), l.middle, l.part.centre, size)
		if l.age >= l.life:
			l.node.queue_free(); loose.remove_at(i)

func clear() -> void:
	for f in flying: f.node.queue_free()
	for l in loose: l.node.queue_free()
	flying.clear(); loose.clear()
	pulse = 0.0

func active_pieces() -> int:
	return flying.size() + loose.size()
