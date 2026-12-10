extends RefCounted


static var warmed_groups:Dictionary={}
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
 var index=0
 for key in groups:
  if ticket!=host.preparation_serial:break
  index+=1
  host._web_phase("warm_"+label+"_draw_"+str(index)+"_"+str(groups.size()))

  await RenderingServer.frame_post_draw
  await host.get_tree().process_frame
  if ticket!=host.preparation_serial:break
  for node in groups[key]:
   if is_instance_valid(node):node.show()
  await RenderingServer.frame_post_draw
  await host.get_tree().process_frame
  if ticket==host.preparation_serial:warmed_groups[key]=true
 for node in visible_nodes:
  if is_instance_valid(node):
   node.show()
   assert(key_for(node)==before[node.get_instance_id()],"Warmup altered material identity")
 host._web_phase("warm_"+label+"_restored_"+str(visible_nodes.size())+"_"+str(groups.size()))
