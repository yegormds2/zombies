# NEON OUTBREAK

Miami, 1986. Club Nova has locked its doors. Survive as many waves as you can, open escape routes and spend your earnings between attacks.

![Club Nova title artwork](art/dusk.png)

A single-player, offline Godot 4 project for Windows and Fedora Linux x86_64. It uses GDScript, Vulkan on Windows and OpenGL on Fedora, a fully 3D club, billboard enemies and hand-designed pixel sprites. No network services, plugins or separate asset packs are needed.

## Portable builds

On Windows extract the full archive and run `NeonOutbreak.exe` next to `NeonOutbreak.pck`. See [WINDOWS.md](WINDOWS.md) for export options. On Fedora extract the tar archive and run `./neon-outbreak.x86_64`. Both builds include the engine.

## Run on Fedora

Install a standard x86_64 Godot 4 editor, version 4.3 or later in the 4.x series. Use Fedora's Software application or extract the official Linux editor archive into a directory under your home folder. Use a graphical session with OpenGL 3.3 support. The launcher looks for `godot4` and then `godot` on PATH. A standalone build, when present, takes priority.

```bash
./run.sh
# Or point at the extracted editor binary
GODOT="$HOME/bin/godot" ./run.sh
# Force the current source when an older export is present
./run.sh --source
```

The first source launch imports the included art and music into `.godot/`. You can also open `project.godot` in the editor and press F5. A release executable runs independently of the editor.

## Play

Open **PROFILE** to select a local player with the left and right arrows or choose **NEW PROFILE**. Enter a name of up to 16 characters and press Enter. Choose **JACKET** and **NEON** colors for the sleeves, rider and visor, then select **SAVE AND USE**. Each player has separate records for each difficulty and a remembered difficulty selection. The first profile inherits existing records. Each profile also remembers a wave soundtrack and a custom track. Volume, graphics and control settings apply to all players.

Open **ENEMIES** to inspect the animated enemy roster. Click a portrait or press Enter to read its description. The dragon portrait cycles through all five designs. During a run the game asks for confirmation before restarting, returning to the title or closing the window. Esc cancels the prompt.

Select **PLAY**, choose **CLUB NOVA** or **DE_DUST_2X2**, then confirm a difficulty with Enter, a mouse click or Xbox A. Esc or B goes back one screen. Restart and Retry keep the same map and difficulty. Records are shared across maps for each profile and difficulty.

On **de_dust_2x2** you start at T Base. Buy armor or ammo at the cyan signs ahead. Take Mid and the stairs to the bridge, or pass through the double gates and follow Long up to A. The tunnel runs beneath the bridge. Keep moving through the district to survive endless waves. Every fifth wave brings the Warden, who speeds up at half health. The club encounters described below are specific to Club Nova.

Switch pages in **ENEMIES** to inspect the Dust roster. Mumiya carries an axe from wave 1. The Terrorist rushes with nunchaku from wave 2. Steroidos joins on wave 3. Jump the Scorpion’s venomous sting from wave 5 and dodge the Drone’s electric orbs from wave 11. A shock cancels slides, disables sprint and slows movement by 55% for 0.75 seconds. The Desert Mage starts casting fireballs on wave 8. Rebuild the six sprite sheets with `python3 tools/dust_enemies.py` and Pillow.

| Mode | Enemy HP | Enemy damage | DJ HP |
| --- | ---: | ---: | ---: |
| Easy | 100% | 100% | 13,500 |
| Normal | 125% | 120% | 16,875 |
| Hard | 150% | 140% | 20,250 |

HP scales after wave growth. Attack damage scales before armor. Both round to the nearest integer. Enemy speed, wave composition, status durations and prices stay the same. Records are tracked separately for each mode. Existing records count toward Easy.

The menu plays *Afterglow*. By default, regular waves use *Midnight Run*, a 90-second synthwave loop at 128 BPM. A softer half-time loop plays during the nine-second breaks. Special waves have a short musical cue when their banner appears.

Wave 10 switches to *Overdrive*, a 60-second industrial synth track at 160 BPM with distorted bass, syncopated riffs and drum fills. The break loop returns after the fight. Wave 11 resumes your chosen wave track where it left off.

