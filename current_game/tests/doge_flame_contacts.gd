extends "doge_flame_isolated.gd"

func run():
 var recipient=OS.get_environment('RECIPIENT')
 if recipient.is_empty():recipient='teknium'
 var lane=OS.get_environment('LANE')
 var a=load('res://scenes/main.tscn').instantiate();root.add_child(a);await process_frame
 var slots=load('res://scripts/match_config.gd').default_slots()
 slots[0].character='doge_man';slots[1].character=recipient;slots[1].kind='human';slots[2].kind='empty';slots[3].kind='empty'
 a.start_match(slots,false);await frames(240)
 var d=a.fighters[0];var v=a.fighters[1];var k=d.doge_flame
 if lane=='2':d.player_index=2;v.player_index=1
 check(d.character_id=='doge_man' and v.character_id==recipient,'actor identity')
 var rows=[]
 for face in [1,-1]:
  for mode in ['near','far','held','interrupt']:
   k.cancel();v.reset_fighter(Vector3(7,0,0),true);d.reset_fighter(Vector3(-1.8*face,0,0),true);await frames(4);v.reset_fighter(Vector3(1.8*face,0,0),true);await frames(30)
   var side=KEY_D if face>0 else KEY_A
   if mode!='far':key(side,true);await frames(50);key(side,false);await frames(5)
   else:v.reset_fighter(Vector3(6*face,0,0),true);await frames(5)
   d.facing=face;v.facing=-face;await frames(3);k.trial_events.clear()
   var before=v.damage_percent
   key(KEY_W,true);key(KEY_G,true);await frames(1)
   if mode!='held':key(KEY_G,false);key(KEY_W,false)
   var injected=false
   for tick in 210:
    await frames(1)
    if mode=='interrupt' and k.active and k.elapsed>.4 and not injected:
     injected=true;load('res://scripts/body_hurtboxes.gd').deliver(d,1,Vector3(face,1,0),1,{'position':d.global_position},v)
   key(KEY_G,false);key(KEY_W,false);await frames(3)
   var x=d.position.x;key(KEY_A if face>0 else KEY_D,true);await frames(30);key(KEY_A if face>0 else KEY_D,false)
   var damage=v.damage_percent-before
   check(damage==0 if mode=='far' else (damage==7 if mode in ['near','held'] else damage<=7),'uppercut contact '+recipient+' '+mode+' '+str(face)+' damage='+str(damage))
   check(not k.active and abs(d.position.x-x)>.1,'finite move / control return')
   if mode=='interrupt':check(injected,'interruption injected')
   rows.append({'recipient':recipient,'mode':mode,'face':face,'lane':d.player_index,'damage':damage,'events':k.trial_events.duplicate(true)})
 print('FLAME_CONTACT_ROWS ',JSON.stringify(rows))
 a.queue_free();await frames(3)
 if failures==0:print('DOGE_FLAME_CONTACT_COMPLETE')
 quit(1 if failures else 0)
func key(code,down):
 if OS.get_environment('LANE')=='2':code={KEY_A:KEY_LEFT,KEY_D:KEY_RIGHT,KEY_W:KEY_UP,KEY_G:KEY_L}.get(code,code)
 super.key(code,down)
