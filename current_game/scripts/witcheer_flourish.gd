extends RefCounted
const Card = preload("res://scripts/witcheer_card.gd")
var sleight: Node3D
var encore: Node3D
var success_at := -1.0

func clear() -> void:
    if is_instance_valid(sleight): sleight.hide()
    if is_instance_valid(encore): encore.hide()
    success_at = -1.0

func present(view, actor) -> void:
    var t: float = actor.witcheer_elapsed
    if actor.witcheer_clip == "Toss":
        if not is_instance_valid(sleight): sleight = Card.face(view,"Sleight")
        sleight.visible = not actor.witcheer_struck
        sleight.global_position = view.hand_world() + Vector3(0,0,.20)
        sleight.rotation.z = actor.facing * (1.1 - t*6.0)
        sleight.scale = Vector3.ONE * (.5 + .4 * smoothstep(.16,.29,t))
        view.accent.hide()
    elif actor.witcheer_clip == "Celebration" and success_at >= 0.0:
        var phase := clampf((t-success_at)/.48,0,1)
        if not is_instance_valid(encore):
            encore = Node3D.new()
            encore.name = "Encore"
            view.add_child(encore)
            for i in 3:
                var star := Node3D.new()
                encore.add_child(star)
                Card.tile(star,Vector3(.046,.27,.02),Vector3.ZERO,Card.GOLD)
                Card.tile(star,Vector3(.21,.05,.02),Vector3.ZERO,Card.PAPER)
        encore.visible = phase < 1
        var rig: Skeleton3D = view.cane.get_parent().get_parent()
        var head := rig.find_bone("Head")
        var pose := rig.get_bone_pose_rotation(head)
        var nod := sin(PI*phase)
        rig.set_bone_pose_rotation(head,pose * Quaternion(Vector3.RIGHT,-.36*nod) * Quaternion(Vector3.UP,-actor.facing*.55*nod))
        view.model.rotation.y -= actor.facing * nod * .47
        var anchor := rig.global_transform * rig.get_bone_global_pose(head).origin
        for i in 3:
            var star := encore.get_child(i) as Node3D
            star.global_position = anchor + Vector3(actor.facing*(.37+.17*i),.23+.20*i+.38*phase,.36)
            star.rotation.z = phase*PI+i*.3
            star.scale = Vector3.ONE * maxf(.001,nod*(1.2-.22*i))
