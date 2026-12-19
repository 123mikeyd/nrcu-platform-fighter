# Legends — Arcade playtest

## Browser keyboard layouts

Open Controls on the title screen or cycle with F4, including during play. The selection persists per browser origin and applies to Quick Duel and full matches. Classic is unchanged. PC uses WASD plus J attack, K special, L or Space jump. Arcade uses arrows plus Z attack, X special, C or Space jump; P2 moves to WASD, F/G, Enter. Both new layouts reserve P1 Up for aiming. Test via `res://tests/arcade_layout.gd` and check F4 during a browser match.

## Jump update

Human takeoff uses the first eligible simulation tick rather than a three-tick squat. Each of two rapid jump presses is tracked separately for 150 ms, with at most one takeoff per tick. Early release gives a short hop; jumping again during ascent carries remaining lift instead of slowing the fighter down. CPU timings and GGB's custom air jumps stay separate. Test `res://tests/arcade_jump.gd` with the same headless runner as the other arcade tests.

## Responsive controls update

Quick taps are held for one simulation step; a blocked human attack, special or jump gets a latest-command window of up to 7 ticks / 120 ms, whichever expires first. The original hit, landing and special locks still decide when the move may start. Focus loss and pause clear pending commands. Native mouse tracking, stable Ready targets, wider controls and offline portrait bounds avoid frame-dependent menu pointing and GPU texture readbacks. Regenerate bounds after changing art with `python tools/portrait_bounds.py .` from current_game (Pillow).

Run `res://tests/arcade_response.gd` and `res://tests/arcade_menu.gd` like the existing headless checks. For the latter use 1280x720. On Windows Chromium ANGLE D3D11, RTX 4090, 1152x648: Teknium vs CPU Doge Man, Hermes Weaver, rapid directional specials and 135 repeated left/right + attack/special inputs, victory screen and R rematch. A cold run had 6,118 sampled browser intervals after the opening countdown, median 8.3 ms, p95 8.5 ms, max 20.8 ms, no runtime GL links detected during the measured windows. Not a display latency measurement. Results lighting, rigs and Weaver dust are now prepared offscreen before the fight. Other stages, devices and fighters may differ.

## First-use combat update (previous build)

The loading cover now warms visible combat effects under the arena camera, including Teknium's grenade, detonation, laser, ink and afterimages, Doge Man's uppercut, punch and hit effects. Six frozen rigs are reused for trails. The web build turns off extra arena shadow lights' shadows and skips hidden debug label updates. Run `godot --headless --path ../../stage7 --script res://tests/arcade_specials.gd` alongside arcade_check.

Headless Windows Chromium, 1152x648, ANGLE D3D11 on RTX 4090. Teknium vs CPU Doge Man on Hermes Weaver; issue S+G twice and W+G, repeat, then G. rAF intervals, including the preceding idle period: matched first visits before/after worst 1741.2/57.6 ms, p95 8.5/8.5 ms. A separate run on the installed update reusing the old profile fetched 21,010,969 game bytes. Its worst frame was 54.1 ms while idle and no new GL program links were observed during those input windows. The earlier cold run still linked five programs during the first throw window. Cold effects preparation took 5.44 s, existing profile 2.14 s. These are individual runs, not guarantees. Other fighters, first KO and long sessions may still hitch. The original qualitative test notes below describe the previous base build.

Apply the source overlay to 123mikeyd/nrcu-platform-fighter at ceaea18c1f25c9c14c9a19d5e1df8fa515a6dbee, the v0.7 Lite release, **not main**. Keep the original game credits and asset restrictions. Nothing here grants an asset license. No production deployment is included.

## Rebuild from current_game

Use Git LFS for current_game/**, Godot 4.7.2 with matching Web templates, Python with NumPy and a new staging directory. The changed controls and bounds apply in the Godot source. The web-specific pack, offline loader, new launcher and Quick Duel are produced by the following release pipeline, not a plain editor export.

```sh
python tools/arcade_web.py ../../stage7
mkdir -p ../../export7 ../../Arcade
godot --headless --path ../../stage7 --import
godot --headless --path ../../stage7 --script res://tests/arcade_check.gd
godot --headless --path ../../stage7 --export-release 'Web Browser' "$PWD/../../export7/index.html"
python tools/pack_web.py ../../export7 ../../Arcade
python tools/finish_web.py ../../export7 ../../Arcade ../../Quick-Duel.html
cp web/Play.cmd web/serve.cjs ../../Arcade/
node ../../Arcade/serve.cjs
```

Open http://127.0.0.1:18791/. The cmd launcher looks for Hermes Desktop's Node or system Node. Quick-Duel.html works directly from disk. Windows shared keyboard: P1 WASD, Space, J/K or F/G; P2 arrows, Enter, comma/period or numpad 0/1/2. Pad: south attack, east special, west/north jump, RB taunt. Where available, parry H / slash / LB. Quick Duel is a separate one-arena, two-fighter sparring mode; its guard and charge system are not global changes to the full roster.

## Hosting

Serve the generated Arcade directory at a stable HTTPS origin. Do not let an SPA rewrite block requests. Serve `blocks/*` as opaque binary, not with `Content-Encoding: gzip`: the JS decoder handles internal gzip. Use immutable long caching only on block paths, revalidate sw.js and the shell. Publish blocks before HTML and worker; retain prior blocks while old clients may need them. No cross-origin headers or external runtime needed. Localhost is also supported. The service worker updates on navigation; close all game tabs and reopen to activate a waiting version. Game blocks are content-addressed independently of the UI. Cache Storage is best effort; site data clearing, eviction and private profiles can require another download. Cached starts still need CPU and RAM to reassemble the pack. Allow several GB of available memory.

## Evidence and limits

Chromium Linux, software WebGL: 363 unique blocks / 613,084,197 bytes; reload and offline boot each requested zero blocks. Evicted one 3,455,962-byte block: next launch requested only it. Independently reconstructed both staged export files byte for byte. Staging is lossy: 191 texture import settings adjusted, 169,451,520 coordinate values snapped to 1/1024 units, max observed component change 0.00048828125. Preserve original art and full precision sources outside staging. Playtested Teknium vs Doge Man on Hermes Weaver; keyboard, mapping and bounds probes passed. Other matchups, device controllers, physical phones, storage denial, rendering tradeoffs and Windows GPU frame pacing need playtesting. No claim of native or console performance.
