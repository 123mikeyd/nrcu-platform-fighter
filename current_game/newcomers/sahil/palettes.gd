extends RefCounted
# Sahil's four looks, by costume id. The cloth is a recoloured texture; everything his Multiverse
# styles draw in his signature colour (ink wash, samurai silk, mecha paint and lights) comes from here,
# so two Sahils in the same style can still be told apart.
#   albedo  the recoloured texture ("" = the one in his model)
#   accent  glasses, light strips, blade edge, his own effects
#   wash    watercolour on the ink sketch      silk  samurai cloth
#   paint   painted mecha plates               night/dawn  the starfield coat tail
#   toy     how far the chibi turns his colours up      rim  the chibi's outline
const DATA := {
	"01": {"name": "Violet Nebula", "albedo": "", "accent": Color("bf79ff"), "neon": Color(0.55, 0.22, 1.0),
		"wash": Color(0.66, 0.42, 1.0), "silk": Color(0.17, 0.06, 0.34), "paint": Color(0.30, 0.13, 0.62),
		"night": Color(0.035, 0.02, 0.09), "dawn": Color(0.13, 0.05, 0.30),
		"toy": Color(1.45, 1.35, 1.6), "rim": Color(0.10, 0.04, 0.2)},
	"02": {"name": "Crimson Nebula", "albedo": "res://newcomers/sahil/sahil_02.jpg", "accent": Color("ff5a6e"), "neon": Color(1.0, 0.10, 0.16),
		"wash": Color(1.0, 0.36, 0.38), "silk": Color(0.36, 0.03, 0.05), "paint": Color(0.60, 0.05, 0.08),
		"night": Color(0.09, 0.012, 0.02), "dawn": Color(0.30, 0.03, 0.05),
		"toy": Color(1.85, 1.35, 1.35), "rim": Color(0.20, 0.02, 0.04)},
	"03": {"name": "Emerald Nebula", "albedo": "res://newcomers/sahil/sahil_03.jpg", "accent": Color("4dffb0"), "neon": Color(0.08, 1.0, 0.48),
		"wash": Color(0.30, 0.86, 0.56), "silk": Color(0.02, 0.24, 0.12), "paint": Color(0.03, 0.40, 0.20),
		"night": Color(0.01, 0.07, 0.04), "dawn": Color(0.02, 0.24, 0.13),
		"toy": Color(1.4, 1.6, 1.4), "rim": Color(0.01, 0.13, 0.07)},
	"04": {"name": "Amber Nebula", "albedo": "res://newcomers/sahil/sahil_04.jpg", "accent": Color("ffc84d"), "neon": Color(1.0, 0.62, 0.06),
		"wash": Color(1.0, 0.76, 0.24), "silk": Color(0.42, 0.22, 0.02), "paint": Color(0.74, 0.40, 0.03),
		"night": Color(0.09, 0.05, 0.01), "dawn": Color(0.32, 0.18, 0.02),
		"toy": Color(1.65, 1.45, 1.25), "rim": Color(0.18, 0.09, 0.01)},
}

static func of(costume: String) -> Dictionary:
	return DATA.get(costume, DATA["01"])
