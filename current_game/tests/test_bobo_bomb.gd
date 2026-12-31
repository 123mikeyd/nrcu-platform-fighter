extends SceneTree
# Review candidate: Flownium's bomb drop on Bobo (down + special), real keys.
var failed=false
var shots:String=OS.get_environment("SHOTS")
var cam:Camera3D
var shot_i:=-1
var shot_dir:=""
var b;var foe;var game
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failed=true
func key(code,down):
 var e=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func _initialize():root.size=Vector2i(960,540);call_deferred("run")
func tick(n:=1):
 for i in n:
  await physics_frame
  if shot_i>=0:
   await process_frame
   if cam==null:
    cam=Camera3D.new();root.add_child(cam);cam.fov=40
   var c:Vector3=Vector3(b.global_position.x+b.facing*.8,1.8,0)
   cam.global_position=c+Vector3(0,.5,9.5);cam.look_at(c);cam.make_current()
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg("%s/%05d.jpg"%[shot_dir,shot_i],.92);shot_i+=1
func record(name:String):
 if shots.is_empty():return
 shot_dir=shots+"/"+name;DirAccess.make_dir_recursive_absolute(shot_dir);shot_i=0
func fresh(gap:float,face:=1):
 shot_i=-1
 var slots=load("res://scripts/match_config.gd").default_slots();slots[0].character="bobo";slots[1].character="doge_man";slots[1].kind="human";slots[2].kind="empty";slots[3].kind="empty"
 game.start_match(slots.duplicate(true),false);game._cancel_ready()
 b=game.player_one;foe=game.player_two;b.controls_enabled=true;foe.controls_enabled=true
 b.position=Vector3(-gap*.5*face,.05,0);foe.position=Vector3(gap*.5*face,.05,0);b.facing=face;foe.facing=-face
 for i in 40:await physics_frame
 b.facing=face
 if b._visual_root:b._visual_root.scale.x=face
func drop():
 key(KEY_S,true);key(KEY_G,true);await tick(2);key(KEY_G,false);key(KEY_S,false)
func orbs()->Array:return root.get_tree().get_nodes_in_group("bobo_fuse_orbs").filter(func(o):return not o.is_queued_for_deletion())
func run():
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 for face in [1,-1]:
  await fresh(2.2,face);record("ground_f%d"%face);await tick(12)
  await drop()
  check(b.bomb_drop.active and b.last_move=="BOMB DROP" and b.special_move=="","f%d: down + G starts the bomb drop"%face)
  await tick(12)
  var o:Array=orbs()
  check(o.size()==1,"f%d: one orb released (%d)"%[face,o.size()])
  var ox:float=o[0].global_position.x-b.global_position.x if o.size()>0 else 0.0
  check(o.size()>0 and ox*face>0 and o[0].global_position.y>.2,"f%d: orb leaves the claw in front of him (dx %.2f, y %.2f)"%[face,ox*face,o[0].global_position.y if o.size()>0 else 0.0])
  await tick(16)
  check(not b.bomb_drop.active and b.attack_cooldown<=0,"f%d: gesture over in about 0.4 s"%face)
  check(foe.damage_percent==0.0,"f%d: rolling shell does no damage"%face)
  var blast_x:=0.0
  for i in 110:
   await tick()
   if o.size()>0 and is_instance_valid(o[0]) and o[0].exploded:blast_x=o[0].global_position.x
  check(absf(foe.damage_percent-10.08)<.01,"f%d: explosion hits Doge once for 9 x1.12 (%.1f); blast %.2f from Bobo, Doge at %.2f"%[face,foe.damage_percent,(blast_x-b.global_position.x)*face,(foe.global_position.x-b.global_position.x)*face])
  check(b.damage_percent==0.0,"f%d: Bobo is not hurt by his own orb"%face)
  await tick(30)
  check(orbs().is_empty(),"f%d: orb is gone after the blast"%face)
 shot_i=-1
 # cap of two
 await fresh(7.0)
 for i in 3:
  await drop();await tick(30)
 check(orbs().size()==2,"at most two live orbs (%d after three drops)"%orbs().size())
 for i in 150:await tick()
 check(orbs().is_empty() and foe.damage_percent==0.0,"far orbs expire without hitting")
 # air drop
 await fresh(7.0);record("air")
 await tick(10)
 key(KEY_SPACE,true);await tick(3);key(KEY_SPACE,false);await tick(14)
 check(not b.is_grounded(),"airborne for the air drop")
 await drop()
 check(b.bomb_drop.active and b.bomb_drop.airborne,"air down + G starts the air bomb drop")
 await tick(12)
 check(orbs().size()==1,"air drop releases one orb")
 for i in 150:await tick()
 check(b.is_grounded() and b.controls_enabled and not b.bomb_drop.active,"lands and is free afterwards")
 shot_i=-1
 # still has the other specials
 await fresh(7.0)
 key(KEY_G,true);await tick(2);key(KEY_G,false)
 check(b.special_move!="","neutral G still starts the claw blast (%s)"%b.special_move)
 print("BOBO_BOMB_","FAIL" if failed else "PASS");quit(1 if failed else 0)
