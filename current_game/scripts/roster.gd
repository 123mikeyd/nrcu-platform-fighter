extends RefCounted

static func ids() -> Array[String]:
    if preload("res://scripts/release_scope.gd").active(): return preload("res://scripts/release_scope.gd").PLAYABLE.duplicate()
    return ["teknium", "doge_man", "ggb", "turbofit", "don_piedro", "witcheer", "mephisto", "bobo", "flownium", "fleety", "quark"]

static func display_name(id: String) -> String:
    return {"teknium": "Teknium", "doge_man": "Doge Man", "ggb": "GGB", "turbofit": "Turbofit", "don_piedro": "Don Piedro", "witcheer": "Witcheer", "mephisto": "Mephisto", "bobo": "Bobo", "flownium": "Flownium", "fleety": "Fleety", "quark": "Quark"}.get(id, "Unknown")


static func palette(id: String, slot_index_zero_based: int) -> Color:
    var bases := {"teknium": 0.36, "doge_man": 0.09, "ggb": 0.60, "turbofit": 0.94, "don_piedro": 0.06, "mephisto": 0.065, "fleety": 0.43, "quark": 0.13}
    var hue: float = bases.get(id, 0.36)
    return Color.from_hsv(fposmod(hue + posmod(slot_index_zero_based, 4) * 0.18, 1.0), 0.76, 0.95)
