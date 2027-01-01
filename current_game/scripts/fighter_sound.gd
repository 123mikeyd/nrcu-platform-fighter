extends Node
# One sound voice box per fighter. It listens to state the fighter already exposes (his move
# label, jump count, charge, ledge, launch) and plays original cues from assets/fighter_sfx.
# It never writes to the fighter. Confirmed hits, KOs, landings, READY/GO, the bark, the cane,
# Don's chops, beam and RKO keep the sounds they already had, so they are left out below.
# Fleety and Quark call play() themselves at the exact moment, because their kits are code-timed.

const ROOT := "res://assets/fighter_sfx/"
const VOICES := 5
const SELF_VOICED := ["fleety", "quark", "nous_girl", "adolan", "arts_bro", "glitchwave", "gottz", "tinuviel", "realtimeuk", "sahil", "sidbin", "tunacookie", "user123321", "gille", "coffeeblender", "cthulhu", "sudonightwing", "emo", "doge_v2", "don_v2"]
# label -> [cue, decibels, delay in seconds]. Several cues may be listed one after another.
const MOVES := {
	"teknium": {
		"SIDE STRIKE": ["swing_light", -13, 0.03], "UPPERCUT": ["swing_heavy", -12, 0.05], "LOW SWEEP": ["kick_swing", -12, 0.03], "CROUCH KICK": ["kick_swing", -12, 0.03],
		"AIR BACKFLIP 33-73": ["spin_swing", -12, 0.05], "AIR SUPERMAN": ["swing_heavy", -12, 0.05], "AIR NEUTRAL KICK": ["kick_swing", -12, 0.03], "AIR DOWN STAMP": ["fleety_stomp", -12, 0.05],
		"OPTIC FIRE": ["optic_fire", -7, 0], "FORCE PUSH": ["force_push", -8, 0.12], "SHADOW KICK": ["shadow_dash", -9, 0.02],
		"HOLY IGNITION": ["holy_charge", -11, 0], "HOLY BURST": ["holy_burst", -8, 0], "HOLY HAND GRENADE": ["lob", -10, 0], "REMOTE DETONATION": [], "OPTIC BLAST": [], "ELECTRIC GRAB": ["swing_light", -13, 0.05],
		"CHARGE RELEASE": ["ki_blast", -8, 0]},
	"doge_man": {
		"ROUNDHOUSE": ["kick_swing", -11, 0.14], "FLASH KICK": ["spin_swing", -11, 0.16], "SHOULDER CHECK": ["dash", -10, 0], "SUPER DOGE PUNCH": ["super_wind", -8, 0.08], "FLYING PUNCH": ["swing_heavy", -11, 0.3],
		"DOGE UP SPECIAL: FLAME UPPERCUT": ["flame_rise", -8, 0.04], "JORDAN AIR DOGE": ["dash", -11, 0.03], "COUNTER STANCE": [], "TYSON COUNTER": [], "COUNTER HOOK": [], "BARK": [],
		"AIR DROP KICK": ["kick_swing", -12, 0.06], "AIR BACKFLIP 33-73": ["spin_swing", -12, 0.05], "AIR SUPERMAN": ["swing_heavy", -12, 0.08], "SUPERMAN PUNCH": ["swing_heavy", -12, 0.08], "AIR KARATE KICK": ["kick_swing", -12, 0.05]},
	"turbofit": {
		"JAB": ["swing_light", -13, 0], "ELBOW": ["swing_light", -12, 0], "HEADBUTT": ["swing_heavy", -11, 0.04], "PIT CHECK": ["dash", -10, 0], "GUITAR SWING": ["guitar_swing", -9, 0.18],
		"GOALKEEPER KICK": ["kick_swing", -11, 0.08], "POWER CHORD": ["power_chord", -8, 0], "SOUND WAVE": ["sound_wave", -9, 0], "SNAPLINE": ["snapline", -9, 0.10], "SOUND ORB": [], "CHARGING": [], "RISING CHORD": ["power_chord", -10, 0]},
	"ggb": {
		"DOUBLE CHOMP": ["chomp", -10, 0], "SHORT STING": ["swing_light", -12, 0.03], "GUMMY UPPERCUT": ["jelly", -10, 0.05], "JELLY SWEEP": ["jelly", -11, 0.03], "BITE [REVIEW]": ["chomp", -10, 0], "GUMMY SPIN": ["spin_swing", -12, 0.03], "BUMP": ["jelly", -11, 0.03], "STINGER": ["quark_dive", -14, 0.04],
		"STICKY GOO": ["goo_shot", -9, 0], "WING GUST": ["wing_gust", -9, 0], "WING RISE / FLIP / DIVE": ["wing_gust", -10, 0], "STEEL FORM": ["steel", -9, 0], "NORMAL FORM": ["jelly", -13, 0]},
	"don_piedro": {
		"BEND STEP THREE CHEST CHOPS": [], "LEAPING RKO": [], "LEAPING RKO (v004 TRIAL)": [], "RKO": [], "RKO WHIFF": [], "RKO (TRIAL)": [], "BENCAO": [], "BEAM CHARGE AUDITION": [], "GROUND BEAM (INTERIM CAST)": [], "FINAL FLASH": [],
		"CLOTHESLINE": ["swing_heavy", -11, 0.06], "LUNGING UPPERCUT (REVIEW)": ["swing_heavy", -11, 0.12], "LEG SWEEP": ["kick_swing", -11, 0.12], "RISING UPPERCUT (PROVISIONAL)": ["swing_heavy", -12, 0.08], "DOWNWARD BICYCLE": ["spin_swing", -12, 0.06], "SINGLE HURRICANE": ["spin_swing", -11, 0.05],
		"HURRICANE KICK": ["cyclone", -9, 0], "KI BLAST": ["ki_blast", -9, 0.20], "SPIRIT BOMB (TRIAL)": ["spirit_gather", -10, 0]},
	"witcheer": {
		"CANE BOOMERANG": [], "Toss": ["coin_toss", -10, 0.10], "AirSwim": ["wing_flap", -9, 0.05], "ABSORB DANCE": ["absorb", -9, 0.05], "Vault": ["dash", -11, 0], "Boot": ["kick_swing", -11, 0.06], "Reverse": ["kick_swing", -11, 0.06], "TurnaroundKick": ["kick_swing", -11, 0.06], "Box": ["swing_light", -12, 0.03]},
	"mephisto": {
		"Barrier": ["dream_barrier", -9, 0], "SLUMBER BURST": ["slumber", -9, 0], "EmberHold": ["dream_barrier", -13, 0], "PairTeleport": ["dream_teleport", -8, 0], "PairVanish": ["dream_teleport", -8, 0], "Dream Hand": ["guardian_swipe", -10, 0.10], "ORANGE SMOKE": ["dream_teleport", -10, 0]},
	"bobo": {
		"QUICK JAB": ["servo_swing", -13, 0], "BACKHAND SWIPE": ["servo_swing", -11, 0.03], "OVERHEAD CHOP": ["swing_heavy", -10, 0.10], "PISTON UPPERCUT": ["servo_swing", -10, 0.04], "THRUSTER SHOULDER": ["dash", -9, 0], "HYDRAULIC SWEEP": ["servo_swing", -11, 0.05],
		"BOMB DROP": ["bomb_arm", -11, 0.05], "CLAW BLAST — HOLD / RELEASE": []},
}
const DEFAULT := {"witcheer": ["cane_swing", -11, 0.05], "mephisto": ["dream_swipe", -11, 0.06], "bobo": ["swing_heavy", -12, 0.05], "doge_man": ["swing_light", -13, 0.03]}

