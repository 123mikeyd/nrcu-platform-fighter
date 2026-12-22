extends RefCounted
const THROW = preload("res://assets/match_cues/cane_throw.wav")
const CATCH = preload("res://assets/match_cues/cane_catch.wav")
const HIT = preload("res://assets/match_cues/cane_hit.wav")
const COUNTER = preload("res://assets/match_cues/doge_counter.wav")

# Attach to the fighter, not the short-lived projectile, so catches ring out.
static func play(owner_node: Node, stream: AudioStream, db: float) -> void:
    var player := AudioStreamPlayer.new()
    player.stream = stream
    player.bus = &"SFX"
    player.volume_db = db
    owner_node.add_child(player)
    player.finished.connect(player.queue_free)
    player.play()
