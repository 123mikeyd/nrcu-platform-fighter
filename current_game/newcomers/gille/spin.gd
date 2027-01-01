extends Node3D
# The clipboard turning over in flight.
var rate := 0.0
func _process(delta: float) -> void:
	rotation.z += rate * delta
