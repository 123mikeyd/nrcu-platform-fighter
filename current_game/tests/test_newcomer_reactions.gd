extends SceneTree
# What a fighter's body does when it is hit, launched, and when it jumps again in the air.
#   godot --path . --headless --fixed-fps 60 -s res://tests/test_newcomer_reactions.gd -- <id> [<id> ...]
# No ids: every playable fighter. Checklist items 27 to 29 (newcomers/CHECKLIST.md).
# Real matches; hits are delivered the way attacks deliver them (receive_contact_hit), jumps through try_jump().
# It reads bone poses, so a fighter drawn without a Skeleton3D (GGB, Don Piedro) is reported as NOT MEASURED.
const FLINCH_MIN := 15.0      # degrees a main body bone must leave the idle pose on a light hit
const TUMBLE_TURN_MIN := 75.0 # degrees the body must turn in total while launched
const TUMBLE_POSE_MIN := 25.0 # degrees the launched pose must differ from the hit pose
const JUMP_NEW_MIN := 15.0    # degrees the mid-air jump must differ from every moment of the first jump
const JUMP_TURN_MIN := 45.0   # or: extra degrees the body turns during the mid-air jump
const CORE := ["spine", "chest", "head", "neck", "arm", "leg", "thigh", "calf", "shin", "shoulder", "foot"]
const NOT_CORE := ["hand", "finger", "thumb", "index", "middle", "ring", "pinky", "toe", "skirt", "hair", "cape", "cloth", "robe", "gown", "tail", "ear", "twist", "roll"]
var game
var checks := 0
var failures := 0
var unmeasured := []

func _initialize() -> void: call_deferred("run")

func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok: failures += 1
	print(("PASS " if ok else "FAIL ") + text)

func step(n := 1) -> void:
	for i in n:
		await physics_frame
		await process_frame

func is_core(n: String) -> bool:
	n = n.to_lower()
	for x in NOT_CORE:
		if n.contains(x): return false
	for x in CORE:
		if n.contains(x): return true
	return false

func hip_index(s) -> int:
	for i in s.get_bone_count():
		var n: String = s.get_bone_name(i).to_lower()
		if n.contains("hips") or n.contains("pelvis"): return i
	for i in s.get_bone_count():
		if s.get_bone_parent(i) < 0: return i
	return 0

func ok_basis(b: Basis) -> bool:
	return absf(b.determinant()) > 1e-6

# Bone orientations relative to the hips, the hips' orientation in the world, and the clip names playing.
func snap(p) -> Dictionary:
	var limbs := {}
	var core := {}
	var world = null
	var most := -1
	for s in p.find_children("*", "Skeleton3D", true, false):
		if not s.is_visible_in_tree() or s.get_bone_count() == 0: continue
		var hb: Basis = s.get_bone_global_pose(hip_index(s)).basis
		if not ok_basis(hb): continue
		hb = hb.orthonormalized()
		var inv := hb.inverse()
		for i in s.get_bone_count():
			var b: Basis = s.get_bone_global_pose(i).basis
			if not ok_basis(b): continue
			var k := "%d:%d" % [s.get_instance_id(), i]
			limbs[k] = inv * b.orthonormalized()
			if is_core(s.get_bone_name(i)): core[k] = true
		if s.get_bone_count() > most and ok_basis(s.global_transform.basis):
			most = s.get_bone_count()
			world = s.global_transform.basis.orthonormalized() * hb
	var clips := {}
	for ap in p.find_children("*", "AnimationPlayer", true, false):
		if ap.current_animation != "": clips[str(ap.current_animation)] = true
	for v in p.find_children("*", "", true, false):
		var c = v.get("current_clip")
		if c != null and str(c) != "": clips[str(c)] = true
	return {"limbs": limbs, "core": core, "world": world, "clips": clips}

func ang(a: Vector3, b: Vector3) -> float:
	return rad_to_deg(acos(clampf(a.normalized().dot(b.normalized()), -1.0, 1.0)))

func bdiff(a: Basis, b: Basis) -> float:
	return maxf(ang(a.x, b.x), maxf(ang(a.y, b.y), ang(a.z, b.z)))

# Largest difference over the main body bones (spine, head, arms, legs); all bones if the rig names fewer than six.
func core_diff(a: Dictionary, b: Dictionary) -> float:
	var m := 0.0
	var keys: Array = a.core.keys() if a.core.size() >= 6 else a.limbs.keys()
	for k in keys:
		if a.limbs.has(k) and b.limbs.has(k): m = maxf(m, bdiff(a.limbs[k], b.limbs[k]))
	return m

