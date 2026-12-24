extends Node
# Player Bobo's fast ground attacks (Mike 12-12): neutral = quick jab, second press = backhand swipe;
# side = overhead chop; up = piston uppercut. Clips are retimed excerpts of existing Bobo Actions
# Authored fighter motion.
const HURT = preload("res://scripts/body_hurtboxes.gd")
const CLANK = preload("res://scripts/ssb_clank.gd")
const F := 1.0 / 30.0
const MOVES := {
	"shoulder": {"clip":"OrcWalk", "frames":21, "from":3., "to":10., "damage":10., "push":5.3, "launch":Vector2(1,.28), "front":true, "label":"THRUSTER SHOULDER"},
	"jab":      {"clip": "Jab",          "frames": 14, "from": 5.0, "to": 8.0,  "damage": 3.0, "push": 0.5, "launch": Vector2(1.0, 0.0),  "front": true,  "label": "QUICK JAB", "step": .45, "step_from": 1., "step_to": 5.},
	"backhand": {"clip": "Backhand",     "frames": 17, "from": 6.0, "to": 8.5,  "damage": 5.0, "push": 2.6, "launch": Vector2(1.0, 0.35), "front": true,  "label": "BACKHAND SWIPE", "step": 0.65, "step_from": 1.0, "step_to": 6.0},
	"chop":     {"clip": "OverheadChop", "frames": 22, "from": 8.0, "to": 11.5, "damage": 8.0, "push": 3.2, "launch": Vector2(1.0, 0.25), "front": true,  "label": "OVERHEAD CHOP", "step": .44, "step_from": 4., "step_to": 9.},
	"sky_poke": {"clip": "SkyPoke",      "frames": 18, "from": 5.0, "to": 10.0, "damage": 6.0, "push": 2.8, "launch": Vector2(0.15, 1.0), "front": false, "label": "PISTON UPPERCUT", "step": .42, "step_from": 1., "step_to": 6.},
}
const BLEND_IN := 0.05
const COMBO_FROM := 4.0 * F      # a second press from here on during the jab queues the backhand
const COMBO_GRACE := 0.25        # ... or this long after the jab ends
const BONE := "RightHand"        # every one of these strikes with the right claw
var actor
var active := false
var move := ""
var elapsed := 0.0
var attack_facing := 1.0
var targets: Array = []
var contacts: Array = []
var queued := false
var since_jab := 99.0
var serial := 0
var from_pose := []
var jet:MeshInstance3D

func _process(_delta:float):
	if not active or move!="shoulder" or not actor.controls_enabled or actor.hitstun>0:
		if jet:jet.hide()
		return
	if not jet:
		jet=MeshInstance3D.new()
		var cone:=CylinderMesh.new()
		cone.top_radius=.012;cone.bottom_radius=.115;cone.height=1.0
		jet.mesh=cone
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color(1.,.57,.12)
		jet.material_override=mat;jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(jet)
	var skid:=elapsed>.30
	var strength:=smoothstep(.02,.095,elapsed)*(1.-smoothstep(.25,.535,elapsed))
	jet.visible=strength>.01
	if not jet.visible:return
	var axis:=Vector3(-attack_facing,-.19 if not skid else .08,0).normalized()
	var anchor:Vector3=actor.global_position+Vector3(-.24*attack_facing,.06,.16) if skid else actor.visual_emitter("LeftHand","neutral")
	var length:=strength*(.67+.10*cos(elapsed*100.))
	jet.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,axis)).scaled_local(Vector3(strength,length,strength)),anchor+axis*length*.5)


func _ready() -> void:
	actor = get_parent()

func view():
	return actor._visual_root.get_node("BoboVisual")

func allowed() -> bool:
	var a = actor
	return a.controls_enabled and a.stocks > 0 and a.is_grounded() and a.hitstun <= 0 and a.freeze_remaining <= 0 and not a.magic_locked() \
		and not (a.tumble and a.tumble.active) and (not a.revival or a.revival.phase == "idle") and not is_instance_valid(a.caught_by)

# Mike 12-12: the backhand takes a small step forward during its wind-up so it connects after a tip-range jab.
func step_velocity() -> float:
	if not active or actor.counter_hitstop > 0: return 0.0
	if move == "shoulder":
		var speed := 9.8*smoothstep(0.,.085,elapsed)*(1.-smoothstep(.24,.49,elapsed))
		var origin:Vector3=actor.global_position+Vector3(.32*attack_facing,.24,0)
		var ray:=PhysicsRayQueryParameters3D.create(origin,origin-Vector3.UP*.55,actor.collision_mask,[actor.get_rid()])
		if actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return 0.
		return attack_facing*speed
	var m: Dictionary = move_data()
	if not m.has("step") or elapsed < m.step_from * F or elapsed >= m.step_to * F: return 0.0
	var pace := 2.0 if actor.look and move == "jab" else 1.0
	return pace * attack_facing * float(m.step) / ((m.step_to - m.step_from) * F)

