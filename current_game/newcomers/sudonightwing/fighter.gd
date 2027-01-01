extends "res://newcomers/kit_fighter.gd"
## SudoNightwing: a 1970s DJ who carries a ninjato.
## FLIP THE RECORD (down + G) turns him over between two sides:
##   A-Side  the DJ. The sword is sheathed on his back. Fast body moves, short reach.
##   B-Side  the ninja. The sword is in his hand. The five ground F attacks become cuts that reach further, hit
##           harder and destroy projectiles, but recover slower. His air attacks gain the blade's reach.
## The flip is itself an attack: a draw cut going to the B-Side, a spin kick as he sheathes going back. There is
## no meter, no timer and nothing over his head. The side shows on his body only: the sword on his back or in
## his hand, and his stance, run and crouch. Each stock starts on the A-Side.

const P := preload("res://newcomers/sudonightwing/poses.gd")
const GEAR := preload("res://newcomers/sudonightwing/gear.gd")
const DISC := preload("res://newcomers/sudonightwing/disc.gd")
const BLUE := Color(0.30, 0.58, 1.0)
const STEEL := Color(0.86, 0.93, 1.0)
const DRAW := "Flip to B-Side"
const SHEATH := "Flip to A-Side"

var side := 0                  # 0 A-Side, 1 B-Side. Changes only at a flip's commit point.
var flipped := false           # the flip now running has passed its commit point
var fired := false
var record: Node3D             # the one record in flight
var ff_spent := false          # one Fast Forward per airtime
var ff_ground := false      # this Fast Forward began on the ground
var ff_hit := false
var rise_from := Vector3.ZERO
var passing: Array = []        # bodies Cut the Track is carrying him through
var cuts := 0                  # projectiles destroyed, for the tests
var _bounce := false
var _blur := 0
var _bot_wait := 5.0
var _bot_hold := 0.0
var _air_b := {}

func _init() -> void:
	super()
	accent = BLUE
	accent2 = Color(1.0, 0.95, 0.80)

func _setup_poses() -> void:
	poses = preload("res://newcomers/sudonightwing/rig.gd").new()
	poses.setup(self)
	poses.look = [P.side_a(), P.side_b()]
	poses.stand = P.A_STAND
	poses.hurt = P.HURT.duplicate()
	poses.thrown = P.THROWN.duplicate()
	poses.tumble = P.TUMBLE.duplicate()
	poses.tumble_flail = 0.45
	poses.open_out = P.OPEN_OUT.duplicate()
	poses.hop_up = P.HOP_UP.duplicate()
	poses.hop_down = P.HOP_DOWN.duplicate()
	poses.moves = P.moves()
	poses.moves_b = P.moves_b()
	poses.ready()
	poses.low_moves = ["FLOOR SPLIT", "LOW END"]
	poses.body_feet = {"45 RPM": true, SHEATH: true}
	poses.tumble_moves = {"MIRROR BALL": true, "BACKSPIN": true, "NEEDLE DROP": true}
	poses.bounce_rate = TAU * 0.95      # he rocks at about 114 beats a minute
	# The camera-side hand rests on the headphones round his neck unless a move needs it (A-Side only).
	poses.habit = {"at": Vector3(0.150, 1.345, 0.185), "point": Vector3(0.075, 1.435, 0.120), "elbow": Vector3(0.55, -0.80, 0.25),
		"free": ["CROSSFADE", "BOOGIE SHOE", "FEVER POINT", "FLOOR SPLIT", "KNEE SLIDE", "MIRROR BALL", "DROP THE BASS", "BACKSPIN", "TREBLE", "NEEDLE DROP", "Fast Forward", "45 RPM", DRAW, SHEATH]}
	var run_speed := MOVE_SPEED * float(kit.speed)
	poses.gait = {"jog": run_speed, "sprint": minf(run_speed * 1.3, 12.0), "bounce": 1.0, "sway": 1.1, "arm": 1.0}
	poses.gear = GEAR.new()
	poses.gear.setup(self)

# ---------------- the two sides ----------------
# Is the ninjato in his hand? Asked with a move and a time, so the picture tools get the same answer as a match.
func blade_shown(move: String, clock: float) -> bool:
	if move == DRAW: return clock >= float(kit.flip.draw.commit)
	if move == SHEATH: return clock < float(kit.flip.sheath.commit)
	return side == 1 or (move != "" and kit.normals.get(move, {}).get("blade", false))

func ground_speed_multiplier() -> float:
	return super() * (float(kit.speed_b) / float(kit.speed) if side == 1 else 1.0)

