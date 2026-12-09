extends "res://scripts/don_new_basics.gd"

const FLASH_FIRE := 144.0/30.0
const FLASH_END := 162.0/30.0
const FLASH_FINISH := 192.0/30.0
var flash_fx


func start(aim:Vector2,air:bool):
    if not air and absf(aim.x)>.1 and absf(aim.y)<=.1:
        if not active and eligible() and actor.attack_cooldown<=0 and actor.landing_lag<=0:
            actor.facing=signf(aim.x)
        super.start(Vector2.ZERO,false)
        return
    super.start(aim,air)


const SWEEP_RATE := 1.8
func recovery_duration(key:String,duration:float)->float:
    return super.recovery_duration(key,duration)/SWEEP_RATE if key=="down" else super.recovery_duration(key,duration)
func advance_source(key:String,time:float,delta:float)->float:
    return super.advance_source(key,time,delta*SWEEP_RATE if key=="down" else delta)

const FLASH_ANGLE := PI/6.0
func beam_direction()->Vector3:
    if beam_air:return Vector3(direction*cos(FLASH_ANGLE),-sin(FLASH_ANGLE),0)
    return super.beam_direction()
func beam_path_point(distance:float)->Vector3:
    if beam_air:return beam_anchor+beam_direction()*clampf(distance,0,beam_path_length())
    return super.beam_path_point(distance)
func clip(key:String)->Dictionary:
    if key!="final_flash":return super.clip(key)
    if not clips.has(key):
        var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+key+"/meta.json"))
        d.bytes=FileAccess.get_file_as_bytes(ROOT+key+"/positions.bin")
        d.positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBF,d.bytes))
        d.normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(ROOT+key+"/normals.bin")))
        d.ids=d.contact_vertex_ids
        clips[key]=d
    return clips[key]
func start_beam():
    super.start_beam()
    if not active or move!="beam":return
    if not beam_air:
        actor.last_move="GROUND BEAM (INTERIM CAST)"
        return
    air_pose_key="final_flash"
    if flash_fx==null:
        flash_fx=preload("res://scripts/don_final_flash_fx.gd").new()
        actor._visual_root.get_node("DonPiedroVisual").add_child(flash_fx)
    actor.attack_cooldown=FLASH_FINISH
    actor.last_move="FINAL FLASH"
func smooth_air()->bool:return beam_air
func beam_pose_time()->float:
    return elapsed if beam_air else super.beam_pose_time()
func beam_origin(view,d:Dictionary)->Vector3:
    if beam_air and flash_fx:return view.to_global(flash_fx.origin_at(elapsed))
    return super.beam_origin(view,d)
func after_tick(delta:float):
    if not active or move!="beam" or not beam_air:super.after_tick(delta);return
    guard()
    if not active:return
    var view=actor._visual_root.get_node("DonPiedroVisual")
    actor._visual_root.scale=Vector3.ONE;view.rotation.y=0 if direction>0 else PI
    elapsed=minf(FLASH_FINISH,elapsed+delta)
    if elapsed>=FLASH_FIRE-.000001 and not beam_fired:beam_fired=true;beam_fire_count+=1
    if elapsed>=FLASH_FIRE-.000001 and elapsed<FLASH_END-.000001:

        super.beam_tick(BEAM_START+maxf(.00001,elapsed-FLASH_FIRE),view,clip("final_flash"))
        flash_fx.beam_length=beam_anchor.distance_to(beam_tip) if beam_points.size()>1 else .001
    elif elapsed>=FLASH_END:
        if beam_fx:beam_fx.stop()
        if beam_turn_fx:beam_turn_fx.stop()
    if beam_fx:beam_fx.hide()
    if beam_turn_fx:beam_turn_fx.hide()
    actor.attack_cooldown=FLASH_FINISH-elapsed
    if elapsed>=FLASH_FINISH:finish_naturally()
func present(delta:float,view)->bool:
    var result:bool=super.present(delta,view)
    if flash_fx:
        if active and move=="beam" and beam_air:flash_fx.display(elapsed)
        else:flash_fx.stop()
    return result
func cancel():
    if flash_fx:flash_fx.stop()
    super.cancel()
func finish_naturally():
    if flash_fx:flash_fx.stop()
    super.finish_naturally()
