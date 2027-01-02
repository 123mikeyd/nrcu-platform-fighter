# Newcomer rigs

Build each `<id>.json` with the tool listed here. Other versions silently ignore some of its rules and give a worse rig.
Arguments: `blender -b --factory-startup -P <tool> -- <id>.json <source folder> <out.glb>`

| id | source folder | tool |
|---|---|---|
| adolan | adolan | variants/adolan_coffeeblender_rig_fighter.py |
| arts_bro | artsbro_apose | variants/arts_bro_robe_rig_fighter.py |
| coffeeblender | coffeeblender | variants/coffeeblender_rig_fighter.py |
| cthulhu | cthulhu | variants/cthulhu_rig_fighter.py |
| emo | emo | variants/emo_rig_fighter.py |
| gille | gille | rig_fighter.py |
| glitchwave | glitchwave_apose | variants/glitchwave_rig_fighter.py |
| gottz | gottz_apose | variants/gottz_rig_fighter.py |
| nous_girl | nous_girl | rig_fighter.py |
| nous_girl_hermes (her costume 05) | nous_girl_hermes | variants/nous_girl_hermes_rig.py, with newcomers/nous_girl/nous_girl.glb as the third argument: the skeleton is copied from it |
| realtimeuk | realtimeuk_apose | variants/realtimeuk_rig_fighter.py |
| sahil | sahil_apose | variants/sahil_rig_fighter.py |
| sidbin | sidbin_apose | variants/sidbin_rig_fighter.py |
| sudonightwing | sudonightwing_apose | variants/sudonightwing_rig_fighter.py |
| tinuviel | tinuviel_apose | variants/tinuviel_rig_fighter.py |
| tunacookie | tunacookie_apose | rig_fighter.py |
| user123321 | user123321_apose | variants/user123321_rig_fighter.py |
| doge_v2 | dogeman | variants/doge_don_rig_fighter.py |
| don_v2 | don_piedro | variants/doge_don_rig_fighter.py |
| fleety costume 05 (`fleet/fleety_05.glb`) | fleety_anime | variants/fleety_costume_on_fleety.py, arguments `-- <fleet/fleety.glb> <source folder> <out.glb>` (no JSON: the mesh is fitted onto Fleety's own armature); select picture: variants/fleety_costume_render_select.py |
