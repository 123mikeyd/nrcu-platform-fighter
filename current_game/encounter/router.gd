extends RefCounted

const CUTS = {
    "doge_man": preload("res://encounter/doge_man/cut.gd"),
    "don_piedro": preload("res://encounter/don_piedro/cut.gd"),
    "turbofit": preload("res://encounter/turbofit/cut.gd"),
    "ggb": preload("res://encounter/ggb/cut.gd"),
    "witcheer": preload("res://encounter/witcheer/cut.gd"),
    "mephisto": preload("res://encounter/mephisto/cut.gd"),
}

# Called only after local menu preparation commits its frozen selection.
static func select(slots: Array, teams: bool, level: String):
    if teams or level != "debug" or slots.size() != 4: return null
    if slots[0].kind != "human" or slots[0].character != "teknium": return null
    if slots[1].kind not in ["bot", "human"]: return null
    if slots[2].kind != "empty" or slots[3].kind != "empty": return null
    return CUTS.get(slots[1].character)