Open **MUSIC** and click a title or press Enter to preview it. Select **SET WAVES** or press Right on a full track to assign it to regular waves. The original big beat track *Static Riot* runs at 144 BPM for 60 seconds per loop. Select **Midnight Run** to restore the default. Short announcement cues are preview-only.

**IMPORT MP3 / OGG** copies one MP3 or Ogg Vorbis file up to 64 MB into the game's user data folder for the active profile. A new import replaces the custom selection. Adjust the custom BPM with Left / Right to match the song. For best synchronization use a track that begins on the first beat and keeps a steady tempo. The dance floor switches patterns every eight beats. The CLUB NOVA sign, DJ and speaker stacks follow the active music.

The resident DJ mixes without speaking. The speaker cones and neon rings pulse with the active track in both the club and arena. The pulse softens during breaks. Pausing lowers the music and suspends enemy calls and announcements. Music controls the tracks and banner cues. Sound FX controls enemy calls, combat, ambience and regular wave signals.

| Input | Action |
| --- | --- |
| Mouse, left button | Look, attack. Hold to repeat |
| Right mouse button (hold) | Aim down sights with a firearm. Release to return to normal view |
| W A S D | Move using physical key positions |
| Shift, Space, Alt | Sprint, jump, crouch for tighter spread |
| Alt while running | Slide in the direction of movement |
| 1 to 5, wheel | Select owned weapon |
| G | Throw a grenade |
| T / B | Place a turret / barbed wire in front of you |
| R | Reload, or restart after death |
| E | Buy, upgrade armor or open a shutter while facing its sign |
| F | Repair at ARMOR or buy a grenade at AMMO |
| Esc | Pause, resume or go back |
| F11 | Toggle fullscreen |
| Arrows or W S, Enter | Move through menus and confirm |
| Left and right arrows or mouse buttons | Cycle a setting in either direction |

### Xbox Series controller

| Controller input | Action |
| --- | --- |
| Left stick / click left stick | Move / sprint |
| Right stick / click right stick | Look / interact, buy or open |
| LT / RT | Aim down sights / fire |
| A / B (hold) | Jump / crouch. Press B while sprinting to slide. |
| X / Y | Reload / throw grenade |
| LB / RB | Previous / next owned weapon |
| D-pad down in play | Repair armor or wire, buy a grenade at AMMO |
| D-pad left / right in play | Place a turret / barbed wire |
| Menu | Pause or resume |
| D-pad or left stick in menus | Navigate and change settings |
| A / B in menus | Confirm / back |

Adjust **STICK SPEED** and **AIM ASSIST** under Settings. Low is the default. Standard increases the help and Off disables it. Aim assist slows stick movement near visible targets and adds a small correction while aiming toward them with LT. It respects walls and doors and stays inactive while the right stick is centered.

You start facing the DJ booth with a pistol, an unlimited-use blade, two grenades and $250. Turn around to find ARMOR, SMG and AMMO. Aim for the head for double damage, $10 extra cash and 45 bonus score. Blue clubgoers are standard enemies. Pink runners enter on wave two and armored bouncers on wave three. Spiders debut on wave five, mages on wave eight. Mages raise their hands before casting. Move sideways when you hear the rising tone. Fireballs travel toward your position at the start of the cast, stop on walls and deal 22 damage. Jump over a spider bite or aim down to hit its low body. Bites deal 9 damage and slow you by 18% for 1.85 seconds, with a short ease-out. Successive bites refresh the timer without stacking.

### Recognizing threats

Nearby enemies have individual calls that fade with distance. Repeated calls are spaced out so a crowd leaves room for attack warnings. Damage below is before armor.

| Enemy | Sound | Damage |
| --- | --- | --- |
| Clubgoer | Low groan | 18 |
| Runner | Short rising shriek | 13 |
| Bouncer | Double bass roar | 33 |
| Mage | Dissonant chant | 14 up close, 22 per fireball |
| Spider | Rapid clicks | 9 plus venom |
| Fan | Rising cheer | 12 per packet |
| DJ Dead Air | Distorted record scratch | 23 per disc. Notes force a three-second dance. |

