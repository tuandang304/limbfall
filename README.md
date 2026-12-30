<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: is crippling limbs, then knocking someone off the stage, fun? -->
<!-- Date: 2026-12-25 -->
# LIMBFALL prototype

**Hypothesis:** hurting and cutting off limbs makes a platform fighter more interesting than knockback alone, and fighters who mix one or two classes feel different enough to pick between.

**Status:** in progress. Built and tested by machine.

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
| J, K, H, Shift | attack, special, block, dash |
| L | super. Every move on L is paid from the one super bar, each with its own share, and none has a cooldown |
| L (hold) | the held move: Gozo's purple orb, Sukana's fire, Tojill's Apex Predator, Yunta's beam |
| J | near an upgrade light, also in the air, with no rival near: take it |
| U | take an upgrade light, lift a rival who cannot stand, or pick up a limb; U again throws it (hold a direction, W up, S down) |
| W S A D on the fighter select | W S goes down the rows: you, three CPU places, CPU level, FIGHT; A D changes. The second and third CPU may stay empty |
| L on the fighter select | change the map: Ruins or Shinjuku |
| J, J with wreckage in hand | swing it, then your fighter's own blow with it |
| S+H (hold) | stand still and heal; mages also grow limbs back; a hit breaks it off |
| direction + J or K | another move |
| H+J, H+side | throw, roll |
| mouse | works on every menu |
| Esc, F5, F11 | pause and move list, reload `tuning.json`, full screen |
| M | sound on or off; volume and high or low graphics are in the pause menu and are remembered |

## Shinjuku
A closed street: nobody can fall out, so lives are lost only through the head and the body. Five buildings (arcade, karaoke, ramen, sushi, gate) take a long beating before they fall, roofs and all. Vending machines, neon signs, lamps and bicycles can be taken whole with U, no need to break them first. Nothing comes back during a match. Things and remains lying on the floor, on either map, are destroyed by enough damage.

Only empty hands can take a thing: Gozo, Sukana and Sylos always, Tojill and Yunta until the power light gives them their weapon. U throws it, J swings it. The second J is their own:

| Fighter | Blow |
|---|---|
| Gozo | blue draws them in, red drives them off |
| Sukana | a cut runs on 0.3 s later and takes a broken arm |
| Tojill | sheer weight: pierces magic guards, stops specials, worse for hurt limbs |
| Yunta | energy bursts out of it 0.3 s later |
| Sylos | thrown round on a chain, drags them back and slows |
| Sun Jino | pins them, and his shadow swings again |

Each hit wears the piece down until it breaks. Limbs and bodies can still be lifted by everyone. The numbers are under `maps` and `scrap` in `tuning.json`; pictures: `tests/shots.gd -- <folder> street`.

## Four fighters
You and up to three CPU, everyone for themselves; the last one standing wins. Practice is always for two.

## What Sylos takes
L is Usurp and nothing else: a chain thrown any way you hold, for 50% super. If it lands, all the L moves of that rival are in reach for 16 seconds, and you may use **one** of them: L their super, W+L their held move, S+L and A/D+L what they have on those keys. It costs nothing more and lands 25% harder than its owner's. Then the theft is spent, and the others are gone with it.

A block, a parry or a miss takes nothing. Of Yunta's you can have the field or the Phantom, which leaves when the 16 seconds are over; the claw and the beam need a Phantom called before. Sun Jino's soldiers follow nobody else. Another Sylos gives up his strongest K move. The numbers are `bar`, `echo` and `steal` of his `super` in `tuning.json`.

## Practice
Key 3 turns "Auto recharge" off: the limit on K and the super bar then work as in a match.


Pick Practice in the CPU level row. Nobody loses a life there. Keys 1 to 5, or a click: with or without my upgrade, what the rival does (stands, blocks, jumps, fights), specials without waiting and a full bar, break the rival's limbs, reset. The bar at the bottom counts the damage of the last hit, the combo and the best combo. The rival heals after 3 seconds of rest (15 if the limbs were broken with 4).

## Classes

Each fighter has a main class and at most one other.

| Fighter | Classes |
|---|---|
| Gozo, Sukana | Warrior, Mage |
| Tojill | Assassin, Warrior |
| Sylos | Special |
| Sun Jino (in development) | Assassin, Mage |
| Yunta | Warrior, Mage |

The main class determines which attacks can chain on hit. Each fighter keeps their guard, weapons and resources.

**Special** is for fighters who follow no class: no shared J/K links, only what is written for them. Set `main` to `special` and leave `role_combo` out.

**In development** (`"dev": true` on the fighter): shown on the fighter select, cannot be picked, and left out of the tests and the balance report. Remove the flag to bring them back. Sun Jino is paused this way.

## Domains

Gozo, Sukana and Yunta open one with a tap on L at full meter. It stays where it was opened, and its owner fights on inside it.

