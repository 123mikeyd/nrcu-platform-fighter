extends SceneTree
var failures := 0
func _initialize(): call_deferred("run")
func check(ok, message):
 print(("PASS " if ok else "FAIL ") + message)
 if not ok: failures += 1
func geometry(node):
 var rows: Array[String] = []
 for shape in node.find_children("*", "CollisionShape3D", true, false):
  var owner = shape.get_parent()
  var dimensions = str(shape.shape.size) if shape.shape is BoxShape3D else str(shape.shape.get_class())
  rows.append(str(shape.global_transform) + dimensions + str(shape.disabled) + str(owner.collision_layer) + str(owner.collision_mask))
 rows.sort()
 return rows
func run():
 var full = {}; var reduced = {}
 for small in [false, true]:
  ProjectSettings.set_setting("release/small_browser", small)
  var arena = load("res://scenes/main.tscn").instantiate()
  root.add_child(arena)
  await process_frame
  for level in ["debug", "toy_room", "hall", "meadow"]:
   arena.apply_level(level)
   # Freeze moving platforms where they start: this compares layout, not travel.
   if is_instance_valid(arena.stage_theme): arena.stage_theme.set_physics_process(false)
   if is_instance_valid(arena.world): arena.world.set_physics_process(false)
   await process_frame
   var row = {"collision":geometry(arena), "meshes":arena.find_children("*", "MeshInstance3D", true, false).size(), "skeletons":arena.find_children("*", "Skeleton3D", true, false).size()}
   if small: reduced[level] = row
   else: full[level] = row
  arena.queue_free()
  await process_frame
 for level in full:
  check(full[level].collision == reduced[level].collision, level + " collision geometry unchanged")
  check(reduced[level].meshes < full[level].meshes, level + " fewer decorative mesh instances")
 check(reduced.toy_room.skeletons == 0, "Toy Room has no background fighter models")
 check(not "res://assets/bobo/bobo.glb" in load("res://scripts/frontend_resources.gd").PATHS, "No Bobo frontend warmup")
 print(JSON.stringify({"full":full,"small":reduced}))
 print("SMALL_BROWSER_STAGE_COMPLETE")
 quit(1 if failures else 0)
