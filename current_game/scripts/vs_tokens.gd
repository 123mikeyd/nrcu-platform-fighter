extends RefCounted
# The few values Arts Bro's VS screen used from the older menu build (public PR #8).
enum Mode { FFA, TEAMS }
enum Kind { HUMAN, CPU, EMPTY }
const NO_TEAM := -1
const PLAYER_COLORS: Array = [Color("d95a4f"), Color("4f7fd9"), Color("d9c04f"), Color("5ad94f")]
const TEAM_A := Color("4fd9c0")
const TEAM_B := Color("d94f9e")

static func font(_weight := "bold") -> FontFile:
	return load("res://assets/vs/fonts/ZillaSlab-Bold.ttf")
