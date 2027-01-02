extends Node
# Background music for every screen. Polls the current screen, crossfades between tracks,
# ducks while paused, and steps aside while a video plays (videos share the Music bus).
# Tracks: Mike's Suno songs, plus supermut's mashup -- see third_party/STAGE_AUDIO.txt.
# Track map chosen by Mike 2026-12-18. Stages pick randomly from their pool, never the same
# song twice in a row on that stage; when a song ends the next one from the pool plays.
const DIR := "res://assets/music/"
const TRACKS := {
	"title": ["dorian_waltz.mp3"],
	"menu": ["pursuit_alert.mp3"],
	"loading": ["arctic_watch.mp3"],
	"debug": ["cabinet_battle_1.mp3", "cabinet_battle_2.mp3", "arctic_watch.mp3"],
	"weaver": ["cabinet_battle_1.mp3", "cabinet_battle_2.mp3", "arctic_watch.mp3"],
	"street": ["noose_research_mashup.mp3", "nagado_daiko_rave.mp3", "cabinet_battle_1.mp3", "cabinet_battle_2.mp3"],
	"hall": ["nagado_daiko_rave.mp3"],
	"toy_room": ["matrix_freedom_run.mp3", "dorian_waltz.mp3"],
	"meadow": ["fragile_pulse_1.mp3", "fragile_pulse_2.mp3", "dorian_waltz.mp3"],
}
const STAGES := ["debug", "weaver", "street", "hall", "toy_room", "meadow"]
const FADE_SECONDS := 1.2
const BASE_DB := -4.0
const PAUSE_DUCK_DB := -12.0
const SILENT_DB := -60.0
var players: Array[AudioStreamPlayer] = []
var current := 0
var context := ""
var track := ""
var history: Array = []
var _last_on_stage := {}
var _videos: Array = []
var _poll := 0.0
var _paused := false
var _aside := false  # the fighter select page is playing its own music bed (select_audio.gd)
var _tweens := {}
var _candidate := ""
var _candidate_polls := 0
const STABLE_POLLS := 2  # a screen must hold for 2 polls (0.5 s) before the song changes

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.name = "MusicPlayer%d" % i
		p.bus = "Music"
		p.volume_db = SILENT_DB
		add_child(p)
		p.finished.connect(_on_finished.bind(p))
		players.append(p)
	get_tree().node_added.connect(_on_node_added)

# Let go of the songs on the way out, so quitting never leaves one playing.
func _exit_tree() -> void:
	for t in _tweens.values():
		if t and t.is_valid(): t.kill()
	_tweens.clear()
	for p in players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	OS.delay_msec(150)   # a few audio mixes, so the engine drops its own hold on every sound

func active_player() -> AudioStreamPlayer:
	return players[current]

func target_db() -> float:
	if _aside: return SILENT_DB
	return BASE_DB + (PAUSE_DUCK_DB if _paused else 0.0)

func _on_node_added(n: Node) -> void:
	if n is VideoStreamPlayer: _videos.append(n)

func _video_playing() -> bool:
	for v in _videos.duplicate():
		if not is_instance_valid(v): _videos.erase(v)
		elif v.is_inside_tree() and v.is_playing(): return true
	return false

func _screen() -> Node:
	var found: Node = null
	for n in get_tree().root.get_children():
		if n.scene_file_path.ends_with("/main.tscn") or n.scene_file_path.ends_with("/home.tscn") or n.scene_file_path.ends_with("/startup.tscn"):
			if not n.is_queued_for_deletion(): found = n
	return found

func detect_context() -> String:
	if _video_playing(): return ""
	var s := _screen()
	if s == null: return context
	var path := s.scene_file_path
	if path.ends_with("/startup.tscn") or path.ends_with("/home.tscn"): return "title"
	if s.get("preparing"): return "loading"
	var setup = s.get("setup")
	var story = s.get("story_panel")
	if (is_instance_valid(setup) and setup.visible) or (is_instance_valid(story) and story.visible): return "menu"
	var fighters = s.get("fighters")
	if fighters is Array and not fighters.is_empty():
		var level := str(s.get("active_level"))
		return level if TRACKS.has(level) else "debug"
	return "menu"

func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0: return
	_poll = 0.25
	var s := _screen()
	var pm = s.get("pause_menu") if s else null
	var paused_now: bool = is_instance_valid(pm) and pm.visible
	if paused_now != _paused:
		_paused = paused_now
		if track != "": _fade(active_player(), target_db())
	# Stand aside for the select page's bed: the menu track stays chosen and is held silent, like the pause duck.
	var setup = s.get("setup") if s else null
	var aside_now: bool = is_instance_valid(setup) and setup.is_visible_in_tree() and setup.get("plays_own_music") == true
	if aside_now != _aside:
		_aside = aside_now
		if track != "": _fade(active_player(), target_db())
	var c := detect_context()
	if c == context:
		_candidate_polls = 0
		return
	# Ignore one-frame flickers (e.g. the instant between match setup and loading).
	if c != _candidate:
		_candidate = c
		_candidate_polls = 1
	else:
		_candidate_polls += 1
	# Video audio takes precedence on its first poll; debounce menu transitions only.
	if c != "" and _candidate_polls < STABLE_POLLS: return
	_candidate_polls = 0
	var was := context
	context = c
	if c == "":
		_crossfade("")
		return
	var pool: Array = TRACKS[c]
	# Menus/loading keep a song that already fits; each new match on a stage picks fresh.
	if track in pool and not (c in STAGES and was != c): return
	_crossfade(_pick(c, pool))

func _pick(c: String, pool: Array) -> String:
	var options := pool.duplicate()
	if options.size() > 1 and _last_on_stage.get(c, "") in options: options.erase(_last_on_stage[c])
	var choice: String = options[randi() % options.size()]
	_last_on_stage[c] = choice
	return choice

func _crossfade(next: String) -> void:
	var old := active_player()
	_fade(old, SILENT_DB, true)
	track = next
	history.append({"context": context, "track": next})
	if next == "": return
	current = 1 - current
	var p := active_player()
	p.stream = load(DIR + next)
	p.volume_db = SILENT_DB
	p.play()
	_fade(p, target_db())

func _fade(p: AudioStreamPlayer, db: float, stop_after := false) -> void:
	# Kill any fade still running on this player, so an old fade-out can't stop a new song.
	var old_t = _tweens.get(p)
	if old_t and old_t.is_valid(): old_t.kill()
	var t := create_tween()
	_tweens[p] = t
	t.tween_property(p, "volume_db", db, FADE_SECONDS)
	if stop_after: t.tween_callback(p.stop)

func _on_finished(p: AudioStreamPlayer) -> void:
	if p != active_player() or context == "": return
	var pool: Array = TRACKS.get(context, [])
	if pool.is_empty(): return
	var next := track if pool.size() == 1 else _pick(context, pool)
	if next == track:
		p.play()
	else:
		_crossfade(next)
