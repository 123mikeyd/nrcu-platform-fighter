extends Node3D
const CostumeMaterials = preload("res://scripts/costume_materials.gd")
var costume_id := "01"
const COSTUME_ATLASES := {"01":"Burgundy_Charcoal", "02":"Midnight_Violet", "03":"Emerald_Forest", "04":"Tangerine_Eggshell"}

# Presentation only: existing Fighter remains the sole gameplay clock/physics owner.
const MODEL = preload("res://assets/teknium/teknium_animations.glb")
# Evaluated skinned Idle soles are 0.225–0.228 above the fighter origin.
# Correct placement, not bones/root motion. Magic and Jump retain source space.
const IDLE_FLOOR_OFFSET := -0.224
# Constant clip baselines from 61 evaluated skin samples each. Keep the Run
# flight phase and every authored joint/bob; never clamp feet to a live floor.
const GROUNDED_OFFSETS := {"Idle": IDLE_FLOOR_OFFSET, "Walk": 0.066,
    "Run": 0.086, "Block": -0.061, "Punch": -0.106, "Kick": -0.038, "Hit": -0.112}
var placement_from := 0.0
var placement_target := 0.0
var placement_elapsed := 0.06
var model: Node3D
var animation_player: AnimationPlayer
var current_clip := ""
# Identity node for ledge_grab.gd, which reads view.flight_root (Doge's up-flight pivot).
# Tek has no flight pivot: the model is NOT parented to it, it stays at identity.
var flight_root: Node3D
var fall_time := 0.0
var fall_active := false
const FALL_TAKEOFF_SECONDS := 0.18 # Retain initial native Jump before free airborne loop.
var jump_elapsed := 0.0
var jump_active := false

# Called only after Fighter accepts a jump, including a second jump in air.
func begin_jump() -> void:
    jump_elapsed = 0.0
    jump_active = true

func magic_pose(clip: String, seconds: float, facing: float) -> void:
    position.y = 0.0 # Preserve approved source-clock hands and attack geometry.
    placement_target = 0.0
    placement_elapsed = 0.06
    model.rotation.y = facing * PI/2.0
    animation_player.speed_scale = 1.0
    if current_clip != clip:
        current_clip = clip
        animation_player.play(clip, 0.0)
    animation_player.seek(seconds, true)
    animation_player.pause()
    var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
    skeleton.force_update_all_bone_transforms()

func hand_tip(hand: String = "RightHand") -> Vector3:
    var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
    skeleton.force_update_all_bone_transforms()
    var length := 19.50612449645996 if hand == "RightHand" else 18.405174255371094
    return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(hand)) * Vector3(0,length,0)

func _ready() -> void:
    scale = Vector3.ONE * 1.25
    model = MODEL.instantiate()
    add_child(model)
    flight_root = Node3D.new()
    flight_root.name = "LedgeFlightRoot"
    add_child(flight_root)
    animation_player = model.find_children("*", "AnimationPlayer", true, false)[0]
    rig=model.find_children("*","Skeleton3D",true,false)[0]
    animation_player.mixer_applied.connect(still_water)
    setup_ink()
    for library_name in animation_player.get_animation_library_list():
        var source = animation_player.get_animation_library(library_name)
        var library := AnimationLibrary.new()
        for clip in source.get_animation_list():
            var animation: Animation = source.get_animation(clip).duplicate(true)
            animation.loop_mode = Animation.LOOP_LINEAR if clip in ["Idle", "Walk", "Run", "Block"] else Animation.LOOP_NONE
            library.add_animation(clip, animation)
        animation_player.remove_animation_library(library_name)
        animation_player.add_animation_library(library_name, library)
    var selected_id: String = costume_id if COSTUME_ATLASES.has(costume_id) else "01"
    var atlas := CostumeMaterials.texture("res://assets/costumes/teknium/%s_%s.png" % [selected_id, COSTUME_ATLASES[selected_id]])
    for mesh in model.find_children("*", "MeshInstance3D", true, false):
        for surface in mesh.mesh.get_surface_count():
            var material: StandardMaterial3D = mesh.get_active_material(surface).duplicate()
            # Preserve the authored green skin/leafage and connected orange glasses.
            material.albedo_texture = atlas
            material.albedo_color = Color.WHITE
            material.metallic = 0.0
            material.roughness = 0.75
            material.emission_enabled = false
            mesh.set_surface_override_material(surface, material)
    sync_pose(true, Vector3.ZERO, false, false, "", 1.0, 0.0)
    animation_player.add_animation_library("ordinary_air",load("res://assets/teknium/fall_a_loop/fall_a_loop.tres"))
    _setup_laser()
    animation_player.add_animation_library("polish", load("res://assets/teknium/polish/crouch_kick_planted.tres"))