static var _bank := {}
var actor
var voices: Array[AudioStreamPlayer] = []
var held: AudioStreamPlayer
var held_cue := ""
var waiting: Array[Dictionary] = []
var next_voice := 0
var beat := 0
var counts := {}   # what was asked for, by cue: read by the tests
var was := {}

static func of(fighter: Node) -> Node:
	var found := fighter.get_node_or_null("FighterSound")
	if found: return found
	var made: Node = load("res://scripts/fighter_sound.gd").new()
	made.name = "FighterSound"
	fighter.add_child(made)
	return made

static func play(fighter: Node, cue: String, db := -10.0, delay := 0.0) -> void:
	if is_instance_valid(fighter) and fighter.is_inside_tree(): of(fighter)._ask(cue, db, delay)

static func loop(fighter: Node, cue: String, db := -12.0) -> void:
	if is_instance_valid(fighter) and fighter.is_inside_tree(): of(fighter)._hold(cue, db)

static func stop_loop(fighter: Node) -> void:
	var box := fighter.get_node_or_null("FighterSound")
	if box: box._let_go()

static func stream(cue: String) -> AudioStream:
	if not _bank.has(cue):
		var path := ROOT + cue + ".wav"
		_bank[cue] = load(path) if ResourceLoader.exists(path) else null
		if _bank[cue] == null: push_warning("Missing fighter sound: " + cue)
	return _bank[cue]

func _ready() -> void:
	actor = get_parent()
	process_physics_priority = 50   # after the fighter's own tick
	for i in VOICES + 1:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		if i < VOICES: voices.append(p)
		else: held = p
	_look()

