extends Control
signal closed
const Style=preload('res://scripts/demo_style.gd')
var category := 'Graphics'
var canvas: Control
var body: VBoxContainer
var status: Label
var confirm: ConfirmationDialog
var previous_focus: Control
var guide: Control
func _ready():
 name='SettingsPage'
 process_mode=Node.PROCESS_MODE_ALWAYS
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 theme=Style.make()
 previous_focus=get_viewport().gui_get_focus_owner()
 var shade=ColorRect.new();shade.color=Color('101e25');shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(shade)
 canvas=Control.new();canvas.size=Vector2(1280,720);add_child(canvas)
 var title=Label.new();title.text='SETTINGS';title.position=Vector2(60,30);title.add_theme_font_size_override('font_size',36);canvas.add_child(title)
 var nav=HBoxContainer.new();nav.position=Vector2(60,100);nav.size=Vector2(1160,55);nav.add_theme_constant_override('separation',16);canvas.add_child(nav)
 for item in ['Graphics','Audio','General / Controls']:
  var b=button(nav,item,func():show_category(item));b.name='Tab_'+item.replace(' / ','_');b.custom_minimum_size=Vector2(360,55)
 var scroll=ScrollContainer.new();scroll.position=Vector2(60,175);scroll.size=Vector2(1160,410);canvas.add_child(scroll)
 body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override('separation',12);scroll.add_child(body)
 status=Label.new();status.position=Vector2(60,598);status.add_theme_font_size_override('font_size',18);canvas.add_child(status)
 var back=button(canvas,'Back',close);back.name='SettingsBack';back.position=Vector2(60,640);back.size=Vector2(240,54)
 var reset=button(canvas,'Reset settings...',func():confirm.popup_centered());reset.position=Vector2(880,640);reset.size=Vector2(340,54)
 confirm=ConfirmationDialog.new();confirm.title='Reset settings only?';confirm.dialog_text='Restore graphics, audio and screen shake defaults?\nProgress, unlocks and Dev Mode are NOT changed.';confirm.confirmed.connect(func():GameSettings.reset_settings();show_category(category));add_child(confirm)
 resized.connect(fit);fit();show_category(category);nav.get_child(0).grab_focus()
func fit():
 var factor=minf(size.x/1280.0,size.y/720.0)
 canvas.scale=Vector2.ONE*factor;canvas.position=(size-Vector2(1280,720)*factor)*0.5
func button(parent: Node,text: String,action: Callable) -> Button:
 var b=Button.new();b.text=text;b.custom_minimum_size.y=48;parent.add_child(b);b.pressed.connect(action);return b
func note(text: String):
 var label=Label.new();label.text=text;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.add_theme_font_size_override('font_size',20);body.add_child(label)
func toggle(text: String,key: String):
 var c=CheckButton.new();c.text=text;c.custom_minimum_size.y=50;c.button_pressed=GameSettings.values[key];body.add_child(c);c.toggled.connect(func(on):GameSettings.set_value(key,on);saved())
func saved():
 status.text='Applied immediately and saved. Back / Escape keeps changes.' if GameSettings.last_save_error == OK else 'Applied, but saving failed. Preferences may not survive restart.'
func show_category(value: String):
 category=value
 for child in body.get_children():body.remove_child(child);child.queue_free()
 saved()
 match category:
  'Graphics':
   note('Anti-aliasing smooths 3D edges. Default: Off (original appearance).')
   var aa=OptionButton.new();aa.name='AntiAliasing';aa.custom_minimum_size.y=54
   for label in ['Off (default)','MSAA 2x','MSAA 4x','MSAA 8x']:aa.add_item(label)
   aa.selected=GameSettings.values.msaa;body.add_child(aa);aa.item_selected.connect(func(i):GameSettings.set_value('msaa',i);saved())
   button(body,'Toggle fullscreen',func():DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN))
   note('Fullscreen is session-only; your browser may require a click and can exit with Esc.\nGraphics options affect running GPU cost, not download size or cold loading.\nRender scale, shadow and effect presets are not exposed: no verified cross-renderer implementation.')
  'Audio':
   for key in ['master','music','sfx']:
    var row=HBoxContainer.new();row.add_theme_constant_override('separation',20);body.add_child(row)
    var label=Label.new();label.text='Music / video' if key=='music' else key.capitalize();label.custom_minimum_size.x=205;row.add_child(label)
    var slider=HSlider.new();slider.name='Slider_'+key;slider.min_value=0;slider.max_value=100;slider.step=1;slider.value=GameSettings.values[key]*100;slider.custom_minimum_size=Vector2(580,56);row.add_child(slider)
    var amount=Label.new();amount.text='%d%%'%slider.value;amount.custom_minimum_size.x=80;row.add_child(amount)
    slider.value_changed.connect(func(v):GameSettings.set_value(key,v/100.0);amount.text='%d%%'%v;saved())
    var mute=CheckButton.new();mute.text='Mute';mute.button_pressed=GameSettings.values[key+'_mute'];row.add_child(mute);mute.toggled.connect(func(on):GameSettings.set_value(key+'_mute',on);saved())
   button(body,'Test SFX (existing bark)',test_sfx)
   note('Music controls existing video soundtracks; no new music is added.\nSFX includes sampled and procedural combat sounds. Master controls both.')
  'General / Controls':
   toggle('KO screen shake','shake')
   button(body,'Controls / Moves reference',open_guide)
   note('Controls are the existing game bindings; remapping is not implemented.\nPreferences are saved on this device. Browser private mode or clearing site data can erase them.\nReset changes these settings only, never fighters, progress or unlocks.\nDeveloper overlays remain under Pause > Options.')
func open_guide():
 guide=Style.help(canvas,func():guide=null)
 guide.process_mode=Node.PROCESS_MODE_ALWAYS
func test_sfx():
 var sound=AudioStreamPlayer.new();sound.stream=load('res://assets/doge_man/bark/Shadow_ONE_BARK.wav');add_child(sound);sound.finished.connect(sound.queue_free);sound.play()
func close():
 closed.emit()
 if is_instance_valid(previous_focus):previous_focus.grab_focus()
 queue_free()
func _input(event):
 if confirm.visible:return
 if event.is_action_pressed('ui_cancel'):
  get_viewport().set_input_as_handled()
  if is_instance_valid(guide):guide.queue_free();guide=null
  else:close()
