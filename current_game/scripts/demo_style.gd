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
const MOVES = "TAUNTS · P1 E · P2 ; · Pad RB / R1\n  Fresh press, grounded; vulnerable; action cancels.\nLEDGES · auto-grab, except GGB, Witcheer, Mephisto\n  and Hermes Crab\n  ↑/toward climb · Space jump · ↓ drop\nTEKNIUM · F CQC (press 3×) · ↑+F Uppercut\n  ↔+F Triple Uppercut Walk · ↓+F Low Sweep\n  Air F Air Kick · air ↔+F Superman Punch\n  Air ↑+F Backflip Kick · air ↓+F Stamp\n  G Optic Blast, works in air; jump or G again\n  before the white flash cancels\n  ↔+G Shadow Kick · ↑+G Holy Ignition (aim it)\n  ↓+G Holy Hand Grenade; fresh ↓+G detonates\nMIKEY D · F Six Piece (press 6×) · ↔+F Shake\n  Run ↔+F Shoulder Check · ↑+F Beg\n  Hold ↓ to crouch · ↓+F Bark\n  Air F Air Punch (8, front only) · air ↑+F Snap\n  Air forward+F Catch · air back+F Dig\n  Air ↓+F Sit\n  G Super Doge Punch, works in air\n  ↔+G Flying Tackle · ↑+G Flame Uppercut\n  ↓+G Tyson Counter; hit during flash: hook\n  WOW: land five different moves to turn on five\n  lights on his belt buckle. Your next special\n  gets a boost and spends them, hit or miss.\nGGB · Five jumps; hold jump to float\n  F Double Chomp · ↔+F Short Sting\n  ↑+F Gummy Uppercut · ↓+F Jelly Sweep\n  Air F Gummy Spin · air ↑+F Bump · air ↓+F Stinger\n  G Sticky Goo · ↔+G Wing Gust (no damage)\n  ↑+G Wing Rise / flip / dive / ripple\n  ↓+G Steel Form: 3s, 40% resist; any hit breaks\nSOVTHPAW · F Jab, elbow, headbutt (press 3×)\n  ↔+F Guitar Swing · run ↔+F Pit Check\n  ↑+F Rising guitar swing · ↓+F Goalkeeper Kick\n  Air F Air Kick · air ↔+F Superman Punch\n  Air ↑+F Backflip Kick · air ↓+F Dive Kick\n  G Power Chord (hold to charge) · ↔+G Sound Wave\n  ↑+G Snapline grapple\n  Ground: hold Down+Special for Sound Orb\n  Release either to end; interruption ends it\n  Reflects projectiles; not melee immunity\nMEPHISTO · F Nightmare Waltz (keep pressing)\n  ↔+F Guardian's Backhand · hold ↓ proud\n  ↑+F Midnight Uppercut · ↓+F Shadow Sweep\n  Air F Orbit Veil · air ↔+F Star Heel\n  Air ↑+F Moon Bloom · air ↓+F Falling Star\n  G Barrier · ↔+G Slumber Burst (hold, release)\n  ↑+G Pair Teleport · ↓+G Dream Hand\nWITCHEER · F Cane Jab string · ↔+F Hook\n  Run ↔+F Vault · ↑+F Flick · ↓+F Trip\n  Hold ↓ crouch; release to rise; fresh F only\n  Platforms: ↓ drops first\n  G Cane Boomerang: hits going out and coming back\n  Cane away: F boxes instead\n  ↔+G Coin Toss · ↑+G Air Swim · ↓+G Absorb\nDON PIEDRO SAVASTANO · F Chest Chops (hold for 5)\n  ↔+F Ki Palm · run ↔+F Lariat (both sides)\n  ↑+F Headbutt · ↓+F WOO Chop (WOO on hit)\n  Diagonal down + F Bear Trap\n  Air F Single Hurricane (7, spinning kick)\n  Air ↑+F Press\n  Air forward+F Double Axe Handle\n  Air back+F Hip Attack · air ↓+F Diving Elbow\n  G: ground Spirit Bomb / air Final Flash\n  ↔+G RKO, ground or air · ↑+G Blast Off\n  Hold ↓+G Power Up: KI lights up his armor.\n  He is wide open. Chops and Ki Palm add KI too.\n  Full KI: golden fur and a blue-white aura.\n  G spends all KI. More KI means a bigger blast.\nFLOWNIUM · ↓+G Suit Up, three stages\n  25 damage breaks the plating: down a stage\n  JACKET · F Jab, Gauntlet Cross · ↔+F Hook\n  ↑+F Piston Uppercut · ↓+F Shin Kick\n  G Rocket Punch · ↔+G Burst Step · ↑+G Haul\n  Air F Flare Spin · air ↑+F Skyhook\n  Air forward+F Drive · air back+F Back Burner\n  Air ↓+F Hammer Drop\n  GAUNTLETS · F Twin Jab, Backhand · ↔+F Chop\n  ↑+F Twin Riser · ↓+F Hydraulic Sweep\n  G Charge Shot (hold) · ↔+G Dash · ↑+G Lift\n  Air F Gyro · air ↑+F Uplink\n  Air forward+F Double Hammer · air back+F Back Fist\n  Air ↓+F Pile Driver\n  SUIT · F Haymaker · ↔+F Shoulder Charge\n  ↑+F Two-Fist · ↓+F Ground Slam · hold jump Hover\n  G Palm Beam · ↔+G Ram Jet · ↑+G Full Burn\n  Air F Meteor Fist · air ↑+F Skybreaker\n  Air ↓+F Dropship\n  ↓+G Purge · light hits do not flinch him\nFLEETY · F Business Casual (press 3×)\n  Elbow, then kicks. A 4th press spends a Last Cent\n  ↔+F Executive Decision · run ↔+F Late for Work\n  ↑+F Promotion · ↓+F Budget Cuts\n  Air F Pocket Check · air ↑+F Shakedown\n  Air forward+F Bounced Cheque · air back+F Kickback\n  Air ↓+F Bear Market (a Last Cent adds a coin burst)\n  G Loose Change · ↔+G Overdraft\n  ↑+G Corporate Ladder · ↓+G Insufficient Funds\n  The spinning coin means he is holding a Last Cent:\n  check a hit with ↓+G to earn it\nQUARK · F Palm Strike, Spark Cross, Ring Breaker\n  ↔+F Phase Swipe · run ↔+F Phase Lunge\n  ↑+F Spark Uppercut · ↓+F Energy Sweep\n  Air F Crackling Field · air ↑+F Energy Pop\n  Air forward+F Phase Slash\n  Air back+F Back-Phase Elbow · air ↓+F Phase Dive\n  G Overload (hold); a full charge costs him 8%\n  ↔+G Phase Rush: farther with rings out,\n  and each ring it crosses bursts\n  ↑+G Quantum Leap leaves three rings\n  ↓+G Collapse: jump to the nearest ring in reach\nHERMES CRAB · F Quick Jab, press again: Backhand Swipe\n  ↔+F Overhead Chop · ↑+F Piston Uppercut\n  ↓+F Hydraulic Sweep\n  Air F Two-Sided Cannon Pulse\n  Air ↔+F Forward Cannon Burst\n  Air ↑+F Twin Upward Cannons\n  Air ↓+F Claw Hammer Drop\n  G Claw Blast (hold, then release)\n  ↔+G Rocket Dash · ↑+G Thruster Rise\n  ↓+G Bomb Drop\nNOUS GIRL · F Snare, Hi-Hat, Kick Drum (press 3×)\n  ↔+F Turntable · run ↔+F Crowd Surf\n  ↑+F Treble Kick · ↓+F Breakbeat (both sides)\n  Air F Feedback · air ↑+F High Note\n  Air forward+F Side B · air back+F Rewind\n  Air ↓+F Bass Stomp\n  G Bass Note · ↔+G Beat Step · ↑+G Volume Up\n  ↓+G Drop the Beat: spends all her Groove\n  The ring at her feet closes on every beat. Start\n  a move as it turns pink: it hits harder, and if\n  it lands she stores Groove (pink beads, 3 at most).\n  G again on the beat chains Beat Step twice more.\nADOLAN · F Prick, Prod, Bell Ringer (press 3×)\n  ↔+F Lance · run ↔+F Joust\n  ↑+F Sun Spikes · ↓+F Ankle Biter\n  Air F Sun Wheel · air ↑+F Fanfare\n  Air forward+F Sky Lance · air back+F Toll\n  Air ↓+F Pike Drop\n  G Horn Call: tap for one brother, hold for more\n  ↔+G Spear Vault · ↑+G Spiral Lift · ↓+G Hypno Eye\n  The gold lights over his head are the brothers at\n  home. Each one sent needs 6s to get back. With\n  none home the horn only toots and his lift is low.\n  Hypno Eye sleeps an opponent who is looking at him.\nARTS BRO · F Pencil, Ink, Colour (press 3×)\n  ↔+F Broad Stroke · run ↔+F Smear\n  ↑+F Highlight · ↓+F Drop Shadow (both sides)\n  Air F Splatter · air ↑+F Skyline\n  Air forward+F Crop · air back+F Background\n  Air ↓+F Drip\n  G Ink Bolt · ↔+G Brush Dash · ↑+G Flourish\n  ↓+G Living Sketch: spends the paint over his palm\n  on a drawing of himself. It stands 8s, splatters\n  whoever touches it and throws every Ink Bolt he\n  throws. ↓+G again bursts it. The paint refills\n  once the drawing is gone.\nGLITCHWAVE · F Tear, Bit Flip, Crash (press 3×)\n  ↔+F Lag Spike · run ↔+F Overrun\n  ↑+F Overflow · ↓+F Z-Fight\n  Air F Infinite Loop · air ↑+F Skybox\n  Air forward+F Scanline · air back+F Rollback\n  Air ↓+F Dropped Frame\n  G Glitch Knife · ↔+G Frame Skip · ↑+G Cape Warp\n  ↓+G Rewind: back to where his Echo stands\n  The Echo repeats what he did 1.2s ago. When it\n  stands apart from him it lights up and its\n  strikes hit for half damage. A hit on him breaks\n  the Echo for a moment.\nGOTTZ · F Swat, Forearm, Dome (press 3×)\n  ↔+F Stiff Arm · run ↔+F Big Boot\n  ↑+F Time Check · ↓+F Doorstop\n  Air F Cannonball · air ↑+F Header\n  Air forward+F Both Boots · air back+F Trust Fall\n  Air ↓+F Dead Weight\n  G Haymaker (hold to charge) · ↔+G Shoulder Check\n  ↑+G Rising Knee · ↓+G Brace\n  A hit taken while he Braces, or one during a\n  Shoulder Check, does half damage, does not move\n  him and lights an X over his head, up to three.\n  The next Haymaker spends them: +4 damage each.\nTINUVIEL · F Glint, Gleam, Pirouette (press 3×)\n  ↔+F Crescent · run ↔+F Nightingale\n  ↑+F First Star · ↓+F Niphredil (both sides)\n  Air F Starwheel · air ↑+F Corona\n  Air forward+F Comet · air back+F Tresses\n  Air ↓+F Falling Star\n  G Starfall · ↔+G Hair Lash · ↑+G Moonrise\n  Each of those hangs a star over the opponent it\n  hits, up to three. The stars fade after 8s.\n  ↓+G Lullaby: sleeps a starred opponent, longer\n  per star, and takes the stars back.\n  She falls slowly unless you hold ↓.\nREALTIMEUK · Fleety's ground moves and specials\n  (see FLEETY), Last Cent included\n  Air F Pardon Me · air ↑+F Changing of the Guard\n  Air forward+F Mind the Gap · air back+F After You\n  Air ↓+F Queue Jump\nSAHIL · F Sight, Frame (press 2×) · ↔+F Cross Out\n  Run ↔+F Smudge · ↑+F Highlight · ↓+F Horizon\n  Air F Spread · air ↑+F Zenith\n  Air forward+F Vanishing Point\n  Air back+F Blind Spot · air ↓+F Drop Shadow\n  Each special redraws him in an art style for 4.5s\n  and changes his F attacks:\n  G Ink Stroke: INK, every F leaves a stroke that hits\n  ↔+G Samurai Draw: SAMURAI, slow sword, long reach\n  ↑+G Mecha Boost: MECHA, heavy, shrugs off one\n  light hit · ↓+G Chibi Pop: CHIBI, small, fast, weak\n  A plate over his head names the style and drains.\n  A style that ends is crossed out for 3s.\nSIDBIN · F Brush Off, Coat Snap (press 2×)\n  ↔+F Alley Boot · run ↔+F Slip Past (slides behind)\n  ↑+F Collar Up · ↓+F Loose Chain\n  Air F Swirl · air ↑+F Looking Up\n  Air forward+F Heel Down\n  Air back+F Over the Shoulder · air ↓+F Looking Down\n  G Glint: dazzles an opponent who is facing him\n  ↔+G Smoke Drift: passes through · ↑+G Updraft\n  ↓+G About Face: turns a close opponent round;\n  3s wait, shown as two lenses over his head\n  Blind Side: hits on an opponent's back do 1.4×\n  damage. His lenses turn prismatic while he is\n  behind someone in reach.\nGILLE · F Knock Knock (two raps on one press)\n  ↔+F Please Open Your Own Thread: grab and toss\n  Run ↔+F Last Mile · ↑+F Thermos Pop\n  ↓+F Left at the Door\n  Air F Off and On Again · air ↑+F Escalate\n  Air forward+F Bump · air back+F Out of Office\n  Air ↓+F Marked as Resolved\n  G Send Logs: a clipboard that stuns\n  ↔+G What Version Are You On?: sliding trip\n  ↑+G Pinged On My Day Off\n  ↓+G Works On My Machine: counter, only while he\n  stands still\n  The cuff of his beanie turns green once he stands\n  still for 1s. A special started on green is the\n  full version and turns the cuff grey again.\nCOFFEEBLENDER · F Pulse · ↔+F Handle Hook\n  Run ↔+F Rolling Boil · ↑+F Whipped Peak\n  ↓+F Spill\n  Air F Blend · air ↑+F Shaken\n  Air forward+F Cream Top · air back+F Backwash\n  Air ↓+F Grind\n  G Espresso Shot · ↔+G Frappe Dash · ↑+G Froth Up\n  Hold ↓+G Top Up: fills the Caffeine bar, wide open\n  Hits fill the bar too. Full: BUZZED for 6s (wide\n  eyes, orange dials), faster, and Pulse, Blend,\n  Frappe Dash and Grind hit more times. Then a 3s\n  CRASH (spiral eyes, dark dials): slow, bar empty.\nCTHULHU · F Feeler Flick (two lashes on one press)\n  ↔+F Big Head · run ↔+F Belly Slide\n  ↑+F Wing Clap · ↓+F Tail Spin (both sides)\n  Air F Whirl · air ↑+F Dome\n  Air forward+F Reach · air back+F Wing Slap\n  Air ↓+F Plop\n  G Ink Spit: slows for 1.5s\n  ↔+G Tentacle Tug: pulls the opponent in\n  ↑+G Flap Flap Flap\n  Hold ↓+G Figurine: stone for up to 1.5s. Hits do\n  half damage and cannot move him, but he cannot\n  act. In the air the statue drops and hits. Then\n  a 3s wait: the stone wears off him, feet first.\nSUDONIGHTWING · ↓+G Flip the Record: A-Side / B-Side\n  A-SIDE, sword on his back · F Crossfade (two chops)\n  ↔+F Boogie Shoe · run ↔+F Knee Slide\n  ↑+F Fever Point · ↓+F Floor Split (both sides)\n  B-SIDE, sword in hand · F Scratch (two cuts)\n  ↔+F Long Play · run ↔+F Cut the Track\n  ↑+F High Cut · ↓+F Low End\n  Air F Mirror Ball · air ↑+F Treble\n  Air forward+F Drop the Bass · air back+F Backspin\n  Air ↓+F Needle Drop\n  G Spin a Record · ↔+G Fast Forward · ↑+G 45 RPM\n  The flip is an attack itself. B-Side cuts reach\n  further, hit harder and destroy projectiles, but\n  are slower. Each stock starts on the A-Side.\nEMOZILLA · F Whatever · ↔+F Goggle Bonk\n  Run ↔+F Pill Roll · ↑+F Eye Roll · ↓+F Flop\n  Air F Tumble Dry · air ↑+F Not Listening\n  Air forward+F Lean In · air back+F Cold Shoulder\n  Air ↓+F Dead Weight\n  G Heavy Sigh (hold): a breath that pushes\n  ↔+G Rampage: a charge that takes one hit\n  ↑+G Big Huff\n  ↓+G Little Brothers: small copies of him run in\n  and bonk, as many as his size (1, 2 or 3)\n  Zilla: he grows as he is hurt, 1.5× at 50% and 2×\n  at 100%. Bigger, he reaches further and launches\n  harder, and is a bigger target.\nP2 uses , basic / . special (same directions)"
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
