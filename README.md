# Matcha

**A toon shader for Minecraft Java 26.2.** Drawn outlines, flat light, real shadows, dark starry nights and clear blue water. Made for [Iris](https://irisshaders.dev), and every part has its own switch.

**[Download the latest version](https://github.com/FarnamMZ/matcha/releases/latest)** · [Install](#install) · [Options](#make-it-yours) · [Report a problem](https://github.com/FarnamMZ/matcha/issues)

![A village by a river at sunset, drawn with Matcha](docs/hero.jpg)

| Without a shader | With Matcha |
|---|---|
| ![The village with plain Minecraft graphics](docs/shader-off.jpg) | ![The same village with Matcha](docs/shader-on.jpg) |

All pictures are taken in the game with the Ultra profile and Minecraft's own textures. Where another option was changed, the caption says so.

## What it does

### Outlines on everything

Blocks, leaves, players, NPCs and mobs get a drawn line in a dark tone of their own colour. Name tags stay readable.

![A creeper, a player, a fox, a villager and a sheep with outlines and name tags](docs/mobs.jpg)

![Pink cherry trees beside a snowy mountain with a waterfall](docs/cherry.jpg)

### Dark nights, warm lights

The night sky is nearly black and full of stars, and torches and lanterns stand out. Too dark for you? Turn up Sky > Night Brightness.

![The village at night, lit by torches and lanterns](docs/night.jpg)

### Two kinds of water

**Simple** is plain, clear and blue, without a texture. **Realistic** has moving waves that mirror the sky and the land. Switch between them under Water > Water Style.

| Simple (default) | Realistic, with Drawn clouds |
|---|---|
| ![A lake with calm, clear blue water](docs/water-simple.jpg) | ![The same lake with waves that mirror the hills and clouds](docs/water-realistic.jpg) |

You can see the ground in shallow water, and it gets darker with depth. The colour follows the biome: blue in most places, murky green in swamps. Under water, light patterns move over the sand.

| From above | Under water |
|---|---|
| ![A pool that gets deeper in steps, from clear to dark blue](docs/water-depth.jpg) | ![Light patterns on the sand between coral and kelp](docs/underwater.jpg) |

### Living lava

Glowing lava swirls slowly under drifting dark crust, falls run down and streams flow downhill. You can change the crust, speed and glow, or go back to the lava of your resource pack.

![A lake of glowing lava with dark crust in the Nether](docs/lava.jpg)

### Joined glass and ice

Glass or ice blocks of the same kind look like one clear piece with a single line around it.

![Panes of coloured glass with animals behind them](docs/glass.jpg)

### Sunrise, the Nether and the End

| Sunrise | The Nether | The End |
|---|---|---|
| ![Sunrise behind the hills](docs/sunrise.jpg) | ![Lava falls in an orange haze](docs/nether.jpg) | ![The dragon over the End under a purple sky](docs/end.jpg) |

### And also

- Plants, crops and leaves that wave in the wind, with shadows that move along
- Soft shade in corners, glowing lamps and sun rays
- A torch in your hand lights what is near you
- Mist in low places, and fog in its own colour for the Nether and the End
- Chunk borders, hitboxes and the coloured grids of other mods stay visible

## Make it yours

Open Video Settings > Shader Packs > Shader Pack Settings. Point at an option to see what it does.

| Comic | Pastel | White World |
|---|---|---|
| ![Bold black outlines and strong colours](docs/look-comic.jpg) | ![Soft, light colours](docs/look-pastel.jpg) | ![Blocks without textures, only light and lines](docs/look-white.jpg) |
| Colour > Tonemap: Comic<br>Outlines > Coloured Outlines: off<br>Outlines > Outline Thickness: 2.00<br>Light > Light Steps: 2 | Colour > Tonemap: Pastel | Outlines > White World: on |

| Menu | What you can change |
|---|---|
| Outlines | Thickness, strength, colour, distance, glass outlines |
| Light and Shadows | Light steps, brightness of sun, shade, caves and torches, shadow quality and distance |
| Sky | Stars, night brightness, sunset, clouds, square or round sun |
| Water | Style, colour, waves, reflections, what it looks like under water |
| Lava | Drawn or from your resource pack, crust, speed, glow |
| Glass and Ice | Joined blocks, see-through ice, shine |
| Waving Blocks | Plants, leaves, wind speed and strength |
| Fog | Strength and colour for each dimension |
| Effects | Bloom, sun rays, anti-aliasing, depth of field, motion blur, film grain |
| Colour | Tonemap, warmth, contrast, saturation, monochrome |

## Install

1. Install [Iris](https://irisshaders.dev) 1.11 or newer for Minecraft 26.2. Sodium comes with it.
2. Download `Matcha-<version>.zip` from the [latest release](https://github.com/FarnamMZ/matcha/releases/latest). Do not unzip it. "Source code (zip)" is not the shader.
3. Put it in the `shaderpacks` folder of your game.
4. In the game, open Video Settings > Shader Packs and pick Matcha.

**Updating?** To keep your settings, give the old settings file the new name: for example `Matcha-1.6.0.zip.txt` becomes `Matcha-1.7.0.zip.txt`.

## Speed

Pick a profile at the top of the shader settings. Your colours and outlines do not change.

| Profile | What you get |
|---|---|
| Low | No shadows, no shade in corners, no sun rays |
| Medium | Block shadows and sun rays |
| High (default) | Shadows of mobs and players too, and shade in corners |
| Ultra | Sharper shadows that reach farther, smoother edges |

Still slow? Turn Shadows off first: they cost the most.

## Does it run on my computer?

Matcha is tested only on Windows with an NVIDIA RTX 4070, Iris 1.11.2 and Sodium 0.9.1. AMD and Intel graphics are untested. If something looks wrong, please open an [issue](https://github.com/FarnamMZ/matcha/issues) with a screenshot and the name of your graphics card.

## Build it yourself

```
python build.py
```

This writes `Matcha-<version>.zip` and needs only Python 3. How the code is laid out and tested is in [docs/development.md](docs/development.md).

## Licence

[MIT](LICENSE): use, change and share it freely, as long as you keep the copyright notice.
