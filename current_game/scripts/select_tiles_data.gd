extends RefCounted
# Written by tools/select_tile.gd. Do not edit by hand: run the tool again for a fighter instead.
#   FRAMES  the fighter's outline in its idle, in metres, as the select card frames it (top, bottom, left, right)
#   DOTS    one colour per costume, sampled from the costume's own preview picture
#   PRELOADS  what the fighter's results-screen script loads by name; the card loads it ahead, off the main thread
const FRAMES := {
	"adolan": {"top": 1.753, "bottom": 0.000, "left": -0.436, "right": 0.394},
	"arts_bro": {"top": 1.767, "bottom": 0.000, "left": -0.373, "right": 0.352},
	"bobo": {"top": 2.702, "bottom": 0.000, "left": -1.434, "right": 1.132},
	"coffeeblender": {"top": 1.549, "bottom": 0.000, "left": -0.415, "right": 0.366},
	"cthulhu": {"top": 1.345, "bottom": 0.002, "left": -0.612, "right": 0.773},
	"doge_man": {"top": 1.887, "bottom": 0.000, "left": -0.668, "right": 0.471},
	"doge_v2": {"top": 1.985, "bottom": 0.000, "left": -0.436, "right": 0.471},
	"don_piedro": {"top": 1.978, "bottom": 0.009, "left": -0.605, "right": 0.612},
	"don_v2": {"top": 1.901, "bottom": 0.000, "left": -0.555, "right": 0.724},
	"emo": {"top": 1.402, "bottom": 0.000, "left": -0.506, "right": 0.464},
	"fleety": {"top": 1.943, "bottom": 0.000, "left": -0.373, "right": 0.288},
	"flownium": {"top": 1.816, "bottom": 0.000, "left": -0.302, "right": 0.626},
	"ggb": {"top": 1.366, "bottom": 0.431, "left": -0.520, "right": 0.541},
	"gille": {"top": 1.479, "bottom": 0.002, "left": -0.330, "right": 0.359},
	"glitchwave": {"top": 1.704, "bottom": 0.000, "left": -0.464, "right": 0.415},
	"gottz": {"top": 1.816, "bottom": 0.000, "left": -0.359, "right": 0.366},
	"mephisto": {"top": 2.020, "bottom": 0.045, "left": -0.316, "right": 0.359},
	"nous_girl": {"top": 1.605, "bottom": 0.000, "left": -0.345, "right": 0.274},
	"quark": {"top": 1.669, "bottom": 0.000, "left": -0.309, "right": 0.295},
	"realtimeuk": {"top": 1.887, "bottom": 0.000, "left": -0.295, "right": 0.302},
	"sahil": {"top": 1.760, "bottom": 0.002, "left": -0.394, "right": 0.415},
	"sidbin": {"top": 1.746, "bottom": 0.000, "left": -0.499, "right": 0.457},
	"sudonightwing": {"top": 1.725, "bottom": 0.000, "left": -0.366, "right": 0.309},
	"teknium": {"top": 1.894, "bottom": 0.002, "left": -0.661, "right": 0.555},
	"tinuviel": {"top": 1.683, "bottom": 0.000, "left": -0.598, "right": 0.570},
	"turbofit": {"top": 2.386, "bottom": 0.023, "left": -0.478, "right": 0.598},
	"witcheer": {"top": 1.887, "bottom": 0.000, "left": -0.534, "right": 0.640},
}
const DOTS := {
	"bobo": {"01": "490005", "02": "b57600", "03": "172c9b", "04": "2865aa"},
	"doge_man": {"01": "b65652", "02": "346398", "04": "4da46c", "07": "842528"},
	"fleety": {"01": "407759", "02": "710e1a", "03": "b99417", "04": "6b2f7d"},
	"ggb": {"01": "6a8318", "02": "83aa9a", "03": "a9849d", "05": "b17436", "06": "253e5d", "07": "6f2626"},
	"gottz": {"01": "d3ae2a", "02": "d87f69"},
	"nous_girl": {"01": "3a3f4f", "02": "d6003d", "03": "610cd6", "04": "009f8f"},
	"realtimeuk": {"01": "244581", "02": "c42f40", "03": "f5c98c", "04": "ccd5e4"},
	"sahil": {"01": "583b88", "02": "a14857", "03": "4a9f7b", "04": "cca35e"},
	"teknium": {"01": "893c4d", "02": "8a61aa", "03": "466a49", "04": "f5dcb9"},
	"turbofit": {"01": "3d2b20", "02": "0b1e67", "03": "8d4f24", "04": "263d0b"},
	"witcheer": {"01": "713122", "02": "7b47a4", "03": "315f36", "04": "f5bd89"},
}
const PRELOADS := {
	"bobo": ["res://assets/bobo/bobo.glb"],
	"doge_man": ["res://assets/doge_man/doge_attacks.glb","res://assets/doge_man/bark/doge_with_bark_mouth.glb","res://assets/doge_man/ground_basic_20260915.tres","res://assets/doge_man/boxing_string_v5_20260928.tres","res://assets/doge_man/helpless_fall_v001_20260930.tres"],
	"ggb": ["res://assets/ggb/ggb.glb"],
	"teknium": ["res://assets/teknium/teknium_animations.glb","res://assets/teknium/fall_a_loop/fall_a_loop.tres","res://assets/teknium/polish/crouch_kick_planted.tres","res://assets/teknium/optic/optic_blast_v001.tres"],
	"turbofit": ["res://assets/turbofit_legacy_clap/turbofit_animations.glb","res://assets/turbofit_legacy_clap/mosh_idle_v004.tres","res://assets/turbofit/real_guitar.glb"],
	"witcheer": ["res://assets/witcheer/locomotion_v002/WalkRelaxedV002.tres","res://assets/witcheer/locomotion_v002/HurtCaneReturnV002.tres","res://assets/witcheer/idle/dapper_cane_idle_v004.tres","res://assets/witcheer/idle/dapper_cane_v004.scn","res://assets/witcheer/witcheer_run.glb","res://assets/witcheer/idle/relaxed_idle.tres","res://assets/witcheer/native_library.tres","res://assets/witcheer/witcheer_neutral_hook.tres"],
}