# Tek-only derivative of his native Kick: exact approved crouch endpoints,
# planted support ankle, untouched native contact joint rotations. No physics writes.
func present_crouch_kick(time: float, facing: float) -> void:
    position.y = 0.0
    placement_from = 0.0
    placement_target = 0.0
    placement_elapsed = 0.06
    model.rotation.y = facing * PI / 2.0
    current_clip = "polish/CrouchKick"
    animation_player.speed_scale = 1.0
    animation_player.play(current_clip, 0.0)
    animation_player.seek(clampf(time, 0.0, 0.32), true)
    animation_player.pause()

# ---- Optic Blast: clip library + the beam origin on his glasses (no prop) ----
const OPTIC_LIB := preload("res://assets/teknium/optic/optic_blast_v001.tres")
# Centre of the glasses' front face in Head-bone space (bone units), measured on the real mesh.
const OPTIC_EYE_LOCAL := Vector3(-1.2821, 13.1213, 9.1525)
func _setup_laser() -> void:
    if not animation_player.has_animation_library("optic"):
        animation_player.add_animation_library("optic", OPTIC_LIB.duplicate(true))
func optic_eye() -> Vector3:
    var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
    skeleton.force_update_all_bone_transforms()
    return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head")) * OPTIC_EYE_LOCAL

func choose_clip(grounded: bool, motion: Vector3, interrupted: bool, shielding: bool, active_move: String) -> String:
    if interrupted: return "Hit"
    if shielding or active_move == "CHARGING": return "Block"
    match active_move:
        "PROJECTILE": return "Projectile"
        "CHARGE RELEASE": return "MageSpell"
        "RISING STRIKE": return "RaiseWall"
        "LOW SWEEP", "DOWN STRIKE": return "Kick"
        "SIDE STRIKE", "AIR STRIKE", "UPPERCUT", "UP AIR": return "Punch"
    if not grounded: return "Jump"
    if grounded and absf(motion.x) > 0.2:
        return "Run" if absf(motion.x) >= 4.0 else "Walk"
    return "Idle"

func sync_pose(grounded: bool, motion: Vector3, interrupted: bool, shielding: bool, active_move: String, facing: float, delta: float) -> void:
    if animation_player == null: return
    model.rotation.y = facing * PI / 2.0
    if grounded:
        jump_active = false
        jump_elapsed = 0.0
    elif jump_active:
        jump_elapsed = minf(jump_elapsed + maxf(delta, 0.0), animation_player.get_animation("Jump").length)
    var clip := choose_clip(grounded, motion, interrupted, shielding, active_move)
    fall_active = false
    var actor = get_parent().get_parent()
    var ready_guard:bool=clip=="Idle" and grounded and actor is CharacterBody3D and actor.controls_enabled and actor.attack_cooldown<=0 and not actor.magic_locked() and not interrupted
    breath=breath+delta if ready_guard else 0.0
    set_meta("still_water",ready_guard)
    var free_air: bool = clip == "Jump" and (not jump_active or jump_elapsed >= FALL_TAKEOFF_SECONDS)
    if actor is CharacterBody3D:
        free_air = free_air and actor.controls_enabled and actor.stocks > 0 and actor.attack_cooldown <= 0 and not actor.charging and actor.hitstun <= 0 and actor.recovery_active <= 0 and not actor.recovery_spent and not actor.drop_committed and not actor.magic_locked() and not actor.is_ledge_intangible()
        if actor.tumble and actor.tumble.active: free_air = false
        if actor.revival and actor.revival.phase != "idle": free_air = false
        if actor.reaction_recovery and (not actor.reaction_recovery.knockdown_phase.is_empty() or not actor.reaction_recovery.lab_move.is_empty()): free_air = false
    if free_air:
        clip = "ordinary_air/FallALoop"
        fall_active = true
        fall_time = fposmod(fall_time + maxf(delta,0.0),32.0/30.0)
    else:
        fall_time = 0.0
    var offset: float = GROUNDED_OFFSETS.get(clip, 0.0) if grounded else 0.0
    if offset != placement_target:
        placement_from = position.y
        placement_target = offset
        placement_elapsed = 0.0
    placement_elapsed = minf(placement_elapsed + maxf(delta, 0.0), 0.06)
    # Match the existing 0.06s animation crossfade. Jump uses a hard source cut;
    # zero-delta frozen poses are exact, including setup and numerical reviews.
    if delta <= 0.0 or clip == "Jump":
        placement_from = offset
        placement_elapsed = 0.06
        position.y = offset
    else:
        position.y = lerpf(placement_from, offset, placement_elapsed / 0.06)
    var animation := animation_player.get_animation(clip)
    if clip == "Jump":
        # No animation root travel; physics owns height. Walking off a ledge
        # holds the final approved pose rather than inventing a fall clip.
        if current_clip != clip: animation_player.play(clip, 0.0)
        current_clip = clip
        animation_player.speed_scale = 1.0
        animation_player.seek(jump_elapsed if jump_active else animation.length, true)
        animation_player.pause()
        return
    var duration: float = {"Projectile": 0.55, "MageSpell": 0.7, "RaiseWall": 0.65, "Punch": 0.32, "Kick": 0.32}.get(clip, animation.length)
    animation_player.speed_scale = animation.length / maxf(duration, 0.001)
    if current_clip == clip:
        if not animation_player.is_playing(): animation_player.play(clip)
        return
    current_clip = clip
    animation_player.play(clip, 0.06)
    animation_player.advance(maxf(delta, 0.0))

