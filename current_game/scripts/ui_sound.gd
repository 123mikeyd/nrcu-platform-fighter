extends Node
# Menu sounds for every button in the game. The title screen already had its own.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_meet)

var _player: AudioStreamPlayer
var _last := 0
var counts := {}

func _meet(node: Node) -> void:
	if not node is BaseButton: return
	_wire.call_deferred(node)

func _wire(button) -> void:
	if not is_instance_valid(button) or button.has_meta("ui_sound"): return
	for p in _parents(button):
		if p.get_script() and p.get_script().resource_path.ends_with("/home.gd") and not _settings_inside(button): return
	button.set_meta("ui_sound", true)
	button.mouse_entered.connect(func(): if not button.disabled: say("ui_move"))
	button.focus_entered.connect(func(): say("ui_move"))
	button.pressed.connect(func(): say("ui_back" if _leaves(button) else "ui_pick"))

func _parents(node: Node) -> Array:
	var out := []
	var p := node.get_parent()
	while p:
		out.append(p)
		p = p.get_parent()
	return out

func _settings_inside(button: Node) -> bool:
	for p in _parents(button):
		if p.name in ["SettingsPage", "HelpPage"]: return true
	return false

static func _leaves(button) -> bool:
	var words := (str(button.name) + " " + str(button.get("text"))).to_lower()
	for word in ["back", "cancel", "quit", "remove", "resume"]:
		if word in words: return true
	return false

func say(cue: String) -> void:
	var now := Time.get_ticks_msec()
	if cue == "ui_move" and now - _last < 60: return   # a press or a fast sweep is one sound, not five
	_last = now
	counts[cue] = int(counts.get(cue, 0)) + 1
	if not is_instance_valid(_player):
		_player = AudioStreamPlayer.new()
		_player.bus = &"SFX"
		_player.max_polyphony = 3
		add_child(_player)
	_player.stream = load("res://assets/fighter_sfx/%s.wav" % cue)
	_player.volume_db = -14.0 if cue == "ui_move" else -10.0
	_player.play()

# Quitting on a click must not leave its sound playing. MusicDirector then waits one audio mix.
func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.stop()
		_player.stream = null
