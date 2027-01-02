# Newcomer checklist

Every new fighter must pass all of this before Mike sees it. Each item comes from something Mike
caught on Nous Girl, so nobody should need telling twice. Status: **approved by Mike, with his
changes to 15 and 18.** Items 23 to 26 are his critiques of RealtimeUK (12-31). Items 27 to 29 (being hit, being launched, the
mid-air jump) were added at his request on 12-31. New critiques from Mike get added here.

Run commands from `current_game/` with `godot --path .` (add `--headless --fixed-fps 60` for tests).

## A. The body

1. **Knees bend forward, always.** No knee folds backwards at any moment of any move, including
   the way down from a high kick.
2. **Elbows bend at the crook.** No forearm folds off sideways.
3. **Nothing passes through clothing.** Legs stay inside or outside skirts, coats, robes and capes
   as they would in life; thighs stay out of shirts; arms stay out of capes. Loose cloth moves like
   cloth: it is pushed by the limbs, swings and settles. It is not glued to a bone.
4. **Nothing goes through the floor.** Feet, knees, hands, hems and cape tips stay above it, in
   every move and in the crouch.
5. **No specks.** No skin, armour or lining shows through cloth in small flecks from any angle.
6. **Smooth shading.** No blocky squares of light and shadow on face, hair or clothes in match
   lighting, on either facing.

## B. Whatever shows when clothing lifts

7. **Anything a move can reveal is designed.** Under a skirt, coat, robe or cape there is never
   bare skin, a hollow model, gaps, filler or underwear. Cover it with something that belongs to
   the character, hidden in the normal standing view. What it is changes the character, so
   **propose it to Mike first**; do not invent it silently.

## C. The things that make the character recognisable

8. **Name every piece.** Before posing, list each separate part of the model (hat, band, strap,
   prop, hair piece) and what it is meant to be. Anything that reads as two things, or as the wrong
   thing, is fixed or raised with Mike.
9. **The signature item reads clearly at match distance** and matches Mike's reference art where
   there is any (Nous Girl: one white headband with a shine, quiet dark ear cups).
10. **The signature item joins in.** It reacts to the fighter's own mechanic (Nous Girl: the shine
    crosses her headband on each beat, with her ring and hip lights).
11. **A habit, not just a stance.** The fighter has one held gesture that is theirs in idle and
    while moving (Nous Girl: a hand on her headphones). It goes on the arm nearest the camera, and
    is released only when a move needs that hand.

## D. Movement

12. **A real run.** Long strides with time in the air, arms that pump, hips and shoulders that
    turn. No shuffling on tiny fast steps. The double-tap sprint leans further and strides longer.
13. **A real crouch.** The body drops clearly, the head lowers, and it is the fighter's own pose.
    The fighter stays low after a crouch attack while down is held. No popping up between attacks.
14. **Report what the crouch ducks.** Test G, F and side+F from every fighter against the crouch
    and list what now misses. That is a balance change and Mike decides on it.

## D2. Being hit, and the second jump

27. **A flinch on every hit.** A light hit visibly moves the body: head and chest snap away from the
    blow. It is the fighter's own `poses.hurt`, not Quark's unchanged.
28. **A tumble when launched.** A hit strong enough to launch turns the body over in the air. Holding
    the hurt pose upright for the whole flight is a fail. The tumble must not look like one of the
    fighter's own attacks (Gottz's Cannonball is already a tucked somersault), nothing may pass
    through clothing while it turns (item 3), and the fighter opens out before control returns.
    The shared base has no tumble yet: one was pitched to Mike on 12-31. Until it is built every
    newcomer fails this item, and the report says so.
29. **A mid-air jump of its own.** The second jump is visibly different from the first: the body
    does something at the moment of the jump (a kick-off, a flip, a flap). Replaying the first
    jump's rise pose over the cushion effect is a fail.

## E. The moves

15. **Aim for every move to say who they are**, crouch attacks included. That is the goal for
    every fighter. A plain kick or punch that another fighter could share is allowed only where
    nothing distinctive works for that body. Specials and the signature mechanic are always the
    fighter's own. List every plain move in the report.
16. **One signature mechanic** with rules a player can see on screen, not just renamed strikes.
17. **Moves reach.** Down attacks touch the ground, sweeps lie along the floor, hit effects are not
    cut in half by the floor, and every attack connects at the range it looks like it should.
18. **Judge every move yourself before Mike sees anything.** Mike will not watch every move, so
    passing tests is not enough. After building and testing a move, look at its close-up strip and
    decide whether it looks right: the pose reads at a glance, the weight and timing make sense,
    it suits the character, and nothing looks awkward or broken. Fix what does not, then look
    again. Name in the report any move you still doubt.
