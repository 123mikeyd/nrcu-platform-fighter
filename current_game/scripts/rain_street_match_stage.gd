extends Node3D
# Rain Street as a versus stage (added 2026-12-13 at Mike's request).
# Art: rain_street_art.gd, decorative only. Collision: the five street surfaces from the street-brawl
# review arena (Street_Brawl_Sustained_Crowd_v003/game/refinement_v008/review.gd), same coordinates.
# Lifecycle follows weaver_match_stage.gd: borrow the arena's environment, lights and main floor, give them back on exit.
const SURFACES := [
	["RainStreetLeftCurb", -12.0, -7.0, 0.35, 0.35, true],
	["RainStreetLeftApron", -7.0, -5.0, 0.35, 0.0, false],
	["RainStreetRoad", -5.0, 4.0, 0.0, 0.0, false],
	["RainStreetBrokenRise", 4.0, 7.0, 0.0, 0.65, false],
	["RainStreetRightAsphalt", 7.0, 12.0, 0.65, 0.65, true],
]
var arena
var art
var bodies: Array = []
var saved_world: WorldEnvironment
var saved_environment: Environment
var saved_lights: Array = []
var saved_main_layer := 1
var relit: Array = []   # [mesh, original layers]; the street lights fighters on render layer 2
var bound_ids: Array = []

func _ready() -> void:
	name = "RainStreetStage"
	arena = get_parent()
	for child in arena.get_children():
		if child is WorldEnvironment:
			saved_world = child; saved_environment = child.environment; child.environment = null
		if child is Light3D:
			saved_lights.append([child, child.visible]); child.visible = false
	var main = arena.get_node("MainPlatform")
	saved_main_layer = main.collision_layer; main.collision_layer = 0
	art = preload("res://scripts/rain_street_art.gd").new()
	add_child(art)
	for s in SURFACES: _surface(s[0], s[1], s[2], s[3], s[4], s[5])
	_bind_fighters()

func _surface(tag: String, x1: float, x2: float, y1: float, y2: float, ledge: bool) -> void:
	var b := StaticBody3D.new(); b.name = tag; b.collision_layer = 1; b.collision_mask = 0
	arena.add_child(b); bodies.append(b)
	var col := CollisionShape3D.new()
	if ledge:
		var shape := BoxShape3D.new(); shape.size = Vector3(x2 - x1, y1 + 1.7, 3.5)
		col.shape = shape; col.position = Vector3((x1 + x2) * 0.5, (y1 - 1.7) * 0.5, -0.75)
	else:
		var points := PackedVector3Array()
		for x in [x1, x2]:
			for z in [-2.5, 1.0]:
				points.append(Vector3(x, -1.7, z)); points.append(Vector3(x, y1 if x == x1 else y2, z))
		var shape := ConvexPolygonShape3D.new(); shape.points = points; col.shape = shape
	b.add_child(col)
	art.dress_surface(x1, x2, y1, y2)

func _bind_fighters() -> void:
	var ids: Array = []
	for p in arena.fighters:
		if is_instance_valid(p): ids.append(p.get_instance_id())
	if ids == bound_ids: return
	bound_ids = ids
	_relight()

func _relight() -> void:
	# Fighter meshes move to render layer 2 so the street's key/rim/front lights reach them (as in the review arena).
	var known := {}
	for item in relit:
		if is_instance_valid(item[0]): known[item[0].get_instance_id()] = true
	for p in arena.fighters:
		if not is_instance_valid(p): continue
		for mesh in p.find_children("*", "MeshInstance3D", true, false):
			if known.has(mesh.get_instance_id()) or mesh.layers == 2: continue
			relit.append([mesh, mesh.layers]); mesh.layers = 2

var _relight_wait := 0.0
func _physics_process(delta: float) -> void:
	if not is_instance_valid(arena): return
	_bind_fighters()
	_relight_wait -= delta
	if _relight_wait <= 0.0:
		_relight_wait = 0.5   # late-built fighter meshes (costumes, companions)
		_relight()

func _exit_tree() -> void:
	for item in relit:
		if is_instance_valid(item[0]): item[0].layers = item[1]
	relit.clear()
	if is_instance_valid(arena):
		for p in arena.fighters:
			if not is_instance_valid(p): continue
			for b in bodies:
				if not is_instance_valid(b): continue
				if b in p._ignored_platforms:
					p.remove_collision_exception_with(b); p._ignored_platforms.erase(b)
				if p._drop_platform == b: p._drop_platform = null
				if p.ledge_grab and p.ledge_grab.active() and p.ledge_grab.ledge_key.begins_with(str(b.get_instance_id()) + ":"):
					p.ledge_grab.cancel()
		var main = arena.get_node_or_null("MainPlatform")
		if main: main.collision_layer = saved_main_layer
	for b in bodies:
		if is_instance_valid(b):
			b.collision_layer = 0
			b.queue_free()
	bodies.clear()
	if is_instance_valid(saved_world): saved_world.environment = saved_environment
	for item in saved_lights:
		if is_instance_valid(item[0]): item[0].visible = item[1]
