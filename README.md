# Banana Wars

Slip. Grab. Zap. Throw your friends. **Banana Wars** is a fast physics brawler for one to eight bananas. Slide down syrup, bowl people over, yank cargo out of the air with lightning, cast spells and hurl a downed rival off the map. Host a room, join a friend with a room code, or play against bots.

## Play

Run `build/BananaWars.exe` with the Windows build, or import `project.godot` into [Godot 4.8 stable](https://godotengine.org/download/archive/4.8-stable/) and press **F5**. Press **Enter** to play. On the title screen **A/D** changes the weapon, **H** the hat and **N** the map.

**Match Setup** picks one to seven bots, three skill levels, the map, the mode, the score limit, chaos events, your hat and your starting weapon. **Settings** covers volume, music, mouse speed, Y inversion, fullscreen, graphics quality, screen shake, a retro filter and voice chat. Both save to `user://pier.cfg`.

| Mode | How to win |
| --- | --- |
| Peel-Out | First to the kill limit. |
| Golden Bunch | Hold the golden bunch. Every second you carry it is a point. |
| Hot Banana | Touch somebody to pass it on before it pops. Everyone else scores. |

With **chaos events** on, the match changes the rules every so often: moon gravity, a juice flood, giant bananas, a fruit storm, turbo or a thunderstorm.

## Play with friends

Everybody needs the same version of the game. The host plays in the match and keeps the game open.

1. Select **Multiplayer → Host Room**. A **room code** appears. **Copy Room Code** puts it on the clipboard.
2. Send the code to your friends. They select **Multiplayer → Room Code**, type or paste it, and press Enter.
3. Select **Start Match**. Bots take every empty seat. Friends who join late take over a bot's position and score, and the code stays on the pause screen for them.
4. At the final scoreboard the host can select **Lobby** to keep the group together. Closing the host's game ends the session.

The game tries the same Wi-Fi first, whatever the code looks like. For friends elsewhere there are two routes.

| Code | Route | Needs |
| --- | --- | --- |
| `KRTZM` | Through your room server. Players never see each other's IP. | A room server, set up once by whoever ships the game. See below. |
| `DTZC-4442` | Straight to the host. The game asks the host's router to open a UDP port with UPnP, and closes it when the host leaves. | A router that allows UPnP and an internet provider that gives the host a public address. The code contains the host's IP, so share it only with friends. |

If neither route is available the lobby says so and gives a five-letter code that works on the same Wi-Fi. Turn **Internet Play** off to keep a room on your own network and leave the router alone. An IP address or `IP:port` also works in the code box. Rooms use UDP 27880, and UDP 27881-27884 to find each other on Wi-Fi. There is no password, kicking or host migration.

### Run a room server

`server/relay.py` hands out codes and passes packets between players. The match still runs on the host's computer. It needs Python 3.8 or newer and a machine with a public address, such as a small rented Linux server.

1. Copy `server/relay.py` to the machine and allow **TCP 27890** and **UDP 27900-28411** through its firewall.
2. Start it. To keep it running after a restart, put it in a service such as `/etc/systemd/system/bananawars.service`, then run `systemctl enable --now bananawars`:

   ```ini
   [Unit]
   After=network-online.target

   [Service]
   ExecStart=/usr/bin/python3 -u /opt/bananawars/relay.py
   Restart=always
   DynamicUser=yes

   [Install]
   WantedBy=multi-user.target
   ```

3. Put its address in `project.godot` and export the game again. Every copy of that build then gives out five-letter codes.

   ```ini
   [banana_wars]

   room_server="rooms.example.com"
   ```

To try a server without exporting, start the game with `-- --room-server=ADDRESS`. In testing a guest used about 56 KB/s, so a full room moves roughly 1.4 GB an hour in each direction. If the server goes down, new hosts fall back to the other routes. Guests who were connected through it lose their connection.

## Controls

| Input | Action |
| --- | --- |
| WASD | Move. Steer a slide with A/D. |
| Alt | Hold to walk |
| C or Ctrl | Slide. Hold in the air to slide on landing. |
| Space | Jump. Jump out of a slide to keep the speed. Hold toward low cover to vault. Mash it to wriggle out of somebody's grip. |
| Mouse | Aim |
| Left / right mouse | Fire or swing / aim over the shoulder |
| Q | Swap shoulders |
| 1–9, 0 or wheel | Change weapon |
| R | Reload. A trigger press can interrupt an early reload if you still have ammo. |
| E | Zap and grab cargo from up to 14 metres, or a downed banana up close. E drops it. Left click throws it. |
| F | Cast your spell |
| T | Dance |
| V | Hold to talk. Voices fade with distance. |
| G | Lob a bouncing timed grenade |
| B | Toss a sticky bomb. Press B again to detonate it. |
| Tab | Hold for the scoreboard |
| Esc | Pause, resume or back out of a menu |
| M / F11 | Mute / toggle fullscreen |

Gamepads work too: left stick moves, right stick aims.

## Speed

- **Slopes are engines.** A slide gains speed downhill, and syrup and juice barely slow it down. Leave a crest fast and you fly.
- **Above 12 m/s you are a bowling ball.** The speed arc under the crosshair says **BOWLING**. Hit people.
- **Rails** carry you along at speed. Land on one to ride, jump to leave.
- **Launch strips and whipped cream** throw you across the map. So does your own explosive: a blast at your feet launches you without costing any peel.
- **Edges are real.** Falling off costs a life, and whoever hit, bowled or threw you in the last six seconds takes the credit.

## Spells

Walk through a spinning orb to roll a spell and press **F** to cast it. The further behind you are, the better your odds of a strong one.

| Spell | Effect |
| --- | --- |
| Thunderpeel | Lightning that jumps between nearby bananas. |
| Black Hole Smoothie | Drags everyone and everything in, then pops. |
| Big Banana | Nine seconds as a giant who tramples people. |
| Comet Slide | A flaming slide that knocks over whatever it touches. |
| Juice Tsunami | A rolling wall of juice that sweeps people away. |
| Moon Juice | Ten seconds of floating. |
| Switcheroo | Trade places with somebody. Best while falling. |

## Fight from the floor

Each banana has five peel segments. A hit exposes the fruit, reduces grip and knocks you off your feet. A hard shot can take several segments. The last one leaves a dead peel skidding across the dock. You respawn after two seconds with a full peel and a short shield that ends when you shoot.

- **Keep shooting.** The torso tumbles and the feet swing independently. The camera stays upright and the hands track the crosshair. You can swap weapons, reload and return fire. WASD gives a weak rolling push. The yellow bar shows when you will stand up.
- **Cut across a rival's path.** Hits leave a trail of banana juice that lasts about five seconds. A hit opens a hole in the skin that drips as you move. Rivals who run through it take a tumble and you earn a trip on the scoreboard. **Slide** through juice instead and it becomes a speed boost, whoever spilled it. With two peel segments or fewer, running fast keeps laying juice.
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

## Maps

- **Sundae Summit** is a 196 × 132 bowl of ice cream. Syrup rivers spiral down from Cherry Peak, and the rim is a long way up.
- **Golden Peel Temple** is a floating marble temple 172 across. Four gates hang around a central court, joined by juice rivers and gilded rails, with nothing underneath.
- **Port Plátano** is the original dock, 104 × 84, with rails, bouncers and launch strips added. Juice floods turn the whole deck slick.

Cargo is physical everywhere.

- Throw a red drum to start a chain reaction. Juice tanks leave traps. Cable reels hit hard and bounce. Giant cherries roll and marshmallows bounce.
- Grenades bounce until the fuse expires or they hit a player. A remote bomb sticks on contact. On the dock, a close blast can breach a container or splinter a stack of crates.
- Green cases repair one peel segment. Orange cases resupply explosives. Blue cases block one hit for up to 19 seconds. Cases refill after 14 seconds.

## Project notes

The project uses Godot's Forward+ renderer with 90 Hz physics, interpolation and Jolt. It falls back to the Compatibility renderer on hardware without Vulkan or Direct3D 12. The camera moves on every rendered frame, so aiming follows the monitor and not the physics rate. The image is drawn at native resolution with MSAA. Scenery is merged into a few large meshes per map at load, and particles and lightning are computed in shaders. **Settings → Retro Filter** brings back the pixel look.

The character uses the Godot 3 player's original `src/Player/BananaPlayer/BananaMan 2.0.obj` and `BananaMan 2.0 skin.png`. The rig preserves the source triangles and UVs. It attaches articulated limbs, curling peel strips, shoes and gloves, and drives the torso with angular velocity, ground contact and spring forces. A separate collision volume follows the fallen body for shot detection. The artwork in `gfx/references/` is the original Banana Wars concept art.

The host simulates the fighters, bot decisions, collisions, explosives, peel damage, scores and respawns. Guests submit controls for their assigned seat and predict their own movement, so it responds at once and then blends towards the host's answer. The host sends pose and moving-object snapshots at 30 Hz, including the tumble orientation and both feet. Reliable messages carry world changes and match transitions. A live join receives broken cover, cargo, supply timers, wounds and surviving trails.

| File | Purpose |
| --- | --- |
| `scenes/Main.tscn`, `src/World.gd` | Match state, roster, spawns, scores, projectiles and juice |
| `src/Session.gd` | ENet lobby, roster, peer assignment, round messages and replication |
| `src/Rooms.gd`, `server/relay.py` | Room codes, finding hosts, router ports and the room server |
| `src/Cargo.gd`, `src/Trails.gd` | Rigid body props, grabbing and throwing, blasts, supplies and juice |
| `src/Magic.gd`, `src/Party.gd` | Spells and orbs, modes and chaos events |
| `src/Voice.gd`, `src/Hats.gd` | Proximity voice chat and hats |
| `src/Arena.gd`, `src/maps/`, `src/Pier.gd` | Shared map toolkit, the two new maps and the dock |
| `src/Fx.gd` | Particles, lightning, shockwaves and tethers |
| `src/Player/BananaPlayer/BananaPlayer.gd` | Inputs, movement, camera, weapons, health and recovery |
| `src/Player/BananaPlayer/Bot.gd` | Targeting, navigation, strafing and bursts |
| `src/Player/BananaPlayer/BananaRig.gd`, `Limbs.gd` | Source mesh, procedural animation, hand targets and tumble physics |
| `Models/Weapons/Arsenal.gd` | Weapon models, actions, timing and damage |
| `src/Art.gd`, `src/shaders/` | Mesh building and baking, materials, sky and screen effects |
| `src/HUD.gd`, `src/Brand.gd`, `src/Sound.gd` | Menus, match display, title lettering and audio |

With the Godot executable on your PATH, run the following from the project root.

```sh
godot --headless --import
godot --headless --fixed-fps 90 --script res://tests/arena_smoke.gd
godot --headless --fixed-fps 90 --script res://tests/movement.gd
godot --headless --fixed-fps 90 --script res://tests/bot_match.gd
godot --headless --fixed-fps 90 --script res://tests/harbor.gd
godot --headless --fixed-fps 90 --script res://tests/maps.gd
godot --headless --fixed-fps 90 --script res://tests/chaos.gd
godot --headless --fixed-fps 90 --script res://tests/rooms.gd
python3 -m unittest server/test_relay.py
```

On Windows, `./tests/network.ps1 -Godot 'path/to/godot_console.exe'` starts separate headless host and client processes, checks a live join and rematch, joins a room by its code, then tests all eight seats over loopback. The script prints the directory holding the logs.

For a Windows build, install the matching export templates and use the **Windows Desktop** preset. It embeds the game in a single x86-64 executable. The original 2D minigame remains available separately in the editor. Open `scenes/2D_MiniGame.tscn` and press F6.

## Contributing

Start with the current [main branch](https://github.com/Wheeledparasite/BananaWars), create a branch for your change, test it, and open a pull request for review. See the [issue tracker](https://github.com/Wheeledparasite/BananaWars/issues) for tasks.

The project license is in [LICENSE.md](LICENSE.md). The [Lilita One](gfx/fonts/lilitaone-OFL.txt) and [Barlow](gfx/fonts/barlow-OFL.txt) font licenses are included with the fonts.
