extends Node3D
# Flownium's fuse orb (Combined_Doge_Flownium_20261209 flownium_fuse_orb.gd) carried over for Bobo's down special.
# Same rules: the rolling shell is harmless, one explosion per orb, the owner is never hit. Numbers are his, unreviewed for Bobo.
const HURT = preload("res://scripts/body_hurtboxes.gd")
const FUSE := 1.7
const EXPLOSION_RADIUS := 0.8
const DAMAGE := 9.0
const PUSH := 3.0
var source
var velocity := Vector3.ZERO
var age := 0.0
var exploded := false
var visual: MeshInstance3D
var material: StandardMaterial3D
var hits: Array = []
func _ready() -> void:
	add_to_group("bobo_fuse_orbs")
	visual = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.16; mesh.height = 0.32; mesh.radial_segments = 12; mesh.rings = 6
	visual.mesh = mesh
	material = StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.65, 0.85)
	material.emission_enabled = true
	material.emission = Color(0.05, 0.2, 0.3)
	visual.material_override = material
	add_child(visual)
func terrain_ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 3)
	var exclude: Array[RID] = []
	for fighter in get_tree().get_nodes_in_group("fighters"):
		if fighter is CollisionObject3D: exclude.append(fighter.get_rid())
	q.exclude = exclude
	return get_world_3d().direct_space_state.intersect_ray(q)
func _physics_process(delta: float) -> void:
	if not is_instance_valid(source) or source.stocks <= 0 or not source.controls_enabled or is_queued_for_deletion():
		queue_free(); return
	age += delta
	if age >= FUSE + 0.18 or absf(global_position.x) > 80 or global_position.y < -30:
		queue_free(); return
	if exploded:
		visual.scale = Vector3.ONE * (EXPLOSION_RADIUS / 0.16) * (1.0 + (age - FUSE) * 1.2)
		material.albedo_color = Color(1, 0.5, 0.1, 1.0 - (age - FUSE) / 0.18)
		return
	var phase: float = clampf(age / FUSE, 0, 1)
	material.albedo_color = Color(0.2, 0.65, 0.85).lerp(Color(1, 0.24, 0.025), phase)
	material.emission = Color(0.1, 0.35, 0.5).lerp(Color(1, 0.18, 0.01), phase)
	material.emission_energy_multiplier = 0.2 + phase * 1.1
	visual.scale = Vector3.ONE * (1 + 0.22 * phase)
	visual.rotate_z(-velocity.x * delta * 4)
	velocity.y -= 9 * delta
	var end: Vector3 = global_position + velocity * delta
	var hit := terrain_ray(global_position, end + velocity.normalized() * 0.16)
	if not hit.is_empty():
		global_position = hit.position + hit.normal * 0.165
		velocity = velocity.bounce(hit.normal) * 0.48
		if hit.normal.y > 0.7 and absf(velocity.y) < 0.7:
			velocity.y = 0; velocity.x *= 0.94
	else:
		global_position = end
	if age >= FUSE: explode()
func explode() -> void:
	if exploded or not is_instance_valid(source): return
	exploded = true
	preload("res://scripts/fighter_sound.gd").play(source, "explosion", -7.0)
	visual.scale = Vector3.ONE * (EXPLOSION_RADIUS / 0.16) # first damaging frame already shows the full blast
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# This build tests strikes in the 2D fight plane, so the blast is a disc of the same radius.
	var points := PackedVector3Array()
	for i in 20:
		var a := TAU * i / 20.0
		for z in [-0.1, 0.1]: points.append(Vector3(cos(a) * EXPLOSION_RADIUS, sin(a) * EXPLOSION_RADIUS, z))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, global_position)
	q.collision_mask = 5
	q.exclude = [source.get_rid()]
	q.margin = 0
	for result in preload("res://scripts/scoped_planar_contacts.gd").sample(source, q, 32):
		var target = HURT.resolve(result.collider)
		if target == source or not source.can_hit(target) or target in hits: continue
		var point: Vector3 = result.get("position", target.global_position + Vector3.UP)
		point.z = global_position.z
		if not terrain_ray(global_position, point).is_empty(): continue
		hits.append(target)
		HURT.deliver(target, DAMAGE, Vector3(signf(target.global_position.x - global_position.x) * 0.5, 0.8, 0), PUSH, result, source)
