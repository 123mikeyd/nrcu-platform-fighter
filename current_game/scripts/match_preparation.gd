extends Node


var pending: Array[String] = []
var held: Dictionary = {}
var desired: Array[String] = []
var failures: Array[String] = []
func select_resources(slots: Array, level: String) -> void:
 var paths: Array[String] = []
 if level == "weaver":paths.append("res://assets/stages/hermes_weaver/repair_weaver.glb")
 for slot in slots:
  if slot.kind == "empty":continue
  var id: String=slot.character
  var costume: String=str(slot.get("costume","01"))
  var dir="res://assets/costumes/"+id+"/"

  match id:
   "teknium":paths.append(dir+costume+"_"+{"01":"Burgundy_Charcoal","02":"Midnight_Violet","03":"Emerald_Forest","04":"Tangerine_Eggshell"}.get(costume,"Burgundy_Charcoal")+".png")
   "doge_man":
    paths.append(dir+costume+"_"+{"01":"Original","02":"Midnight","04":"Emerald","07":"Obsidian"}.get(costume,"Original")+".png")
    paths.append("res://assets/doge_man/doge_krool_v002.tres")
   "turbofit":paths.append(dir+costume+"_albedo.png")
   "ggb":
    paths.append(dir+costume+"/Baked_BaseColor.png")
    paths.append(dir+costume+"/Baked_MetallicRoughness.png")
   "flownium":   # his own fighter: the three bodies of Suit Up, nothing of Bobo's
    for body in [1,2,3]:paths.append("res://assets/flownium/flownium_stage%d.glb"%body)
   "bobo","flownium":
    # Flownium's GLB follows the shared Bobo rig. Its hidden base still loads Bobo 01 materials.
    dir="res://assets/costumes/bobo/"
    var look = preload("res://scripts/flownium_look.gd")
    paths.append("res://assets/bobo/bobo.glb")
    if look.has_model(costume):
     paths.append(look.table().looks[costume].scene)
     costume = "01"
    paths.append(dir+costume+"/Bobo_"+costume+"_Albedo.png")
    paths.append(dir+costume+"/Bobo_"+costume+"_MetalRough.png")
 desired.assign(paths)
 failures.clear()
 for path in held.keys():
  if path not in desired:held.erase(path)
 for path in desired:
  if held.has(path) or path in pending:continue
  if ResourceLoader.load_threaded_request(path)==OK:pending.append(path)
  else:failures.append(path)
func is_ready() -> bool:
 for path in desired:
  if not held.has(path):return false
 return true
func _process(_delta):
 for i in range(pending.size()-1,-1,-1):
  var path=pending[i]
  var state=ResourceLoader.load_threaded_get_status(path)
  if state==ResourceLoader.THREAD_LOAD_LOADED:
   var resource=ResourceLoader.load_threaded_get(path)
   if path in desired:held[path]=resource
   pending.remove_at(i)
  elif state in [ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
   if path in desired:failures.append(path)
   pending.remove_at(i)
func _exit_tree():
 for path in pending:
  if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
   ResourceLoader.load_threaded_get(path)
 pending.clear()
 held.clear()
