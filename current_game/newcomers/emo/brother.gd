extends Node3D
## One of Emo's little brothers: his own model at half his small size, posed by the same code. He arrives, does
## one thing (a head-down charge along the floor, or a sitting drop if he was called in the air), bonks the
## first opponent he reaches, flops and leaves. Nobody can hit him, he is not solid, and he never stays.
const RIG := preload("res://newcomers/emo/rig.gd")
const P := preload("res://newcomers/emo/poses.gd")
var source                       # Emo
var index := 0
var facing := 1.0
var velocity := Vector3.ZERO
var crouch_held := false
var move_name := ""
var move_clock := 0.0
var landing_lag := 0.0
var hitstun := 0.0
var frame_clock := 0.0
var model: Node3D
var skeleton: Skeleton3D
var poses
var job := ""                    # "" when he is not there, else charge / drop
var age := 0.0
var wait := 0.0                  # he arrives this long after the call
var going := -1.0                # counts up while he leaves
var floor_y := 0.0               # the ground under him
var struck: Array = []
var _visual_root: Node3D
var _grounded := true

func is_grounded() -> bool: return _grounded
func home() -> bool: return job == ""
func rig_ground() -> float: return floor_y - global_position.y

func _ready() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)
	model = load(source.INDEX.FIGHTERS.emo.model).instantiate()
	_visual_root.add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if mat is BaseMaterial3D:
				mat = mat.duplicate()
				mat.cull_mode = BaseMaterial3D.CULL_BACK
				mesh.set_surface_override_material(i, mat)
	poses = RIG.new()
	poses.setup(self)
	poses.bored = false
	poses.size = float(source.kit.brothers.size)
	poses.stand = P.STAND.duplicate()
	poses.defaults()
	poses.rise = P.RISE.duplicate()
	poses.fall = P.FALL.duplicate()
	poses.hurt = P.HURT.duplicate()
	poses.crouch = P.CROUCH.duplicate()
	poses.land = P.LAND.duplicate()
	poses.moves = {"charge": P.brother_charge(), "drop": P.brother_sit(), "flop": P.brother_flop()}
	hide()

func go(task: String, at: Vector3, way: float, after: float) -> void:
	job = task
	facing = way
	age = 0.0
	wait = maxf(after, 0.001)
	going = -1.0
	move_clock = 0.0
	move_name = task
	struck.clear()
	global_position = at
	_grounded = task == "charge"
	floor_y = at.y if _grounded else _floor_below()
	velocity = Vector3.ZERO
	poses.stride = 0.3 * index
	poses.airy = 0.0 if _grounded else 1.0
	hide()

func send_home() -> void:
	job = ""
	going = -1.0
	velocity = Vector3.ZERO
	hide()

func leave() -> void:
	if job != "" and going < 0.0:
		going = 0.0
		move_clock = 0.0

func _physics_process(dt: float) -> void:
	if job == "": return
	if not is_instance_valid(source) or not source.controls_enabled or source.stocks <= 0:
		send_home()
		return
	var v: Dictionary = source.kit.brothers
	var small := float(v.size)
	if wait > 0.0:
		wait -= dt
		if wait > 0.0: return
		show()
		source.fx.dust(Vector3(global_position.x, floor_y, 0.2), -facing, 3)
		source.SOUND.play(source, "air_jump", -17.0)
	age += dt
	frame_clock += dt
	move_clock += dt
	var grow := smoothstep(0.0, 0.10, age)
	if going >= 0.0:      # he has done his one thing: flat on his face, and gone
		going += dt
		move_name = "flop"
		grow = 1.0 - smoothstep(float(v.leave) * 0.55, float(v.leave), going)
		velocity.x *= 0.82
		if not _grounded:
			velocity.y = maxf(velocity.y - 30.0 * dt, -12.0)
			if global_position.y + velocity.y * dt <= floor_y:
				global_position.y = floor_y
				velocity.y = 0.0
				_grounded = true
		if going >= float(v.leave):
			source.fx.ring(global_position + Vector3(0, 0.3, 0.3), 0.26, 0.06, 0.18, source.accent)
			send_home()
			return
	else:
		match job:
			"charge":
				velocity = Vector3(facing * float(v.speed), 0, 0)
				if age > 0.04 and _strike(v) > 0: leave()
				elif age >= float(v.life) or not _floor_ahead(): leave()
			"drop":
				velocity = Vector3(0, -float(v.drop_speed), 0)
				floor_y = _floor_below()
				if _strike(v) > 0:
					velocity.y = 4.0
					leave()
				elif global_position.y + velocity.y * dt <= floor_y:
					global_position.y = floor_y
					velocity = Vector3.ZERO
					_grounded = true
					source.fx.dust(global_position, 0.0, 3)
					leave()
				elif age >= float(v.drop_life): leave()
	global_position += velocity * dt
	poses.size = small * maxf(grow, 0.02)
	_visual_root.scale.x = facing
	var shown := velocity
	if job != "charge" or going >= 0.0: velocity = Vector3.ZERO
	poses.apply(dt, move_name, move_clock)
	velocity = shown

func _floor_ahead() -> bool:
	var from := global_position + Vector3(facing * 0.3, 0.35, 0)
	from.z = 0.0
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.9, source.collision_mask)
	ray.exclude = [source.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _floor_below() -> float:
	if not is_inside_tree(): return -1.0e5
	var from := Vector3(global_position.x, global_position.y + 0.3, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0, source.collision_mask)
	ray.exclude = [source.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.collider.is_in_group("fighters"): return -1.0e5
	return hit.position.y

func _strike(v: Dictionary) -> int:
	var small: float = poses.size
	var from: Vector3; var to: Vector3
	if job == "charge":
		from = global_position + Vector3(0, 0.6 * small, 0)
		to = global_position + Vector3(facing * 0.75 * small, 0.75 * small, 0)
	else:
		from = global_position + Vector3(0, 0.6 * small, 0)
		to = global_position + Vector3(0, 0.1 * small, 0)
	return source.brother_strike(self, Vector3(from.x, from.y, 0), Vector3(to.x, to.y, 0), float(v.radius), float(v.damage), float(v.push), float(v.lift), facing)
