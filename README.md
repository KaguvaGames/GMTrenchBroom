# GMTrenchBroom

![A cathedral at evening, one .map file](docs/cathedral.jpg)

Levels made with the free editor [TrenchBroom](https://trenchbroom.github.io), in GameMaker. Build rooms, stairs and doors with the mouse, place your own GameMaker objects among them, save, and walk through it. Every function starts with `trenchbroom_`.

- **Reads `.map` files** as they are: Standard, Valve 220 and Quake 3 formats, boxes of any shape, curved patches, entities with all their properties, groups and layers. Nothing to compile first. Textures lie exactly as the editor shows them.
- **Your objects in the editor:** one line writes TrenchBroom's game configuration from your project. Objects and their Variable Definitions appear in the editor; in the game they become instances with the variables set, and a button already knows its door.
- **Draws the level** with one simple shader: textures, light of lamps, sun and sky with shadows baked into one picture, fog, glass, water, fences.
- **Solid:** a walker that slides, climbs steps and rides lifts; exact rays and pushes.
- **Doors, lifts, triggers** move with one function.
- **Build while the game runs:** save in the editor and the running game shows it (Windows, macOS, Linux).
- **A compact file** for the finished game, with shapes and light worked out.
- **Bridges** to GMRender3D (better graphics) and GMJolt (physics), if you use them. Neither is needed.

It is all GML and three shaders: no native library to build for each platform.

```gml
// Create
level = trenchbroom_load("levels/house.map");
trenchbroom_spawn(level);
player = new TrenchBroomWalker(level, 0, 0, 10);

// Step
player.move(speed_x, speed_y, delta_time / 1000000);

// Draw
trenchbroom_camera(player.x, player.y, player.z + 50, yaw, pitch);
trenchbroom_draw(level);

// Clean Up
trenchbroom_free(level);
```

**Start here:** [from an empty editor to walking in GameMaker in 10 minutes](docs/GUIDE.md). All functions: [docs/API.md](docs/API.md).

## When to use it

**A good choice for:**

- 3D levels with rooms, stairs, doors and lifts, built with the mouse in the free TrenchBroom editor.
- Placing your own GameMaker objects in a 3D level, with their variables set in the editor.
- 3D games without a physics engine: a walker, lifts, triggers and shadows baked into the level are included.

**Better with something else:**

- 2D levels: use GameMaker's room editor, or GMTiled and GMLDtk for free outside editors.
- Wide open landscapes: GMTerrain is made for hills and streams the land while the player walks.
- Levels built from detailed, rounded models: make them in Blender and bring them in with GMBlender or GMglTF.

## The demo

Open `source/GMTrenchBroom_gml/GMTrenchBroom.yyp` and run it. A small house: a hall, stairs, a door with a button, a lift, a pool behind glass, a garden, lamps and coins. Its level is `datafiles/levels/house.map`.

| | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Walk | W A S D, or the up and down arrows | left stick | drag on the left half |
| Look | drag with the mouse; left and right arrows, Page Up and Page Down | right stick | drag on the right half |
| Jump, press | Space, E | A, X | buttons on the screen |

A second level, `datafiles/levels/cathedral.map`, is the picture above: a cathedral of 1,558 brushes (15,892 triangles) with arches, columns, coloured windows and 0.15 s of baked light. On a Mac mini (M1) it loads in 1.8 s. `tools/make_cathedral_map.py` writes it, and it opens in the editor like any other level. The glow around the windows is the demo's own shader. Start the demo with `GMTRENCHBROOM_SHOW=1` to save the walk through it as pictures.

![The castle of the demo, a level of 953 brushes](docs/castle.jpg)

Two more levels, from `tools/make_castle_maps.py`:

- `castle.map`: a castle on a rock in the sea at sunset, 953 brushes. The red button beside the gate pulls it up, and a lift goes to the roof of the keep.
- `forge.map`: a hall over a lake of lava with sliding stones and turning blades. Stone golems sleep in its niches and walk after you when you come near. They are brushes too, and can be changed in the editor like a door: body, head, arms and legs are brush entities, and `obj_tb_golem` moves them with `trenchbroom_entity_move`.

**Build** (key B) lets any level put itself together block by block; then its lamps go on. **Next level** (key N) goes round the four levels. Sky, sea, lava, dust and the flying blocks are the demo's own shaders (`scr_demo_build`), not part of GMTrenchBroom: copy what you like.

The buttons at the top switch the light, fly, show numbers, and (on a computer) set up TrenchBroom for this project.

## Tested

The self-test checks shapes, texture places, hidden sides, entities, collision, walking at 30, 60 and 144 steps a second, broken files, reloading, pictures, the baked light against rays, and the compact file. What must come out was worked out by a separate Python program. Numbers that must be equal everywhere are added up to one checksum.

| Platform | Passed | Failed | |
|---|---|---|---|
| Windows 11 | 410 | 0 | with the castle and the forge (2027-01-02) |
| macOS (Apple silicon) | 410 | 0 | with the castle and the forge (2027-01-02) |
| Linux (Ubuntu, virtual machine) | 410 | 0 | with the castle and the forge (2027-01-02); before them, 22 pictures were equal to macOS |
| HTML5 (Edge) | 399 | 0 | with the castle and the forge (2027-01-02); fewer checks: a browser can't watch or write files |
| iPhone 13 (real phone) | 391 | 0 | 22 pictures equal to macOS |
| Pixel 9 (real phone, Android 17) | 391 | 0 | 13 pictures copied out, all equal to macOS |
| Android (emulator) | 388 | 0 | before the name check, see below |
| iOS (simulator) | 388 | 0 | before the name check |

The checksum, 356646434, is the same on all of them. The cathedral, the castle and the forge have not been tried on phones yet, and nobody has opened the castle and the forge in the editor: the rows of phones, emulator and simulator are from before they were added. With GMJolt and GMRender3D (Windows): 8 checks each, all passed.

In a browser 22 pictures were compared with macOS: 19 are equal (at most 0.35 % of the dots differ), and three were taken before the textures had arrived, with the same shapes and light.

Against the real editor (TrenchBroom v2026.2 for Linux):

- Its own export of the test shapes has the same texture coordinates at all 396 corners, within 0.000005.
- Its 3D view of them, compared dot by dot, differed where it draws its grid and on the sides at exactly 45 degrees. Those sides were corrected afterwards and checked with the export and the next line, not with a new picture.
- 1248 sides at exactly 45 degrees, where the Standard format leaves a choice: 1247 lie as in the editor. The other one is a corner of three equal directions at places with fractions.
- The configuration written by the demo loads. Objects, variables, textures and the starting level appear; boxes, a start and a door were made with the mouse. A level with a box and a start was saved and is in the self-test; the one with the door was not saved.
- Four test levels that the editor opened and saved again are in the self-test too: the game finds the same shapes, pictures, properties and patches in them.

On the Pixel 9 the self-test ran in the APK that `tools/windows/apk.ps1 -Autotest` makes. Its first run stopped: the test damages a compact file on purpose, a texture name came out with bytes that are not text, and Android ends the whole game when such a name reaches a file function (only apps built for testing check this, so the emulator had passed). Since then texture names that are not proper UTF-8 are treated as missing pictures and never reach the file system; three checks were added for it.

On the emulator, the compiled game data and the included files ran inside an APK that another GameMaker project had already built with the same runtime. The demo was looked at on the emulator too: the level shows at the start and after leaving the game and coming back, and the Info and Fly buttons answer taps of 300 and 60 ms. Walking, looking and the other buttons were not tried there.

On the iOS simulator some large triangles close to the camera are missing in the pictures, a fault that other projects saw in that simulator too. The real iPhone 13 draws them. The demo was looked at in the simulator once, without touching it.

**Not tried:** the demo on real phones (only the self-test ran there), real gamepads and touch by hand, YYC builds, the editor on Windows and macOS, large levels made by people, Firefox and Safari.

## How it compares

The only other way we found is OzarQ by LemonToast Games, which loads *compiled* Quake levels (`.bsp`) and is a Windows demo in development (checked December 2026).

## Support

GMTrenchBroom is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

Free for any purpose, also in games you sell, with one line in the credits: see [LICENSE](LICENSE). TrenchBroom is a separate program under the GPL; no part of it is in here. See [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt).
