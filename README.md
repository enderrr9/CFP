# CFP

A first-person camera for Roblox. You can look around smoothly, glance sideways without turning your body, and it comes with a small crosshair, action icons and a settings menu for players.

![Settings menu](assets/screenshots/settings-menu.jpg)

## Install

1. Download **[CFP.rbxm](CFP.rbxm)**.
2. In Roblox Studio, right-click **ServerScriptService** and choose **Insert from File...**, then pick `CFP.rbxm`.
3. Press Play.

That's it. When the game starts, the `CFP` folder puts each part where it belongs (ReplicatedStorage, StarterGui, StarterPlayerScripts). It won't overwrite anything you already have with the same name; it skips that part and prints a warning instead.

If you'd rather place things yourself, move the parts out of the folder:

| In the CFP folder | Move it to |
|---|---|
| `Shared` (rename it to `CFP`) | ReplicatedStorage |
| `Client/CFP` | StarterPlayer > StarterPlayerScripts |
| everything in `Interface` | StarterGui |
| `CFPServer` | ServerScriptService |

Then delete the `Installer` script.

## Controls

| Action | Keyboard / mouse | Controller |
|---|---|---|
| Look around without turning (free look) | hold Left Alt | R3 |
| Sprint | hold Left Shift | L3 |
| Crouch | hold C or Left Ctrl | B |
| Peek left / right | hold Q / E | D-pad left / right |
| Zoom | hold right mouse button | L2 |
| Settings menu | M, or the gear button top right | Select |

## Features

- Smooth mouse look with head bob, strafe tilt, landing dip and light breathing sway
- Free look: turn your head up to 135° while your body keeps facing forward
- Your body turns to follow the camera on its own when you walk or look far enough
- Camera follows your real head position, so animation packs line up
- Sprint, crouch, peek and zoom, each with its own smooth transition
- Other players see your head turn and your body lean when you peek
- Zoom blurs everything that isn't in focus and darkens the screen edges
- Camera pulls back when you face a wall so it never clips through
- Camera shake you can call from your own scripts
- Small crosshair that spreads when you move and fades during free look
- Action icons in the bottom left show what you're doing (sprinting, crouching...)
- Settings menu: sensitivity, field of view, head bob, crosshair size/color and more, saved per player
- Keyboard and controller support; on phones you can look around by dragging
- Built and tested on R15 avatars (R6 should work but is less tested)

## Customizing

Every script starts with a `Settings` table. Change the values there.

| Script | Where it ends up | What it controls |
|---|---|---|
| `CFP` | StarterPlayerScripts | camera, keys, speeds, bob, sway, peek, zoom, shake, head turn |
| `CrosshairSettings` | StarterGui > Crosshair | crosshair look |
| `IndicatorSettings` | StarterGui > Indicators | action icon size, position, colors |
| `ZoomEffectSettings` | StarterGui > ZoomEffects | zoom blur and dark edges |
| `MenuController` | StarterGui > CFPMenu | menu key, switch and slider colors |

The menu and other GUIs are normal GUI objects in StarterGui, so you can restyle them in Studio. Keep the object names and the attributes on each menu row, because the scripts look for them.

## Camera shake

From any LocalScript:

```lua
game.ReplicatedStorage.CFP.Shake:Fire(1, 0.5)
```

From the server:

```lua
game.ReplicatedStorage.CFP.ShakeRemote:FireClient(player, 1, 0.5)
game.ReplicatedStorage.CFP.ShakeRemote:FireAllClients(1, 0.5)
```

The first number is strength (1 is a solid hit), the second is how long it lasts in seconds.

## Things to know

- **Walk speed:** sprint and crouch set the player's `WalkSpeed`. If another script also sets it, set `ControlWalkSpeed = false` in `CFP`.
- **Saving settings** uses a DataStore. It works in a live game. To test it in Studio, turn on Game Settings > Security > Enable Studio Access to API Services.
- **Shadows:** a hidden head can't cast a shadow in Roblox. Turning on `KeepShadows` shows the head and hair only when they're off screen, so the shadow stays. It isn't perfect, so it's off by default.
- **Icons:** the menu, icon and vignette images are already uploaded to Roblox and linked by asset ID. The original PNGs are in [assets/icons](assets/icons) if you want to upload your own copies.
- **Player attributes** you can read from your own scripts: `CFPFreeLook`, `CFPSprint`, `CFPCrouch`, `CFPPeek` (-1, 0, 1), `CFPZoom`, `CFPMenuOpen`.

## Source

The scripts are in [src](src) as plain text so you can read them on GitHub. `CFP.rbxm` contains the same scripts plus the GUIs.

## License

MIT, see [LICENSE](LICENSE).
