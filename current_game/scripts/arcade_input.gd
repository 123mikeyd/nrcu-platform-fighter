extends RefCounted

# One binding table for quick taps, held inputs, and the input monitor.
const P1 := {KEY_A:"left", KEY_D:"right", KEY_W:"up", KEY_S:"down", KEY_SPACE:"jump", KEY_J:"attack", KEY_K:"special", KEY_F:"attack", KEY_G:"special"}
const P2 := {KEY_LEFT:"left", KEY_RIGHT:"right", KEY_UP:"up", KEY_DOWN:"down", KEY_ENTER:"jump", KEY_COMMA:"attack", KEY_PERIOD:"special", KEY_KP_1:"attack", KEY_KP_2:"special", KEY_KP_0:"jump"}
const PAD := {JOY_BUTTON_A:"attack", JOY_BUTTON_B:"special", JOY_BUTTON_X:"jump", JOY_BUTTON_Y:"jump", JOY_BUTTON_DPAD_LEFT:"left", JOY_BUTTON_DPAD_RIGHT:"right", JOY_BUTTON_DPAD_UP:"up", JOY_BUTTON_DPAD_DOWN:"down"}

const PC := {KEY_A:"left",KEY_D:"right",KEY_W:"up",KEY_S:"down",KEY_J:"attack",KEY_K:"special",KEY_L:"jump",KEY_SPACE:"jump"}
const ARROWS := {KEY_LEFT:"left",KEY_RIGHT:"right",KEY_UP:"up",KEY_DOWN:"down",KEY_Z:"attack",KEY_X:"special",KEY_C:"jump",KEY_SPACE:"jump"}
const PARTNER := {KEY_A:"left",KEY_D:"right",KEY_W:"up",KEY_S:"down",KEY_F:"attack",KEY_G:"special",KEY_ENTER:"jump",KEY_KP_0:"jump",KEY_KP_1:"attack",KEY_KP_2:"special"}
static var preset := 0

static func table(player: int) -> Dictionary:
    if player == 2: return PARTNER if preset == 2 else P2
    return [P1, PC, ARROWS][preset]

static func action(event: InputEvent, player: int, device: int) -> String:
    if device >= 0:
        if event is InputEventJoypadButton and event.device == device:
            return PAD.get(event.button_index, "")
    elif event is InputEventKey and player in [1, 2]:
        return table(player).get(event.keycode, "")
    return ""

static func sample(result: Dictionary, player: int, device: int) -> void:
    if device >= 0:
        var x := Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
        var y := Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
        result.left = x < -0.23
        result.right = x > 0.23
        result.up = y < -0.4
        result.down = y > 0.4
        for key in PAD:
            if Input.is_joy_button_pressed(device, key): result[PAD[key]] = true
    elif player in [1, 2]:
        var keys := table(player)
        for key in keys:
            if Input.is_key_pressed(key): result[keys[key]] = true