- **Sure hits:** blocking or rolling does not stop them. A roll or an armour shell as it opens only avoids the hold and the first hit.
- **Black wall:** nobody walks in or out, not even the owner, and blows and shots do not cross it. Only the drop below the stage stays open.
- **Breaking it:** anyone but the owner can wear the wall down from either side. Blows from outside count 1.5 times. A broken wall ends the domain and stuns its owner.
- **It also ends** when its time runs out, when its owner loses a life, or when a second domain opens against it.
- **Tojill** walks through the wall. No domain holds, slows or hurts him, and neither do the moves from Yunta's swords.

## When J and K come back
Nothing waits by the clock. Touch the floor and every J and K is there again.

- **In the air** each K works once until your feet touch the floor or you catch the ledge. The strip above says LAND. Being hit gives them back too, and so does a K that lands inside a warrior's string in the air.
- **On the floor** you get three K in a row. Then take a breath, 0.75 seconds without K, or jump and land. The strip counts it down.
- **Inside a warrior's string** K costs nothing. The string has its own limit of 18 blows.
- J is free. L is paid from the super bar and nothing else.

The way back to the stage is never closed: off the edge, W+K always works once. Null Fang can still lock a rival's K for 1.5 seconds. The numbers are `heavy` under `global` in `tuning.json`.

## Combos after taking the power light

### Standard inputs for new fighters

The main role defines the J/K links. Each fighter supplies their attacks and animations. Gozo and Sukana retain the mage kit for wards and healing. L moves are individual.

| Button | Moves | Keys in tuning.json |
|---|---|---|
| J | Three standing strikes, side, up, down, air, air down | j1, j2, j3, jf, ju, jd, ja, jad |
| K | Neutral, side, up, down | k, kf, ku, kd |
| L | Tap, hold, down, side | super, kp, ld, lf |

After the power light, press the next button as the hit lands. Release the previous direction before a neutral strike. A and D mirror the same move. Copies, marks and the limit on K can change which move is available.

| Main role | Fighters | Routes |
|---|---|---|
| Both | All but Sylos | J → J → W+J → J → J, or S+J → W+J → J → J |
| Warrior | Gozo, Sukana, Yunta | J → K → J → J, or A/D+J → J → J → K → S+K → J → J → J |
| Assassin | Tojill, Sun Jino | A/D+J → J → J → K |

For a new fighter, set `main` to the role and `role_combo` to true. Define the 16 inputs under `own`. The role's `links` table selects follow-ups on hit. Throws, pickups, defense and conditional variants are separate.

### The warrior standard

Gozo, Sukana and Yunta share every J and K: the same reach, speed, damage and follow-ups, and the same kind of swing. What is their own is the pose and the color: blue for Gozo, red for Sukana, violet for Yunta. What makes each of them special is on L.

| Button | What it does |
|---|---|
| J | Close range, up to 80 pixels. |
| K | Mid range, 100 pixels and a step. Leads into more. |
| A/D+K | A little longer, 122 pixels and a step. Throws far, and cuts a broken arm. |
| S+K | Holds them in place for the next blow. |
| W+K | Up, and the way back to the stage. |

Start with J → K, or with K from a step away. Once K hits, choose:

| Next input | Result |
|---|---|
| J → J | Resume at the second standing strike and launch with the third. |
| K | Pop them up and rise with them. |
| A/D+K toward the target | Finish at once with a heavy strike. |
| W+K → J → S+J | Launch, hit in the air and dive. |
| S+K | Extend the string. Follow with J → J → J, A/D+K or W+K → J → S+J. |

Everything they share is in `classes.warrior.strikes`. For a new warrior, write only a name, `needs` and `anim` for each move under `own`, set `air_combo` and `role_combo` to true, and give him a color in `HUES` in `scripts/view.gd`. The pause menu and the CPU both read `routes`. Run `tests/test_rules.gd -- combos` to check both directions and the edge of reach. Yunta uses the copied attacks while he borrows a rival's K.

### Warriors • directional air finish

After taking the power light, start close with **S+J → W+K → J**. Press each input as the previous hit lands. The sweep lets W+K chase and pop the target higher. Release W before J.

| While airborne | Finish |
|---|---|
| D+J | Send the rival to the right. |
| A+J | Send the rival to the left. |
| S+J | Dive and drive them down. |

Choose the opposite direction to cross over the rival and send them back toward the stage. Side J also works immediately after a connected W+J or W+K. The side hit knocks the target away. The normal air attack outside a combo stays the same. W+K still uses the aerial recovery when performed in the air.

### Warriors • K inside a string

K now lifts, holds and slams, so a string can loop the way Brawlhalla combos do: pop them up, juggle, drive them into the floor, pick them up off the bounce. Press each key as the last blow lands. Nothing here works without a hit first, and a block stops it.

