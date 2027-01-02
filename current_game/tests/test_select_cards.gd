extends SceneTree
# The fighter select cards (Mike 12-31: "not exciting enough, or clean enough"): costume dots, the who-plays strip, the
# hover fault, identity lines, READY as an event, live fighters, rendered tiles. Real mouse, key and gamepad events.
#   godot --headless --fixed-fps 60 --path . -s res://tests/test_select_cards.gd
const Menu = preload("res://scripts/temple_match_setup.gd")
const Config = preload("res://scripts/match_config.gd")
const Scope = preload("res://scripts/release_scope.gd")
const Identity = preload("res://scripts/select_identity.gd")
const Posed = preload("res://scripts/posed_taunt.gd")
var checks := 0
var failures := 0
var menu

func ok(pass_it: bool, what: String) -> void:
	checks += 1
	if not pass_it:
		failures += 1
		print("FAIL ", what)

func _initialize(): run.call_deferred()

func frames(n: int) -> void:
	for i in n: await process_frame

func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.keycode = code; e.physical_keycode = code; e.pressed = down
		Input.parse_input_event(e)
		await frames(3)

func pad(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = button; e.pressed = down
		Input.parse_input_event(e)
		await frames(3)

func move_to(at: Vector2) -> void:
	var e := InputEventMouseMotion.new(); e.position = at; e.global_position = at
	root.push_input(e, true)
	await frames(2)

func hover(c: Control) -> void:
	await move_to(c.get_global_rect().get_center())

func click(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	await move_to(at)
	for down in [true, false]:
		var e := InputEventMouseButton.new(); e.position = at; e.global_position = at
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down
		root.push_input(e, true)
		await frames(2)

# The page with a test's own costume counts laid over it, through a subclass made here: no costume list is touched.
# dot_counts: id -> how many costumes its dots offer. (Names are never laid over: they come from the game's tables.)
func variant() -> GDScript:
	var s := GDScript.new()
	s.source_code = "extends \"res://scripts/temple_match_setup.gd\"\nvar dot_counts := {}\n" \
		+ "func costume_list(id: String) -> Array:\n	var ids: Array = super.costume_list(id)\n	if not dot_counts.has(id): return ids\n" \
		+ "	var out := []\n	for k in int(dot_counts[id]): out.append(ids[k] if k < ids.size() else \"x%d\" % k)\n	return out\n"
	s.reload()
	return s

func open(live := true, dot_counts := {}) -> void:
	if dot_counts.is_empty(): menu = Menu.new()
	else:
		menu = variant().new()
		menu.dot_counts = dot_counts
	menu.live_models = live
	root.add_child(menu)
	await frames(12)

func close() -> void:
	menu.queue_free()
	await frames(4)

func settle(limit_ms := 20000) -> void:   # every card's body is in (files come from the loader thread, in real time)
	var deadline := Time.get_ticks_msec() + limit_ms
	await frames(2)
	while not menu.live_ready() and Time.get_ticks_msec() < deadline:
		OS.delay_msec(2)
		await process_frame
	await frames(3)

func card(i: int) -> Dictionary: return menu.t_cards[i]
func costume_of(i: int) -> String: return str(menu.rows[i].costume.get_selected_metadata())
func fighter_of(i: int) -> String: return str(menu.rows[i].character.get_selected_metadata())
func views() -> Array: return menu.find_children("*", "SubViewport", true, false)
func plinths_shown() -> Array:
	var out := []
	for i in 4:
		if menu.scene.plinths[i].root.visible: out.append(i)
	return out
func bodies_in_scene() -> int:
	var n := 0
	for i in 4: n += menu.scene.anchor(i).get_child_count()
	return n
func ringed(i: int) -> String:   # the costume whose dot carries the white ring
	var out := ""
	for d in card(i).dots.get_children():
		if d.get_theme_stylebox("normal").border_color == Color.WHITE: out += str(d.get_meta("costume"))
	return out

func run():
	# `-- absent=emo,sudonightwing` runs the whole test with those fighters not playable, which hides them from the
	# roster the way a newcomer whose folder is not complete is hidden (release_scope.gd). The game first ships without
	# those two (23 shown, two rows) and gets them later (25 shown, three rows): the page must be right in both states.
	# `-- only=release,cycles` runs only the sections named (for working on one; the whole test is the proof).
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("absent="):
			for id in a.get_slice("=", 1).split(","): Scope.PLAYABLE.erase(id)
		if a.begins_with("only="): only = Array(a.get_slice("=", 1).split(","))
	for step in [["dots", dots], ["strip", strip], ["hover_fault", hover_fault], ["identity", identity], ["ready", ready], ["live", live], ["scene", scene],
			["tiles", tiles], ["sound", sound], ["build_up", build_up], ["director", director], ["release", release], ["cycles", cycles]]:
		if only.is_empty() or step[0] in only: await step[1].call()
	await frames(3)
	OS.delay_msec(400)   # let the last menu sound end before the engine goes
	await frames(3)
	print("SELECT_CARDS checks=", checks, " failures=", failures)
	quit(1 if failures else 0)

# ---------- 1. costume dots ----------
func dots():
	# (the numbers of costumes are pinned for this section, so it does not break when fighters are given more:
	# Teknium's first four, GGB's first six, Quark's one)
	await open(false, {"teknium": 4, "ggb": 6, "quark": 1})
	var c := card(0)
	ok(not menu.rows[0].costume.visible and not menu.cards[0].box.get_node("CostumeNext").visible and not menu.cards[0].box.get_node("CostumePrevious").visible, "the old costume bar and its arrows are off the card")
	ok(fighter_of(0) == "teknium" and c.dots.visible and c.dots.get_child_count() == 4, "Teknium has four dots (%d)" % c.dots.get_child_count())
	ok(ringed(0) == costume_of(0), "the chosen costume is the ringed dot (%s / %s)" % [ringed(0), costume_of(0)])
	var seen := {}
	for d in c.dots.get_children(): seen[d.get_meta("colour").to_html(false)] = true
	ok(seen.size() == 4, "the four dots have four colours (%d)" % seen.size())
	# click
	await click(c.dots.get_child(2))
	ok(costume_of(0) == "03" and ringed(0) == "03", "a click on the third dot chooses the third costume (%s, ring %s)" % [costume_of(0), ringed(0)])
	ok(c.info.text == Config.costume_name("teknium", "03"), "the costume's name shows when it changes (%s)" % c.info.text)
	# C / V
	await move_to(Vector2(640, 700))
	await key(KEY_V); ok(costume_of(0) == "04" and ringed(0) == "04", "V steps to the next costume (%s)" % costume_of(0))
	await key(KEY_V); ok(costume_of(0) == "01", "V wraps round (%s)" % costume_of(0))
	await key(KEY_C); ok(costume_of(0) == "04", "C steps back (%s)" % costume_of(0))
	# gamepad X / Y
	await pad(JOY_BUTTON_Y); ok(costume_of(0) == "01" and ringed(0) == "01", "pad Y steps to the next costume (%s)" % costume_of(0))
	await pad(JOY_BUTTON_X); ok(costume_of(0) == "04" and c.info.text == Config.costume_name("teknium", "04"), "pad X steps back and names it (%s, %s)" % [costume_of(0), c.info.text])
	await frames(130)   # about two seconds at the fixed frame rate
	ok(c.info.text == Identity.line("teknium"), "the name gives way to the identity line again (%s)" % c.info.text)
	# 1 costume: no dots. 6 costumes: six dots, inside the card, clear of the name plate and the strip
	menu.activate_slot(0); menu.select_fighter("quark"); await frames(3)
	ok(not c.dots.visible and c.dots.get_child_count() == 0, "a fighter with one costume has no dots")
	for n in [2, 3, 4]:
		for i in 4: menu.rows[i].kind.select(1 if i < n else 2)
		menu.rows[0].kind.select(0); menu.activate_slot(0); menu.select_fighter("ggb"); await frames(3)
		ok(c.dots.get_child_count() == 6, "GGB has six dots with %d players (%d)" % [n, c.dots.get_child_count()])
		var box: Rect2 = menu.cards[0].box.get_global_rect()
		var area: Rect2 = c.dots.get_global_rect()
		ok(box.encloses(area), "the six dots are inside the card with %d players" % n)
		ok(area.end.y <= c.plate.root.get_global_rect().position.y + 12.0 and not area.intersects(c.strip.get_global_rect()), "the dots are clear of the name plate and the strip with %d players" % n)
		ok(not area.intersects(c.tag.get_global_rect()), "the dots are clear of the player tag with %d players" % n)
	await close()

# ---------- 2. the who-plays strip ----------
func strip():
	await open(false)
	var c := card(1)
	for key_name in ["kind", "device", "difficulty", "team"]:
		ok(not menu.rows[1][key_name].visible, "the old %s dropdown is off the card" % key_name)
	ok(c.kind.text == "CPU" and c.who.text == "NORMAL" and not c.team.visible, "P2 starts as CPU, Normal, no team (%s %s)" % [c.kind.text, c.who.text])
	# difficulty: every one is reached by pressing the same part
	var reached := {}
	for n in 3:
		await click(c.who)
		reached[Config.DIFFICULTIES[menu.rows[1].difficulty.selected]] = c.who.text
	ok(reached.size() == 3 and reached.get("hard") == "HARD" and reached.get("easy") == "EASY", "every difficulty is reached (%s)" % [reached])
	# human / cpu
	await click(c.kind)
	ok(menu.rows[1].kind.selected == 0 and c.kind.text == "HUMAN" and c.who.text == "KEYBOARD 2" and menu.active_slot == 1, "one click makes P2 a human on Keyboard 2 (%s %s)" % [c.kind.text, c.who.text])
	# devices: two gamepads are offered beside the keyboard; each is reached
	for id in [0, 1]:
		menu.rows[1].device.add_item("Pad %d: Test Pad With A Long Name" % (id + 1)); menu.rows[1].device.set_item_metadata(menu.rows[1].device.item_count - 1, id)
	var devices := {}
	for n in 3:
		await click(c.who)
		devices[menu.rows[1].device.get_item_metadata(menu.rows[1].device.selected)] = c.who.text
	ok(devices.size() == 3 and devices.get(0) == "PAD 1" and devices.get(1) == "PAD 2" and devices.get(-1) == "KEYBOARD 2", "every device is reached (%s)" % [devices])
	# keyboard and gamepad press the same parts
	c.who.grab_focus(); await frames(2)
	await key(KEY_ENTER); ok(menu.rows[1].device.get_item_metadata(menu.rows[1].device.selected) == 0, "Enter on the focused part steps it (%s)" % c.who.text)
	await pad(JOY_BUTTON_A); ok(menu.rows[1].device.get_item_metadata(menu.rows[1].device.selected) == 1, "pad A on the focused part steps it (%s)" % c.who.text)
	c.kind.grab_focus(); await frames(2)
	await key(KEY_ENTER); ok(menu.rows[1].kind.selected == 1, "Enter on HUMAN makes the slot a CPU again")
	# the d-pad gets from the roster to a card's strip
	menu.tiles[menu.ORDER[menu.ORDER.size() - 1]].grab_focus(); await frames(3)
	var focus: Control = null
	for n in 4:
		await pad(JOY_BUTTON_DPAD_DOWN)
		focus = root.gui_get_focus_owner()
		if focus and focus.get_parent() and focus.get_parent().name == "WhoStrip": break
	ok(focus != null and focus.get_parent() != null and focus.get_parent().name == "WhoStrip", "d-pad down from the roster reaches a who-plays strip (at %s)" % (focus.name if focus else "nothing"))
	# teams, with four players on the narrowest cards
	await click(menu.add_button); await click(menu.add_button)
	ok(menu.rows[2].kind.selected == 1 and menu.rows[3].kind.selected == 1 and not menu.add_button.visible, "+ PLAYER brings in P3 and P4")
	menu.mode.select(1); menu._refresh(); await frames(3)
	for i in 4:
		var ci := card(i)
		ok(ci.team.visible and ci.team.text == "TEAM " + "AB"[menu.rows[i].team.selected], "P%d shows its team in team mode (%s)" % [i + 1, ci.team.text])
		var was: int = menu.rows[i].team.selected
		await click(ci.team)
		ok(menu.rows[i].team.selected == 1 - was and ci.team.text == "TEAM " + "AB"[1 - was], "one click moves P%d to the other team" % (i + 1))
		await click(ci.team)
		var box: Rect2 = menu.cards[i].box.get_global_rect()
		ok(ci.strip.get_global_rect().end.x <= box.end.x - 6.0 and ci.strip.get_global_rect().position.x >= box.position.x + 6.0, "P%d's strip fits the four-player card (%.0f of %.0f)" % [i + 1, ci.strip.size.x, box.size.x])
	# the longest strip there is: a human with no gamepad, in a team
	menu.rows[2].kind.select(0); menu._refresh(); await frames(3)
	ok(card(2).who.text == "NO GAMEPAD" and card(2).strip.get_global_rect().end.x <= menu.cards[2].box.get_global_rect().end.x - 6.0, "HUMAN, NO GAMEPAD, TEAM fits the four-player card (%.0f wide)" % card(2).strip.size.x)
	menu.rows[2].kind.select(1); menu._refresh()
	# remove player
	await click(card(3).remove)
	ok(menu.rows[3].kind.selected == 2 and not menu.cards[3].box.visible and menu.add_button.visible, "the cross removes P4 and + PLAYER is back")
	await close()

# ---------- 3. the hover fault: a card describes one fighter at a time ----------
func hover_fault():
	await open(false, {"quark": 1})   # (pinned to one Quark costume, as the dots section is: he is given more later)
	var c := card(0)
	var own := costume_of(0)
	await hover(menu.tiles["ggb"])
	ok(menu.preview_id == "ggb" and c.plate.label.text == menu.display_name("ggb"), "the card names the fighter under the cursor (%s)" % c.plate.label.text)
	ok(c.info.text == Identity.line("ggb"), "its line is that fighter's (%s)" % c.info.text)
	ok(c.dots.get_child_count() == Config.costume_ids("ggb").size() and ringed(0) == Config.default_costume("ggb"), "its dots are that fighter's costumes (%d, ring %s)" % [c.dots.get_child_count(), ringed(0)])
	var words := []
	for l in menu.cards[0].box.find_children("*", "Label", true, false):
		if l.is_visible_in_tree(): words.append(l.text)
	for b in menu.cards[0].box.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree(): words.append(str(b.get("text")))
	ok(Config.costume_name("teknium", own) not in words, "nothing on the card names the picked fighter's costume (%s)" % [words])
	await key(KEY_V)
	ok(ringed(0) == "02" and c.info.text == Config.costume_name("ggb", "02") and costume_of(0) == own, "V changes the costume of the fighter under the cursor, not of the pick (ring %s, %s, pick still %s)" % [ringed(0), c.info.text, costume_of(0)])
	await click(menu.tiles["ggb"])
	ok(fighter_of(0) == "ggb" and costume_of(0) == "02", "picking it keeps the costume chosen while looking (%s %s)" % [fighter_of(0), costume_of(0)])
	await hover(menu.tiles["quark"])
	ok(c.plate.label.text == menu.display_name("quark") and not c.dots.visible, "a one-costume fighter under the cursor shows no dots and no costume name")
	await move_to(Vector2(640, 700))
	ok(menu.preview_id == "" and c.plate.label.text == menu.display_name("ggb") and ringed(0) == "02", "with the cursor off the roster the card is the pick again")
	await close()

# ---------- 4. identity lines ----------
func identity():
	await open(false)
	ok(Identity.line("nobody_by_this_name") == "", "a fighter with no entry has no line")
	var font: Font = menu.f_pal
	for n in [2, 3, 4]:
		for i in 4: menu.rows[i].kind.select(1 if i < n else 2)
		menu.rows[0].kind.select(0)
		for id in menu.ORDER:
			menu.activate_slot(0); menu.select_fighter(id)
			var c := card(0)
			var line: String = Identity.line(id)
			ok(c.info.text == line, "%s shows its line with %d players" % [id, n])
			if n == 2: ok(line != "", "%s has a line" % id)
			var need: Vector2 = font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, c.info.size.x, menu.FS_BODY)
			var one: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, menu.FS_BODY).x
			ok(one <= c.info.size.x * (1.0 if n == 2 else 2.0) - (0.0 if n == 2 else 40.0) and need.y <= c.info.size.y + 6.0, "%s's line fits the %d-player card (%.0f px of text, row %.0f x %.0f, needs %.0f high)" % [id, n, one, c.info.size.x, c.info.size.y, need.y])
			ok(menu.cards[0].box.get_global_rect().encloses(c.info.get_global_rect()) and not c.info.get_global_rect().intersects(c.strip.get_global_rect()), "%s's line is inside the card and clear of the strip with %d players" % [id, n])
	await close()
	# a locked fighter: no name, no line, no body; the card stays on the pick
	Scope.PLAYABLE.erase("mephisto")
	await open(true)
	await hover(menu.tiles["mephisto"])
	var c0 := card(0)
	ok(menu.tiles["mephisto"].get_node("Name").text == "???" and menu.preview_id == "", "a locked fighter's tile says ??? and is not previewed")
	ok(c0.plate.label.text == menu.display_name(fighter_of(0)) and c0.info.text == Identity.line(fighter_of(0)), "the card keeps the picked fighter's name and line (%s)" % c0.plate.label.text)
	await click(menu.tiles["mephisto"])
	await settle()
	ok(fighter_of(0) != "mephisto" and menu.error_label.text != "" and (c0.live == null or c0.live.live_id() != "mephisto"), "a locked fighter cannot be picked and gets no live body (%s)" % menu.error_label.text)
	await close()
	Scope.PLAYABLE.append("mephisto")

