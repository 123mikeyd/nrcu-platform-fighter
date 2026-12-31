extends RefCounted
# Fleety's and RealtimeUK's launch tumble and mid-air jump (both run on fleet/runner.gd).
# The timing is the shared scripts/tumble_turn.gd, the same one Quark and the newcomers use;
# the poses below are written for this rig's bones. runner.gd calls pose() once, at the end of
# its own pose(), and second_jump() when the air cushion fires. Looks only: it moves bones and
# nothing else, and a hit, a landing or any move ends the jump animation at once.
#
# Each pose is the direction of a body segment as (toward where he faces, up, toward the camera).
const SEGMENTS := [["Spine02", "Spine01"], ["Spine01", "Spine"], ["Spine", "neck"], ["neck", "Head"], ["Head", "head_end"],
	["LeftUpLeg", "LeftLeg"], ["LeftLeg", "LeftFoot"], ["LeftFoot", "LeftToeBase"], ["RightUpLeg", "RightLeg"], ["RightLeg", "RightFoot"], ["RightFoot", "RightToeBase"],
	["LeftArm", "LeftForeArm"], ["LeftForeArm", "LeftHand"], ["RightArm", "RightForeArm"], ["RightForeArm", "RightHand"]]
# Thrown back: arched, arms and legs trailing toward the hit.
const THROWN := [Vector3(-0.34, 0.94, 0), Vector3(-0.50, 0.87, 0), Vector3(-0.42, 0.91, 0), Vector3(-0.10, 0.99, 0), Vector3(0.20, 0.98, 0),
	Vector3(0.52, -0.85, -0.08), Vector3(0.56, -0.83, -0.04), Vector3(0.90, -0.44, 0), Vector3(0.70, -0.71, 0.08), Vector3(0.66, -0.75, 0.04), Vector3(0.92, -0.39, 0),
	Vector3(0.84, 0.30, -0.44), Vector3(0.94, 0.30, -0.16), Vector3(0.80, 0.14, 0.58), Vector3(0.93, 0.24, 0.28)]
# The tuck: knees to chest, chin down, arms round the shins.
const TUCK := [Vector3(0.42, 0.91, 0), Vector3(0.74, 0.67, 0), Vector3(0.93, 0.36, 0), Vector3(0.97, -0.24, 0), Vector3(0.70, -0.71, 0),
	Vector3(0.62, 0.78, -0.10), Vector3(-0.10, -0.99, -0.04), Vector3(0.75, -0.66, 0), Vector3(0.66, 0.74, 0.12), Vector3(-0.06, -0.99, 0.05), Vector3(0.75, -0.66, 0),
	Vector3(0.40, -0.88, -0.26), Vector3(0.50, -0.62, 0.60), Vector3(0.40, -0.88, 0.26), Vector3(0.50, -0.62, -0.60)]
# Opened out: upright, arms wide, feet down.
const OPEN_OUT := [Vector3(0.0, 1.0, 0), Vector3(-0.06, 1.0, 0), Vector3(-0.04, 1.0, 0), Vector3(0.0, 1.0, 0), Vector3(0.10, 0.99, 0),
	Vector3(-0.20, -0.97, -0.10), Vector3(-0.30, -0.95, -0.05), Vector3(0.80, -0.60, 0), Vector3(0.30, -0.95, 0.10), Vector3(0.05, -1.0, 0.05), Vector3(0.80, -0.60, 0),
	Vector3(-0.70, 0.40, -0.58), Vector3(-0.76, 0.56, -0.32), Vector3(0.72, 0.36, 0.58), Vector3(0.80, 0.52, 0.30)]