| Press | When | Result |
|---|---|---|
| K → K | After K, S+J or a slam. | Pops them up and rises with them. |
| K | In the air | Holds them up, on either side of you. Gives W+K and A/D+K back. |
| S+K | In the air | Slams them down through thin ledges. They bounce off the floor for the next blow. Past the edge it is a spike, and W+K is there to come back with. |
| A/D+K | In the air | The heavy finish, thrown whichever way you hold. |

| Fighter | Try |
|---|---|
| Gozo, Yunta | **K → K → K → S+K → J → J → J** climbs, slams and finishes standing. |
| Gozo, Yunta | **J → K → K → J → K → W+K → K → A/D+K** climbs and sends them off the top. |
| Sukana | **S+J → W+J → S+K → S+J → W+J → A/D+J** loops sweep, hook and slam. |
| Sukana | **J → J → K → K → K → S+K → K → A/D+J** lights both seals on the way. |

These blows cost nothing, but the shared limits still hold: weaker from the fifth blow, thrown clear by the 18th, and no life taken from full health. They are `k2`, `kan` and `kad` in `tuning.json`: follow-ups under `air_combo.links`. The pause menu and the CPU read each fighter's `routes`. Run `tests/shots.gd -- <folder> strings` for a picture of every blow.

Run `tests/shots.gd -- <folder> air_combo` for a frame sequence showing both directions with inputs. Play at 30 fps for half speed.

### Gozo

Blue and Red are on L. His J and K are the warrior standard.

- **S+L, Blue** (20%) draws everyone near it in. Press S+L again while it flies to hold it there, for nothing. The ring shows how long it has left.
- **A/D+L, Red** (30%) takes whoever it hits along and throws them off at the end.
- **Red into Blue** makes a purple blast. It can hurt you too.
- **Hold L, Purple** (45%) is both at once, in your hands.

**Red Recall → Black Pulse:** while Red carries a rival the strip says RECALL. Press A/D+L again, for nothing, and let go of the direction. The orb drops them, arcs behind them and returns to where you called it. They can jump, guard or parry it. If it catches them again, face them and tap J when PULSE appears. The jab launches them for 11 base damage. Calling it back gives up the outward finishing blow.

Other routes after the power light

- **J → J → W+J → J → J** launches, kicks and spikes. Release W after the launcher.
- **S+J → W+J → J → J** starts low and goes airborne.
- **J → J → K → S+K → W+J → J → S+J** branches from S+K into the aerial finish.

All warriors can chain up to 18 blows.

| After | Press |
|---|---|
| third J | A/D+J: he lunges after them |
| J in the air | W+J: launches again |
| S+J in the air | J, A/D+J, W+J or S+J: the string starts over |
| S+K | also W+K or A/D+K |
| W+K | J or S+J |

- **S+J → W+J → J → W+J → J → S+J → J → J → J → A/D+J → J → J → W+J → J → W+J → J → S+J → A/D+J** is all 18.

Warriors follow a launched rival and turn to face them. A press may come up to about a fifth of a second after the hit. From the fifth blow each does less, down to 35%. The 18th throws the rival clear and nothing touches them for three quarters of a second. From full health one string wears a rival down but takes no life, short of a fall off the stage. The shared limits and follow-ups live under `classes.warrior.string` and `classes.warrior.links` in `tuning.json`.

Two arcs orbit Gozo when he has enough Focus to intercept two attacks. Each interception costs 40 of 100 Focus. This works while moving freely, including in the air. Throws, explosions, fire cones and domains bypass it. Attacking also drops the barrier. Hold H to guard manually against throws. A parry restores 24 Focus. After 90 frames without an interception, moving freely restores 0.13 per frame.

| Input | Effect |
|---|---|
| J J J | Pull the target in twice, then launch them. Each landed J attack restores 9 Focus. |
| A/D+J, W+J, S+J | Close the gap, launch upward or pin the legs. |
| Air J or air S+J | Kick on both sides or dive down. |
| J and K | The warrior standard, in blue. |
| A/D+L | Red Recoil: a red orb that drives them back. Again: recall it. |
| S+L | Blue Anchor: a blue orb that pulls them in. Again: hold it where it is. |
| Hold L | Release early for a contact blast. Release at the white ring to pierce and detonate at the end. Holding for 80 charge frames causes a backfire. |
| Tap L at full meter | Silent Horizon, 8 seconds: foes are held for the first second, then slowed, and a sure hit wounds the head every second. Whoever is still inside at the end is stunned for 24 frames. When it ends, Focus is emptied and does not refill for 3 seconds. J and K stay free. |
| S+H while injured | Restore limbs and heal wounds. Completing the surge restores 60 Focus. |

### What L costs

| | Tap L | Hold L | S+L | A/D+L |
|---|---|---|---|---|
| Gozo | 100% | 45% | 20% | 30% |
| Sukana | 100% | 40% | 60% for the pair, then 20% for the web | 25% below full, 80% at full |
| Tojill | 70% | 50% | 30% | 45% |
| Yunta | 100% | 40% | 30% | 15% (the claw, WASD+L) |
| Sylos | 50% to steal; the stolen move is free | - | - | - |
| Sun Jino | 100% | 50% | 30% a soldier | 45% |

