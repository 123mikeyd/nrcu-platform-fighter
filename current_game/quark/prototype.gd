extends Node3D
## Isolated rehearsal scene, not a roster/menu replacement.
const Quark = preload("res://quark/fighter.gd")
const Teknium = preload("res://scripts/fighter.gd")
var hero
var rival
var hud: Label

func _ready() -> void:
    var floor := StaticBody3D.new()
    floor.name = "Floor"
    floor.position.y = -0.25
    add_child(floor)
    var solid := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(28, 0.5, 6)
    solid.shape = box
    floor.add_child(solid)
    var plane := MeshInstance3D.new()
    var plane_mesh := BoxMesh.new()
    plane_mesh.size = box.size
    plane.mesh = plane_mesh
    var ground := StandardMaterial3D.new()
    ground.albedo_color = Color("344d58")
    plane.material_override = ground
    floor.add_child(plane)
    var camera := Camera3D.new()
    camera.name = "MatchCamera"
    camera.position = Vector3(0, 3.0, 9.5)
    camera.look_at_from_position(camera.position, Vector3(0, 1.3, 0))
    camera.fov = 44.0
    add_child(camera)
    camera.current = true
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-35, -20, -15)
    light.light_energy = 2.0
    add_child(light)
    var env := WorldEnvironment.new()
    var sky := Environment.new()
    sky.background_mode = Environment.BG_COLOR
    sky.background_color = Color("152535")
    sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    sky.ambient_light_color = Color("a9becd")
    sky.ambient_light_energy = 0.8
    env.environment = sky
    add_child(env)
    hero = Quark.new()
    hero.name = "Quark"
    hero.character_id = "quark"
    hero.fighter_name = "Quark"
    hero.player_index = 1
    hero.position = Vector3(-1.6, 0.08, 0)
    add_child(hero)
    rival = Teknium.new()
    rival.name = "Teknium"
    rival.character_id = "teknium"
    rival.fighter_name = "Teknium"
    rival.player_index = 2
    rival.control_type = "bot"
    rival.bot_difficulty = "easy"
    rival.position = Vector3(1.6, 0.08, 0)
    rival.facing = -1.0
    add_child(rival)
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = Label.new()
    hud.position = Vector2(30, 20)
    hud.add_theme_font_size_override("font_size", 24)
    layer.add_child(hud)
    var note := Label.new()
    note.text = "QUARK / isolated physical prototype  |  A D move  ·  SPACE jump  ·  F palm  ·  G step kick\nF/G actions are proposals, not approved canon. Teknium: baseline AI."
    note.position = Vector2(30, 638)
    note.add_theme_font_size_override("font_size", 21)
    layer.add_child(note)
    print("QUARK_SCENE_READY fighter=", hero.character_id, " opponent=", rival.character_id)

func _process(_delta: float) -> void:
    if hero and rival:
        hud.text = "Quark  %d%%   |   Teknium  %d%%     ·     %s" % [roundi(hero.damage_percent), roundi(rival.damage_percent), hero.last_move]
