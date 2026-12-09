extends "res://scripts/doge_counter.gd"


const ROOT := "res://assets/don_piedro/counter/"
static var pose_positions: ImageTexture
static var pose_normals: ImageTexture
static var sample_count := 0
var return_time := 0.0
var return_sample := 0.0
var last_sample := 48.0
func _ready():
    actor = get_parent()
    if pose_positions == null:
        var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"meta.json"))
        sample_count = meta.frames.size()
        var p := FileAccess.get_file_as_bytes(ROOT+"positions.bin")
        var n := FileAccess.get_file_as_bytes(ROOT+"normals.bin")
        assert(p.size()==sample_count*8192*12 and n.size()==sample_count*8192*6)
        pose_positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,sample_count*4,false,Image.FORMAT_RGBF,p))
        pose_normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,sample_count*4,false,Image.FORMAT_RGBH,n))
func eligible() -> bool:
    return actor.don_selected_kit.eligible() and actor.is_grounded() and actor.velocity.y<=.01 and actor._drop_time<=0 and not actor.don_selected_kit.active and not actor.shielding
func start():
    if not eligible() or actor.attack_cooldown>0 or actor.landing_lag>0:return
    return_time=0
    actor.don_selected_kit.return_key=""
    actor.don_selected_kit.crouch_weight=0
    super.start()
    if phase!="idle":actor.last_move="COUNTER STANCE"
func active() -> bool:
    return eligible() and super.active()
func cancel():
    super.cancel()
    return_time=0
func tick(delta:float):
    if phase!="idle" and not eligible():cancel();return
    var ending:bool=phase!="idle" and elapsed+delta >= (WHIFF_END if phase=="stance" else HOOK_TOTAL)
    var final_sample:float=48.0 if phase=="stance" else 176.4
    super.tick(delta)
    if ending and phase=="idle":
        return_sample=final_sample
        return_time=.18
func present():

    pass
func present_native(view) -> bool:
    if phase=="idle":return false
    var f:float=12.0
    if phase=="stance":
        if elapsed<ACTIVE_START:f=12.0+elapsed*30.0
        elif elapsed<ACTIVE_END:f=15.6
        else:f=lerpf(15.6,12.0,clampf((elapsed-ACTIVE_END)/(WHIFF_END-ACTIVE_END),0,1))
    else:f=24.6+minf(elapsed,HOOK_TOTAL)*30.0
    last_sample=f*4.0
    view.material.set_shader_parameter("warrior_positions",pose_positions)
    view.material.set_shader_parameter("warrior_normals",pose_normals)
    view.material.set_shader_parameter("warrior_last",sample_count-1)
    view.material.set_shader_parameter("warrior_frame",last_sample)
    view.material.set_shader_parameter("warrior_weight",1.0)
    view.material.set_shader_parameter("walk_weight",0.0)
    view.material.set_shader_parameter("jump_weight",0.0)
    view.gathering.hide()
    return true
func present_return(delta:float,view):
    if return_time<=0:return
    if not eligible() or actor.don_selected_kit.active:return_time=0;return
    view.material.set_shader_parameter("return_positions",pose_positions)
    view.material.set_shader_parameter("return_normals",pose_normals)
    view.material.set_shader_parameter("return_frame",return_sample)
    view.material.set_shader_parameter("return_last",sample_count-1)
    view.material.set_shader_parameter("return_weight",return_time/.18)
    return_time=maxf(0,return_time-delta)
