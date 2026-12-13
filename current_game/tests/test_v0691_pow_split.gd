extends SceneTree
var failed=false
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failed=true
func key(down):
 var e=InputEventKey.new();e.physical_keycode=KEY_G;e.keycode=KEY_G;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func _initialize():call_deferred("run")
func run():
 var game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 var slots=load("res://scripts/match_config.gd").default_slots();slots[0].character="doge_man";slots[1].character="teknium";slots[1].kind="human";slots[2].kind="empty";slots[3].kind="empty"
 check(not Engine.has_meta("impact_workshop"),"normal game without workshop")
 for face in [1,-1]:
  for gap in [1.2,4.0]:
   game.start_match(slots.duplicate(true),false);game._cancel_ready()
   var dog=game.player_one;var foe=game.player_two;dog.controls_enabled=true;foe.controls_enabled=true;dog.position=Vector3(-gap*.5*face,.05,0);foe.position=Vector3(gap*.5*face,.05,0);dog.facing=face;foe.facing=-face
   for i in 20:await physics_frame
   key(true);await physics_frame;await physics_frame;key(false)
   var m=dog.doge_super_punch;check(m.active,"G key started neutral punch")
   var shown=0
   for i in 130:
    await physics_frame
    var badge=m.get("pow_badge")
    if is_instance_valid(badge) and badge.visible:
     shown+=1;check(m.active and m.elapsed>=m.START and m.elapsed<=m.END+.00001,"badge during presented active frame")
   check(shown>0 and (not is_instance_valid(m.get("pow_badge")) or not m.pow_badge.visible),"badge visible then cleared")
   var expected=37.5 if gap<2 else 0.0
   print("NORMAL face=",face," gap=",gap," delivered=",foe.damage_percent," contacts=",m.contacts.size()," visible_ticks=",shown)
   check(is_equal_approx(foe.damage_percent,expected) and m.contacts.size()==int(expected>0),"one sweet impact or clean miss")
 print("NORMAL_POW_", "FAIL" if failed else "PASS");quit(1 if failed else 0)
