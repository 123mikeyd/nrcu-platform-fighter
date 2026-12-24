# Run with --fixed-fps 60. Set LEFT=1 to mirror slots and controls.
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
    for shot in ['f','combo','rf','df','dash','interrupt','uf','miss']:
        var gap=5.0 if shot=='miss' else 1.3
        if shot=='dash':gap+=1.58
        b.set_physics_process(true)
        a.reset_fighter(Vector3(-gap*.5*side,.04,0));b.reset_fighter(Vector3(gap*.5*side,.04,0));a.facing=side;b.facing=-side
        for i in 70:await physics_frame
        a.velocity=Vector3.ZERO;b.velocity=Vector3.ZERO;a.position.x=-gap*.5*side;b.position.x=gap*.5*side
        for i in 6:await physics_frame
        if shot=='dash':
            key(codes[1], true)
            for i in 17:await physics_frame
            if a.velocity.x*side < 4.0:failures+=1
        var hits=[];var damage=0.
        var evs=[[0,4,3]]
        if shot in ['rf','interrupt','miss','dash']:evs.push_front([0,1,3])
        if shot=='uf':evs.push_front([0,2,3])
        if shot=='df':evs.push_front([0,3,3])
        if shot=='combo':evs=[[0,4,3],[13,4,3],[30,4,3]]
        if not a.is_grounded():failures+=1
        for i in 118:
            for e in evs:
                if i==e[0] or i==e[0]+e[2]:key(codes[e[1]],i==e[0])
            await physics_frame
            if shot=='interrupt' and i==5:
                if a.last_move!='GUITAR SWING':failures+=1
                a.receive_hit_from(4,Vector3(-side,.3,0),2,b)
            if i==4 and shot in ['rf','uf','df','dash']:
                var name_by_shot={'rf':'GUITAR SWING','uf':'GUITAR SWING','df':'GOALKEEPER KICK','dash':'PIT CHECK'}
                if a.last_move!=name_by_shot[shot]:failures+=1
            if b.damage_percent!=damage:
                if shot in ['rf','uf','df'] and i!=(26 if shot=='df' else 19):failures+=1   # guitar swing lands f19 (windup 0.32)
                damage=b.damage_percent
                hits.append(damage)
        var expected={'f':[3.0],'combo':[3.0,7.0,14.0],'rf':[14.0],'df':[14.0],'dash':[10.0],'uf':[14.0],'interrupt':[],'miss':[]}
        print(shot,' cumulative damage ',hits)
        if hits!=expected[shot] or a.turbo_stage.move!='' or a.get_node('VisualRoot/TurboFitVisual').guitar_moves.guitar.visible:failures+=1
    print('STAGE_COMPLETE failures=',failures);quit(int(failures>0))
