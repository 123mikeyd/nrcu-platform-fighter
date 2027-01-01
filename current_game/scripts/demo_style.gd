extends RefCounted
const CREAM = Color("fff0cb")
const TEAL = Color("284e50")
static func make() -> Theme:
    var t := Theme.new()
    var f := SystemFont.new()
    f.font_names = PackedStringArray(["Courier New"])
    f.font_weight = 700
    f.font_italic = true
    t.default_font = f
    t.default_font_size = 18
    for type in ["Label", "Button", "OptionButton", "PopupMenu", "CheckButton"]:
        t.set_color("font_color", type, CREAM)
        t.set_color("font_hover_color", type, CREAM)
        t.set_color("font_focus_color", type, CREAM)
    for type in ["Button", "OptionButton"]:
        t.set_stylebox("normal",type,box(Color("284e50")))
        t.set_stylebox("hover",type,box(Color("416b69")))
        t.set_stylebox("pressed",type,box(Color("956442")))
        t.set_stylebox("disabled",type,box(Color("302e29")))
        t.set_stylebox("focus",type,box(Color.TRANSPARENT,Color("e5ad69"),2))
    t.set_stylebox("panel", "PopupMenu", box(Color("263d3d")))
    return t
static func box(color: Color, border := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.border_color = border
    s.set_border_width_all(width)
    s.set_corner_radius_all(8)
    s.content_margin_left = 14
    s.content_margin_right = 14
    s.content_margin_top = 8
    s.content_margin_bottom = 8
    return s
const CONTROLS = "v0.7.5: ten fighters available from the start.\nStory: Coming later (WIP).\nLocal Match: human and CPU slots.\n\nP1  WASD move / aim · Space jump\n    J basic · K special (also F / G)\n\nP2  Arrows move / aim · Enter jump\n    , basic · . special\n\nPAD Stick / D-pad aim · X/Y jump · A basic\n    B special\n\nRUN: tap left or right twice and hold.\nDirection + attack changes your move.\nTap down on an upper platform to drop.\nEsc: pause · R after winner: rematch.\nOptions → Dev Mode · Connect pads before launch.\nWeaver: C repair cycle · T repeat toggle.\nNo universal shield; defensive specials remain.\nTouch: pad + Attack/Special; Up jumps."
const MOVES = "TAUNTS · P1 E · P2 ; · Pad RB / R1\n  Fresh press, grounded; vulnerable; action cancels.\nLEDGES (Tek, Doge, Turbo, Fleety, Quark) · auto-grab\n  ↑/toward climb · Space jump · ↓ drop\nTEKNIUM · F CQC (press 3×) · ↑+F Uppercut\n  ↔+F Triple Uppercut Walk · ↓+F Low Sweep\n  Air F Air Kick · air ↔+F Superman Punch\n  Air ↑+F Backflip Kick · air ↓+F Stamp\n  G Optic Blast, works in air; jump or G again\n  before the white flash cancels\n  ↔+G Shadow Kick · ↑+G Holy Ignition (aim it)\n  ↓+G Holy Hand Grenade; fresh ↓+G detonates\nDOGE MAN · F Six Piece Combo · hold ↓ all-fours\n  Ground ↑+F Flash Kick · ↔+F Roundhouse\n  Air F Superman Punch · air ↔+F Dropkick\n  Air ↑+F Backflip Kick · air ↓+F Dive Kick\n  ↓+fresh F Bark; release ↓ rises\n  G Super Doge Punch: ground tap; no hold/cancel\n  ↔+G Flying Tackle\n  ↑+G Flame Uppercut; one recovery per airtime\n  ↓+G Tyson Counter; hit during flash: hook\nGGB · Five jumps; hold jump to float\n  F Double Chomp · ↔+F Short Sting\n  ↑+F Gummy Uppercut · ↓+F Jelly Sweep\n  Air F Gummy Spin · air ↑+F Bump · air ↓+F Stinger\n  G Sticky Goo · ↔+G Wing Gust (no damage)\n  ↑+G Wing Rise / flip / dive / ripple\n  ↓+G Steel Form: 3s, 40% resist; any hit breaks\nTURBOFIT · F Jab, elbow, headbutt (press 3×)\n  ↔+F Guitar Swing · run ↔+F Pit Check\n  ↑+F Rising guitar swing · ↓+F Goalkeeper Kick\n  Air F Air Kick · air ↔+F Superman Punch\n  Air ↑+F Backflip Kick · air ↓+F Dive Kick\n  G Power Chord (hold to charge) · ↔+G Sound Wave\n  ↑+G Snapline grapple\n  Ground: hold Down+Special for Sound Orb\n  Release either to end; interruption ends it\n  Reflects projectiles; not melee immunity\nMEPHISTO · F Nightmare Waltz (keep pressing)\n  ↔+F Guardian's Backhand · hold ↓ proud\n  ↑+F Midnight Uppercut · ↓+F Shadow Sweep\n  Air F Orbit Veil · air ↔+F Star Heel\n  Air ↑+F Moon Bloom · air ↓+F Falling Star\n  G Barrier · ↔+G Slumber Burst (hold, release)\n  ↑+G Pair Teleport · ↓+G Dream Hand\nWITCHEER · F Cane Jab string · ↔+F Hook\n  Run ↔+F Vault · ↑+F Flick · ↓+F Trip\n  Hold ↓ crouch; release to rise; fresh F only\n  Platforms: ↓ drops first\n  G Cane Boomerang: hits going out and coming back\n  Cane away: F boxes instead\n  ↔+G Coin Toss · ↑+G Air Swim · ↓+G Absorb\nDON PIEDRO · ground ↔+F Leaping RKO\n  Run ↔+F Clothesline · neutral F Chest Chops\n  Fresh F for EACH chop; holding never chains\n  Ground ↑+F Lunging Uppercut · ↓+F Leg Sweep\n  Uppercut physically rises; walls/ceilings win\n  Air F Hurricane · air ↑+F Rising Uppercut\n  Air ↓+F Bicycle Kick · air ↔+F Superman Punch\n  ↔+G Ki Blast · ↑+G Rising Hurricane\n  Neutral G: ground Beam / air Final Flash\n  Final Flash braces knees; fires downward\n  ↓+G ground Spirit Bomb: hold, release to throw\n  Hold neutral G to charge; release to fire\n  One victim; first solid stops beam; no splash\nFLOWNIUM · ↓+G Suit Up, three stages\n  25 damage breaks the plating: down a stage\n  JACKET · F Jab, Gauntlet Cross · ↔+F Hook\n  ↑+F Piston Uppercut · ↓+F Shin Kick\n  G Rocket Punch · ↔+G Burst Step · ↑+G Haul\n  GAUNTLETS · F Twin Jab, Backhand · ↔+F Chop\n  ↑+F Twin Riser · ↓+F Hydraulic Sweep\n  G Charge Shot (hold) · ↔+G Dash · ↑+G Lift\n  SUIT · F Haymaker · ↔+F Shoulder Charge\n  ↑+F Two-Fist · ↓+F Ground Slam · hold jump Hover\n  G Palm Beam · ↔+G Ram Jet · ↑+G Full Burn\n  ↓+G Purge · light hits do not flinch him\nFLEETY · F Business Casual (press 3×)\n  Elbow, then kicks. A 4th press spends a Last Cent\n  ↔+F Executive Decision · run ↔+F Late for Work\n  ↑+F Promotion · ↓+F Budget Cuts\n  Air F Pocket Check · air ↑+F Shakedown\n  Air forward+F Bounced Cheque · air back+F Kickback\n  Air ↓+F Bear Market (a Last Cent adds a coin burst)\n  G Loose Change · ↔+G Overdraft\n  ↑+G Corporate Ladder · ↓+G Insufficient Funds\n  The spinning coin means he is holding a Last Cent:\n  check a hit with ↓+G to earn it\nQUARK · F Palm Strike, Spark Cross, Ring Breaker\n  ↔+F Phase Swipe · run ↔+F Phase Lunge\n  ↑+F Spark Uppercut · ↓+F Energy Sweep\n  Air F Crackling Field · air ↑+F Energy Pop\n  Air forward+F Phase Slash\n  Air back+F Back-Phase Elbow · air ↓+F Phase Dive\n  G Overload (hold); a full charge costs him 8%\n  ↔+G Phase Rush: farther with rings out,\n  and each ring it crosses bursts\n  ↑+G Quantum Leap leaves three rings\n  ↓+G Collapse: jump to the nearest ring in reach\nHERMES CRAB · F Quick Jab, press again: Backhand Swipe\n  ↔+F Overhead Chop · ↑+F Piston Uppercut\n  ↓+F Hydraulic Sweep\n  Air F Two-Sided Cannon Pulse\n  Air ↔+F Forward Cannon Burst\n  Air ↑+F Twin Upward Cannons\n  Air ↓+F Claw Hammer Drop\n  G Claw Blast (hold, then release)\n  ↔+G Rocket Dash · ↑+G Thruster Rise\n  ↓+G Bomb Drop\nP2 uses , basic / . special (same directions)"
const KEY_TEXTURE = preload("res://assets/menu/help_key_legend.png")
static func help(parent: Control, closed: Callable) -> Control:
    var page := Panel.new()
    page.name = "HelpPage"
    page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    page.add_theme_stylebox_override("panel",box(Color("252c28")))
    parent.add_child(page)
    var title := Label.new()
    title.text = "HOW TO PLAY"
    title.position = Vector2(60,36)
    title.add_theme_font_size_override("font_size",32)
    page.add_child(title)
    for i in 2:
        var label := Label.new()
        label.text = CONTROLS if i == 0 else MOVES
        label.position = Vector2(60+i*590,105)
        label.size = Vector2(560,480)
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.add_theme_font_size_override("font_size",18 if i == 0 else 16)
        var scroll := ScrollContainer.new()
        scroll.name = "ControlsScroll" if i == 0 else "MovesScroll"
        scroll.position = Vector2(60+i*590,105)
        scroll.size = Vector2(560,375 if i == 0 else 510)
        scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        page.add_child(scroll)
        label.position = Vector2.ZERO
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        scroll.add_child(label)

    var key := TextureRect.new()
    key.name = "HelpKeyLegend"
    key.texture = KEY_TEXTURE
    key.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    key.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    key.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    key.position = Vector2(66,492)
    key.size = Vector2(540,130)
    key.mouse_filter = Control.MOUSE_FILTER_IGNORE
    page.add_child(key)
    var back := Button.new()
    back.text = "Back"
    back.name = "HelpBack"
    back.position = Vector2(60,630)
    back.size = Vector2(250,50)
    page.add_child(back)
    back.pressed.connect(func(): page.queue_free(); closed.call())
    back.grab_focus()
    return page
