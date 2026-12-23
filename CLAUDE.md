# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Matcha is a toon shader pack for Minecraft Java 26.2, loaded by Iris 1.11+ (with Sodium). It is GLSL plus one Python script that generates everything around it.

## Commands

```bash
python build.py               # writes Matcha-<VERSION>.zip; standard library only
python build.py out/test.zip  # same, to another file
```

There is no linter. `build.py` only asserts that options, defaults and menu agree; GLSL is compiled by Iris when the game loads the pack, so a shader change is unchecked until it has run in the game.

### Tests: screenshots from the real game

Needs Git Bash on Windows, a JDK 25, the Modrinth app's game files, and a local test copy of the game that is not in the repository (contents listed at the top of `test/run.sh`).

```bash
export JAVA_HOME=<jdk 25> TESTGAME=<test copy> WORK=<work folder>
bash test/run.sh "$PWD/Matcha-1.2.zip" out 1        # plays $WORK/plan1.txt, pictures and logs in $WORK/out
bash test/run.sh "$PWD/Matcha-1.2.zip" out "1 2 3"  # several plans, one game each, in parallel
```

The third argument is one quoted list; without it plans 1 to 4 all run. A plan is one test:

```
pack:PACK
gui:0
c:show.txt
o:warm|
o:tags|SHADOW_QUALITY=2,AA=2
```

- `pack:PACK` is replaced with the zip name. `c:` runs a command file from `test/scenes/`. `o:name|K=V,...` sets options and takes a picture; options not named return to their defaults. `s:name` takes a picture without reloading, `f:name|...` measures FPS, `look:yaw pitch` turns the camera. All line types are handled in `test/mod/TagMod.java`.
- Start with a throwaway picture (`o:warm|`), and measure FPS with only one game running.
- Look for `BROKEN`, `NOOPTION` and `NOTALLOWED` in the `TAGTEST` log lines, then look at the pictures themselves.
- Sand needs a solid block below it in a scene, or thousands of falling blocks stall the game.
- `run.sh` reuses `$WORK/tagtest.jar`; delete it after changing `test/mod/`.

Test every option, or only some (`report` needs Pillow and NumPy):

```bash
python test/optiontest.py plan "$WORK"               # writes plan1..4.txt; add STARS,CLOUDS to limit it
python test/optiontest.py report "$WORK" out         # CHECK = the option changed nothing visible
```

## Architecture

**`build.py` is the source of truth for options.** Each `opt(...)` holds the default, allowed values, label and tooltip. From these it generates `lib/settings.glsl`, the option part of `shaders.properties`, and `lang/en_us.lang`; none of these exist in `src/`. A new option also needs a place in `SCREENS`, or the build fails. `CONST` holds the settings Iris itself reads, such as shadow resolution. `PROFILES` are the Low to Ultra presets.

**It also generates the program files Iris expects.** `GBUFFERS` and `SCREEN` map each Iris program name to a file in `src/program/` plus `#define`s, once per dimension (`NETHER` and `END` are defined there). So one source file serves many programs: `lit.glsl` draws terrain, entities, hand and particles, told apart by `TERRAIN`, `ENTITY`, `HAND` and `PARTICLE`. Gbuffer files hold both stages behind `VSH`; full-screen passes share `screen_vsh.glsl`.

**Frame order:**

1. `shadow`, then the solid world through `lit` / `simple`
2. `deferred` (`ssao`), `deferred1` (`world`): sky, ambient occlusion, block outlines and fog; copies the result to `colortex4`
3. Drawn on top: water and glass (`water`), clouds, and late entities
4. `composite` to `composite5`: `late` (entity outlines, refraction, sun rays), `dof`, `taa`, `motionblur`, `glow`, `grade` (bloom, tone curve, colour), then `final`

Colours are linear until `grade.glsl`. Buffer formats and material ids are at the top of `src/lib/common.glsl`; the layout of `colortex2` is explained in `src/lib/ink.glsl`. `colortex1` and `colortex2` hold data, not colour, so blending for them is set per program in `src/shaders.properties`. Passes for switched-off effects are disabled there too.

**Outlines are drawn in two places.** Blocks get theirs in `world.glsl`. Players, NPCs and mobs are drawn after that pass, so theirs come from `late.glsl`, using the depth and opacity `lit.glsl` stores in `colortex2`. Both use the edge finder in `ink.glsl`. `colortex2.a` tracks how much shows through glass or water in front. Glass, ice and slime are drawn after both, so `water.glsl` stores their shape in `colortex7` and `inkGlass` in `late.glsl` draws one line around each connected group.

**Sky, light and fog share colours.** `sky.glsl` defines sun, moon and ambient light as well as the sky. `light.glsl` and `fog.glsl` build on it, so changing a night colour there also changes land, water, clouds and distant fog.

**Block groups** are the numeric ids in `src/block.properties` (10005 water, 10006 lava, 10008 glass, and so on), compared as `id` in the shaders. Change both together.

## Easy to break

- Name tags must stay readable, also through blocks. For see-through tags the colour is read from vertex attribute slot 2, because Iris 1.11 looks in the wrong slot.
- In `lit.glsl`, `fwidth(uv)` must stay before `discard`, or mob edges turn bright and lose their outlines.
- `SEPARATE_HARDWARE_SAMPLERS` removes the sun shadows.
- No `gbuffers_line` program: with one, Iris stops giving lines their width, and chunk borders, hitboxes and the grids of mods vanish. `gbuffers_basic` draws them.
- Outlines must also work through glass and on leaves.
- Test with `SHADOW_QUALITY=2` and `AA=2` as well as the defaults; an outline bug once appeared only with the first.

## Branches and versions

Git flow: `main` holds releases only, work collects on `develop`, changes go on `feature/<name>`, releases on `release/X.Y.Z`, urgent fixes on `hotfix/X.Y.Z`. Versions are semantic with three numbers, tagged `vX.Y.Z`; the older tag `v1.2` counts as 1.2.0. The version is written in both `build.py` (`VERSION`) and `README.txt`, which is the readme inside the zip. Releases have the built zip attached.

The repository is public and MIT licensed: do not copy code from other shader packs, and keep local paths and personal details out of commits and release notes.
