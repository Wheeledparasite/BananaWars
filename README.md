# Banana Wars

**Port Plátano** is a free-for-all on a banana shipping dock at sunset. Host a six-player room, join a friend by address, or play solo against one to five bots. Everyone uses the same movement, weapons, peel damage, juice trails and respawns. The first banana to reach the kill limit wins.

## Play

Run `build/BananaWars.exe` with the Windows build, or import `project.godot` into [Godot 4.8 stable](https://godotengine.org/download/archive/4.8-stable/) and press **F5**. Press **Enter** to play. A new profile starts with three bots, regular difficulty and a target of ten kills.

**Match Setup** configures solo play with one to five bots, three skill levels, a limit of 5, 10, 15 or 25 kills and a choice of starting weapon. **Settings** controls master and music volume, mouse sensitivity, Y inversion, fullscreen, pixel resolution and film grain. Both menus save to `user://pier.cfg`. Use the mouse or W/S and A/D to navigate. Enter confirms and Esc goes back.

## Start a match with friends

Use the same build on every computer. The host plays in the match and keeps the game open.

1. On the title screen, pick your starting weapon with A/D. Select **Multiplayer**. Optionally enter a callsign and press Enter.
2. The host selects **Host Lobby**, sets bot skill and kill limit, and shares the address. **Copy LAN IP** copies the local address and UDP port. If multiple network adapters are active, check that the address belongs to the network you share with your friends.
3. Each guest selects **Multiplayer → Address**, types or pastes the host address, presses Enter, and selects **Join Lobby**. A bare address uses port 27880. To test on a single PC use `127.0.0.1`.
4. The host selects **Start Match**. Bots take every vacant seat. Guests who join during play take over a bot's position and score. A departing guest leaves a bot behind.
5. At the final scoreboard the host can select **Lobby** to keep the group together for another round. Esc opens a local menu during multiplayer. Other players keep moving. Closing the host ends the session.

This build uses [Godot's ENet multiplayer](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html) over **UDP 27880**. For different networks, use a shared virtual LAN or a host address reachable from outside the host's network. The LAN address is for peers on that network. A router or firewall may block direct incoming internet connections. No relay, matchmaking service, password, or host migration is provided. Use a trusted group. The game does not configure your router or firewall.

## Controls

| Input | Action |
| --- | --- |
| WASD | Move. Running forward builds speed while the gun is lowered. |
| Alt | Hold to walk |
| C or Ctrl | Slide at speed. Hold in the air to slide on landing. |
| Space | Jump once. Hold toward low cover to vault. |
| Mouse | Aim |
| Left / right mouse | Fire or swing / aim over the shoulder |
| Q | Swap shoulders |
| 1–9, 0 or wheel | Change weapon |
| R | Reload. A trigger press can interrupt an early reload if you still have ammo. |
| E | Pick up nearby cargo or put it down. Left click launches it toward your crosshair. |
| G | Lob a bouncing timed grenade |
| B | Toss a sticky bomb. Press B again to detonate it. |
| Tab | Hold for kills, deaths and trips |
| Esc | Pause, resume or back out of a menu |
| M / F11 | Mute / toggle fullscreen |

## Fight from the floor

Each banana has five peel segments. A hit exposes the fruit, reduces grip and knocks you off your feet. A hard shot can take several segments. The last one leaves a dead peel skidding across the dock. You respawn after three seconds with a full peel and a short shield that ends when you shoot.

- **Keep shooting.** The torso tumbles and the feet swing independently. The camera stays upright and the hands track the crosshair. You can swap weapons, reload and return fire. WASD gives a weak rolling push. The yellow bar shows when you will stand up.
- **Cut across a rival's path.** Hits leave a trail of banana juice that lasts about five seconds. A hit opens a hole in the skin that drips as you move. Your own juice is gold and safe for you. Other trails use the rival’s color. Other bananas take a tumble without losing peel, and you earn a trip on the scoreboard. With two peel segments or fewer, running fast keeps laying juice.
- **Watch the grip meter.** The less peel you have left, the longer you coast. Allow room to stop before you leave cover. Successive hits can shove you around during a roll without resetting the recovery timer.

| Slot | Weapon | Use |
| --- | --- | --- |
| 1 | Bananikov | Automatic rifle with a curved banana magazine. Short bursts keep the spread down. |
| 2 | Double Split | Two shells. Closing the distance puts more pellets on target. |
| 3 | Bunch Bomb | Launches an explosive bunch. Solid cover can absorb a blast until it breaks. |
| 4 | Long Peel | Scoped rifle with a slow follow-up shot. Aim high for extra damage. |
| 5 | Peel Hook | Curved blade for close fights. |
| 6 | Plantain 9 | Compact automatic with high spread and a 38-round magazine. |
| 7 | Big Bruiser | Heavy six-shot revolver. |
| 8 | Pulp Hose | Sprays sticky juice across the ground, even on a miss. |
| 9 | Lob Star | Arcing shells can bounce once off the floor. |
| 0 | Bank Shot | Bank rounds off hard surfaces to hit around corners. |

## Port Plátano

The dock spans 104 × 84 game units. Use the yellow launch strips to cross the outer lanes, run up the freight ramps or take a moving lift to a bridge. Hold Space while jumping toward a reachable edge to vault. On the minimap, colored dots show supplies. Larger rival dots appear briefly after a shot.

- Throw a red drum to start a chain reaction. Juice tanks leave traps. Cable reels hit hard and bounce. Banana boxes travel farther.
- Grenades bounce until the fuse expires or they hit a player. A remote bomb sticks on contact. A close blast can breach a cargo container, destroy market stalls and forklifts, or splinter a stack of crates. Destroyed cover stays gone until the next round.
- Green cases repair one peel segment. Orange cases resupply explosives. Blue cases block one hit for up to 19 seconds. Cases refill after 16 seconds.

## Project notes

The project uses Godot's Compatibility renderer with 90 Hz physics and interpolation. The 3D image gets stepped lighting, dark edges, a dithered palette and optional grain. Resolution presets sample the scene at 270, 360 or 540 lines, or at native resolution. The interface stays sharp.

The character uses the Godot 3 player's original `src/Player/BananaPlayer/BananaMan 2.0.obj` and `BananaMan 2.0 skin.png`. The rig preserves the source triangles and UVs. It attaches articulated limbs, curling peel strips, shoes and gloves, and drives the torso with angular velocity, ground contact and spring forces. A separate collision volume follows the fallen body for shot detection. The landing illustration and pixel weapon artwork in `gfx/references/` come from the original Banana Wars concept art.

The host simulates the fighters, bot decisions, collisions, explosives, peel damage, scores and respawns. Guests submit controls for their assigned seat. The host sends pose and moving-object snapshots at 30 Hz, including the tumble orientation and both feet. Reliable messages carry world changes and match transitions. A live join receives broken cover, cargo, supply timers, wounds and surviving trails.

| File | Purpose |
| --- | --- |
| `scenes/Main.tscn`, `src/World.gd` | Match state, roster, spawns, scores, projectiles and juice |
| `src/Session.gd` | ENet lobby, roster, peer assignment, round messages and replication |
| `src/Cargo.gd`, `src/Trails.gd` | Throwables, blast damage, supplies and connected juice trails |
| `src/Player/BananaPlayer/BananaPlayer.gd` | Inputs, movement, camera, weapons, health and recovery |
| `src/Player/BananaPlayer/Bot.gd` | Targeting, navigation, strafing and bursts |
| `src/Player/BananaPlayer/BananaRig.gd`, `Limbs.gd` | Source mesh, procedural animation, hand targets and tumble physics |
| `Models/Weapons/Arsenal.gd` | Weapon models, actions, timing and damage |
| `src/Pier.gd`, `src/Art.gd`, `src/shaders/` | Dock, cover, props, lighting and screen effects |
| `src/HUD.gd`, `src/Brand.gd`, `src/Sound.gd` | Menus, match display, title lettering and audio |

With the Godot executable on your PATH, run the following from the project root.

```sh
godot --headless --import
godot --headless --fixed-fps 90 --script res://tests/arena_smoke.gd
godot --headless --fixed-fps 90 --script res://tests/movement.gd
godot --headless --fixed-fps 90 --script res://tests/bot_match.gd
godot --headless --fixed-fps 90 --script res://tests/harbor.gd
```

On Windows, `./tests/network.ps1 -Godot 'path/to/godot_console.exe'` starts separate headless host and client processes, checks a live join and rematch, then tests all six seats over loopback. The script prints the directory holding the logs.

For a Windows build, install the matching export templates and use the **Windows Desktop** preset. It embeds the game in a single x86-64 executable. The original 2D minigame remains available separately in the editor. Open `scenes/2D_MiniGame.tscn` and press F6.

## Contributing

Start with the current [main branch](https://github.com/Wheeledparasite/BananaWars), create a branch for your change, test it, and open a pull request for review. See the [issue tracker](https://github.com/Wheeledparasite/BananaWars/issues) for tasks.

The project license is in [LICENSE.md](LICENSE.md). The [Lilita One](gfx/fonts/lilitaone-OFL.txt) and [Barlow](gfx/fonts/barlow-OFL.txt) font licenses are included with the fonts.
