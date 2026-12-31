extends Node3D
## One of Adolan's brothers: his own model, smaller, posed by the same code. He arrives, does
## the one thing the horn asked for, and leaves. Nobody can hit him and he never stays.
const BODY := preload("res://newcomers/adolan/body.gd")
const POSES := preload("res://newcomers/adolan/poses.gd")
const SIZE := 0.52
var source                       # Adolan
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
var job := ""                    # "" at home or on his way home, else called / charge / fly / lift
var away := 0.0                  # seconds until he is home again
var age := 0.0
var wait := 0.0                  # he arrives this long after the call
var going := -1.0                # counts up while he leaves
var struck: Array = []
var _visual_root: Node3D
var _spin := {}
var _grounded := true

func is_grounded() -> bool: return _grounded
func home() -> bool: return job == "" and away <= 0.0

func _ready() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)
	model = load(source.INDEX.FIGHTERS.adolan.model).instantiate()
	_visual_root.add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if mat is BaseMaterial3D:
				mat = mat.duplicate()
				mat.cull_mode = BaseMaterial3D.CULL_BACK
				mesh.set_surface_override_material(i, mat)
	poses = BODY.new()
	poses.setup(self)
	poses.size = SIZE
	poses.stand = POSES.STAND.duplicate()
	poses.rise = POSES.RISE.duplicate()
	poses.fall = POSES.FALL.duplicate()
	poses.hurt = POSES.HURT.duplicate()
	poses.crouch = POSES.CROUCH.duplicate()
	poses.land = POSES.LAND.duplicate()
	_spin = POSES.BROTHER_WHEEL.duplicate()
	poses.moves = {"charge": POSES.brother_charge(), "fly": [[0.0, _spin], [99.0, _spin]], "lift": [[0.0, _spin], [99.0, _spin]]}
	scale = Vector3.ONE * SIZE
	hide()

# The horn has named him. He keeps his place in the count until he is sent or let go.
func call_up() -> void: job = "called"
func let_go() -> void:
	if job == "called": job = ""

func go(task: String, at: Vector3, way: float, after: float) -> void:
	job = task
	facing = way
	age = 0.0
	wait = maxf(after, 0.001)
	going = -1.0
	move_clock = 0.0
	struck.clear()
	global_position = at
	_grounded = task == "charge"
	velocity = Vector3.ZERO
	poses.stride = 0.25 * index
	poses.airy = 0.0 if _grounded else 1.0
	hide()

func send_home(rest: float) -> void:
	job = ""
	away = rest
	going = -1.0
	hide()

func leave() -> void:
	if going < 0.0: going = 0.0

func _physics_process(dt: float) -> void:
	if job == "" or job == "called":
		away = maxf(0.0, away - dt)
		return
	if not is_instance_valid(source) or not source.controls_enabled or source.stocks <= 0:
		send_home(0.0)
		return
	var v: Dictionary = source.kit.brothers
	if wait > 0.0:
		wait -= dt
		if wait > 0.0: return
		show()
		source.fx.ring(global_position + Vector3(0, 0.4, 0.3), 0.10, 0.55, 0.20, source.GOLD)
		source.fx.dust(global_position, -facing, 4)
		source.SOUND.play(source, "air_jump", -15.0)
	age += dt
	frame_clock += dt
	move_clock += dt
	var grow := smoothstep(0.0, 0.10, age)
	if going >= 0.0:
		going += dt
		grow = 1.0 - smoothstep(0.0, float(v.leave), going)
		global_position.y += 3.0 * dt
		velocity.x *= 0.9
		if going >= float(v.leave):
			source.fx.ring(global_position + Vector3(0, 0.4, 0.3), 0.30, 0.08, 0.18, source.GOLD)
			send_home(float(v.home))
			return
	match job:
		"charge":
			velocity = Vector3(facing * float(v.speed), 0, 0)
			move_name = "charge"
			if going < 0.0:
				if age > 0.08: _strike(v)
				if age >= float(v.life) or not _floor_ahead(): leave()
		"fly":
			velocity = Vector3(facing * float(v.speed), 0, 0)
			move_name = "fly"
			_spin.W = age * 22.0
			if going < 0.0:
				_strike(v)
				if age >= float(v.fly_life): leave()
		"lift":
			velocity = Vector3.ZERO
			move_name = "lift"
			_spin.W = age * 30.0
			if going < 0.0:
				global_position = source.global_position + Vector3(0, -0.80 * SIZE - 0.04, 0.02)
				if source.move_name != "Spiral Lift": leave()
	global_position += velocity * dt
	scale = Vector3.ONE * SIZE * maxf(grow, 0.02)
	poses.size = SIZE * maxf(grow, 0.02)
	_visual_root.scale.x = facing
	poses.spin += dt * 9.0
	var shown := velocity
	if job != "charge": velocity = Vector3.ZERO
	poses.apply(dt, move_name, move_clock)
	velocity = shown

func _floor_ahead() -> bool:
	var from := global_position + Vector3(facing * 0.3, 0.35, 0)
	from.z = 0.0
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.9, source.collision_mask)
	ray.exclude = [source.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _strike(v: Dictionary) -> void:
	var tip: Vector3 = poses.horn_end(false) if job == "charge" else global_position + Vector3(facing * 0.35, 0.45, 0)
	var grip: Vector3 = poses.horn_grip() if job == "charge" else global_position + Vector3(-facing * 0.2, 0.4, 0)
	source.brother_strike(self, Vector3(grip.x, grip.y, 0), Vector3(tip.x, tip.y, 0), float(v.radius), float(v.damage), float(v.push), float(v.lift), facing)