### Special waves

Animated titles appear during the break. They respond to camera turns and break apart when the wave starts.

| Wave | What changes |
| --- | --- |
| 3 • Bouncer and flankers | A bouncer takes the front while two runners use a side approach. |
| 5 • WEB RUSH | Only spiders. Waves 6 and 7 mix them with the three regular zombie types. |
| 6 • Two-sided attack | The opening group alternates approaches around the player. |
| 7 • Courtyard cache | Optional pickup worth $250 and up to two spare magazines. The HUD points toward it. If the yard is locked, open its shutter first. The cache expires at wave clear. |
| 8 • HEX CHOIR | Only mages, up to six at once. They join the regular mix on wave 9. Wave 80 brings them back with HEX ENCORE. |
| 10 • DEAD AIR | A portal takes you to The Void for a three-phase set by zombie DJ Dead Air. |
| 11 • DRAGON TIME | Only flying dragons appear. |
| 15 • ENTER THE MATRIX | Choose the office or the battle on Broadway. Either route clears the wave. |
| 20 • TIME TO LAUNCH | Breach a lunar base, rescue the DJ and escape before the moon explodes. |

On Easy, DJ Dead Air has 13,500 HP split into three phases of 4,500 HP each. Fan Club sends one fan every 4.3 seconds with a maximum of three. Final Remix sends one every 1.35 seconds with a maximum of eight. The active enemy limit includes the DJ.

**Sound Check** starts with notes and low vinyl discs. Step sideways on the note warning or take cover behind a speaker stack. Jump over vinyl. Getting hit by a note makes you dance in place for three seconds. You can still take damage. **Fan Club** brings running zombie fans throwing pink foil condom packets, plus three-disc volleys. **Final Remix** speeds up the DJ and fans and spreads five records per volley. Shoot the lit console during a charged vinyl attack to cancel the volley and gain a brief opening. Each phase change briefly shields the DJ. Spider Widow works on the fans. The boss resists its instant kill.

Ammo cases appear on either side of the stage every 12 seconds. When the DJ runs out of health, **TIME TO RIDE** appears. Walk up to the cruiser and press **E** or **R3**.

**Corridor chase** lasts 40 seconds. The countdown appears at the top center of the screen. Hold W or LT for gas, steer with A/D or the left stick and fire the bike cannon with LMB or RT. Red markers indicate incoming gear aimed at your path. A shot destroys the nearest threat on that line, then the cannon takes 1.65 seconds to recharge. The bike has its own ammunition. Dodge microphones, decks and cables while the DJ accelerates on his flying record. Impacts slow the bike. Stay within 32 m of the DJ until time runs out. If you lose him, E or R3 restarts the chase.

**Super Hammer** requires 15 hits. Move sideways with A/D, the mouse or the left stick. Swing with LMB or RT when the crosshair turns cyan.

The final hammer hit earns a $2,000 bonus. Victory returns you to your previous spot and facing in the club. Your gear, perks, unlocked routes, damage and earnings carry over. Wave 11 starts automatically after a shopping break. Wave 11 is **DRAGON TIME**. Only flying dragons spawn, with five appearances and the same HP scaling as clubgoers. Indoors, dodge sideways as a dragon opens its mouth to breathe fire. Outside, dragons climb and shoot pink fireballs at your previous position. From wave 12 they join the normal crowds. Wave 80 keeps its dedicated mage event.

From wave 13, a special opening group rotates every three waves between flanking runners, mages with bouncers, and spiders escorted by runners.

### Wave 15 • Enter the Matrix

Aim at either capsule to preview its music and projection. Press **LMB / RT** or **E / R3** to choose. The two themes *Day Off* and *Red Alert* are also available in **MUSIC**.

