extends "res://scripts/projectile.gd"
# Keep the ordinary ray, shields, counters and projectile ownership rules.
const GOLD := Color("ffca56")
const PAPER := Color("fff7cb")
const INK := Color("391342")
const RUBY := Color("fc2961")
var card: Node3D
var ribbon: Node3D
var age := 0.0
var rise := 0.0

static func tile(parent: Node3D, size: Vector3, at: Vector3, tint: Color, angle := 0.0) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    part.mesh = box
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = tint
    part.material_override = mat
    part.position = at
    part.rotation.z = angle
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(part)
    return part

static func face(parent: Node3D, title: String) -> Node3D:
    var sheet := Node3D.new()
    sheet.name = title
    parent.add_child(sheet)
    tile(sheet,Vector3(.48,.66,.038),Vector3.ZERO,INK)
    tile(sheet,Vector3(.44,.62,.04),Vector3(0,0,.008),GOLD)
    tile(sheet,Vector3(.39,.57,.04),Vector3(0,0,.016),PAPER)
    tile(sheet,Vector3(.18,.18,.012),Vector3(0,0,.046),RUBY,PI/4)
    for flip in [-1,1]:
        tile(sheet,Vector3(.065,.065,.012),Vector3(-.12*flip,.20*flip,.046),INK,PI/4)
    return sheet

func _ready() -> void:
    super._ready()
    _visual.hide()
    card = face(self,"CourtCard")
    ribbon = Node3D.new()
    add_child(ribbon)
    for i in 5:
        var d := .093 - i*.014
        tile(ribbon,Vector3(d,d,.02),Vector3(-.40-i*.145,.06*sin(i*2.0),0), GOLD if i%2==0 else RUBY,PI/4)

func _travel_step(delta: float) -> Vector3:
    # Drop from the throwing hand to torso height, then travel level.
    if age == 0.0: rise = clampf(global_position.y - source.global_position.y - .97, -.45, .65)
    var before := smoothstep(0,.125,age)
    age += delta
    card.rotation.z -= direction * delta * 13.0
    ribbon.scale.x = direction * smoothstep(0,.065,age)
    return super._travel_step(delta) + Vector3.DOWN * rise * (smoothstep(0,.125,age)-before)

func reflect(new_source: Node3D, new_color: Color) -> void:
    super.reflect(new_source,new_color)
    card.get_child(3).material_override.albedo_color = new_color
