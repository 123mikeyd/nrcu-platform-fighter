extends RefCounted
# CoffeeBlender's taunt: two happy hops, then both claws waving for the student discount.
# The hops and the wiggle of the whole body are in poses.gd (TAUNT); the shared taunt moves the claws.
# time, body turn, lean, head (down, turn, tilt), left hand, right hand, how far each palm turns up
const LOW_L := Vector3(2.75, -0.15, 0.2)
const LOW_R := Vector3(-2.75, -0.15, 0.2)
const UP_L := Vector3(2.25, 0.95, 0.2)
const UP_R := Vector3(-2.25, 0.95, 0.2)
const Z := Vector3.ZERO
const DATA := {"duration": 2.8, "line": "Student discount?", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 0.09, 0.0, Z, Vector3(2.46, -0.73, 0.0), Vector3(-2.46, -0.73, 0.0), 0.0, 0.0],
		[0.28, 0.09, 0.0, Z, UP_L, UP_R, 0.0, 0.0],
		[0.84, 0.09, 0.0, Z, UP_L, UP_R, 0.0, 0.0],
		[1.10, 0.09, 0.0, Z, UP_L, LOW_R, 0.0, 0.0],
		[1.40, 0.09, 0.0, Z, LOW_L, UP_R, 0.0, 0.0],
		[1.70, 0.09, 0.0, Z, UP_L, LOW_R, 0.0, 0.0],
		[2.00, 0.09, 0.0, Z, LOW_L, UP_R, 0.0, 0.0],
		[2.30, 0.09, 0.0, Z, UP_L, UP_R, 0.0, 0.0],
		[2.50, 0.09, 0.0, Z, UP_L, UP_R, 0.0, 0.0],
		[2.80, 0.09, 0.0, Z, Vector3(2.46, -0.73, 0.0), Vector3(-2.46, -0.73, 0.0), 0.0, 0.0]]}
