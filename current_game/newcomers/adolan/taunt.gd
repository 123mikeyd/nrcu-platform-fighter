extends RefCounted
# Adolan's taunt, the hypnotist: he turns his eye on the crowd and stirs the air in front of
# his spiral, which is turning fast by then. The horn stays planted beside him.
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up
const R := Vector3(-1.38, -0.27, 0.0)
const DATA := {"duration": 2.8, "line": "Look into my eye.", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 0.52, 0.00, Vector3(0, 0, 0), Vector3(0.90, -0.90, 0.10), R, 0.0, 0.0],
		[0.35, 0.10, 0.06, Vector3(0.04, 0, -0.20), Vector3(0.30, -0.20, 0.80), R, 0.0, 0.0],
		[0.70, 0.08, 0.08, Vector3(0.04, 0, 0.20), Vector3(-0.10, -0.52, 0.80), R, 0.0, 0.0],
		[1.05, 0.08, 0.08, Vector3(0.04, 0, -0.20), Vector3(0.30, -0.86, 0.72), R, 0.0, 0.0],
		[1.40, 0.08, 0.08, Vector3(0.04, 0, 0.20), Vector3(0.66, -0.52, 0.70), R, 0.0, 0.0],
		[1.75, 0.08, 0.08, Vector3(0.04, 0, -0.20), Vector3(0.30, -0.20, 0.80), R, 0.0, 0.0],
		[2.05, 0.06, 0.10, Vector3(0.06, 0, 0.0), Vector3(0.05, -0.50, 0.86), R, 0.0, 0.0],
		[2.45, 0.06, 0.16, Vector3(0.10, 0, 0.0), Vector3(0.05, -0.46, 0.90), R, 0.0, 0.0],
		[2.80, 0.52, 0.00, Vector3(0, 0, 0), Vector3(0.90, -0.90, 0.10), R, 0.0, 0.0]]}