# ---------- 5. ready is an event ----------
func ready():
	await open(false)
	ok(menu.go.disabled and menu.go.modulate.a == 0.0 and not menu.ready_valid, "no READY sash before anyone has picked")
	ok(menu.prompt.visible and menu.prompt.text.begins_with("P1 ") and menu.prompt.text.contains("PICK"), "the strip says who still has to pick (%s)" % menu.prompt.text)
	var hints: Control = menu.canvas.get_node("KeyHints")
	ok(hints is HBoxContainer and hints.is_visible_in_tree() and hints.get_global_rect().end.x < 560.0, "the key hints are built at a readable size and end before the sash (%s)" % hints.get_global_rect())
	var smallest := 99
	for l in hints.get_children(): smallest = mini(smallest, l.get_theme_font_size("font_size"))
	ok(smallest >= 14, "the smallest letters in the key hints are %d px" % smallest)
	# Start before ready: nothing starts, the prompt answers
	await pad(JOY_BUTTON_START)
	ok(not menu.stage_page.visible and menu.active_slot == 0, "pad Start before ready does not start a match")
	# the focus cannot sit on the hidden sash (main.gd puts it there when the page opens)
	menu.go.grab_focus(); await frames(4)
	ok(root.gui_get_focus_owner() != menu.go, "the focus leaves the hidden sash (%s)" % (root.gui_get_focus_owner().name if root.gui_get_focus_owner() else "none"))
	# Enter before ready picks the fighter under the cursor; it does not start
	menu.tiles["turbofit"].grab_focus(); await frames(3)
	await key(KEY_ENTER)
	ok(not menu.stage_page.visible and fighter_of(0) == "turbofit", "Enter before ready picks (%s) and does not start" % fighter_of(0))
	ok(menu.ready_valid and not menu.go.disabled and not menu.prompt.visible, "the sash arrives with the last pick")
	await frames(20)
	ok(menu.go.modulate.a > 0.95 and absf(menu.go.position.x - 560.0) < 1.0 and menu.go.scale.is_equal_approx(Vector2.ONE), "the sash has slammed into its place (a %.2f x %.0f)" % [menu.go.modulate.a, menu.go.position.x])
	var sound = menu.audio
	ok(sound != null and int(sound.counts.get("ui_ready", 0)) == 1, "it arrives with a sound")
	ok(root.gui_get_focus_owner() == menu.go, "with keys the cursor goes to the sash")
	# + PLAYER: the sash leaves until the new player has picked
	await click(menu.add_button)
	ok(not menu.ready_valid and menu.go.disabled and menu.prompt.visible and menu.prompt.text.begins_with("P3 "), "+ PLAYER sends the sash away (%s)" % menu.prompt.text)
	await frames(12)
	ok(menu.go.modulate.a < 0.05, "the sash is gone")
	OS.delay_msec(300)   # the sound has a real-time gap of a quarter second between two plays
	await click(menu.tiles["quark"])
	ok(menu.ready_valid and fighter_of(2) == "quark", "it returns when the new player has picked")
	await frames(14)
	ok(int(sound.counts.get("ui_ready", 0)) == 2, "and sounds again")
	# a CPU made human has to pick; made CPU again it is ready
	await click(card(1).kind)
	ok(not menu.ready_valid and menu.prompt.text.begins_with("P2 "), "a slot switched to Human has to pick (%s)" % menu.prompt.text)
	await click(card(1).kind)
	ok(menu.ready_valid, "switched back to CPU it is ready")
	# ready: Enter on the sash, or Start, opens the stage page
	await frames(14)
	menu.go.grab_focus(); await frames(3)
	await key(KEY_ENTER)
	ok(menu.stage_page.visible, "Enter on the sash goes on to the stage page")
	menu.return_to_fighters(); await frames(3)
	ok(menu.ready_valid and menu.go.modulate.a > 0.95, "back from the stage page the sash is still there")
	await pad(JOY_BUTTON_START)
	ok(menu.stage_page.visible, "pad Start goes on when everyone is ready")
	await close()
	# code and tests start a match as before, ready or not
	await open(false)
	menu.go.pressed.emit()
	ok(menu.stage_page.visible, "the start button's signal still starts from code before anyone has picked")
	await close()
	# a rematch: the page is kept, hidden, through the match and comes back ready
	await open(false)
	await click(menu.tiles["fleety"])
	menu.hide(); await frames(3); menu.show(); menu.return_to_fighters(); await frames(3)
	ok(menu.ready_valid and not menu.go.disabled, "shown again after a match the page is ready")
	await close()

