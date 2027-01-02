extends RefCounted
# Data-driven move tables for the kit-sweep harness (tests/kit_sweep.gd).
#
# Each character id maps to an array of move dictionaries. One dictionary is one
# input route. Add a fighter by appending rows here — no new SceneTree test is
# needed; kit_sweep.gd drives every row and reports a unified summary.
#
# Move dictionary fields:
#   label  : String   expected `last_move` after the route
#   button : String   "F" (attack) or "G" (special), from arcade_input P1
#   dir    : String   "", "forward", "back", "up", "down" — held at the attack edge
#                     ("forward"/"back" are relative to the attacker's facing and
#                     flip automatically when the sweep mirrors the matchup)
#   air    : bool     lift the attacker airborne before the input
#   hit    : float    distance for a damage-on test; skip (fires only) when < 0
#   whiff  : float    distance for a damage-off test; skip when < 0
#   note   : String   rationale for fires-only routes (anti-air, recovery, meter…)
#
# Distances and labels transcribed from the passing per-fighter kit tests, not
# invented: the hit/whiff asserted here are the same numbers those tests proved.

const FLEETY := [
    # Neutral / directional F string — ground
    {"label": "Business Casual",    "button": "F", "dir": "",         "air": false, "hit": 1.02, "whiff": 3.8},
    {"label": "Executive Decision", "button": "F", "dir": "forward",  "air": false, "hit": 1.02, "whiff": 3.8},
    {"label": "Promotion",          "button": "F", "dir": "up",       "air": false, "hit": -1.0, "whiff": -1.0, "note": "anti-air; connects vs an elevated target"},
    {"label": "Budget Cuts",        "button": "F", "dir": "down",     "air": false, "hit": 1.0,  "whiff": 3.8},
    # Air F string
    {"label": "Pocket Check",         "button": "F", "dir": "",       "air": true,  "hit": -1.0, "whiff": -1.0, "note": "air; hits both sides once"},
    {"label": "Kickback",             "button": "F", "dir": "back",   "air": true,  "hit": -1.0, "whiff": -1.0, "note": "strikes behind the facing"},
    {"label": "Shakedown",            "button": "F", "dir": "up",     "air": true,  "hit": -1.0, "whiff": -1.0, "note": "air anti-air, straight above"},
    {"label": "Bounced Cheque",       "button": "F", "dir": "forward","air": true,  "hit": -1.0, "whiff": -1.0, "note": "air forward kick"},
    {"label": "Bear Market",          "button": "F", "dir": "down",   "air": true,  "hit": -1.0, "whiff": -1.0, "note": "air dive; a Last Cent adds a burst on landing"},
    # G string — ground
    {"label": "Loose Change",       "button": "G", "dir": "",        "air": false, "hit": -1.0, "whiff": -1.0, "note": "neutral special; deals no damage"},
    {"label": "Overdraft",          "button": "G", "dir": "forward", "air": false, "hit": 1.02, "whiff": 7.5, "note": "side special dash (7.5 = whiff reach, it travels)"},
    {"label": "Corporate Ladder",   "button": "G", "dir": "up",      "air": false, "hit": -1.0, "whiff": -1.0, "note": "recovery/lift route, not a damage route"},
    {"label": "Insufficient Funds", "button": "G", "dir": "down",    "air": false, "hit": -1.0, "whiff": -1.0, "note": "down special"},
]

const QUARK := [
    {"label": "PALM STRIKE",      "button": "F", "dir": "",        "air": false, "hit": 1.02, "whiff": 3.8},
    {"label": "PHASE SWIPE",      "button": "F", "dir": "forward", "air": false, "hit": 1.02, "whiff": 3.8},
    {"label": "SPARK UPPERCUT",   "button": "F", "dir": "up",      "air": false, "hit": 1.0,  "whiff": 3.8},
    {"label": "ENERGY SWEEP",     "button": "F", "dir": "down",    "air": false, "hit": 1.0,  "whiff": 3.8},
    {"label": "CRACKLING FIELD",  "button": "F", "dir": "",        "air": true,  "hit": 0.9,  "whiff": -1.0},
    {"label": "PHASE SLASH",      "button": "F", "dir": "forward", "air": true,  "hit": 1.0,  "whiff": -1.0},
    {"label": "BACK-PHASE ELBOW", "button": "F", "dir": "back",    "air": true,  "hit": -1.0, "whiff": -1.0, "note": "strikes behind the facing"},
    {"label": "ENERGY POP",       "button": "F", "dir": "up",      "air": true,  "hit": -1.0, "whiff": -1.0, "note": "air anti-air"},
    {"label": "PHASE DIVE",       "button": "F", "dir": "down",    "air": true,  "hit": -1.0, "whiff": -1.0, "note": "dive; needs height"},
    {"label": "Overload",         "button": "G", "dir": "",        "air": false, "hit": 1.2,  "whiff": 4.2},
    {"label": "Phase Rush",       "button": "G", "dir": "forward", "air": false, "hit": -1.0, "whiff": -1.0, "note": "damages only through a ring"},
    {"label": "Quantum Leap",     "button": "G", "dir": "up",      "air": false, "hit": -1.0, "whiff": -1.0, "note": "recovery; places rings"},
    {"label": "Collapse / Relocate", "button": "G", "dir": "down", "air": false, "hit": -1.0, "whiff": -1.0, "note": "needs a ring to travel"},
]

const TABLES := {
    "fleety": FLEETY,
    "quark": QUARK,
    # Add other fighters here by transcribing their approved kit tests.
}
