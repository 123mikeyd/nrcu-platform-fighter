extends SceneTree
# Run in real time with the dummy audio driver. Optional -- <output folder> saves the SFX bus.
const FX = preload("res://scripts/final_blow.gd")
func _initialize() -> void: call_deferred("run")
func run() -> void:
    await process_frame
    var bus := AudioServer.get_bus_index("SFX")
    if bus < 0:
        print("FAIL no SFX bus"); quit(1); return
    var tap := AudioEffectRecord.new()
    tap.format = AudioStreamWAV.FORMAT_16_BITS
    var slot := AudioServer.get_bus_effect_count(bus)
    AudioServer.add_bus_effect(bus, tap)
    var heard := {}
    var failures := 0
    var args := OS.get_cmdline_user_args()
    for id in FX.STYLES:
        var take := FX.new()
        root.add_child(take)
        take.set_process(false); take.set_physics_process(false)
        take.owner_id = id
        tap.set_recording_active(true)
        await create_timer(.06).timeout
        take.play_impact()
        await create_timer(.97).timeout
        tap.set_recording_active(false)
        var sample := tap.get_recording()
        var peak := 0
        var pcm := sample.data
        for i in range(0,pcm.size(),4): peak = maxi(peak,absi(pcm.decode_s16(i)))
        var ok := peak > 1024 and peak < 32767 and not heard.has(hash(pcm))
        if not ok: failures+=1
        heard[hash(pcm)]=id
        print("PASS " if ok else "FAIL ",id," peak=",peak)
        if args.size(): sample.save_to_wav(args[0].path_join(id+".wav"))
        take.queue_free()
        await process_frame
    AudioServer.remove_bus_effect(bus,slot)
    print("IMPACT_AUDIO count=",heard.size()," failures=",failures)
    await create_timer(.2).timeout
    quit(int(failures>0))
