extends Node3D
# Real flame for the Flame Uppercut. Every tick his fist throws off a few licks of fire: each one
# is left where it was lit, climbs, thins out and cools from yellow through orange to red. He rises
# faster than they do, so the whole climb is left burning under him. Looks only; it hits nobody.
const COUNT := 84
var licks: Array = []      # [node, material, age, life, from, to, size]
var next := 0
var lit := 0
var live := 0

func _init() -> void:
	name = "DogeFlame"
	top_level = true
	var ball := SphereMesh.new()
	ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 10; ball.rings = 5
	for i in COUNT:
		var node := MeshInstance3D.new()
		node.mesh = ball
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if i % 4 == 3: mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD      # one in four is a bright core
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		licks.append([node, mat, 0.0, 0.0, Vector3.ZERO, Vector3.ZERO, 0.0])
	visible = false

static func _noise(n: int, salt: float) -> float:
	return fposmod(sin(float(n) * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

# Called every tick while he burns. `at` is the fist; `how_big` is 1 for the plain uppercut.
func burn(at: Vector3, how_big: float) -> void:
	global_transform = Transform3D.IDENTITY
	for k in (5 if how_big > 1.2 else 4):
		lit += 1
		var lick: Array = licks[next]
		next = (next + 1) % COUNT
		var a := _noise(lit, 1.0); var b := _noise(lit, 2.0); var c := _noise(lit, 3.0)
		var from := at + Vector3((a - 0.5) * 0.34, (b - 0.75) * 0.60, 0.0) * how_big + Vector3(0, 0, 0.24 + 0.10 * c)
		lick[2] = 0.0
		lick[3] = 0.20 + 0.18 * c
		lick[4] = from
		lick[5] = from + Vector3((a - 0.5) * 0.30, 0.55 + 0.75 * b, 0.0) * how_big
		lick[6] = (0.09 + 0.10 * a) * how_big
		lick[0].visible = true
	visible = true

func out() -> void:
	for lick in licks: lick[0].visible = false
	live = 0
	visible = false

func _process(dt: float) -> void:
	if not visible: return
	live = 0
	for lick in licks:
		var node: MeshInstance3D = lick[0]
		if not node.visible: continue
		lick[2] += dt
		var k: float = lick[2] / lick[3]
		if k >= 1.0:
			node.visible = false
			continue
		live += 1
		var s: float = lick[6] * (1.0 - 0.55 * k)
		node.global_position = (lick[4] as Vector3).lerp(lick[5], 1.0 - pow(1.0 - k, 1.6))
		node.scale = Vector3(s, s * (1.5 + 1.2 * k), s)      # it stretches into a tongue as it climbs
		(lick[1] as StandardMaterial3D).albedo_color = Color(1.0, lerpf(0.86, 0.10, k), lerpf(0.30, 0.02, k), 0.92 * (1.0 - k * k))
	if live == 0: visible = false
