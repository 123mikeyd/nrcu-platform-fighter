extends Sprite3D
# The POW badge of the Super Doge Punch. Same art as the old fighter's badge
# (scripts/doge_pow_badge.gd); the texture is kept per badge, not in a static.
const ART = """<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192" viewBox="0 0 192 192">
<circle cx="96" cy="96" r="91" fill="#191322" stroke="#fff5d8" stroke-width="6"/>
<circle cx="96" cy="96" r="81" fill="#ff4b25"/>
<path d="M18 99L43 81 33 52 63 60 75 31 90 52 116 29 118 54 154 41 145 69 174 76 158 97 175 114 147 120 150 147 121 135 110 160 93 138 70 163 68 138 36 148 47 120Z" fill="#ffd441" stroke="#211520" stroke-width="5"/>
<g transform="rotate(-9 96 96) skewX(-5)" fill="#fff9d7" stroke="#211520" stroke-width="5" stroke-linejoin="round" fill-rule="evenodd">
<path d="M36 117V72H57Q75 72 75 87Q75 102 56 102H50V117ZM50 84V91H56Q63 91 63 87Q63 84 56 84Z"/>
<path d="M76 94Q76 71 96 71Q117 71 117 94Q117 118 96 118Q76 118 76 94ZM90 94Q90 105 96 105Q103 105 103 94Q103 84 96 84Q90 84 90 94Z"/>
<path d="M115 73H128L131 94 138 76H146L151 94 155 73H169L158 117H146L141 99 134 117H122Z"/></g></svg>"""
func _init() -> void:
	var image := Image.new()
	image.load_svg_from_string(ART, 2.0)
	texture = ImageTexture.create_from_image(image)
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	render_priority = 4
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	visible = false

func place(point: Vector3, radius: float) -> void:
	global_position = point
	pixel_size = 2.0 * radius / texture.get_width()
	show()
