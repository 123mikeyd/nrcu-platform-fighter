extends RefCounted
# Non-contact challenge: one uncut native Barrier gesture, never enter move logic.
var actor
var view
var serial=0
var active=false
var duration=0.0
var elapsed=0.0
func setup(f):actor=f
func begin(_summon):
    view=actor._visual_root.get_node("MephistoVisual")
    duration=view.native_catalog.Barrier.seconds
    active=true
    serial+=1
    return present()
func present():
    view.native_skeleton.clear_bones_global_pose_override()
    view.show_native_girl(actor.facing)
    view.native_pose("Barrier",elapsed)
    view.locomotion_state=""
    return true
func clear(_reason=""):
    active=false
