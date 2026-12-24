extends Node
# Joins Arts Bro's VS screen (public PR #8) to this game's match preparation.
# The screen opens over the menu while the match loads and builds behind it.
# After match_ready() it closes, and `covered` fires at full ink cover so the
# match starts underneath. Any problem returns null and the match simply starts.
signal covered

const Request = preload("res://scripts/vs_presentation_request.gd")
const Screen = preload("res://scripts/vs_screen.gd")

var screen: CanvasLayer
var is_covered := false
var _ready_to_go := false
var _skip := false
var _armed := false   # the press that started the match must be let go first

static func records(slots: Array) -> Array:
	var out: Array = []
	for i in slots.size():
		if slots[i].kind == "empty": continue
		var id: String = slots[i].character
		var look := id + "_" + str(slots[i].get("costume", ""))
		if Screen.supports_fighter(look): id = look   # Flownium's other looks have their own art
		out.append(Request.record(i, id, int(slots[i].get("team", 0)), 0))
	return out

static func plan_for(slots: Array, teams: bool) -> Dictionary:
	var rec := records(slots)
	for r in rec:
		if not Screen.supports_fighter(r.fighter_id): return {"ok": false, "reason": "no art for " + r.fighter_id}
	return Request.plan(rec, "debug", teams)   # his ink backdrop replaces the stage picture

static func begin(host: Node, slots: Array, teams: bool) -> Node:
	var plan := plan_for(slots, teams)
	if not plan.get("ok", false): return null
	var me: Node = load("res://scripts/vs_intro.gd").new()
	me.name = "VsIntro"
	host.add_child(me)
	me.screen = load("res://scenes/vs_screen.tscn").instantiate()
	me.screen.layer = 95   # above the "Preparing match" cover
	me.add_child(me.screen)
	me.screen.transition_cover_reached.connect(me._on_cover)
	me.screen.exit_finished.connect(me.queue_free)
	if not me.screen.start_presentation(plan):
		me.free()
		return null
	me.screen._step_ink_entry(0.0)   # hold the menu picture from the very first frame
	return me

func entering() -> bool:
	return screen.state() == "entry"

func match_ready() -> void:
	_ready_to_go = true
	screen.signal_match_ready()

func _on_cover() -> void:
	is_covered = true
	covered.emit()

func _process(_delta: float) -> void:
	var down := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	for pad in Input.get_connected_joypads():
		down = down or Input.is_joy_button_pressed(pad, JOY_BUTTON_A) or Input.is_joy_button_pressed(pad, JOY_BUTTON_START)
	if not down: _armed = true
	elif _armed: _skip = true
	# A skip pressed during loading is kept and used as soon as the match is built.
	if _skip and _ready_to_go and screen.state() == "hold": screen._begin_exit()

func _exit_tree() -> void:
	# Cancelled from the menu: release whoever is waiting for the cover.
	if not is_covered: _on_cover()
