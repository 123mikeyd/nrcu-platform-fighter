extends SceneTree
# Background music follows Mike's track map: title -> Dorian Waltz, select -> Pursuit Alert,
# loading -> Arctic Watch, each stage -> its pool; pause ducks; videos silence music; Music bus.
var failed:=false
var a
func _initialize():root.size=Vector2i(640,360);call_deferred("run")
func frames(n:int):
 for i in n:
  await physics_frame;await process_frame
func check(ok:bool,label:String):
 print(("PASS: " if ok else "FAIL: "),label)
 if not ok:failed=true
func md():return root.get_node_or_null("MusicDirector")
func wait_track(ctx:String,max_frames:=240)->void:
 for i in max_frames:
  if md() and md().context==ctx and md().track!="":return
  await frames(1)
func run():
 check(md()!=null,"MusicDirector autoload exists")
 if md()==null:quit(1);return
 var pools:Dictionary=md().TRACKS
 for ctx in pools:
  for f in pools[ctx]:check(ResourceLoader.exists(md().DIR+f),"track imported "+ctx+"/"+f)
 # Title page
 var home=load("res://scenes/home.tscn").instantiate();root.add_child(home)
 await wait_track("title")
 check(md().context=="title" and md().track=="dorian_waltz.mp3","title page plays Dorian Waltz (got "+md().context+"/"+md().track+")")
 check(md().active_player().playing and md().active_player().bus=="Music","title music is playing on the Music bus")
 home.queue_free();await frames(5)
 # Character / stage select
 a=load("res://scenes/main.tscn").instantiate();root.add_child(a);await process_frame
 await wait_track("menu")
 check(md().context=="menu" and md().track=="pursuit_alert.mp3","select screens play Pursuit Alert (got "+md().context+"/"+md().track+")")
 var ids:Array=a.setup.LEVEL_IDS
 var seen_loading:=false
 for level in ["debug","toy_room","weaver","street","hall","meadow"]:
  if a.fighters.size()>0:a.show_setup();await frames(10)
  var cids=load("res://scripts/match_config.gd").CHARACTERS
  for i in 2:
   a.setup.rows[i].character.select(cids.find("teknium" if i==0 else "witcheer"));a.setup.rows[i].kind.select(0)
  a.setup.rows[2].kind.select(2);a.setup.rows[3].kind.select(2);a.setup._refresh();a.setup._start()
  a.setup.choose_stage(ids.find(level));a.setup.launch_match()
  while a.preparing:
   if md().context=="loading" and md().track=="arctic_watch.mp3":seen_loading=true
   await process_frame
  while a.ready_remaining>0 or a.go_remaining>0:await frames(1)
  await wait_track(a.active_level,120)
  check(md().context==a.active_level,"stage context follows level "+level+" (active_level="+a.active_level+", ctx="+md().context+")")
  check(md().track in pools.get(a.active_level,[]),level+" plays a track from its pool (got "+md().track+")")
  check(md().active_player().playing,level+" music is actually playing")
 # A warm native match can finish preparation before the music debounce expires.
 if not seen_loading:
  a.preparing = true
  await wait_track("loading")
  seen_loading = md().context == "loading" and md().track == "arctic_watch.mp3" and md().active_player().playing
  a.preparing = false
  await wait_track(a.active_level)
 check(seen_loading,"sustained loading screen plays Arctic Watch")
 # Pause ducks, resume restores
 var before:float=md().target_db()
 a.pause_match();await frames(20)
 check(md().target_db()<before-5.0,"pause ducks the music ("+str(before)+" -> "+str(md().target_db())+")")
 a.resume_match();await frames(20)
 check(is_equal_approx(md().target_db(),before),"resume restores music volume")
 # A playing video silences music (videos share the Music bus)
 var v:=VideoStreamPlayer.new();v.stream=load("res://assets/story_video/basilisk_credits.ogv");root.add_child(v);v.play();await frames(30)
 check(not v.is_playing() or md().context=="","music steps aside while a video plays (video playing="+str(v.is_playing())+", ctx="+md().context+")")
 v.stop();v.queue_free();await frames(30)
 check(md().context!="","music comes back after the video")
 # When a song ends on a multi-song stage, a different song from that pool takes over
 var pool_now:Array=pools.get(md().context,[])
 var before_track:String=md().track
 md()._on_finished(md().active_player());await frames(10)
 if pool_now.size()>1:check(md().track!=before_track and md().track in pool_now,"song end moves to another song in the pool ("+before_track+" -> "+md().track+")")
 print("MUSIC_HISTORY ",md().history)
 a.queue_free();await frames(10);print("MUSIC_DIRECTOR_COMPLETE");quit(1 if failed else 0)
