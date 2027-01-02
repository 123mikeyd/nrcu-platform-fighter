extends Node
# The sound of the fighter select page: a music bed in four stems that come in as players lock in, an announcer,
# two quiet ambience loops and a few cues. The page owns one of these and tells it what happened; nothing here
# reads the page.
#
# Music: the four stems are the same 20 seconds (8 bars), started together and looped, on the Music bus. Each has a
#   gain that moves towards 0 or 1 over STEM_FADE seconds; a stem at 0 keeps playing, silent, so it stays in step.
#     bed    always
#     pulse  once any player has confirmed a fighter on this visit
#     lyre   when at least half of the players have
#     rise   when everyone is ready (with the sash)
#   That decides which stems SHOULD play (want). A stem only STARTS its fade-in on a bar line of the loop (every
#   BAR seconds), and at most one new stem comes in per bar, in the order pulse, lyre, rise; so a human and a CPU,
#   where the first pick asks for everything at once, still hear the music build over three bars. Falling back is
#   immediate. The announcer and the cues never wait for a bar.
#   While the page plays this bed, music_director.gd holds its own menu track silent (it reads the page's
#   plays_own_music) and takes over again when the page closes.
# Announcer: one clip per key, res://assets/select_voice/<key>.ogg (or .wav, .mp3). A key with no file is silent:
#   no error, no warning. A new clip cuts the one before; "ready" waits for a fighter's name to end.
#   The announcer and the cues follow the effects volume (the SFX bus); there is no voice bus in this game.
# Everything stops when the page hides, and is stopped and let go when the page leaves the tree.
const AUDIO := "res://assets/select_audio/"
const VOICE := "res://assets/select_voice/"
const VOICE_TYPES := ["ogg", "wav", "mp3"]
const STEMS := ["music_bed", "music_pulse", "music_lyre", "music_rise"]
const STEM_FADE := 0.8
const BAR := 2.5                 # seconds: the loop is 20 s, eight bars
const CLOSE_FADE := 0.4
const STEM_DB := 0.0
const SILENT_DB := -60.0
const DUCK_DB := -5.0            # the music steps back this far while the announcer speaks
const VOICE_DB := 0.0              # Mike's clips peak at -3 dB or lower
const AMBIENCE := {"amb_brazier_loop": -12.0, "amb_temple_loop": -24.0}
# level, and the shortest time between two plays of the same cue (a sweep across the roster is not a buzz)
const CUES := {"ui_hover": [-16.0, 0.09], "ui_pick": [-8.0, 0.05], "ui_ring_flare": [-13.0, 0.05], "ui_costume": [-12.0, 0.06], "ui_ready": [-7.0, 0.25]}

var stems: Array[AudioStreamPlayer] = []
var gain := [0.0, 0.0, 0.0, 0.0]         # where each stem is now, 0 to 1
var want := [false, false, false, false] # which stems the page's state asks for
var live := [false, false, false, false] # which of those have been let in (on a bar line); the gain follows this
var bar := 0                             # the bar of the loop the bed is in, 0 to 7
var bars := 0                            # bar lines passed on this visit
var entered := []                        # [stem, bar line number, position in the loop] for each stem let in (tests read it)
var ambience: Array[AudioStreamPlayer] = []
var ambience_gain := 0.0
var voice: AudioStreamPlayer
var cues: AudioStreamPlayer
var duck := 0.0                          # 0 to 1
var on := false                          # the page is open and the bed is its music
var closing := false
var asked: Array = []                    # every announcer key asked for on this visit, in order (tests read it)
var spoken: Array = []                   # those that had a clip
var counts := {}                         # cue -> times played
var last := {}                           # cue -> when it last played (ms)
var waiting_key := ""                    # a key that waits for the clip now playing to end
var streams := {}                        # path -> stream, held while the node lives; never static

func _ready() -> void:
	for i in STEMS.size():
		var p := AudioStreamPlayer.new(); p.name = "Stem_" + STEMS[i]; p.bus = &"Music"; p.volume_db = SILENT_DB
		add_child(p); stems.append(p)
	for key in AMBIENCE:
		var p := AudioStreamPlayer.new(); p.name = "Ambience_" + key; p.bus = &"SFX"; p.volume_db = SILENT_DB
		p.set_meta("db", AMBIENCE[key]); p.set_meta("file", key)
		add_child(p); ambience.append(p)
	voice = AudioStreamPlayer.new(); voice.name = "Announcer"; voice.bus = &"SFX"; voice.volume_db = VOICE_DB
	add_child(voice)
	voice.finished.connect(_voice_finished)
	cues = AudioStreamPlayer.new(); cues.name = "Cues"; cues.bus = &"SFX"; cues.max_polyphony = 6
	add_child(cues)
	set_process(false)

func _stream(path: String) -> AudioStream:
	if not streams.has(path): streams[path] = load(path) if ResourceLoader.exists(path) else null
	return streams[path]