var rig:Skeleton3D
var breath:=0.0
func _joint(n:String)->Vector3:
    return rig.get_bone_global_pose(rig.find_bone(n)).origin

func _aim(n:String,tip:String,d:Vector3,w:float=1.0):
    var i:=rig.find_bone(n)
    var from:=rig.get_bone_global_pose(i).basis.y.normalized() if tip.is_empty() else _joint(n).direction_to(_joint(tip))
    var parent:=rig.get_bone_global_pose(rig.get_bone_parent(i)).basis.orthonormalized().inverse()
    var rot:=Quaternion(parent*from,parent*d.normalized())
    rig.set_bone_pose_rotation(i,Quaternion.IDENTITY.slerp(rot,w)*rig.get_bone_pose_rotation(i))

func _tilt(n:String, axis:Vector3, angle:float):
    var i:=rig.find_bone(n)
    var parent:=rig.get_bone_global_pose(rig.get_bone_parent(i)).basis.orthonormalized()
    rig.set_bone_pose_rotation(i,Quaternion(parent.inverse()*axis,angle)*rig.get_bone_pose_rotation(i))


func still_water():
    if current_clip!="Idle" or not get_meta("still_water",false):return
    var wave:=sin(breath*2.65)
    var w:=smoothstep(0,.21,breath)
    # Front-facing RKO tests the rendered arm in 3D. Ease to the native
    # receiving stance during the incoming leap, not to an invisible proxy.
    var actor=get_parent().get_parent()
    for opponent in get_tree().get_nodes_in_group("fighters"):
        if opponent == actor or opponent.character_id != "don_piedro": continue
        var kit=opponent.don_selected_kit
        if not kit or not kit.active or kit.move != "rko" or kit.classic or kit.prone or kit.getting_up: continue
        if actor.facing * kit.direction >= 0 or not opponent.can_hit(actor): continue
        if absf(actor.global_position.y-kit.pair_origin.y) > .12: continue
        var ahead:float=(actor.global_position.x-opponent.global_position.x)*kit.direction
        if ahead <= 0 or ahead > 2.2 or absf(actor.global_position.z-opponent.global_position.z) > .035: continue
        w *= 1.0-smoothstep(0,.25,kit.elapsed)*(1.0-smoothstep(kit.PAIR_CATCH_END,kit.PAIR_LAND,kit.elapsed))
    _tilt("Spine01",Vector3.UP,-.25*w)
    _tilt("Head",Vector3.UP,.22*w)
    _aim("LeftArm","LeftForeArm",Vector3(.35,-.68,1),w)
    _aim("LeftForeArm","LeftHand",Vector3(-.22,.6+.16*wave,1),w)
    _aim("LeftHand","",Vector3(.05,1,.38+.12*wave),w)
    _aim("RightArm","RightForeArm",Vector3(-.44,-1,-.25),w)
    _aim("RightForeArm","RightHand",Vector3(.56,.42+.11*wave,1),w)
    _aim("RightHand","",Vector3(.38,.82,.52),w)

