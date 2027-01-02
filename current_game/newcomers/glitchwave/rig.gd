extends "res://newcomers/rig_poses.gd"
# Glitchwave's body: the shared newcomer rig, plus his cape, the glitch knife in his near
# hand and a run that keeps that hand on guard. Poses may carry two extra keys:
#   KN  where the blade points, as (forward, up, outward)     KS  how much of it is there (0-1)
#   CF  extra lift on the cape, radians (a spin throws it out)
var knife: Node3D
var knife_parts: Array[MeshInstance3D] = []
var knife_gone := 0.0          # seconds until a thrown knife is back in his hand
var guard_run := {}

func setup(a) -> void:
	super(a)
	skirt = preload("res://newcomers/glitchwave/cape.gd").new()
	skirt.setup(a, sk)
	knife = Node3D.new(); knife.name = "GlitchKnife"; sk.add_child(knife)
	# A blade of light with a colder double beside it, like a picture that has slipped a line.
	for part in [[Color(1.0, 0.25, 0.85), Vector3(0.052, 0.27, 0.016), Vector3(0, 0.165, 0), false], [Color(0.25, 0.95, 1.0, 0.75), Vector3(0.042, 0.24, 0.012), Vector3(0.016, 0.16, 0), true],
			[Color(1.0, 0.86, 1.0), Vector3(0.016, 0.21, 0.020), Vector3(0, 0.14, 0), false], [Color(0.10, 0.08, 0.14), Vector3(0.030, 0.11, 0.026), Vector3(0, -0.02, 0), false]]:
		var m := MeshInstance3D.new(); var shape: PrimitiveMesh = PrismMesh.new() if knife_parts.size() < 3 else BoxMesh.new()
		shape.set("size", part[1]); m.mesh = shape; m.position = part[2]
		m.material_override = preload("res://scripts/kit_fx.gd").material(part[0], part[3])
		m.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if part[3] else BaseMaterial3D.TRANSPARENCY_DISABLED
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		knife.add_child(m); knife_parts.append(m)

func _write(p: Dictionary) -> void:
	var cape: RefCounted = skirt; skirt = null
	super(p)
	skirt = cape
	_hold_knife(p)
	cape.flare = float(p.get("CF", 0.0))
	cape.solve(_dt)

func _hold_knife(p: Dictionary) -> void:
	_set_knife(_dir(p.get("KN", Vector3(0.3, -0.9, 0.0)), "Right"), float(p.get("KS", 1.0)) * (0.0 if knife_gone > 0.0 else 1.0))

# While something else poses him (his taunt), the blade stays in the hand and runs on from the forearm.
func knife_on_arm() -> void:
	_set_knife((sk.get_bone_global_pose(bones.RightHand).origin - sk.get_bone_global_pose(bones.RightForeArm).origin).normalized(), 1.0)

func _set_knife(aim: Vector3, shown: float) -> void:
	var hand := sk.get_bone_global_pose(bones.RightHand)
	var along: Vector3 = (hand.basis * hand_dir.Right).normalized()
	knife.visible = shown > 0.02
	if not knife.visible: return
	var side := aim.cross(along)
	if side.length() < 0.05: side = aim.cross(Vector3.UP)
	side = side.normalized()
	var flicker := 1.0 + 0.05 * sin(actor.frame_clock * 41.0)
	knife.transform = Transform3D(Basis(side, aim, side.cross(aim)).scaled(Vector3(shown, shown * flicker, shown)), hand.origin + along * 0.075)
	knife_parts[1].position.x = 0.016 + 0.010 * sin(actor.frame_clock * 23.0)
	knife_parts[1].visible = fposmod(actor.frame_clock * 9.0, 1.0) > 0.18

# The far arm pumps; the near arm keeps the blade low and ready and only rides the stride.
func _gait(delta: float, speed: float) -> Dictionary:
	var out: Dictionary = super(delta, speed)
	var jog := smoothstep(1.6, 6.0, speed); var turn := cos(TAU * stride)
	for key in guard_run:
		var v: Vector3 = guard_run[key]
		out[key] = v + Vector3(0.10 * turn * jog, 0.06 * turn * jog, 0.0) if key != "KN" else v
	return out
