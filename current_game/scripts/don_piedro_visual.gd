extends Node3D


static var data: Dictionary = {}
static var positions := PackedByteArray()
static var shared_mesh: ArrayMesh
static var position_texture: ImageTexture
static var normal_texture: ImageTexture
static var warrior_positions: ImageTexture
static var warrior_normals: ImageTexture
static var fall_positions: ImageTexture
static var fall_normals: ImageTexture
var hurricane_exit_pose := false
var fall_time := 0.0
var fall_active := false
var fall_weight := 0.0
const FALL_DURATION := 32.0 / 30.0
var idle_time := 0.0
var idle_weight := 0.0
var idle_active := false
const IDLE_DURATION := 344.0 / 30.0
var animation_player: AnimationPlayer # No invented victory/locomotion Action.
var body: MeshInstance3D
var gathering: Sprite3D
var material: ShaderMaterial
var source_time := 0.0
var returning := 0.0
var was_casting := false
var manual_review := false
var reset_ground_grace := 0.0
func reset_presentation(actor) -> void:
    ground_jump.cancel()
    returning=0;was_casting=false;fall_weight=0;fall_time=0
    material.set_shader_parameter("fall_weight",0.0)
    material.set_shader_parameter("jump_weight",0.0)
    var excluded:Array[RID]=[]
    for f in get_tree().get_nodes_in_group("fighters"):
        if f is CollisionObject3D:excluded.append(f.get_rid())
    var q:=PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*.08,actor.global_position-Vector3.UP*.12,1,excluded)
    var hit:Dictionary=actor.get_world_3d().direct_space_state.intersect_ray(q)
    reset_ground_grace=.10 if not hit.is_empty() and hit.normal.y>.7 else 0.0
    if reset_ground_grace>0:
        idle_time=0;idle_weight=1.0
        material.set_shader_parameter("warrior_positions",warrior_positions)
        material.set_shader_parameter("warrior_normals",warrior_normals)
        material.set_shader_parameter("warrior_last",344)
        material.set_shader_parameter("warrior_frame",0.0)
        material.set_shader_parameter("warrior_weight",1.0)
func presentation_grounded(actor)->bool:
    return actor.is_grounded() or (reset_ground_grace>0 and actor.velocity.y<=0 and actor.velocity.y>=-.7)
var tumble_pose = preload("res://scripts/don_tumble_pose.gd").new()
var sneak_walk = preload("res://scripts/don_sneak_walk.gd").new()
var ground_jump = preload("res://scripts/don_cross_first_jump.gd").new()
const ROOT := "res://assets/don_piedro/"
static func bracket(time: float) -> Vector3:
    var frame := clampf(time * 24.0 + 1.0, 1.0, float(data.frames[-1]))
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
    position_texture = preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,data.frames.size()*4,false,Image.FORMAT_RGBF,positions))
    normal_texture = preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,data.frames.size()*4,false,Image.FORMAT_RGBH,normal_bytes))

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

    shared_mesh.custom_aabb = AABB(Vector3(-1.2,-0.01,-0.75),Vector3(3,2.4,1.85))
func _ready() -> void:

    scale = Vector3.ONE * 0.85
    ensure_loaded()
    if warrior_positions == null:
        warrior_positions = preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,1380,false,Image.FORMAT_RGBF,FileAccess.get_file_as_bytes(ROOT + "warrior_idle/positions.bin")))
        warrior_normals = preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,1380,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(ROOT + "warrior_idle/normals.bin")))
    if fall_positions == null:
        fall_positions = preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,516,false,Image.FORMAT_RGBF,FileAccess.get_file_as_bytes(ROOT + "fall_a_loop/positions.bin")))
        fall_normals = preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,516,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(ROOT + "fall_a_loop/normals.bin")))
    body = MeshInstance3D.new()
    body.mesh = shared_mesh
    material = ShaderMaterial.new()
    material.shader = load(ROOT + "tumble/tumble_web.gdshader")
    material.set_shader_parameter("pose_positions",position_texture)
    material.set_shader_parameter("pose_normals",normal_texture)
    material.set_shader_parameter("painted_albedo",load(ROOT + "base_color.png"))
    material.set_shader_parameter("painted_pbr",load(ROOT + "metallic_roughness.png"))
    material.set_shader_parameter("fall_positions",fall_positions)
    material.set_shader_parameter("fall_normals",fall_normals)
    material.set_shader_parameter("warrior_positions",warrior_positions)
    material.set_shader_parameter("warrior_normals",warrior_normals)
    sneak_walk.setup(material)
    ground_jump.setup(material)
    tumble_pose.setup(material)
    body.custom_aabb = AABB(Vector3(-1.5,-0.03,-1.5),Vector3(3.2,2.7,3.0))
    body.material_override = material
    add_child(body)
    gathering = Sprite3D.new()
    gathering.name = "GatheredSuppliedFireball"
    gathering.texture = load(ROOT + "fireball.png")
    gathering.pixel_size = 0.009
    gathering.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    gathering.shaded = false
    gathering.hide()
    add_child(gathering)
    seek_source(0)
    var web_pairs=preload("res://scripts/web_vat_samples.gd").new()
    add_child(web_pairs)
    web_pairs.setup(material)
