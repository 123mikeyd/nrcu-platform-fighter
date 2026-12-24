extends SceneTree
func _initialize():call_deferred('run')
func key(k,down):
 var e=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=down
 Input.parse_input_event(e);Input.flush_buffered_events()
func run():
 var game=load('res://scenes/main.tscn').instantiate();root.add_child(game)
 var failed=0
 for id in load('res://scripts/match_config.gd').CHARACTERS:
  var slots=load('res://scripts/match_config.gd').default_slots();slots[0].character='witcheer';slots[1].character=id;slots[1].kind='human';slots[2].kind='empty';slots[3].kind='empty'
  if not game.start_match(slots,false):print('FAIL setup ',id);quit(1);return
  var a=game.player_one;var b=game.player_two
  for i in 98:await physics_frame
  a.position=Vector3(-.69,.02,0);b.position=Vector3(.69,.02,0);a.facing=1;b.facing=-1
  for i in 12:await physics_frame
  var gap=b.position.x-a.position.x
  var act=''
  for i in 98:
   if i in [2,15,29]:key(KEY_F,true)
   if i in [5,18,32]:key(KEY_F,false)
   await physics_frame
   if a.last_move!='':act=a.last_move
  var ok=a.character_id=='witcheer' and b.character_id==id and act=="CurtainCall" and is_equal_approx(b.damage_percent,13.0) and a.witcheer_clip=='' and a.controls_enabled
  print('MATCH ',id,' actual=',b.character_id,' gap=',gap,' damage=',b.damage_percent,' last=',act,' ok=',ok)
  if not ok:failed+=1
  game.show_setup();await process_frame
 print('ROSTER_FAILURES ',failed);quit(failed)
