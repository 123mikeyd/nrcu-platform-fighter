extends RefCounted
# Tinuviel's taunt: a slow curtsey, then she lifts her star to the sky. See scripts/posed_taunt.gd.
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, palm up left, palm up right
const DATA := {"duration": 2.8, "line": "Even the dark will sleep.", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 1.07, 0.00, Vector3(0, 0, 0), Vector3(0.40, -0.80, 0.20), Vector3(-0.30, -0.25, 0.70), 0.0, 1.0],
		[0.40, 0.70, 0.16, Vector3(0.30, 0, 0.06), Vector3(0.62, -0.62, 0.10), Vector3(-0.22, -0.10, 0.50), 0.0, 1.0],
		[0.90, 0.70, 0.20, Vector3(0.36, 0, 0.06), Vector3(0.66, -0.58, 0.10), Vector3(-0.22, -0.08, 0.50), 0.0, 1.0],
		[1.35, 0.62, 0.00, Vector3(-0.10, 0.10, 0), Vector3(0.50, -0.70, 0.20), Vector3(-0.26, 0.40, 0.66), 0.0, 1.0],
		[1.75, 0.60, -0.08, Vector3(-0.34, 0.16, -0.06), Vector3(0.44, -0.74, 0.16), Vector3(-0.22, 0.88, 0.34), 0.0, 1.0],
		[2.35, 0.60, -0.08, Vector3(-0.36, 0.16, -0.06), Vector3(0.44, -0.74, 0.16), Vector3(-0.20, 0.90, 0.32), 0.0, 1.0],
		[2.80, 1.07, 0.00, Vector3(0, 0, 0), Vector3(0.40, -0.80, 0.20), Vector3(-0.30, -0.25, 0.70), 0.0, 1.0]]}
