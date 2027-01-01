extends Node3D
# What a taunt asks of a fighter, for a body that only stands on a select card (flownium/results.gd does the same for
# its poser). posed_taunt.gd reads these fields when it plays a "whole" taunt.
var character_id := ""
var player_index := 1
var facing := 1.0
var crouch_pose = null
var _visual_root: Node3D