- **Blue** takes you to a desk at Nova Software. Look around with the mouse or right stick. Aim at the bugs on the monitor and click **LMB / RT** to fix 20 of them. They appear faster and in larger groups as you progress. Click the mug to your right to regain up to 25 HP and pause new bugs for three seconds.
- **Red** sends you to New York. Shoot Agent Marshal (2,500 base HP), then eliminate his ten weaker copies (310 base HP each). Ammo cases appear every 4.5 seconds throughout the fight. When the giant appears, jump over the expanding shockwaves and follow the marker to a falling launcher. Walk over it after it lands and fire with **LMB / RT**. Each launcher holds one rocket. Eight direct hits bring down the giant. Follow the ringing phone and press **E / R3** next to the booth.

Both routes return you to the club with a $5,000 bonus on top of the usual wave payout. Normal waves resume after the break.

### Wave 20 • Time to Launch

Look at the moon on the rooftop. The camera assists after ten seconds. After the ten-second flight and flag planting, defeat ten blaster troops, ten saber troops and ten hounds in sequence. Then defeat a mixed squad of 30. Outdoors you jump higher and fall more slowly. Inside, green traders sell perks. Both decks have shops and the reactor is upstairs.

Follow the arrow and use **E / R3** to pick up the bomb outside and plant it at the reactor. Get outside at least 17 metres from the centre within 14 seconds. Once the blast clears, take the map and use the new east passage. Reach the DJ to start **MOON INVADERS**.

- Protect the DJ from troops in the beam. Move clear of the pink plasma circles. The DJ has 240 HP.
- Walk over each thrown charge and aim at the saucer. Fire with **LMB / RT**. Six hits bring it down. Missed shots get replacements.
- Defeat the octopus with your regular weapons. Use the key on the cage. Let the DJ follow, then board the rocket together with **E / R3**.
- Back on Earth, **EXIT RUN** saves the result. **KEEP PLAYING** starts wave 21 after the break. Alien troops join the club waves under a shattered moon. Starting on wave 22, UFOs beam Octopus bosses down to the rooftop pool every three waves. One lands on wave 22, two on waves 25–37, three on waves 40–52 and four from wave 55 onward. The first landing opens both rooftop stairway levels. The bosses shrink inside the club and grow in the open air.

### Rare power-ups

Kills can drop a Rabid Runner at 0.7% or a Super Speaker at 0.5% through wave 20. From wave 21, those chances drop to 0.175% and 0.125% respectively. At most one power-up falls per wave. Walk up to collect it within 25 seconds. Power-up kills cannot drop another power-up.

- The runner hunts reachable enemies for 13 seconds and kills each in one hit.
- The speaker replaces your weapon for 15 seconds. Fire a bass blast to kill and throw enemies in front of you within 9 metres. Walls and closed shutters block the blast. When the effect ends, your weapon returns with its ammunition.
- The boss portal clears active and uncollected power-ups. Power-ups are unavailable on waves 10, 15 and 20.

### Supplies and survival

Press G to throw a grenade while holding any weapon. After a short delay, the blast instantly kills regular enemies it reaches. The DJ can take grenade damage while his shield is down and always survives the blast. Walls block the blast. Carry up to four grenades and buy them one at a time with F at any AMMO station.

Health regenerates at 20 HP per second after five seconds without damage, up to 100 HP (200 with Jagger Fanta). A new hit resets the countdown. Armor absorbs about 60% of each hit until depleted. Any damage it cannot absorb goes to health. Armor stays at the purchased tier when broken and requires a station to refill it.

Each zombie, including a mage, has a 20% chance to drop a gold ammo case. Spiders carry none. Walk over a case to collect up to one magazine in reserve. If you hold the blade or your selected reserve is full, the case goes to the owned firearm with the lowest reserve percentage. Cases stay on the ground if every reserve is full. They expire after 25 seconds. The club holds up to 16 cases at once, replacing the oldest first.

Hold the right mouse button to center your sights. Zoom depends on the firearm (pistol 1.35×, shotgun 1.22×, SMG 1.45×, rifle 2.15×). Aiming reduces sensitivity, movement speed, spread and recoil. Reloading and switching lower the sights. Keep holding the button to aim again once the firearm is ready. The blade has no zoom.

