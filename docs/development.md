# Working on Matcha

## Build

```
python build.py
```

This writes `Matcha-<version>.zip`. Put it in the `shaderpacks` folder. Python 3 is all it needs.

## Where things are

| Path | What |
|---|---|
| `build.py` | Version, and every option with its default, menu place and text. The settings file, menu and language file are made from it. |
| `src/lib/` | Shared code: sky, light, fog, wind, outlines |
| `src/program/` | One file per drawing step |
| `src/*.properties` | Iris settings, block and entity groups |
| `test/` | Automatic tests in the real game |

Change `src/` or `build.py`, never the zip.

## Test

`test/run.sh` starts a separate copy of the game, plays a plan (build a scene, set options, take a picture or measure FPS) and collects the screenshots. The plan format is at the top of `test/mod/TagMod.java`.

- `test/optiontest.py plan <work folder>` writes plans that change every option once; `report <work folder> <out name>` lists the options whose picture did not change.
- It needs a local test copy of the game, which is not part of this repository. See the comments in `run.sh`.

## Easy to break

- **Name tags** must stay readable, also through blocks. In `lit.glsl`, `fwidth(uv)` must come before `discard`.
- **Players and NPCs** are drawn after the solid world, so they get their outlines in `late.glsl`, not `world.glsl`.
- Do not turn on `SEPARATE_HARDWARE_SAMPLERS`: it removes the sun shadows.
- An option's default must be in its list of values; `build.py` checks this.
