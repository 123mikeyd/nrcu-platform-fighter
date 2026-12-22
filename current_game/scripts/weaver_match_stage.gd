extends Node3D

var art
var fighters: Array=[]
var decks: Array=[]
var nets: Array=[]
var side_decks: Array=[]
var configured=false
var freeze_stage=false
var phase="ready"
var elapsed=0.0
var gap=0.0
var backdrop_open=0.0

var arena
var saved_camera: Camera3D
var saved_world: WorldEnvironment
var saved_environment: Environment
var saved_lights: Array=[]
var saved_main_layer=1
var fighter_settings: Array=[]
var bound_ids: Array=[]
var was_live=false


var stock_snapshot: Dictionary={}
var stock_callbacks: Dictionary={}
var loss_count=0
var completed_loss=0
var active_loss=0
var loss_queue: Array[int]=[]
var gesture_time=0.0

var progression_enabled=true
var side_fall: Array[float]=[0.0,0.0]

const STONE_START=[0.0,4.6,13.0,29.0,38.5,44.0,54.5,58.0]
const STONE_END=[0.0,12.8,27.8,38.8,44.0,53.8,58.0,80.0]
var stone_time=0.0

func _create_art():
    return load("res://scripts/weaver_backdrop_art.gd").new()

func _stock_state_changed(p):
    if not is_instance_valid(p): return
    var id=p.get_instance_id()
    var before: int=stock_snapshot.get(id,p.stocks)
    stock_snapshot[id]=p.stocks
    if not progression_enabled or not arena.match_active() or arena.ready_remaining>0: return
    for n in maxi(0,before-p.stocks):
        if loss_count>=7: break
        loss_count+=1
        loss_queue.append(loss_count)

func _disconnect_stocks():
    for p in fighters:
        if not is_instance_valid(p): continue
        var cb=stock_callbacks.get(p.get_instance_id())
        if cb!=null and p.state_changed.is_connected(cb): p.state_changed.disconnect(cb)
    stock_callbacks.clear(); stock_snapshot.clear()

func _finish_gesture():
    completed_loss=active_loss; active_loss=0; gesture_time=0

func _advance_progression(delta):
    for i in 2:
        if side_fall[i]>0: side_fall[i]+=delta
    if active_loss==0 and not loss_queue.is_empty():
        active_loss=loss_queue.pop_front(); gesture_time=0
        stone_time=STONE_START[active_loss]
        if active_loss==5: phase="warning"
    if active_loss!=0:
        gesture_time+=delta
        stone_time=minf(STONE_START[active_loss]+gesture_time,STONE_END[active_loss])
        if active_loss in [4,6]:
            var i=0 if active_loss==4 else 1
            var release=40.2 if i==0 else 56.2
            if side_fall[i]==0 and stone_time>=release:
                side_fall[i]=maxf(0.000001,stone_time-release)
        if active_loss==5:
            backdrop_open=2.35*art.heavy(45.6,49.8,stone_time)
            phase="warning" if stone_time<45.6 else ("opening" if backdrop_open<2.35 else "open")
            elapsed=gesture_time
        art.stock_gesture=active_loss
        art.stock_gesture_time=gesture_time
        if stone_time>=STONE_END[active_loss]: _finish_gesture()

    sync_surfaces()

func sync_surfaces():
    if not configured: return
    art.side_fall=side_fall.duplicate()
    art.motion_time=stone_time
    art.motion_loss=maxi(active_loss,completed_loss)
    art.backdrop_open=backdrop_open
    art.update_scene(0)
    for i in 2:
        side_decks[i].position=art.movers[i].position-Vector3(0,0.1,0)
        side_decks[i].set_meta("top_y",art.movers[i].position.y)
    for i in 2:

        side_decks[i].collision_layer=0 if side_fall[i]>0 else 2
        side_decks[i].get_child(0).disabled=side_fall[i]>0
        if side_fall[i]>0:
            side_decks[i].remove_from_group("pass_through_platforms")
        elif not side_decks[i].is_in_group("pass_through_platforms"):
            side_decks[i].add_to_group("pass_through_platforms")

# Follow camera (2026-12-14, Mike). This stage keeps its flat, straight-on view: the art is built for it. Following is
# done inside that view: the picture tightens on the fighters and slides with them, and never shows more than the
# full fixed view did, so no gap in the scenery can come into frame.
const CAM_HOME := Vector3(0,8,38)
const CAM_LOOK := Vector3(0,2.8,0)
const CAM_FULL := 20.0      # the old fixed view (height in metres)
const CAM_TIGHT := 12.5     # closest
var cam_size := CAM_FULL
var cam_centre := Vector2.ZERO   # offset of the view centre from the home view

func _process(delta):
    if not is_instance_valid(arena) or not configured or not is_instance_valid(art) or get_tree().paused: return
    var bounds := preload("res://scripts/stage_bounds.gd")
    var low := Vector2(INF,INF); var high := Vector2(-INF,-INF); var seen := 0
    for f in arena.fighters:
        if not is_instance_valid(f) or f.stocks<=0 or not f.is_visible_in_tree() or f.has_meta("ssb_ko"): continue
        var p: Vector3=f.global_position
        if not p.is_finite() or bounds.out(p): continue
        low=low.min(Vector2(p.x-2.6,p.y-2.6)); high=high.max(Vector2(p.x+2.6,p.y+4.0)); seen+=1   # extra room below for the name row
    var aspect: float=get_viewport().get_visible_rect().size.aspect()
    var want_size := CAM_FULL; var want := Vector2.ZERO
    if seen>0:
        want_size=clampf(maxf(high.y-low.y,(high.x-low.x)/aspect),CAM_TIGHT,CAM_FULL)
        var room := (CAM_FULL-want_size)*0.5      # how far the tighter view can slide inside the full one
        want=((low+high)*0.5-Vector2(CAM_LOOK.x,CAM_LOOK.y)).clamp(Vector2(-room*aspect,-room),Vector2(room*aspect,room))
    # out quickly so nobody is lost, in gently; the slide is unhurried
    cam_size=lerpf(cam_size,want_size,1.0-exp(-delta*(9.0 if want_size>cam_size else 2.2)))
    var room_now := (CAM_FULL-cam_size)*0.5
    cam_centre=cam_centre.lerp(want,1.0-exp(-delta*3.0)).clamp(Vector2(-room_now*aspect,-room_now),Vector2(room_now*aspect,room_now))
    var cam: Camera3D=art.camera
    cam.size=cam_size*bounds.push_factor()
    cam.position=CAM_HOME+cam.global_basis.x*cam_centre.x+cam.global_basis.y*cam_centre.y

