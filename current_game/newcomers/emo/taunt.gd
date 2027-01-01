extends RefCounted
# Emo's taunt: the longest sigh in the world. The whole body is posed in poses.gd (TAUNT) and rig.gd; the shared
# taunt only shows the caption and the timing. Its hand targets are never used: fighter.gd writes his pose again
# after it, so the hands stay in the pockets. No spoken line, only the sound word.
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up
const HANG_L := Vector3(0.9, -1.0, 0.1)
const HANG_R := Vector3(-0.9, -1.0, 0.1)
const Z := Vector3.ZERO
const DATA := {"duration": 3.0, "line": "...meh.", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 0.79, 0.0, Z, HANG_L, HANG_R, 0.0, 0.0],
		[0.45, 0.22, 0.0, Z, HANG_L, HANG_R, 0.0, 0.0],
		[0.95, 0.22, 0.0, Z, HANG_L, HANG_R, 0.0, 0.0],
		[1.50, 0.27, 0.0, Z, HANG_L, HANG_R, 0.0, 0.0],
		[2.25, 0.32, 0.0, Z, HANG_L, HANG_R, 0.0, 0.0],
		[2.65, 0.47, 0.0, Z, HANG_L, HANG_R, 0.0, 0.0],
		[3.00, 0.79, 0.0, Z, HANG_L, HANG_R, 0.0, 0.0]]}