Each firearm has a different tracer color and duration. The shotgun draws a trail per pellet. Hit detection remains instantaneous. Incoming damage briefly reddens the screen edges, tilts the camera, moves the hand and lights up the health bar. A small red arrow points toward the attacker. The venom indicator above the health bar counts down until the slow ends.

Turn around at spawn and pass the supply kiosks to reach the 2F VIP shutters. Buy access with E at either stairway to open both routes to the lounge. The 3F POOL shutters on the far side of the lounge work the same way. Both upper floors have armor and ammo stations. Once a floor is open, infected can also use its stairways.

The eastern courtyard, VIP lounge and rooftop pool each extend into an east wing. Two wide passages connect each wing to the original floor, with cover between the routes. The rooftop terrace has an additional AMMO station at its far end. Look east from the courtyard or the rooftop to see the moon through the drifting clouds. The city skyline has animated windows, neon strips and blinking antenna lights.

The bar on the west side sells the shotgun. The eastern courtyard has a rifle. Open TECH near the DJ booth to reach the service passages. STOR loops through storage to the bar, and VOLT leads to the MOD and BLAST stations and the courtyard. Both sides of each shutter work. The nine-second breaks are a good time to shop.

| Slot or sign | Purchase | Cost |
| --- | --- | ---: |
| 1 | Lux pistol | Included |
| 2 / SHOT | Tidal shotgun | 850 |
| 3 / SMG | Static SMG | 620 |
| 4 / RIFL | Orbit rifle | 1300 |
| 5 | Shard blade | Included |
| ARMOR / E | Buy or upgrade to 50, 100 or 150 armor points. Each tier comes fully repaired. | 250 / 700 / 1200 |
| ARMOR / F | Restore all missing armor at the current tier | 2 per missing point |
| AMMO / E | Six spare magazines for the selected gun | 180 |
| AMMO / F | One grenade, up to four carried | 500 |
| DEFENSE | Turret kit | 1000 |
| DEFENSE | Barbed wire kit | 300 |
| MOD | Each level adds 46% of base damage. Guns also gain 50% of base magazine and reserve capacity. | 2000 / 5000 / 10000 |
| BLAST | Install a 15% chance for direct kills with the equipped weapon to explode | 1250 per weapon |
| Shutters | Open a route until the next run | 300–680 |
| 2F VIP / E | Open both stairways to the VIP lounge for this run | 450 |
| 3F POOL / E | Open both stairways to the rooftop pool for this run | 700 |

Find DEFENSE beside AMMO and ARMOR on the third-floor pool deck. Press E or R3 to open the shop. Select an item and press Enter, click it or press A to buy.

Carry kits to any floor or the boss arena. Press T for a turret or B for wire on clear ground in front of you. On Xbox use D-pad left or right. Club defenses stay in place during the boss fight. Arena defenses expire when you leave.

Face a deployed unit and press E (R3) to upgrade. Turret upgrades cost $1500 and $2500 and increase damage, range and firing speed. Wire slows and hurts passing enemies. Its upgrades cost $450 and $750, increase damage and restore durability to the new limit. Wire lasts 20, 35 or 55 hits. Press F (D-pad down) to restore worn or broken wire for $5 per missing hit.

BLAST works on firearms and the blade. The blast deals 55 damage at the center, falling to 18 at the edge of its 2.4 m radius. Walls and closed shutters block it. Only enemies take blast damage. Grenade, perk and blast kills cannot trigger the mod.

### Cash and difficulty

| Enemy | Cash | Score |
| --- | ---: | ---: |
| Clubgoer | $25 | 100 |
| Runner | $30 | 125 |
| Bouncer | $50 | 190 |
| Mage | $45 | 170 |
| Spider | $20 | 85 |
| Fan | $10 | 120 |
| Blaster | $55 | 195 |
| Saber | $55 | 190 |
| Hound | $35 | 145 |
| Octopus | $1,800 | 6,000 |
| DJ | $750 | 2500 |

A headshot kill adds $10 and 45 score. Clearing wave N pays $30 plus $5 per wave number and awards 75 plus 15 × N score. Spending only reduces the wallet. The scoring scale for local records stays the same.

