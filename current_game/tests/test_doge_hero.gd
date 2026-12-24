# Run with --fixed-fps 60. Set LEFT=1 for the mirror pass.
extends SceneTree
func _initialize():call_deferred('run')
func key(k,down):
 var e=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=down
 Input.parse_input_event(e);Input.flush_buffered_events()
func run():
 var game=load('res://scenes/main.tscn').instantiate();root.add_child(game)
 var slots=load('res://scripts/match_config.gd').default_slots();slots[0].character='doge_man';slots[1].character='teknium';slots[1].kind='human';slots[2].kind='empty';slots[3].kind='empty'
 game.start_match(slots,false)
 var a=game.player_one;var b=game.player_two;var v=a._visual_root.get_node('DogeVisual')
 for i in 100:await physics_frame
 var failed=0;var gaps=0
 var shots=OS.get_environment('SHOTS')
 if shots=='':shots='idle,run,dash,box,fly,rise,flex,miss,kick'
 var side=-1 if OS.get_environment('LEFT')=='1' else 1;var fwd=KEY_D if side==1 else KEY_A
 for shot in shots.split(','):
  var evs=[];var gap=11.0;var length=115
  match shot:
   'idle':length=202
   'run':evs=[[6,fwd,52]];length=85
   'dash':evs=[[4,fwd,23],[23,KEY_F,3]];gap=4.1;length=85
   'box':
    gap=1.38;length=200
    for t in range(6,132,9):evs.append([t,KEY_F,3])
   'fly':evs=[[7,fwd,4],[7,KEY_G,3]];gap=4.6;length=98
   'rise':evs=[[6,KEY_W,3],[6,KEY_G,3]];length=126
   'flex':evs=[[6,KEY_E,3]];length=150
   'miss':evs=[[4,fwd,23],[23,KEY_F,3]];length=85
   'kick':evs=[[6,fwd,3],[6,KEY_F,3]];gap=1.45;length=75
  a.reset_fighter(Vector3(-gap*.5*side,.03,0));b.reset_fighter(Vector3(gap*.5*side,.03,0));a.facing=side;b.facing=-side
  for i in 38:await physics_frame
  a.position.x=-gap*.5*side;b.position.x=gap*.5*side
  for i in 10:await physics_frame
  var prev=-1;var dmg=0;var top=0.;var moves=[];var tags=[];var hits=[]
  for i in length:
   for e in evs:
    if i==e[0]:key(e[1],true)
    if i==e[0]+e[2]:key(e[1],false)
   await physics_frame
   var now=Engine.get_physics_frames()
   if prev!=-1 and now!=prev+1:gaps+=1
   prev=now
   top=max(top,a.position.y)
   var state=str(v.get_meta('hero',''))
   if state not in tags:tags.append(state)
   if a.last_move not in moves:moves.append(a.last_move)
   if dmg!=b.damage_percent:dmg=b.damage_percent;hits.append([i,dmg])
  var ok=a.character_id=='doge_man' and b.character_id=='teknium' and a.controls_enabled
  match shot:
   'idle':ok=ok and 'cape' in tags
   'run':ok=ok and 'sprint' in tags
   'dash':ok=ok and 'SHOULDER CHECK' in moves and hits.size()==1
   'fly':ok=ok and 'FLYING PUNCH' in moves and hits.size()==1
   'rise':ok=ok and 'rocket' in tags and 'land' in tags and top>3 and a.is_grounded()
   'flex':ok=ok and 'flex' in tags
   'box':ok=ok and 'BOXING 6/6 HAYMAKER' in moves and hits.size()==6
   'miss':ok=ok and 'SHOULDER CHECK' in moves and hits.is_empty()
   'kick':ok=ok and hits.size()==1 and 'SHOULDER CHECK' not in moves
  print('CASE ',shot,' ',ok,' ',moves,' ',tags,' ',hits,' y ',top)
  if not ok:failed+=1
 print('DOGE_END failures=',failed,' gaps=',gaps);quit(failed+gaps)
