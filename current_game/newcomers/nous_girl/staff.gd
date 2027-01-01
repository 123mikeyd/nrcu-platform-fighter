extends RefCounted
## The caduceus of the Hermes armour (costume 05): one extra bone, mixamorig_Staff, child of her right hand.
## hold = 1: full size in her right hand, its foot planted on the floor beside her.
## hold = 0: put away. It folds up into its winged head and is gone until she stands at rest again.
## It is only in her hand while she stands still or taunts, so it takes no part in any move and adds no reach.
const H := "mixamorig_"
const REST_DELAY := 0.45                       # seconds standing still before it comes back
# Where it stands, from her feet (forward, up, toward the camera), and how it leans. On the podium she is seen from the
# front: the staff stands upright at her right side. In a match she is seen from the side, so it stands a little ahead of
# her and leans away, which keeps its winged head clear of her face.
var foot := Vector3(0.17, 0.012, 0.37)
var lean := Vector3(-0.045, 1.0, -0.02)
const MATCH_FOOT := Vector3(0.14, 0.012, 0.30)
const MATCH_LEAN := Vector3(0.16, 1.0, -0.03)
const DROP := 0.185                            # her fist is this far under her shoulder
const ELBOW := Vector3(-0.30, -0.80, -0.50)    # the elbow hangs down, a little out and back (her right is -x, her back -z)
var sk: Skeleton3D
var id := -1
var arm := -1; var fore := -1; var hand := -1; var chest := -1
var grip := Vector3.ZERO        # the middle of her fist in the hand bone's own space
var below := 0.975              # metres of staff under the modelled grip, and over it, and half the span of its wings
var above := 0.585
var wing := 0.19
var hold := 0.0
var rested := 0.0
var size := 0.0                 # 0 gone, 1 full size; what is drawn this tick
var head_at := Vector3.ZERO     # skeleton-space position of the winged head

func setup(skeleton: Skeleton3D) -> bool:
	sk = skeleton
	id = sk.find_bone(H + "Staff")
	if id < 0: return false
	arm = sk.find_bone(H + "RightArm"); fore = sk.find_bone(H + "RightForeArm"); hand = sk.find_bone(H + "RightHand"); chest = sk.find_bone(H + "Spine1")
	grip = sk.get_bone_global_rest(hand).affine_inverse() * sk.get_bone_global_rest(id).origin
	# measure the staff itself: every vertex that rides the Staff bone, in the bone's own space
	for body in sk.get_parent().find_children("*", "MeshInstance3D", true, false):
		var skin: Skin = body.skin
		if skin == null or body.mesh == null: continue
		var slot := -1
		for i in skin.get_bind_count():
			if skin.get_bind_name(i) == H + "Staff" or skin.get_bind_bone(i) == id: slot = i
		if slot < 0: continue
		var lo := 0.0; var hi := 0.0; var wide := 0.0
		for s in body.mesh.get_surface_count():
			var data: Array = body.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]; var joints = data[Mesh.ARRAY_BONES]; var weights = data[Mesh.ARRAY_WEIGHTS]
			var per: int = joints.size() / verts.size(); var bind := skin.get_bind_pose(slot)
			for v in verts.size():
				if joints[v * per] != slot or weights[v * per] < 0.5: continue
				var p: Vector3 = bind * verts[v]
				lo = minf(lo, p.y); hi = maxf(hi, p.y); wide = maxf(wide, absf(p.x))
		if hi > 0.0: below = -lo; above = hi; wing = wide
	return true

# resting: she stands still on the ground, doing nothing. show: something that always has the staff out (her taunt).
func advance(dt: float, resting: bool, show: bool) -> void:
	rested = rested + dt if resting else 0.0
	var goal := 1.0 if show or (resting and rested >= REST_DELAY) else 0.0
	# It comes back over a quarter of a second while she stands still, and is gone at once when she does anything else.
	hold = goal if dt <= 0.0 or goal < hold else move_toward(hold, goal, dt / 0.24)

# frame: her feet, x the way she faces, y up, z toward the camera (the parent of the model, in a match and on the podium).
func place(frame: Transform3D) -> void:
	if id < 0: return
	size = smoothstep(0.0, 1.0, hold)
	var inv := sk.global_transform.affine_inverse()
	var base: Vector3 = inv * (frame * foot)
	var dir: Vector3 = (inv.basis * (frame.basis * lean)).normalized()
	var up: Vector3 = (inv.basis * frame.basis.y).normalized()
	var ahead: Vector3 = inv.basis * frame.basis.x
	var side := (ahead - dir * ahead.dot(dir)).normalized()
	var origin := base + dir * below
	head_at = origin + dir * above * 0.80
	if size <= 0.002:
		# gone: a speck inside her fist
		sk.set_bone_pose_scale(id, Vector3.ONE * 0.001)
		return
	var shoulder := sk.get_bone_global_pose(arm).origin
	var fist := base + dir * (((shoulder - base).dot(up) - DROP) / dir.dot(up))
	_reach(fist, dir, up, size)
	var at := head_at + (origin - head_at) * size          # it grows down out of its winged head
	sk.set_bone_global_pose(id, Transform3D(Basis(side, dir, side.cross(dir)).scaled(Vector3.ONE * size), at))
	sk.force_update_all_bone_transforms()