Each wave through wave 10 adds 12% of base HP to non-boss enemies. Waves 11–30 add 15% of base HP per wave. From wave 31, the increase slows to 4% per wave. On Easy, a standard clubgoer starts at 66 HP and reaches 129 HP on wave 9 and 236 HP on wave 20.

Through wave 30, wave N schedules 5 + 3 × N enemies except for the boss encounters on waves 10, 15 and 20. Wave 30 has 95 enemies. Wave 31 jumps to 155, then each wave adds three more. Wave 80 has 302 mages. The HUD counts both live enemies and those still waiting to spawn.

The default limit is 90 live enemies. The first group arrives gradually. In waves larger than the active limit, every kill frees a slot for a replacement on the next physics tick, including multiple kills from one explosion. With 180 enemies remaining and a full crowd, 90 are active and 90 are waiting. Once the queue is empty, defeat all remaining enemies to start the break. The introductory mage and dragon encounters on waves 8 and 11 keep their limits of six and nine respectively.

Death or banking the score after the lunar finale records the score, highest wave, lifetime kills and completed runs. Restarting or abandoning a live run discards it. Records and settings are stored in `user://club.cfg`, normally `~/.local/share/neon-outbreak/club.cfg` on Linux, or under `$XDG_DATA_HOME/neon-outbreak/`.

MOD upgrades apply to the equipped item only. Tier 1 adds violet rails, tier 2 adds red-orange vents and tier 3 adds a mint-colored side module. The blade gets a reinforced guard, studs and a glowing groove. Each tier changes the attack sound and matches the firearm flash and tracer to its new color. The station shows the next magazine and reserve limits before purchase. Each upgrade supplies the extra rounds immediately. Reloading, ammo cases and AMMO stations use the upgraded capacities. DoubleShot still spends one round per pair at the normal firing rate.

| Magazine / reserve limit | Base | MOD 1 | MOD 2 | MOD 3 |
| --- | ---: | ---: | ---: | ---: |
| Lux | 12 / 72 | 18 / 108 | 24 / 144 | 30 / 180 |
| Tidal | 6 / 36 | 9 / 54 | 12 / 72 | 15 / 90 |
| Static | 32 / 192 | 48 / 288 | 64 / 384 | 80 / 480 |
| Orbit | 20 / 120 | 30 / 180 | 40 / 240 | 50 / 300 |

### Perk bar

Open **2F VIP** and head to the north wall of the east wing to find the **PERKS** counter. Press **E** to browse. Combat and cooldowns pause. Click a row or use W/S or the arrows with Enter to buy. Press Esc to return. Each perk can be bought once, all six stack, and a fresh run clears them.

| Perk | Cost | Effect |
| --- | ---: | --- |
| Jagger Fanta | 1500 | Adds 100 current HP and raises the regeneration cap to 200. |
| DoubleShot | 2000 | Two independent shots for one round, including double pellets for the shotgun. Does not affect the blade or grenades. |
| Fast Reload | 1000 | Halves reload time for all guns, including remaining time on a reload in progress. |
| Agility | 1000 | Increases movement speed by 25%, including while sprinting, crouching or aiming. |
| Spider Widow | 2500 | Instantly kills one enemy in contact before it hits. Other enemies within 4 m of the player take 20 damage and move 70% slower for 5 seconds. |
| Fire Slide | 2000 | Extends a slide from roughly 4 m to 8 m. Leaves flames for 2.6 seconds and kills enemies within 1.05 m at the finish. |

Fire Slide leaves a trail that deals 18 damage per tick every 0.22 seconds. Overlapping patches share a damage tick. The final blast spares the boss and respects walls.

Spider Widow webs follow affected enemies. Walls and closed shutters block the burst. Fireballs and spiders you jump over do not spend the charge. The badge below the floor indicator counts down 25 seconds from activation, then lights up again.

## Performance and display

| Preset | Internal world | Fragments per kill |
| --- | --- | ---: |
| Ultra Low | 320×180 | 1 |
| Low (default) | 480×270 | 4 |
| Medium | 640×360 | 8 |
| High | Native 16:9 play area | 14 |

