extends Node

const ROOT := "res://assets/local_audio_polish/"
var effects: AudioStreamPlayer
var voice: AudioStreamPlayer
var last: Dictionary = {}
var counts: Dictionary = {}
static func bank(host: Node):
 var b = host.get_node_or_null("LocalAudioPolish")
 if b == null:
  b = load("res://scripts/local_audio_polish.gd").new()
  b.name = "LocalAudioPolish"
  host.add_child(b)
 return b
static func stop_owned(host: Node):
 var b = host.get_node_or_null("LocalAudioPolish")
 if b: b.stop()
func _ready():
 effects = AudioStreamPlayer.new();effects.bus="SFX";effects.max_polyphony=4;add_child(effects)
 voice = AudioStreamPlayer.new();voice.bus="SFX";voice.max_polyphony=1;voice.volume_db=-7;add_child(voice)
func cue(kind: String, cooldown: float = 0.10) -> bool:
 var now: float = Time.get_ticks_msec()/1000.0
 if now-float(last.get(kind,-100.0)) < cooldown: return false
 var stream = load(ROOT+kind+".wav")
 if stream == null: return false
 last[kind]=now
 effects.stream=stream;effects.volume_db=-8;effects.play()
 counts[kind]=int(counts.get(kind,0))+1
 return true
var rko_hit_played:=false
func rko_voice(file:String):


 var old=get_tree().get_meta("active_rko_voice_owner") if get_tree().has_meta("active_rko_voice_owner") else null
 if is_instance_valid(old) and old!=self:old.voice.stop()
 get_tree().set_meta("active_rko_voice_owner",self)
 voice.stop()
 voice.stream=load(ROOT+file)
 voice.play()
func rko_launch():
 rko_hit_played=false
 rko_voice("rko_takeoff_APPROVED_0.91-2.65.wav")
 counts["rko_takeoff"]=int(counts.get("rko_takeoff",0))+1
func rko_success():
 if rko_hit_played:return
 rko_hit_played=true
 cue("slam",0.2)
 rko_voice("rko_hit_APPROVED_2.67-4.33.wav")
 counts["rko_voice"]=int(counts.get("rko_voice",0))+1
func stop_move():
 if voice:voice.stop()
 if effects and effects.stream and effects.stream.resource_path.get_file() in ["slam.wav","beam.wav"]:effects.stop()
func stop():
 if effects:effects.stop()
 if voice:voice.stop()
static func shared_hit(victim, source, damage: float, knockback: float):
 if is_instance_valid(source):
  var kit=source.get("don_selected_kit")
  if kit and kit.active and kit.move in ["neutral","rko","beam"]:return
  var counter=source.get("doge_counter")
  if counter and counter.phase == "hook":return
 bank(victim).cue("heavy" if damage>=10.0 or knockback>=8.0 else "light",0.07)
