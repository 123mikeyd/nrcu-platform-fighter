extends "res://scripts/bobo_player.gd"
# Standalone Flownium (Mike 12-16: "his own character, not a skin of Bobo").
# STEP 1 ONLY: own roster slot, own looks. Kit, movement numbers and body animation are still inherited from
# bobo_player.gd and are replaced move by move. character_id stays "bobo" so receivers, hurtboxes and hit-feel
# tables keep working until Flownium has his own entries; roster_id is what menus and results should read.
var roster_id := "flownium"
func roster_title() -> String: return "FLOWNIUM"

# Jab, backhand and sweep hit with his own drawn glove and boot (playtests/flownium-melee-04), not Bobo's claw and shin.
const MELEE_FIT := preload("res://scripts/flownium_melee_fit.gd")
const MELEE_PLANE := preload("res://scripts/scoped_planar_contacts.gd")

func glove_shape(move: String, elapsed: float, direction: float) -> ConvexPolygonShape3D:
	return MELEE_FIT.shape_at(move, elapsed, direction, look.breath)

func sweep_shape() -> ConvexPolygonShape3D:
	return MELEE_FIT.shape_at("sweep", down_a_elapsed, down_a_facing)

func sweep_contacts(q: PhysicsShapeQueryParameters3D) -> Array:
	return MELEE_PLANE.sample(self, q, 32)

# The bolt's damage core is the drawn ball, and it is checked at the muzzle too, so a close target is not skipped.
func fire_charge_shot() -> void:
	var bolt = preload("res://scripts/flownium_charge_shot.gd").new()
	place_charge_shot(bolt)
	var fx = get_node_or_null("FlowniumSpecialFx")
	if fx:
		fx.launch_at(visual_emitter("LeftHand", "neutral"), bolt.global_position)
		bolt.confirmed.connect(fx.impact_at)
	bolt.check_muzzle()

# Mike 12-18: Flownium is the light, normal-speed one; Bobo (bobo_player.gd) is the slow, harder-hitting one.
# Mike 12-19: Flownium's air attacks are Doge Man's (flownium_airs.gd), in place of the cannon airs and the flip.
# Bobo keeps his own. The cannon_airs slot is reused so bobo_player.gd's guards and cancels cover the new moves.
func _ready() -> void:
	super._ready()
	if look:
		remove_child(cannon_airs); cannon_airs.queue_free()
		cannon_airs = load("res://scripts/flownium_airs.gd").new()
		cannon_airs.name = "FlowniumAirs"
		add_child(cannon_airs)
		var fx = load("res://scripts/flownium_special_fx.gd").new() # drawn effects for his specials (Mike 12-19)
		fx.name = "FlowniumSpecialFx"
		add_child(fx)
# Mike 12-19: "fix his hurtbox first". He is hit on the body that is drawn (his own skeleton, parts fitted to his
# Default mesh in flownium_hurtbox_fit.json), not on the hidden Bobo skeleton underneath. Same hurtbox for all three looks.
func hurtbox_skeleton(): return look.target if look and is_instance_valid(look) else null
func hurtbox_fit_id() -> String: return "flownium"
func doge_airs() -> bool: return cannon_airs != null and cannon_airs.has_method("pose_owner_is_look")
func basic_attack(aim: Vector2, airborne: bool) -> void:
	if not airborne or not doge_airs():
		super.basic_attack(aim, airborne)
		return
	cancel_presentation_taunt("attack")
	if not special_move.is_empty() or (bomb_drop and bomb_drop.active) or cannon_airs.active: return
	# Same routing as Doge: up / down first, then side, then neutral.
	if aim.y < -0.1: cannon_airs.begin("up_air")
	elif aim.y > 0.1: cannon_airs.begin("down_air")
	elif absf(aim.x) > 0.1:
		facing = signf(aim.x)
		cannon_airs.begin("side_air")
	else: cannon_airs.begin("neutral_air")
func read_controls(delta: float) -> Dictionary:
	# Like Doge, he can still drift during an air attack (bobo_player.gd locks the stick for the cannon airs).
	if not doge_airs() or not cannon_airs.active: return super.read_controls(delta)
	var held = cannon_airs
	cannon_airs = null
	var input = super.read_controls(delta)
	cannon_airs = held
	return input
# Mike 12-19: "he seems to land and get stuck in a standing pose at first". Bobo's landing froze him for 11/30 s;
# Flownium keeps his ground speed through the landing like Doge, Teknium and Witcheer do.
func landing_holds_movement() -> bool: return false
func walk_speed() -> float: return MOVE_SPEED
func attack_damage_scale() -> float: return 1.0

# Mike 12-18: Side B and Up B must start quicker and be escape tools ("I could not escape Don's Ki Blasts").
# Same source animation and windows as Bobo, played faster. Each phase: [source start, source end, real seconds].
# Bobo (1x): Side B 0.60 s before it moves, 0.77 s dash at 7.0, 1.20 s end; Up B 0.57 s before lift, 1.53 s at 3.7, 1.07 s end.
const ESCAPE_PHASES := {
	"side": [[0.0, 18.0/30.0, 0.12], [18.0/30.0, 41.0/30.0, 0.55], [41.0/30.0, 77.0/30.0, 0.60]],
	"up": [[0.0, 17.0/30.0, 0.12], [17.0/30.0, 63.0/30.0, 1.00], [63.0/30.0, 95.0/30.0, 0.50]],
}
const ESCAPE_SIDE_SPEED := 11.0 # 0.55 s dash = ~6.0 units (Bobo ~5.4)
const ESCAPE_UP_SPEED := 6.0    # 1.00 s lift = ~6.0 units (Bobo ~5.7)
func special_side_speed() -> float: return ESCAPE_SIDE_SPEED
func special_up_speed() -> float: return ESCAPE_UP_SPEED
func advance_special_time(t: float, delta: float) -> float:
	if not ESCAPE_PHASES.has(special_move): return t + delta # Neutral B keeps Bobo's timing
	var left := delta
	while left > 0.0:
		var phase: Array = []
		for p in ESCAPE_PHASES[special_move]:
			if t >= p[0] and t < p[1]:
				phase = p
				break
		if phase.is_empty(): return t + left
		var rate: float = (phase[1] - phase[0]) / phase[2]
		var to_edge: float = (phase[1] - t) / rate
		if left <= to_edge: return t + left * rate
		t = phase[1]
		left -= to_edge
	return t
