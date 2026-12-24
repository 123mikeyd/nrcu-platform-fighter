extends SceneTree
func _initialize(): call_deferred("run")
func key(k,down):
 var e=InputEventKey.new()
 e.keycode=k;e.physical_keycode=k;e.pressed=down
 Input.parse_input_event(e)
func wait_ticks(n):
 for i in n: await physics_frame
func run():
 if not ResourceLoader.exists("res://fleet/lab.tscn"):
  print("FAIL missing playable scene");quit(1);return
 var lab=load("res://fleet/lab.tscn").instantiate()
 root.add_child(lab);current_scene=lab
 await wait_ticks(20)
 var a=lab.a;var b=lab.b
 assert(a.character_id=="fleety" and b.character_id=="teknium" and a.sk.get_bone_count()==24)
 assert(a.sk.find_children("*","MeshInstance3D",true,false)[0].is_visible_in_tree())
 var leg=a.sk.find_bone("LeftUpLeg");var q=a.sk.get_bone_pose_rotation(leg)
 key(KEY_D,true);await wait_ticks(10)
 print("RUN ",a.velocity," ",a.position)
 for i in 12:
  var lowest=100.0
  for side in ["LeftFoot","RightFoot"]:
   var ankle=a.sk.find_bone(side)
   lowest=minf(lowest,a.model.position.y+a.sk.get_bone_global_pose(ankle).origin.y-a.sk.get_bone_global_rest(ankle).origin.y)
  print("sole ",lowest)
  assert(lowest>=-0.021 and lowest<0.145)
  await wait_ticks(1)
 assert(a.velocity.x>7.5 and q.angle_to(a.sk.get_bone_pose_rotation(leg))>0.05)
 key(KEY_D,false);key(KEY_SPACE,true);await wait_ticks(10)
 assert(a.position.y>0.6);key(KEY_SPACE,false);await wait_ticks(95);assert(a.is_grounded())
 print("PASS motion")
 for label in lab.get_children():
  if label is Label:assert(label.position.x+label.size.x<=1280)
 for s in [1,-1]:
  a.facing=s;b.facing=-s
  for dist in [2.7,1.14]:
   a.reset_fighter(Vector3(-s*dist,0,0),true);b.reset_fighter(Vector3.ZERO,true)
   a.facing=s;b.facing=-s
   await wait_ticks(16)
   key(KEY_F,true);await wait_ticks(4);key(KEY_F,false);await wait_ticks(25)
   print("spacing ",s," ",dist," damage ",b.damage_percent)
   assert(b.damage_percent==(6.0 if dist<2 else 0.0))
 print("PASS jab");quit()
