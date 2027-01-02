extends SceneTree
var failures := 0
const RELEASED = ["teknium", "doge_v2", "ggb", "turbofit", "don_v2", "witcheer", "mephisto", "bobo", "flownium", "fleety", "quark", "nous_girl"]
func check(ok: bool, text: String):
 if not ok: failures += 1; printerr("FAIL: " + text)
 else: print("ok ", text)
func _initialize(): call_deferred("run")
# The example of an unfinished fighter is picked at run time: the first newcomer registered in
# newcomers/index.gd that has no fighter.gd yet. A fixed name goes stale the day that fighter's kit lands.
func unbuilt_newcomer() -> String:
 var index = load("res://newcomers/index.gd")
 for id in index.FIGHTERS:
  if not index.has(id): return id
 return ""
func run():
 var unbuilt := unbuilt_newcomer()
 var ghost := unbuilt if unbuilt != "" else "unknown"   # stands in for the unfinished fighter in the checks below
 print("unfinished-fighter example: ", unbuilt if unbuilt != "" else "none registered, using an unknown id; stale-selection step skipped")
 var U = load("res://scripts/unlocks.gd")
 U.path_override = "user://availability_scratch.json"
 var file = FileAccess.open(U.path_override, FileAccess.WRITE)
 file.store_string('{"unlocked":["bobo"],"story_clears":99,"custom_setting":"keep"}');file.close()
 var before = FileAccess.get_file_as_bytes(U.path_override)
 for dev in [false, true]:
  root.get_node("DevMode").enabled = dev
  for id in RELEASED: check(U.is_playable(id), "released fighter available: " + id)
  for id in [ghost, "unknown"]: check(not U.is_playable(id), "unavailable even with save/dev: " + id) # ghost: a newcomer whose kit is not built yet (this was sidbin until his kit was built; only emo and sudonightwing are left, so change it again when they are built)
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
 check(not arena.setup.tiles.has(ghost), "unfinished newcomer has no card")
 check(arena.setup.tiles["bobo"].get_node("Name").text.to_upper() == "HERMES CRAB", "Bobo's card is named Hermes Crab")
 # Mike 1-1: the rebuilt Doge Man (doge_v2) and Don Piedro (don_v2) replace the old pair (doge_man, don_piedro) for players.
 var scope = load("res://scripts/release_scope.gd")
 for swap in [["doge_man", "doge_v2", "MIKEY D"], ["don_piedro", "don_v2", "DON PIEDRO SAVASTANO"]]:
  check(scope.hidden(swap[0]) and not arena.setup.tiles.has(swap[0]) and not swap[0] in load("res://scripts/roster.gd").ids(), "old fighter hidden: no card, not in the roster: " + swap[0])
  check(arena.setup.tiles[swap[1]].get_node("Name").text.to_upper() == swap[2], "the rebuilt fighter's card carries the plain name: " + swap[2])
  check(arena.setup.ORDER.filter(func(id): return arena.setup.display_name(id).to_upper() == swap[2]).size() == 1, "exactly one card named " + swap[2])
 check(arena.setup.ORDER.find("doge_v2") == 1 and arena.setup.ORDER.find("don_v2") == 7, "the rebuilt pair stand in the old pair's places")
 check(arena.Config.default_slots().all(func(s): return not scope.hidden(s.character)) and arena.Config.default_slots()[1].character == "doge_v2", "no hidden fighter in the default line-up; the default opponent is the rebuilt Doge Man")
 var from_code = arena.Config.default_slots(); from_code[1].character = "doge_man"; from_code[2].character = "don_piedro"
 for s in from_code: s.costume = arena.Config.default_costume(s.character)
 check(arena.Config.validate(from_code, false).is_empty(), "a match with the hidden old pair can still be started from code (their own tests do)")
 for id in RELEASED: check(arena.setup.tiles.has(id) and not arena.setup.tiles[id].disabled, "card selectable: " + id)
 arena.open_story();check(not arena.story_panel.visible, "legacy Story opener blocked in release")
 var selected = arena.setup.rows[0].character
 if unbuilt != "": selected.select(arena.Config.CHARACTERS.find(unbuilt))
 arena.setup._refresh()
 check(selected.get_selected_metadata() in RELEASED, "stale unfinished-fighter choice falls back without save mutation")
 var slots = arena.Config.default_slots()
 for kind in ["human", "bot"]:
  slots[0].kind = kind;slots[0].character = ghost
  check(not arena.Config.validate(slots, false).is_empty(), "unfinished fighter excluded from " + kind + " validation")
  slots[0].character = "bobo"
  check(arena.Config.validate(slots, false).is_empty(), "Hermes Crab accepted by " + kind + " validation")
 check(FileAccess.get_file_as_bytes(U.path_override) == before, "menu fallback preserves saved bytes")
 arena.queue_free();await process_frame
 if failures == 0: print("V069_AVAILABILITY_COMPLETE")
 quit(1 if failures else 0)
