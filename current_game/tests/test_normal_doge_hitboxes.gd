extends SceneTree
# Ordinary private-game match (no lab, no workshop): Doge boxing opener and torpedo through real keys.
var failed=false
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failed=true
func key(code,down):
 var e=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func _initialize():call_deferred("run")
func run():
 var game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 var slots=load("res://scripts/match_config.gd").default_slots();slots[0].character="doge_man";slots[1].character="teknium";slots[1].kind="human";slots[2].kind="empty";slots[3].kind="empty"
 check(not Engine.has_meta("impact_workshop"),"normal game without workshop")
 for face in [1,-1]:
  for row in [["jab",1.0,7.5],["jab",1.45,7.5],["jab",2.2,0.0],["torpedo",4.0,21.0],["torpedo",12.0,0.0]]:
   game.start_match(slots.duplicate(true),false);game._cancel_ready()
   var dog=game.player_one;var foe=game.player_two;dog.controls_enabled=true;foe.controls_enabled=true
   var gap:float=row[1];dog.position=Vector3(-gap*.5*face,.05,0);foe.position=Vector3(gap*.5*face,.05,0);dog.facing=face;foe.facing=-face
   for i in 20:await physics_frame
   var keys=[KEY_F] if row[0]=="jab" else [KEY_D if face>0 else KEY_A,KEY_G]
   for k in keys:key(k,true)
   await physics_frame;await physics_frame
   for k in keys:key(k,false)
   for i in 100:await physics_frame
   print("NORMAL ",row[0]," face=",face," gap=",gap," delivered=",foe.damage_percent," move=",dog.last_move)
   check(is_equal_approx(foe.damage_percent,row[2]),"%s face=%d gap=%s expected %s"%[row[0],face,gap,row[2]])
 print("NORMAL_DOGE_HITBOX_","FAIL" if failed else "PASS");quit(1 if failed else 0)
