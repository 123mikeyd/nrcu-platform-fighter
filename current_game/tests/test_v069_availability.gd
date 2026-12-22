extends SceneTree
var failures := 0
const RELEASED = ["teknium", "doge_man", "ggb", "turbofit", "don_piedro", "witcheer", "mephisto", "flownium"]
func check(ok: bool, text: String):
 if not ok: failures += 1; printerr("FAIL: " + text)
 else: print("ok ", text)
func _initialize(): call_deferred("run")
func run():
 var U = load("res://scripts/unlocks.gd")
 U.path_override = "user://availability_scratch.json"
 var file = FileAccess.open(U.path_override, FileAccess.WRITE)
 file.store_string('{"unlocked":["bobo"],"story_clears":99,"custom_setting":"keep"}');file.close()
 var before = FileAccess.get_file_as_bytes(U.path_override)
 for dev in [false, true]:
  root.get_node("DevMode").enabled = dev
  for id in RELEASED: check(U.is_playable(id), "released fighter available: " + id)
  for id in ["bobo", "unknown"]: check(not U.is_playable(id), "unavailable even with save/dev: " + id)
 check(FileAccess.get_file_as_bytes(U.path_override) == before, "availability does not rewrite saved progress/settings")
 var home = load("res://scenes/home.tscn").instantiate();root.add_child(home)
 await process_frame
 check(home.buttons.story.disabled and "Coming later" in home.buttons.story.text, "Story explicitly disabled")
 home.enter_game("story")
 check(not home.pending, "direct Story entry blocked")
 check(not home.buttons.play.disabled and not home.buttons.help.disabled, "Local Match and guide reachable")
 home.queue_free();await process_frame
 var arena = load("res://scenes/main.tscn").instantiate();root.add_child(arena)
 await process_frame
 check(not arena.setup.tiles.has("bobo"), "Bobo has no separate card")
 check(arena.setup.tiles.has("flownium") and not arena.setup.tiles.flownium.disabled, "Flownium card selectable")
 check(arena.Config.fighter_id("flownium", "01") == "bobo" and arena.Config.fighter_id("flownium", "suit") == "flownium", "only the fourth look plays as Bobo")
 arena.open_story();check(not arena.story_panel.visible, "legacy Story opener blocked in release")
 var selected = arena.setup.rows[0].character
 arena.setup._refresh()
 check(selected.get_selected_metadata() in RELEASED, "default choice is a released fighter")
 var slots = arena.Config.default_slots()
 for kind in ["human", "bot"]:
  slots[0].kind = kind;slots[0].character = "bobo"
  check(not arena.Config.validate(slots, false).is_empty(), "Bobo excluded from " + kind + " validation")
 check(FileAccess.get_file_as_bytes(U.path_override) == before, "menu fallback preserves saved bytes")
 arena.queue_free();await process_frame
 if failures == 0: print("V069_AVAILABILITY_COMPLETE")
 quit(1 if failures else 0)
