extends RefCounted

# Reversible v0.6.9 alpha availability; no progress or settings files are written.
# Mike 12-31: Bobo is unhidden and shown as "Hermes Crab" (the id stays "bobo"). He has his own card again, with his
# existing kit, next to Flownium. He was hidden from 12-18 to 12-31. He is still the story-mode opponent as well
# (main.gd STORY_ORDER, spawned through the bobo_encounter path, which does not read this list).
const RELEASED: Array[String] = ["teknium", "doge_v2", "ggb", "turbofit", "don_v2", "witcheer", "mephisto", "bobo", "flownium", "fleety", "quark"]
# Newcomers appear once their own folder is complete (newcomers/index.gd).
static var PLAYABLE: Array[String] = _playable()
static func _playable() -> Array[String]:
    var out: Array[String] = RELEASED.duplicate()
    for id in preload("res://newcomers/index.gd").ready_ids():
        if not id in out: out.append(id)
    return out
# Mike 1-1 (v0.8): the rebuilt Doge Man ("doge_v2") and Don Piedro ("don_v2") replace the old pair for players and
# stand in their places above. The old pair are HIDDEN: no card on the select screen, not in the roster order, never
# a default pick or a Story opponent. Their ids, code, assets and tests stay, and a match can still be started with
# them from code (their own tests and other fighters' tests do), which is why available() accepts a hidden id.
const HIDDEN: Array[String] = ["doge_man", "don_piedro"]
static func active() -> bool:
    return bool(ProjectSettings.get_setting("release/v069_scope", true))
static func available(id: String) -> bool:
    return id in PLAYABLE or id in HIDDEN
static func hidden(id: String) -> bool:
    return id in HIDDEN or (preload("res://newcomers/index.gd").FIGHTERS.has(id) and not id in PLAYABLE)
static func coming_soon(id: String) -> bool:
    return false # Bobo: coming soon until 12-12, unlocked 12-12, hidden 12-18, back as Hermes Crab 12-31.