func seek_source(time: float) -> void:
    source_time = clampf(time,0,float(data.duration))
    var pair := bracket(source_time)
    material.set_shader_parameter("frame_a",int(pair.x))
    material.set_shader_parameter("frame_b",int(pair.y))
    material.set_shader_parameter("fraction",pair.z)
func release_socket_world(facing: float) -> Vector3:
    rotation.y = 0 if facing > 0 else PI
    var pair := bracket(2.0)
    var socket: Array = data.sockets[int(pair.x)]
    return to_global(Vector3(socket[0],socket[1],socket[2]))
func _process(delta: float) -> void:
    if manual_review: return
    var actor = get_parent().get_parent()
    if not actor is CharacterBody3D or actor.get("don_fireball") == null: return
    if actor.summon_warmup and actor.summon_warmup.active:
        actor.summon_warmup.present()
        return
    if actor.accepted_taunt and actor.accepted_taunt.active:
        actor.accepted_taunt.present()
        return
    if actor.is_grounded() or actor.velocity.y>0:reset_ground_grace=0
    else:reset_ground_grace=maxf(0,reset_ground_grace-delta)
    get_parent().scale = Vector3.ONE
    rotation.y = 0 if actor.facing > 0 else PI
    ground_jump.capture_transition(actor,self)
    sneak_walk.update(delta,actor,material)

    if (actor.tumble and actor.tumble.active) or (actor.freeze_remaining <= 0 and actor.counter_hitstop <= 0):
        ground_jump.observe(delta,actor,material)
    if tumble_pose.update(delta,actor,self): return
    if actor.freeze_remaining > 0 or actor.counter_hitstop > 0: return
    fall_active = false
    material.set_shader_parameter("fall_weight",0.0)
    idle_active = false
    material.set_shader_parameter("return_weight",0.0)
    material.set_shader_parameter("entry_weight",0.0)
    material.set_shader_parameter("warrior_weight",0.0)
    material.set_shader_parameter("warrior_positions",warrior_positions)
    material.set_shader_parameter("warrior_normals",warrior_normals)
    material.set_shader_parameter("warrior_last",344)
    if actor.doge_counter and actor.doge_counter.present_native(self): return
    if actor.don_selected_kit and actor.don_selected_kit.present(delta,self):
        if actor.doge_counter: actor.doge_counter.present_return(delta,self)
        return
    if actor.don_fireball.active and actor.don_fireball.air_cast:
        actor.don_fireball.present_air(delta,self)
        return
    var casting: bool = actor.don_fireball.active
    gathering.visible = false # Approved quick ki: no gathering flame.
    if gathering.visible:
        var pair := bracket(actor.don_fireball.elapsed)
        var a: Array = data.sockets[int(pair.x)]
        var b: Array = data.sockets[int(pair.y)]
        gathering.position = Vector3(a[0],a[1],a[2]).lerp(Vector3(b[0],b[1],b[2]),pair.z)
        gathering.flip_h = actor.facing > 0
        gathering.scale = Vector3.ONE * lerpf(0.1,0.9,clampf(actor.don_fireball.elapsed / 2.0,0,1))
    if casting:
        seek_source(actor.don_fireball.source_time())
        returning = 0
        material.set_shader_parameter("return_to_ready",0.0)
    elif was_casting:

        if actor.don_fireball.elapsed >= actor.don_fireball.DURATION-.001: seek_source(4.3)
        returning = 0.18
    elif returning > 0:
        returning = maxf(0,returning-delta)
        material.set_shader_parameter("return_to_ready",1.0-returning/0.18)
    else:
        seek_source(0)
        material.set_shader_parameter("return_to_ready",0.0)
        if fall_allowed(actor):
            fall_active = true
            fall_time = fposmod(fall_time + delta,FALL_DURATION)
            fall_weight = 1.0 if actor.don_selected_kit and not actor.don_selected_kit.return_key.is_empty() else minf(1.0,fall_weight + delta / 0.10)
            material.set_shader_parameter("fall_frame",fall_time * 120.0)
            material.set_shader_parameter("fall_weight",fall_weight)
        elif idle_allowed(actor) or (sneak_walk.weight > 0 and sneak_walk.eligible(actor)):
            idle_active = true
            idle_time = fposmod(idle_time + delta, IDLE_DURATION)
            idle_weight = 1.0 if hurricane_exit_pose or (actor.don_selected_kit and not actor.don_selected_kit.return_key.is_empty()) else minf(1.0,idle_weight + delta / 0.18)
            if idle_time > 0.3: hurricane_exit_pose = false
            material.set_shader_parameter("warrior_frame",idle_time * 30.0)
            material.set_shader_parameter("warrior_weight",idle_weight)
    if not idle_active:
        idle_time = 0.0
        idle_weight = 0.0
    if not fall_active:
        fall_time = 0.0
        fall_weight = 0.0
    sneak_walk.finish(material)
    ground_jump.finish(material)
    was_casting = casting
    if actor.don_selected_kit:actor.don_selected_kit.present_return(delta,self)
    if actor.doge_counter:actor.doge_counter.present_return(delta,self)
    actor.don_fireball.present_air(delta,self)
    tumble_pose.finish(material)



