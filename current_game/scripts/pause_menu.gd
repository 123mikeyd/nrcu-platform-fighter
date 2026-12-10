extends Control



signal resume_requested
signal setup_requested
signal home_requested

const DemoStyle = preload("res://scripts/demo_style.gd")

var main_box: VBoxContainer
var options_box: VBoxContainer
var dev_toggle: CheckButton
var layer_checks := {}
var layer_box: VBoxContainer
var guide: Control
var settings_page: Control

func _ready() -> void:
	name = "PauseMenu"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = DemoStyle.make()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var panel := Panel.new()
	panel.name = "PausePanel"
	panel.position = Vector2(420, 110)
	panel.size = Vector2(440, 500)
	panel.add_theme_stylebox_override("panel", DemoStyle.box(Color("273a37"), Color("aa784c"), 2))
	add_child(panel)
	main_box = _column(panel, "PAUSED")
	for entry in [["Resume", "ResumeButton", func(): resume_requested.emit()],
			["Controls / Moves", "ControlsButton", open_guide],
			["Settings", "SettingsButton", open_settings],
			["Options", "OptionsButton", open_options],
			["Match Setup", "SetupButton", func(): setup_requested.emit()],
			["Quit to Home", "HomeButton", func(): home_requested.emit()]]:
		var b := Button.new()
		b.text = entry[0]
		b.name = entry[1]
		b.custom_minimum_size = Vector2(360, 54)
		b.pressed.connect(entry[2])
		main_box.add_child(b)
	options_box = _column(panel, "OPTIONS")
	dev_toggle = CheckButton.new()
	dev_toggle.name = "DevModeToggle"
	dev_toggle.text = "Dev Mode"
	dev_toggle.toggled.connect(func(on): DevMode.set_enabled(on); _sync())
	options_box.add_child(dev_toggle)
	layer_box = VBoxContainer.new()
	layer_box.add_theme_constant_override("separation", 0)
	options_box.add_child(layer_box)
	for key in DevMode.LAYERS:
		var c := CheckBox.new()
		c.name = "Layer_" + key
		c.text = DevMode.LAYERS[key]
		c.add_theme_font_size_override("font_size", 15)
		c.toggled.connect(func(on): DevMode.set_layer(key, on))
		layer_box.add_child(c)
		layer_checks[key] = c
	var back := Button.new()
	back.name = "OptionsBack"
	back.text = "Back"
	back.custom_minimum_size = Vector2(360, 46)
	back.pressed.connect(close_options)
	options_box.add_child(back)
	hide()

func _column(panel: Panel, title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = Vector2(40, 24)
	box.size = Vector2(360, 452)
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 34)
	box.add_child(t)
	return box

func open() -> void:
	clear_guide()
	close_options()
	show()
	main_box.get_node("ResumeButton").grab_focus()

func open_settings() -> void:
	settings_page = preload('res://scripts/settings_page.gd').new()
	add_child(settings_page)
	settings_page.closed.connect(func(): settings_page = null)

func open_guide() -> void:
	if is_instance_valid(guide): return
	main_box.hide()
	options_box.hide()
	guide = DemoStyle.help(self, _guide_closed)
	guide.process_mode = Node.PROCESS_MODE_ALWAYS

func _guide_closed() -> void:
	guide = null
	main_box.show()
	main_box.get_node("ControlsButton").grab_focus()

func clear_guide() -> void:
	if is_instance_valid(guide): guide.queue_free()
	guide = null

func open_options() -> void:
	main_box.hide()
	options_box.show()
	_sync()
	dev_toggle.grab_focus()

func close_options() -> void:
	options_box.hide()
	main_box.show()
	main_box.get_node("ResumeButton").grab_focus()

func _sync() -> void:
	dev_toggle.set_pressed_no_signal(DevMode.enabled)
	dev_toggle.text = "Dev Mode:  ON" if DevMode.enabled else "Dev Mode:  OFF"
	dev_toggle.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65) if DevMode.enabled else Color(0.9, 0.85, 0.78))
	layer_box.visible = DevMode.enabled
	for key in layer_checks: layer_checks[key].set_pressed_no_signal(DevMode.layers[key])


func back() -> void:
	if is_instance_valid(guide):
		clear_guide()
		_guide_closed()
	elif options_box.visible: close_options()
	else: resume_requested.emit()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if is_instance_valid(settings_page): return
	if event is InputEventJoypadButton:
		var keys = {JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT, JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN}
		if event.button_index in keys:
			var navigation := InputEventKey.new()
			navigation.keycode = keys[event.button_index]
			navigation.pressed = event.pressed
			get_viewport().push_input(navigation)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		back()
		get_viewport().set_input_as_handled()