func palm_pose(move:String,t:float,face:float)->Vector3:
    # Take the feet and hip turn from the second straight. Articulate the open hand
    # through a high chamber, a descending cut, then a measured return to guard.
    var guard:=move=="parry"
    var fast:=move=="reversal"
    var u:=t+(.10 if fast else 0.0)
    var rise:=smoothstep(.0,.14,u)
    var cut:=smoothstep(.15,.29,u)
    var release:=smoothstep(.37,.64,u)
    var w:=smoothstep(0,.075,u)*(1.0-release)
    if guard:w=smoothstep(0,.07,t)*(1-smoothstep(.22,.50,t))
    magic_pose("snake_jab/TekSnakeJab",(17.0 if guard else 22.0-7*rise+5*cut-6*release)/30,face)
    position.y=.014
    if guard:
        var sweep:=smoothstep(.02,.21,t)
        _tilt("Spine",Vector3.UP,-.54*w)
        _aim("LeftArm","LeftForeArm",Vector3(.44,-.38,1),w)
        _aim("LeftForeArm","LeftHand",Vector3(-.9+1.6*sweep,.82,.6),w)
        _aim("LeftHand","",Vector3(0,1,.18),w)
        _aim("RightArm","RightForeArm",Vector3(-.42,-.7,.24),w)
        _aim("RightForeArm","RightHand",Vector3(.7,.76,.67),w)
    else:
        _tilt("Spine02",Vector3.RIGHT,(-.18+.54*cut)*w)
        _tilt("Head",Vector3.RIGHT,(.16-.36*cut)*w)
        _aim("LeftArm","LeftForeArm",Vector3(.65,-.68,-.62),w)
        _aim("LeftForeArm","LeftHand",Vector3(-.68,.28,1),w)
        _aim("RightArm","RightForeArm",Vector3(-.38+.54*cut,.96-1.32*cut,.68+.32*cut),w)
        _aim("RightForeArm","RightHand",Vector3(.22,1.43-1.82*cut,1),w)
        _aim("RightHand","",Vector3(.06,.94-.86*cut,1),w)
    return hand_tip()

# Only retain the last few pose samples, never advance the trail in hitstop.
var ink:MeshInstance3D
var brush:=ImmediateMesh.new()
var pigment:=StandardMaterial3D.new()
var stroke:Array[Vector3]=[]
var ink_move:=""
var ink_time:=-1.0

func setup_ink():
    ink=MeshInstance3D.new()
    ink.name="PalmInk"
    ink.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ink.mesh=brush
    pigment.vertex_color_use_as_albedo=true
    pigment.cull_mode=BaseMaterial3D.CULL_DISABLED
    pigment.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    pigment.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    ink.hide()
    add_child(ink)

func _process(_delta):
    var a=get_parent().get_parent()
    if not a is CharacterBody3D or not a.get("reaction_recovery"):return
    var r=a.reaction_recovery
    var move:String=r.lab_move
    var t:float=r.lab_time
    if not move in ["parry","palm","reversal"] or not a.controls_enabled or a.hitstun>0 or a.freeze_remaining>0 or a.magic_locked():
        ink.hide();stroke.clear();ink_move="";return
    if ink_move==move and ink_time==t:return
    if ink_move!=move or t<ink_time:stroke.clear()
    ink_move=move;ink_time=t
    var guard:=move=="parry"
    var u:=t+(.1 if move=="reversal" else 0.)
    var hand:=to_local(hand_tip("LeftHand" if guard else "RightHand"))
    hand.z=.36
    var fade:=1.-smoothstep(.15,.19,t) if guard else 1.-smoothstep(.30,.425,u)
    ink.visible=fade>0
    if not ink.visible:return
    brush.clear_surfaces()
    brush.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,pigment)
    if guard:
        for i in 33:
            var ang:=TAU*i/32.+t*14
            var ray:=Vector3(cos(ang)*.55,sin(ang),0)
            for j in 2:
                brush.surface_set_color(Color(.34,1.,.89,fade*(.22+.72*j)))
                brush.surface_add_vertex(hand+ray*(.13+.03*j+.055*sin(PI*t/.20)))
    else:
        stroke.append(hand)
        if stroke.size()>8:stroke.pop_front()
        if stroke.size()==1:stroke.push_front(hand-Vector3(0,.025,0))
        for i in stroke.size():
            var v:=float(i)/(stroke.size()-1)
            var width:=.015+.085*sin(PI*v)
            var axis:=Vector3(r.lab_facing,.48,0)*width
            brush.surface_set_color(Color(.10,.98,.87,fade*v*.42))
            brush.surface_add_vertex(stroke[i]-axis)
            brush.surface_set_color(Color(1.,.85,.36,fade*sqrt(v)))
            brush.surface_add_vertex(stroke[i]+axis*.24)
    brush.surface_end()
