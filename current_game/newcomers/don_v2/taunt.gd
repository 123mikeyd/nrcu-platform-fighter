extends RefCounted
# He hunches, hits a double-biceps flex with his head thrown back, then points the lead paw at you.
# Format: scripts/posed_taunt.gd.
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up (0-1)
const DATA := {"duration": 2.7, "line": "WOOO! Who's next?", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 1.07, 0.00, Vector3(0, 0, 0), Vector3(0.40, -0.70, 0.30), Vector3(-0.40, -0.70, 0.30), 0.0, 0.0],
		[0.32, 0.55, 0.16, Vector3(0.12, 0, 0), Vector3(0.22, -0.42, 0.60), Vector3(-0.22, -0.42, 0.60), 0.0, 0.0],
		[0.62, 0.40, -0.10, Vector3(-0.24, 0, 0), Vector3(0.80, 0.42, 0.14), Vector3(-0.80, 0.42, 0.14), 0.0, 0.0],
		[1.00, 0.40, -0.12, Vector3(-0.28, 0.14, 0), Vector3(0.78, 0.50, 0.12), Vector3(-0.78, 0.50, 0.12), 0.0, 0.0],
		[1.40, 0.40, -0.12, Vector3(-0.28, -0.14, 0), Vector3(0.78, 0.46, 0.12), Vector3(-0.78, 0.46, 0.12), 0.0, 0.0],
		[1.70, 0.80, 0.06, Vector3(0.02, -0.20, 0), Vector3(0.28, 0.02, 0.92), Vector3(-0.46, -0.42, 0.40), 0.0, 0.0],
		[2.30, 0.80, 0.06, Vector3(0.02, -0.20, 0.06), Vector3(0.28, 0.04, 0.93), Vector3(-0.46, -0.42, 0.40), 0.0, 0.0],
		[2.70, 1.07, 0.00, Vector3(0, 0, 0), Vector3(0.40, -0.70, 0.30), Vector3(-0.40, -0.70, 0.30), 0.0, 0.0]]}
