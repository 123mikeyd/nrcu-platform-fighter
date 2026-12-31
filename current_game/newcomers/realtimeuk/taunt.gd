extends RefCounted
# He unclasps a hand, checks the time on his wrist, then looks up at you. Posed on Fleety's bone names (scripts/posed_taunt.gd).
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up (0-1)
const DATA := {"duration": 2.7, "line": "Quite finished?", "prefix": "", "spine": "Spine02", "head": "Head", "neck": "neck",
	"keys": [
		[0.00, 1.03, 0.00, Vector3(0, 0, 0), Vector3(0.10, -0.72, -0.40), Vector3(-0.10, -0.74, -0.40), 0.0, 0.0],
		[0.42, 0.72, 0.03, Vector3(0.36, 0.22, 0), Vector3(-0.06, -0.26, 0.52), Vector3(-0.10, -0.74, -0.40), 0.0, 0.0],
		[1.20, 0.72, 0.03, Vector3(0.38, 0.22, 0), Vector3(-0.06, -0.25, 0.52), Vector3(-0.10, -0.74, -0.40), 0.0, 0.0],
		[1.50, 0.62, -0.03, Vector3(-0.08, -0.12, 0.12), Vector3(0.02, -0.34, 0.48), Vector3(-0.10, -0.74, -0.40), 0.0, 0.0],
		[2.15, 0.62, -0.03, Vector3(-0.08, -0.12, 0.12), Vector3(0.02, -0.34, 0.48), Vector3(-0.10, -0.74, -0.40), 0.0, 0.0],
		[2.70, 1.03, 0.00, Vector3(0, 0, 0), Vector3(0.10, -0.72, -0.40), Vector3(-0.10, -0.74, -0.40), 0.0, 0.0]]}