func _begin_normal(label: String) -> void:
	if side == 1 and kit.b_side.has(label): label = kit.b_side[label]
	super(label)

# On the B-Side an air attack lands a little heavier: the blade has to be carried through.
func normal() -> Dictionary:
	var d: Dictionary = kit.normals.get(move_name, {})
	if side != 1 or d.is_empty() or not d.get("air", false): return d
	if not _air_b.has(move_name):
		var v := d.duplicate()
		v.land = float(d.land) + float(kit.b_air_land)
		_air_b[move_name] = v
	return _air_b[move_name]

func _kit_reset() -> void:
	side = 0
	flipped = false
	ff_spent = false
	ff_hit = false
	_bounce = false
	_stop_passing(true)

func _on_move_started() -> void:
	fired = false
	flipped = false
	ff_hit = false

# ---------------- where the normals land ----------------
func _blade() -> Array:      # elbow to point, on the plane of the fight
	var from := bone_at("RightForeArm"); var to: Vector3 = poses.gear.tip_point()
	return [Vector3(from.x, from.y, 0), Vector3(to.x, to.y, 0)]

func _strike_point(d: Dictionary) -> Vector3:
	if d.get("blade", false):
		var tip: Vector3 = poses.gear.tip_point()
		return Vector3(tip.x, tip.y, 0)
	if d.has("limbs"):      # Crossfade: one hand, then the other
		var i := 0
		for k in d.hits.size():
			if move_clock >= float(d.hits[k][0]) - 0.03: i = k
		var joint := bone_at(str(d.limbs[i]))
		return Vector3(joint.x + move_heading * float(d.offset[0]), joint.y + float(d.offset[1]), 0.0)
	return super(d)

func _strike(d: Dictionary, hit: Array) -> void:
	var way := -move_heading if d.get("back", false) else move_heading
	var dmg := float(hit[2]) * move_power
	if d.get("blade", false):      # a sword cut: the whole blade hits, and it destroys a projectile it meets
		var seg := _blade()
		hit_capsule(seg[0], seg[1], float(d.radius), dmg, float(hit[3]), float(hit[4]), way)
		_cut_projectiles(seg[0], seg[1], float(d.radius) + 0.08)
		return
	if d.get("split", false):      # Floor Split: both legs, along the floor, both ways
		var l := bone_at("LeftFoot"); var r := bone_at("RightFoot"); var y := global_position.y + 0.30
		hit_capsule(Vector3(minf(l.x, r.x) - 0.26, y, 0), Vector3(maxf(l.x, r.x) + 0.26, y, 0), float(d.radius), dmg, float(hit[3]), float(hit[4]), way, true)
		return
	if d.has("rise"):      # Knee Slide: knees, thighs and lap lead the slide
		var at := _strike_point(d)
		hit_capsule(at, at + Vector3.UP * float(d.rise), float(d.radius), dmg, float(hit[3]), float(hit[4]), way)
		return
	if side == 1 and d.get("air", false) and poses.gear.in_hand:      # the blade adds its reach to the air attack
		var seg := _blade()
		hit_capsule(seg[0], seg[1], float(kit.air_edge), dmg, float(hit[3]), float(hit[4]), way, d.get("around", false))
	super(d, hit)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	if d.get("blade", false): return      # the blade's own ribbon is the drawing
	if d.get("split", false):
		fx.dust(global_position + Vector3(0.6, 0, 0), 1.0, 4); fx.dust(global_position - Vector3(0.6, 0, 0), -1.0, 4)
		return
	if move_name == "KNEE SLIDE": return      # dust only: see _kit_tick
	var r := float(d.radius)
	fx.ring(at + Vector3(0, 0, 0.30), r * 0.35, r * 0.8, 0.16, accent)

func _on_struck(_target: Node, _damage: float) -> void:
	if move_name == "NEEDLE DROP" and not is_grounded(): _bounce = true

# A sword cut that meets a projectile destroys it.
func _cut_projectiles(a: Vector3, b: Vector3, reach: float) -> void:
	for p in get_tree().get_nodes_in_group("projectiles") + get_tree().get_nodes_in_group("don_trial_projectiles"):
		if not is_instance_valid(p) or not p is Node3D or p.is_queued_for_deletion() or not p.visible: continue
		var owner_fighter = p.get("source")
		if owner_fighter == self or not is_instance_valid(owner_fighter): continue
		if team_id >= 0 and owner_fighter.get("team_id") == team_id: continue      # a team-mate's shot is left alone
		var size: float = DEFAULT_SIZE
		for key in ["wave_radius", "radius"]:
			if p.get(key) != null: size = maxf(size, float(p.get(key)))
		var at: Vector3 = p.global_position; at.z = 0.0
		var near := Geometry3D.get_closest_point_to_segment(at, a, b)
		if near.distance_to(at) > reach + size: continue
		cuts += 1
		fx.streak(at + Vector3(-0.32, -0.26, 0.4), at + Vector3(0.32, 0.26, 0.4), 0.07, 0.16, STEEL)
		fx.burst(at + Vector3(0, 0, 0.4), 8, 0.6, 0.20, STEEL)
		SOUND.play(self, "steel", -12.0)
		if p.has_method("_finish"): p._finish("cut")      # Witcheer's cane goes back to him
		elif p.has_method("_pop"): p._pop()
		else:
			p.hide()
			p.queue_free()
