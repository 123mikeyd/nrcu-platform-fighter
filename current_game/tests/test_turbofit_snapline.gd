# Default arena, --fixed-fps 60. LEFT=1 mirrors the stage edge and player slot.
extends SceneTree
func _initialize():call_deferred('run')
func key(k,down):
	var e=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=down
	Input.parse_input_event(e);Input.flush_buffered_events()
func run():
	var game=load('res://scenes/main.tscn').instantiate();root.add_child(game)
	var id='turbofit';var flip=OS.get_environment('LEFT')=='1';var side=-1 if flip else 1
	var slots=load('res://scripts/match_config.gd').default_slots();slots[0].kind='human';slots[1].kind='human';slots[2].kind='empty';slots[3].kind='empty'
	var p=1 if flip else 0;slots[p].character=id;slots[1-p].character='teknium'
	game.start_match(slots,false);game._cancel_ready()
	var a=game.player_two if flip else game.player_one;var b=game.player_one if flip else game.player_two
	a.controls_enabled=true;b.controls_enabled=true
	for i in 90:await physics_frame
	print('ID ',a.character_id,' ',a.costume_id,' vs ',b.character_id,' ',a.controls_enabled)
	if a.character_id!=id or b.character_id!='teknium' or not a.controls_enabled:quit(1);return
	var codes=[0,KEY_LEFT,KEY_UP,KEY_DOWN,KEY_K,KEY_L,KEY_ENTER] if flip else [0,KEY_D,KEY_W,KEY_S,KEY_F,KEY_G,KEY_SPACE]
	var failures=0
	var line=a.turbofit_snapline
	var edge=0.0
	for k in range(10,310):
		var x=k*.1*side
		var ray=PhysicsRayQueryParameters3D.create(Vector3(x,.3,0),Vector3(x,-.5,0),1)
		if a.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():break
		edge=x
	print('EDGE ',edge)
	if abs(edge)<4:quit(2);return
	var shots='ground,vertical,angle,save,held,cancel'
	for shot in shots.split(','):
		var off=shot in ['save','held'];var ground=shot=='ground';var steer=shot in ['save','angle','held']
		a.reset_fighter(Vector3(0,.03,0));b.reset_fighter(Vector3(-7*side,.03,0))
		for i in 70:await physics_frame
		if not ground:
			a.position=Vector3(edge+2.5*side if off else 0,-2.6 if off else 2,0)
			a.velocity=Vector3(0,-10,0)
			await physics_frame
		a.facing=side
		var origin=a.position;var low=0.;var top=0.;var shift=0.;var start=line.starts;var launch=-1;var finish=-1;var land=-1;var spent=false;var gaps=0;var prev=-1
		var toward=KEY_RIGHT if flip else KEY_A
		for i in 148:
			if i==0 or i==3:
				key(codes[2],i==0);key(codes[5],i==0)
			if shot=='held' and i in [0,58]:key(toward,i==0)
			if steer and shot!='held' and i in [5,25]:key(toward,i==5)
			if shot=='cancel' and i==8:a.receive_hit_from(3,Vector3(-side,.4,0),2,b)
			await physics_frame
			if line.active() and line.phase=='reel' and launch==-1:launch=i
			if not line.active() and finish==-1 and line.starts>start:
				finish=i;spent=a.recovery_spent
				shift=(a.position.x-origin.x)*side
				if shot!='cancel' and not a.is_grounded() and line.start():failures+=1
			if finish<0:low=minf(low,a.position.y-origin.y)
			top=maxf(top,a.position.y-origin.y)
			if finish>=0 and a.is_grounded() and land==-1:land=i
			var now=Engine.get_physics_frames()
			if prev!=-1 and now!=prev+1:gaps+=1
			prev=now
			if land>0 and i>land+10:break
		var ok=line.starts==start+1 and finish>=0 and not line.guitar.visible and not line.barb.visible and gaps==0
		if shot=='cancel':ok=ok and launch==-1 and finish<13
		else:ok=ok and spent and launch>=0 and launch<36 and top>=3.95 and low>-.35 and land>0 and absf(a.position.x)<=absf(edge) and not a.recovery_spent and (shift< -2.7 if steer else absf(shift)<.15)
		print('TEST ',shot,' ',ok,' start ',origin,' launch ',launch,' finish ',finish,' lost ',low,' height ',top,' shift ',shift,' spent ',spent,' land ',land,' gaps ',gaps)
		if not ok:failures+=1
	print('SNAP_DONE ',failures);quit(int(failures>0))