The world uses nearest-neighbor scaling. The HUD and menus draw separately at window resolution. Individual resolution, effects, enemy cap, scanlines, FPS counter, VSync, frame limit, display mode, music, sound effects and sensitivity can be changed in Settings. Selecting a preset resets resolution, fragments and scanlines. **ENEMY LIMIT** is independent of the graphics preset. It defaults to 90 and can be reduced to improve performance. Lowering the cap leaves current enemies alive and holds new spawns until a slot opens. Start with Low at 60 FPS. Try Ultra Low and a 30 FPS cap for slower systems.

## Benchmark

Choose **Benchmark** on the title screen or run the command below. The command-line run exits after writing the results. Use a real graphical session. Turn off VSync and the FPS cap in Settings to measure uncapped throughput.

```bash
./run.sh --benchmark
# Or with an exported executable
./build/neon-outbreak.x86_64 -- --benchmark
```

Each stage starts a new crowd of 10, 25 or 50, overriding the play cap. The routes cover the dance floor, VIP east wing and rooftop pool. The invulnerable player slides, leaves fire, takes simulated hits and alternates pistol tracers with the Super Speaker. Dragons use breath indoors and projectiles outdoors. The report includes the zone and dragon count for each stage. Each stage allows 1.5 seconds of warmup and measures approximately eight seconds. The latest report replaces `user://benchmark.json`. The absolute filename is printed on success.

- Average FPS is frame count divided by wall time. Minimum FPS is the reciprocal of the slowest measured frame interval. Mean, median, 95th percentile, 99th percentile and worst intervals are in milliseconds.
- Peak sampled process RSS comes from Linux `/proc/self/status` roughly four times a second. Divide KiB by 1024 for MiB. Zero indicates no sample. Godot static memory may read zero in release builds.
- Mean simulation step measures elapsed CPU-side time around navigation and crowd updates. The draw count is a final-frame sample. These are partial diagnostics. Use the Godot profiler and a GPU profiler for detailed utilization.
- The report includes processor, graphics adapter, OS, engine, viewport size and limiter settings. Repeat across presets on the same hardware. Benchmark attacks keep the crowd alive for consistent enemy counts.

## Tests and Linux export

```bash
python3 tests/check.py
./run.sh --smoke
./run.sh --export
./build/neon-outbreak.x86_64
```

The first check uses only Python's standard library. It verifies map connectivity, spawn clearance, a queue model, station tables and resource consistency. The Godot smoke test imports the project, runs headlessly, and checks the actual game modules for collision, purchases, doors, damage, reload, queueing, restart, viewport sizes and crowd updates. It checks armor purchase, upgrades, repairs, health regeneration, supply collection and expiry. It also checks aim transitions, sight alignment, zoom reset and reload behavior. It verifies enemy pursuit between floors, stair clearance, projectile behavior, damage reactions and recovery from bites. It also checks special wave rosters, boss phase gates, dance duration, blocked actions, projectile cover and return to the club. It does not measure rendering performance.

For export, install the release templates matching the exact Godot editor version using **Editor → Manage Export Templates**. A matching local TPZ archive can be installed offline. The Linux preset embeds the project pack in one x86_64 executable. The launcher prints its size. Distribute the executable with its executable permission intact and include the applicable Godot engine and third-party license notices when redistributing.

## Code and assets