const DEFAULT_SIZE := 0.28

# ---------------- movement owned by a move ----------------
func read_controls(delta: float) -> Dictionary:
	var input: Dictionary = super(delta)
	if move_name in ["Fast Forward", DRAW, SHEATH] or (move_name == "Spin a Record" and is_grounded()):
		input = input.duplicate()
		input.left = false
		input.right = false
	return input

func _physics_process(dt: float) -> void:
	if counter_hitstop <= 0.0 and hitstun <= 0.0: _drive_special()
	super(dt)
	if poses and poses.gear: poses.gear.fit()      # again after a taunt or a ledge hang has re-posed the arms

func _drive_special() -> void:
	match move_name:
		"Fast Forward":
			var v: Dictionary = kit.fast_forward
			facing = move_heading
			var speed := 0.0
			if move_clock >= float(v.dash_from) and move_clock < float(v.dash_to): speed = float(v.dash_speed)
			elif move_clock >= float(v.dash_to) and move_clock < float(v.kick_to): speed = float(v.hit_speed if ff_hit else v.kick_speed)
			# A dash begun on the ground never leaves it: not from a running start at the lip, and not in its wind-up.
			if ff_ground and (not is_grounded() or not _floor_ahead(move_heading)):
				velocity.x = 0.0      # he does not throw himself off the stage
				return
			if speed <= 0.0:
				if move_clock >= float(v.kick_to): velocity.x = move_toward(velocity.x, 0.0, 1.8)
				return
			# the shared movement code brakes anyone not holding a direction; this is what it takes off
			velocity.x = move_heading * (speed + _brake())
			velocity.y = maxf(velocity.y, -0.5)
		DRAW, SHEATH:
			if is_grounded(): velocity.x = 0.0

# What the shared movement code takes off his speed in one tick when no direction is held.
func _brake() -> float:
	return ((130.0 if control_type == "human" else GROUND_ACCELERATION) if is_grounded() else AIR_ACCELERATION) / float(Engine.physics_ticks_per_second)

func _drive_normal() -> void:
	if _bounce:      # Needle Drop: off whoever he landed on
		_bounce = false
		var up := float(kit.normals["NEEDLE DROP"].bounce)
		_end_move()
		attack_cooldown = 0.10
		velocity = Vector3(0, up, 0)
		fx.ring(global_position + Vector3(0, 0.05, 0.3), 0.15, 0.6, 0.18, accent)
		return
	super()
	if normal().has("dash") and is_grounded() and not _floor_ahead(move_heading): velocity.x = 0.0      # a slide stops at the edge of the stage
	if normal().get("carry", false) and hitstun <= 0.0 and absf(velocity.x) > 0.5:      # the shared code brakes anyone not holding a direction; give that back
		velocity.x += move_heading * _brake()
	if move_name == "CUT THE TRACK" and move_clock < float(kit.normals["CUT THE TRACK"].through):
		for other in get_tree().get_nodes_in_group("fighters"):
			if other != self and other is CharacterBody3D and not other in passing:
				passing.append(other)
				add_collision_exception_with(other); other.add_collision_exception_with(self)

# Bodies stay passable until he is clear of them, then are solid again.
func _stop_passing(now: bool) -> void:
	if passing.is_empty(): return
	if not now and move_name == "CUT THE TRACK" and move_clock < float(kit.normals["CUT THE TRACK"].through): return
	for i in range(passing.size() - 1, -1, -1):
		var other = passing[i]
		if not now and is_instance_valid(other) and _sunk_into(other): continue
		if is_instance_valid(other):
			remove_collision_exception_with(other); other.remove_collision_exception_with(self)
		passing.remove_at(i)

