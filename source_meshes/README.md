# Source meshes (not in the game yet)

Raw low-poly character meshes for fighters that are planned but not built. Nothing here is loaded by the game:
the folder sits outside `current_game`, and the empty `.gdignore` keeps Godot from importing it.

Each folder is one Meshy export, unchanged apart from the file names: `model.fbx` (one mesh, T or A pose, **not rigged**,
textures also embedded), `albedo.png`, `normal.png`, `metallic.png`, `roughness.png` and, for some, `emission.png`
(all 4096 px). Added 2026-12-31 from `Meshy_models_2026`.

| Folder | Character | Who | Vertices | Triangles | Files |
|---|---|---|---|---|---|
| `fatcat` | FatCat | real name Kxee; from another dimension; a portal hopper | 2,614 | 5,224 | albedo.png, metallic.png, model.fbx, normal.png, roughness.png |
| `isneezekittens` | I Sneeze Kittens | the owner in the red jumpsuit (without his dog Moxie) | 3,078 | 6,140 | albedo.png, emission.png, metallic.png, model.fbx, normal.png, roughness.png |
| `roger` | Roger | the red-haired boxer | 2,873 | 5,742 | albedo.png, metallic.png, model.fbx, normal.png, roughness.png |
| `salt555` | salt555 | the penguin with headphones | 3,090 | 6,192 | albedo.png, metallic.png, model.fbx, normal.png, roughness.png |
| `shawncleta` | shawncleta | the blue checked mushroom robot | 2,972 | 5,948 | albedo.png, metallic.png, model.fbx, normal.png, roughness.png |
| `tdamre` | tdamre | the masked person; will play TunaCookie's kit on this body | 3,094 | 6,210 | albedo.png, metallic.png, model.fbx, normal.png, roughness.png |
| `tu_madre` | Tu Madre | a store clerk | 2,974 | 5,948 | albedo.png, metallic.png, model.fbx, normal.png, roughness.png |

To put one in the game: rig it to the standard 22-bone skeleton with `current_game/tools/newcomers/rig_fighter.py`
(see `current_game/tools/newcomers/README.md`), which writes `current_game/newcomers/<id>/<id>.glb`, then build its kit.

The rigged bodies of TunaCookie, User123321, SudoNightwing and Emo are already in `current_game/newcomers/<id>/`;
they appear on the select screen once each has a `fighter.gd`.