# ---------- 6. live fighters ----------
func live():
	# the one-line switch: off, still pictures stand on the plinths and no body is built
	await open(false)
	await frames(20)
	ok(menu.live_count() == 0 and bodies_in_scene() == 0 and menu.cards[0].full.visible and menu.cards[0].full.texture != null, "with the switch off the plinths keep still pictures and no body is built")
	await close()
	await open(true)
	ok(not card(0).live.is_live() and menu.cards[0].full.visible and menu.cards[0].full.texture != null, "the still picture shows while the body loads")
	await settle()
	ok(menu.live_count() == 2 and not menu.cards[0].full.visible and card(0).live.visible, "two cards, two live bodies, the still pictures hidden (%d)" % menu.live_count())
	ok(bodies_in_scene() == 2 and views().size() == 1 and plinths_shown() == [0, 1], "one scene for the whole page: two plinths, two bodies, one viewport (%d bodies, %d viewports)" % [bodies_in_scene(), views().size()])
	for i in 2:
		var l = card(i).live
		ok(l.viewport == null and l.stage == menu.scene.anchor(i) and l.bodies[l.shown_key].holder.get_parent() == menu.scene.anchor(i), "P%d's body stands on its plinth in the one scene, with no viewport of its own" % (i + 1))
	ok(menu.scene.viewport.size.x <= int(menu.scene.size.x) + 1 and menu.scene.viewport.size.y <= int(menu.scene.size.y) + 1, "the scene is drawn no larger than it shows (%s)" % [menu.scene.viewport.size])
	# every fighter: the right body in the right costume, its taunt and line on a pick, then idle again
	var c := card(0)
	var worst := 0.0
	var worst_id := ""
	for id in menu.ORDER:
		menu.activate_slot(0); menu.select_fighter(id)
		var showed_still: bool = menu.cards[0].full.visible or c.live.is_live()
		await settle()
		var body: Dictionary = c.live.bodies.get(c.live.shown_key, {})
		ok(showed_still and c.live.is_live() and c.live.live_id() == id and c.live.live_costume() == costume_of(0), "%s is live on the card in costume %s" % [id, costume_of(0)])
		if not c.live.is_live(): continue
		if float(c.live.build_ms.get(c.live.shown_key, 0.0)) > worst: worst = c.live.build_ms[c.live.shown_key]; worst_id = id
		var meshes := 0
		for m in body.holder.find_children("*", "MeshInstance3D", true, false):
			if m.mesh and m.is_visible_in_tree(): meshes += 1
		ok(meshes > 0, "%s has a visible mesh" % id)
		if "costume_id" in body.visual: ok(str(body.visual.costume_id) == costume_of(0), "%s's body wears costume %s" % [id, costume_of(0)])
		var line: String = str(Posed.DATA[id].line) if Posed.has(id) else ""
		ok(float(body.taunt) >= 0.0 and float(body.taunt_len) > 0.5, "%s taunts when picked (%.1f s)" % [id, float(body.get("taunt_len", 0.0))])
		ok(c.quote.visible == (line != "") and (line == "" or c.quote.text.contains(line)), "%s's taunt line shows as in a match (%s)" % [id, c.quote.text if c.quote.visible else "none"])
		if c.quote.visible: ok(menu.cards[0].box.get_global_rect().grow(2).encloses(c.quote.get_global_rect()), "%s's line is inside the card" % id)
		await frames(int(float(body.taunt_len) * 60.0) + 40)
		ok(float(body.taunt) < 0.0 and not c.quote.visible, "%s is idling again and the line is gone" % id)
	print("slowest body to build on the main thread: ", worst_id, " ", snappedf(worst, 0.1), " ms")
	# a second costume: the body changes with the dot
	menu.activate_slot(0); menu.select_fighter("gottz"); await settle()
	await click(c.dots.get_child(1)); await settle()
	ok(c.live.live_id() == "gottz" and c.live.live_costume() == "02" and costume_of(0) == "02", "a dot click puts the second costume's body on the card (%s)" % c.live.live_costume())
	ok(c.live.bodies.size() <= 2, "the card holds at most two bodies (%d)" % c.live.bodies.size())
	# the fighter under the cursor: still picture at once, body after; the pick's body is kept for the way back
	await hover(menu.tiles["tinuviel"])
	ok(menu.cards[0].full.visible and menu.cards[0].full.texture != null and not c.live.is_live(), "under the cursor: the still picture at once")
	await settle()
	ok(c.live.live_id() == "tinuviel" and c.live.bodies.size() == 2 and c.live.bodies.has("gottz/02"), "then its body; the pick's body is kept (%s)" % [c.live.bodies.keys()])
	# a fighter whose body would stall the game while it is built is not built for the cursor, only for a pick
	var heavy := ""
	for id in c.live.PICK_ONLY:
		if id in menu.ORDER: heavy = id; break
	if heavy != "":
		await hover(menu.tiles[heavy]); await frames(30); await settle()
		ok(not c.live.is_live() and menu.cards[0].full.visible and not c.live.bodies.has("tinuviel/01"), "%s under the cursor keeps the still picture (the body would stall the game) and Tinuviel's body is freed (%s)" % [heavy, c.live.bodies.keys()])
	await move_to(Vector2(640, 700)); await frames(3)
	ok(c.live.live_id() == "gottz" and c.live.bodies.size() == 1, "off the roster the pick is back at once, alone (%s)" % [c.live.bodies.keys()])
	# a third player and the stage page
	await click(menu.add_button); await settle()
	ok(menu.live_count() == 3 and bodies_in_scene() == 3 and plinths_shown() == [0, 1, 2] and views().size() == 1, "a third player brings a third plinth and body into the same scene")
	menu.go.pressed.emit(); await frames(4)
	var drawing := 0
	for v in menu.find_children("*", "SubViewport", true, false):
		if v.render_target_update_mode != SubViewport.UPDATE_DISABLED: drawing += 1
	ok(menu.stage_page.visible and drawing == 0, "on the stage page the scene is not drawn (%d)" % drawing)
	menu.return_to_fighters(); await frames(4)
	await click(card(2).remove); await frames(4)
	ok(plinths_shown() == [0, 1] and menu.scene.anchor(2).get_child_count() == 0 and bodies_in_scene() == 2, "removing the player takes its plinth away and frees its body")
	menu.hide(); await frames(4)
	var idle := 0
	for v in views():
		if v.render_target_update_mode == SubViewport.UPDATE_DISABLED: idle += 1
	ok(bodies_in_scene() == 0 and idle == views().size(), "hidden for a match the page keeps no body and draws nothing")
	menu.show(); menu.return_to_fighters(); await settle()
	ok(menu.live_count() == 2, "shown again the bodies come back")
	await close()