func up_of(s: Dictionary, u_local: Vector3) -> Vector3:
	return (s.world * u_local).normalized() if s.world != null else Vector3.UP

# Follow the body while `on` holds. Returns how far it left the idle pose, how far it turned, and its frames.
func follow(p, idle: Dictionary, on: Callable, max_ticks: int, grace := 30) -> Dictionary:
	var u_local: Vector3 = idle.world.inverse() * Vector3.UP if idle.world != null else Vector3.UP
	var r := {"ticks": 0, "core_max": 0.0, "tilt_max": 0.0, "turned": 0.0, "clips": {}, "peak": null, "frames": []}
	var prev = null
	var waited := 0
	for t in max_ticks:
		await step()
		if not on.call():
			if r.ticks > 0: break
			waited += 1
			if waited > grace: break
			continue
		var s := snap(p)
		r.ticks += 1
		r.frames.append(s)
		r.clips.merge(s.clips)
		var d := core_diff(s, idle)
		if d >= r.core_max:
			r.core_max = d
			r.peak = s
		var up := up_of(s, u_local)
		r.tilt_max = maxf(r.tilt_max, ang(up, Vector3.UP))
		if prev != null: r.turned += ang(up, up_of(prev, u_local))
		prev = s
	return r

func start(id: String) -> bool:
	if is_instance_valid(game):
		game.queue_free()
		await step(6)
	var config = load("res://scripts/match_config.gd")
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var slots = config.default_slots()
	slots[0].character = id
	slots[1].character = "teknium" if id == "quark" else "quark"
	slots[1].kind = "human"
	slots[2].kind = "empty"
	slots[3].kind = "empty"
	if not game.start_match(slots, false):
		print("INFO %s: start_match refused the slots" % id)
		return false
	for i in 40:
		await step(15)
		if game.fighters.size() >= 2 and game.fighters[0].controls_enabled: break
	if game.fighters.size() < 2 or game.fighters[0].character_id != id:
		print("INFO %s: fighters in the match: %s" % [id, str(game.fighters.map(func(x): return x.character_id))])
		return false
	return true

func fresh(p, q) -> void:
	p.reset_fighter(Vector3.ZERO, true)
	q.reset_fighter(Vector3(5, 0, 0), true)
	await step(45)

func r1(x: float) -> String: return str(snappedf(x, 0.1))

