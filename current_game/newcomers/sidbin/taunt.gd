extends RefCounted
# Sidbin pushes his glasses up his nose with one finger; the other hand stays in his coat pocket.
# He says nothing: he sees more than he speaks. Format: scripts/posed_taunt.gd.
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up (0-1)
const POCKET := Vector3(0.42, -0.80, 0.12)     # the far hand, in the coat pocket
const DATA := {"duration": 2.5, "line": "", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 1.10, 0.00, Vector3(0, 0, 0), Vector3(0.40, -0.82, 0.10), Vector3(-0.40, -0.82, 0.10), 0.0, 0.0],
		[0.40, 0.55, 0.02, Vector3(0.16, 0.10, 0), POCKET, Vector3(-0.14, 0.12, 0.46), 0.0, 0.0],
		[0.75, 0.50, 0.03, Vector3(0.24, 0.12, 0), POCKET, Vector3(-0.08, 0.23, 0.43), 0.0, 0.0],
		[1.05, 0.50, -0.02, Vector3(-0.06, 0.12, 0), POCKET, Vector3(-0.08, 0.31, 0.41), 0.0, 0.0],
		[1.70, 0.50, -0.02, Vector3(-0.08, 0.14, 0.07), POCKET, Vector3(-0.08, 0.31, 0.41), 0.0, 0.0],
		[2.10, 0.85, 0.00, Vector3(0, 0.05, 0), POCKET, Vector3(-0.38, -0.55, 0.25), 0.0, 0.0],
		[2.50, 1.10, 0.00, Vector3(0, 0, 0), Vector3(0.40, -0.82, 0.10), Vector3(-0.40, -0.82, 0.10), 0.0, 0.0]]}
