extends RefCounted
# Every newcomer. A fighter joins the game as soon as newcomers/<id>/fighter.gd exists; its
# folder holds everything it needs, so nobody has to edit the shared roster files:
#   fighter.gd  moves.json  poses.gd  <id>.glb   required
#   taunt.gd    const DATA := {duration, line, prefix, spine, head, neck, keys}  (see posed_taunt.gd)
#   ledge.gd    const DATA := {...}   optional, see procedural_ledge.gd
const FIGHTERS := {
	"nous_girl": {"name": "Nous Girl", "script": "res://newcomers/nous_girl/fighter.gd", "model": "res://newcomers/nous_girl/nous_girl.glb", "hue": 0.55, "cushion": "ring"},
	"adolan": {"name": "Adolan", "script": "res://newcomers/adolan/fighter.gd", "model": "res://newcomers/adolan/adolan.glb", "hue": 0.12, "cushion": "puff"},
	"arts_bro": {"name": "Arts Bro", "script": "res://newcomers/arts_bro/fighter.gd", "model": "res://newcomers/arts_bro/arts_bro.glb", "hue": 0.78, "cushion": "whoosh"},
	"glitchwave": {"name": "Glitchwave", "script": "res://newcomers/glitchwave/fighter.gd", "model": "res://newcomers/glitchwave/glitchwave.glb", "hue": 0.5, "cushion": "ring"},
	"gottz": {"name": "GottZ", "script": "res://newcomers/gottz/fighter.gd", "model": "res://newcomers/gottz/gottz_street_rider.glb", "hue": 0.08, "cushion": "puff",
		"costumes": [{"id": "01", "name": "Street Rider", "model": "res://newcomers/gottz/gottz_street_rider.glb"}, {"id": "02", "name": "Padded Jacket", "model": "res://newcomers/gottz/gottz.glb"}, {"id": "03", "name": "Sunset Racer", "albedo": "res://newcomers/gottz/gottz_03.jpg"}, {"id": "04", "name": "Arctic Circuit", "albedo": "res://newcomers/gottz/gottz_04.jpg"}]},
	"tinuviel": {"name": "Tinuviel", "script": "res://newcomers/tinuviel/fighter.gd", "model": "res://newcomers/tinuviel/tinuviel.glb", "hue": 0.64, "cushion": "ring"},
	"realtimeuk": {"name": "RealtimeUK", "script": "res://newcomers/realtimeuk/fighter.gd", "model": "res://newcomers/realtimeuk/realtimeuk.glb", "hue": 0.6, "cushion": "whoosh"},
	"sahil": {"name": "Sahil", "script": "res://newcomers/sahil/fighter.gd", "model": "res://newcomers/sahil/sahil.glb", "hue": 0.75, "cushion": "puff"},
	"sidbin": {"name": "Sidbin", "script": "res://newcomers/sidbin/fighter.gd", "model": "res://newcomers/sidbin/sidbin.glb", "hue": 0.98, "cushion": "whoosh"},
	"tunacookie": {"name": "TunaCookie", "script": "res://newcomers/tunacookie/fighter.gd", "model": "res://newcomers/tunacookie/tunacookie.glb", "hue": 0.05, "cushion": "puff"},
	"user123321": {"name": "User123321", "script": "res://newcomers/user123321/fighter.gd", "model": "res://newcomers/user123321/user123321.glb", "hue": 0.14, "cushion": "ring"},
	"gille": {"name": "Gille", "script": "res://newcomers/gille/fighter.gd", "model": "res://newcomers/gille/gille.glb", "hue": 0.1, "cushion": "puff"},
	"coffeeblender": {"name": "CoffeeBlender", "script": "res://newcomers/coffeeblender/fighter.gd", "model": "res://newcomers/coffeeblender/coffeeblender.glb", "hue": 0.07, "cushion": "puff"},
	"cthulhu": {"name": "Cthulhu", "script": "res://newcomers/cthulhu/fighter.gd", "model": "res://newcomers/cthulhu/cthulhu.glb", "hue": 0.38, "cushion": "whoosh"},
	"sudonightwing": {"name": "SudoNightwing", "script": "res://newcomers/sudonightwing/fighter.gd", "model": "res://newcomers/sudonightwing/sudonightwing.glb", "hue": 0.58, "cushion": "whoosh"},
	"doge_v2": {"name": "Mikey D", "script": "res://newcomers/doge_v2/fighter.gd", "model": "res://newcomers/doge_v2/doge_v2.glb", "hue": 0.09, "cushion": "puff"},
	"don_v2": {"name": "Don Piedro Savastano", "script": "res://newcomers/don_v2/fighter.gd", "model": "res://newcomers/don_v2/don_v2.glb", "hue": 0.06, "cushion": "puff"},
	"emo": {"name": "Emozilla", "script": "res://newcomers/emo/fighter.gd", "model": "res://newcomers/emo/emo.glb", "hue": 0.15, "cushion": "puff"},
}
# Palettes: four looks of the same body. "trail" is the kick-trail colour that goes with the suit.
const LOOKS := {
	"sidbin": [{"id": "01", "name": "Original"}, {"id": "02", "name": "Sunforge", "albedo": "res://newcomers/sidbin/sidbin_02.jpg"}, {"id": "03", "name": "Frostfall", "albedo": "res://newcomers/sidbin/sidbin_03.jpg"}, {"id": "04", "name": "Wraith", "albedo": "res://newcomers/sidbin/sidbin_04.jpg"}],
	"tinuviel": [{"id": "01", "name": "Original"}, {"id": "02", "name": "Rose Moon", "albedo": "res://newcomers/tinuviel/tinuviel_02.jpg"}, {"id": "03", "name": "Jade Sky", "albedo": "res://newcomers/tinuviel/tinuviel_03.jpg"}, {"id": "04", "name": "Amethyst", "albedo": "res://newcomers/tinuviel/tinuviel_04.jpg"}],
	"glitchwave": [{"id": "01", "name": "Original"}, {"id": "02", "name": "Redline", "albedo": "res://newcomers/glitchwave/glitchwave_02.jpg"}, {"id": "03", "name": "Cryo Link", "albedo": "res://newcomers/glitchwave/glitchwave_03.jpg"}, {"id": "04", "name": "Toxic Code", "albedo": "res://newcomers/glitchwave/glitchwave_04.jpg"}],
	"arts_bro": [{"id": "01", "name": "Original"}, {"id": "02", "name": "Ruby Ink", "albedo": "res://newcomers/arts_bro/arts_bro_02.jpg"}, {"id": "03", "name": "Sea Glass", "albedo": "res://newcomers/arts_bro/arts_bro_03.jpg"}, {"id": "04", "name": "Royal Canvas", "albedo": "res://newcomers/arts_bro/arts_bro_04.jpg"}],
	"adolan": [{"id": "01", "name": "Original"}, {"id": "02", "name": "Cuckoo Red", "albedo": "res://newcomers/adolan/adolan_02.jpg"}, {"id": "03", "name": "Blue Steel", "albedo": "res://newcomers/adolan/adolan_03.jpg"}, {"id": "04", "name": "Verdigris", "albedo": "res://newcomers/adolan/adolan_04.jpg"}],
	"emo": [{"id": "01", "name": "Original", "albedo": "res://newcomers/emo/emo_01.jpg"}, {"id": "02", "name": "Nuclear Green", "albedo": "res://newcomers/emo/emo_02.jpg"}, {"id": "03", "name": "Magma", "albedo": "res://newcomers/emo/emo_03.jpg"}, {"id": "04", "name": "Arctic Frost", "albedo": "res://newcomers/emo/emo_04.jpg"}],
	"sudonightwing": [{"id": "01", "name": "Original"}, {"id": "02", "name": "Neon Tokyo", "albedo": "res://newcomers/sudonightwing/sudonightwing_02.jpg"}, {"id": "03", "name": "Disco Inferno", "albedo": "res://newcomers/sudonightwing/sudonightwing_03.jpg"}, {"id": "04", "name": "Platinum Vinyl", "albedo": "res://newcomers/sudonightwing/sudonightwing_04.jpg"}],
	"cthulhu": [{"id": "01", "name": "Original"}, {"id": "02", "name": "Abyssal Black", "albedo": "res://newcomers/cthulhu/cthulhu_02.jpg"}, {"id": "03", "name": "Eldritch Violet", "albedo": "res://newcomers/cthulhu/cthulhu_03.jpg"}, {"id": "04", "name": "Ancient Gold", "albedo": "res://newcomers/cthulhu/cthulhu_04.jpg"}],
	"coffeeblender": [{"id": "01", "name": "Original"}, {"id": "02", "name": "Matcha Cream", "albedo": "res://newcomers/coffeeblender/coffeeblender_02.jpg"}, {"id": "03", "name": "Strawberry Latte", "albedo": "res://newcomers/coffeeblender/coffeeblender_03.jpg"}, {"id": "04", "name": "Midnight Roast", "albedo": "res://newcomers/coffeeblender/coffeeblender_04.jpg"}],
	"gille": [{"id": "01", "name": "Original"}, {"id": "02", "name": "Burgundy Marshal", "albedo": "res://newcomers/gille/gille_02.jpg"}, {"id": "03", "name": "Glacier Patrol", "albedo": "res://newcomers/gille/gille_03.jpg"}, {"id": "04", "name": "Forest Ranger", "albedo": "res://newcomers/gille/gille_04.jpg"}],
	"don_v2": [{"id": "01", "name": "Original"}, {"id": "02", "name": "Royal Guard", "albedo": "res://newcomers/don_v2/don_v2_02.jpg"}, {"id": "03", "name": "Black Emperor", "albedo": "res://newcomers/don_v2/don_v2_03.jpg"}, {"id": "04", "name": "Crimson Prince", "albedo": "res://newcomers/don_v2/don_v2_04.jpg"}],
	"doge_v2": [{"id": "01", "name": "Original"}, {"id": "02", "name": "Midnight", "albedo": "res://newcomers/doge_v2/doge_v2_02.jpg"}, {"id": "03", "name": "Emerald", "albedo": "res://newcomers/doge_v2/doge_v2_03.jpg"}, {"id": "04", "name": "Obsidian Gold", "albedo": "res://newcomers/doge_v2/doge_v2_04.jpg"}],
	"nous_girl": [{"id": "01", "name": "Midnight Navy"},
		{"id": "02", "name": "Rose Crimson", "albedo": "res://newcomers/nous_girl/nous_girl_02.jpg"},
		{"id": "03", "name": "Ultra Violet", "albedo": "res://newcomers/nous_girl/nous_girl_03.jpg"},
		{"id": "04", "name": "Deep Teal", "albedo": "res://newcomers/nous_girl/nous_girl_04.jpg"},
		{"id": "05", "name": "Hermes Armour", "model": "res://newcomers/nous_girl/nous_girl_hermes.glb"}],
	"fleety": [{"id": "01", "name": "Money Green"},
		{"id": "02", "name": "Burgundy Red", "albedo": "res://fleet/fleety_02.jpg", "trail": Color(1.0, 0.30, 0.38)},
		{"id": "03", "name": "Mustard Gold", "albedo": "res://fleet/fleety_03.jpg", "trail": Color(1.0, 0.97, 0.66)},
		{"id": "04", "name": "Royal Plum", "albedo": "res://fleet/fleety_04.jpg", "trail": Color(0.80, 0.45, 1.0)},
		{"id": "05", "name": "Silver Streak", "model": "res://fleet/fleety_05.glb"}],
	"realtimeuk": [{"id": "01", "name": "Navy Blue"},
		{"id": "02", "name": "Oxblood", "albedo": "res://newcomers/realtimeuk/realtimeuk_02.jpg", "trail": Color(1.0, 0.24, 0.24)},
		{"id": "03", "name": "Camel Tan", "albedo": "res://newcomers/realtimeuk/realtimeuk_03.jpg", "trail": Color(1.0, 0.86, 0.68)},
		{"id": "04", "name": "Dove Grey", "albedo": "res://newcomers/realtimeuk/realtimeuk_04.jpg", "trail": Color(0.80, 0.86, 0.95)}],
	"sahil": [{"id": "01", "name": "Violet Nebula"},
		{"id": "02", "name": "Crimson Nebula", "albedo": "res://newcomers/sahil/sahil_02.jpg"},
		{"id": "03", "name": "Emerald Nebula", "albedo": "res://newcomers/sahil/sahil_03.jpg"},
		{"id": "04", "name": "Amber Nebula", "albedo": "res://newcomers/sahil/sahil_04.jpg"}],
}
const LEDGE := {"skeleton": "skeleton", "prefix": "mixamorig_", "spine": ["Spine", "Spine1"], "neck": ["Neck", "Head"], "out": 0.29, "yaw": 1.35, "catch": 0.3, "climb": 1.2}