Start at [game.gd](scripts/game.gd) for the run lifecycle or [Club Nova's map.gd](scripts/maps/club_nova/map.gd) for the map's components. Paths below are relative to `scripts/`.

| Directory | Responsibility |
| --- | --- |
| `core/` | Settings, saves, difficulty, controller input, audio and benchmark |
| `gameplay/` | Player, weapons, effects, interactions, economy, perks, defenses and drops |
| `ui/` | Menus, HUD, gallery, music selection and profiles |
| `maps/club_nova/` | Map components, wave progression in `waves.gd` and presentation in `show.gd` |
| `maps/club_nova/world/` | Floor plan, routing, doors, DJ, club geometry and shaders |
| `maps/club_nova/enemies/` | [Species, stats and sprites](scripts/maps/club_nova/enemies/roster.gd), behavior, spawn selection, sprite scene and pool |
| `maps/club_nova/bosses/dead_air/` | Wave 10 arena, attacks and motorcycle chase |
| `maps/club_nova/bosses/marshal/` | Wave 15 Matrix encounter, agent phases, world and HUD |
| `maps/club_nova/bosses/octopus/` | Wave 20 lunar mission, invasion, terrain and HUD |
| [`maps/de_dust_2x2/`](scripts/maps/de_dust_2x2/map.gd) | District grid, generated geometry, atlas and sky in `world/`, wave director, `enemies/roster.gd` and `bosses/warden.gd` |

For a new playable map, create a sibling directory under `scripts/maps/` with its own `map.gd`, world, waves, enemy roster and boss encounters. Wire the selection into `ui/ui.gd` and the run lifecycle in `game.gd`. Club Nova’s three boss areas belong to the same run. Marshal uses the boss sprite slot and sets phase-specific stats in `matrix.gd`. Keep existing species IDs stable because combat, sound and the gallery use them. Art and sound files remain under `art/` and `sound/` alongside their import metadata.

Club Nova uses 1 m cells with 2,082 walkable cells including the gate thresholds. Smooth collision ramps follow the four flights of steps between elevations 0, 4 and 8 m. Sight and attack rays check floor and ceiling clearance. A shared distance field updates when the player enters a new cell or a gate opens. Near and far enemies reconsider steering at different intervals. One quarter of the crowd recomputes separation per physics step. The pool holds 90 sprites, reusing the oldest fading sprite when a replacement needs its slot. A single MultiMesh supplies contact shadows. The club uses batched static surfaces for each floor and the stairs plus separate shutters, vertex tinting and a 32×32 tile atlas. There are no dynamic lights or real-time shadow maps.

Original PNGs and mono Vorbis audio are already included. Optional regeneration from the project root uses `python3 tools/art.py` with Pillow and `python3 tools/audio.py` with NumPy and FFmpeg with libvorbis. Rebuild the DJ with `python3 tools/dj_art.py` and the bartender, badges and web with `python3 tools/perk_art.py` (Pillow). Rebuild the boss, fans, dance hands and projectiles with `python3 tools/encore_art.py` (Pillow). Run `python3 tools/speakers.py` with Pillow for the animated cones and `python3 tools/overdrive.py` with NumPy and FFmpeg for the boss track and seven enemy calls. Run `python3 tools/dragons.py` to generate the five flying sprites and `python3 tools/breakbeat.py` for Static Riot, the dragon cue and the dragon call. Rebuild wave 15 with `python3 tools/matrix_art.py` (Pillow) and `python3 tools/matrix_audio.py` (NumPy, FFmpeg with libvorbis and Flite). Those tools are unnecessary for gameplay or export.

For a sprite redesign, replace the corresponding transparent RGBA PNG at the same path. Standard enemies use four 48×64 frames in one row. See [the sprite guide](SPRITE_REDESIGN.md) for boss and dragon sizes. Each regular firearm in `art/weapons/` is 1024×120 px with eight 128×120 aim poses in one row. The blade uses a single 128×120 frame and the RPG uses one 128×96 frame. Run `./run.sh --source` to see the updated assets. The art generator overwrites these PNGs.

## Validation status and limitations

The expanded map and combat smoke tests ran in Godot 4.7.1 on Fedora Linux 45 x86_64 with an Intel Core i7-8750H and 15 GiB reported RAM. The 10/25/50-enemy benchmark also ran headlessly with the six regular wave species. No graphical display or GPU was available to the testing environment. Headless runs exercise simulation and reporting only. Graphical playtesting, export size and performance on the i3-6100U / HD 520 target remain unverified.

The three levels use a continuous stepped layout. No walkable floor overlaps another in the horizontal grid. Movement uses smooth ramps over visual treads and obstacle collision uses full grid columns, including around palms and crates. Crowds use soft separation and can overlap in tight spaces. Sound effects use a shared non-spatial mix. The HUD uses a fixed 16:9 composition with letterboxing on other aspect ratios.
