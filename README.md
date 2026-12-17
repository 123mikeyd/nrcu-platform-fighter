<div align="center">

# The Legends of Nous Research

**A local platform fighter set in the Nous Research Cinematic Universe.** Pick a fighter, build damage, and knock your opponent offstage. The fighters and arenas are 3D; the fight stays on a 2D plane.

<a href="https://legends.123mikeyd.com/"><img src="images/play_browser_button.svg" width="900" alt="Play the live browser alpha"></a>

**Live now: v0.6.9.3 Alpha** · 7 playable fighters · Desktop browser with WebGL 2 recommended

<a href="https://github.com/123mikeyd/nrcu-platform-fighter/releases/tag/v0.6.1"><img src="images/download_windows_button.svg" width="680" alt="Download the separate Windows v0.6.1 tester"></a>

[Live move guide](https://legends.123mikeyd.com/guide.html) · [Legacy full browser game](https://legends.123mikeyd.com/full-20261126/) · [Meet the cast](https://123mikeyd.github.io/Nous_Research_Cinematic_Universe/library/)

</div>

## Which version am I playing?

| Edition | What you get |
| --- | --- |
| **[Play now: browser alpha](https://legends.123mikeyd.com/)** | Seven fighters, local Versus, and six skippable Teknium match intros. About **1.54 GB** transferred; the loader can show about **2.41 GB** because it counts the reconstructed game and engine. |
| **[v0.7 Lite: release branch](https://github.com/123mikeyd/nrcu-platform-fighter/tree/release/rc02-gameplay-intros/current_game)** | Eight fighters, six arenas, updated character select and the same six intros. The tested release candidate downloads about **1.11 GB**. This is a **source link**, not a hosted game; the Play button above still opens the live alpha. |
| **[Windows tester](https://github.com/123mikeyd/nrcu-platform-fighter/releases/tag/v0.6.1)** | The separate **v0.6.1** PC download, not a Windows port of Lite. |

## Start a match

1. Click **Play in your browser**, then **Play Now** on the launcher. Keep the tab open while it downloads. The fighter cards on this screen are a **move guide**, not character select.
2. In the game, choose **Local Match**. Pick fighters and costumes, set the other slots to human, CPU, or empty, then choose an arena. Start with one opponent if this is your first match.
3. Try a basic attack standing still, then hold a direction and attack again. Specials and aerial attacks have their own directional moves. Local Versus supports up to four slots and team matches; there is no online multiplayer or playable Story mode in these browser alphas.

### Fighters and arenas

The live seven are **Teknium, Doge Man, GGB, Sovthpaw (TurboFit), Don Piedro, Witcheer, and Mephisto**. Lite adds **Flownium** as the eighth fighter. His four looks share one kit: Flownium, Armoured Suit, Jacket + Gauntlet, and Bobo. Bobo is not a ninth slot.

Lite’s six arenas are **Fortress, Toy Room, Hermes Weaver, Rain Street, Music Hall, and Flower Meadow**. To see a match intro, choose **Fortress**, put human **Teknium in P1** against one of the other six original fighters in P2, leave P3/P4 empty, and turn teams off. **Enter or Esc** skips straight to the fight.

### Controls

| Action | Player 1 | Player 2 |
| --- | --- | --- |
| Move / aim | WASD | Arrow keys |
| Jump | Space | Enter |
| Basic attack | F | K |
| Special | G | L |

On a gamepad, use **X** for basic and **B** for special. **Esc** pauses during combat. For individual moves, use the in-game Help or the [live browser move guide](https://legends.123mikeyd.com/guide.html); the hosted guide describes the live edition, not every Lite change.

## Playtesting and source

[Report a playtest issue](https://github.com/123mikeyd/nrcu-platform-fighter/issues/new/choose). Include the edition, browser/device, fighter, opponent, arena, and the input that triggered the problem. Desktop browser matches have been tested; physical-phone performance and long-session stability are not certified. A smaller download does not guarantee a higher frame rate.

- [Current game source](current_game/) · [Testing](TESTING.md) · [Web build notes](WEB_BUILD.md)
- [Live build identity](https://legends.123mikeyd.com/build.json) · [Past releases](https://github.com/123mikeyd/nrcu-platform-fighter/releases)

## Credits

**Mike (123mikeyd)** — creator, game and animation. **[Arts Bro](https://github.com/realartsbro)** — VS portraits and frontend portrait/layout work. **Quarker** — state coordination. Built with **Godot** and **Hermes Agent**.

No blanket asset license is granted; please don’t reuse the character art separately.