func _ready():
    name="WeaverStage"
    arena=get_parent()
    saved_camera=get_viewport().get_camera_3d()
    for child in arena.get_children():
        if child is WorldEnvironment:
            saved_world=child; saved_environment=child.environment; child.environment=null
        if child is Light3D:
            saved_lights.append([child,child.visible]); child.visible=false
    var main=arena.get_node("MainPlatform")
    saved_main_layer=main.collision_layer; main.collision_layer=0
    art=_create_art(); add_child(art); art.set_process(false)
    art.camera.size=CAM_FULL
    art.camera.position=CAM_HOME
    art.camera.look_at(CAM_LOOK)
    cam_size=CAM_FULL
    var floor=StaticBody3D.new()
    floor.name="WeaverSolidFloor"; floor.position=Vector3(0,-0.52,0)
    floor.collision_layer=1; floor.collision_mask=0
    arena.add_child(floor)
    var shape=CollisionShape3D.new(); var box=BoxShape3D.new()
    box.size=Vector3(16,1.04,3.8); shape.shape=box; floor.add_child(shape)
    decks.append(floor)
    for i in 2:
        var body=AnimatableBody3D.new(); body.name="WeaverSide"+str(i)
        body.collision_layer=2; body.collision_mask=0; add_child(body)
        var c=CollisionShape3D.new(); var b=BoxShape3D.new()
        b.size=Vector3(3.1,0.2,2.2); c.shape=b; body.add_child(c)
        body.add_to_group("pass_through_platforms")
        body.set_meta("half_width",1.55); body.set_meta("thickness",0.2)
        side_decks.append(body)
    configured=true



    var backdrop_offset: Vector3 = -art.camera.global_basis.z * (6.5 / art.camera.global_basis.z.z)
    art.god.model.position += backdrop_offset


    art.god.body_mi.material_override.set_shader_parameter("presentation_offset", backdrop_offset)
    art.release_origins.clear()
    art.update_scene(0)
    _bind_fighters()

func _bind_fighters():
    var incoming: Array=arena.fighters.duplicate()
    var ids: Array=[]
    for p in incoming:
        if is_instance_valid(p): ids.append(p.get_instance_id())
    if ids==bound_ids: return
    _disconnect_stocks()
    _restore_fighter_settings()
    fighters=incoming; bound_ids=ids
    for p in fighters:
        fighter_settings.append([p,p.platform_on_leave])
        p.platform_on_leave=CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
        stock_snapshot[p.get_instance_id()]=p.stocks
        var cb=_stock_state_changed.bind(p)
        stock_callbacks[p.get_instance_id()]=cb
        p.state_changed.connect(cb)
    reset_trial()

func _restore_fighter_settings():
    for item in fighter_settings:
        if is_instance_valid(item[0]): item[0].platform_on_leave=item[1]
    fighter_settings.clear()

func reset_trial():
    if not configured: return
    loss_count=0; completed_loss=0; active_loss=0; loss_queue.clear()
    gesture_time=0; stone_time=0; side_fall=[0.0,0.0]
    art.stock_gesture=0; art.stock_gesture_time=0
    for p in fighters:
        if is_instance_valid(p): stock_snapshot[p.get_instance_id()]=p.stocks
    phase="ready"; elapsed=0; gap=0; backdrop_open=0
    freeze_stage=false
    sync_surfaces()

func _physics_process(delta):
    if not is_instance_valid(arena) or not configured: return
    _bind_fighters()
    var live: bool=arena.match_active() and arena.ready_remaining<=0
    if not live:
        if was_live:
            reset_trial()
        was_live=false
        return
    was_live=true
    if get_tree().paused or freeze_stage: return
    if progression_enabled: _advance_progression(delta)


func _exit_tree():
    _disconnect_stocks()

    var owned: Array=decks+nets+side_decks
    if is_instance_valid(arena):
        for p in arena.fighters:
            if not is_instance_valid(p): continue
            for b in owned:
                if not is_instance_valid(b): continue
                if b in p._ignored_platforms:
                    p.remove_collision_exception_with(b); p._ignored_platforms.erase(b)
                if p._drop_platform==b: p._drop_platform=null
                if p.ledge_grab and p.ledge_grab.active() and p.ledge_grab.ledge_key.begins_with(str(b.get_instance_id())+":"):
                    p.ledge_grab.cancel()
        var main=arena.get_node_or_null("MainPlatform")
        if main: main.collision_layer=saved_main_layer
    _restore_fighter_settings()
    for b in decks:
        if is_instance_valid(b):
            b.collision_layer=0
            b.queue_free()
    if is_instance_valid(saved_world): saved_world.environment=saved_environment
    for item in saved_lights:
        if is_instance_valid(item[0]): item[0].visible=item[1]
    if is_instance_valid(saved_camera) and saved_camera.is_inside_tree(): saved_camera.make_current()