19. **Lore and likes are Mike's.** Follow `DESIGN_NOTES.md`. A move Mike has said he likes stays;
    fix the visual problem around it. Anything that changes who the character is goes to Mike as a
    question with a recommendation.

23. **No three-hit string by default.** Mike does not want every fighter to have a three-press combo on the
    basic attack. Give each fighter the basic attack that suits them: one heavy hit, a two-hit, a held or
    charged strike, a flurry. A three-hit string needs a reason that belongs to that fighter.
24. **Attacks come from the body, not from one effect.** A prop or effect may carry a few moves. It may not be
    every move (RealtimeUK: every attack was cards coming out of his hands).
25. **Nothing is held up all the time.** The habit in item 11 is a gesture. It is not a prop on permanent
    display (RealtimeUK: a card in his hand at all times).
26. **Build from who the character is.** One background moment is not a kit (RealtimeUK played cards once in a
    film; he is a British man in a suit). Where two characters are the same kind of person, say so and propose
    a shared kit before building a second one.
30. **The signature mechanic is not another fill-it-then-spend-it meter, and nothing floats over the fighter's
    head** (no bar, pips, dots, badge or counter). Its state is shown on the fighter's own body or on the stage.
    Mike 12-31: "everyone is getting a little bar over their head or some dots to build energy. We don't want
    everyone to do that."

## F. Proof (all must pass before the video goes out)

| Check | Command | Pass |
|---|---|---|
| Knees, elbows, floor, cloth, crouch height, every frame of every move, both facings | `-s res://tests/test_newcomer_legs.gd -- <id>` | 0 failures |
| Every attack on every roster member from both sides, specials, mechanic rules, recovery, CPU play | `-s res://tests/test_<id>_kit.gd` (model: `test_nous_girl_kit.gd`, helpers: `newcomer_kit_base.gd`) | 0 failures |
| Neighbours | `test_v069_availability`, `test_v06_release`, `test_results_roster`, `test_posed_taunts`, `test_ledge_procedural`, `test_quark_roster`, `test_fleety_select` | all pass |
| Flinch on a light hit, tumble on a launch, mid-air jump different from the first jump | `-s res://tests/test_newcomer_reactions.gd -- <id>` | 0 failures |
| A light hit, a launch and both jumps, 8 moments each | `--fixed-fps 60 --resolution 1920x1080 -s res://newcomers/reaction_strip.gd -- <id> <out.png> [height in metres]` | looked at |
| Close-ups of every move, 8 moments each, plus `@low` from below for anything that lifts cloth | `-s res://newcomers/move_strip.gd -- <id> <folder>` | every move judged (item 18), clean |
| Run, sprint and idle | `-s res://newcomers/loco_strip.gd -- <id> <out.png> <speeds>` | looked at |
| Crouch, held and released, down+F, down+G | `--fixed-fps 60 -s res://newcomers/crouch_strip.gd -- <id> <out.png>` | looked at |
| Head and signature item in match lighting, both facings | `-s res://newcomers/head_shot.gd -- <id> <out.png>` | looked at |
| Arms and elbows up close | `-s res://newcomers/arm_shot.gd -- <id> <out.png> MOVE:time ...` | looked at |

A failing check is reported as failing, with the move and the size of the fault. It is never
hidden or explained away. (Nous Girl has one open: High Note, skirt 3.3 cm into the thigh for an
instant.)

## G. What Mike receives

20. **A captioned video of real gameplay**: real key presses, close camera, HUD hidden, sound on.
    It opens with run and sprint, then every ground, running and air attack, each special (in both
    states where it has two), the crouch and crouch attacks, the taunt, then the fighter taking a light hit, being launched,
    and jumping twice. Damage is shown.
    Numbered versions, so older ones stay comparable.
21. **Close-up stills** of whatever is most likely to be questioned: under lifted cloth, the
    signature item, the held gesture.
22. **A short plain report**: what the fighter does, what was staged for the film, what the crouch
    ducks, which moves are plain, which moves are still in doubt, what the body does when hit, when
    launched and on the mid-air jump, every check that fails, and what is still missing.

## Not part of this pass (the same for every newcomer, Nous Girl included)

VS-screen art and match intro, the fighter's own sounds, a move-list entry, a Toy Room toy.

## Rules for agents

- Write only in `newcomers/<id>/`, `tests/test_<id>_kit.gd`, `tools/newcomers/<id>.json` and your
  own files in the new-fighters folder. The fighter joins the roster by itself once
  `newcomers/<id>/fighter.gd` exists (`newcomers/index.gd`).
- Shared files (`kit_fighter.gd`, `rig_poses.gd`, `skirt.gd`, anything in `scripts/`) are not
  edited. If one needs a change, say so in the report.
- No git commands, no push, no publishing.
