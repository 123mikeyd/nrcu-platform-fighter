extends RefCounted
# Where a fighter is out (2026-12-14, Mike). These were fixed numbers in five scripts; a stage can now widen them or
# switch on wall bounce while it is loaded. A stage that changes them calls reset() when it leaves.
# Defaults are the old numbers, so every existing stage behaves as before.
const DEFAULT_SIDE := 16.0
const DEFAULT_BOTTOM := -8.0
const DEFAULT_TOP := 15.0
static var side := DEFAULT_SIDE
static var bottom := DEFAULT_BOTTOM
static var top := DEFAULT_TOP
static var wall_bounce := false     # a launched fighter rebounds off walls
static var bounce_keep := 0.8       # share of speed kept on a rebound

# Follow-camera limits. A stage script may set these while it is loaded; stages without a script of their own are listed in LEVEL_CAM.
# 2026-12-14 (Mike: improve the action camera): closest distance 21 -> 15, so a close fight fills more of the screen.
const DEFAULT_CAM := {"min": 15.0, "max": 46.0, "x": 6.0, "y_min": 2.0, "y_max": 8.0}
const LEVEL_CAM := {}
static var cam := DEFAULT_CAM.duplicate()

static func cam_for(level: String) -> Dictionary:
	return LEVEL_CAM.get(level, cam)

# Push-in (2026-12-14, Mike): a short move toward the action on a heavy hit, only when two fighters are left.
# ssb_presentation.on_hit decides when; every camera multiplies its distance (or view size) by push_factor().
const PUSH_MS := 520.0
const PUSH_AMOUNT := 0.13
static var push_start_ms := -100000.0

static func push() -> void:
	if Time.get_ticks_msec() - push_start_ms > PUSH_MS: push_start_ms = float(Time.get_ticks_msec())

static func push_factor() -> float:
	var u := (Time.get_ticks_msec() - push_start_ms) / PUSH_MS
	if u < 0.0 or u >= 1.0: return 1.0
	return 1.0 - PUSH_AMOUNT * sin(u * PI)    # eases in and back out, no snap

static func reset() -> void:
	side = DEFAULT_SIDE; bottom = DEFAULT_BOTTOM; top = DEFAULT_TOP; wall_bounce = false
	cam = DEFAULT_CAM.duplicate()

static func out(p: Vector3) -> bool:
	return p.y < bottom or absf(p.x) > side or p.y > top
