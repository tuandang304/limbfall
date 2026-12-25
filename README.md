<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: is crippling limbs, then knocking someone off the stage, fun? -->
<!-- Date: 2026-12-25 -->
# LIMBFALL prototype

**Hypothesis:** hurting and cutting off limbs makes a platform fighter more interesting than knockback alone, and fighters who carry two classes feel different enough to pick between.

**Status:** in progress. Built and tested by machine; second build, after the first round of feedback (`design/game-brief.md`, last section).

## Run

```bash
/run/media/tuan/SSD/Project/Engine/godot/godot --path .
```

| Key | Does |
|---|---|
| A D, W or Space, S | move, jump (twice), crouch or drop |
| J, K, L, Shift | attack, special, block, dash |
| I | switch between main and second class |
| direction + J or K | another move |
| L+J, L+side, J+K | throw, roll, super (full bar) |
| mouse | works on every menu |
| Esc, F5, F11 | pause and move list, reload `tuning.json`, full screen |

## Tune

Every number is in `tuning.json`: `fighters` says who carries which classes, `classes` holds the moves, `wounds` what an injury does; `_help` at its top explains the fields. Save, then press F5 in the game. A broken file is reported on screen and the old numbers stay.

## Check

```bash
godot --headless --path . -s tests/test_rules.gd     # the rules
godot --headless --path . -s tests/test_keys.gd      # keys, mouse and screens
godot --headless --path . -s tests/balance.gd        # CPU v CPU numbers
godot --path . -s tests/shots.gd -- <folder> play    # pictures
```

## Files

`fighter.gd` one fighter's rules · `world.gd` hits, shots, falls · `cpu.gd` the rival · `view.gd`, `hud.gd`, `sprites.gd`, `gear.gd` (weapons and blocks), `text.gd` drawing · `main.gd` keys and screens.

## Art

Font: Lato (OFL, `assets/LICENSE-lato-OFL.txt`). Fighters and background: Superpowers Asset Packs by Pixel-boy (CC0, `assets/LICENSE-superpowers-CC0.txt`), https://github.com/sparklinlabs/superpowers-asset-packs. All of it is a stand-in until the gameplay is right.

## Findings

First play (2026-12-25): wounds did not show enough, the stage was too small and too easy to fall from, blocking read as a plain circle, and class had been built as "one class = one character". All four reworked.