# ---------- 6b. the scene ----------
func scene():
	for quality in ["full", "light"]:
		menu = Menu.new(); menu.scene_quality = quality
		root.add_child(menu); await frames(12)
		await settle()
		var sc = menu.scene
		var shadows := []
		for light in sc.world.find_children("*", "Light3D", true, false):
			if light.shadow_enabled: shadows.append(str(light.name))
		if quality == "full":
			ok(shadows == ["Moon"], "FULL: only the moon casts shadows (%s)" % [shadows])
			ok(sc.plinths[0].blob == null and sc.world.get_node("Dust").amount > 30, "FULL: no blobs, all the dust")
			ok(sc.plinths[0].light is OmniLight3D and sc.world.get_node("Dusk").environment.glow_enabled and sc.viewport.msaa_3d == Viewport.MSAA_2X, "FULL: each ring is a small light, glow and 2x MSAA are on")
		else:
			ok(shadows.is_empty(), "LIGHT: no shadows (%s)" % [shadows])
			ok(sc.plinths[0].blob != null and sc.world.get_node("Dust").amount < 20 and sc.viewport.msaa_3d == Viewport.MSAA_DISABLED, "LIGHT: a blob under each fighter, less dust, no MSAA")
			ok(sc.plinths[0].light == null and not sc.world.get_node("Dusk").environment.glow_enabled, "LIGHT: no ring lights and no glow")
		# third pass: the light has a direction
		ok(views().size() == 1 and sc.floor_material.get_shader_parameter("sheen") > 0.0 and sc.world.find_children("*", "Camera3D", true, false).size() == 1, "%s: one viewport and one camera: the floor has a baked sheen, not a second, mirrored render" % quality)
		var rims := []
		for light in sc.world.find_children("Rim*", "DirectionalLight3D", true, false):
			if light.light_cull_mask == sc.BODY_LAYER and not light.shadow_enabled and light.light_color.b > light.light_color.r: rims.append(str(light.name))
		ok(rims.size() == 2, "%s: two cool rim lights from behind that light the fighters only (%s)" % [quality, rims])
		var room_only: DirectionalLight3D = sc.world.get_node("Afterglow")
		var body_only: DirectionalLight3D = sc.world.get_node("BodyFill")
		ok(room_only.light_cull_mask & sc.BODY_LAYER == 0 and body_only.light_cull_mask == sc.BODY_LAYER and body_only.light_energy < 0.6, "%s: the set's side light leaves the fighters alone; the fighters' fill leaves the set alone" % quality)
		# a body whose own shader moves its vertices gets no drawn-over edge (it would be drawn unmoved)
		ok(sc._takes_rim(sc.plinths[0].root.get_child(0)) and not sc._takes_rim(sc.plinths[0].veil), "%s: the edge of light goes on solid meshes, not on see-through ones" % quality)
		ok(sc.world.get_node("Dusk").environment.ambient_light_energy <= 0.35 and sc.world.get_node("Moon").light_energy <= 0.6, "%s: the room itself is dim" % quality)
		var lamp: SpotLight3D = sc.plinths[0].lamp
		ok(lamp.light_color.r > lamp.light_color.b and lamp.global_position.x < sc.plinth_at(0).x - 1.0 and sc.plinths[1].lamp.global_position.x > sc.plinth_at(1).x + 1.0, "%s: each fighter's warm key comes from its own brazier's side" % quality)
		var before: float = lamp.light_energy; var swing := 0.0
		for f in 40:
			await frames(1)
			swing = maxf(swing, absf(lamp.light_energy - before))
		ok(swing > 0.15, "%s: the key flickers with the fire (by %.2f of %.1f)" % [quality, swing, sc.KEY_ENERGY])
		var shafts: Array = sc.shafts
		ok(shafts.size() >= 2 and shafts.size() <= 4 and shafts[0].get_node("ShaftDust") is CPUParticles3D, "%s: %d shafts of light, with dust drifting in them" % [quality, shafts.size()])
		ok(sc.braziers[0].fires.size() == 3 and sc.braziers[0].root.get_node("Embers").emitting and sc.braziers[0].root.get_node("FireBloom") != null, "%s: each fire is three layered sheets with embers and a bloom" % quality)
		ok(sc.columns.size() >= 8 and sc.column_parts.size() == 5 and sc.column_parts[2].multimesh.instance_count == sc.columns.size() and sc.column_parts[2].multimesh.mesh is ArrayMesh, "%s: %d columns, each a foot, a base, a fluted shaft, a capital and a slab, drawn in five draw calls" % [quality, sc.columns.size()])
		ok(sc.pillars.size() == 4 and sc.pillar_parts.size() == 3 and sc.pillar_parts[2].multimesh.mesh is ArrayMesh and absf(sc.pillars[0].x - sc.braziers[0].root.position.x) < 3.5, "%s: two great fluted pillars on a base stand behind each brazier, where its light falls" % quality)
		var overlays := []
		for child in menu.canvas.get_children():
			if child is TextureRect and child != sc and child.position.y < menu.HINT_TOP - 10.0 and child.get_rect().intersects(Rect2(0, sc.position.y + 20.0, 1280, 300)) and child.name not in ["TempleBackdrop"]: overlays.append(str(child.name))
		ok(overlays.is_empty(), "%s: nothing is laid over the scene (no vignette, letterbox or grain): %s" % [quality, overlays])
		ok(bodies_in_scene() == 2, "%s: both bodies are live" % quality)
		await close()
	var unused = Menu.new()
	ok(unused.scene_quality == ("light" if OS.has_feature("web") else "full"), "the quality is LIGHT on the web and FULL elsewhere")
	unused.free()
	await open(true)
	var sc = menu.scene
	var c := card(0)
	for n in [2, 3, 4]:
		for i in 4: menu.rows[i].kind.select(1 if i < n else 2)
		menu.rows[0].kind.select(0)
		var picks := ["gottz", "nous_girl", "bobo", "sidbin"]
		for i in n: menu.activate_slot(i); menu.select_fighter(picks[i])
		menu.activate_slot(0); await click(card(0).dots.get_child(1))   # GottZ's second costume, a different body
		await settle()
		ok(plinths_shown() == range(n) and bodies_in_scene() == n, "%d players: %d plinths, %d bodies (%s)" % [n, n, bodies_in_scene(), plinths_shown()])
		var last_x := -INF
		for i in n:
			var l = card(i).live
			var want_costume := costume_of(i)
			ok(l.live_id() == picks[i] and l.live_costume() == want_costume and l.bodies[l.shown_key].holder.get_parent() == sc.anchor(i), "%d players: P%d's plinth carries %s in costume %s" % [n, i + 1, picks[i], want_costume])
			ok(sc.plinths[i].colour == menu.TPC[i], "P%d's ring is in that player's colour" % (i + 1))
			var at: Vector2 = sc.on_page(sc.plinth_at(i) + Vector3(0, sc.PLINTH_H, 0))
			var box: Rect2 = menu.cards[i].box.get_global_rect()
			ok(absf(at.x - box.get_center().x) < 1.0 and at.x > last_x + 200.0, "P%d's controls are centred under its plinth (%.0f / %.0f)" % [i + 1, at.x, box.get_center().x])
			last_x = at.x
			var ci := card(i)
			var plaque: Rect2 = ci.plate.root.get_global_rect()
			ok(ci.plate.label.text == menu.display_name(picks[i]) and plaque.position.y >= at.y and box.grow(1).encloses(plaque), "P%d's name is on a plaque below the fighter's feet, inside its column (%s)" % [i + 1, ci.plate.label.text])
			ok(plaque.end.y <= ci.info.get_global_rect().position.y and ci.info.get_global_rect().end.y <= ci.strip.get_global_rect().position.y + 1.0 and ci.strip.get_global_rect().end.y <= menu.HINT_TOP, "P%d: plaque, identity line and strip stack without overlap above the hint strip" % (i + 1))
			var body: Node3D = l.bodies[l.shown_key].holder
			ok(is_equal_approx(body.global_position.x, sc.plinth_at(i).x) and body.scale.x > 0.5 and body.scale.x < 1.25, "P%d's body stands on the plinth's middle at a sane scale (%.2f)" % [i + 1, body.scale.x])
			# third pass: three-quarters to the camera, turned towards the middle of the room
			var side: float = signf(sc.plinth_at(i).x) if absf(sc.plinth_at(i).x) > 0.01 else 0.0
			ok(is_equal_approx(l.turn_to, -0.55 * side if side != 0.0 else 0.25), "P%d is asked to stand three-quarters on, towards the middle (%.2f)" % [i + 1, l.turn_to])
			if l.bodies[l.shown_key].get("turned", false):
				var chest: float = l.bodies[l.shown_key].chest
				var faces: float = wrapf(chest + body.rotation.y, -PI, PI)   # where the chest points, 0 being straight at the camera; in a taunt too
				ok(absf(faces - l.turn_to) < 0.02 and absf(faces) < 0.8, "%s's chest, read from its shoulders, points %.0f degrees off the camera: not a profile" % [picks[i], rad_to_deg(faces)])
			# the rim lights light what is on the fighters' layer, and only that
			var off_layer := 0
			for v in sc.anchor(i).find_children("*", "VisualInstance3D", true, false):
				if v.layers != sc.BODY_LAYER: off_layer += 1
			ok(off_layer == 0, "every drawn part of P%d's fighter is on the fighters' layer (%d are not)" % [i + 1, off_layer])
			# and the edge of light from behind is drawn over its solid meshes
			var edged := 0; var wrong := 0
			for v in sc.anchor(i).find_children("*", "MeshInstance3D", true, false):
				if v.material_overlay == sc.plinths[i].rim: edged += 1
				elif v.material_overlay != null and v.material_overlay.resource_path == "" and v.material_overlay is ShaderMaterial and v.material_overlay.shader == sc.plinths[i].rim.shader: wrong += 1
			ok(edged > 0 and wrong == 0, "%s carries its own plinth's rim light on %d meshes" % [picks[i], edged])
		var tall: float = sc.on_page(Vector3(0, sc.PLINTH_H, 0)).y - sc.on_page(Vector3(0, sc.PLINTH_H + sc.TALL, 0)).y
		# (with up to 24 fighters the roster is 140 px tall and the scene 425; past that, 176 and 389)
		var tall_roster: bool = menu.ORDER.size() > menu.TWO_ROW_MAX
		ok(tall >= ((215.0 if n == 2 else 206.0) if tall_roster else (245.0 if n == 2 else 232.0)), "with %d players and %d fighters in the roster the tallest fighter stands %.0f px tall" % [n, menu.ORDER.size(), tall])
		ok(sc.camera.global_position.y < sc.PLINTH_H + sc.TALL * 0.5, "the camera is below the fighters' chests (%.2f m): the shot looks up at them" % sc.camera.global_position.y)
		ok(is_equal_approx(sc.plinth_at(0).x, -sc.plinth_at(n - 1).x), "%d plinths are spread evenly about the middle" % n)
		ok(sc.position.y == menu.roster_more[-1].position.y + menu.roster_more[-1].size.y + menu.CORNICE if not menu.roster_more.is_empty() else true, "the scene starts under the roster's real bottom edge")
	# a pick: the ring flares and the nearer brazier surges; the fighter under the cursor rises out of shadow
	await frames(70)
	menu.activate_slot(3); await click(menu.tiles["fleety"])
	ok(sc.plinths[3].flare > 0.8 and sc.braziers[1].power > 1.5 and is_equal_approx(sc.braziers[0].power, 1.0), "a pick on the right: that plinth's ring flares and the right brazier surges (%.2f, %.2f)" % [sc.plinths[3].flare, sc.braziers[1].power])
	await settle(); await frames(90)
	ok(sc.plinths[3].flare < 0.05 and sc.braziers[1].power < 1.05 and sc.plinths[3].shade < 0.01, "and both settle again")
	await hover(menu.tiles["tinuviel"]); await frames(2)
	ok(menu.cards[3].full.visible, "under the cursor: the still picture first")
	await settle()
	ok(card(3).live.live_id() == "tinuviel" and sc.plinths[3].shade > 0.5 and sc.plinths[3].lamp.light_energy < sc.KEY_ENERGY * 0.7, "the body arrives in shadow, on the active player's plinth (shade %.2f)" % sc.plinths[3].shade)
	ok(float(sc.plinths[3].rim.get_shader_parameter("amount")) < 0.5, "and its rim light is down with its key")
	await frames(24)
	ok(sc.plinths[3].shade > 0.2 and sc.plinths[3].shade < 0.4, "its lamp has come up within 0.4 s; a fighter only looked at keeps a little shadow (%.2f)" % sc.plinths[3].shade)
	await move_to(Vector2(640, 700)); await frames(20)
	ok(card(3).live.live_id() == "fleety" and sc.plinths[3].shade < 0.05, "off the roster the pick stands lit again")
	# the camera drifts; nothing the player clicks moves with it
	var boxes := []
	for i in 4: boxes.append(menu.cards[i].box.get_global_rect())
	var cam_at: Vector3 = sc.camera.global_position
	var strip_at: Vector2 = card(1).kind.get_global_rect().position
	await frames(400)
	var still := true
	for i in 4:
		if menu.cards[i].box.get_global_rect() != boxes[i]: still = false
	var moved: float = sc.camera.global_position.distance_to(cam_at)
	ok(moved > 0.002 and moved < 0.12, "the camera drifts a few centimetres (%.3f m)" % moved)
	ok(still and card(1).kind.get_global_rect().position == strip_at, "and no control moves with it")
	var far_plinth: Vector2 = sc.camera.unproject_position(sc.plinth_at(3) + Vector3(0, sc.PLINTH_H, 0)) * (sc.size.x / sc.viewport.size.x) + sc.position
	ok(far_plinth.distance_to(sc.on_page(sc.plinth_at(3) + Vector3(0, sc.PLINTH_H, 0))) < 3.0, "the outermost plinth stays within 3 px of its controls while the camera drifts (%.1f px)" % far_plinth.distance_to(sc.on_page(sc.plinth_at(3) + Vector3(0, sc.PLINTH_H, 0))))
	# the roster may grow 36 px taller: the scene starts lower and everything still fits
	var rows_now: Array = [menu.roster] + menu.roster_more
	var last: Control = rows_now[-1]
	var was_top: float = sc.position.y
	var was_px: float = sc.on_page(Vector3(0, sc.PLINTH_H + sc.TALL, 0)).y
	last.position.y += 36.0
	menu.mode.select(1); menu.rows[1].kind.select(0); menu._refresh(); await frames(3)
	ok(is_equal_approx(sc.position.y, was_top + 36.0) and is_equal_approx(sc.size.y, 720.0 - sc.position.y), "with the roster 36 px taller the scene starts 36 px lower (%.0f)" % sc.position.y)
	var head: float = sc.on_page(Vector3(0, sc.PLINTH_H + sc.TALL, 0)).y
	var feet: float = sc.on_page(Vector3(0, sc.PLINTH_H, 0)).y
	ok(head >= sc.position.y + 4.0 and feet - head > 150.0, "the tallest fighter still stands clear of the cornice, %.0f px tall" % (feet - head))
	for i in 4:
		var ci := card(i)
		var box: Rect2 = menu.cards[i].box.get_global_rect()
		var strip: Rect2 = ci.strip.get_global_rect()
		ok(ci.plate.root.get_global_rect().position.y >= feet and ci.plate.root.get_global_rect().end.y <= ci.info.get_global_rect().position.y and ci.info.get_global_rect().end.y <= strip.position.y + 1.0 and strip.end.y <= menu.HINT_TOP, "P%d's plaque, line and strip still stack above the hint strip" % (i + 1))
		ok(strip.position.x >= box.position.x and strip.end.x <= box.end.x, "P%d's strip (HUMAN or CPU, device or difficulty, TEAM) still fits its column (%.0f of %.0f)" % [i + 1, strip.size.x, box.size.x])
		if i > 0: ok(strip.position.x > card(i - 1).strip.get_global_rect().end.x, "and does not touch P%d's" % i)
	last.position.y -= 36.0
	await close()

