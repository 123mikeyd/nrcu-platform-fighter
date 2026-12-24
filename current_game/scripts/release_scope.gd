extends RefCounted

# Reversible v0.6.9 alpha availability; no progress or settings files are written.
# Mike 12-18: Flownium takes Bobo's select-screen slot. Bobo stays registered (CHARACTERS, scenes, kit) but is
# HIDDEN: never on the select screen, never unlockable, never picked at random. He stays the story-mode opponent
# (main.gd STORY_ORDER, spawned through the bobo_encounter path, which does not read this list).
const PLAYABLE: Array[String] = ["teknium", "doge_man", "ggb", "turbofit", "don_piedro", "witcheer", "mephisto", "flownium", "fleety", "quark"]
const HIDDEN: Array[String] = ["bobo"]
static func active() -> bool:
    return bool(ProjectSettings.get_setting("release/v069_scope", true))
static func available(id: String) -> bool:
    return id in PLAYABLE
static func hidden(id: String) -> bool:
    return id in HIDDEN
static func coming_soon(id: String) -> bool:
    return false # Bobo: coming soon until 12-12, unlocked 12-12, hidden 12-18 (see HIDDEN).
