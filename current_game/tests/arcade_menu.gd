extends SceneTree
func _initialize():
    run.call_deferred()

func tap(btn: Control):
    var at := btn.get_global_rect().get_center()
    for down in [true,false]:
        var e := InputEventMouseButton.new()
        e.position = at
        e.global_position = at
        e.button_index = MOUSE_BUTTON_LEFT
        e.pressed = down
        root.push_input(e,true)

func run():
    var setup = load("res://scripts/match_setup.gd").new()
    root.add_child(setup)
    await process_frame
    await process_frame
    var count = setup.confirmations
    for id in setup.ORDER:
        var btn = setup.tiles[id]
        if btn.disabled:continue
        tap(btn)
        assert(setup.rows[0].character.get_selected_metadata()==id, id)
    print("Confirmed picks: ",setup.confirmations-count)
    tap(setup.cards[1].tab)
    assert(setup.active_slot==1)
    tap(setup.t_cards[1].kind)
    assert(setup.rows[1].kind.selected==0)
    tap(setup.t_cards[1].kind)
    assert(setup.rows[1].kind.selected==1)
    tap(setup.go)
    assert(setup.stage_page.visible)
    for i in setup.stage_cards.size():
        tap(setup.stage_cards[i])
        assert(setup.level.selected==i)
    print("PASS: player card, CPU toggle, Ready, stage picks: ",setup.stage_cards.size())
    setup.queue_free()
    await process_frame
    quit()
