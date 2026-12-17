extends Node3D
## Presentation only. Neither the tether nor the muzzle light is a damage volume.
var trail: MeshInstance3D
var contact: MeshInstance3D

func part(id: String, geometry: Mesh, tint: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = geometry
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = tint
	node.material_override = mat
	add_child(node)
	return node

func _init(id: String, radius: float, length := 0.0):
	name = id
	hide()
	var line := CylinderMesh.new()
	line.height = 1.0
	line.bottom_radius = .06
	line.top_radius = .105
	line.radial_segments = 10
	trail = part("Trail",line,Color(.62,1,1,.95))
	if length > 0:
		var jet := CylinderMesh.new()
		jet.height = length
		jet.top_radius = radius
		jet.bottom_radius = radius
		contact = part("Contact",jet,Color(.04,.76,1,.85))
	else:
		var pulse := SphereMesh.new()
		pulse.radius = radius
		pulse.height = radius * 2
		pulse.radial_segments = 24
		pulse.rings = 12
		contact = part("Contact",pulse,Color(.04,.78,1,.8))

func place(hand: Vector3, target: Transform3D):
	show()
	contact.global_transform = target
	var span := target.origin - hand
	trail.visible = span.length() > .0001
	if trail.visible:
		var axis := Basis(Quaternion(Vector3.UP,span.normalized()))
		axis.y = span
		trail.global_transform = Transform3D(axis,hand + span * .5)
