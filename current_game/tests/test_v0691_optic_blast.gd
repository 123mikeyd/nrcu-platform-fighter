extends SceneTree

var failed=false
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failed=true
func key(code,down):
 var e=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func _initialize():call_deferred("run")
func run():
 var game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 var slots=load("res://scripts/match_config.gd").default_slots();slots[0].character="teknium";slots[1].character="doge_man";slots[1].kind="human";slots[2].kind="empty";slots[3].kind="empty"
 for face in [1,-1]:
  for row in [["hit",3.0,22.0],["far",9.0,22.0],["behind",-2.0,0.0],["cancel_jump",3.0,0.0],["cancel_special",3.0,0.0],["air",3.0,-1.0]]:
   game.start_match(slots.duplicate(true),false);game._cancel_ready()
   var tek=game.player_one;var foe=game.player_two;tek.controls_enabled=true;foe.controls_enabled=true
   var gap:float=row[1];tek.position=Vector3(-gap*.5*face,.05,0);foe.position=Vector3(gap*.5*face,.05,0);tek.facing=face;foe.facing=-face
   if row[0]=="air":tek.position.y=10.0;foe.position.y=10.0;foe.set_physics_process(false)
   for i in 20:await physics_frame
   tek.facing=face
   if row[0]=="air":tek.global_position.y=10.0;tek.velocity=Vector3.ZERO;foe.global_position=Vector3(tek.global_position.x+face*gap,8.6,0);await physics_frame
   var kit=tek.teknium_specials;var view=tek._visual_root.get_node("TekniumVisual")
   key(KEY_G,true);await physics_frame;await physics_frame;key(KEY_G,false)
   check(kit.phase=="laser" and tek.last_move=="OPTIC BLAST","%s f%d: neutral G starts Optic Blast"%[row[0],face])
   for i in 30:await physics_frame
   if row[0]=="hit":
    check(view.current_clip=="optic/OpticBlast","OpticBlast clip drives the pose f%d"%face)
    check(view.model.find_child("LaserGunMount",true,false)==null,"no gun on the rig f%d"%face)
    var eye:Vector3=view.optic_eye();var line=kit.fx.line;var c:Color=line.material_override.albedo_color
    check(line.visible and c.r>.9 and c.g<c.r and c.b<c.r,"warning line visible and red f%d"%face)
    check(absf(line.global_position.x-face*kit.laser_len*.5-eye.x)<.02 and absf(line.global_position.y-eye.y)<.02,"line starts at the glasses f%d eye=%s"%[face,str(eye)])
    check((eye.x-tek.global_position.x)*face>.1 and eye.y-tek.global_position.y>1.3,"eye point in front at head height f%d"%face)
    check(kit.fx.glint.visible,"glasses glint lit f%d"%face)
   if row[0]=="cancel_jump":key(KEY_SPACE,true);await physics_frame;await physics_frame;key(KEY_SPACE,false)
   if row[0]=="cancel_special":key(KEY_G,true);await physics_frame;await physics_frame;key(KEY_G,false)
   if row[0].begins_with("cancel"):
    await physics_frame;check(kit.phase=="idle","%s f%d: cancels before the flash"%[row[0],face])
   var fired:=false;var red_beam:=false;var from_eye:=false
   for i in 110:
    await physics_frame
    if kit.phase=="laser" and kit.fx.core.visible and not fired:
     fired=true;var sc:Color=kit.fx.sheath.material_override.albedo_color;red_beam=sc.r>.9 and sc.g<.3 and sc.b<.3
     from_eye=kit.laser_origin.distance_to(view.optic_eye())<.25
   print("OPTIC ",row[0]," face=",face," gap=",gap," dealt=",foe.damage_percent," fired=",fired," phase=",kit.phase)
   if row[0] in ["hit","far","air"]:check(fired and red_beam and from_eye,"%s f%d: red beam fires from the glasses"%[row[0],face])
   if row[2]>=0:check(is_equal_approx(foe.damage_percent,row[2]),"%s f%d: deals %s"%[row[0],face,row[2]])
   else:check(foe.damage_percent==22.0,"air f%d: beam hits a lower airborne target (%.1f)"%[face,foe.damage_percent])
   check(kit.phase=="idle" and not kit.fx.line.visible and not kit.fx.core.visible and not kit.fx.glint.visible,"%s f%d: ends clean"%[row[0],face])
   foe.set_physics_process(true)
 print("OPTIC_BLAST_","FAIL" if failed else "PASS");quit(1 if failed else 0)
