extends SceneTree
# Bobo is selectable for versus; Story and the Story Bobo encounter stay off.
var failed=false
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failed=true
func key(code,down):
 var e=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func _initialize():root.size=Vector2i(960,540);call_deferred("run")
func run():
 var scope=load("res://scripts/release_scope.gd");var U=load("res://scripts/unlocks.gd")
 check(scope.active(),"release scope still active (Story gate on)")
 check("bobo" in scope.PLAYABLE and not scope.coming_soon("bobo"),"Bobo in the playable list, not 'coming soon'")
 check(not U.is_locked("bobo") and U.is_playable("bobo"),"Bobo is not locked")
 check("bobo" in load("res://scripts/roster.gd").ids() and load("res://scripts/roster.gd").ids().size()==8,"roster lists eight fighters including Bobo")
 var game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 var slots=load("res://scripts/match_config.gd").default_slots();slots[0].character="bobo";slots[1].character="doge_man";slots[1].kind="human";slots[2].kind="empty";slots[3].kind="empty"
 check(not game.start_match(slots.duplicate(true),false,true),"Story Bobo encounter still refused")
 var ok:bool=game.start_match(slots.duplicate(true),false);game._cancel_ready()
 check(ok,"versus match with Bobo starts")
 var b=game.player_one;var foe=game.player_two
 check(b.get_script().resource_path.ends_with("bobo_player.gd"),"P1 is the playable Bobo, not the Story boss")
 b.controls_enabled=true;foe.controls_enabled=true;b.position=Vector3(-1.0,.05,0);foe.position=Vector3(1.0,.05,0);b.facing=1;foe.facing=-1
 for i in 40:await physics_frame
 var x0:float=b.global_position.x
 key(KEY_D,true)
 for i in 60:await physics_frame
 key(KEY_D,false)
 check(b.global_position.x>x0+.05,"Bobo walks on input (%.2f in 1 s)"%(b.global_position.x-x0))
 for i in 20:await physics_frame
 key(KEY_D,true);key(KEY_F,true);await physics_frame;await physics_frame;key(KEY_F,false);key(KEY_D,false)
 check(b.ground_attacks.active and b.ground_attacks.move=="chop","side + basic starts his overhead chop")
 for i in 200:await physics_frame
 check(not b.ground_attacks.active and b.controls_enabled,"attack finishes and control returns (dealt %.1f)"%foe.damage_percent)
 print("BOBO_UNLOCK_","FAIL" if failed else "PASS");quit(1 if failed else 0)
