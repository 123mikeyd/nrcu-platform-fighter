extends SceneTree
# The fighter-select roster fits its box at any roster size (Mike 12-31: "we might need to fix the char select screen again").
#   godot --headless --fixed-fps 60 --path . -s res://tests/test_select_rows.gd
var checks := 0
var failures := 0

func ok(pass_it: bool, what: String) -> void:
	checks += 1
	if not pass_it:
		failures += 1
		print("FAIL ", what)

func _initialize(): run.call_deferred()

func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.keycode = code; e.physical_keycode = code; e.pressed = down
		Input.parse_input_event(e)
		for i in 3: await process_frame

func run():
	var Menu = preload("res://scripts/temple_match_setup.gd")
	# 1. the plan, for every roster size from 1 to 60
	for count in range(1, 61):
		var plan: Dictionary = Menu.roster_plan(count)
		ok(plan.rows * plan.per_row >= count and (plan.rows - 1) * plan.per_row < count, "%d fighters: %d rows of %d" % [count, plan.rows, plan.per_row])
		ok(plan.per_row * plan.width + (plan.per_row - 1) * plan.gap <= 1056.0, "%d fighters: a row is wider than the box" % count)
		ok(plan.rows * plan.height + (plan.rows - 1) * plan.row_gap <= (176.0 if plan.rows == 3 else 140.0), "%d fighters: the rows are taller than the box" % count)
		if plan.rows == 2: ok(plan.width >= 80.0, "%d fighters: two-row tiles are %d wide, too narrow for the long names" % [count, plan.width])
		if plan.rows == 3: ok((plan.width - 6.0) / (plan.height - 6.0) <= 1.6, "%d fighters: face tiles are cut wider than a face" % count)
		if count <= 45: ok(plan.width >= 64.0, "%d fighters: tiles are %d wide" % [count, plan.width])
	var target: Dictionary = Menu.roster_plan(27)
	ok(target.rows == 3 and target.per_row == 9 and target.width >= 80 and target.height >= 54, "27 fighters: larger portraits in three rows of nine")
	# 2. the real page with today's roster
	var menu = Menu.new()
	root.add_child(menu)
	for i in 12: await process_frame
	var count: int = menu.ORDER.size()
	var plan: Dictionary = Menu.roster_plan(count)
	ok(1 + menu.roster_more.size() == plan.rows, "the page has %d rows, the plan %d" % [1 + menu.roster_more.size(), plan.rows])
	var box := Rect2(112, 126, 1056, 177 if plan.rows == 3 else 141)
	var rects := []
	for id in menu.ORDER:
		var b: Button = menu.tiles[id]
		var r: Rect2 = b.get_global_rect()
		ok(box.encloses(r), "tile %s is outside the roster box: %s" % [id, r])
		for other in rects: ok(not r.intersects(other), "tile %s overlaps another" % id)
		rects.append(r)
		var nm: Label = b.get_node("Name")
		if plan.rows < 3:
			var size: int = nm.get_theme_font_size("font_size")
			var text_w: float = menu.name_width(nm)   # the widest line: a name too long for one line wraps to two
			ok(nm.visible and nm.size.x <= b.size.x - 5.0, "name bar of %s is %.0f wide on a %.0f tile" % [id, nm.size.x, b.size.x])
			ok(size >= 9 and text_w <= nm.size.x and nm.get_line_count() <= 2 and nm.get_visible_line_count() == nm.get_line_count(), "name %s does not fit: %d px font, %.0f wide in %.0f" % [nm.text, size, text_w, nm.size.x])
		else:
			ok(not nm.visible and b.tooltip_text != "", "face tile %s shows a name bar or has no tooltip" % id)
	# rows are centred in the box
	for row in [menu.roster] + menu.roster_more:
		var first: Rect2 = row.get_child(0).get_global_rect(); var last: Rect2 = row.get_child(row.get_child_count() - 1).get_global_rect()
		ok(absf((first.position.x - 112.0) - (1168.0 - last.end.x)) <= 2.0, "row %s is off centre: %.0f left, %.0f right" % [row.name, first.position.x - 112.0, 1168.0 - last.end.x])
	# 3. the arrow keys walk the rows, and the fighter under the cursor shows on the player card
	if plan.rows > 1:
		menu.tiles[menu.ORDER[0]].grab_focus()
		for i in 4: await process_frame
		await key(KEY_DOWN); ok(menu.hover_index >= plan.per_row and menu.hover_index < plan.per_row * 2, "down from the first tile reaches the second row (at %d)" % menu.hover_index)
		var at: int = menu.hover_index
		await key(KEY_RIGHT); ok(menu.hover_index == at + 1, "right steps along the row (at %d)" % menu.hover_index)
		ok(menu.preview_id == menu.ORDER[menu.hover_index], "the fighter under the cursor shows on the player card (%s)" % menu.preview_id)
		await key(KEY_UP); ok(menu.hover_index < plan.per_row, "up returns to the first row (at %d)" % menu.hover_index)
	print("roster today: fighters=", count, " rows=", plan.rows, " per_row=", plan.per_row, " tile=", plan.width, "x", plan.height)
	menu.queue_free()
	for i in 3: await process_frame
	print("SELECT_ROWS checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
