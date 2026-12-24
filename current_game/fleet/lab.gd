extends Node3D
var last_state=""
var a
var b
var cam=Camera3D.new()
var hud=Label.new()
func block(pos,dim,color):
 var m=MeshInstance3D.new();m.mesh=BoxMesh.new();m.mesh.size=dim;m.position=pos
 var mat=StandardMaterial3D.new();mat.albedo_color=Color(color);mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.material_override=mat;add_child(m)
func _ready():
 print("FLEET 01 | 49facd6 | ",OS.get_user_data_dir())
 var env=WorldEnvironment.new();env.environment=Environment.new();add_child(env)
 var e=env.environment;e.background_mode=Environment.BG_COLOR;e.background_color=Color("19223e");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color.WHITE;e.ambient_light_energy=0.86
 var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-40,-32,0);sun.light_energy=1.35;sun.shadow_enabled=true;add_child(sun)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=5.3;cam.position=Vector3(0,3.4,12);cam.rotation_degrees.x=-7;add_child(cam)
 var floor_body=StaticBody3D.new();var shape=CollisionShape3D.new();shape.shape=BoxShape3D.new();shape.shape.size=Vector3(32,1,6);floor_body.position.y=-0.5;floor_body.add_child(shape);add_child(floor_body)
 block(Vector3(0,-0.51,0),Vector3(32,1,6),"334764")
 for i in range(-16,17):
  block(Vector3(i,0,1.3),Vector3(0.035,0.01,0.35 if i%5 else 0.75),"91e7ef")
  block(Vector3(i,-1,-4),Vector3(0.96,3.6+1.3*sin(i*18.4),1),"233357")
 block(Vector3(0,0,1.85),Vector3(32,0.01,0.035),"64dae6")
 block(Vector3(0,0,-2),Vector3(32,0.01,0.035),"fba375")
 a=preload("res://fleet/runner.gd").new();b=preload("res://scripts/fighter.gd").new()
 a.character_id="fleety";a.fighter_name="Fleety";b.character_id="teknium";b.player_index=2;b.fighter_name="Teknium";b.facing=-1
 for f in [a,b]:
  f.position=Vector3(-2 if f==a else 2,0.02,0);add_child(f);f.get_node("PlayerLabel").hide()
  var shadow=MeshInstance3D.new();shadow.mesh=CylinderMesh.new();shadow.mesh.height=0.006;shadow.scale.z=0.5;shadow.name="Spot";f.add_child(shadow)
  var mat=StandardMaterial3D.new();mat.albedo_color=Color("1c2842");mat.shading_mode=0;shadow.material_override=mat
 add_child(hud);hud.position=Vector2(40,30);hud.add_theme_font_size_override("font_size",28);hud.modulate=Color("acfbfa")
 var note=Label.new();add_child(note);note.position=Vector2(40,660);note.text="FLEETY KIT    A/D move  •  W/S direction  •  SPACE jump  •  F normals  •  G specials  •  R reset   |   P2 arrows / Enter / K / L";note.modulate=Color("ccd6ef")
func _physics_process(_d):
 var state="air" if not a.is_grounded() else (a.last_move if a.move_name!="" else ("moving" if absf(a.velocity.x)>0.1 else "ready"))
 if state!=last_state:
  print("STATE ",state," ",a.position," ",a.velocity," dmg=",b.damage_percent);last_state=state
 for f in [a,b]:
  f.get_node("Spot").position.y=0.002-f.position.y
  if abs(f.position.x)>13 or f.position.y < -3: get_tree().reload_current_scene();return
 cam.position.x=(a.position.x+b.position.x)/2
 cam.size=max(4.35,absf(a.position.x-b.position.x)*0.6+1.95,maxf(a.position.y,b.position.y)*1.18+3.65)
 cam.position.y=3.08+(cam.size-4.35)*0.39
 hud.text="01    FLEETY   %d%%    %s    LAST CENT: %s       /       02    TEKNIUM   %d%%"%[a.damage_percent,a.last_move,"READY" if a.last_cent else "—",b.damage_percent]
func _unhandled_key_input(event):
 if event.is_pressed() and event.keycode==KEY_R and not event.echo:get_tree().reload_current_scene()
