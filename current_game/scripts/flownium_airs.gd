extends Node
# Mike 12-19: "I would use the air attacks from Dogeman's kit ... give him all of it and we can tune it and change it
# one piece at a time after testing." Flownium's four air attacks are Doge Man's, replacing the cannon airs and the flip.
# Poses: Doge's clips fitted to Flownium's own skeleton (assets/flownium/doge_airs.json), drawn by flownium_look.gd.
# Timing, hit limbs, damage and launch are Doge's numbers (humanoid_air_side.gd, humanoid_air_basic.gd, doge_air_drop.gd).
# Stands in bobo_player.gd's cannon_airs slot, so its guards and cancels apply (same begin/cancel/present/tick names).
# Not carried over from Doge: the belly drop's 4-frame blend to standing just before he lands.
const HURT = preload("res://scripts/body_hurtboxes.gd")
const DATA_PATH := "res://assets/flownium/doge_airs.json"
const AIR_UP_SPEED := 2.0
const AIR_UP_HALF_TIME := 8.0 / 15.0
const AIR_UP_HALF_SOURCE := 20.0 / 30.0
const ENTRY_SIDE_SPEED := 3.0
# Mike 12-19: "make the kicks bigger". Hit-sphere radius on the kicking legs / feet. Before: backflip 0.10,
# down kick about 0.07 (half his foot length), drop kick about 0.035 (a quarter of his foot length).
const KICK_RADIUS := {"up_air": 0.20, "down_air": 0.26, "side_air": 0.20}
# clip = pose set; duration in real seconds; from/to = hitting window in source seconds.
const MOVES := {
	"neutral_air": {"label": "AIR SUPERMAN", "clip": "neutral", "duration": 10.0 / 24.0, "from": 7.25 / 24.0, "to": 9.0 / 24.0, "damage": 8.0, "push": 3.8},
	"up_air": {"label": "AIR BACKFLIP", "clip": "up", "duration": 0.6, "from": 18.5 / 30.0, "to": 27.75 / 30.0, "damage": 8.0, "push": 3.8},
	"down_air": {"label": "AIR DOWN KICK", "clip": "down", "duration": 38.0 / 30.0, "from": 0.4, "to": 0.5, "damage": 14.0, "push": 5.5},
	"side_air": {"label": "AIR DROP KICK", "clip": "side", "duration": 42.0 / 60.0, "from": 10.0 / 60.0, "to": 18.0 / 60.0, "damage": 8.0, "push": 3.8},
}
var actor
var active := false
var kind := ""
var elapsed := 0.0
var direction := 1.0
var travel_speed := 0.0
var targets: Array = []
var contacts: Array = []
var serial := 0
var glows: Array = [] # none; kept so code written for the cannon airs finds the same names
func _ready() -> void:
	actor = get_parent()
func look():
	return actor.look if is_instance_valid(actor.look) else null
func view():
	return actor._visual_root.get_node("BoboVisual")
func allowed() -> bool:
	return actor.special_allowed() and not is_instance_valid(actor.caught_by) and not (actor.ledge_grab and actor.ledge_grab.active())
func begin(move: String) -> bool:
	var a = actor
	if active or look() == null or not allowed() or a.is_grounded() or a.attack_cooldown > 0 or a.landing_lag > 0 or a.counter_hitstop > 0: return false
	if a.thrust_active or a.down_a_active or not a.special_move.is_empty() or (a.ground_attacks and a.ground_attacks.active) or (a.bomb_drop and a.bomb_drop.active): return false
	kind = move; active = true; elapsed = 0.0; serial += 1
	direction = a.facing
	targets.clear(); contacts.clear()
	if kind == "side_air":
		travel_speed = direction * clampf(a.velocity.x * direction, ENTRY_SIDE_SPEED, a.MOVE_SPEED)
		a.velocity.x = travel_speed
	var v = view()
	v.cancel_locomotion()
	v.airborne = true # keep the fall / landing presentation afterwards
	a.attack_cooldown = MOVES[kind].duration
	a.last_move = MOVES[kind].label
	present()
	return true
func cancel() -> void:
	var l = look()
	if l: l.clear_air()
	if not active: return
	active = false; elapsed = 0.0; travel_speed = 0.0
	actor.attack_cooldown = 0.0
