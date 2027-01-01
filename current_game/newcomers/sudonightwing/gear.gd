extends RefCounted
# What SudoNightwing carries: the ninjato, its scabbard on his back, and the vinyl record.
# The scabbard is always on his back. The sword is in it (A-Side) or in his camera-side hand (B-Side).
# The record shows only in his hand while he winds up a throw and during the taunt.
# Everything is built per fighter (never cached in a static) and placed in skeleton space every frame.
const H := "mixamorig_"
const MOUTH := Vector3(-0.19, 1.50, -0.195)     # rest-pose ends of the scabbard: over the right shoulder ...
const BOTTOM := Vector3(0.19, 0.925, -0.16)     # ... down to the left of the waist
const SCABBARD := 0.69
const SEAT := 0.135        # grip centre above the scabbard mouth when the sword is home
const TIP := 0.80         # grip centre to the point
const PALM := 0.09         # wrist to the middle of the grip
var actor                 # the fighter; its pose code is reached through it (holding it here would be a reference cycle)
var sk: Skeleton3D
var scabbard: Node3D
var sword: Node3D
var blade: Node3D
var disc: Node3D
var seat := Transform3D.IDENTITY      # where the sheathed sword sits, skeleton space
var in_hand := false
var _b := {}
var _rest := {}

func setup(a) -> void:
	actor = a; sk = a.skeleton
	for n in ["Spine", "Spine2", "RightHand", "LeftHand", "RightArm"]:
		_b[n] = sk.find_bone(H + n)
		_rest[n] = sk.get_bone_global_rest(_b[n]).affine_inverse()
	var black := _mat(Color(0.035, 0.037, 0.05), 0.35, 0.1)
	var blue := _mat(Color(0.10, 0.28, 0.78), 0.45, 0.1)
	var steel := _mat(Color(0.80, 0.84, 0.90), 0.22, 0.85)
	var edge := _mat(Color(0.96, 0.98, 1.0), 0.15, 0.6, Color(0.55, 0.75, 1.0), 0.35)
	var dark := _mat(Color(0.16, 0.17, 0.20), 0.4, 0.6)
	# The scabbard: its own y runs from the mouth down to the closed end.
	scabbard = Node3D.new(); scabbard.name = "Scabbard"; sk.add_child(scabbard)
	_box(scabbard, Vector3(0.050, SCABBARD, 0.030), Vector3(0, SCABBARD * 0.5, 0), black)
	_box(scabbard, Vector3(0.058, 0.035, 0.038), Vector3(0, 0.0175, 0), blue)
	_box(scabbard, Vector3(0.056, 0.022, 0.036), Vector3(0, 0.15, 0), blue)
	_box(scabbard, Vector3(0.056, 0.045, 0.036), Vector3(0, SCABBARD - 0.0225, 0), dark)
	# The ninjato: its own y runs from the middle of the grip to the point, +z is the cutting edge.
	sword = Node3D.new(); sword.name = "Ninjato"; sk.add_child(sword)
	_box(sword, Vector3(0.032, 0.225, 0.036), Vector3(0, 0.0, 0), black)
	for k in [-0.075, -0.025, 0.025, 0.075]: _box(sword, Vector3(0.036, 0.016, 0.040), Vector3(0, k, 0), blue)
	_box(sword, Vector3(0.038, 0.020, 0.042), Vector3(0, -0.118, 0), dark)
	_box(sword, Vector3(0.072, 0.012, 0.072), Vector3(0, 0.122, 0), dark)
	blade = Node3D.new(); blade.name = "Blade"; sword.add_child(blade)      # hidden while it is in the scabbard
	_box(blade, Vector3(0.010, 0.62, 0.034), Vector3(0, 0.128 + 0.31, 0), steel)
	_box(blade, Vector3(0.012, 0.62, 0.008), Vector3(0, 0.128 + 0.31, 0.016), edge)
	var point := PrismMesh.new(); point.size = Vector3(0.034, TIP - 0.748, 0.010); point.left_to_right = 1.0
	var tip := MeshInstance3D.new(); tip.mesh = point; tip.material_override = steel
	tip.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0.748 + (TIP - 0.748) * 0.5, 0))
	blade.add_child(tip)
	# The record, as a hand prop.
	disc = build_disc(0.15); disc.name = "Record"; disc.visible = false; sk.add_child(disc)

