extends RefCounted

# Mike 12-18: "hat off". The hat node is still built (its transform is a reference frame), but it is hidden
# and the brim-touch / hat-tip gestures are skipped so no hand reaches for a missing brim. true = hat back.
const SHOW_HAT := false
var active := false
var rig: Skeleton3D
var hat: Node3D
var mode := ""
var age := 0.0
var descending := false
var impact := 1.0
var grip := 0.0
var spring := 1.0
var jumped := false

func install(v, skeleton: Skeleton3D) -> void:
    rig = skeleton
    # The source duck has sunglasses and a crest but no separate hat mesh.
    # Fit the hat in the authored idle, then inherit the actual head motion.
    var mount := BoneAttachment3D.new()
    mount.bone_name = "Head"
    rig.add_child(mount)
    var socket := Node3D.new()
    mount.add_child(socket)
    var head := rig.get_bone_global_pose(rig.find_bone("Head"))
    socket.transform = Transform3D(head.basis.inverse(), head.basis.inverse() * Vector3(0, 24, 1))
    hat = Node3D.new()
    hat.visible = SHOW_HAT
    socket.add_child(hat)
    var felt := Color("241828")
    _tier(20, 20, 2.1, 0, felt)
    _tier(13.4, 11.5, 17, 8.9, felt)
    _tier(12.3, 11.9, 4, 3.35, Color("9b2939"))
    _tier(12.45, 12.45, 0.85, 5.5, Color("f9bf52"))
    var dash: Animation = v.animation_player.get_animation("Run").duplicate(true)
    v.animation_player.get_animation_library("").add_animation("FranticRun",dash)
    v.animation_player.mixer_applied.connect(_style.bind(v))
    active = true

func _tier(top: float, bottom: float, height: float, y: float, color: Color) -> void:
    var piece := MeshInstance3D.new()
    var shape := CylinderMesh.new()
    shape.top_radius = top
    shape.bottom_radius = bottom
    shape.height = height
    shape.radial_segments = 32
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    shape.material = mat
    piece.mesh = shape
    piece.position.y = y
    piece.scale.z = 1.09
    hat.add_child(piece)

func reset(v) -> void:
    mode = ""
    age = 0
    descending = false
    impact = 1
    grip = 0
    jumped = false
    spring = 1
    v.scale = Vector3.ONE * v.VISUAL_SCALE
    if hat: hat.rotation = Vector3.ZERO

func pose(v, f, ground: bool, motion: Vector3, facing: float) -> bool:
    var dt: float = v.get_physics_process_delta_time()
    var speed := absf(motion.x)
    var next := "idle"
    if ground:
        if descending: impact = 0.0
        descending = false
        jumped = false
        spring = 1.0
        if speed > 0.2: next = "dash" if speed > (4.6 if mode == "dash" else 6.8) else "walk"
    else:
        impact = 1
        descending = motion.y <= -9.0
        if f and f.get("character_id") == "witcheer":
            if f.jumps_used == 2 and not jumped and motion.y > 4 and not f.recovery_spent:
                jumped = true
                spring = 0
            grip = move_toward(grip, 1.0 if f.damage_percent >= 80 and motion.y < -0.5 else 0.0, dt * 7)
        next = "air"
    age = age + dt if mode == next else 0.0
    mode = next
    hat.rotation = Vector3.ZERO
    if impact < 0.54:
        var press := (1.0 - smoothstep(0.045,0.16,impact)) * 0.17 - 0.045 * sin(PI*smoothstep(0.12,0.29,impact))
        v.scale = Vector3(1+press*0.55,1-press,1+press*0.55) * v.VISUAL_SCALE
    impact += dt
    if ground:
        grip = move_toward(grip,0.0,dt*5)
        if mode == "idle": return false
        v.position.y = v.CANE_FLOOR_OFFSET
        var run := mode == "dash"
        if run: v.position.y = 0.090
        v.current_clip = "FranticRun" if run else "WalkRelaxedV002"
        v.model.rotation.y = facing * (1.32 if run else 1.18)
        v.fallback_label = "Frantic sprint" if run else "High chin strut"
        var rate := clampf(speed * 0.42,0.8,2.15)
        if run: rate = v.animation_player.get_animation("FranticRun").length * speed * 0.43
        v.animation_player.play(v.current_clip,0.075 if v.animation_player.is_playing() else 0.0,rate)
        return true
    if spring < 0.36 and not v.cane_away:
        v.current_clip = "CaneSpring"
        v.model.rotation.y = facing * 0.90
        v.animation_player.play("WalkRelaxedV002",0.0)
        v.animation_player.seek(0.12 + spring, true)
        v.animation_player.pause()
        v.cane.show()
        spring += dt
        return true
    spring = 1.0
    if grip > 0: v.model.rotation.y = facing * lerpf(PI/2,0.85,grip)
    return false

