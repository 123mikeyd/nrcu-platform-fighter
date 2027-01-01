extends "res://newcomers/rig_poses.gd"
## Nous Girl in the Hermes armour (costume 05). The same poses on the same bones as her other costumes, plus:
## no skirt to swing (the armour has none; the skirt bones stay in the skeleton so both bodies share one), and the caduceus.
## While she stands at rest her right hand holds the staff instead of resting on her headphones; in every move, in the
## air, crouched, hit or on a ledge the staff is put away and her bones are exactly those of the other costumes.
var staff = preload("res://newcomers/nous_girl/staff.gd").new()

func setup(a) -> void:
	super(a)
	skirt = null
	staff.setup(sk)
	staff.foot = staff.MATCH_FOOT; staff.lean = staff.MATCH_LEAN

# Her feet, turned the way her body is turned (the taunt turns her toward the camera, and the staff turns with her).
func frame() -> Transform3D:
	return (actor.model.get_parent() as Node3D).global_transform * Transform3D(Basis(Vector3.UP, actor.model.rotation.y - PI * 0.5), Vector3.ZERO)

func taunting() -> bool:
	return actor.accepted_taunt != null and actor.accepted_taunt.active

func _write(p: Dictionary) -> void:
	super(p)
	var resting: bool = actor.is_grounded() and _now == "" and absf(actor.velocity.x) < 0.5 and squat <= 0.0 and dip <= 0.0 and ouch <= 0.0 \
		and actor.hitstun <= 0.0 and not (actor.tumble != null and actor.tumble.active) and not actor.crouch_held
	staff.advance(_dt, resting, taunting())
	staff.place(frame())
