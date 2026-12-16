extends Node3D
# Concentric echoes behind the actor, not a screen overlay.
const STRIKES=[.04,.91,2.18,2.9,3.46]
func _ready():
    for i in STRIKES.size()*2:
        var ring=MeshInstance3D.new()
        var hoop=TorusMesh.new()
        hoop.inner_radius=.993 if i%2==0 else .997
        hoop.outer_radius=1.007 if i%2==0 else 1.003
        hoop.rings=120
        hoop.ring_segments=8
        var mat=StandardMaterial3D.new()
        mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.albedo_color=Color("56f6df")
        hoop.material=mat
        ring.mesh=hoop
        ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ring.position=Vector3(4.74,1.11,-.36)
        ring.rotation.z=1.19
        add_child(ring)
    hide()
func sample(t):
    visible=t>=0 and t<4.52
    for i in get_child_count():
        var ring=get_child(i)
        var u=clampf((t-STRIKES[i>>1]-.1*(i%2))/1.08,0,1)
        ring.visible=u>0 and u<1
        ring.scale=Vector3.ONE*(.19+1.68*(1-pow(1-u,2)))
        ring.mesh.material.albedo_color.a=.72*smoothstep(0,.09,u)*(1-smoothstep(.25,1,u))
