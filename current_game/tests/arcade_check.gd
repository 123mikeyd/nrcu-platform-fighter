extends SceneTree

const Bounds = preload("res://scripts/stage_bounds.gd")
const Controls = preload("res://scripts/arcade_input.gd")

func _initialize() -> void:
    Bounds.reset()
    for point in [Vector3(16.5, 0, 0), Vector3(-17, 0, 0), Vector3(0, -9, 0), Vector3(0, 16, 0)]:
        assert(not Bounds.out(point))
    for point in [Vector3(24.1, 0, 0), Vector3(-24.1, 0, 0), Vector3(0, -13.1, 0), Vector3(0, 20.1, 0)]:
        assert(Bounds.out(point))
    for player in [1,2]:
        var table := Controls.P1 if player == 1 else Controls.P2
        for code in table:
            var key := InputEventKey.new()
            key.keycode = code
            key.pressed = true
            assert(Controls.action(key, player, -1) == table[code])
            assert(Controls.action(key, 3-player, -1) == "")
            Input.parse_input_event(key)
            Input.flush_buffered_events()
            var result := {}
            Controls.sample(result, player, -1)
            assert(result.get(table[code],false))
            var release := key.duplicate() as InputEventKey
            release.pressed = false
            Input.parse_input_event(release)
            Input.flush_buffered_events()
    for code in Controls.PAD:
        var button := InputEventJoypadButton.new()
        button.device = 0
        button.button_index = code
        assert(Controls.action(button,1,0)==Controls.PAD[code])
        assert(Controls.action(button,2,1)=="")
    print("PASS: expanded ring, KO lines, keyboard input, controller mapping and player isolation")
    quit()