func _kit_tick(_dt: float) -> void:
	if is_grounded() and move_name != "Fast Forward": ff_spent = false
	_stop_passing(false)
	# the blade leaves a ribbon while it cuts
	if move_name != "" and poses.gear.in_hand:
		var d := normal()
		var window: Array = d.get("hits", []) if d.get("blade", false) else (kit.flip.draw.hits if move_name == DRAW else [])
		if not window.is_empty() and move_clock >= float(window[0][0]) - 0.05 and move_clock <= float(window[-1][1]) + 0.02:
			var hand: Vector3 = poses.gear.hand_point(); var tip: Vector3 = poses.gear.tip_point()
			fx.ribbon_point(hand.lerp(tip, 0.35) + Vector3(0, 0, 0.3), tip + Vector3(0, 0, 0.3), STEEL, 0.11)
	if move_name == "KNEE SLIDE" and is_grounded() and move_clock > 0.06 and move_clock < 0.40:
		_blur += 1
		if _blur % 4 == 0: fx.dust(global_position + Vector3(move_heading * 0.25, 0, 0), -move_heading, 3)

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	match slot:
		"neutral":
			if is_instance_valid(record) and not record.is_queued_for_deletion(): return      # one record at a time
			begin_special("Spin a Record", float(kit.record.duration))
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "swing_light", -13.0, 0.08)
		"side":
			if ff_spent: return
			begin_special("Fast Forward", float(kit.fast_forward.duration) + float(kit.fast_forward.whiff))
			ff_spent = not is_grounded()
			ff_ground = is_grounded()
			fx.dust(global_position - Vector3(facing * 0.2, 0, 0), -facing)
			SOUND.play(self, "dash", -10.0)
		"up":
			begin_special("45 RPM", float(kit.rpm.duration))
			recovery_spent = true
			jumps_used = 2
			rise_from = global_position
			velocity = Vector3(facing * float(kit.rpm.drift), float(kit.rpm.rise), 0)
			fx.ring(global_position + Vector3.UP * 0.06, 0.2, 1.0, 0.28, accent, true)
			SOUND.play(self, "cyclone", -11.0)
		"down":
			if side == 0:
				begin_special(DRAW, float(kit.flip.draw.duration))
				SOUND.play(self, "quark_blade", -11.0, float(kit.flip.draw.commit))
			else:
				begin_special(SHEATH, float(kit.flip.sheath.duration))
				SOUND.play(self, "spin_swing", -11.0, float(kit.flip.sheath.commit))
			if is_grounded(): velocity.x = 0.0

func _tick_special(_dt: float) -> void:
	match move_name:
		"Spin a Record":
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(kit.record.fire_at):
				fired = true
				_throw_record()
		"Fast Forward": _tick_fast_forward()
		"45 RPM": _tick_rpm()
		DRAW:
			var v: Dictionary = kit.flip.draw
			if not flipped and move_clock >= float(v.commit):      # from here on he is on the B-Side, whatever happens next
				flipped = true
				side = 1
			if _in_window(v.hits):
				var seg := _blade()
				var hit: Array = v.hits[move_beat]
				hit_capsule(seg[0], seg[1], float(v.edge), float(hit[2]), float(hit[3]), float(hit[4]), move_heading)
				_cut_projectiles(seg[0], seg[1], float(v.edge) + 0.08)
		SHEATH:
			var v: Dictionary = kit.flip.sheath
			if not flipped and move_clock >= float(v.commit):      # the blade is home: A-Side
				flipped = true
				side = 0
				SOUND.play(self, "fleety_check", -16.0)
			if _in_window(v.hits):
				var foot := bone_at("RightFoot")
				var hit: Array = v.hits[move_beat]
				var to := Vector3(foot.x + move_heading * float(v.offset[0]), foot.y + float(v.offset[1]), 0)
				hit_capsule(Vector3(global_position.x + move_heading * 0.2, to.y, 0), to, float(v.radius), float(hit[2]), float(hit[3]), float(hit[4]), move_heading)
				fx.ribbon_point(to - Vector3(move_heading * 0.2, 0, -0.3), to + Vector3(move_heading * 0.16, 0, 0.3), accent, 0.10)

# Which hit window the move is in. Starts a new beat (and clears who was hit) when a window opens.
func _in_window(hits: Array) -> bool:
	for i in hits.size():
		if move_clock < float(hits[i][0]) or move_clock > float(hits[i][1]): continue
		if i != move_beat:
			move_beat = i
			struck.clear()
		return true
	return false

