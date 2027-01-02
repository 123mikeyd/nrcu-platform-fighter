extends SceneTree
# Run with a graphics driver. A flat field isolates the signature from the scene and the tint.
const FX = preload("res://scripts/final_blow.gd")
func _initialize() -> void: call_deferred("run")
func run() -> void:
    var rect := TextureRect.new()
    var flat := Image.create(480,270,false,Image.FORMAT_RGB8)
    flat.fill(Color(0.45,0.45,0.45))
    rect.texture = ImageTexture.create_from_image(flat)
    rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var mat := ShaderMaterial.new()
    mat.shader=preload("res://scripts/final_blow.gdshader")
    mat.set_shader_parameter("age",0.18)
    mat.set_shader_parameter("accent",Color(0.9,0.6,0.2))
    rect.material=mat
    root.add_child(rect)
    var images := {}
    var failures := 0
    var modes := [0]
    for id in FX.STYLES: modes.append(FX.STYLES[id][0])
    for mode in modes:
        mat.set_shader_parameter("motif",mode)
        await RenderingServer.frame_post_draw
        var img := root.get_texture().get_image()
        img.resize(160,90,Image.INTERPOLATE_BILINEAR)
        var fingerprint := hash(img.get_data())
        if images.has(fingerprint):
            print("FAIL identical render: ",mode," and ",images[fingerprint]);failures+=1
        images[fingerprint]=mode
    print("SIGNATURE_RENDER modes=",modes.size()," distinct=",images.size()," failures=",failures)
    quit(int(failures > 0))
