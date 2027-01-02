extends RefCounted
# Gille's taunt: he looks down at the ticket in his hand, taps it twice, then looks up with an open palm.
# Format: scripts/posed_taunt.gd.
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up (0-1)
const DATA := {"duration": 2.8, "line": "Any update on this?", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 1.10, 0.00, Vector3(0, 0, 0), Vector3(0.8, -0.88, 0.28), Vector3(-0.4, -0.24, 0.6), 0.0, 0.0],
		[0.35, 0.70, 0.06, Vector3(0.34, 0, 0), Vector3(0.6, -0.5, 0.62), Vector3(-0.53, -0.48, 0.87), 0.0, 1.0],
		[0.70, 0.70, 0.07, Vector3(0.38, 0, 0), Vector3(0.39, -0.19, 0.91), Vector3(-0.53, -0.46, 0.87), 0.0, 1.0],
		[0.85, 0.70, 0.07, Vector3(0.38, 0, 0), Vector3(0.39, -0.31, 0.89), Vector3(-0.53, -0.48, 0.87), 0.0, 1.0],
		[1.00, 0.70, 0.07, Vector3(0.38, 0, 0), Vector3(0.39, -0.19, 0.91), Vector3(-0.53, -0.46, 0.87), 0.0, 1.0],
		[1.15, 0.70, 0.07, Vector3(0.38, 0, 0), Vector3(0.39, -0.31, 0.89), Vector3(-0.53, -0.48, 0.87), 0.0, 1.0],
		[1.55, 0.55, -0.05, Vector3(-0.12, -0.3, 0.1), Vector3(0.66, -0.28, 0.62), Vector3(-0.53, -0.48, 0.87), 1.0, 1.0],
		[2.30, 0.55, -0.06, Vector3(-0.14, -0.3, 0.12), Vector3(0.68, -0.24, 0.62), Vector3(-0.53, -0.48, 0.87), 1.0, 1.0],
		[2.80, 1.10, 0.00, Vector3(0, 0, 0), Vector3(0.8, -0.88, 0.28), Vector3(-0.4, -0.24, 0.6), 0.0, 0.0]]}
