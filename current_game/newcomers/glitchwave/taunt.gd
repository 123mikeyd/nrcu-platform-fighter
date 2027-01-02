extends RefCounted
# Glitchwave's taunt: pulls his hood down over his eyes, then levels the knife at them.
# Format: see scripts/posed_taunt.gd.
const DATA := {"duration": 2.4, "line": "You're a frame behind.", "prefix": "mixamorig_", "spine": "Spine", "head": "Head", "neck": "Neck",
	"keys": [
		[0.00, 1.10, 0.00, Vector3(0, 0, 0), Vector3(0.35, -0.70, 0.35), Vector3(-0.35, -0.70, 0.35), 0.0, 0.0],
		[0.35, 0.70, 0.05, Vector3(0.30, 0, 0), Vector3(0.10, 0.50, 0.30), Vector3(-0.42, -0.72, 0.22), 0.0, 0.0],
		[0.95, 0.70, 0.07, Vector3(0.38, 0, 0), Vector3(0.10, 0.47, 0.30), Vector3(-0.42, -0.72, 0.22), 0.0, 0.0],
		[1.25, 0.85, 0.00, Vector3(0.10, -0.20, 0), Vector3(0.10, 0.47, 0.30), Vector3(-0.20, 0.02, 0.97), 0.0, 0.0],
		[1.95, 0.85, -0.02, Vector3(0.06, -0.25, 0.05), Vector3(0.10, 0.47, 0.30), Vector3(-0.20, 0.03, 0.98), 0.0, 0.0],
		[2.40, 1.10, 0.00, Vector3(0, 0, 0), Vector3(0.35, -0.70, 0.35), Vector3(-0.35, -0.70, 0.35), 0.0, 0.0]]}