# The selected reverse audition starts at source frame 10.5. Mirror the existing
# contact interval [6, 8.5] into this clock, not onto a different swing.
const FLOW_REVERSE_FROM := 10.5
func move_data() -> Dictionary:
	if move == "backhand" and actor.look:
		var m: Dictionary = MOVES.backhand.duplicate()
		m.frames = FLOW_REVERSE_FROM
		m.from = FLOW_REVERSE_FROM - MOVES.backhand.to
		m.to = FLOW_REVERSE_FROM - MOVES.backhand.from
		m.step_from = 0.0
		m.step_to = m.from
		return m
	return MOVES[move]

func duration() -> float:
	return move_data().frames * F

# Neutral press: jab, or the backhand when it follows a jab.
func neutral_press() -> bool:
	if active:
		if move == "jab" and elapsed >= COMBO_FROM: queued = true
		return false
	if since_jab <= COMBO_GRACE and start("backhand"): return true
	return start("jab")

# Called every physics tick, including the hit pause, so a second press during the jab's hit pause is not lost.
var _attack_held := false
func watch(attack_down: bool) -> void:
	if attack_down and not _attack_held and active and move == "jab" and elapsed >= COMBO_FROM: queued = true
	_attack_held = attack_down

func start(key: String) -> bool:
	var a = actor
	if active or not allowed(): return false
	if a.attack_cooldown > 0 or a.landing_lag > 0 or a.counter_hitstop > 0: return false
	if not a.special_move.is_empty() or a.thrust_active or a.down_a_active or (a.down_air and a.down_air.active) or (a.get("bomb_drop") and a.bomb_drop.active): return false
	if a.revival and not a.revival.permit_attack(): return false
	active = true
	move = key
	elapsed = 0.0
	queued = false
	since_jab = 99.0
	serial += 1
	attack_facing = a.facing
	targets.clear()
	a.velocity.x = 0
	a.attack_cooldown = duration()
	a.last_move = MOVES[key].label
	var v = view()
	from_pose.clear()
	for i in v.contact.sk.get_bone_count(): from_pose.append(v.contact.sk.get_bone_pose(i))
	v.cancel_locomotion()
	present()
	return true

func cancel() -> void:
	if not active: return
	active = false
	elapsed = 0.0
	queued = false
	targets.clear()
	actor.attack_cooldown = 0.0

func present() -> void:
	if not active: return
	var v = view()
	actor.facing = attack_facing
	v.model.rotation.y = attack_facing * PI / 2
	var reverse: bool = move == "backhand" and actor.look != null
	v.pose_at(MOVES[move].clip, clampf(duration() - elapsed if reverse else elapsed, 0.0, duration()))
	if move == "sky_poke" or move == "shoulder":
		shape_strike(v.contact.sk)
		# Prevent cosmetic walk fitting from replacing the arm and torso pose.
		if move=="shoulder":v.current_clip="ShoulderRush"
	var blend := 0.10 if reverse else BLEND_IN
	if elapsed < blend and not from_pose.is_empty():
		var w := smoothstep(0.0, blend, elapsed)
		var sk: Skeleton3D = v.contact.sk
		for i in sk.get_bone_count(): sk.set_bone_pose(i, from_pose[i].interpolate_with(sk.get_bone_pose(i), w))
		sk.force_update_all_bone_transforms()

func point(sk:Skeleton3D,bone:String)->Vector3:
	return sk.get_bone_global_pose(sk.find_bone(bone)).origin

func guide(sk:Skeleton3D,bone:String,child:String,axis:Vector3,w:float):
	var i:=sk.find_bone(bone)
	var p:=sk.get_bone_global_pose(i)
	var dir:Vector3=p.basis.y.normalized() if child=="" else p.origin.direction_to(point(sk,child))
	var rotation:=Quaternion.IDENTITY.slerp(Quaternion(dir,axis.normalized()),w)
	p.basis=Basis(rotation)*p.basis
	sk.set_bone_global_pose(i,p)

