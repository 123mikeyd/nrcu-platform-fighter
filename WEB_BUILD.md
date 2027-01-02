# Browser build

**Live:** [v0.8](https://legends.123mikeyd.com/v0.8/) · [patch notes](docs/patch-v0.8.md) · [build identity](https://legends.123mikeyd.com/v0.8/build.json)

The game is the Godot project in [`current_game`](current_game). The page downloads the full game (see `download_bytes` in the build identity) after you click **Play full game** and keeps it in the browser's storage, so later visits only fetch what changed.

## Build it

You need Git LFS, Godot 4.7.2 with its Web export templates, and Python with NumPy. From `current_game`:

```sh
python tools/arcade_web.py ../../stage
mkdir -p ../../export ../../Arcade
godot --headless --path ../../stage --import
godot --headless --path ../../stage --export-release "Web Browser" "$PWD/../../export/index.html"
python tools/pack_web.py ../../export ../../Arcade
python tools/finish_web.py ../../export ../../Arcade ../../Quick-Duel.html
cp web/Play.cmd web/serve.cjs ../../Arcade/
node ../../Arcade/serve.cjs
```

Use a new, empty `stage` folder each time, or old scripts end up in the export. The staging step shrinks large textures and rounds animation positions for the web copy only; it never changes the source art.

## Host it

Serve the `Arcade` folder over HTTPS. Send `blocks/*` as plain binary, without `Content-Encoding`, and cache it forever: the names are content hashes. Revalidate `index.html` and `sw.js`. More detail is in [ARCADE.md](current_game/ARCADE.md).

## Not tested

Phones, slower computers, Firefox, Safari and long sessions.
