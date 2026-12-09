class_name CostumeMaterials
extends RefCounted




static var _texture_cache: Dictionary = {}

static func texture(path: String) -> Texture2D:
	if _texture_cache.has(path):
		return _texture_cache[path]
	var loaded := load(path)
	if not loaded is Texture2D:
		push_error("Missing imported costume texture: " + path)
		return null
	_texture_cache[path] = loaded
	return loaded
