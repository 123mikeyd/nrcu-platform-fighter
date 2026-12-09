extends Node

const DEFAULTS = {"master":1.0,"music":1.0,"sfx":1.0,"master_mute":false,"music_mute":false,"sfx_mute":false,"msaa":0,"shake":true}
var values: Dictionary = DEFAULTS.duplicate()
var path_override := ""
var last_save_error := OK
func _ready():
 process_mode = Node.PROCESS_MODE_ALWAYS
 for bus in ['Music','SFX']:
  if AudioServer.get_bus_index(bus) < 0:
   AudioServer.add_bus()
   AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
   AudioServer.set_bus_send(AudioServer.bus_count-1,'Master')
 get_tree().node_added.connect(route_audio)
 load_settings()
func path() -> String:
 return path_override if not path_override.is_empty() else DevMode.SETTINGS_PATH
func sanitized(key: String, value):
 if key in ['master','music','sfx']:
  if not (value is float or value is int) or not is_finite(float(value)): return DEFAULTS[key]
  return clampf(float(value),0,1)
 if key == 'msaa': return value if value is int and value in [0,1,2,3] else DEFAULTS[key]
 return value if value is bool else DEFAULTS[key]
func load_settings():
 var cfg=ConfigFile.new()
 cfg.load(path())
 for key in DEFAULTS: values[key]=sanitized(key,cfg.get_value('settings_v1',key,DEFAULTS[key]))
 apply()
func save():
 var cfg=ConfigFile.new()
 cfg.load(path())
 cfg.set_value('settings_v1','version',1)
 for key in DEFAULTS: cfg.set_value('settings_v1',key,values[key])
 last_save_error=cfg.save(path())
func set_value(key: String, value):
 if not DEFAULTS.has(key): return
 values[key]=sanitized(key,value)
 apply()
 save()
func reset_settings():
 values=DEFAULTS.duplicate()
 apply()
 save()
func apply():
 for key in ['master','music','sfx']:
  var idx=AudioServer.get_bus_index(key.capitalize() if key != 'sfx' else 'SFX')
  AudioServer.set_bus_volume_linear(idx,values[key])
  AudioServer.set_bus_mute(idx,values[key+'_mute'])
 get_tree().root.msaa_3d=values.msaa
func route_audio(node: Node):

 if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
  if node.bus == 'Master': node.bus='SFX'
 elif node is VideoStreamPlayer:
  node.bus='Music'
