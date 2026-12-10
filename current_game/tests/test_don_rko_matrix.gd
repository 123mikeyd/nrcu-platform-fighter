extends SceneTree
var a
var rows:Array=[]
var out:String=OS.get_environment("REVIEW_OUT")
var recipient:String=OS.get_environment("RECIPIENT")
func _initialize():root.size=Vector2i(640,360);call_deferred("run")
func frames(n:int):
 for i in n:
  await physics_frame;await process_frame
  if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
func key(code:int,down:bool):
 var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func setup_match(lane:int):
 if is_instance_valid(a):a.queue_free();await frames(3)
 a=load("res://scenes/main.tscn").instantiate();root.add_child(a);await process_frame
 var ids=load("res://scripts/match_config.gd").CHARACTERS
 for i in 2:
  a.setup.rows[i].character.select(ids.find("don_piedro" if i==lane else recipient));a.setup.rows[i].kind.select(0)
 a.setup.rows[2].kind.select(2);a.setup.rows[3].kind.select(2);a.setup._refresh();a.setup._start();a.setup.choose_stage(0);a.setup.launch_match()
 print("SETUP ",a.setup.error_label.text," visible=",a.setup.visible," stage=",a.setup.stage_page.visible," preparing=",a.preparing)
 var deadline:int=Time.get_ticks_msec()+65000
 while a.preparing and Time.get_ticks_msec()<deadline:
  if DisplayServer.get_name()=="headless":RenderingServer.frame_post_draw.emit()
  await process_frame
 while a.ready_remaining>0 or a.go_remaining>0:await frames(1)
 await frames(15)
func save():
 var file:=FileAccess.open(out+"/"+recipient+".json",FileAccess.WRITE);file.store_string(JSON.stringify(rows,"  "));file.close()
func run():
 var unlocks=load("res://scripts/unlocks.gd")
 unlocks.path_override="user://review_fixture_unlocks.json"
 var uf=FileAccess.open(unlocks.path_override,FileAccess.WRITE);uf.store_string(JSON.stringify({"unlocked":load("res://scripts/roster.gd").ids()}));uf.close()
 for lane in [0,1]:
  await setup_match(lane)
  if a.fighters.size()!=2:print("FIXTURE_FAILURE no fighters");quit(2);return
  var d=a.fighters[lane];var v=a.fighters[1-lane];var k=d.don_selected_kit
  if d.character_id!="don_piedro" or v.character_id!=recipient or not d.controls_enabled or not v.controls_enabled:
   print("FIXTURE_FAILURE actual IDs ",d.character_id," ",v.character_id);quit(2);return
  for face in [1,-1]:
   for back in [false,true]:
    for spacing in ["ordinary","far","interrupt"]:
     v.reset_fighter(Vector3(8,0,0),true);await frames(5)
     d.reset_fighter(Vector3(-3*face,0,0),true);await frames(5)
     v.reset_fighter(Vector3(2*face,0,0),true);await frames(20)
     var side:int=(KEY_D if face>0 else KEY_A) if lane==0 else (KEY_RIGHT if face>0 else KEY_LEFT)
     if spacing!="far":key(side,true);await frames(100);key(side,false);await frames(5)
     d.facing=face;v.facing=face if back else -face;await frames(2)
     k.trial_events.clear()
     var row:Dictionary={"requested":recipient,"actual":v.character_id,"don_lane":lane+1,"don_facing":face,"receiver_facing":v.facing,"back":back,"spacing":spacing,"gap":absf(d.position.x-v.position.x),"grounded":[d.is_grounded(),v.is_grounded()],"controls":[d.controls_enabled,v.controls_enabled],"damage_before":v.damage_percent,"health_before":v.get("health"),"samples":[]}
     key(side,true);key(KEY_F if lane==0 else KEY_K,true);await frames(1);key(KEY_F if lane==0 else KEY_K,false);key(side,false)
     var interrupted:=false
     for tick in 240:
      await frames(1)
      if spacing=="interrupt" and is_instance_valid(k.caught) and not interrupted:k.cancel();interrupted=true
      if tick<95 and tick%3==0:row.samples.append({"tick":Engine.get_physics_frames(),"source":k.elapsed,"active":k.active,"move":k.move,"don":str(d.position),"victim":str(v.position),"damage":v.damage_percent})
     row.health_after=v.get("health");row.damage=v.damage_percent-row.damage_before;row.events=k.trial_events.duplicate(true);row.active_end=k.active;row.prone=k.prone;row.released=not is_instance_valid(v.caught_by);row.hulls=k.hull_exceptions.size();row.visible=v._visual_root.visible
     row.interrupted=interrupted;row.controls_end=[d.controls_enabled,v.controls_enabled]
     # Requires rendered mesh baking. Real WASM remains a separate gate.
     rows.append(row);save();print("ROW ",recipient," ",lane," ",face," ",back," ",spacing," damage=",row.damage," active=",row.active_end)
 print("MATRIX_COMPLETE ",recipient," rows=",rows.size());quit()