func shape_strike(sk:Skeleton3D):
	var w:=smoothstep(0.,.13,elapsed)*(1.-smoothstep(.33,.56,elapsed))
	if move=="sky_poke":
		# Drive the gauntlet forward before lifting through the chin.
		var lift:=smoothstep(.16,.31,elapsed)
		guide(sk,"RightArm","RightForeArm",Vector3(.18,-.6+1.77*lift,1-.7*lift),w)
		guide(sk,"RightForeArm","RightHand",Vector3(.14,.1+1.8*lift,1-.7*lift),w)
		guide(sk,"RightHand","",Vector3(0,.38+1.5*lift,1),w)
	else:
		var s:=sk.find_bone("Spine02")
		var p:=sk.get_bone_global_pose(s)
		p.basis=Basis(Vector3.RIGHT,.58*w)*Basis(Vector3.UP,.68*w)*p.basis
		sk.set_bone_global_pose(s,p)
		guide(sk,"RightArm","RightForeArm",Vector3(-.14,-.5,.78),w)
		guide(sk,"RightForeArm","RightHand",Vector3(.7,.82,-.12),w)
		guide(sk,"LeftArm","LeftForeArm",Vector3(.6,-.48,-1),w)
		guide(sk,"LeftForeArm","LeftHand",Vector3(.16,-.32,-1),w)
	sk.force_update_all_bone_transforms()

func tick(delta: float) -> void:
	if not active:
		since_jab += delta
		return
	if not allowed(): cancel(); return
	var m: Dictionary = move_data()
	var start_t := elapsed
	var advance := delta
	if actor.look and move == "jab": advance += minf(delta, maxf(0., (m.from * F - start_t) * .5))
	var end_t := minf(start_t + advance, duration())
	var lo := maxf(start_t, m.from * F)
	var hi := minf(end_t, m.to * F)
	if hi >= lo:
		var steps := maxi(1, ceili((hi - lo) * 240.0 - 0.00001))
		for step in range(steps + 1):
			elapsed = lerpf(lo, hi, float(step) / steps)
			present()
			query()
			if not active: return
	elapsed = end_t
	actor.velocity.x = 0
	actor.attack_cooldown = maxf(duration() - elapsed, 0.0)
	present()
	if elapsed >= duration():
		var was_jab := move == "jab"
		var chain := was_jab and queued
		cancel()
		if was_jab: since_jab = 0.0
		if chain: start("backhand")

func donor_shape() -> ConvexPolygonShape3D:
	var v = view()
	var sk: Skeleton3D = v.contact.sk
	var event: Dictionary = actor.thrust_manifest.hits[0] # measured right-claw surface hull, bone-local
	var transform: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(BONE))
	var world := PackedVector3Array()
	var mean_z := 0.0
	for p in event.hull_points:
		var w: Vector3 = transform * Vector3(p[0], p[1], p[2])
		world.append(w)
		mean_z += w.z
	mean_z /= maxf(1.0, world.size())
	# The claw swings off the fight plane; re-centre the hull on it (same rule as the down air). Shape and size unchanged.
	var points := PackedVector3Array()
	for w in world: points.append(Vector3(w.x, w.y, w.z - mean_z + actor.global_position.z) - actor.global_position)
	var shape := ConvexPolygonShape3D.new()
	if move=="shoulder":
		points.clear()
		for joint in ["RightArm","RightForeArm"]:
			var center:Vector3=sk.global_transform*point(sk,joint)-actor.global_position
			center.z=0
			for axis in [Vector3.UP,Vector3.RIGHT,Vector3.BACK]:
				points.append(center+axis*.24);points.append(center-axis*.24)
	shape.points = points
	return shape

func query() -> void:
	var m: Dictionary = move_data()
	if not active or elapsed < m.from * F - 0.000001 or elapsed > m.to * F + 0.000001: return
	var shape: ConvexPolygonShape3D
	if move in ["jab", "backhand"] and actor.has_method("glove_shape"):
		shape = actor.glove_shape(move, elapsed, attack_facing)
	else:
		shape = donor_shape()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, actor.global_position)
	q.collision_mask = 1 | 4
	q.exclude = [actor.get_rid()]
	q.margin = 0
	var cv: Array = CLANK.shape_volume(shape, actor.global_position)
	CLANK.strike(actor, "bobo:" + move, cv[0], cv[1], cv[2], float(m.damage))
	var hits = preload("res://scripts/scoped_planar_contacts.gd").sample(actor, q, 32)
	for result in hits:
		var target = HURT.resolve(result.collider)
		if not actor.can_hit(target) or target in targets: continue
		if m.front and (target.global_position.x - actor.global_position.x) * attack_facing <= -0.3: continue
		targets.append(target)
		var launch := Vector3(attack_facing * m.launch.x, m.launch.y, 0)
		contacts.append({"move": move, "time": elapsed, "frame": elapsed * 30.0, "target": str(target.name), "point": result.get("position", Vector3.INF)})
		HURT.deliver(target, float(m.damage), launch, float(m.push), result, actor)
		if move == "jab":
			# Light poke: hold the target in reach so the backhand can follow (same rule as the old first claw).
			target.velocity = target.velocity.limit_length(0.15)
			if target.tumble: target.tumble.clear()
		if not active: return