func _mat(color: Color, rough: float, metal: float, glow := Color.BLACK, energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color; m.roughness = rough; m.metallic = metal
	if energy > 0.0:
		m.emission_enabled = true; m.emission = glow; m.emission_energy_multiplier = energy
	return m

func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var b := BoxMesh.new(); b.size = size
	var node := MeshInstance3D.new(); node.mesh = b; node.material_override = mat; node.position = at
	parent.add_child(node)

# A black vinyl record with a cream label; it lies in its own x-z plane.
func build_disc(radius: float) -> Node3D:
	var root := Node3D.new()
	for part in [[radius, 0.010, Color(0.03, 0.03, 0.035), 0.22], [radius * 0.80, 0.0115, Color(0.075, 0.075, 0.085), 0.30], [radius * 0.58, 0.0125, Color(0.03, 0.03, 0.035), 0.22], [radius * 0.36, 0.014, Color(0.93, 0.86, 0.66), 0.7], [radius * 0.05, 0.016, Color(0.03, 0.03, 0.035), 0.3]]:
		var c := CylinderMesh.new(); c.top_radius = float(part[0]); c.bottom_radius = float(part[0]); c.height = float(part[1]); c.radial_segments = 28; c.rings = 1
		var node := MeshInstance3D.new(); node.mesh = c; node.material_override = _mat(part[2], float(part[3]), 0.0)
		root.add_child(node)
	var mark := BoxMesh.new(); mark.size = Vector3(radius * 0.22, 0.015, radius * 0.07)      # a stripe on the label, so the spin shows
	var stripe := MeshInstance3D.new(); stripe.mesh = mark; stripe.material_override = _mat(Color(0.10, 0.28, 0.78), 0.6, 0.0); stripe.position = Vector3(radius * 0.20, 0, 0)
	root.add_child(stripe)
	return root

# The scabbard hangs from the upper back and is tied at the waist, so it follows a bent spine without cutting into it.
func place() -> void:
	var hi: Transform3D = sk.get_bone_global_pose(_b.Spine2) * _rest.Spine2
	var lo: Transform3D = sk.get_bone_global_pose(_b.Spine) * _rest.Spine
	var top: Vector3 = hi * MOUTH
	var low: Vector3 = (lo * BOTTOM).lerp(hi * BOTTOM, 0.3)
	var y := (low - top).normalized()
	var back: Vector3 = hi.basis * Vector3(0, 0, -1)
	var z := (back - y * back.dot(y)).normalized()
	var frame := Transform3D(Basis(y.cross(z), y, z), top)
	scabbard.transform = frame
	seat = frame * Transform3D(Basis.IDENTITY, Vector3(0, -SEAT, 0))

# Where the wrist must be for the palm to close on the hilt.
func hilt_wrist() -> Vector3:
	var shoulder := sk.get_bone_global_pose(_b.RightArm).origin
	var off := shoulder + Vector3(0, 0.10, 0.12) - seat.origin
	off = off - seat.basis.y * off.dot(seat.basis.y)      # the hand closes on the grip from the side, across it
	return seat.origin + off.normalized() * PALM

func _palm(hand: String) -> Vector3:
	var t := sk.get_bone_global_pose(_b[hand])
	return t.origin + (t.basis * (actor.poses.hand_dir["Right" if hand == "RightHand" else "Left"] as Vector3)).normalized() * PALM

func grip() -> Transform3D:
	var rig = actor.poses
	var at := _palm("RightHand")
	var y: Vector3 = rig._dir(rig.blade, "Right")
	if rig.grab > 0.0:
		var g := smoothstep(0.0, 1.0, rig.grab)
		y = y.slerp(seat.basis.y, g).normalized() if y.dot(seat.basis.y) > -0.98 else y
		at = at.lerp(seat.origin, g)
	# the flat of the blade faces the camera, so the whole width of it shows from the side
	var view: Vector3 = (sk.global_basis.inverse() * Vector3(0, 0, 1)).normalized()
	var z := view.cross(y)
	if z.length() < 0.15: z = (sk.global_basis.inverse() * Vector3.DOWN).cross(y)
	z = z.normalized()
	if z.dot(sk.global_basis.inverse() * Vector3(actor.facing, -0.6, 0)) < 0.0: z = -z      # edge forward and down
	return Transform3D(Basis(y.cross(z), y, z), at)

func fit() -> void:
	place()
	in_hand = actor.poses.sword_in_hand()
	blade.visible = in_hand
	sword.transform = grip() if in_hand else seat
	var show: float = actor.record_in_hand()
	disc.visible = show > 0.0
	if disc.visible:
		var spin := Basis(Vector3.UP, actor.frame_clock * 21.0)
		if show < 1.5:      # about to be thrown: flat in the left hand
			var tilt := Basis((sk.global_basis.inverse() * Vector3(1, 0, 0)).normalized(), 0.5)
			disc.transform = Transform3D(tilt * sk.global_basis.inverse().orthonormalized() * spin, _palm("LeftHand"))
		else:               # the taunt: spinning on the raised right hand
			var up: Vector3 = sk.global_basis.inverse().orthonormalized() * Vector3.UP
			var tilt := Basis((sk.global_basis.inverse() * Vector3(1, 0, 0)).normalized(), 0.95)      # tipped to the camera so its face shows
			disc.transform = Transform3D(tilt * sk.global_basis.inverse().orthonormalized() * spin, _palm("RightHand") + up * 0.13)

# ---- world points, for the hits ----
func tip_point() -> Vector3:
	return sk.global_transform * (sword.transform * Vector3(0, TIP, 0))

func hand_point() -> Vector3:
	return sk.global_transform * sword.transform.origin
