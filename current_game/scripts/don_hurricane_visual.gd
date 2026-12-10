extends Node3D


static var data: Dictionary = {}
static var positions := PackedByteArray()
static var shared_mesh: ArrayMesh
static var position_texture: ImageTexture
static var normal_texture: ImageTexture
var animation_player: AnimationPlayer # No invented victory/locomotion Action.
var body: MeshInstance3D
var gathering: Sprite3D
var material: ShaderMaterial
var source_time := 0.0
var returning := 0.0
var was_casting := false
var manual_review := false
const ROOT := "res://assets/don_hurricane/"
static func bracket(time: float) -> Vector3:
    var frame := clampf(time * 30.0, 0.0, float(data.frames[-1]))
    var low := 0
    var high: int = data.frames.size() - 1
    while low + 1 < high:
        var middle: int = (low + high) / 2
        if float(data.frames[middle]) <= frame: low = middle
        else: high = middle
    var weight := inverse_lerp(float(data.frames[low]),float(data.frames[high]),frame)
    return Vector3(low,high,weight)
static func cached_position(id: int, sample: int) -> Vector3:
    var byte := (sample * 8192 + id) * 12
    return Vector3(positions.decode_float(byte),positions.decode_float(byte+4),positions.decode_float(byte+8))
static func sample_position(id: int, time: float) -> Vector3:
    var pair := bracket(time)
    return cached_position(id,int(pair.x)).lerp(cached_position(id,int(pair.y)),pair.z)
static func ensure_loaded() -> void:
    if shared_mesh != null: return
    data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "cast_mesh.json"))
    positions = FileAccess.get_file_as_bytes(ROOT + "cast_positions.bin")
    var normal_bytes := FileAccess.get_file_as_bytes(ROOT + "cast_normals.bin")
    position_texture = ImageTexture.create_from_image(Image.create_from_data(2048,data.frames.size()*4,false,Image.FORMAT_RGBF,positions))
    normal_texture = ImageTexture.create_from_image(Image.create_from_data(2048,data.frames.size()*4,false,Image.FORMAT_RGBH,normal_bytes))
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var uv := PackedVector2Array()
    var uv2 := PackedVector2Array()
    for i in data.original_vertex_ids.size():
        var id: int = data.original_vertex_ids[i]
        vertices.append(cached_position(id,0))
        normals.append(Vector3.UP)
        uv.append(Vector2(data.uv[i][0],data.uv[i][1]))
        uv2.append(Vector2(id,0))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TEX_UV] = uv
    arrays[Mesh.ARRAY_TEX_UV2] = uv2
    arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(data.indices)
    shared_mesh = ArrayMesh.new()
    shared_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)

    shared_mesh.custom_aabb = AABB(Vector3(-1.4,-0.1,-1.4),Vector3(2.8,2.4,2.8))
func _ready() -> void:
    scale = Vector3.ONE * 0.85
    ensure_loaded()
    body = MeshInstance3D.new()
    body.mesh = shared_mesh
    material = ShaderMaterial.new()
    material.shader = load("res://scripts/don_piedro_cache.gdshader")
    material.set_shader_parameter("pose_positions",position_texture)
    material.set_shader_parameter("pose_normals",normal_texture)
    material.set_shader_parameter("painted_albedo",load("res://assets/don_piedro/base_color.png"))
    material.set_shader_parameter("painted_pbr",load("res://assets/don_piedro/metallic_roughness.png"))
    body.material_override = material
    add_child(body)
    gathering = Sprite3D.new()
    gathering.name = "GatheredSuppliedFireball"
    gathering.texture = load("res://assets/don_piedro/fireball.png")
    gathering.pixel_size = 0.009
    gathering.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    gathering.shaded = false
    gathering.hide()
    add_child(gathering)
    seek_source(0)
func seek_source(time: float) -> void:
    source_time = clampf(time,0,float(data.duration))
    var pair := bracket(source_time)
    material.set_shader_parameter("frame_a",int(pair.x))
    material.set_shader_parameter("frame_b",int(pair.y))
    material.set_shader_parameter("fraction",pair.z)