`bar` on a move in `tuning.json`. Null Fang still locks a rival's moves for 1.5 seconds, and a robbed super still rests for 3.

### Sukana

After the power light, close in with **A/D+J → J → J → K → S+K → J → J → J**. Release the direction after the first step. When K hits, press S+K to hold them. Release S and tap J on each hit to finish with Split Palm. Save L for ranged attacks.

**Shadow pincer** is what S+L does once the pair has been called: Fault Web, 20%. Land it on a grounded rival while the strip says FLANK. Arito rises on your side for two swipes and Maho attacks from the far side. The two shadows mark fixed positions for 22 frames. You can guard after the web hit. Only idle beasts join, and each needs floor space on the same side of a domain wall as the target. The pact still works once per match.

Land two different cuts to ignite White Fire. The timer starts at eight seconds and resets on gaining a new seal. Repeating the same cut gives no extra time. A block gives no seal.

| Input | Effect |
|---|---|
| K, A/D+J, third J or K in the air | Gain Split. |
| Any other K, W+J, S+J or air J | Gain Rend. |
| Hold L | Normal fire charges for 56 frames and deals 21. Both seals change the next blast to White Fire, which charges for 38 frames and deals 39 at up to 470 pixels. Releasing early keeps the seals and gives the super back. |
| Tap L at full meter | Scarlet Court, 8 seconds: a sure cut on a random limb every half second. The fourth one lights both seals. |
| S+L after the pact | Fault Web: a web 88 pixels to either side. A grounded hit roots the rival for 54 frames, grants Rend and calls the idle pair to it. Works even when the pair is gone. |
| S+L | Call Maho and Arito together once per match, even across respawns. Maho adapts to repeated attacks and uses a blade. Arito heals itself, grabs and calls lightning. |
| A/D+L below full | Scarlet Cross costs 25%. One arm sends a wide, piercing X forward for 20 damage and Rend. It can sever a broken arm. Block or parry it. |
| A/D+L at 100% | World Split costs 80% and needs both arms. The two red edges close on the cut during the hand sign. After 43 frames the cut travels 730 pixels in the chosen direction, bypasses guard and takes one life. Interrupt the windup, jump or roll through it. |

Try S+J → J → hold L to light both seals and fire, or J → W+J → air J → J to launch and dive.

### Tojill

No magic at all: steel, speed and timing. A purple worm lies round his shoulders. He runs fastest, dashes 30% longer and deals 25% more to a limb that is already hurt. His own lost limbs never grow back. He has no specials until he takes the power light.

| Input | Effect |
|---|---|
| J, J, J | Elbow, reverse dagger, spinning kick. |
| A/D+J, W+J, S+J | Lunging stab, rising knee, low sweep that cuts a broken leg. |
| J or S+J in the air | Spinning slash, or a falling heel. |
| K | Null Fang: goes through Gozo's barrier and mages' wards, then locks the rival's specials for 1.5 seconds. A plain shield or a parry still stops it. Supers and the way back to the stage stay open. |
| A/D+K | Blind Spot: runs past a rival within 230 pixels and cuts from behind. With nobody there he is left open. |
| W+K | Sky Hunter: leaps up with the heavy blade. |
| S+K | Iron Leash: a hook, a pull, then a knee. The knee only comes if the hook lands. |
| S+L | Ankle Snare sweeps both sides and pins the legs for 45 frames. |
| A/D+L | Breaker Rush lunges with a dagger and locks specials for a second. |
| Tap L | Execution Hunt: if the rush lands, six cuts at different limbs, one heavy cleave, then the sword turned round in his fist and driven down into the head. That last blow always wounds the head; it cuts nothing off. Can be blocked. |
| Hold L | Apex Predator: 6 seconds of more speed, longer dashes, faster blows and 50% more on hurt limbs. Any J or K can be broken off into a dash. |

A special that lands can run straight into another one, three in a row. Try S+K, then A/D+K, then K.

### Yunta

A calm swordsman. His J and K are the warrior standard, with a blade. The Phantom is what sets him apart; the bar at the top shows its health. He has no specials until he takes the power light.