func refresh_recovery_exit() -> void:
    if not get_parent().get_parent().don_fireball.active:
        hurricane_exit_pose = true
        returning = 0.0
        was_casting = false
        idle_weight = 1.0
        fall_weight = 1.0
        _process(0.0)

func idle_allowed(actor) -> bool:
    if actor.get("don_hurricane") != null and actor.don_hurricane.active: return false
    if not actor.controls_enabled or actor.stocks <= 0 or not presentation_grounded(actor): return false
    if actor.velocity.length_squared() > 0.0025: return false
    if actor.hitstun > 0 or actor.sleep_remaining > 0 or actor.attack_cooldown > 0 or (actor.landing_lag > 0 and not hurricane_exit_pose) or actor.charging or actor.shielding or actor.recovery_active > 0 or actor.drop_committed or actor.is_ledge_intangible() or actor.magic_locked(): return false
    if actor.tumble and actor.tumble.active: return false
    if actor.revival and actor.revival.phase != "idle": return false
    if actor.reaction_recovery and (not actor.reaction_recovery.knockdown_phase.is_empty() or not actor.reaction_recovery.lab_move.is_empty()): return false
    if actor.crouch_pose and actor.crouch_pose.phase != "idle": return false
    var input: Dictionary = actor._read_raw_controls(0.0) if actor.control_type != "bot" else {"down":actor._down_was_down}




    for key in ["down"]:
        if input.get(key,false): return false
    return true

func fall_allowed(actor) -> bool:
    if actor.get("don_hurricane") != null and actor.don_hurricane.active: return false
    if presentation_grounded(actor) or not actor.controls_enabled or actor.stocks <= 0: return false
    if actor.hitstun > 0 or actor.sleep_remaining > 0 or actor.attack_cooldown > 0 or actor.landing_lag > 0 or actor.charging or actor.shielding or actor.recovery_active > 0 or (actor.recovery_spent and actor.get("don_hurricane") == null) or actor.drop_committed or actor.is_ledge_intangible() or actor.magic_locked(): return false
    if actor.tumble and actor.tumble.active: return false
    if actor.revival and actor.revival.phase != "idle": return false
    if actor.reaction_recovery and (not actor.reaction_recovery.knockdown_phase.is_empty() or not actor.reaction_recovery.lab_move.is_empty()): return false
    return true
