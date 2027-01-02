extends RefCounted
# GottZ reads his watch, looks up and waves you off. Format: scripts/posed_taunt.gd.
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up (0-1)
const POCKET := Vector3(-0.49, -0.655, 0.195)   # the near hand never leaves his jacket
const DATA := {"duration": 2.8, "line": "Time's up.", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 1.15, 0.00, Vector3(0, 0, 0), Vector3(0.42, -0.86, 0.12), POCKET, 0.0, 0.0],
		[0.35, 0.80, 0.05, Vector3(0.40, 0.18, 0), Vector3(0.04, -0.24, 0.52), POCKET, 0.0, 0.0],
		[1.10, 0.80, 0.05, Vector3(0.44, 0.18, 0), Vector3(0.04, -0.22, 0.52), POCKET, 0.0, 0.0],
		[1.35, 0.72, -0.02, Vector3(-0.06, -0.12, 0.10), Vector3(0.30, -0.36, 0.50), POCKET, 0.0, 0.0],
		[1.58, 0.72, -0.03, Vector3(-0.08, -0.12, 0.14), Vector3(0.66, -0.04, 0.60), POCKET, 0.3, 0.0],
		[1.80, 0.72, -0.03, Vector3(-0.06, -0.12, 0.10), Vector3(0.48, -0.22, 0.56), POCKET, 0.0, 0.0],
		[2.02, 0.72, -0.03, Vector3(-0.08, -0.12, 0.14), Vector3(0.68, -0.04, 0.58), POCKET, 0.3, 0.0],
		[2.40, 0.95, 0.00, Vector3(0, 0, 0), Vector3(0.46, -0.72, 0.22), POCKET, 0.0, 0.0],
		[2.80, 1.15, 0.00, Vector3(0, 0, 0), Vector3(0.42, -0.86, 0.12), POCKET, 0.0, 0.0]]}