| Input | Effect |
|---|---|
| J and K | The warrior standard, in violet. |
| S+L | Phantom Manifest (30% super), once per life. The Phantom has 180 health of its own, strikes after every J that hits, and claws at rivals who come near. It stays until it is beaten or Yunta falls. |
| WASD+L while it lives | Phantom Claw (15% super): it rushes at the nearest rival, claws out, whichever way is held, up to 600 px away. It aims as it leaves, so moving on in time slips it. With no rival in play it goes the way that is held. A rival close to it is seized and bitten instead, at most every 10 seconds. Blocking does not help; jumping, dashing or rolling away does, and mashing breaks free. |
| K after a bite | The rival's own K. For 12 seconds K, A/D+K, W+K and S+K are all theirs, with everything that belongs to them: Sylos's second W+K, Tojill's chained specials. Theirs stay with them. His own moves return when the copy ends. |
| Hold L while it lives | Pure Beam (40% super): the Phantom charges for half a second, then fires a wide beam the way Yunta faced. It hits many times and throws far. |
| | Too far from Yunta, the Phantom blinks back to him. When it is beaten he is stunned for 0.4 seconds, and the Phantom, its claw and its beam are gone until his next life. A copy already taken runs on. |
| Tap L at full meter | Field of Boundless Blades, 9 seconds: a sure hit every 1.25 seconds and six swords in the ground. Walk into one, or press L near it, for a free special picked at random from everyone in the match, Yunta included: K, A/D+K, W+K or S+K. Moves that only dodge, swap places or raise soldiers are left out. |

### Sylos

Specials bank up to three marks. J attacks start and recover faster while a mark is held and for one second after spending it. Directional attacks preserve marks except for the full three-mark pull.

| Input | Effect |
|---|---|
| K | Cross chains at the rival's position in front, 72–195 pixels away. The initial lash slows. The crossing stays in place and explodes. |
| J without direction | Spend a mark on a whirl. Each hit on a fighter gives every K back and adds 90 frames to a stolen move, up to the original 16 seconds. |
| S+J on the ground with three marks | Spend all three and pull from both sides. Follow up with J or a dive. |
| S+K then A/D+K | Pin the legs and dive. A dive heals 7 extra wound points against a slowed or rooted rival. |
| W+K twice | Dodge, then throw a chain to pull yourself in and launch the target. Aim the second cast with a direction and K in the air. |
| L, then L, W+L, S+L or A/D+L | Steal, then use one of the rival's L moves. See "What Sylos takes". |

### Sun Jino

- S+K casts Dusk Prison, pinning rivals on both sides before a delayed second strike.
- A/D+L launches Night Piercer, a forward rush with a delayed launching cut.
- S+L raises Iris, Ant, then Big Lion for 30% super each, half out of an echo; keep the keys down for more than one. Sylos cannot steal it. S+L near a defeated rival's shadow raises the next available soldier for free within 300 pixels. Falls and Practice leave no such shadow.
- A/D+K swaps places with the farthest soldier ahead within 1,300 pixels for 10 shadow energy. You get 36 frames of stealth for a stronger melee attack, especially from behind. A solo step gives no stealth.
- During Eternal Night, soldiers within 260 pixels of Sun Jino deal 50% extra damage.


## Tune

Every number is in `tuning.json`: `fighters` says who carries which classes, `classes` holds the moves, `wounds` what an injury does; `carry` is lifting and throwing, `shared` the kick and the thrown limb; `heavy` for the limit on K, `mend` on a fighter (healing), `stray` and `toughness` for where blows land and how much a part takes; `lights`, `bare`, `mend_up` and `own` for the upgrades and for Gozo, Saku, Sylos and Sun Jino; `army` for the soldiers. `_help` at its top explains the fields. Save, then press F5 in the game. A broken file is reported on screen and the old numbers stay.

## Check

```bash
godot --headless --path . -s tests/test_rules.gd     # the rules
godot --headless --path . -s tests/test_rules.gd -- duo   # Red Recall and the pincer
godot --path . -s tests/shots.gd -- <folder> counterplay  # pictures of both routes
godot --headless --path . -s tests/test_rules.gd -- rules  # or warrior, archer, mage, levels: parts to run side by side
godot --headless --path . -s tests/test_keys.gd      # keys, mouse and screens
godot --headless --path . -s tests/balance.gd        # CPU v CPU numbers
godot --path . -s tests/shots.gd -- <folder> play    # pictures
godot --path . -s tests/bench.gd -- gozo saku tojill yunta                  # time of a frame, four in the ruins
godot --path . -s tests/bench.gd -- sylos jino tojill yunta shinjuku        # and in the street
godot --path . -s tests/bench.gd -- gozo saku yunta jino shinjuku super     # and with every bar always full
```

## Files

