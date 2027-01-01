extends RefCounted
# He flexes, punches his own glove, then throws one fist up. Format: scripts/posed_taunt.gd.
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up (0-1)
const DATA := {"duration": 2.7, "line": "Such hero. Much punch. Wow.", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 1.10, 0.00, Vector3(0, 0, 0), Vector3(0.30, -0.30, 0.42), Vector3(-0.30, -0.30, 0.42), 0.0, 0.0],
		# such hero: both arms flexed
		[0.30, 0.55, -0.06, Vector3(-0.14, 0, 0), Vector3(0.62, 0.30, 0.10), Vector3(-0.62, 0.30, 0.10), 0.0, 0.0],
		[0.55, 0.55, -0.08, Vector3(-0.18, 0.2, 0.08), Vector3(0.56, 0.40, 0.08), Vector3(-0.56, 0.40, 0.08), 0.0, 0.0],
		[0.85, 0.55, -0.06, Vector3(-0.14, -0.2, -0.08), Vector3(0.62, 0.30, 0.10), Vector3(-0.62, 0.30, 0.10), 0.0, 0.0],
		# much punch: fist into glove, twice
		[1.10, 0.75, 0.08, Vector3(0.14, 0, 0), Vector3(0.34, -0.12, 0.50), Vector3(-0.34, -0.12, 0.50), 0.0, 0.0],
		[1.22, 0.75, 0.10, Vector3(0.16, 0, 0), Vector3(0.05, -0.12, 0.56), Vector3(-0.05, -0.12, 0.56), 0.0, 0.0],
		[1.38, 0.75, 0.08, Vector3(0.14, 0, 0), Vector3(0.30, -0.12, 0.50), Vector3(-0.30, -0.12, 0.50), 0.0, 0.0],
		[1.50, 0.75, 0.10, Vector3(0.16, 0, 0), Vector3(0.05, -0.12, 0.56), Vector3(-0.05, -0.12, 0.56), 0.0, 0.0],
		# wow: one fist to the sky
		[1.78, 0.60, -0.10, Vector3(-0.30, 0, 0), Vector3(0.40, -0.60, 0.20), Vector3(-0.22, 0.96, 0.12), 0.0, 0.0],
		[2.30, 0.60, -0.12, Vector3(-0.34, 0, 0.06), Vector3(0.40, -0.60, 0.20), Vector3(-0.22, 0.98, 0.12), 0.0, 0.0],
		[2.70, 1.10, 0.00, Vector3(0, 0, 0), Vector3(0.30, -0.30, 0.42), Vector3(-0.30, -0.30, 0.42), 0.0, 0.0]]}
