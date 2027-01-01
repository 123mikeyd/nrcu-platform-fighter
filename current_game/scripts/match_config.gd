extends RefCounted

const CHARACTERS := ["teknium", "doge_v2", "ggb", "turbofit", "don_v2", "witcheer", "mephisto", "bobo", "flownium", "fleety", "quark", "nous_girl", "adolan", "arts_bro", "glitchwave", "gottz", "tinuviel", "realtimeuk", "sahil", "sidbin", "tunacookie", "user123321", "gille", "coffeeblender", "cthulhu", "sudonightwing", "emo", "doge_man", "don_piedro"]
const NAMES := ["Teknium", "Mikey D", "GGB", "Sovthpaw", "Don Piedro Savastano", "Witcheer", "Mephisto", "Hermes Crab", "Flownium", "Fleety", "Quark", "Nous Girl", "Adolan", "Arts Bro", "Glitchwave", "GottZ", "Tinuviel", "RealtimeUK", "Sahil", "Sidbin", "TunaCookie", "User123321", "Gille", "CoffeeBlender", "Cthulhu", "SudoNightwing", "Emozilla", "Doge Man", "Don Piedro"]
const DIFFICULTIES := ["easy", "normal", "hard"]
const PLAYER_COLORS := [Color("ed6868"), Color("74b9e5"), Color("edc16d"), Color("8eccad")]
const COSTUMES := {
    "quark": ["01", "02", "03", "04"],
    "flownium": ["01", "02", "03", "04"],
    "mephisto": ["01", "02", "03", "04"],
    "turbofit": ["01", "02", "03", "04"],
    "teknium": ["01", "02", "03", "04"],
    "ggb": ["01", "02", "03", "05", "06", "07"],
    "witcheer": ["01", "02", "03", "04"],
    "bobo": ["01", "02", "03", "04"],
    "doge_man": ["01", "02", "04", "07"],
}

const COSTUME_NAMES := {
    "quark": {"01":"Original", "02":"Jade Council", "03":"Crimson Order", "04":"Sapphire Sage"},
    "flownium": {"01":"Original", "02":"Solar Flare", "03":"Tidal Reactor", "04":"Gold Standard"},
    "mephisto": {"01":"Original", "02":"Blood Moon", "03":"Frozen Soul", "04":"Celestial Shadow"},
    "turbofit": {"01":"Black Russet", "02":"Midnight Indigo", "03":"Tangerine Denim", "04":"Swamp Moss"},
    "teknium": {"01":"Burgundy Charcoal", "02":"Midnight Violet", "03":"Emerald Forest", "04":"Tangerine Eggshell"},
    "ggb": {"01":"Original", "02":"Candy Cyan", "03":"Orchid Pink", "05":"Amber Honey", "06":"Royal Blue", "07":"Warm Berry"},
    "witcheer": {"01":"Burgundy Burnt Oak", "02":"Midnight Violet", "03":"Emerald Forest", "04":"Mango Eggshell"},
    "bobo": {"01":"Dark Cherry", "02":"Mango Tangerine", "03":"Royal Electric", "04":"Icy Pearl Cobalt"},
    "doge_man": {"01":"Original", "02":"Midnight", "04":"Emerald", "07":"Obsidian"},
}

# Newcomers declare their costumes in newcomers/index.gd ("costumes"); everyone else is listed above.
static func costume_name(character: String, costume: String) -> String:
    var look: Dictionary = preload("res://newcomers/index.gd").costume(character, costume)
    return str(look.name) if look.has("name") else COSTUME_NAMES.get(character, {}).get(costume, "Original")

static func costume_portrait(character: String, costume: String) -> String:
    return "res://assets/costume_previews/%s_%s.png" % [character, costume]

static func costume_ids(character: String) -> Array:
    var looks: Array = preload("res://newcomers/index.gd").costumes(character)
    if not looks.is_empty(): return looks.map(func(look): return look.id)
    return COSTUMES.get(character, ["01"]).duplicate()

static func default_costume(character: String) -> String:
    return costume_ids(character)[0]

static func valid_costume(character: String, costume: String) -> bool:
    return costume in costume_ids(character)

static func default_slots() -> Array:
    var slots: Array = []
    for i in range(4):
        slots.append({"kind": "human" if i == 0 else "bot", "character": CHARACTERS[i], "costume": default_costume(CHARACTERS[i]), "team": i % 2, "difficulty": "normal", "device": -1})
    return slots

static func validate(slots: Array, teams: bool) -> String:
    if slots.size() != 4:
        return "Configure exactly four slots; unused slots can be Empty."
    var active := 0
    var sides: Array = []
    var devices: Array = []
    for i in range(slots.size()):
        var slot: Dictionary = slots[i]
        if slot.get("kind", "") not in ["empty", "human", "bot"]:
            return "Choose Human, Bot, or Empty for every slot."
        if slot.kind == "empty":
            continue
        active += 1
        if preload("res://scripts/release_scope.gd").active() and not preload("res://scripts/release_scope.gd").available(str(slot.get("character", ""))):
            return "That fighter is not available in this alpha."
        if slot.get("character", "") not in CHARACTERS:
            return "Choose a valid character."


        if slot.has("costume") and not valid_costume(slot.character, str(slot.costume)):
            return "Choose a valid costume."
        if slot.get("difficulty", "") not in DIFFICULTIES:
            return "Choose Easy, Normal, or Hard bot difficulty."
        if slot.get("team", -1) not in [0, 1]:
            return "Choose team A or B."
        if slot.team not in sides:
            sides.append(slot.team)
        if slot.kind == "human":
            var device: int = slot.get("device", -1)
            if device < 0 and i > 1:
                return "P3/P4 humans need a connected gamepad; or choose Bot/Empty."
            if device >= 0:
                if device in devices:
                    return "Each human needs a different gamepad."
                if device not in Input.get_connected_joypads():
                    return "Selected gamepad is disconnected."
                devices.append(device)
    if active < 2:
        return "Choose at least two active fighters."
    if teams and (active < 3 or sides.size() < 2):
        return "Teams need at least three fighters and both teams represented."
    return ""
