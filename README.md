<div align="center">

# ⚔️ NRCU Platform Fighter

## **A chaotic Smash-style party brawler starring the Nous Research Cinematic Universe.**

Big personalities. Weird powers. Ledges, lasers, guitar riffs, gummy bees and shadow guardians. Seven fighters available from the start in the reduced browser alpha.

<a href="https://legends.123mikeyd.com/?edition=v0.6.9.2-alpha-20261213">
  <img src="images/play_browser_button.svg" alt="Play now in your browser" width="900">
</a>

<a href="https://github.com/123mikeyd/nrcu-platform-fighter/releases/tag/v0.6.1">
  <img src="images/download_windows_button.svg" alt="Download the Windows tester build" width="680">
</a>

[📜 v0.6.9.2 browser notes](docs/patch-v0.6.9.2.md) · [Controls and kit guide](https://legends.123mikeyd.com/guide.html) · [📖 Meet the cast in the NRCU Vault](https://123mikeyd.github.io/Nous_Research_Cinematic_Universe/library/)

<sub>🚧 Unfinished public alpha / friend demo. Reduced browser edition: approximately 1.5 GB compressed download after Play; approximately 2.4 GB reconstructed engine/game payload. Desktop WebGL 2 recommended; physical-phone performance and memory acceptance are not certified.</sub>

</div>

---

## 🔥 What is this?

**NRCU Platform Fighter** is a playable alpha for Mike's Nous Research Cinematic Universe fighter: a fast, ridiculous, community-character brawler built in Godot.

Pick a fighter, fight friends or CPUs, and please report what breaks. This browser edition deliberately excludes Story and Bobo gameplay; previous full-content editions remain available separately.

---

## 🃏 The Roster

<div align="center">

<a href="ROSTER.md#-teknium--the-green-haired-master"><img src="images/roster/teknium.png" height="150" alt="Teknium"></a> <a href="ROSTER.md#-turbofit--the-quiet-riff"><img src="images/roster/turbofit.png" height="150" alt="TurboFit"></a> <a href="ROSTER.md#-doge-man--super-shiba"><img src="images/roster/doge_man.png" height="150" alt="Doge Man"></a> <a href="ROSTER.md#-ggb--the-gifted-gummy-bee"><img src="images/roster/ggb.png" height="150" alt="GGB"></a> <a href="ROSTER.md#-bobo--the-designer"><img src="images/roster/bobo.png" height="150" alt="Bobo"></a> <a href="ROSTER.md#-witcheer--the-luck-merchant"><img src="images/roster/witcheer.png" height="150" alt="Witcheer"></a> <a href="ROSTER.md#-mephisto--the-young-woman-and-her-shadow-guardian"><img src="images/roster/mephisto.png" height="150" alt="Mephisto"></a>

**Teknium · TurboFit · Doge Man · GGB · Don Piedro · Witcheer · Mephisto** are available immediately.<br>
**Bobo: Coming soon.** Flownium is deferred. The linked historical roster artwork is not the release availability list.

[Meet the fighters →](ROSTER.md)

</div>

---

## 🎮 Controls

<img src="images/controls.png" alt="Teknium's Dojo: how to play NRCU with an Xbox controller, keyboard, or phone" width="100%">

**P1:** WASD move/aim · Space jump · **F** basic · **G** special<br>
**P2:** Arrows · Enter jump · **K** basic · **L** special<br>
**Gamepad:** supported. Direction + attack changes your move. Esc pauses.

---

## 🕹️ Modes

- **Versus:** up to 4 fighters — friends, CPUs, teams, chaos.
- **Story:** Coming later (WIP); no Story payload in this reduced edition.
- **Historical modes:** Story/unlocks/Heavy Bag descriptions in older notes do not promise availability in this browser edition.

---

## 🕹️ v0.6.9.2 reduced browser alpha

The main Play button opens the separately hosted **reduced browser alpha** (`v0.6.9.2-alpha-20261213`): Witcheer's new Cane Boomerang, a fix for Don Piedro's Spirit Bomb animation, named moves in the Help screen and guide, fighter kit cards on the loading page, and a smaller download, on top of v0.6.9.1's moves and the same simplified stages. No spinning tackle, Story/Bobo gameplay or Flownium payload is included. Try 1v1 first. Local play only; no online multiplayer. First-use preparation and the decoded memory footprint remain substantial; lossless compression is not an FPS improvement.

The Windows button still downloads **v0.6.1**. The [previous full November 26 browser build](https://legends.123mikeyd.com/full-20261126/) is preserved separately. The [older GitHub Pages browser build](https://123mikeyd.github.io/nrcu-platform-fighter/) remains **Rain Street (November 9)**. The older version notes below describe their own editions, not the current reduced scope.

Deferred fighter changes are not included. When reporting a bug, include the edition, browser/device, mode, fighter and what happened. Physical-phone performance, physical gamepads and long sessions remain unverified.

## Previously in v0.6.2 — Legends, barks and Story movies

Updated Doge attacks and punch effects, Story movies and credits, TurboFit clap costume colors, and a lossless texture-payload reduction. The complete browser download is still about 911 MB before transport compression. **[Read the browser patch notes →](PATCH_NOTES_v0.6.2.md)**

That release updated the browser game; the Windows button above still downloads v0.6.1. Real-phone performance and long-session stability need tester feedback. No FPS improvement is claimed from the smaller download.

## Previously in v0.6.1 — Pick your color. Bring the chaos.

**TurboFit’s original look returns.** Four colors, corrected guitar grip, and the results-screen clap you know. Transparent costume portraits make the lineup clearer; the new two-step setup lets you choose your fighters first, then your stage.

- **Fresh fights:** Super Doge Punch, Witcheer’s cane basics and crouch, Bobo’s down-air, and current Mephisto ground/air routes.
- **Mind the gaps:** Hermes Weaver’s revised floor and repair cycle are ready for playtesting.
- **Browser first:** a smaller color-texture payload, with source art and portrait transparency preserved. The initial download is still large.

**[Read the v0.6.1 patch notes and move tips →](PATCH_NOTES_v0.6.1.md)**

> **Unfinished alpha, not a finished beta.** Desktop Windows/browser playbacks have been checked. Real-phone testing is deferred until after publication; physical gamepads, long sessions and a full natural Story clear remain unverified. Teknium’s down-air is provisional.

---

## 💥 Please break this

This is an alpha. If you fall through the floor, unlock somebody in a cursed way, get launched into orbit, or discover the funniest bug possible, tell Mike.

Useful reports:
- what mode you were in
- who you were playing
- browser or Windows build
- what happened right before it broke

---

## 🛠️ Code / build notes

The `current_game/` source now targets **v0.6.9.3**. To see the six new skippable introductions, choose Local Match with a human Teknium in P1, any other fighter in P2, P3 and P4 empty, teams off, and Fortress. Press Enter or Esc to skip. These matches open at closer spacing with a detailed Fortress backdrop. Source updates and browser deployments are separate; the hosted `build.json` identifies its exact source commit and package hash. Original artwork/full local projects are not replaced by the reduced browser export. The configured source contracts and rendered Don contact matrix are in `tools/release_v06_runner.py` and `tools/don_rko_matrix.py`. Historical build notes remain in:

- [TESTING.md](TESTING.md)
- [WEB_BUILD.md](WEB_BUILD.md)

---

## 🙏 Credits

- **Mike (123mikeyd):** creator — game, animation, chaos
- **[Arts Bro](https://github.com/realartsbro):** VS portrait art and frontend portrait/layout work
- **Quarker:** state-coordinator work
- **Hermes Agent:** built alongside Mike

<sub>Made with Godot. No blanket asset license is granted — please do not reuse the character art separately.</sub>