# ---------- the page opens and closes ----------
func open() -> bool:   # true when this is a new visit (the bed starts from its first bar)
	if on and not closing: return false
	var restart := not on
	on = true; closing = false
	set_process(true)
	if not restart: return false
	asked.clear(); spoken.clear(); waiting_key = ""
	bar = 0; bars = 0; entered.clear()
	for i in live.size(): live[i] = false
	for i in stems.size():
		var s := _stream(AUDIO + STEMS[i] + ".ogg")
		if s is AudioStreamOggVorbis: s.loop = true   # also set in the .import; a stem that does not loop would end the bed
		stems[i].stream = s
		gain[i] = 0.0; stems[i].volume_db = SILENT_DB
	# the four start on the same audio mix, so they stay sample-aligned for as long as they play
	AudioServer.lock()
	for p in stems:
		if p.stream: p.play()
	AudioServer.unlock()
	ambience_gain = 0.0
	for p in ambience:
		var s := _stream(AUDIO + str(p.get_meta("file")) + ".ogg")
		if s is AudioStreamOggVorbis: s.loop = true
		p.stream = s; p.volume_db = SILENT_DB
		if s: p.play()
	return true

func close(at_once := false) -> void:
	if not on: return
	waiting_key = ""
	voice.stop(); cues.stop()
	if at_once:
		_silence()
		return
	closing = true

func _silence() -> void:
	on = false; closing = false
	for p in stems + ambience: p.stop()
	voice.stop(); cues.stop()
	for i in gain.size(): gain[i] = 0.0; live[i] = false
	ambience_gain = 0.0; duck = 0.0
	set_process(false)

func _exit_tree() -> void:
	_silence()
	for p in stems + ambience + [voice, cues]: p.stream = null
	streams.clear()

# ---------- what the page tells it ----------
func set_progress(confirmed: int, players: int, ready: bool) -> void:
	want[0] = true
	want[1] = confirmed >= 1
	want[2] = players > 0 and confirmed * 2 >= players and confirmed >= 1
	want[3] = ready

func say(key: String, after_current := false) -> void:
	if not on or closing: return
	asked.append(key)
	if voice_path(key) == "": return             # a fighter whose clip has not arrived yet: silent
	if after_current and voice.playing:
		waiting_key = key; return
	_speak(key)

static func voice_path(key: String) -> String:
	for type in VOICE_TYPES:
		if ResourceLoader.exists(VOICE + key + "." + type): return VOICE + key + "." + type
	return ""

func _speak(key: String) -> void:
	waiting_key = ""
	var s := _stream(voice_path(key))
	if s == null: return
	voice.stop(); voice.stream = s; voice.play()
	spoken.append(key)

func _voice_finished() -> void:
	if waiting_key != "" and on and not closing: _speak(waiting_key)

func hush(key: String) -> void:   # a clip that no longer applies (the sash left before "ready" was said)
	if waiting_key == key: waiting_key = ""

func cue(kind: String) -> bool:
	if not on or closing or not CUES.has(kind): return false
	var now := Time.get_ticks_msec()
	if now - int(last.get(kind, -100000)) < int(float(CUES[kind][1]) * 1000.0): return false
	var s := _stream(AUDIO + kind + ".wav")
	if s == null: return false
	last[kind] = now
	cues.stream = s; cues.volume_db = CUES[kind][0]; cues.play()
	counts[kind] = int(counts.get(kind, 0)) + 1
	return true

func playing() -> int:   # how many players are sounding (tests: nothing may carry into a match)
	var n := 0
	for p in stems + ambience + [voice, cues]:
		if p.playing: n += 1
	return n

# ---------- every frame ----------
func _process(delta: float) -> void:
	var director = get_node_or_null("/root/MusicDirector")
	var video: bool = director != null and director.has_method("_video_playing") and director._video_playing()
	var all_out := true
	# the bed is there from the start; a stem that is no longer asked for falls away at once; one that is asked for
	# waits for the next bar line, and only the first in line (pulse, then lyre, then rise) is let in on it
	live[0] = want[0]
	for i in range(1, stems.size()):
		if not want[i]: live[i] = false
	var at := 0.0
	if stems[0].playing: at = stems[0].get_playback_position() + AudioServer.get_time_since_last_mix()
	var bar_now := int(floor(fmod(at, BAR * 8.0) / BAR))
	# The position the mixer reports can step back a few hundredths of a second from one frame to the next. Only a
	# step FORWARD is a bar line (up to four bars, to allow for a long stall), or the same line would count three times.
	if bar_now != bar and posmod(bar_now - bar, 8) > 4: bar_now = bar
	if bar_now != bar:
		bar = bar_now; bars += 1
		for i in range(1, stems.size()):
			if want[i] and not live[i]:
				live[i] = true; entered.append([i, bars, at])
				break
	for i in stems.size():
		var to := 1.0 if live[i] and not closing and not video else 0.0
		gain[i] = move_toward(gain[i], to, delta / (CLOSE_FADE if closing else STEM_FADE))
		if gain[i] > 0.0: all_out = false
	duck = move_toward(duck, 1.0 if voice.playing else 0.0, delta / (0.12 if voice.playing else 0.45))
	for i in stems.size():
		stems[i].volume_db = STEM_DB + DUCK_DB * duck + linear_to_db(maxf(gain[i], 0.001)) if gain[i] > 0.0 else SILENT_DB
	ambience_gain = move_toward(ambience_gain, 0.0 if closing else 1.0, delta / (CLOSE_FADE if closing else 1.5))
	for p in ambience:
		p.volume_db = float(p.get_meta("db")) + linear_to_db(maxf(ambience_gain, 0.001)) if ambience_gain > 0.0 else SILENT_DB
	if closing and all_out and ambience_gain <= 0.0: _silence()
