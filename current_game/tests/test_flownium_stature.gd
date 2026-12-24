extends SceneTree
func _initialize():call_deferred('run')
func key(k,down):
 var e=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=down
 Input.parse_input_event(e);Input.flush_buffered_events()
func run():
 var game=load('res://scenes/main.tscn').instantiate();root.add_child(game)
 var id='bobo';var flip=OS.get_environment('LEFT')=='1';var side=-1 if flip else 1
 var slots=load('res://scripts/match_config.gd').default_slots();slots[0].kind='human';slots[1].kind='human';slots[2].kind='empty';slots[3].kind='empty'
 var p=1 if flip else 0;slots[p].character=id;slots[1-p].character='teknium'
 if id=='bobo':slots[p].costume=OS.get_environment('LOOK') if OS.get_environment('LOOK') else 'flownium'
 game.start_match(slots,false);game._cancel_ready()
 var a=game.player_two if flip else game.player_one;var b=game.player_one if flip else game.player_two
 a.controls_enabled=true;b.controls_enabled=true
 for i in 90:await physics_frame
 print('ID ',a.character_id,' ',a.costume_id,' vs ',b.character_id,' ',a.controls_enabled)
 if a.character_id!=id or b.character_id!='teknium' or not a.controls_enabled:quit(1);return
 var codes=[0,KEY_LEFT,KEY_UP,KEY_DOWN,KEY_K,KEY_L,KEY_ENTER] if flip else [0,KEY_D,KEY_W,KEY_S,KEY_F,KEY_G,KEY_SPACE]
 var shots=OS.get_environment('SHOTS')
 if shots=='':shots='pair,rf,uf,df,dash,miss'
 var fail=0
 for shot in shots.split(','):
  var gap=2.8 if shot=='dash' else (7. if shot=='miss' else 1.33)
  a.reset_fighter(Vector3(-gap*.5*side,.04,0));b.reset_fighter(Vector3(gap*.5*side,.04,0));a.facing=side;b.facing=-side
  for i in 45:await physics_frame
  a.position.x=-gap*.5*side;b.position.x=gap*.5*side
  for i in 6:await physics_frame
  var evs=[[5,4,2]];var n=83
  match shot:
   'pair':evs.append([17,4,2]);n=102
   'rf':evs.push_front([5,1,3])
   'df':evs.push_front([5,3,3])
   'uf':evs.push_front([5,2,3])
   'dash','miss':evs=[[3,1,24],[26,4,3]];n=110
  var moves=[];var hits=[];var dmg=0.;var pos=a.position.x
  for i in n:
   for e in evs:
    if i==e[0]:key(codes[e[1]],true)
    if i==e[0]+e[2]:key(codes[e[1]],false)
   await physics_frame
   if a.last_move!='' and not a.last_move in moves:moves.append(a.last_move)
   if dmg!=b.damage_percent:dmg=b.damage_percent;hits.append([i,dmg])
  var ok=hits.size()==(2 if shot=='pair' else (0 if shot=='miss' else 1)) and a.attack_cooldown<=0 and a.controls_enabled and a.is_grounded()
  if shot in ['dash','miss']:ok=ok and 'THRUSTER SHOULDER' in moves
  if shot=='rf':ok=ok and 'OVERHEAD CHOP' in moves
  if shot=='df':ok=ok and 'HYDRAULIC SWEEP' in moves
  if shot=='uf':ok=ok and 'PISTON UPPERCUT' in moves
  if not ok:fail+=1
  print('CHECK ',shot,' ',ok,' ',moves,' ',hits,' travel ',(a.position.x-pos)*side)
 print('END failed=',fail);quit(fail)