`fighter.gd` one fighter's rules · `world.gd` hits, shots, lifting, limbs on the floor, falls · `cpu.gd` the rival · `view.gd`, `hud.gd`, `rig.gd` (the jointed bodies and every pose), `gear.gd` (blocks, class signs), `orbs.gd` (orbs, explosions, upgrade lights), `canvas_vfx_hollow_sky.gdshader` (the space behind Gozo's super), `blades.gd` (Saku's cuts, fire, hound and guard), `chains.gd` (Sylos's chains), `shrine.gd` with `canvas_vfx_red_shrine.gdshader` (the shrine behind Saku's super), `arena.gd` (sea, ruins, island and lanterns, each painted once), `canvas_vfx_shock.gdshader` (blasts bend the picture), `shape.gd`, `text.gd` drawing · `sound.gd` which sound plays when, `assets/make_sounds.py` makes all of them · `main.gd` keys and screens.

## Art

Font: Lato (OFL, `assets/LICENSE-lato-OFL.txt`). Fighters are drawn by `rig.gd`. The sounds are made by `assets/make_sounds.py` (needs numpy), nothing recorded. All of it is a stand-in until the gameplay is right.

## Findings

First play (2026-12-25): wounds did not show enough, the stage was too small and too easy to fall from, blocking read as a plain circle, and class had been built as "one class = one character". All four reworked.

Second play (2026-12-25): one drawing per fighter could not show a broken or missing limb, and switching class in the fight was not what a second class means. Bodies are now jointed, each fighter has one move set. CPU against CPU a match lasts about 3 to 4 minutes; lifting and throwing is one of the most common ways to lose a life.

Third play (2026-12-25): shots could be spammed, picking up looked stiff, a body never gave out. Every shot now has a cooldown, a worn-out head or torso costs a life, and S+L heals. CPU against CPU (75 matches) the middle match is still about 3 to 5 minutes; roughly a quarter of the lives now go to a destroyed body, the rest to falls. Two CPU rivals could also leap over each other in step for minutes; fixed.

Fourth build (2026-12-25), by machine only: everyone now starts bare-handed and takes upgrade lights; Gozo added. CPU against CPU (108 matches) the middle match is about 3.5 to 4.5 minutes. Whoever reaches power 2 first wins about 63% of the time; it was 77% before a light fell for whoever lost a life. Gozo wins about 63%, a little strong.

After that build was played: shots, healing and dash come back about a quarter sooner, and every move recovers about 15% faster, because the fight felt delayed.

Fifth build (2026-12-25), by machine only: specials that touch cancel out, or the higher one swallows the lower and goes on at 70% (`clash` in `tuning.json`). Gozo's orbs pull, push and hit much harder, his guard stops everything short, and he heals in mid-air. He now wins about 73% of CPU matches against the others (22 of 30), up from about 63%: strong on purpose, not yet balanced.

Sixth build (2026-12-25), by machine only: a blow that lands on the head now wounds the head; before, only the move's own target counted, so a slash into the face hurt the body. Head hits went from 16% to 19% of all hits. Gozo again: red carries its victim to the end of its flight, purple flies small and blows up big on the first touch or at the end (Gozo included), and his super, HOLLOW SKY, wounds the head past any block and bursts a weak one at once. He won 30 of 30 CPU matches against the others at first; with longer waits and a shorter red he wins 23 of 30 (77%).

Seventh build (2026-12-25), by machine only: Saku added; taking an upgrade light now plays a full effect; purple flies faster, and blue flies as fast and as far as red. The faster blue made Gozo win 31 of 36 CPU matches against the others, so blue and red wait longer and blue hurts less: 25 of 36 (69%). Saku wins 21 of 36 (58%). Three matches a pairing each way, so these are rough.

A video of Saku's moves: `godot --path . --write-movie demo.avi --fixed-fps 60 -s tests/shots.gd -- . demo` (add `gozo` for Gozo's, `sylos` for the ninth build)

Eighth build (2026-12-25), by machine only: 64 sounds, a new arena at sunset, light around everything that shines, trails, and blasts that bend the picture. One picture now takes 4.2 ms instead of 7.2 on the same laptop (five pairs, taken in turn) (430 draw calls instead of 990): the bars are redrawn 20 times a second, the menu's bodies rest during a fight, still things are painted once, and shapes are cut into triangles once. The rules are untouched: the CPU matches came out the same. Nobody has judged the sounds by ear yet.

Ninth build (2026-12-26), by machine only: Sylos added, Wren and Torv removed, practice mode, Saku's pair have their own life bars and the guard pins, J takes lights too, taking is quicker, flight flows. Fixed: K held while K itself was cooling did nothing, so Gozo's purple and Saku's fire could not be reached. CPU against CPU, 30 matches each against the others: Saku 21, Gozo 21, Sylos 19. Saku won 24 of 30 before the pair were made weaker and slower to come back. No fighter is an archer now; the class stays in `tuning.json` and the tests bring their own archer.

Later the same day: Bram and Orrin removed too. The game now has Valen, Gozo, Saku and Sylos; new fighters come from the owner. The archer class and the warrior and mage move sets stay in `tuning.json`, and the tests bring one plain fighter of each class. In the CPU matches Valen is now the weakest.

Tenth build (2026-12-26), by machine only: Sylos's specials rebuilt to the owner's design. Each special leaves a mark (three at most) and the next J spends one on a whirl round him, with quicker J moves for a second after it. K whips two chains into an X that slows and then blows up; A/D+K dives in and heals him, more the worse he is hurt; W+K is a dash nothing can hit, W+K again a chain that pulls him to whoever it catches; J+K takes their super and a held K lets it go once, within 12 seconds (16 at power 2). S+K, the J moves and healing keep their shape. The first version won all 15 CPU matches against the others; weaker numbers bring that to 15 of 21, about where Gozo and Saku stand.