# ---------- 7. tiles ----------
func tiles():
	await open(false)
	for id in menu.ORDER:
		var art: Texture2D = menu.tiles[id].get_node("Portrait").texture
		var rendered: bool = ResourceLoader.exists(menu.ART + "face_" + id + ".png")
		var from: String = art.atlas.resource_path if art is AtlasTexture and art.atlas else ""
		ok(art != null and (from == menu.ART + "face_" + id + ".png" if rendered else from != ""), "%s's tile is %s (%s)" % [id, "its rendered tile" if rendered else "the head crop of its select picture", from])
		var shape: float = menu.tiles[id].get_node("Portrait").size.aspect()
		if art is AtlasTexture: ok(absf(art.region.size.aspect() - shape) < 0.03, "%s's tile is cut to its shape, not squashed" % id)
	var fallback: Texture2D = menu.tile_art("teknium", "res://assets/no_such_folder/")
	ok(fallback is AtlasTexture and fallback.atlas.resource_path.contains("teknium"), "a fighter with no rendered tile falls back to the head crop of its select picture")
	for old in ["teknium", "turbofit", "ggb", "witcheer", "mephisto", "bobo"]:
		ok(ResourceLoader.exists(menu.ART + "tile_" + old + ".png"), "the painted tile of %s is still on disk" % old)
	# the tile under the cursor pops over its neighbours without moving them
	var id0: String = menu.ORDER[3]; var b: Button = menu.tiles[id0]
	var before := []
	for id in menu.ORDER: before.append(menu.tiles[id].position)
	await hover(b); await frames(16)
	ok(b.scale.x > 1.04 and b.z_index == 1, "the tile under the cursor pops (scale %.2f)" % b.scale.x)
	var moved := 0
	for k in menu.ORDER.size():
		if menu.tiles[menu.ORDER[k]].position != before[k] or (menu.ORDER[k] != id0 and menu.tiles[menu.ORDER[k]].scale != Vector2.ONE): moved += 1
	ok(moved == 0, "no tile moves or grows but the one under the cursor (%d)" % moved)
	ok(b.get_global_rect().has_point(b.get_global_rect().get_center()), "the popped tile is still under the cursor")
	# the coin drops onto the tile on a pick
	await click(b)
	var coin: Control = b.get_node("Coins").get_child(0).get_child(0) if b.get_node("Coins").get_child_count() > 0 else null
	ok(fighter_of(0) == id0 and coin != null and coin.position.y < -4.0, "a pick drops the player's coin from above the tile (y %.0f)" % (coin.position.y if coin else 0.0))
	await frames(40)
	ok(coin != null and absf(coin.position.y) < 0.5 and coin.scale.is_equal_approx(Vector2.ONE), "the coin lands on the tile")
	await move_to(Vector2(640, 700)); await frames(12)
	ok(b.scale.is_equal_approx(Vector2.ONE), "with the cursor gone the tile is its own size again")
	ok(menu.find_child("MovingRays", true, false) is ColorRect and menu.find_child("MovingRays", true, false).material is ShaderMaterial, "the moving rays layer is there")
	await close()

# ---------- 8. sound ----------
func sounding() -> Array:   # every audio player in the tree that is playing now
	var out := []
	for p in root.find_children("*", "AudioStreamPlayer", true, false):
		if p.playing and p.get_parent().name not in ["UiSound", "MusicDirector"]: out.append(str(p.get_path()))   # the game's own menu tick and music
	return out

func voice_done(a) -> void:   # the announcer's clips run in real time, whatever the frame rate of the test
	var deadline := Time.get_ticks_msec() + 6000
	while (a.voice.playing or a.waiting_key != "") and Time.get_ticks_msec() < deadline:
		OS.delay_msec(4)
		await process_frame
	await frames(40)   # and the music has come back up from its duck

func levels(a) -> Array:
	var out := []
	for p in a.stems: out.append(1 if p.volume_db > -1.0 else (0 if p.volume_db <= -59.0 else -1))
	return out

func music_in(a) -> void:   # every stem that is asked for has been let in (one per bar line, in real time) and has faded up
	var deadline := Time.get_ticks_msec() + 12000
	while a.live != a.want and Time.get_ticks_msec() < deadline:
		OS.delay_msec(4)
		await process_frame
	await frames(60)

func bar_lines(a, n: int) -> void:   # n more bar lines of the loop have passed
	var until: int = a.bars + n
	var deadline := Time.get_ticks_msec() + 4000 * n
	while a.bars < until and Time.get_ticks_msec() < deadline:
		OS.delay_msec(4)
		await process_frame

# ---------- 8b. the music builds up one stem a bar ----------
func build_up():
	await open(false)   # the usual case: one human and a CPU
	var a = menu.audio
	await voice_done(a)
	ok(levels(a) == [1, 0, 0, 0] and a.live == [true, false, false, false], "a human and a CPU, before the pick: the bed alone")
	await bar_lines(a, 1)   # start just after a bar line, so the next one is a good two seconds away
	var line0: int = a.bars
	await click(menu.tiles["fleety"])
	ok(menu.ready_valid and a.want == [true, true, true, true], "the one pick makes everyone ready: the state asks for all four stems at once")
	ok(a.live == [true, false, false, false] and a.entered.is_empty(), "but none of the three starts before a bar line (%s)" % [a.live])
	ok(a.voice.playing and a.spoken.has("fleety") and a.waiting_key == "ready" and int(a.counts.get("ui_pick", 0)) == 1 and int(a.counts.get("ui_ready", 0)) == 1, "the announcer and the cues do not wait for the bar")
	await frames(30)
	ok(a.gain[1] == 0.0 and a.gain[2] == 0.0 and a.gain[3] == 0.0, "half a second of frames later the three are still silent")
	await bar_lines(a, 1); await frames(2)
	ok(a.live == [true, true, false, false], "on the first bar line the pulse starts, alone (%s)" % [a.live])
	await bar_lines(a, 1); await frames(2)
	ok(a.live == [true, true, true, false], "a bar later the lyre (%s)" % [a.live])
	await bar_lines(a, 1); await frames(2)
	ok(a.live == [true, true, true, true], "a bar later the rise (%s)" % [a.live])
	var order := []; var lines := []; var on_the_line := true
	for e in a.entered:
		order.append(e[0]); lines.append(e[1])
		if fmod(float(e[2]), a.BAR) > 0.25: on_the_line = false
	ok(order == [1, 2, 3], "they came in the order pulse, lyre, rise (%s)" % [order])
	ok(lines == [line0 + 1, line0 + 2, line0 + 3], "one on each of the next three bar lines (%s after line %d)" % [lines, line0])
	ok(on_the_line, "each within a quarter of a second after its bar line (%s)" % [a.entered])
	await frames(60)
	ok(levels(a) == [1, 1, 1, 1], "then the whole bed sounds (%s)" % [levels(a)])
	# falling back does not wait
	await click(card(1).kind)   # the CPU becomes a human who has not picked
	ok(not menu.ready_valid and a.want == [true, true, true, false], "the other player un-readied: the rise is no longer asked for")
	await frames(2)
	ok(a.live[3] == false and a.gain[3] < 1.0, "and starts to fall at once, with no wait for a bar (gain %.2f)" % a.gain[3])
	await frames(60)
	ok(levels(a) == [1, 1, 1, 0], "within a second it is gone (%s)" % [levels(a)])
	# a new visit starts from the bed alone again
	menu.hide(); await frames(40)
	menu.show(); menu.return_to_fighters(); await frames(3)
	ok(a.live == [true, false, false, false] and a.entered.is_empty() and a.bars <= 1, "a new visit: the bed alone, the bar count starts again")
	await close()

