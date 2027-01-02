extends RefCounted
# SudoNightwing spins a record on his raised hand, then scratches it twice with the other. Format: scripts/posed_taunt.gd.
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up (0-1)
const DATA := {"duration": 2.9, "line": "Wicka-wicka.", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 1.12, 0.00, Vector3(0, 0, 0), Vector3(0.36, -0.82, 0.16), Vector3(-0.36, -0.82, 0.16), 0.0, 0.0],
		[0.40, 0.80, -0.03, Vector3(-0.10, -0.25, 0), Vector3(0.44, -0.62, 0.10), Vector3(-0.74, 0.50, 0.30), 0.0, 1.0],
		[1.10, 0.80, -0.03, Vector3(-0.12, -0.25, 0.06), Vector3(0.44, -0.62, 0.10), Vector3(-0.74, 0.52, 0.30), 0.0, 1.0],
		[1.35, 0.78, 0.00, Vector3(-0.08, -0.30, 0), Vector3(-0.40, 0.56, 0.44), Vector3(-0.74, 0.50, 0.30), 0.0, 1.0],
		[1.52, 0.78, 0.02, Vector3(-0.06, -0.30, 0), Vector3(-0.58, 0.60, 0.36), Vector3(-0.74, 0.50, 0.30), 0.0, 1.0],
		[1.69, 0.78, 0.00, Vector3(-0.08, -0.30, 0), Vector3(-0.38, 0.56, 0.46), Vector3(-0.74, 0.50, 0.30), 0.0, 1.0],
		[1.86, 0.78, 0.02, Vector3(-0.06, -0.30, 0), Vector3(-0.58, 0.60, 0.36), Vector3(-0.74, 0.50, 0.30), 0.0, 1.0],
		[2.05, 0.78, 0.00, Vector3(-0.08, -0.30, 0), Vector3(-0.38, 0.56, 0.46), Vector3(-0.74, 0.52, 0.30), 0.0, 1.0],
		[2.45, 0.90, 0.00, Vector3(0, -0.1, 0), Vector3(0.40, -0.70, 0.14), Vector3(-0.50, -0.30, 0.40), 0.0, 0.4],
		[2.90, 1.12, 0.00, Vector3(0, 0, 0), Vector3(0.36, -0.82, 0.16), Vector3(-0.36, -0.82, 0.16), 0.0, 0.0]]}
