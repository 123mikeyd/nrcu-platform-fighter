extends "res://scripts/don_rko_reach.gd"



var debug_enabled:bool=OS.get_environment("RKO_CONTACT_OVERLAY")=="1"
var debug_shapes:Array=[]
var debug_meshes:Array=[]
var debug_label:Label
var debug_reason:="INACTIVE"
var debug_rows:Array=[]
var debug_query_tick:=-1
var debug_draw_us:=0
func _ready():
 super._ready()
 var layer:=CanvasLayer.new();add_child(layer)
 debug_label=Label.new();layer.add_child(debug_label);debug_label.position=Vector2(12,12)
 debug_label.add_theme_color_override("font_color",Color.WHITE)
 debug_label.add_theme_color_override("font_shadow_color",Color.BLACK)
 debug_label.add_theme_constant_override("shadow_offset_x",2);debug_label.add_theme_constant_override("shadow_offset_y",2)
 debug_label.add_theme_font_size_override("font_size",16)
 for i in fitted[0].size():
  var node:=MeshInstance3D.new();actor.get_parent().add_child(node);debug_meshes.append(node)
func _unhandled_key_input(event):
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F8:debug_enabled=not debug_enabled
func begin(key:String):
 debug_rows.clear();debug_shapes.clear();debug_reason="STARTUP — hands inactive";super.begin(key)
func catch_swept(view,d:Dictionary,t0:float,t1:float,old:float,end:float):
 var eligible:=0;var excluded:Array=[]
 for body in actor.get_tree().get_nodes_in_group("fighters"):
  if body==actor:continue
  var reason:String="eligible"
  if not actor.can_hit(body):reason="can_hit=false"
  elif is_instance_valid(body.caught_by):reason="already caught"
  elif body.grab_immunity>0:reason="grab immunity"
  if reason=="eligible":eligible+=1
  else:excluded.append({"id":body.character_id,"reason":reason})
 debug_shapes.clear()
 var alpha0:float=clampf(inverse_lerp(old,end,t0),0,1);var alpha1:float=clampf(inverse_lerp(old,end,t1),0,1)
 var xf0:Transform3D=previous_view.interpolate_with(view.global_transform,alpha0)
 var xf1:Transform3D=previous_view.interpolate_with(view.global_transform,alpha1)
 if debug_enabled:
  for side in fitted[0].size():
   var intervals:Array=convex_sweep(side,t0,t1,xf0,xf1)
   var planes:Array[Plane]=[]
   var last:Array=intervals[3]
   for n in range(0,last.size(),2):planes.append(Plane(last[n].normal,maxf(last[n].d,last[n+1].d)))
   debug_shapes.append(planes)
 super.catch_swept(view,d,t0,t1,old,end)
 debug_query_tick=Engine.get_physics_frames()
 debug_reason="ACCEPTED native triangle" if caught_once else ("REJECT: native triangles outside hand envelopes" if eligible>0 else "REJECT: no eligible recipient")
 debug_rows.append({"tick":debug_query_tick,"from":t0,"to":t1,"reason":debug_reason,"eligible":eligible,"excluded":excluded,"accepted":caught_once,"retained_triangles":sweep.profile.get("retained",0),"tests":sweep.profile.get("tests",0)})
func after_tick(delta:float):
 super.after_tick(delta)
 var stamp:int=Time.get_ticks_usec()
 var queried:bool=debug_query_tick==Engine.get_physics_frames()
 if not queried:
  if caught_once and active:debug_reason="CAUGHT — further queries disabled"
  elif active and move=="rko" and elapsed>ACTIVE_END:debug_reason="INACTIVE: gate ended at %.3fs (motion continues)"%ACTIVE_END
  elif active and move=="rko":debug_reason="STARTUP — hands inactive"
  else:debug_reason="INACTIVE"
 for i in debug_meshes.size():
  var node:MeshInstance3D=debug_meshes[i];node.visible=debug_enabled and queried and i<debug_shapes.size()
  if not node.visible:continue


  var low:=Vector3(-INF,-INF,-INF);var high:=Vector3(INF,INF,INF)
  for plane in debug_shapes[i]:
   for axis in 3:
    if plane.normal[axis]>.99999:high[axis]=minf(high[axis],plane.d/plane.normal[axis])
    elif plane.normal[axis]<-.99999:low[axis]=maxf(low[axis],plane.d/plane.normal[axis])
  low-=Vector3.ONE*.00001;high+=Vector3.ONE*.00001
  var vertices:Array[Vector3]=[]
  for corner in 8:vertices.append(Vector3(high.x if corner&1 else low.x,high.y if corner&2 else low.y,high.z if corner&4 else low.z))
  var lines:=ImmediateMesh.new();lines.surface_begin(Mesh.PRIMITIVE_LINES)
  for corner in 8:
   for bit in [1,2,4]:
    if not corner&bit:lines.surface_add_vertex(vertices[corner]);lines.surface_add_vertex(vertices[corner|bit])
  lines.surface_end();node.mesh=lines
  var material:=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.no_depth_test=true
  material.albedo_color=Color.LIME_GREEN if caught_once else Color(1,.75,.05);node.material_override=material
 debug_label.visible=debug_enabled
 debug_label.text="BODY CONTACT REPAIR v001 | F8 overlay toggle\nAMBER active hands/distal forearms; GREEN accepted; absent = inactive\nLast interval bounds ONLY, not solid hitboxes; native triangles decide\nsource %.3f | %s"%[elapsed,debug_reason]
 debug_draw_us=Time.get_ticks_usec()-stamp
func _exit_tree():
 for node in debug_meshes:
  if is_instance_valid(node):node.queue_free()
