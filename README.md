<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: is crippling limbs, then knocking someone off the stage, fun? -->
<!-- Date: 2026-12-25 -->
# LIMBFALL prototype

**Hypothesis:** hurting and cutting off limbs makes a platform fighter more interesting than knockback alone, and fighters who mix one or two classes feel different enough to pick between.

**Status:** in progress. Built and tested by machine; fifth build, after the fourth round of feedback.

## Run

Needs Godot 4.7.2 (the standard build, not .NET): https://godotengine.org/download/archive/4.7.2-stable/

**Windows, or anywhere with a mouse:** open Godot, press Import, pick `project.godot` from this folder, then press F5 in the editor. The first opening builds the asset cache by itself.

**From a terminal:** once on a new copy, or the game opens to a wall of errors:

```bash
godot --headless --path . --import
```

Then play:

```bash
godot --path .
```

`godot` is wherever you put the program; on Windows, the full path to the `.exe`.

| Key | Does |
|---|---|
| A D, W or Space, S | move, jump (twice), crouch, or with jump drop through a platform |
| J, K, L, Shift | attack, special, block, dash |
| U | take an upgrade light, lift a rival who cannot stand, or pick up a limb; U again throws it (hold a direction, W up, S down) |
| S+L (hold) | stand still and heal; mages also grow limbs back; a hit breaks it off |
| direction + J or K | another move |
| L+J, L+side, J+K | throw, roll, super (full bar) |
| mouse | works on every menu |
| Esc, F5, F11 | pause and move list, reload `tuning.json`, full screen |

## Tune

Every number is in `tuning.json`: `fighters` says who carries which classes, `classes` holds the moves, `wounds` what an injury does; `carry` is lifting and throwing, `shared` the kick and the thrown limb; `cooldown` on a move, `mend` on a fighter (healing), `stray` and `toughness` for where blows land and how much a part takes; `lights`, `bare`, `peak` and `own` for the upgrades and for Gozo. `_help` at its top explains the fields. Save, then press F5 in the game. A broken file is reported on screen and the old numbers stay.

## Check

```bash
godot --headless --path . -s tests/test_rules.gd     # the rules
godot --headless --path . -s tests/test_rules.gd -- rules  # or warrior, archer, mage, levels: parts to run side by side
godot --headless --path . -s tests/test_keys.gd      # keys, mouse and screens
godot --headless --path . -s tests/balance.gd        # CPU v CPU numbers
godot --path . -s tests/shots.gd -- <folder> play    # pictures
```

## Files

`fighter.gd` one fighter's rules · `world.gd` hits, shots, lifting, limbs on the floor, falls · `cpu.gd` the rival · `view.gd`, `hud.gd`, `rig.gd` (the jointed bodies and every pose), `gear.gd` (blocks, class signs), `orbs.gd` (orbs, explosions, upgrade lights), `text.gd` drawing · `main.gd` keys and screens.

## Art

Font: Lato (OFL, `assets/LICENSE-lato-OFL.txt`). Fighters are drawn by `rig.gd`. Background, and the old fighter sheets no longer used: Superpowers Asset Packs by Pixel-boy (CC0, `assets/LICENSE-superpowers-CC0.txt`), https://github.com/sparklinlabs/superpowers-asset-packs. All of it is a stand-in until the gameplay is right.

## Findings

First play (2026-12-25): wounds did not show enough, the stage was too small and too easy to fall from, blocking read as a plain circle, and class had been built as "one class = one character". All four reworked.

Second play (2026-12-25): one drawing per fighter could not show a broken or missing limb, and switching class in the fight was not what a second class means. Bodies are now jointed, each fighter has one move set. CPU against CPU a match lasts about 3 to 4 minutes; lifting and throwing is one of the most common ways to lose a life.

Third play (2026-12-25): shots could be spammed, picking up looked stiff, a body never gave out. Every shot now has a cooldown, a worn-out head or torso costs a life, and S+L heals. CPU against CPU (75 matches) the middle match is still about 3 to 5 minutes; roughly a quarter of the lives now go to a destroyed body, the rest to falls. Two CPU rivals could also leap over each other in step for minutes; fixed.

Fourth build (2026-12-25), by machine only: everyone now starts bare-handed and takes upgrade lights; Gozo added. CPU against CPU (108 matches) the middle match is about 3.5 to 4.5 minutes. Whoever reaches power 2 first wins about 63% of the time; it was 77% before a light fell for whoever lost a life. Gozo wins about 63%, a little strong.

After that build was played: shots, healing and dash come back about a quarter sooner, and every move recovers about 15% faster, because the fight felt delayed.

Fifth build (2026-12-25), by machine only: specials that touch cancel out, or the higher one swallows the lower and goes on at 70% (`clash` in `tuning.json`). Gozo's orbs pull, push and hit much harder, his guard stops everything short, and he heals in mid-air. He now wins about 73% of CPU matches against the others (22 of 30), up from about 63%: strong on purpose, not yet balanced.