static func has(id: String) -> bool:
	return FIGHTERS.has(id) and ResourceLoader.exists(FIGHTERS[id].script)

static func create(id: String) -> Node:
	return load(FIGHTERS[id].script).new()

static func ready_ids() -> Array:
	return FIGHTERS.keys().filter(func(id): return has(id))

static func part(id: String, file: String) -> Dictionary:
	var path := "res://newcomers/%s/%s.gd" % [id, file]
	return load(path).DATA if FIGHTERS.has(id) and ResourceLoader.exists(path) else {}

# Shared tables call this once to add the newcomers to their own entries.
static func table(base: Dictionary, kind: String) -> Dictionary:
	var out := base.duplicate()
	for id in ready_ids():
		if out.has(id): continue
		match kind:
			"model": out[id] = FIGHTERS[id].model
			"ledge":
				out[id] = LEDGE.duplicate(); out[id].merge(part(id, "ledge"), true)
			"taunt":
				var d := part(id, "taunt")
				if not d.is_empty(): out[id] = d
			"results": out[id] = "res://newcomers/costume_results.gd" if not costumes(id).is_empty() else "res://scripts/posed_results.gd"
			"victory":
				var path := "res://assets/victory/%s_victory_v1.res" % id
				if ResourceLoader.exists(path): out[id] = path
	return out

# Costumes. Optional per fighter: "costumes": [{"id": "01", "name": "...", and "model": a body on the same skeleton OR
# "albedo": a texture that recolours this body}, ...]. The first is the default. No entry: one costume, "01", as before.
static func costumes(id: String) -> Array:
	return FIGHTERS.get(id, {}).get("costumes", LOOKS.get(id, []))

static func costume(id: String, costume_id: String) -> Dictionary:
	for look in costumes(id):
		if look.id == costume_id: return look
	return {}
