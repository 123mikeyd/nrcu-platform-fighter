extends "res://scripts/don_piedro_visual.gd"

const VICTORY_ROOT := "res://assets/don_piedro/victory_troca/"
const SEAM_SECONDS := 0.20
static var victory_positions: ImageTexture
static var victory_normals: ImageTexture
static var victory_meta: Dictionary
var victory_time := 0.0
var completed_loops := 0
var costume_id := "01" # Don currently has one approved native costume.
var palette := Color.WHITE # Identity metadata, never tint protected body/skin.
func _ready() -> void:
    super._ready()
    if victory_positions == null:
        victory_meta = JSON.parse_string(FileAccess.get_file_as_string(VICTORY_ROOT + "victory.json"))
        var count: int = victory_meta.frames.size()
        var pos := FileAccess.get_file_as_bytes(VICTORY_ROOT + "positions.bin")
        var norm := FileAccess.get_file_as_bytes(VICTORY_ROOT + "normals.bin")
        assert(pos.size() == count * 8192 * 12 and norm.size() == count * 8192 * 6)
        victory_positions = preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,count*4,false,Image.FORMAT_RGBF,pos))
        victory_normals = preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,count*4,false,Image.FORMAT_RGBH,norm))
    material.set_shader_parameter("warrior_positions",victory_positions)
    material.set_shader_parameter("warrior_normals",victory_normals)
    material.set_shader_parameter("warrior_last",victory_meta.frames.size()-1)
    material.set_shader_parameter("warrior_weight",1.0)
    material.set_shader_parameter("return_positions",victory_positions)
    material.set_shader_parameter("return_normals",victory_normals)
    material.set_shader_parameter("return_last",victory_meta.frames.size()-1)
    material.set_shader_parameter("return_frame",0.0)
    var low: Array = victory_meta.bounds_min
    var high: Array = victory_meta.bounds_max
    var origin := Vector3(low[0],low[1],low[2])
    body.custom_aabb = AABB(origin,Vector3(high[0],high[1],high[2])-origin).grow(0.02)
    _present_victory()
func _process(delta: float) -> void:
    var period: float = float(victory_meta.duration) + SEAM_SECONDS
    victory_time += delta
    if victory_time >= period:
        completed_loops += int(victory_time / period)
        victory_time = fposmod(victory_time,period)
    _present_victory()
func _present_victory() -> void:
    var duration: float = victory_meta.duration
    var source_frame: float = minf(victory_time,duration)*float(victory_meta.source_fps)
    var frames: Array = victory_meta.frames
    var low := 0
    var high: int = frames.size()-1
    while low+1 < high:
        var middle: int = (low+high)/2
        if float(frames[middle]) <= source_frame: low = middle
        else: high = middle
    var sample_index: float = float(low) + inverse_lerp(float(frames[low]),float(frames[high]),source_frame)
    material.set_shader_parameter("warrior_frame",sample_index)


    var seam: float = smoothstep(duration,duration+SEAM_SECONDS,victory_time)
    material.set_shader_parameter("return_weight",seam)
