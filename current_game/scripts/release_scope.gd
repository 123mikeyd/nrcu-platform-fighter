extends RefCounted

# Reversible v0.6.9 alpha availability; no progress or settings files are written.
const PLAYABLE: Array[String] = ["teknium", "doge_man", "ggb", "turbofit", "don_piedro", "witcheer", "mephisto", "flownium"]
static func active() -> bool:
    return bool(ProjectSettings.get_setting("release/v069_scope", true))
static func available(id: String) -> bool:
    return id in PLAYABLE
static func coming_soon(id: String) -> bool:
    return false # Bobo unlocked for versus on 2026-12-12 at Mike's request (was: active() and id == "bobo"). Story stays off.
