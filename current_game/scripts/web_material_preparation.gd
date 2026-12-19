extends RefCounted


static var warmed_groups:Dictionary={}

# Render through the active arena camera, with the same lighting and skinning
# as combat. No gameplay projectiles, timers or collisions are started here.
static func prepare_actions(host: Node, fighters: Array, ticket: int) -> void:
 var previews := Node3D.new()
 previews.process_mode = Node.PROCESS_MODE_DISABLED
 host.add_child(previews)
 previews.global_position = Vector3(0,2,0.8)
 var spark := preload("res://scripts/ssb_fx.gd").new()
 spark.setup_spark(Color.WHITE,0.3,true)
 previews.add_child(spark)
 # Draw both billboard passes and respawn meshes once, not on a first hit or KO.
 var respawn := preload("res://scripts/return_to_sender.gd").new()
 previews.add_child(respawn)
 respawn.build()
 respawn.label.text = "RETURN TO SENDER"
 var flames := preload("res://scripts/burn_status.gd").new()
 previews.add_child(flames)
 flames.show()
 for node in flames.get_children():node.show()
 const Weaver = preload("res://scripts/weaver_match_stage.gd")
 if host.stage_theme is Weaver:
  var art = host.stage_theme.art
  if art and not art.puffs.is_empty():
   var puff := MeshInstance3D.new()
   puff.mesh = art.puffs[0].mesh
   puff.material_override = art.puffs[0].material_override
   puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   previews.add_child(puff)
 var prepared: Array = []
 var flame_kits: Array = []
 for fighter in fighters:
  # The uppercut swaps the entire body to a vertex-texture shader. Warm
  # that actual material without invoking the attack or moving the fighter.
  var flame = fighter.get_node_or_null("DogeFlame")
  if flame:
   flame.view.display(flame.upper,0.0)
   flame.fx.show()
   if fighter.doge_super_punch:
    fighter.doge_super_punch.show_pow(previews.global_position+Vector3.UP,0.45)
   var hero = fighter.get_node_or_null("HeroMotion")
   if hero:hero._drape()
   var punch := preload("res://scripts/doge_punch_vfx.gd").new()
   punch.impact = true
   previews.add_child(punch)
   flame_kits.append(flame)
  var kit = fighter.get_node_or_null("TekniumSpecials")
  if kit:
   kit.warm_effects(previews.global_position,previews)
   prepared.append(kit)
 host._web_phase("actions_begin")
 await RenderingServer.frame_post_draw
 await host.get_tree().process_frame
 for kit in prepared:
  if is_instance_valid(kit):kit.finish_warmup()
 for flame in flame_kits:
  if is_instance_valid(flame):
   flame.view.hide()
   flame.fx.hide()
   if is_instance_valid(flame.actor.doge_super_punch) and is_instance_valid(flame.actor.doge_super_punch.pow_badge):
    flame.actor.doge_super_punch.pow_badge.hide()
 if is_instance_valid(previews):
  # Retain shader references until the match ends. Otherwise Godot can
  # release the final variant and link it again on the next hit.
  if ticket==host.preparation_serial and not fighters.is_empty() and is_instance_valid(fighters[0]):
   previews.hide()
   previews.reparent(fighters[0])
  else:previews.free()
 if ticket == host.preparation_serial:host._web_phase("actions_ready")
static func key_for(node:GeometryInstance3D)->String:
 var parts=[node.get_class()]
 if node is MeshInstance3D and node.mesh:
  for i in range(node.mesh.get_surface_count()):
   var material=node.get_active_material(i)
   parts.append(str(material.get_instance_id() if material else 0))
 elif node is MultiMeshInstance3D and node.multimesh and node.multimesh.mesh:
  for i in range(node.multimesh.mesh.get_surface_count()):
   var material=node.material_override if node.material_override else node.multimesh.mesh.surface_get_material(i)
   parts.append(str(material.get_instance_id() if material else 0))
 else:parts.append(str(node.material_override.get_instance_id() if node.material_override else 0))
 return ":".join(parts)
static func run(host:Node,scope:Node,ticket:int,label:String)->void:
 var visible_nodes:Array=[];var groups:Dictionary={};var before:Dictionary={}
 for node in scope.find_children("*","GeometryInstance3D",true,false):
  if not node.is_visible_in_tree():continue
  var key=key_for(node)
  if warmed_groups.has(key):continue
  visible_nodes.append(node)
  before[node.get_instance_id()]=key
  if not groups.has(key):groups[key]=[]
  groups[key].append(node)
 if groups.is_empty():
  host._web_phase("warm_"+label+"_cached")
  return
 for node in visible_nodes:node.hide()
 host._web_phase("warm_"+label+"_hidden")
 await RenderingServer.frame_post_draw
 await host.get_tree().process_frame
 var keys=groups.keys()
 # Draw small batches behind the loading cover rather than waiting two frames per material.
 for start in range(0,keys.size(),8):
  if ticket!=host.preparation_serial:break
  var batch=keys.slice(start,mini(start+8,keys.size()))
  for key in batch:
   for node in groups[key]:
    if is_instance_valid(node):node.show()
  host._web_phase("warm_"+label+"_draw_"+str(start+batch.size())+"_"+str(groups.size()))
  await RenderingServer.frame_post_draw
  await host.get_tree().process_frame
  if ticket==host.preparation_serial:
   for key in batch:warmed_groups[key]=true
 for node in visible_nodes:
  if is_instance_valid(node):
   node.show()
   assert(key_for(node)==before[node.get_instance_id()],"Warmup altered material identity")
 host._web_phase("warm_"+label+"_restored_"+str(visible_nodes.size())+"_"+str(groups.size()))