# One black vinyl record, flung flat with a backhand snap of the far hand.
func _throw_record() -> void:
	var hand := bone_at("LeftHand")
	var at := Vector3(hand.x + facing * 0.30, clampf(hand.y, global_position.y + 1.02, global_position.y + 1.16), 0)      # waist to chest height: it meets every body
	var look := DISC.new()
	look.plate = poses.gear.build_disc(0.17)
	look.add_child(look.plate)
	look.way = facing
	record = shoot(at, kit.record, look)
	record.lift = 0.15
	fx.ring(at + Vector3(0, 0, 0.3), 0.10, 0.34, 0.16, accent)
	SOUND.play(self, "coin_toss", -10.0)

# 1 while he winds up the throw, 2 during the taunt (the record spins on his raised hand), else 0.
func record_in_hand() -> float:
	if poses._now == "Spin a Record" and poses.clock >= 0.03 and poses.clock < float(kit.record.fire_at) and not fired: return 1.0
	for taunt in [summon_warmup, accepted_taunt]:
		if taunt and taunt.active and taunt.get("posed") and taunt.elapsed > 0.55 and taunt.elapsed < 2.45: return 2.0
	return 0.0

# A blurred dash, then a flying kick. On a miss he is open a little longer.
func _tick_fast_forward() -> void:
	var v: Dictionary = kit.fast_forward
	facing = move_heading
	if move_clock >= float(v.dash_from) and move_clock < float(v.kick_to):
		_blur += 1
		var dashing := move_clock < float(v.dash_to)
		if _blur % 2 == 0:
			for k in 3:
				var y := 0.45 + 0.45 * k + 0.12 * sin(_blur * 1.7 + k * 2.1)
				var tail := global_position + Vector3(-move_heading * 0.35, y, 0.25)
				fx.streak(tail, tail - Vector3(move_heading * (1.5 if dashing else 0.8), 0, 0), 0.09 if dashing else 0.05, 0.16, Color(BLUE, 0.55 if dashing else 0.35))
	if move_clock < float(v.dash_to) or move_clock > float(v.kick_to): return
	if move_beat != 0:
		move_beat = 0
		struck.clear()
	var foot := bone_at("LeftFoot")
	var to := Vector3(foot.x + move_heading * float(v.reach), foot.y, 0)
	var landed := hit_capsule(Vector3(global_position.x, foot.y, 0), to, float(v.radius), float(v.damage), float(v.push), float(v.lift), move_heading)
	if landed > 0 and not ff_hit:      # it connected: he recovers sooner
		ff_hit = true
		move_length -= float(v.whiff)
		attack_cooldown = maxf(0.0, attack_cooldown - float(v.whiff))

# Up like a top, arms out: small hits that carry an opponent up, then one that throws them clear.
func _tick_rpm() -> void:
	var v: Dictionary = kit.rpm
	var phase := int(move_clock / float(v.beat))
	if phase >= 3: return
	var last := phase == 2
	if phase != move_beat:
		move_beat = phase
		struck.clear()
		fx.ring(global_position + Vector3(0, 1.25, 0), 0.3, float(v.radius) + 0.15, 0.22, accent, true)
	hit_capsule(rise_from + Vector3.UP * 0.5, global_position + Vector3.UP * 1.45, float(v.radius), float(v.last_damage if last else v.damage), float(v.last_push if last else v.push), 2.2, move_heading, true)

# ---------------- the CPU ----------------
# It turns the record over now and then, but only with room to do it.
func _read_raw_controls(delta: float) -> Dictionary:
	var input: Dictionary = super(delta)
	if control_type != "bot" or not controls_enabled: return input
	if delta > 0.0:
		_bot_wait -= delta
		_bot_hold -= delta
		if _bot_wait <= 0.0 and move_name == "" and hitstun <= 0.0 and attack_cooldown <= 0.0 and is_grounded() and absf(global_position.x) < 6.5:
			var nearest := INF
			for other in get_tree().get_nodes_in_group("fighters"):
				if can_hit(other): nearest = minf(nearest, global_position.distance_to(other.global_position))
			if nearest > 2.8 and nearest < 8.0:
				_bot_wait = 7.0
				_bot_hold = 0.07
	# In the air Fast Forward has no ledge to stop at, so the CPU does not dash to a place with no floor under it.
	if input.get("special", false) and not input.get("up", false) and not input.get("down", false) and not is_grounded() and not ff_spent and (input.get("left", false) or input.get("right", false)):
		var way := 1.0 if input.get("right", false) else -1.0
		var from := Vector3(global_position.x + way * 5.4, global_position.y + 0.5, 0)
		var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 14.0, collision_mask)
		ray.exclude = [get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			input = input.duplicate()
			input.special = false
	if _bot_hold > 0.0:
		input = input.duplicate()
		for k in ["left", "right", "up", "jump", "attack", "shield"]: input[k] = false
		input.down = true
		input.special = true
	return input
