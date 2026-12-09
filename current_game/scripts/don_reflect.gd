extends Node


var actor
var active: bool:
    get:return actor.doge_counter!=null and actor.doge_counter.phase!="idle"
func _ready():
    actor=get_parent()
    actor.doge_counter=preload("res://scripts/don_counter.gd").new()
    actor.doge_counter.name="DonCounter"
    actor.add_child(actor.doge_counter)
func eligible()->bool:
    return actor.doge_counter.eligible()
func start():
    actor.doge_counter.start()
func cancel():
    if actor.doge_counter:actor.doge_counter.cancel()
func guard():
    if active and not eligible():cancel()
func before_move():
    if active:
        actor.velocity.x=0
        actor.facing=actor.doge_counter.locked_facing
func tick():
    guard()
