extends RefCounted

static func active() -> bool:
    return preload("res://scripts/release_scope.gd").active() and bool(ProjectSettings.get_setting("release/small_browser", true))