# Apply on fresh animation samples so additive turns never accumulate.
func _style(v) -> void:
    if mode.is_empty(): return
    var touch := grip
    var tip := 0.0
    if mode == "idle":
        var t := fmod(age,5.4)
        touch = maxf(touch,smoothstep(1.32,1.68,t)*(1-smoothstep(2.16,2.54,t)))
        tip = smoothstep(1.63,1.94,t)*(1-smoothstep(1.94,2.23,t))
    elif mode == "dash" or mode == "walk":
        var run := mode == "dash"
        var step: float = TAU * v.animation_player.current_animation_position / v.animation_player.current_animation_length
        _tilt("Spine02", Vector3.RIGHT,0.19 if run else -0.18)
        _tilt("Head",Vector3.RIGHT,-0.14 if run else -0.08)
        hat.rotation.x = (-0.16 if run else -0.06) + 0.07*sin(2*step)
        for side in ["Left","Right"]:
            var x := 1.0 if side == "Left" else -1.0
            var knee := rig.get_bone_global_pose(rig.find_bone(side+"Leg")).origin
            var hip := rig.get_bone_global_pose(rig.find_bone(side+"UpLeg")).origin
            var beat := clampf((9.0 + hip.z - knee.z)/17.0,-1.0,1.0)
            v._aim_bone(rig,side+"Arm",side+"ForeArm",Vector3(x*0.45,-0.75,beat*(1.45 if run else 0.72)-0.18))
            v._aim_bone(rig,side+"ForeArm",side+"Hand",Vector3(x*0.15,beat*1.3 if run else -0.94,0.94+minf(beat,0.0)*0.96 if run else beat*0.62+0.4))
    elif v.current_clip == "CaneSpring":
        _vault(v)
        return
    if impact < 0.54:
        touch = maxf(touch,smoothstep(0.04,0.19,impact)*(1-smoothstep(0.34,0.54,impact)))
        hat.rotation.z = -0.34*(1-smoothstep(0.18,0.32,impact))
    if touch > 0 and SHOW_HAT:
        hat.rotation.x = 0.31*tip - 0.13*grip
        _tilt("Head",Vector3.RIGHT,0.12*tip)
        _touch_brim(touch)

func _joint(bone: String) -> Vector3:
    return rig.get_bone_global_pose(rig.find_bone(bone)).origin

func _touch_brim(weight: float) -> void:
    # Resolve in rig space: BoneAttachment updates later than mixer_applied.
    var brim := rig.get_bone_global_pose(rig.find_bone("Head")) * (hat.get_parent() as Node3D).transform * hat.transform
    var target := brim * Vector3(-19,-3,6)
    var shoulder := _joint("RightArm")
    var elbow := _joint("RightForeArm")
    var upper := shoulder.distance_to(elbow)
    var lower := elbow.distance_to(_joint("RightHand"))
    var span := minf(upper+lower-0.01,shoulder.distance_to(target))
    var axis := shoulder.direction_to(target)
    var along := (upper*upper - lower*lower + span*span)/(2.0*span)
    var bend := Vector3(-0.8,0,1).slide(axis).normalized()
    var joint := axis*along + bend*sqrt(maxf(0,upper*upper-along*along))
    _reach("RightArm","RightForeArm",joint,weight)
    _reach("RightForeArm","RightHand",target-shoulder-joint,weight)

func _tilt(bone: String, axis: Vector3, angle: float) -> void:
    var i := rig.find_bone(bone)
    var parent := rig.get_bone_global_pose(rig.get_bone_parent(i)).basis.orthonormalized()
    rig.set_bone_pose_rotation(i,Quaternion(parent.inverse()*axis,angle)*rig.get_bone_pose_rotation(i))

func _reach(bone: String, child: String, target: Vector3, weight: float) -> void:
    var a := rig.get_bone_global_pose(rig.find_bone(bone)).origin
    var b := rig.get_bone_global_pose(rig.find_bone(child)).origin
    var turn := Quaternion((b-a).normalized(),target.normalized())
    _tilt(bone,turn.get_axis(),turn.get_angle()*weight)

func _vault(v) -> void:
    var pop := smoothstep(0.045,0.19,spring)
    var release := smoothstep(0.19,0.36,spring)
    var thrust := sin(PI*pop)
    hat.rotation.x = -0.21*thrust
    _tilt("Spine02",Vector3.RIGHT,0.24-0.43*pop)
    v._aim_bone(rig,"LeftArm","LeftForeArm",Vector3(0.53,-1,-0.32))
    v._aim_bone(rig,"LeftForeArm","LeftHand",Vector3(-0.2,-0.12-1.55*pop,0.95-1.7*release))
    v._aim_bone(rig,"RightArm","RightForeArm",Vector3(-1,0.7*pop,0.43))
    v._aim_bone(rig,"RightForeArm","RightHand",Vector3(-0.36,1,0.47))
    _tilt("RightUpLeg",Vector3.RIGHT,-0.92*(1-release))
    _tilt("RightLeg",Vector3.RIGHT,0.89*(1-release))
    _tilt("LeftLeg",Vector3.RIGHT,0.65*pop)
    var hand := rig.get_bone_global_pose(rig.find_bone("LeftHand"))
    var axis := Basis(Vector3.RIGHT,0.09+release*0.9)
    var palm := hand.origin + Vector3(0,-3,6-12*release)
    var stretch := Vector3(1,0.65+0.5*pop,1) * 51.51
    v.cane.transform = hand.affine_inverse() * Transform3D(axis.scaled_local(stretch),palm-axis.y*stretch.y*0.86)