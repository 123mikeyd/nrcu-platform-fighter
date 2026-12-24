extends SceneTree
# Cannon air attacks in the test copy: near hit, far miss, landing cancel, both facings.
var D := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir() + "/"
var game
var a
var t
var fails:=0
var rows:=[]
func _initialize():call_deferred("run")
func pf(k):
 for i in k:await physics_frame
func check(name,ok,detail=""):
 rows.append({"check":name,"pass":ok,"detail":str(detail)})
 if not ok:fails+=1
 print(("PASS " if ok else "FAIL ")+name+" "+str(detail))
func stage(face,far):
 a.cancel_magic();a.global_position=Vector3(0,3.4,0);a.velocity=Vector3.ZERO;a.facing=face;a.attack_cooldown=0;a.landing_lag=0;a.hitstun=0
 t.set_physics_process(false);t.velocity=Vector3.ZERO;t.global_position=far
 await pf(3)
 a.global_position=Vector3(0,3.4,0);a.velocity=Vector3.ZERO;a.facing=face;a.attack_cooldown=0
func run_move(kind,aim):
 a.basic_attack(aim,true)
 var c=a.cannon_airs
 var centers=[]
 var apos=[]
 var started=c.active and c.kind==kind
 var glow_seen=false
 var ticks=0
 while c.active and ticks<80:
  await physics_frame;ticks+=1
  if c.active and c.elapsed>=c.PULSE_FROM and c.elapsed<=c.PULSE_TO:
   centers.append([c.pulse_center(0),c.pulse_center(1)]);apos.append(a.global_position)
   if c.glows[0].visible:glow_seen=true
 return {"started":started,"centers":centers,"glow":glow_seen,"ticks":ticks,"apos":apos,"grounded":a.is_grounded()}
func run():
 var U=load("res://scripts/unlocks.gd");U.path_override=D+"evidence/scratch_unlocks.json";U.bag_path_override=D+"evidence/scratch_bag.json"
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 for i in 90:await process_frame
 var slots=load("res://scripts/match_config.gd").default_slots()
 var who=["bobo","teknium","doge_man","ggb"]
 for i in 4:slots[i].kind="human" if i==0 else "bot";slots[i].character=who[i];slots[i].costume="01"
 game.setup.level.select(1);print("START ",game.start_match(slots.duplicate(true),false));game._cancel_ready()
 for i in 4:
  var f=game.fighters[i];f.control_type="human";f.controls_enabled=true
 a=game.fighters[0];t=game.fighters[1]
 game.fighters[2].global_position=Vector3(-8.5,0,0);game.fighters[3].global_position=Vector3(8.5,0,0)
 await pf(60)
 check("identity",a.character_id=="bobo" and t.character_id=="teknium",[a.character_id,t.character_id])
 var aims={"up_air":Vector2(0,-1),"side_air":Vector2(1,0),"neutral_air":Vector2.ZERO}
 var FAR=Vector3(0,12,0)
 for kind in aims:
  for face in [1.0,-1.0]:
   var aim:Vector2=aims[kind]
   if kind=="side_air":aim=Vector2(face,0)
   var tag="%s face=%d "%[kind,face]
   # dry run, target far away: measures where the pulses are and proves a far miss
   await stage(face,FAR)
   var before:float=t.damage_percent
   var dry=await run_move(kind,aim)
   check(tag+"starts",dry.started,a.last_move)
   check(tag+"far miss",is_equal_approx(t.damage_percent,before) and a.cannon_airs.contacts.is_empty())
   check(tag+"glow shown then hidden",dry.glow and not a.cannon_airs.glows[0].visible and not a.cannon_airs.glows[1].visible)
   check(tag+"ends in air, controls back",not a.cannon_airs.active and a.attack_cooldown<=0.0001 and dry.ticks<=30,dry.ticks)
   if dry.centers.is_empty():check(tag+"pulse sampled",false);continue
   var pulses:int=a.cannon_airs.KINDS[kind].pulses
   for h in pulses:
    var mid:Vector3=dry.centers[dry.centers.size()/2][h]
    var rel:Vector3=mid-Vector3(0,3.4,0)
    # up air: the target stands just above the pulse so it never overlaps the attacker's own body
    await stage(face,mid-Vector3(0,0.15 if kind=="up_air" else 0.9,0))
    before=t.damage_percent
    var live=await run_move(kind,aim)
    var got:float=t.damage_percent-before
    check(tag+"pulse %d near hit 7 once"%h,is_equal_approx(got,7.0),{"damage":got,"started":live.started,"rel":[snappedf(rel.x,0.01),snappedf(rel.y,0.01)],"contacts":a.cannon_airs.contacts.size(),"a":live.apos.slice(0,2),"dry_a":dry.apos.slice(0,1),"t":t.global_position,"tface":t.facing,"live_c":live.centers.slice(0,1)})
    t.damage_percent=0;t.hitstun=0
 # landing cancels
 await stage(1.0,FAR)
 a.global_position=Vector3(0,0.35,0);a.velocity=Vector3(0,-2,0)
 a.basic_attack(Vector2.ZERO,true)
 var began:bool=a.cannon_airs.active
 await pf(20)
 check("landing cancels the move",began and not a.cannon_airs.active and a.is_grounded() and not a.cannon_airs.glows[0].visible,[began,a.is_grounded()])
 # grounded press still gives the ground kit
 await pf(40)
 a.basic_attack(Vector2.ZERO,false)
 check("grounded neutral is still the jab",a.ground_attacks.active and a.ground_attacks.move=="jab" and not a.cannon_airs.active)
 await pf(60)
 # down air still routed
 await stage(1.0,FAR)
 a.basic_attack(Vector2(0,1),true)
 check("air down is still the hammer drop",a.down_air.active and not a.cannon_airs.active)
 a.cancel_magic()
 var out=FileAccess.open(D+"evidence/test_airs.json",FileAccess.WRITE);out.store_string(JSON.stringify({"fails":fails,"rows":rows},"  "));out.close()
 print("AIRS_COMPLETE fails=",fails," checks=",rows.size());quit()