Later on 2026-12-26: taking an upgrade light no longer stops anyone. J or U sends a light within reach flying to the hand in 9 frames, on the run or in the air (`lights.reach`, `lights.fly`); kneeling is left for bodies and limbs. The old picture sheets are gone: everything on screen is drawn by code.

Eleventh build (2026-12-26), by machine only: Varro, the Steel Man, added from the owner's description: jets on hands and feet, palm beam, homing rockets, a floor shock, a ray from the chest when K is held, and a super that crosses the stage. CPU against CPU he wins 18 of 40 against the others. His beam first flew 2 px over the hound; a test caught it.

Twelfth build (2026-12-26), by machine only: Varro removed at the owner's word, with his rules, sounds and drawing (he is in the history, commit 6e7e985). Saku is now Sukana (still `saku` in the files). Everyone is drawn three quarters on, chest and face to the viewer, at twice the detail; Gozo, Sukana and Sylos follow pictures the owner sent. New menus and bars.

Thirteenth build (2026-12-26), by machine only: Sukana's pair are Maho and Arito, drawn after the owner's pictures. They stay until killed or until he dies; a second S+K brings back only the fallen one. Maho learns: every repeat of a blow turns his wheel and does a sixth less, nothing after six (J1 to J3 count as one blow). Arito claws up close and leaps from further off. Gozo's blue is a deeper blue.

Fourteenth build (2026-12-26), by machine only: Sukana joins his palms for the super. Arito hugs: no block helps, a jump, roll or dash does, mashing shortens it. S+L gives Gozo his lost limbs back at once (half worn), Sukana too (three quarters worn); each costs the head 12 and their heads never heal. A broken body of Gozo falls in two halves without a blast. Film it: `-s tests/shots.gd -- . demo pact`.

Fifteenth build (2026-12-26), by machine only: J+K of Gozo and Sukana opens a circle (radius 320) in a quarter of a second, with no close-up; walking in catches you too. A caught rival with a full bar has about half a second to answer with their own: they take half, then both circles break. Opened on the same frame, nobody is hurt. Gozo's body is cut through the middle. Sukana has a new hand sign.

Sixteenth build (2026-12-26), by machine only: the circles spread from their caster over 24 frames, and two that collide crack and break black along the line of the collision. Limbs grown back at once: Gozo steams and laughs with one eye bare, Sukana burns dark and sneers (looks only). Gozo's halves lie as one body. Film a fight: `-s tests/shots.gd -- . reel`.

Seventeenth build (2026-12-26), by machine only: Gozo has a second outfit (black shirt, grey trousers, bare feet, pale blue eyes): K on the select screen, or click "Skin". Looks only. His halves lie face up, arms at his sides. Saku is now called Sukana. The armour upgrade no longer changes how anyone looks; its light, its numbers in the bar and "ABSORBED" stay.

Eighteenth build (2026-12-26), by machine only: both of Gozo's outfits redrawn by Codex after four pictures from the owner: longer legs, broader shoulders, a smaller head, violet light on the jacket, wide hanging trousers. In the second outfit he heals with one hand in pale blue fire. Looks only.

Nineteenth build (2026-12-26), by machine only: a lifted rival is slung over the shoulder, hangs limp, sways with the walk and kicks when mashing; the throw swings him overhead first. Gozo's far arm is drawn in front of his chest. The purple orb held too long bursts as big as a thrown one. Sylos's chains have no round ends. Sukana's cuts are clear and white; her held K is now a bow of fire (KILN ARROW, second light KILN COMET): 56 frames to draw instead of 48, cone 0.31 wide instead of 0.42.

Twentieth build (2026-12-26), by machine only: Maho hunts by himself instead of guarding; when he falls his wheel flies to Sukana, who then adapts as he did, until the next call or his own death. The held K is one blast (30 damage, 40 with the second light) that runs out from the hand and burns away, drawn by `scripts/canvas_vfx_flame.gdshader`; no bow and arrow any more, only fire on both hands. Sylos in the air, after W+K: any of 8 directions + K throws the chain, and J+K is aimed the same way. Both pick a rival within 45 degrees to either side and do not follow, so they can miss.

Twenty-first build (2026-12-26), by machine only: a clearer fight panel (bigger text; every move says READY, LOCKED or its seconds), tidier menus, a deeper stage. The panels are redrawn only when something in them changes; over 49,525 unchanged frames of CPU fights none showed an old value. One picture takes 4.6 ms instead of 5.4 (99th percentile 10.7 instead of 13.2) with 484 draw calls instead of 655. Bodies nobody sees are no longer drawn, and a damaged settings file no longer stops the game. Rules untouched.