# The two ends of the shaft and the two wing tips, in world space (for tests and pictures).
func points() -> Array:
	var t := sk.global_transform * sk.get_bone_global_pose(id)
	return [t * Vector3(0, -below, 0), t * Vector3(0, above, 0), t * Vector3(-wing, above * 0.80, 0), t * Vector3(wing, above * 0.80, 0)]

func _aim(bone: int, child: int, dir: Vector3) -> void:
	var t := sk.get_bone_global_pose(bone)
	var now := (sk.get_bone_global_pose(child).origin - t.origin).normalized()
	t.basis = Basis(Quaternion(now, dir)) * t.basis
	sk.set_bone_global_pose(bone, t)
	sk.force_update_all_bone_transforms()

# Her right arm takes hold: the fist closes round the shaft at `fist`, the shaft running along `dir`.
func _reach(fist: Vector3, dir: Vector3, up: Vector3, w: float) -> void:
	var chain := [arm, fore, hand]
	var before: Array = chain.map(func(b): return sk.get_bone_pose_rotation(b))
	var places: Array = chain.map(func(b): return [sk.get_bone_pose_position(b), sk.get_bone_pose_scale(b)])
	var hand_rest := sk.get_bone_global_rest(hand)
	var shaft_rest: Vector3 = sk.get_bone_global_rest(id).basis.y.normalized()
	var reach_rest: Vector3 = hand_rest.basis * grip                 # wrist to the middle of the fist
	var from := sk.get_bone_global_pose(arm).origin
	var a: float = sk.get_bone_global_rest(arm).origin.distance_to(sk.get_bone_global_rest(fore).origin)
	var b: float = sk.get_bone_global_rest(fore).origin.distance_to(hand_rest.origin)
	# the hand turns so its grip lies along the shaft and its wrist is on the elbow's side of it
	var turn := Quaternion(shaft_rest, dir)
	var out: Vector3 = turn * reach_rest; out -= dir * out.dot(dir)
	var want: Vector3 = fist - (from - up * a * 0.85); want -= dir * want.dot(dir)
	if out.length() > 0.001 and want.length() > 0.001: turn = Quaternion(dir, out.normalized().signed_angle_to(want.normalized(), dir)) * turn
	var wrist: Vector3 = fist - turn * reach_rest
	var line := wrist - from; var d := clampf(line.length(), absf(a - b) + 0.03, (a + b) * 0.995); line = line.normalized()
	var body: Basis = sk.get_bone_global_pose(chest).basis * sk.get_bone_global_rest(chest).basis.inverse()
	var pole: Vector3 = body * ELBOW; pole = (pole - line * pole.dot(line)).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	_aim(arm, fore, (line * along + pole * sqrt(maxf(0.0, a * a - along * along))).normalized())
	# the crook of the elbow faces the way the forearm folds
	var lower := (from + line * d - sk.get_bone_global_pose(fore).origin).normalized()
	var t := sk.get_bone_global_pose(arm)
	var axis := (sk.get_bone_global_pose(fore).origin - t.origin).normalized()
	var fold := lower - axis * lower.dot(axis)
	var have: Vector3 = (t.basis * (sk.get_bone_global_rest(arm).basis.inverse() * Vector3.BACK)).normalized(); have -= axis * have.dot(axis)
	if fold.length() > 0.05 and have.length() > 0.05:
		t.basis = Basis(axis, clampf(have.normalized().signed_angle_to(fold.normalized(), axis) * smoothstep(0.08, 0.40, fold.length()), -2.2, 2.2)) * t.basis
		sk.set_bone_global_pose(arm, t); sk.force_update_all_bone_transforms()
	_aim(fore, hand, lower)
	var h := sk.get_bone_global_pose(hand)
	h.basis = Basis(turn) * hand_rest.basis
	sk.set_bone_global_pose(hand, h)
	for i in chain.size():
		# only the three rotations change: the joints stay exactly where every other costume has them
		sk.set_bone_pose_position(chain[i], places[i][0]); sk.set_bone_pose_scale(chain[i], places[i][1])
		sk.set_bone_pose_rotation(chain[i], (before[i] as Quaternion).slerp(sk.get_bone_pose_rotation(chain[i]), w))
	sk.force_update_all_bone_transforms()
