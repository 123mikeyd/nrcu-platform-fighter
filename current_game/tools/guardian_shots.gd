extends "res://tests/test_quark_kit.gd"
# godot --path . --resolution 1280x720 --fixed-fps 60 -s res://tools/guardian_shots.gd -- <out folder> <tag> [scene ...] [@size=3.6] [@foe=teknium] [@view=front|quarter|side|top] [@zoom=Hand.R] [@fade=lo,hi] [@png]
# Stills of Mephisto's Shadow Guardian in a real match, both facings, one picture per listed tick of each move.
# Moves are driven through real key events. CompanionPalm, DuskCutter, DreamPalm, LowGleam and MoonArc are not on any
# button in the live game, so those are started with mephisto_moves.start_kit() (same call the fighter makes).
const SCENES := {
	"idle": {"gap": 2.6, "ticks": [40, 100]},
	"backhand": {"gap": 1.3, "keys": ["fwd", "F"], "ticks": [3, 6, 9, 11, 13, 16, 20, 25]},
	"backhand_far": {"gap": 4.0, "keys": ["fwd", "F"], "ticks": [10, 14, 20]},
	"waltz": {"gap": 1.2, "combo": 3, "ticks": [5, 8, 14, 19, 24, 29, 34, 40]},
	"uppercut": {"gap": 1.2, "keys": ["W", "F"], "ticks": [4, 7, 9, 11, 14, 18, 24]},
	"sweep": {"gap": 1.3, "keys": ["S", "F"], "ticks": [5, 8, 10, 12, 15, 20]},
	"grasp": {"gap": 1.9, "keys": ["S", "G"], "ticks": [6, 12, 18, 24, 28, 32, 38, 46, 54, 62, 70, 80, 90]},
	"grasp_whiff": {"gap": 5.0, "keys": ["S", "G"], "ticks": [10, 18, 24, 30, 36, 42, 50, 60]},
	"palm": {"gap": 1.5, "kit": "CompanionPalm", "ticks": [6, 12, 18, 22, 26, 30, 36, 44]},
	"dusk": {"gap": 1.4, "kit": "DuskCutter", "ticks": [10, 20, 28, 32, 36, 44, 60, 90, 120]},
	"dreampalm": {"gap": 1.4, "kit": "DreamPalm", "ticks": [10, 24, 28, 40, 80]},
	"lowgleam": {"gap": 1.4, "kit": "LowGleam", "ticks": [8, 14, 20, 30]},
	"moonarc": {"gap": 1.4, "kit": "MoonArc", "ticks": [20, 36, 40, 60]},
	"taunt": {"gap": 3.0, "keys": ["E"], "ticks": [10, 25, 40, 55, 70, 90, 110]},
	"walk": {"gap": 5.0, "hold": "fwd", "ticks": [8, 16, 24, 32]},
	"jump": {"gap": 5.0, "keys": ["SPACE"], "ticks": [6, 14, 22, 30, 40]},
	"crouch": {"gap": 3.0, "hold": "S", "ticks": [4, 8, 12, 20, 30]},
}
const KEYS := {"F": KEY_F, "G": KEY_G, "W": KEY_W, "S": KEY_S, "E": KEY_E, "SPACE": KEY_SPACE}
var cam: Camera3D
var png := false
func snap(path: String) -> void:
	cam.current = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if png: img.save_png(path + ".png")
	else: img.save_jpg(path + ".jpg", 0.93)
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]; var tag: String = args[1]
	var fade := PackedFloat64Array(); var zoom := ""
	var names := []; var size := 3.6; var foe := "teknium"; var level := ""; var view := "front"
	for a in args.slice(2):
		if a.begins_with("@size="): size = float(a.substr(6))
		elif a.begins_with("@foe="): foe = a.substr(5)
		elif a.begins_with("@level="): level = a.substr(7)
		elif a.begins_with("@view="): view = a.substr(6)
		elif a == "@png": png = true
		elif a.begins_with("@fade="): fade = a.substr(6).split_floats(",")
		elif a.begins_with("@zoom="): zoom = a.substr(6)
		else: names.append(a)
	if names.is_empty(): names = SCENES.keys()
	DirAccess.make_dir_recursive_absolute(out)
	for name in names:
		var sc: Dictionary = SCENES[name]
		for face in [1, -1]:
			await launch("mephisto", foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
			for f in arena.fighters:
				var tag3 = f.get_node_or_null("PlayerLabel")
				if tag3: tag3.hide()
			if not cam:
				cam = Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			await place(a, b, sc.gap, face); await ticks(40)
			a.position = Vector3(-face * sc.gap * 0.5, a.position.y, 0); b.position.x = face * sc.gap * 0.5
			a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO; a.facing = face; b.facing = -face
			await ticks(30)
			var comp = a.get_node("VisualRoot/MephistoVisual").companion
			if fade.size() == 2:
				for m in comp.body_materials: m.set_shader_parameter("fade_bottom", fade[0]); m.set_shader_parameter("fade_top", fade[1])
			var focus: Vector3 = a.global_position + Vector3(face * 0.75, size * 0.36, 0)
			cam.size = size
			if view == "front": cam.global_position = focus + Vector3(0, 0, 12)
			elif view == "quarter": cam.global_position = focus + Vector3(face * 7, 3.0, 10)
			elif view == "side": cam.global_position = focus + Vector3(face * 12, 1.0, 2.5)
			elif view == "top": cam.global_position = focus + Vector3(0, 10, 6)
			cam.look_at(focus)
			var last: int = sc.ticks[-1]
			var held := []
			if sc.has("keys"):
				for k in sc["keys"]: held.append(fwd(face) if k == "fwd" else KEYS[k])
			if sc.has("hold"): key(fwd(face) if sc.hold == "fwd" else KEYS[sc.hold], true)
			for i in range(0, last + 1):
				if i == 0:
					for k in held: key(k, true)
					if sc.has("kit"): a.mephisto_moves.start_kit(sc.kit, face)
				if i == 3:
					for k in held: key(k, false)
				if sc.has("combo") and i > 0 and i % 9 == 0 and i < 9 * sc.combo:
					key(KEY_F, true)
				if sc.has("combo") and i == 0: key(KEY_F, true)
				if sc.has("combo") and i % 9 == 2: key(KEY_F, false)
				await ticks(1)
				if zoom != "" and i in sc.ticks:
					var zp: Vector3 = comp.point(zoom)
					cam.global_position += Vector3(zp.x, zp.y, 0) - Vector3(focus.x, focus.y, 0); focus = Vector3(zp.x, zp.y, focus.z)
				if i in sc.ticks:
					await snap("%s/%s_%s_%s_t%03d" % [out, tag, name, "R" if face == 1 else "L", i])
			if sc.has("hold"): key(fwd(face) if sc.hold == "fwd" else KEYS[sc.hold], false)
			print("GUARDIAN_SHOT ", name, " face ", face, " move ", a.last_move, " foe dmg ", b.damage_percent)
			await ticks(20)
	quit()
