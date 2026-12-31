extends SceneTree
# godot --path . -s res://newcomers/rig_check.gd -- <absolute model.glb> <absolute out.png>
# Loads a GLB directly (no import, no roster entry), drives it with the real pose code and
# writes a contact sheet: rest, idle, then every reference move, in front and side views.
class Stub extends Node3D:
	var velocity := Vector3.ZERO
	var crouch_held := false
	var move_name := ""
	var landing_lag := 0.0
	var hitstun := 0.0
	var frame_clock := 0.0
	var facing := 1.0
	var model: Node3D
	var skeleton: Skeleton3D
	func is_grounded() -> bool: return true

func _initialize() -> void: call_deferred("run")
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new(); var state := GLTFState.new()
	if doc.append_from_file(args[0], state) != OK: print("RIG_CHECK_FAIL cannot load"); quit(1); return
	var a := Stub.new(); root.add_child(a)
	a.model = doc.generate_scene(state); a.add_child(a.model)
	a.skeleton = a.model.find_children("*", "Skeleton3D", true, false)[0]
	var bad := 0
	for n in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]:
		if a.skeleton.find_bone("mixamorig_" + n) < 0: bad += 1; print("MISSING BONE ", n)
	if bad: print("RIG_CHECK_FAIL"); quit(1); return
	var box := AABB()
	for m in a.model.find_children("*", "MeshInstance3D", true, false): box = box.merge(m.global_transform * m.get_aabb())
	var poses = load("res://newcomers/rig_poses.gd").new(); poses.setup(a)
	poses.moves = load("res://newcomers/nous_girl/poses.gd").moves()
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-40, -30, 0); root.add_child(light)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.55, 0.58, 0.64)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.current = true
	var tall := maxf(box.size.y, box.size.x); cam.size = tall * 1.45
	var shots := [["REST", 0.0], ["", 0.0]]
	for n in poses.moves:
		var keys: Array = poses.moves[n]
		shots.append([n, float(keys[mini(2, keys.size() - 2)][0]) + 0.02])
	var cell := 260; var cols := 10
	var sheet := Image.create(cols * cell, ceili(shots.size() * 2 / float(cols)) * cell, false, Image.FORMAT_RGB8)
	for i in shots.size():
		a.skeleton.reset_bone_poses(); a.model.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
		if shots[i][0] != "REST": poses.apply(0.0, shots[i][0], shots[i][1])
		for v in 2:
			cam.global_position = Vector3(0, tall * 0.55, 9) if v == 0 else Vector3(9, tall * 0.55, 0)
			cam.look_at(Vector3(0, tall * 0.55, 0))
			await process_frame; await process_frame
			var img := root.get_texture().get_image(); var s := mini(img.get_height(), img.get_width())
			img = img.get_region(Rect2i((img.get_width() - s) / 2, (img.get_height() - s) / 2, s, s)); img.resize(cell, cell); img.convert(Image.FORMAT_RGB8)
			var k := i * 2 + v
			sheet.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i((k % cols) * cell, (k / cols) * cell))
	sheet.save_png(args[1])
	print("RIG_CHECK_OK bones=", a.skeleton.get_bone_count(), " size=", box.size, " cells(side view, front view)=", shots.map(func(x): return x[0]))
	quit()