func run() -> void:
	var unlocks = load("res://scripts/unlocks.gd")
	unlocks.path_override = "user://qa_only_unlocks.json"
	var f := FileAccess.open(unlocks.path_override, FileAccess.WRITE)
	f.store_string(JSON.stringify({"unlocked": load("res://scripts/roster.gd").ids()}))
	f.close()
	var tumble_script = load("res://scripts/launch_tumble.gd")
	var ids: Array = Array(load("res://scripts/release_scope.gd").PLAYABLE)
	var only := OS.get_cmdline_user_args()
	if not only.is_empty(): ids = Array(only)
	for id in ids:
		var started: bool = await start(id)
		if not started:
			check(false, "%s: the match starts" % id)
			continue
		var p = game.fighters[0]
		var q = game.fighters[1]
		await fresh(p, q)
		var idle := snap(p)
		await step(10)
		var noise := core_diff(snap(p), idle)
		if idle.limbs.is_empty():
			unmeasured.append(id)
			print("NOT MEASURED %s: no skeleton to read; film the hit, the launch and the mid-air jump instead" % id)
			continue

		# --- item 27: a light hit makes the body flinch ---
		tumble_script.REEL_CHANCE = 0.0
		p.damage_percent = 0.0
		p.hit_source = q
		p.receive_contact_hit(3.0, Vector3(-1, 0.2, 0), 1.0, p.global_position + Vector3(0, 1.0, 0), "body")
		var light: Dictionary = await follow(p, idle, func(): return p.hitstun > 0, 90)
		check(light.core_max - noise >= FLINCH_MIN, "%s flinches on a light hit: body leaves idle by %s deg (idle sway %s, need %s more)" % [id, r1(light.core_max), r1(noise), r1(FLINCH_MIN)])

		# --- item 28: a launch makes the body tumble ---
		await fresh(p, q)
		p.damage_percent = 40.0
		p.hit_source = q
		p.receive_contact_hit(9.0, Vector3(-1, 0.3, 0), 2.5, p.global_position + Vector3(0, 1.0, 0), "body")
		var medium: Dictionary = await follow(p, idle, func(): return p.hitstun > 0, 120)
		await fresh(p, q)
		p.damage_percent = 65.0
		p.hit_source = q
		p.receive_contact_hit(15.0, Vector3(-0.25, 1, 0), 5.5, p.global_position + Vector3(0, 1.0, 0), "body")
		var launched: bool = p.tumble != null and p.tumble.active
		var launch: Dictionary = await follow(p, idle, func(): return p.tumble != null and p.tumble.active, 140)
		# furthest any moment of the flight (after the first 0.2 s) is from every moment of the two grounded hits
		var hit_frames: Array = light.frames + medium.frames
		var apart := 0.0
		for s in launch.frames.slice(12):
			var nearest := 999.0
			for a in hit_frames: nearest = minf(nearest, core_diff(s, a))
			if nearest < 999.0: apart = maxf(apart, nearest)
		check(launched and launch.turned >= TUMBLE_TURN_MIN, "%s tumbles when launched: body turns %s deg in %d ticks (need %s)" % [id, r1(launch.turned), launch.ticks, r1(TUMBLE_TURN_MIN)])
		check(launched and apart >= TUMBLE_POSE_MIN, "%s has a tumble pose of its own: %s deg from anything in its hit reaction (need %s)" % [id, r1(apart), r1(TUMBLE_POSE_MIN)])
		# the bigger roll on a hard sideways hit past 100 % (reported, not judged)
		await step(60)
		await fresh(p, q)
		tumble_script.REEL_CHANCE = 1.0
		p.damage_percent = 110.0
		p.hit_source = q
		p.receive_contact_hit(12.0, Vector3(-1, 0.45, 0), 4.0, p.global_position + Vector3(0, 1.0, 0), "body")
		var reel: Dictionary = await follow(p, idle, func(): return p.tumble != null and p.tumble.active, 140)
		tumble_script.REEL_CHANCE = 0.5
		print("INFO %s reel: turns %s deg in %d ticks (launch %s in %d); clips hit %s launch %s" % [id, r1(reel.turned), reel.ticks, r1(launch.turned), launch.ticks, str(light.clips.keys()), str(launch.clips.keys())])

		# --- item 29: the mid-air jump has an animation of its own ---
		await step(60)
		await fresh(p, q)
		var airborne := func(): return not p.is_grounded()
		p.try_jump()
		var first: Dictionary = await follow(p, idle, airborne, 150, 6)
		await fresh(p, q)
		p.try_jump()
		var again: Dictionary = await follow(p, idle, airborne, 150, 6)   # the same jump twice: how much it varies by itself
		await fresh(p, q)
		p.try_jump()
		for i in 40:
			await step()
			if p.velocity.y <= 1.0: break
		var before: int = p.jumps_used
		var jumped: bool = p.try_jump() and p.jumps_used > before
		var second: Dictionary = await follow(p, idle, airborne, 30, 2)
		var pool: Array = first.frames + again.frames
		var fresh_pose := 0.0
		for s in second.frames:
			var nearest := 999.0
			for a in pool: nearest = minf(nearest, core_diff(s, a))
			fresh_pose = maxf(fresh_pose, nearest)
		var vary := 0.0
		for s in again.frames.slice(0, 30):
			var nearest := 999.0
			for a in first.frames: nearest = minf(nearest, core_diff(s, a))
			vary = maxf(vary, nearest)
		var first_turn := 0.0
		var u_local: Vector3 = idle.world.inverse() * Vector3.UP if idle.world != null else Vector3.UP
		for i in range(1, mini(first.frames.size(), second.frames.size())):
			first_turn += ang(up_of(first.frames[i], u_local), up_of(first.frames[i - 1], u_local))
		var extra_turn: float = second.turned - first_turn
		var new_clips := []
		for c in second.clips:
			if not first.clips.has(c) and not again.clips.has(c): new_clips.append(c)
		var own: bool = fresh_pose - vary >= JUMP_NEW_MIN or extra_turn >= JUMP_TURN_MIN or not new_clips.is_empty()
		check(jumped and own, "%s has a mid-air jump animation: %s deg from anything in the first jump (two first jumps differ by %s; need %s more), extra turn %s deg, new clips %s" % [id, r1(fresh_pose), r1(vary), r1(JUMP_NEW_MIN), r1(extra_turn), str(new_clips)])
	if not unmeasured.is_empty(): print("NOT MEASURED: ", ", ".join(unmeasured))
	print("NEWCOMER_REACTIONS_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
