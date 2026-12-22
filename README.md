# Matcha

A toon shader for Minecraft Java 26.2 with [Iris](https://irisshaders.dev) 1.11 or newer: drawn outlines on blocks, leaves, mobs and NPCs, flat light steps, real shadows, dark starry nights and clear blue water. Every part has its own switch.

![Day, night, water, sunrise, Nether and End](docs/preview.png)

## Install

1. Install [Iris](https://irisshaders.dev) for Minecraft 26.2. Sodium comes with it.
2. Download `Matcha-<version>.zip` from the [latest release](https://github.com/FarnamMZ/matcha/releases/latest). Do not unzip it. Do not use "Source code (zip)": that is not the shader.
3. Put it in the `shaderpacks` folder of your game and pick it under Video Settings > Shader Packs.

Low FPS? Choose the Low or Medium profile, or turn Shadows off first.

Tested only on Windows with an NVIDIA RTX 4070, Iris 1.11.2 and Sodium 0.9.1. AMD and Intel graphics are untested: if name tags look wrong or something else breaks there, please open an [issue](https://github.com/FarnamMZ/matcha/issues) with a screenshot and your graphics card.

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

## Licence

[MIT](LICENSE): use, change and share it freely, as long as you keep the copyright notice.