Twenty-second build (2026-12-26), by machine only: Sun Jino added after the owner's design in 19 parts: two daggers, a bar of shadow energy won by fighting, four kinds of soldier with their own life and mind (`scripts/army.gd`), shadows left where limbs and beasts fall, a swap with a soldier, a pull, a dance of nine cuts, and a super of three waves and one marked blow. Drawn by `scripts/shade.gd`. His body is a plain stand-in (look `plain` in `scripts/rig.gd`): his looks are not decided. The first numbers won every CPU match against Valen, Gozo and Sylos; now he takes 17 of 24 when listed first and 15 of 24 when listed second. Without soldiers he won 7 of 18. Pictures of every move: `-s tests/shots.gd -- <folder> jino`.

Twenty-third build (2026-12-26), by machine only: Sun Jino drawn after the owner's picture (look `hunter`: long navy hooded coat, white shirt, saw-toothed red daggers). His army is now three: Iris (quick swordsman who guards and answers), Ant (claws, leaps, three rakes) and Big Lion (slow; a whip that hauls in, pins and slows, and a wide sweep). Knight, hound, giant and wyvern are gone. Two soldiers at the first light, three at the second. CPU against CPU he takes 35 of 48 from Valen, Gozo and Sylos, and 0 of 16 from Sukana.

Twenty-fourth build (2026-12-26), by machine only: each upgrade light is taken once. The power light gives every move at what used to be its second-level strength; the armour light gives the softer blows and the shell together. A lost life takes both. New keys: L is the super at a tap and the held move when kept down more than 10 frames (`tap_frames`), H blocks, S+H heals, H+J throws. J+K and the held K are gone, so K never waits for anything. A tap of L without a full bar says so; held while the move cools it does not spend the super by mistake. Sylos's stolen super goes off at the next press. CPU against CPU Sukana still wins every match against the others.

Measure it: `godot --path . -s tests/bench.gd`. A fight with sound as a video: as above, with `reel` in place of `demo`.

Bodies (2026-12-27), by machine only: a worn-out head only bursts, whoever it is and whatever hit it; the body stays whole. Dead bodies and severed limbs hang on bones (`scripts/doll.gd`) and fall limp. A body is carried over the shoulder, a limb by the wrist or ankle, a head by the hair; thrown pieces tumble on their bones and drop where they strike. Looks only: the rules for carrying and throwing are unchanged. Film it with `tests/shots.gd -- <folder> carry <0-5>`.

Speed (2026-12-29), by machine only: the rules take under 1 ms of a frame; most of it went into drawing, because every circle and every filled shape made the engine build and drop a buffer on the graphics card. Circles now share one mesh and small shapes go out as primitives (`shape.gd`). Mean and 99% of the frame time without vsync, old and new code in turn on the same laptop with other work running: ruins 7.5 and 20.0 ms, now 4.7 and 11.6; Shinjuku 8.3 and 20.1, now 5.7 and 11.9; every bar always full 11.1 and 23.3, now 7.9 and 14.9. The single slowest frame with every bar full hardly changed (about 25 ms). Fights come out the same, pictures differ by 1 in 255 at most apart from a stray edge pixel.

Gozo's long strings (2026-12-29), by machine only: 18 blows without a gap, see "Gozo" above; other fighters keep the role's links. CPU against CPU at normal, 12 matches each: he now takes 59 of 60 from the other five (53 of 60 before), and matches are shorter (72 to 127 seconds on average, before 102 to 159). Nobody can break out of a string yet. Sun Jino's S+K and S+L changed places. Pictures: `tests/shots.gd -- <folder> string`.

Sylos, special (2026-12-30), by machine only: his own three L moves are gone, a theft now gives one move of the rival's instead of all of them, and he left the assassin links. To make up for it Usurp costs 50% instead of 80%, starts 3 frames sooner, flies faster and wider, and the stolen move lands 25% harder. CPU against CPU at normal, 24 matches each, lives he takes per match before and now: Gozo 0.42 and 0.67, Sukana 0.71 and 1.08, Tojill 2.79 and 2.83, Yunta 0.58 and 0.54. He still loses nearly every match to Gozo, Sukana and Yunta, as before. Sun Jino is paused.

The warrior standard (2026-12-30), by machine only: Gozo, Sukana and Yunta now share every J and K, K has no cooldown for anybody, and Gozo's Blue and Red moved to L in place of Gravity Well and Parallax Drive. Sukana's web moved to S+L after the pact. Gone: the Blue Elbow, Red Backfist and Purple Impact string, Gozo's teleport to the anchor, Yunta's energy and his second cuts. CPU against CPU at normal, 16 matches a pair, before and now: Gozo beats Sukana 14 and 13, Yunta 11 and 12, Tojill 16 and 15, Sylos 16 and 14; Sukana beats Tojill 16 and 15, Sylos 14 and 13; Yunta beats Sukana 11 and 8. Sylos beats Tojill 14 and 15. Pictures: `tests/shots.gd -- <folder> moves`.