# The mid-air jump: knees snapped up over the cushion...
const HOP_UP := [Vector3(0.16, 0.99, 0), Vector3(0.24, 0.97, 0), Vector3(0.20, 0.98, 0), Vector3(0.10, 0.99, 0), Vector3(0.22, 0.97, 0),
	Vector3(0.92, 0.36, -0.12), Vector3(-0.22, -0.97, -0.04), Vector3(0.70, -0.71, 0), Vector3(0.94, 0.30, 0.12), Vector3(-0.16, -0.98, 0.04), Vector3(0.70, -0.71, 0),
	Vector3(-0.22, -0.94, -0.26), Vector3(-0.08, -0.98, -0.18), Vector3(-0.16, -0.95, 0.28), Vector3(0.0, -0.98, 0.20)]
# ...then both legs driven straight down, toes pointed, arms thrown up.
const HOP_DOWN := [Vector3(-0.06, 1.0, 0), Vector3(-0.10, 0.99, 0), Vector3(-0.06, 1.0, 0), Vector3(-0.04, 1.0, 0), Vector3(-0.10, 0.99, 0),
	Vector3(0.02, -1.0, -0.05), Vector3(0.0, -1.0, -0.02), Vector3(0.34, -0.94, 0), Vector3(0.08, -1.0, 0.05), Vector3(0.04, -1.0, 0.02), Vector3(0.34, -0.94, 0),
	Vector3(0.02, 0.97, -0.24), Vector3(0.04, 0.99, -0.10), Vector3(0.12, 0.96, 0.24), Vector3(0.10, 0.99, 0.10)]
const CENTRE := 0.3      # what he turns about: 0 the hips, 1 the middle of the back

var turn = preload("res://scripts/tumble_turn.gd").new()

func second_jump() -> void:
	if turn.actor != null: turn.second_jump()

func pose(a) -> void:
	if turn.actor == null: turn.setup(a)
	turn.update(1.0 / float(Engine.physics_ticks_per_second))
	var hop: Vector2 = turn.hop_weights()
	if turn.thrown <= 0.0 and turn.tuck <= 0.0 and turn.open <= 0.0 and hop == Vector2.ZERO and absf(turn.angle) < 0.0005: return
	var sk: Skeleton3D = a.sk
	sk.force_update_all_bone_transforms()
	if turn.thrown > 0.0: _lay(a, sk, THROWN, turn.thrown)
	if turn.tuck > 0.0: _lay(a, sk, TUCK, turn.tuck)
	if turn.open > 0.0: _lay(a, sk, OPEN_OUT, turn.open)
	if hop.x > 0.0: _lay(a, sk, HOP_UP, hop.x)
	if hop.y > 0.0: _lay(a, sk, HOP_DOWN, hop.y)
	if absf(turn.angle) < 0.0005: return
	# The roll: the hips bone carries the whole body round, backward, away from the hit. runner.gd resets
	# every bone at the start of its pose(), so nothing is left turned when the tumble is over.
	var hips := sk.find_bone("Hips")
	var t := sk.get_bone_global_pose(hips)
	var world := sk.global_basis.orthonormalized()
	var roll: Basis = (world.inverse() * Basis(Vector3.BACK, -turn.way * turn.angle) * world).orthonormalized()
	var centre: Vector3 = t.origin.lerp(sk.get_bone_global_pose(sk.find_bone("Spine01")).origin, CENTRE)
	sk.set_bone_global_pose(hips, Transform3D(roll * t.basis, centre + roll * (t.origin - centre)))
	sk.force_update_all_bone_transforms()

func _lay(a, sk: Skeleton3D, dirs: Array, weight: float) -> void:
	var inverse := sk.global_basis.inverse()
	var face := float(a.facing)
	for i in SEGMENTS.size():
		var bone := sk.find_bone(SEGMENTS[i][0])
		var p := sk.get_bone_global_pose(bone)
		var now: Vector3 = (sk.get_bone_global_pose(sk.find_bone(SEGMENTS[i][1])).origin - p.origin).normalized()
		var d: Vector3 = dirs[i]
		var want: Vector3 = (inverse * Vector3(d.x * face, d.y, d.z)).normalized()
		p.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now, want), weight)) * p.basis
		sk.set_bone_global_pose(bone, p)
		sk.force_update_all_bone_transforms()
