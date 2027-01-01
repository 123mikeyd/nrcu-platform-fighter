extends RefCounted
# Both stubby arms up, wings wide, face tentacles flared, a tiny proud roar. Format: scripts/posed_taunt.gd.
# The wings, feelers and tail are posed by rig.gd while the taunt runs.
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up (0-1)
const DATA := {"duration": 2.3, "line": "rawr.", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 1.02, 0.00, Vector3(0, 0, 0), Vector3(0.75, -0.80, 0.20), Vector3(-0.75, -0.80, 0.20), 0.0, 0.0],
		[0.25, 0.80, 0.14, Vector3(0.20, 0, 0), Vector3(0.60, -0.60, 0.45), Vector3(-0.60, -0.60, 0.45), 0.0, 0.0],
		[0.50, 0.62, -0.16, Vector3(-0.32, 0, 0), Vector3(0.80, 0.82, 0.10), Vector3(-0.80, 0.82, 0.10), 0.0, 0.0],
		[0.80, 0.62, -0.18, Vector3(-0.36, 0.10, 0.06), Vector3(0.82, 0.86, 0.10), Vector3(-0.78, 0.80, 0.10), 0.0, 0.0],
		[1.10, 0.62, -0.18, Vector3(-0.36, -0.10, -0.06), Vector3(0.78, 0.80, 0.10), Vector3(-0.82, 0.86, 0.10), 0.0, 0.0],
		[1.40, 0.62, -0.18, Vector3(-0.36, 0.10, 0.06), Vector3(0.82, 0.86, 0.10), Vector3(-0.78, 0.80, 0.10), 0.0, 0.0],
		[1.75, 0.62, -0.16, Vector3(-0.32, 0, 0), Vector3(0.80, 0.82, 0.10), Vector3(-0.80, 0.82, 0.10), 0.0, 0.0],
		[2.30, 1.02, 0.00, Vector3(0, 0, 0), Vector3(0.75, -0.80, 0.20), Vector3(-0.75, -0.80, 0.20), 0.0, 0.0]]}
