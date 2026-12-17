extends RefCounted

# Source clips retain their authored strike windows. Map attack time through
# startup, active sweep and recovery separately, including the sampling clock.
const BEATS = {
    "CaneJab": [.10,.086,.315,3.0], "DoubleTap": [.09,.086,.315,3.0],
    "CurtainCall": [.165,.145,.58,7.0], "Hook": [.19,.15,.66,6.0],
    "Flick": [.175,.14,.69,8.0], "Trip": [.13,.12,.49,6.0],
    "Vault": [.19,.135,.68,9.0], "Box": [.08,.08,.29,4.0],
    "Boot": [.13,.105,.425,6.0], "Reverse": [.16,.13,.57,8.0]
}
var name := ""
var buffered := false
var duration := 0.0
var launched := false
var stumble := 0.0
var slip := 0.0

func stagger(a,delta:float):
    if stumble <= 0: return
    stumble = maxf(0,stumble-delta) if a.hitstun>0 and a.is_grounded() else 0.0
    var weight := sin(PI*clampf(1.0-stumble/.32,0,1))
    if a._visual_root: a._visual_root.rotation.z = slip * .64 * weight

func clear():
    name = ""
    stumble = 0
    buffered = false
    launched = false

func press(a, aim: Vector2):
    if aim.y == 0 and aim.x * a.facing < -.1:
        begin(a,"Reverse","TurnaroundKick")
    elif a.witcheer_cane_out():
        if aim.length_squared() < .01: begin(a,"Box","NeutralHook")
        else: begin(a,"Boot","HighKick")
    elif aim.y < -.1: begin(a,"Flick","CaneUpV002")
    elif aim.y > .1: begin(a,"Trip","CaneDownPokeV002")
    elif absf(aim.x) < .1: begin(a,"CaneJab","CaneNeutralV003")
    elif a.velocity.x * a.facing > 6.6: begin(a,"Vault","HighKick")
    else: begin(a,"Hook","CaneNeutralV003")

func begin(a, label: String, clip: String):
    name = label
    buffered = false
    launched = false
    duration = BEATS[name][2]
    a._start_witcheer(clip)
    a.attack_cooldown = duration
    a.last_move = label

func buffer(a, aim:Vector2):
    if name in ["CaneJab","DoubleTap"] and aim.length_squared() < .01 and a.witcheer_elapsed > .035:
        buffered = true

func source(a) -> float:
    var t: float = a.witcheer_elapsed
    var move: Dictionary = a.witcheer_moves[a.witcheer_clip]
    var beats: Array = BEATS[name]
    var lead: float = beats[0]
    var end: float = lead+beats[1]
    if t <= lead: return lerpf(0,move.active_start,t/lead)
    if t < end: return lerpf(move.active_start, move.active_end,(t-lead)/(end-lead))
    return lerpf(move.active_end,move.duration,clampf((t-end)/(duration-end),0,1))

func drive(a):
    if name != "Vault": return
    if not launched:
        launched = true
        a.velocity.y = 5.4
    a.velocity.x = a.witcheer_facing * 6.7 * (1.0-smoothstep(.21,.43,a.witcheer_elapsed))

func tick(a, prev:float):
    if name != "Vault" and not a.is_grounded():
        a._cancel_witcheer()
        return
    var t := source(a)
    if a.witcheer_clip.begins_with("Cane"):
        preload("res://scripts/witcheer_cane_contacts.gd").sample(a,prev,t)
    else:
        preload("res://scripts/witcheer_basic_contacts.gd").sample(a,prev,t)
    if name.is_empty(): return
    if buffered and a.witcheer_elapsed >= .20:
        begin(a,"DoubleTap" if name=="CaneJab" else "CurtainCall","CaneNeutralV003")
    elif a.witcheer_elapsed >= duration-.00001:
        var finished := name
        if finished=="Reverse": a.facing = -a.witcheer_facing
        a._cancel_witcheer()
        a.attack_cooldown = 0
        if finished=="Trip" and a.crouch_pose: a.crouch_pose.finish_poke()

