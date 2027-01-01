extends "res://newcomers/rig_poses.gd"
# Sidbin's body: the shared newcomer rig plus his coat (coat.gd), the hand that rests in his coat
# pocket, a turn of the head, and the two things he only shows for one move each: the Reflective
# Intel Shard (Glint) and his belt chain swung loose (Loose Chain). Extra pose keys:
#   CF  every coat panel thrown out this far (radians)      CX  the front panels (+) or the back ones (-)
#   HY  head turned toward the camera side (radians)        spin  the whole body turned over (Looking Up)
const FXM = preload("res://scripts/kit_fx.gd")
const CHAIN_LINKS := 22
const CHAIN_LENGTH := 1.55
var pocket := {}               # RA, RF, RH of the hand resting in the coat pocket
var clock := 0.0               # seconds into the current move
var carry_spin := 0.0          # what is left of a turned-over pose when the move is cut short
var still := 0.0               # seconds he has stood idle
var shard: Node3D
var chain: Node3D
var links: Array[MeshInstance3D] = []
var chain_tip := Vector3.ZERO  # world position of the last link, for the fighter's hit and dust

func setup(a) -> void:
	super(a)
	if skirt:
		skirt = preload("res://newcomers/sidbin/coat.gd").new()
		skirt.setup(a, sk)
	_build_shard()
	_build_chain()

func apply(delta: float, move: String, at: float) -> void:
	clock = at
	super(delta, move, at)

# The near hand stays in the coat pocket up to a run; in a sprint both arms pump.
func _gait(delta: float, speed: float) -> Dictionary:
	var out: Dictionary = super(delta, speed)
	if pocket.is_empty(): return out
	var sprint := smoothstep(float(gait.jog) + 0.3, float(gait.sprint), speed)
	var bob := cos(2.0 * TAU * stride)
	for key in pocket:
		var held: Vector3 = pocket[key] + Vector3(0.04 * bob, 0.0, 0.0)
		out[key] = held.lerp(out[key], sprint)
	return out

func _write(p: Dictionary) -> void:
	var posed: bool = moves.has(_now)
	var base_spin: float = aerial.spin()
	if posed: carry_spin = wrapf(float(p.get("spin", 0.0)) - base_spin, -PI, PI)
	else:
		carry_spin = move_toward(carry_spin, 0.0, 30.0 * maxf(_dt, 0.0)) if _dt > 0.0 else 0.0
		p["spin"] = base_spin + carry_spin
	if skirt:
		skirt.flare = float(p.get("CF", 0.0))
		skirt.front = float(p.get("CX", 0.0))
	super(p)
	# Standing about, he glances back over his shoulder now and then.
	var idle: bool = _now == "" and actor.is_grounded() and absf(actor.velocity.x) < 0.3 and actor.hitstun <= 0.0 and not actor.crouch_held and actor.landing_lag <= 0.0
	still = still + maxf(_dt, 0.0) if idle else 0.0
	var beat := fposmod(still - 4.0, 6.5)
	var glance := (smoothstep(0.0, 0.35, beat) * (1.0 - smoothstep(1.0, 1.5, beat))) if still > 4.0 else 0.0
	var look: float = float(p.get("HY", 0.0)) + 1.0 * glance
	if absf(look) > 0.001:
		_turn("Head", Vector3.UP, -look)
		sk.force_update_all_bone_transforms()
	_show_props()

# ---------------- the shard and the chain ----------------
func _part(mesh: Mesh, color: Color, glow: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = FXM.material(color, glow)
	if not glow: m.material_override.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

# A flat sliver of mirror, longer than it is wide, with a bright edge.
func _build_shard() -> void:
	shard = Node3D.new(); shard.name = "IntelShard"; shard.visible = false; sk.add_child(shard)
	var body := PrismMesh.new(); body.size = Vector3(0.085, 0.21, 0.010)
	var tail := PrismMesh.new(); tail.size = Vector3(0.085, 0.07, 0.010)
	for row in [[body, Color(0.80, 0.93, 1.0), Vector3(0, 0.105, 0), 0.0], [tail, Color(0.62, 0.74, 0.95), Vector3(0, -0.035, 0), PI],
			[body, Color(0.55, 0.95, 0.90, 0.55), Vector3(0.012, 0.105, 0.004), 0.0]]:
		var m := _part(row[0], row[1], (row[1] as Color).a < 1.0)
		m.position = row[2]; m.rotation.z = row[3]
		shard.add_child(m)

func _build_chain() -> void:
	chain = Node3D.new(); chain.name = "LooseChain"; chain.visible = false; chain.top_level = true; sk.add_child(chain)
	var ring := TorusMesh.new(); ring.inner_radius = 0.022; ring.outer_radius = 0.040; ring.rings = 10; ring.ring_segments = 5
	for i in CHAIN_LINKS:
		var m := _part(ring, Color(0.72, 0.76, 0.86) if i % 2 else Color(0.50, 0.54, 0.64), false)
		chain.add_child(m); links.append(m)

func _show_props() -> void:
	var hand := sk.get_bone_global_pose(bones.RightHand)
	var along: Vector3 = (hand.basis * hand_dir.Right).normalized()
	shard.visible = _now == "Glint" and clock > 0.05 and clock < 0.44
	if shard.visible:
		# Held up between finger and thumb, its face turned to the light.
		var up := Vector3.UP - along * Vector3.UP.dot(along)
		up = up.normalized() if up.length() > 0.05 else Vector3.UP
		var side := up.cross(along).normalized()
		var grow := smoothstep(0.05, 0.11, clock) * (1.0 - smoothstep(0.38, 0.44, clock))
		shard.transform = Transform3D(Basis(side, (up * 0.8 + along * 0.6).normalized(), side.cross((up * 0.8 + along * 0.6).normalized())).scaled(Vector3.ONE * maxf(grow, 0.01)), hand.origin + along * 0.10)
	var swing: bool = _now == "LOOSE CHAIN" and clock > 0.05 and clock < 0.46
	chain.visible = swing
	if swing:
		# Seen from above the chain sweeps a half circle along the floor, from behind him round the camera side to in front.
		var from: Vector3 = sk.global_transform * (hand.origin + along * 0.08)
		var ground: float = actor.global_position.y
		var turn := lerpf(2.75, -0.10, smoothstep(0.10, 0.27, clock))
		var reach := CHAIN_LENGTH * smoothstep(0.05, 0.16, clock) * (1.0 - 0.75 * smoothstep(0.36, 0.46, clock))
		for i in CHAIN_LINKS:
			var u := (i + 1.0) / CHAIN_LINKS
			var lag := turn + 0.55 * u * u * (1.0 - smoothstep(0.24, 0.34, clock))      # the far end trails the hand
			var flat := Vector3(cos(lag) * actor.facing, 0.0, sin(lag) * 0.75)
			var at := from + flat * reach * u
			at.y = lerpf(from.y, ground + 0.075, smoothstep(0.0, 0.45, u))
			links[i].global_transform = Transform3D(Basis(Vector3.UP, -lag * actor.facing) * Basis(Vector3.RIGHT, PI * 0.5 if i % 2 else 0.25), at)
			if i == CHAIN_LINKS - 1: chain_tip = at
