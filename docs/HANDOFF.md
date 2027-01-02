# For whoever works on this next

## How it is put together

| Where | What |
|---|---|
| `source/GMTrenchBroom_gml/scripts/GMTrenchBroom` | loading, entities, spawning, moving, watching |
| `..._read` | the text of a .map file into planes and properties |
| `..._shapes` | planes into shapes, hidden sides, patches, triangles, places in the light picture |
| `..._draw` | drawing and the baking of the light |
| `..._solid` | rays, pushes, `TrenchBroomWalker` |
| `..._compact` | the compact file |
| `..._config` | TrenchBroom's game configuration and .fgd files |
| `shaders/` | `shd_trenchbroom` draws, `_depth` and `_bake` make the light |
| `scr_demo`, `obj_demo`, `obj_tb_*` | the demo |
| `scr_demo_build` | the level that builds itself, sky, sea, lava, dust and the light of the golems (demo) |
| `scr_demo_film` | films of the demo, picture by picture: `GMTRENCHBROOM_FILM=castle`, `gate`, `golems`, `live`, `forge`, `lift`, `walk` or `cathedral` |
| `scr_demo_test`, `obj_demo_test` | the self-test |
| `bridges/` | scripts for GMJolt and GMRender3D, and their tests |

The project files (.yyp, .yy) are written by `tools/gen_project.py`: run it after adding an included file or a resource. `tools/make_textures.py`, `make_demo_map.py`, `make_castle_maps.py` and `make_test_maps.py` write the pictures and levels; `make_api_docs.py` writes `docs/API.md`.

## Running the self-test

Environment variable `GMTRENCHBROOM_AUTOTEST=1`, the argument `-autotest`, `?autotest=1` in a browser, or an included file `demo_switches.txt` with `autotest=1`. The log ends with `RESULT=PASS` or `RESULT=FAIL`.

- `tools/windows/run_windows.ps1 -Work <folder>` builds a copy with Igor and runs it. `run_task.ps1` does the same as a scheduled task, for a computer reached over SSH.
- `tools/web/run_web.ps1 -Work <folder>` builds for HTML5 and runs it in a hidden Edge.
- `tools/mac/run_mac.sh`, `tools/mac/run_ios_sim.sh`, `tools/linux/run_linux.sh`, `tools/windows/apk.ps1` (put `-Out` on an NTFS disk: Gradle hardly moves on exFAT).
- `tools/with_bridges.py <folder with GMJolt and GMRender3D> <new folder>` makes a project with both extensions and the bridge tests.

Build time on a busy computer can pass ten minutes with GMRender3D, because of its many shaders.

## What was learned from the real editor

All from TrenchBroom v2026.2 used as a program; its code was not read.

- `tools/compare_with_editor.py` compares a picture of its window with `expected.json`. `File, Export, Wavefront OBJ` gives its texture coordinates as numbers: the best way to settle any question about them.
- Standard format, sides at 45 degrees: the axis is the largest part of the normal, z before x before y, and equal ones are decided by the last digit of 64-bit numbers. The normal must be worked out as (third point - first) x (second - first), divided by its length, and compared without GameMaker's tolerance of 0.00001. `test/ties.map` holds 312 sides with the editor's answers.
- The front of a patch is where (rows) x (columns) points, not the other way round.
- The comment `// Format:` must be exactly a name the editor knows, such as `Quake3 (Valve)`, or it can't open patches.
- It writes the angle of Valve sides in its own way (180 for 0). It means nothing for the picture.
- It shows the FGD type `float` as `104.000000`, so whole numbers are written as `integer`.
- Its menus group classes by the part of the name before the first `_`.
- Its preference for the game folder is the key `Games/<name>/Path` in `Preferences.json`.

`tools/editor_saved/` holds maps that the editor opened and saved again, and `first.map`, made with the mouse. It changes the order of sides, shapes and entities. `shapes_valve_given.map` is what it was given for `shapes_valve.map`.

## Traps

- GameMaker treats numbers less than 0.00001 apart as equal, in `<` and `>` too: `1 > 0.99999` is false. Compare with 0.99997, or multiply the difference first.
- HTML5: `file_exists` and `buffer_load` each ask the server and the game stands still until the answer. Found 2026-12-19 with a profile: 80% of the self-test's time. So in a browser the size of a texture is asked for once and kept, and a compact file asks for none.
- HTML5: `sprite_add` gives the picture some frames later, each time, also when it was loaded before. Until then the library draws grey squares. (In the self-test of the web the pictures `light_table`, `light_above` and `compact` are therefore grey; light and shapes are the same as on the other platforms.) The self-test loads its levels for pictures early and waits.
- HTML5: `buffer_read` at the end of a buffer gives nothing and stays where it is, without an error: `while (buffer_tell(b) mod 4 != 0) buffer_read(...)` never ends. `buffer_decompress` unpacks damaged data without a word. A damaged compact file froze the browser; now the file has a checksum and each count is compared with the bytes that are left.
- HTML5: `buffer_copy` ignores its size, so buffers are cut with `buffer_resize`. A property named like a built-in can't be read by name, so an entity keeps its properties in two lists.
- GameMaker joins a uniform that both shaders declare on Windows: names are different in the vertex and the fragment shader.
- The iOS simulator drops large triangles that cross the camera: in the test picture of the hall most of the ceiling and half of a column are missing. The other extensions saw the same there. Nobody has looked at a level on a real iPhone yet: do that before saying iOS draws correctly.
- A lamp is worked out in six directions. A pixel at exactly 45 degrees between two must belong to one only, or it gets the light twice: bright lines on walls (found 2026-12-19).
- The light is baked in the first `trenchbroom_draw`, because it needs a Draw event.
- An object with the same depth as the room's background layer (100) is drawn before it on Android and after it elsewhere: the level was there, but under the background's grey. The self-test draws into surfaces of its own and did not see it. Give the object that draws the level a smaller depth, and look at the demo itself on each platform.
- Android ends the game when a name that is not proper UTF-8 (Java's form: no 4-byte letters) reaches a file function, but only in a debuggable APK, so a release build or the repacked emulator APK hides it. Texture names go through `__trenchbroom_name_ok` first. Found on the Pixel 9, 2026-12-22.
- Testing on Android: `adb shell input tap` presses and lets go within one frame, and GameMaker then reports neither held, pressed nor released. Use `input swipe X Y X Y 60`.

## Ideas

Light that bounces once; hiding rooms that can't be seen; sides of water seen from below; a thumbnail of each object for the editor.