func sound():
	await open(false)
	var a = menu.audio
	ok(a != null and a.on and menu.plays_own_music, "the page is playing its own music")
	ok(a.asked == ["choose_your_fighter"] and a.spoken == ["choose_your_fighter"] and a.voice.playing, "the announcer says Choose your fighter when the page opens (%s)" % [a.asked])
	var aligned := true; var looping := true
	for p in a.stems:
		if not p.playing or p.bus != &"Music" or absf(p.get_playback_position() - a.stems[0].get_playback_position()) > 0.0001: aligned = false
		if not (p.stream is AudioStreamOggVorbis and p.stream.loop and absf(p.stream.get_length() - 20.0) < 0.001): looping = false
	ok(a.stems.size() == 4 and aligned, "four stems play together on the Music bus, at the same position")
	ok(looping, "each stem is a 20 second loop")
	for p in a.ambience: ok(p.playing and p.stream.loop and p.bus == &"SFX", "%s loops under everything" % p.name)
	ok(a.voice.bus == &"SFX" and a.cues.bus == &"SFX", "the announcer and the cues follow the effects volume")
	await frames(20)
	ok(a.stems[0].volume_db < -3.0 and a.stems[0].volume_db > -59.0, "the music is ducked while the announcer speaks (%.1f dB)" % a.stems[0].volume_db)
	await voice_done(a)
	ok(levels(a) == [1, 0, 0, 0], "before any pick only the bed sounds (%s)" % [levels(a)])
	# the cursor: a cue, no announcer; a sweep is rate-limited
	await hover(menu.tiles["ggb"])
	ok(a.asked.size() == 1 and int(a.counts.get("ui_hover", 0)) == 1, "the cursor on a tile ticks and the announcer says nothing (%s)" % [a.asked])
	var before: int = a.counts.ui_hover
	for id in menu.ORDER.slice(0, 12):
		var e := InputEventMouseMotion.new(); e.position = menu.tiles[id].get_global_rect().get_center(); e.global_position = e.position
		root.push_input(e, true)
	await frames(2)
	ok(int(a.counts.ui_hover) - before <= 1, "a sweep over twelve tiles in one frame ticks once, not twelve times (%d)" % (int(a.counts.ui_hover) - before))
	var game_sounds = root.get_node_or_null("UiSound")
	var moves: int = int(game_sounds.counts.get("ui_move", 0)) if game_sounds else 0
	OS.delay_msec(120)
	await hover(menu.tiles["quark"]); await frames(2)
	ok(game_sounds == null or int(game_sounds.counts.get("ui_move", 0)) == moves, "the game's own menu tick does not sound on top of the page's")
	# four players, so the stems can be heard coming in one by one
	await click(menu.add_button); await click(menu.add_button)
	await frames(60)
	ok(levels(a) == [1, 0, 0, 0] and not menu.ready_valid, "four players, nobody has picked: the bed alone (%s)" % [levels(a)])
	menu.activate_slot(0); await click(menu.tiles["fleety"])
	ok(a.asked.slice(1) == ["fleety"] and a.spoken.has("fleety") and a.voice.playing and a.voice.stream.resource_path.ends_with("fleety.ogg"), "a confirmed pick: the announcer calls the fighter (%s)" % [a.asked])
	ok(int(a.counts.get("ui_pick", 0)) == 1 and int(a.counts.get("ui_ring_flare", 0)) == 1, "with the pick and ring cues")
	await voice_done(a); await music_in(a)
	ok(levels(a) == [1, 1, 0, 0], "one of four has picked: the pulse comes in (%s)" % [levels(a)])
	menu.activate_slot(2); await click(menu.tiles["quark"])
	ok(a.voice.stream.resource_path.ends_with("quark.ogg"), "a new pick is a new name")
	menu.activate_slot(2); await click(menu.tiles["tinuviel"])
	ok(a.voice.playing and a.voice.stream.resource_path.ends_with("tinuviel.ogg") and a.voice.get_playback_position() < 0.2, "and it cuts the name before it off")
	await voice_done(a); await music_in(a)
	ok(levels(a) == [1, 1, 1, 0], "two of four: the lyre (%s)" % [levels(a)])
	menu.activate_slot(3); await click(menu.tiles["sahil"])
	ok(menu.ready_valid and a.asked.slice(-2) == ["sahil", "ready"] and a.waiting_key == "ready" and a.voice.stream.resource_path.ends_with("sahil.ogg"), "the last pick: Ready is asked for and waits for the name (%s)" % [a.asked.slice(-2)])
	ok(int(a.counts.get("ui_ready", 0)) == 1, "the sash has its cue")
	var deadline := Time.get_ticks_msec() + 4000
	while a.waiting_key != "" and Time.get_ticks_msec() < deadline:
		OS.delay_msec(4); await process_frame
	ok(a.voice.playing and a.voice.stream.resource_path.ends_with("ready.ogg"), "then Ready is said")
	await voice_done(a); await music_in(a)
	ok(levels(a) == [1, 1, 1, 1], "everyone ready: the whole bed (%s)" % [levels(a)])
	# falling back
	await click(card(1).kind)   # P2 becomes a human who has not picked
	await frames(70)
	ok(not menu.ready_valid and levels(a) == [1, 1, 1, 0], "a player un-readied: the rise falls away (%s)" % [levels(a)])
	OS.delay_msec(300)
	await click(card(1).kind)
	await frames(30)
	await voice_done(a); await music_in(a)
	ok(a.asked[-1] == "ready" and levels(a) == [1, 1, 1, 1], "ready again: it returns, and Ready is said again (%s)" % [levels(a)])
	await click(card(3).remove); await click(card(2).remove)
	await frames(70)
	ok(levels(a) == [1, 1, 1, 1], "two players, one picked and the CPU: still everything (%s)" % [levels(a)])
	await click(menu.add_button)
	await frames(70)
	ok(levels(a) == [1, 1, 0, 0], "a player added: one of three has picked, so the pulse only (%s)" % [levels(a)])
	# costume cue
	var costumes: int = int(a.counts.get("ui_costume", 0))
	menu.activate_slot(0); await key(KEY_V)
	ok(int(a.counts.get("ui_costume", 0)) == costumes + 1, "a costume change has its cue")
	# a fighter with no clip is silent, with no error
	var said: int = a.spoken.size()
	a.voice.stop()
	a.say("a_fighter_with_no_clip_yet")
	ok(a.asked[-1] == "a_fighter_with_no_clip_yet" and a.spoken.size() == said and not a.voice.playing, "a fighter with no clip is asked for and stays silent")
	# a shown fighter whose clip has not been recorded (none today): the pick is silent too
	var unvoiced := ""
	for id in menu.ORDER:
		if a.voice_path(id) == "" and Scope.available(id): unvoiced = id; break
	if unvoiced != "":
		menu.activate_slot(0); await click(menu.tiles[unvoiced])
		ok(fighter_of(0) == unvoiced and a.asked[-1] == unvoiced and not a.spoken.has(unvoiced) and not a.voice.playing, "%s has no clip yet: picked, asked for, silent" % unvoiced)
	var strays := []
	for file in DirAccess.get_files_at("res://assets/select_voice"):
		if file.ends_with(".import") and (file.get_basename().get_basename() in ["versus", "free_for_all", "team_battle", "fight"] or file.get_basename().get_basename() in Scope.HIDDEN): strays.append(file)
	ok(strays.is_empty(), "no clip ships for a key Mike has not recorded, or for a hidden fighter (%s)" % [strays])
	# the stage page and back: the bed stays, Choose your fighter is not said again
	await click(menu.tiles["gottz"])   # P3 picks: ready
	menu.go.pressed.emit(); await frames(4)
	var count: int = a.asked.count("choose_your_fighter")
	ok(menu.stage_page.visible and a.on and a.stems[0].playing, "on the stage page the bed plays on")
	var ticks: int = int(a.counts.get("ui_hover", 0))
	menu.return_to_fighters(); await frames(4)
	ok(a.asked.count("choose_your_fighter") == count and count == 1, "back from the stage page Choose your fighter is not said again")
	# hidden for a match: everything fades and stops
	menu.hide(); await frames(2)
	ok(not menu.plays_own_music and not a.voice.playing, "hidden: the page gives the music back at once")
	await frames(40)
	ok(a.playing() == 0 and sounding().is_empty(), "and within half a second no player of the page is sounding (%s)" % [sounding()])
	ok(not a.cue("ui_hover") and ticks == int(a.counts.get("ui_hover", 0)), "a hidden page plays no cue")
	menu.show(); menu.return_to_fighters(); await frames(3)
	ok(a.on and a.stems[0].playing and a.asked == ["choose_your_fighter"], "shown again it is a new visit: the bed restarts and the announcer greets (%s)" % [a.asked])
	ok(a.stems[0].get_playback_position() < 0.5, "from its first bar")
	var page_audio = a
	await close()
	ok(not is_instance_valid(page_audio) and sounding().is_empty(), "closed: the players are freed")

