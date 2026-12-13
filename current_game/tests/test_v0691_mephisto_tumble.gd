extends SceneTree
var a
func _initialize():call_deferred("run")
func frames(n:int):
 for i in n:
  await physics_frame;await process_frame;await RenderingServer.frame_post_draw
func setup_match():
 if is_instance_valid(a):a.queue_free();await frames(3)
 a=load("res://scenes/main.tscn").instantiate();root.add_child(a);await process_frame
 var ids=load("res://scripts/match_config.gd").CHARACTERS
 for i in 2:
  a.setup.rows[i].character.select(ids.find("mephisto" if i==0 else "don_piedro"));a.setup.rows[i].kind.select(0)
 a.setup.rows[2].kind.select(2);a.setup.rows[3].kind.select(2);a.setup._refresh();a.setup._start();a.setup.choose_stage(0);a.setup.launch_match()
 while a.preparing:await process_frame
 while a.ready_remaining>0 or a.go_remaining>0:await frames(1)
 await frames(15)
func run():
 var unlocks=load("res://scripts/unlocks.gd");unlocks.path_override="user://qa_only_unlocks.json"
 var f=FileAccess.open(unlocks.path_override,FileAccess.WRITE);f.store_string(JSON.stringify({"unlocked":load("res://scripts/roster.gd").ids()}));f.close()
 await setup_match()
 var p=a.fighters[0];var q=a.fighters[1];var v=p.mephisto_moves.view()
 if p.character_id!="mephisto" or q.character_id!="don_piedro":quit(2);return
 for face in [-1,1]:
  for launch in [-1,1]:
   p.reset_fighter(Vector3.ZERO,true);q.position.x=5;await frames(12);p.facing=face;p.damage_percent=65
   var girl_mesh=v.native_model.find_children("*","MeshInstance3D",true,false)[0];var idle_mesh=girl_mesh.mesh
   p.receive_hit_from(15,Vector3(launch*.25,1,0),5.5,q)
   var shown=0;var recovered=false;var clock=0.0;var guardian=true;var captured=false;var skin_on=true
   for step in 110:
    await frames(1)
    if v.current_clip=="Girl2/Tumble1Anatomical" and p.tumble.active:
     shown+=1;clock=maxf(clock,p.tumble.clock);skin_on=skin_on and girl_mesh.mesh!=idle_mesh;guardian=guardian and v.companion.model.is_visible_in_tree() and v.native_model.is_visible_in_tree()
     if not captured and p.tumble.clock>.18:
      captured=true
    elif shown>0 and not p.tumble.active and p.is_grounded() and p.hitstun<=0:recovered=true
   print("TUMBLE_CASE ",JSON.stringify({"face":face,"launch":launch,"visible_samples":shown,"max_clock":clock,"guardian":guardian,"recovered":recovered,"damage":p.damage_percent,"clip":v.current_clip}))
   print("SKIN tumble_only=",skin_on," restored=",girl_mesh.mesh==idle_mesh)
   if shown<4 or not guardian or not recovered or p.damage_percent!=80 or not skin_on or girl_mesh.mesh!=idle_mesh:quit(1);return
 print("PAIRED_GAMEPLAY_PASS");quit(0)
