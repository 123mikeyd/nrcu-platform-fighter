extends SceneTree
const U=preload('res://scripts/unlocks.gd')
var failures=0
func _initialize():call_deferred('run')
func check(ok,msg):
 print(('PASS: ' if ok else 'FAIL: ')+msg)
 if not ok:failures+=1
func run():
 ProjectSettings.set_setting("release/v069_scope", false)
 U.path_override='user://revision_policy.json'
 U._save({})
 for id in load('res://scripts/roster.gd').ids():
  check(U.earned(id)==(id not in ['witcheer','mephisto']),'fresh availability '+id)
 check(not U.earned('ice_mage'),'CPU NPC excluded')
 check(not U.condition_met('witcheer') and not U.condition_met('mephisto'),'fresh gates closed')
 U.record_story_clear('teknium')
 check(U.condition_met('witcheer') and not U.earned('witcheer'),'story enables challenge, not automatic unlock')
 for i in U.mephisto_match_threshold():U.record_versus_match()
 check(U.condition_met('mephisto') and not U.earned('mephisto'),'versus enables challenge, not automatic unlock')
 U.record_unlock('witcheer');U.record_unlock('mephisto')
 check(U.earned('witcheer') and U.earned('mephisto'),'earned saves preserved')
 var h=load('res://scripts/home.gd').new();root.add_child(h);await process_frame
 check(not h.buttons.has('bag'),'Heavy Bag absent from home')
 h.queue_free();await process_frame
 var a=load('res://scenes/main.tscn').instantiate();root.add_child(a);await process_frame
 a.open_heavy_bag()
 check(a.story_state!='bag_ready','legacy Heavy Bag entry retired')
 a.start_heavy_bag()
 check(a.story_state!='bag_playing' and a.heavy_bag_mode==null,'legacy Heavy Bag launch retired')
 check(not a.start_match(load('res://scripts/match_config.gd').default_slots(),false,false,true),'direct Heavy Bag flag rejected')
 check(a.setup.find_child('HeavyBagButton',true,false)==null,'Heavy Bag absent from setup')
 a.queue_free();await process_frame
 print('HEAVY_BAG_COMPLETE');print('REVISION failures=',failures);quit(1 if failures else 0)