# ---------- 9. the music director stands aside and returns ----------
func director():
	var md = root.get_node_or_null("MusicDirector")
	ok(md != null, "the music director is there")
	if md == null: return
	var game = load("res://scenes/main.tscn").instantiate(); root.add_child(game)
	for n in 300:
		if md.context == "menu" and md.track != "": break
		await frames(1)
	var page = game.setup
	ok(md.context == "menu" and md.track == "pursuit_alert.mp3", "with the select page open the director still has its menu track chosen (%s / %s)" % [md.context, md.track])
	ok(page.plays_own_music and md._aside and md.target_db() == md.SILENT_DB, "and holds it silent for the page's bed")
	await frames(100)
	ok(md.active_player().volume_db <= md.SILENT_DB + 0.5 and page.audio.stems[0].playing and page.audio.stems[0].volume_db > -6.0, "one music is heard: the bed (menu track %.1f dB, bed %.1f dB)" % [md.active_player().volume_db, page.audio.stems[0].volume_db])
	# the page closes into a match: the director takes over inside its own crossfade
	var ids: Array = load("res://scripts/match_config.gd").CHARACTERS
	page.rows[0].character.select(ids.find("teknium")); page.rows[1].character.select(ids.find("fleety"))
	page.rows[2].kind.select(2); page.rows[3].kind.select(2); page._refresh()
	page._start(); page.choose_stage(0); page.launch_match()
	await frames(2)
	ok(not page.is_visible_in_tree() and not page.plays_own_music, "a match starts: the page hides and gives the music back")
	var gap := 0
	for n in 200:
		if not md._aside and md.track != "" and md.active_player().playing and md.active_player().volume_db > -30.0: break
		gap += 1
		await frames(1)
	ok(gap / 60.0 <= md.FADE_SECONDS + 0.5 + 0.25, "the director's music is back within its own crossfade (%.2f s; %s / %s)" % [gap / 60.0, md.context, md.track])
	ok(page.audio.playing() == 0, "no sound of the page carries into the match (%d players)" % page.audio.playing())
	var deadline := Time.get_ticks_msec() + 60000
	while game.preparing and Time.get_ticks_msec() < deadline: await process_frame
	await frames(30)
	ok(page.audio.playing() == 0 and not md._aside and md.target_db() == md.BASE_DB, "in the match the director plays at its own level")
	# and back to the page
	game.show_setup(); await frames(40)
	ok(page.plays_own_music and md._aside and page.audio.stems[0].playing, "back on the select page the director stands aside again")
	game.queue_free()
	await frames(10)
	ok(sounding().filter(func(p): return "SelectAudio" in p).is_empty(), "the game closed: nothing of the page is sounding")