func place_glows() -> void: pass
func pose_owner_is_look() -> bool: return true
func source_time(t: float) -> float:
	if kind != "up_air": return t
	t = clampf(t * AIR_UP_SPEED, 0, AIR_UP_HALF_TIME + AIR_UP_HALF_SOURCE)
	if t >= AIR_UP_HALF_TIME: return AIR_UP_HALF_SOURCE + t - AIR_UP_HALF_TIME
	var u := t / AIR_UP_HALF_TIME
	return AIR_UP_HALF_TIME * (1.5 * u - .5 * u * u * u + .25 * u * u * u * u)
func present() -> void:
	if not active: return
	var l = look()
	if l == null: return
	var v = view()
	actor.facing = direction
	v.model.rotation.y = direction * PI / 2
	v.current_clip = "DogeAir" # not an AnimationPlayer clip; the next pose_at() restarts cleanly
	l.pose_air(MOVES[kind].clip, source_time(elapsed))
func bone_point(bone: String) -> Vector3:
	var sk: Skeleton3D = look().target
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin
func tick(delta: float) -> void:
	if not active: return
	if not allowed() or actor.is_grounded() or actor.hitstun > 0 or actor.freeze_remaining > 0: cancel(); return
	var m: Dictionary = MOVES[kind]
	actor.facing = direction
	if kind == "side_air": actor.velocity.x = travel_speed
	var end := minf(elapsed + delta, m.duration)
	var t := elapsed
	while t < end - .000001:
		t = minf(t + 1.0 / 240.0, end)
		var source := source_time(t)
		if source >= m.from and source <= m.to:
			look().pose_air(m.clip, source)
			strike(t)
			if not active: return
	elapsed = end
	actor.attack_cooldown = maxf(m.duration - elapsed, 0.0)
	present()
	if elapsed >= m.duration: cancel()
func strike(t: float) -> void:
	if kind == "neutral_air":
		var elbow := bone_point("LeftForeArm"); var wrist := bone_point("LeftHand")
		var radius := minf(.10, elbow.distance_to(wrist) * .25)
		for fraction in [0.0, .25, .5, .75, 1.0]: query(elbow.lerp(wrist, fraction), radius, t)
	elif kind == "up_air":
		var hips := bone_point("Hips")
		for side in ["Left", "Right"]:
			var knee := bone_point(side + "Leg"); var ankle := bone_point(side + "Foot"); var toe := bone_point(side + "ToeBase")
			for fraction in [0.0, .25, .5, .75, 1.0]:
				var shin := knee.lerp(ankle, fraction); var foot := ankle.lerp(toe, fraction)
				if shin.y > hips.y: query(shin, KICK_RADIUS.up_air, t)
				if foot.y > hips.y: query(foot, KICK_RADIUS.up_air, t)
	elif kind == "down_air":
		var ankle := bone_point("LeftFoot"); var toe := bone_point("LeftToeBase")
		query(ankle.lerp(toe, .5), KICK_RADIUS.down_air, t)
	else:
		for side in ["Left", "Right"]:
			var ankle := bone_point(side + "Foot"); var toe := bone_point(side + "ToeBase"); var knee := bone_point(side + "Leg")
			var radius: float = KICK_RADIUS.side_air
			for fraction in [0.0, .25, .5, .75, 1.0]:
				query(ankle.lerp(toe, fraction), radius, t)
				query(knee.lerp(ankle, fraction), radius, t)
func query(point: Vector3, radius: float, t: float) -> void:
	if not active: return
	var shape := SphereShape3D.new(); shape.radius = radius
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = shape; q.transform = Transform3D(Basis.IDENTITY, point); q.collision_mask = 7; q.margin = 0
	HURT.prepare(actor, q)
	for hit in actor.get_world_3d().direct_space_state.intersect_shape(q, 64):
		var target = HURT.resolve(hit.collider)
		if not actor.can_hit(target) or target in targets: continue
		if kind == "down_air" and target.global_position.y >= actor.global_position.y: continue
		targets.append(target)
		contacts.append({"move": kind, "time": t, "source_time": source_time(t), "point": point, "radius": radius, "target": str(target.name)})
		hit.position = point
		var launch := Vector3.DOWN if kind == "down_air" else Vector3(direction, 0, 0)
		HURT.deliver(target, MOVES[kind].damage, launch, MOVES[kind].push, hit, actor)
		if not active: return
