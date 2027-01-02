extends RefCounted
# Textures are assigned only to instance-local materials. Suit level and colour are independent.
const SUIT := {
    "02": [Color("ff4936"), Color("ffbf60")],
    "03": [Color("15dca0"), Color("69ebff")],
    "04": [Color("ffce43"), Color("ff854f")],
}

static func dye(mat: BaseMaterial3D, key: String, look: String) -> void:
    if (look in SUIT or (key == "mephisto" and look == "01")) and mat.albedo_texture:
        mat.albedo_texture = load("res://assets/legacy_palettes/%s_%s.jpg" % [key, look])

static func dress(model: Node, key: String, look: String) -> void:
    if not look in SUIT and key != "mephisto": return
    for mesh in model.find_children("*", "MeshInstance3D", true, false):
        for i in mesh.mesh.get_surface_count():
            var mat = mesh.get_active_material(i)
            if mat is BaseMaterial3D:
                mat = mat.duplicate()
                dye(mat, key, look)
                mesh.set_surface_override_material(i, mat)

static func result(id: String, fighter) -> Dictionary:
    var entry := {"id": id, "color": fighter.body_color, "costume": fighter.costume_id}
    if id == "flownium" and "stage" in fighter: entry["suit_stage"] = fighter.stage
    return entry
