extends Node3D
# "While they find logs": what a clipboard does to whoever it hits. It uses the game's own grab state
# (victim.caught_by = this node) with nobody holding on: the victim stands where they are and cannot act
# until the time is up, and anything that hits them ends it at once. One rule for every fighter.
const PROPS = preload("res://newcomers/gille/props.gd")
var actor                 # Gille
var victim
var phase := "logs"       # other grabs are asked for this; it is never "hold" (Teknium's electric grab)
var elapsed := 0.0
var length := 0.7
var green := false
var done := false
var tall := 1.7
var _mark: Label3D
var _pages: Array[MeshInstance3D] = []

func begin(gille, target, seconds: float, full: bool) -> void:
	actor = gille
	victim = target
	length = seconds
	green = full
	top_level = true
	process_priority = 100
	var top := -1.0e9
	for shape in target.get_hurtbox_shapes():
		if shape is CollisionShape3D and not shape.disabled and shape.shape is CapsuleShape3D:
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			top = maxf(top, maxf(shape.to_global(half).y, shape.to_global(-half).y) + cap.radius)
	tall = clampf(top - target.global_position.y, 0.6, 2.6) if top > -1.0e8 else 1.7
	# Whatever the victim was doing ends, the way every other grab in the game ends it.
	target.cancel_magic()
	target.cancel_for_grab()
	for part in ["don_selected_kit", "don_hurricane", "don_fireball"]:
		var kit = target.get(part)
		if kit != null and kit.has_method("cancel"): kit.cancel()
	if target.has_method("cancel_for_ledge"): target.cancel_for_ledge()
	if target.get("tumble") != null and target.tumble.active: target.tumble.clear()
	if target.get("hit_feel") != null and target.hit_feel != null: target.hit_feel.clear()
	target.hitstun = 0.0
	target.caught_by = self
	target.velocity.x = 0.0
	_mark = PROPS.label("?", 120, Color(0.45, 1.0, 0.60) if full else Color.WHITE, self)
	for i in (5 if full else 3):
		var page := PROPS.part(PROPS.box(Vector3(0.15, 0.20, 0.004)), PROPS.paint(Color(0.97, 0.97, 0.94)), Vector3.ZERO, self, "Page%d" % i)
		_pages.append(page)
	_place()

# Called by the victim every tick while it is caught (scripts/fighter.gd, the "caught" lane).
func follow_caught(delta: float) -> void:
	if done: return
	elapsed += delta
	if elapsed >= length or not is_instance_valid(actor) or not actor.controls_enabled or actor.stocks <= 0:
		release()
		return
	victim.velocity.x = move_toward(victim.velocity.x, 0.0, 60.0 * delta)
	victim.velocity.y = minf(victim.velocity.y, 0.0)

# The grab state calls this when the victim is hit.
func cancel() -> void:
	release()

func release() -> void:
	if done: return
	done = true
	if is_instance_valid(victim) and victim.caught_by == self: victim.caught_by = null
	if is_instance_valid(actor): actor.logs_done(self)
	queue_free()

func _place() -> void:
	var at: Vector3 = victim.global_position + Vector3(0, tall + 0.42, 0.3)
	global_transform = Transform3D(Basis.IDENTITY, at)
	_mark.position = Vector3(0, 0.05 * sin(elapsed * 9.0), 0)
	_mark.scale = Vector3.ONE * (1.0 + 0.5 * maxf(0.0, 1.0 - elapsed / 0.12))      # pops in
	for i in _pages.size():      # the pages they are leafing through, circling their head
		var a := elapsed * 4.2 + TAU * i / _pages.size()
		_pages[i].position = Vector3(cos(a) * 0.46, -0.24 + 0.09 * sin(a * 2.0 + i), sin(a) * 0.20)
		_pages[i].rotation = Vector3(0.5 * sin(elapsed * 7.0 + i), a, 0.4 * cos(elapsed * 5.0 + i * 2.0))

func _process(_delta: float) -> void:
	if done or not is_instance_valid(victim):
		if not is_queued_for_deletion(): queue_free()
		return
	if victim.caught_by != self:      # something else took the victim out of it
		release()
		return
	_place()

func _exit_tree() -> void:
	if not done:
		done = true
		if is_instance_valid(victim) and victim.caught_by == self: victim.caught_by = null