func _ask(cue: String, db: float, delay: float) -> void:
	if delay > 0.0:
		waiting.append({"cue": cue, "db": db, "left": delay})
		return
	var sound := stream(cue)
	if sound == null: return
	counts[cue] = int(counts.get(cue, 0)) + 1
	var p := voices[next_voice]
	next_voice = (next_voice + 1) % VOICES
	beat += 1
	p.stream = sound
	p.volume_db = db
	p.pitch_scale = [1.0, 0.96, 1.035, 0.985][beat % 4]   # repeated swings are never identical
	p.play()

func _hold(cue: String, db: float) -> void:
	if held_cue == cue and held.playing: return
	var sound = stream(cue)
	if sound == null: return
	if not _bank.has(cue + "~"):
		# Play the rise once, then rock back and forth over its last part: no click, no end.
		var copy = sound.duplicate()
		if copy is AudioStreamWAV:
			var frames := int(copy.get_length() * copy.mix_rate)
			copy.loop_mode = AudioStreamWAV.LOOP_PINGPONG
			copy.loop_begin = int(frames * 0.72)
			copy.loop_end = int(frames * 0.96)
		_bank[cue + "~"] = copy
	counts[cue] = int(counts.get(cue, 0)) + 1
	held_cue = cue
	held.stream = _bank[cue + "~"]
	held.volume_db = db
	held.play()

func _let_go() -> void:
	held_cue = ""
	if held: held.stop()

func silence() -> void:
	waiting.clear()
	_let_go()

# ---------------- listening ----------------
func _look() -> Dictionary:
	var specials = actor.teknium_specials
	var magic = actor.teknium_magic
	var now := {
		"move": actor.last_move, "cooldown": actor.attack_cooldown, "jumps": actor.jumps_used, "spent": actor.recovery_spent, "charging": actor.charging,
		"launch": actor.tumble != null and actor.tumble.active, "ledge": actor.ledge_grab != null and actor.ledge_grab.active(), "back": actor.revival != null and actor.revival.phase == "arrival",
		"asleep": actor.sleep_remaining > 0, "hurt": actor.hitstun > 0,
		"laser": specials != null and specials.phase == "laser" and actor.last_move == "OPTIC BLAST", "shock": magic != null and magic.phase == "hold",
		"orb": actor.sound_orb_time > 0.0, "boost": actor.get("special_move") if actor.get("special_move") is String else "", "shot": actor.get("special_fired") == true}
	var before := was
	was = now
	return before

func _physics_process(delta: float) -> void:
	for i in range(waiting.size() - 1, -1, -1):
		waiting[i].left -= delta
		if waiting[i].left <= 0.0:
			var due: Dictionary = waiting.pop_at(i)
			_ask(due.cue, due.db, 0.0)
	var before := _look()
	if was.hurt and not before.hurt: silence()   # being hit cuts a swing that has not sounded yet
	if not actor.controls_enabled:
		if not held_cue.is_empty(): _let_go()
		return
	if was.launch and not before.launch: _ask("launch", -12, 0.03)
	if was.ledge and not before.ledge: _ask("ledge_catch", -11, 0)
	if was.back and not before.back: _ask("respawn", -13, 0)
	if was.asleep and not before.asleep: _ask("slumber", -14, 0)
	if was.jumps > before.jumps and was.jumps - before.jumps == 1 and not (was.spent and not before.spent) and not was.ledge:
		if was.jumps == 1: _ask("jump", -15, 0)
		else: _ask("wing_flap" if actor.character_id == "ggb" else "air_jump", -13, 0)
	if actor.character_id in SELF_VOICED: return
	_moves(before)
	_held(before)

func _moves(before: Dictionary) -> void:
	if was.move == "": return
	if was.move == before.move and was.cooldown <= before.cooldown + 0.10: return
	var table: Dictionary = MOVES.get(actor.character_id, {})
	var entry: Array = []
	if table.has(was.move): entry = table[was.move]
	elif was.cooldown > 0.0: entry = DEFAULT.get(actor.character_id, ["swing_light", -13, 0.03])
	for i in range(0, entry.size(), 3): _ask(entry[i], float(entry[i + 1]), float(entry[i + 2]))

# Sounds that last as long as the state does.
func _held(before: Dictionary) -> void:
	var want := ""
	var db := -13.0
	if was.laser: want = "optic_charge"
	elif was.shock: want = "electric"; db = -11.0
	elif was.orb: want = "sound_orb"
	elif was.charging and actor.character_id == "turbofit": want = "chord_charge"
	elif was.boost == "neutral_charge": want = "cannon_charge"
	if want != held_cue:
		if want == "": _let_go()
		else: _hold(want, db)
	if was.boost != before.boost and was.boost in ["side", "up"]: _ask("thruster", -9, 0.10)
	if was.shot and not before.shot: _ask("cannon_fire", -6, 0)

# Leaving mid-move must not leave a sound playing after the fighter is gone.
func _exit_tree() -> void:
	for voice in voices + [held]:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null
