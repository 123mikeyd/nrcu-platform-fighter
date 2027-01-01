extends RefCounted
# One line under each fighter's name on the select card: how the fighter plays, from its signature mechanic.
# A new fighter adds one entry here. No entry: the card shows no line. Locked fighters never show one.
# Rules: true to the kit as built, plain words, no backstory. Keep a line under about 60 characters: it has to fit the
# two-player card on one line and the four-player card on two lines at 14 px (tests/test_select_cards.gd measures it).
# The two old fighters that are hidden from players (release_scope.gd HIDDEN) keep their lines for the day they return.
const LINES := {
	"teknium": "Zone with Optic Blast; set off the grenade yourself",
	"doge_man": "Rush in; counter a hit during the flash with a hook",
	"turbofit": "Hold a Power Chord; the Sound Orb reflects shots",
	"ggb": "Five jumps and a float; Steel Form resists hits",
	"flownium": "Suit up through three stages; damage breaks the plating",
	"witcheer": "Throw the cane: it hits going out and coming back",
	"mephisto": "Her shadow fights at her back; Dream Hand brings sleep",
	"don_piedro": "Chest chops up close, then a Leaping RKO or Final Flash",
	"bobo": "Charge the Claw Blast, rocket in, drop a bomb",
	"fleety": "Check a hit to earn a Last Cent: a fourth combo hit",
	"quark": "Leave energy rings, then rush and jump between them",
	"nous_girl": "Start moves on the beat to store Groove, then drop it",
	"adolan": "Blow the horn: three brothers answer, one per call",
	"arts_bro": "Spend your paint on a Living Sketch that throws ink too",
	"glitchwave": "An Echo repeats you 1.2 seconds late, and it hits",
	"gottz": "Brace to soak hits; each lights an X for the Haymaker",
	"tinuviel": "Hang stars on an opponent, then sing them to sleep",
	"realtimeuk": "Hands behind his back; a checked hit earns a Last Cent",
	"sahil": "Each special redraws him in another art style",
	"doge_v2": "Land five different moves for a WOW special",
	"don_v2": "Power up the ki bar: your blast is as big as the bar",
	"coffeeblender": "Hits fill Caffeine: Buzzed for six seconds, then a Crash",
	"sidbin": "Get behind them: hits on the back do far more",
	"gille": "Stand still a second: your next special is the full one",
	"cthulhu": "Turn to stone to shrug off hits, or drop like a rock",
	"emo": "Grow as you take hits; call more brothers with down + special",
	"sudonightwing": "Down + special flips from DJ kicks to sword cuts and back",
}

static func line(id: String) -> String:
	return str(LINES.get(id, ""))