func damage() -> float:
    return BEATS[name][3]

func contact(a,target,hit):
    var side: float = a.witcheer_facing
    var angle := Vector3(side,.35,0)
    var push := 3.8
    match name:
        "CaneJab","DoubleTap","Box":push = .55
        "CurtainCall":push = 5.2
        "Hook":
            if not target.shielding: angle = Vector3(-side,.1,0)
            push = 3.2
        "Trip":angle = Vector3(side,-.3,0);push = 2.8
        "Flick":angle = Vector3(side*.22,1,0);push = 6.7
        "Vault":push = 5.5
        "Reverse":angle.x *= -1
    var old:float = target.damage_percent
    var trip:bool = name=="Trip" and not target.shielding and target.is_grounded()
    preload("res://scripts/body_hurtboxes.gd").deliver(target,damage(),angle,push,hit,a)
    if trip and target.damage_percent>old and not target.counter_blocked_hit:
        target.hitstun = maxf(target.hitstun,.32)
        if target.get("witcheer_style"):
            target.witcheer_style.stumble = .32
            target.witcheer_style.slip = side

# Rotate the actual cane about the glove, so the contact capsule and pose agree.
func pose(v,t:float,side:float):
    var rig:Skeleton3D = v.cane.get_parent().get_parent()
    if name=="Vault":
        var lift := smoothstep(.05,.38,t)*(1.0-smoothstep(.62,.91,t))
        if lift<=0: return
        for leg in ["Left","Right"]:
            var spread := .19 if leg=="Left" else -.19
            v._aim_bone(rig,leg+"UpLeg",leg+"Leg",Vector3(spread,lerpf(-1,-.43,lift),lift))
            v._aim_bone(rig,leg+"Leg",leg+"Foot",Vector3(spread,lerpf(-1,-.35,lift),lift))
        v.cane.visible = not v.cane_away
        # Brace under the glove, then sweep the tip behind the body on release.
        v._aim_bone(rig,"LeftArm","LeftForeArm",Vector3(.32,-1,-.25))
        v._aim_bone(rig,"LeftForeArm","LeftHand",Vector3(.05,-.85,.46))
        var palm := rig.global_transform * rig.get_bone_global_pose(rig.find_bone("LeftHand"))
        var point := palm.origin + Vector3(0,.045,0)
        var foot := Vector3(v.global_position.x + side * clampf(.83-6.7*v.get_parent().get_parent().witcheer_elapsed,-.68,.83),v.global_position.y,point.z)
        var pole := point-foot
        var stretch := Vector3(.64,pole.length()/1.78,.64)
        var basis := Basis(Quaternion(Vector3.UP,pole.normalized())).scaled_local(stretch)
        v.cane.transform = palm.affine_inverse()*Transform3D(basis,point-basis.y*.86)
        return
    if name not in ["CaneJab","DoubleTap","CurtainCall","Hook","Flick","Trip"]: return
    var weight := smoothstep(.43,.75,t)*(1-smoothstep(1.05,1.35,t))
    var aim := Vector3(side,0,0)
    match name:
        "DoubleTap":aim.y=-.26
        "CurtainCall":aim.y=lerpf(-.55,.55,smoothstep(.75,1.05,t))
        "Hook":aim.y=lerpf(.27,-.42,smoothstep(.77,1.06,t))
        "Flick":aim.y=lerpf(-.65,2.6,smoothstep(.83,1.07,t))
        "Trip":weight=smoothstep(.14,.25,t)*(1-smoothstep(.46,.7,t));aim.y=-.29
    if weight<=0: return
    var hand := rig.global_transform * rig.get_bone_global_pose(rig.find_bone("LeftHand"))
    var direction := (hand.basis.inverse()*aim).normalized()
    var now:Vector3 = -v.cane.basis.y.normalized()
    v.cane.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now,direction),weight)) * v.cane.basis
