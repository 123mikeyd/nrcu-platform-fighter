extends Node3D
# The thrown record: it spins flat like a frisbee, tipped toward the camera so its face shows from the side.
var plate: Node3D
var way := 1.0

func _ready() -> void:
	rotation = Vector3(0.95, 0, 0)

func _process(delta: float) -> void:
	if plate: plate.rotate_object_local(Vector3.UP, -delta * 34.0 * way)
