extends RefCounted

static func ids() -> Array[String]:
    if preload("res://scripts/release_scope.gd").active(): return preload("res://scripts/release_scope.gd").PLAYABLE.duplicate()
    # Newcomers join once their own folder is complete (newcomers/index.gd).
    var all: Array[String] = ["teknium", "doge_v2", "ggb", "turbofit", "don_v2", "witcheer", "mephisto", "bobo", "flownium", "fleety", "quark"]
    for id in preload("res://newcomers/index.gd").ready_ids():
        if not id in all: all.append(id)
    return all

static func display_name(id: String) -> String:
    return {"teknium": "Teknium", "doge_man": "Doge Man", "ggb": "GGB", "turbofit": "Sovthpaw", "don_piedro": "Don Piedro", "witcheer": "Witcheer", "mephisto": "Mephisto", "bobo": "Hermes Crab", "flownium": "Flownium", "fleety": "Fleety", "quark": "Quark", "nous_girl": "Nous Girl", "adolan": "Adolan", "arts_bro": "Arts Bro", "glitchwave": "Glitchwave", "gottz": "GottZ", "tinuviel": "Tinuviel", "realtimeuk": "RealtimeUK", "sahil": "Sahil", "sidbin": "Sidbin", "tunacookie": "TunaCookie", "user123321": "User123321", "gille": "Gille", "coffeeblender": "CoffeeBlender", "cthulhu": "Cthulhu", "sudonightwing": "SudoNightwing", "emo": "Emozilla", "doge_v2": "Mikey D", "don_v2": "Don Piedro Savastano"}.get(id, "Unknown")


static func palette(id: String, slot_index_zero_based: int) -> Color:
    var bases := {"teknium": 0.36, "doge_man": 0.09, "ggb": 0.60, "turbofit": 0.94, "don_piedro": 0.06, "mephisto": 0.065, "fleety": 0.43, "quark": 0.13, "nous_girl": 0.55, "adolan": 0.12, "arts_bro": 0.78, "glitchwave": 0.5, "gottz": 0.08, "tinuviel": 0.64, "realtimeuk": 0.6, "sahil": 0.75, "sidbin": 0.98, "tunacookie": 0.05, "user123321": 0.14, "gille": 0.1, "coffeeblender": 0.07, "cthulhu": 0.38, "sudonightwing": 0.58, "emo": 0.15, "doge_v2": 0.09, "don_v2": 0.06}
    var hue: float = bases.get(id, 0.36)
    return Color.from_hsv(fposmod(hue + posmod(slot_index_zero_based, 4) * 0.18, 1.0), 0.76, 0.95)