# ---------- 10. twenty visits ----------
func cycles():
	var counts := []
	for n in 21:
		await open(true)
		await settle()
		if n % 2 == 1:
			menu.activate_slot(1); menu.select_fighter(["ggb", "don_v2", "fleety", "bobo", "flownium"][(n / 2) % 5])
			await settle(); await frames(20)
		ok(menu.live_count() == 2, "visit %d: both bodies are in" % n)
		await close()
		await frames(3)
		# A sound that was still sounding when the page closed (a taunt's voice, a cue) and a file still arriving from the
		# loader thread end in real time, not in frames, and hold a few dozen objects until they do. Counting at once
		# gave 28 more or fewer from visit to visit; after half a second the count is the same on every run.
		OS.delay_msec(500); await frames(3)
		ok(sounding().is_empty(), "visit %d: no audio player is left playing (%s)" % [n, sounding()])
		counts.append([Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
	# the first visit fills the game's own caches (costume textures, animation textures); after that nothing may grow
	print("nodes / orphan nodes / objects after visit 1, 11 and 21: ", counts[0], " ", counts[10], " ", counts[20])
	print("objects after each visit: ", counts.map(func(c): return int(c[2])))
	ok(counts[20][0] == counts[0][0], "twenty more visits leave no node behind (%d, was %d)" % [counts[20][0], counts[0][0]])
	ok(counts[20][1] == 0, "no orphan nodes (%d)" % counts[20][1])
	ok(counts[20][2] <= counts[10][2], "the object count does not grow from the 11th visit to the 21st (%d, was %d)" % [counts[20][2], counts[10][2]])
	ok(root.find_children("*", "SubViewport", true, false).is_empty(), "no viewport is left")

# ---------- 11. the roster as it is released (fourth pass) ----------
func body_of(i: int) -> Dictionary:
	var l = card(i).live
	return l.bodies.get(l.shown_key, {}) if l else {}

func rim_count(i: int, under: Node = null) -> int:   # meshes that carry plinth i's drawn edge of light
	var n := 0
	for m in (under if under else menu.scene.anchor(i)).find_children("*", "MeshInstance3D", true, false):
		if m.material_overlay == menu.scene.plinths[i].rim: n += 1
	return n

func release():
	# the two old fighters that are hidden from players are nowhere on the page, and nothing is asked of them
	await open(true)
	for id in Scope.HIDDEN:
		ok(id not in menu.ORDER and not menu.tiles.has(id), "%s is hidden: not in the roster, no tile" % id)
		for i in 2: ok(fighter_of(i) != id, "%s is not P%d's first fighter" % [id, i + 1])
	var rows_now: Array = [menu.roster] + menu.roster_more
	var tile: Button = menu.tiles[menu.ORDER[0]]
	if menu.ORDER.size() > menu.TWO_ROW_MAX:
		ok(rows_now.size() == 3 and is_equal_approx(tile.size.y, 56.0) and tile.size.x <= 86.0 and not tile.get_node("Name").visible, "%d fighters: three rows of %.0f x %.0f face tiles with no names on them" % [menu.ORDER.size(), tile.size.x, tile.size.y])
		ok(is_equal_approx(rows_now[2].position.y + rows_now[2].size.y, 126.0 + 176.0), "the roster is 176 px tall (its bottom edge is at %.0f)" % (rows_now[2].position.y + rows_now[2].size.y))
		ok(menu.scene.position.y == rows_now[2].position.y + rows_now[2].size.y + menu.CORNICE, "and the scene starts under its cornice (%.0f)" % menu.scene.position.y)
		var bands := []
		for child in menu.canvas.get_children():
			if str(child.name).begins_with("TempleBand"): bands.append(child.get_index())
		# (the rays' sky mask was cut for the 140 px roster and counts the strip the cornice moved into as sky)
		ok(bands.size() == 2 and bands.min() > menu.canvas.get_node("MovingRays").get_index() and bands.max() < menu.scene.get_index(), "the stretched bay and the moved cornice lie over the moving rays and under the scene (%s)" % [bands])
		# with no names on the tiles, the name of the fighter under the cursor is on the active player's plaque
		for id in [menu.ORDER[0], menu.ORDER[menu.ORDER.size() - 1], "gille"]:
			await hover(menu.tiles[id])
			ok(card(0).plate.label.text == menu.display_name(id) and card(0).plate.label.is_visible_in_tree() and menu.tiles[id].tooltip_text == menu.display_name(id), "the cursor on %s's tile: its name is on the plaque (%s)" % [id, card(0).plate.label.text])
		await move_to(Vector2(640, 700))
	else:
		# up to 24 fighters: the two-row roster, 140 px tall, with the names on the tiles, and the backdrop as painted
		var stretched: Array = menu.canvas.get_children().filter(func(child): return str(child.name).begins_with("TempleBand"))
		var on_tile: Label = tile.get_node("Name")
		ok(rows_now.size() <= 2 and on_tile.visible and on_tile.text.to_upper() == menu.display_name(menu.ORDER[0]).to_upper(), "%d fighters: %d rows of tiles with the names on them (%s)" % [menu.ORDER.size(), rows_now.size(), on_tile.text])
		ok(is_equal_approx(rows_now[-1].position.y + rows_now[-1].size.y, 126.0 + 140.0) and stretched.is_empty(), "the roster is 140 px tall and the backdrop is not stretched (bottom edge at %.0f, %d bands)" % [rows_now[-1].position.y + rows_now[-1].size.y, stretched.size()])
		ok(menu.scene.position.y == 126.0 + 140.0 + menu.CORNICE, "and the scene starts under its cornice (%.0f)" % menu.scene.position.y)
	print("roster in this run: %d shown in %d rows, tiles %.0f x %.0f" % [menu.ORDER.size(), rows_now.size(), tile.size.x, tile.size.y])
	# the four new fighters: a rendered tile, the line Mike's brief gives, and on a plinth lit, turned, edged, taunting
	var lines := {"gille": "Stand still a second: your next special is the full one", "cthulhu": "Turn to stone to shrug off hits, or drop like a rock",
		"emo": "Grow as you take hits; call more brothers with down + special", "sudonightwing": "Down + special flips from DJ kicks to sword cuts and back"}
	for i in 4: menu.rows[i].kind.select(1)
	menu.rows[0].kind.select(0); menu._refresh(); await frames(3)
	var slot := 0
	for id in lines:
		ok(Identity.line(id) == lines[id], "%s has the line the brief gives" % id)
		if id not in menu.ORDER:
			# not playable in this build (left for later): what is already on disk for it (a tile, a line, a clip) does no harm
			ok(not menu.tiles.has(id) and not Scope.PLAYABLE.has(id), "%s is not playable here: it has no tile in the roster, and nothing else is asked of it" % id)
			continue
		ok(ResourceLoader.exists(menu.ART + "face_" + id + ".png"), "%s is in the roster with a rendered tile" % id)
		menu.activate_slot(slot); await click(menu.tiles[id]); await settle()
		var body := body_of(slot)
		ok(fighter_of(slot) == id and card(slot).live.is_live() and float(body.taunt) >= 0.0, "%s stands on P%d's plinth and taunts on the pick" % [id, slot + 1])
		ok(is_equal_approx(body.holder.global_position.x, menu.scene.plinth_at(slot).x) and body.holder.scale.x > 0.3 and body.holder.scale.x < 2.0, "%s stands on the plinth's middle at a sane scale (%.2f)" % [id, body.holder.scale.x])
		menu.scene.mark(slot)
		ok(rim_count(slot) > 0, "%s carries the drawn edge of light (%d meshes)" % [id, rim_count(slot)])
		if body.get("turned", false):
			var faces: float = wrapf(float(body.chest) + body.holder.rotation.y, -PI, PI)
			ok(absf(faces - card(slot).live.turn_to) < 0.02, "%s is turned three-quarters on by its own shoulders (%.0f degrees)" % [id, rad_to_deg(faces)])
		slot += 1
	await move_to(Vector2(640, 700))
	# Mike's three fixes (built by another chat; checked here on this page)
	# 1. Hermes Crab faces the camera in his taunt: his chest is read again while the taunt plays
	menu.activate_slot(0); await click(menu.tiles["bobo"]); await settle(); await frames(40)
	var crab := body_of(0)
	var now_chest: float = card(0).live.chest_yaw(crab)
	ok(float(crab.taunt) >= 0.0 and not is_nan(now_chest) and absf(wrapf(now_chest + crab.holder.rotation.y, -PI, PI)) < 1.3, "Hermes Crab's chest points %.0f degrees off the camera in his taunt: not his back" % rad_to_deg(wrapf(now_chest + crab.holder.rotation.y, -PI, PI)))
	# 2. the rebuilt Doge Man's head follows the pointer while he idles
	menu.activate_slot(1); await click(menu.tiles["doge_v2"]); await settle()
	var doge := body_of(1)
	ok(doge.has("look"), "the rebuilt Doge Man on a plinth has a head that can follow the pointer")
	if doge.has("look"):
		await frames(int(float(doge.taunt_len) * 60.0) + 40)
		var head: Vector2 = menu.cards[1].box.get_global_rect().get_center() - Vector2(0, 40)
		await move_to(head + Vector2(-260, 0)); await frames(50)
		var left: float = doge.look.aim.x
		await move_to(head + Vector2(260, 0)); await frames(50)
		var right: float = doge.look.aim.x
		ok(float(doge.taunt) < 0.0 and absf(right - left) > 0.5, "his head turns with the pointer: %.2f with it on his left, %.2f on his right" % [left, right])
		await move_to(head + Vector2(0, -150)); await frames(50)
		var up: float = doge.look.aim.y
		await move_to(head + Vector2(0, 170)); await frames(50)
		ok(absf(doge.look.aim.y - up) > 0.2, "and tips up and down with it (%.2f above, %.2f below)" % [up, doge.look.aim.y])
		await key(KEY_SHIFT); await frames(50)
		ok(doge.look.aim.length() < 0.05, "a key press sends the pointer away and his head goes back to the clip's pose (%.2f)" % doge.look.aim.length())
	# a body with no shoulders to read (GGB is a cube) is turned by the page's own table instead, so its face is to the front
	for id in card(0).live.PLINTH_YAW:
		if id not in menu.ORDER: continue
		menu.activate_slot(3); await click(menu.tiles[id]); await settle(); await frames(10)
		var cube := body_of(3)
		var l3 = card(3).live
		var built: float = l3.Victory.FACE_CAMERA + l3.turn_to + float(l3.PLINTH_YAW[id]) + float(l3.Victory.YAW_FIX.get(id, 0.0)) + float(l3.CARD_YAW.get(id, 0.0))
		ok(not cube.get("turned", false) and absf(wrapf(cube.holder.rotation.y - built, -PI, PI)) < 0.01, "%s has no shoulders to be turned by, and stands with the turn the page gives it (%.2f rad more than the results screen's)" % [id, float(l3.PLINTH_YAW[id])])
	# 3. Mephisto's Shadow Guardian stands behind her on the same plinth, in its own colours
	menu.activate_slot(2); await click(menu.tiles["mephisto"]); await settle(); await frames(20)
	var meph := body_of(2)
	ok(meph.has("guardian") and is_instance_valid(meph.guardian) and menu.scene.anchor(2).is_ancestor_of(meph.guardian), "Mephisto's Shadow Guardian is on her plinth")
	if meph.has("guardian"):
		menu.scene.mark(2)
		ok(meph.guardian.global_position.z < meph.holder.global_position.z - 0.2, "it stands behind her (%.2f m further from the camera)" % (meph.holder.global_position.z - meph.guardian.global_position.z))
		ok(rim_count(2, meph.guardian) == 0 and rim_count(2) > 0, "the drawn edge of light is on her and not on her guardian, whose look is locked (%d on her, %d on it)" % [rim_count(2), rim_count(2, meph.guardian)])
		ok(meph.get("turned", false) and absf(wrapf(float(meph.chest) + meph.holder.rotation.y, -PI, PI) - card(2).live.turn_to) < 0.02, "she is turned by her own shoulders, not by her guardian's")
		var off := 0
		for v in meph.guardian.find_children("*", "VisualInstance3D", true, false):
			if v.layers != menu.scene.BODY_LAYER: off += 1
		ok(off == 0, "the guardian is lit as a fighter is (%d parts are not on the fighters' layer)" % off)
		var shade = meph.guardian.body_materials[0]
		ok(shade.get_shader_parameter("grade_light") == Color("663522") and shade.get_shader_parameter("grade_dark") == Color("251714") and not meph.guardian.mist.is_empty(), "rust and dark brown smoke on the plinth")
		if Config.costume_ids("mephisto").size() > 1:
			menu.cycle_costume(2, 1); await settle(); await frames(20)
			ok(body_of(2).has("guardian") and body_of(2).key != meph.key, "in her next costume the guardian is there again")
			var next_guard = body_of(2).guardian.body_materials[0]
			ok(next_guard.get_shader_parameter("grade_light") == shade.get_shader_parameter("grade_light") and next_guard.get_shader_parameter("grade_dark") == shade.get_shader_parameter("grade_dark"), "changing her sweater leaves both Guardian tones unchanged")
	await close()
	ok(root.find_children("ShadowGuardian", "", true, false).is_empty() and root.find_children("DogeLook", "", true, false).is_empty(), "the page closed: no guardian and no head-follower is left")
	# the names, as the game's own tables give them (nothing here knows a name): every shown fighter's name is whole
	# on its plaque for 2, 3 and 4 players; the longest one is the hard case, on the plaque, under the cursor and in
	# the stage page's line-up
	await open(false)
	var longest: String = menu.ORDER[0]
	var shortest: String = menu.ORDER[0]
	for id in menu.ORDER:
		if menu.display_name(id).length() > menu.display_name(longest).length(): longest = id
		if menu.display_name(id).length() < menu.display_name(shortest).length(): shortest = id
	var long_name: String = menu.display_name(longest)
	for n in [2, 3, 4]:
		for i in 4: menu.rows[i].kind.select(1 if i < n else 2)
		menu.rows[0].kind.select(0); menu._refresh(); await frames(2)
		var misfits := []
		var seen := 0
		for id in menu.ORDER:
			menu.activate_slot(n - 1); menu.select_fighter(id); await frames(16)   # (a pick pops the plaque for 0.22 s: measure it at rest)
			if fighter_of(n - 1) != id: continue   # (a locked fighter cannot be picked)
			seen += 1
			var c := card(n - 1)
			var label: Label = c.plate.label
			var size: int = label.get_theme_font_size("font_size")
			var text_w: float = menu.f_imp.get_string_size(label.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * label.scale.x
			var whole: bool = label.text == menu.display_name(id) and size >= 20 and label.scale.x >= 0.85 and text_w <= label.size.x * label.scale.x + 0.5
			var inside: bool = label.get_global_rect().end.x <= c.plate.root.get_global_rect().end.x + 0.5 and menu.cards[n - 1].box.get_global_rect().grow(1).encloses(c.plate.root.get_global_rect())
			if not (whole and inside): misfits.append("%s at %d px: %.0f px of text in %.0f, plaque %.0f wide in a column of %.0f" % [label.text, size, text_w, label.size.x * label.scale.x, c.plate.root.get_global_rect().size.x, menu.cards[n - 1].box.size.x])
		ok(misfits.is_empty() and seen > 0, "%d players: each of %d names is whole on its plaque, and the plaque inside its column (%s)" % [n, seen, misfits])
		menu.activate_slot(n - 1); menu.select_fighter(longest); await frames(16)
		var plate: Label = card(n - 1).plate.label
		ok(plate.text == long_name and plate.scale.x == 1.0, "%d players: the longest name (%d characters) is set at %d px, not squeezed" % [n, long_name.length(), plate.get_theme_font_size("font_size")])
		if shortest != longest:
			menu.activate_slot(0); menu.select_fighter(shortest); await frames(3)
			ok(card(0).plate.label.scale.x == 1.0 and card(0).plate.label.get_theme_font_size("font_size") == {2: 36, 3: 32, 4: 28}[n], "%d players: a short name is at full size beside it" % n)
			# the cursor on the longest name's tile: the active player's plaque shows all of it
			menu.activate_slot(0); await hover(menu.tiles[longest])
			var shown: Label = card(0).plate.label
			var shown_w: float = menu.f_imp.get_string_size(shown.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, shown.get_theme_font_size("font_size")).x * shown.scale.x
			ok(shown.text == long_name and shown_w <= shown.size.x * shown.scale.x + 0.5, "%d players: the cursor on its tile puts all of the longest name on the plaque (%.0f px in %.0f)" % [n, shown_w, shown.size.x * shown.scale.x])
			await move_to(Vector2(640, 700))
		# the stage page's line-up fits it too (the fitting there is the names job's)
		menu.go.pressed.emit(); await frames(4)
		var row: Node = menu.squad.get_node_or_null("Lineup%d" % n)
		var title: Label = null
		if row:
			for child in row.get_children():
				if child is Label and child.text == long_name: title = child
		ok(menu.stage_page.visible and title != null, "%d players: the stage page's line-up names P%d's fighter" % [n, n])
		if title:
			var title_size: int = title.get_theme_font_size("font_size")
			var title_w: float = menu.f_imp.get_string_size(long_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
			ok(title_w <= title.size.x - 8.0 + 0.5 and title_size >= 18, "%d players: the longest name is whole in the line-up at %d px (%.0f px in %.0f)" % [n, title_size, title_w, title.size.x])
		menu.return_to_fighters(); await frames(4)
	await close()
	# costume dots for 1 to 6 costumes (more are coming), and past that
	await open(false, {"teknium": 1})
	for n in [2, 4]:
		for i in 4: menu.rows[i].kind.select(1 if i < n else 2)
		menu.rows[0].kind.select(0); menu.activate_slot(0); menu.select_fighter("teknium")
		for count in [1, 2, 3, 4, 5, 6, 7, 9, 12]:
			menu.dot_counts["teknium"] = count; menu._refresh(); await frames(2)
			var c := card(0)
			if count == 1:
				ok(not c.dots.visible and c.dots.get_child_count() == 0, "%d players, one costume: no dots" % n)
				continue
			var box: Rect2 = menu.cards[0].box.get_global_rect()
			var area: Rect2 = c.dots.get_global_rect()
			var apart := true
			var kids: Array = c.dots.get_children().filter(func(d): return not d.is_queued_for_deletion())
			for a in kids.size():
				for b in range(a + 1, kids.size()):
					if kids[a].get_global_rect().grow(1).intersects(kids[b].get_global_rect()): apart = false
			ok(c.dots.visible and kids.size() == count and apart, "%d players, %d costumes: %d dots, none touching another" % [n, count, kids.size()])
			ok(box.encloses(area) and area.position.y >= box.position.y + 36.0 and area.end.y <= c.plate.root.get_global_rect().position.y - 6.0, "%d players, %d costumes: the dots are inside the column, under the remove cross and above the plaque (%s)" % [n, count, area])
			ok(area.size.x <= (menu.DOT + menu.DOT_GAP) * (1 if count <= 6 else 3), "%d players, %d costumes: in %s" % [n, count, "one column" if count <= 6 else "no more than three columns"])
			ok(ringed(0) == costume_of(0), "%d players, %d costumes: the chosen one is ringed" % [n, count])
	await close()