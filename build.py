"""Builds the Matcha shader pack:  python build.py [output.zip]
Every option is described once below; the settings file, menu, sliders and names are generated from it."""
import os, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); VERSION = '1.6.0'
def rng(a, b, s, nd=2): return [('%.*f' % (nd, a + i * s)) for i in range(int(round((b - a) / s)) + 1)]
RGB = [str(i) + '.0' for i in range(0, 256, 5)]
B, C, S = 'bool', 'choice', 'slider'
O = {}      # name -> (kind, default, values, label, comment, value names)
def opt(n, k, d, v=None, label='', tip='', names=None): O[n] = (k, d, v, label, tip, names)
def rgb(p, r, g, b, what):
    for c, x, t in (('R', r, '§cRed'), ('G', g, '§aGreen'), ('B', b, '§9Blue')): opt(p + '_' + c, S, str(x) + '.0', RGB, t, 'Amount of this colour in the ' + what + '.')

# --- outlines and light
opt('CELSHADING', B, True, label='Celshading', tip='Drawn outlines around blocks, plants, mobs, players and NPCs.')
opt('CEL_THICKNESS', S, '1.25', ['0.50','0.75','1.00','1.25','1.50','2.00','2.50','3.00','4.00'], 'Outline Thickness', 'Higher is bolder. No FPS cost.')
opt('CEL_STRENGTH', S, '1.00', rng(.1, 1, .1), 'Outline Strength', 'Lower lets the picture show through the line.')
opt('CEL_INNER', S, '1.00', rng(0, 1, .1), 'Inner Edges', 'Lines where two sides of a block meet. 0 keeps only the outer shape.')
opt('CEL_GLASS', B, True, label='Glass Outlines', tip='Also outlines glass, ice, slime and honey.')
opt('CEL_COLORED', B, True, label='Coloured Outlines', tip='Lines take a dark tone of the block instead of plain black.')
opt('CEL_DISTANCE', S, '160.0', ['32.0','64.0','96.0','128.0','160.0','224.0','320.0','512.0'], 'Outline Distance', 'Outlines fade out at this many blocks.')
opt('WHITE_WORLD', B, False, label='White World', tip='Blocks lose their texture. Good for looking at light and lines.')
opt('LIGHT_BANDS', C, '3', ['0','2','3','4','5'], 'Light Steps', 'How many flat tones sun and torch light are drawn with. Few steps look more like a cartoon.', {'0': 'Smooth'})
opt('SUN_STRENGTH', S, '1.00', rng(.4, 2, .1), 'Sunlight')
opt('AMBIENT_STRENGTH', S, '1.00', rng(.4, 2, .1), 'Shade Brightness', 'How bright shadows are.')
opt('CAVE_LIGHT', S, '1.00', rng(0, 4, .25), 'Cave Brightness', 'Light where there is none. Also follows the Brightness setting of the game.')
opt('TORCH_STRENGTH', S, '1.00', rng(.4, 2, .1), 'Torch Light')
opt('TORCH_WARMTH', S, '0.50', rng(0, 1, .1), 'Torch Warmth')
opt('GLOW_STRENGTH', S, '1.00', rng(0, 2, .1), 'Glowing Blocks', 'Brightness of lamps, glowstone and other light blocks.')
opt('HAND_LIGHT', B, True, label='Hand Light', tip='A torch in your hand lights what is near you.')
opt('SSAO', B, True, label='SSAO', tip='Soft shade in corners. §eMedium FPS cost.')
opt('AO_AMOUNT', S, '0.70', rng(.1, 1.5, .1), 'SSAO Amount')
opt('AO_SAMPLES', S, '10', ['6','8','10','14','20','30'], 'SSAO Quality', 'More is smoother and slower.')
opt('VANILLA_AO', S, '0.80', rng(0, 1, .1), "Minecraft's Own AO")
opt('NIGHT_EYE', B, True, label='Night Eye', tip='Dark places lose colour and turn blue, as they do for real eyes.')
opt('NIGHT_EYE_AMOUNT', S, '0.50', rng(0, 1, .1), 'Night Eye Amount')
opt('SHADOWS', B, True, label='Shadows', tip='Real sun and moon shadows. §cHighest FPS cost; turn this off first.')
opt('ENTITY_SHADOWS', B, True, label='Mob and Player Shadows')
opt('SHADOW_QUALITY', C, '1', ['0','1','2'], 'Shadow Edge', '', {'0':'Fast','1':'Good','2':'Best'})
opt('SHADOW_SOFTNESS', S, '1.00', rng(.5, 3, .25), 'Shadow Softness')
opt('WAVING_SHADOWS', B, True, label='Waving Shadows', tip='Shadows of plants move with them.')
# --- after the picture is drawn
opt('BLOOM', B, True, label='Bloom', tip='Bright things glow.')
opt('BLOOM_STRENGTH', S, '0.70', rng(.1, 3, .1, 2), 'Bloom Strength')
opt('SUN_RAYS', B, True, label='Sun Rays')
opt('RAY_STRENGTH', S, '1.00', rng(.1, 2, .1), 'Ray Strength')
opt('DEPTH_OF_FIELD', B, False, label='Depth of Field', tip='Blurs what you are not looking at.')
opt('DOF_MODE', C, '1', ['0','1'], 'Blur', '', {'0':'Where You Do Not Look','1':'Far Away'})
opt('DOF_STRENGTH', S, '1.00', rng(.25, 3, .25), 'Blur Strength')
opt('DOF_RANGE', S, '128.0', ['32.0','64.0','96.0','128.0','192.0','256.0','384.0','512.0'], 'Blur Distance', 'Only for Far Away: fully blurred from this many blocks.')
opt('MOTION_BLUR', B, False, label='Motion Blur')
opt('MOTION_BLUR_STRENGTH', S, '0.50', rng(.25, 2, .25), 'Motion Blur Strength')
opt('MOTION_BLUR_NOISE', B, True, label='Motion Blur Noise', tip='Hides the steps in the blur with fine noise.')
opt('AA', C, '1', ['0','1','2'], 'Anti-Aliasing', 'FXAA is quick. TAA is smoother but slightly softer in motion.', {'0':'Off','1':'FXAA','2':'TAA'})
opt('FILM_GRAIN', B, False, label='Film Grain')
opt('GRAIN_STRENGTH', S, '1.00', rng(.25, 3, .25), 'Grain Strength')
opt('VIGNETTE', S, '0.00', rng(0, 1, .1), 'Dark Corners')
opt('TONEMAP', C, '1', ['0','1','2','3','4'], 'Tonemap', 'The overall style of the colours.', {'0':'Off','1':'Soft','2':'Film','3':'Pastel','4':'Comic'})
opt('EXPOSURE', S, '1.00', rng(.5, 2, .1), 'Exposure')
opt('WARMTH', S, '0.20', rng(0, 1, .1), 'Warmth', 'Moves all colours towards the warm side. 0 is neutral.')
opt('CONTRAST', S, '1.00', rng(.7, 1.5, .05), 'Contrast')
opt('SATURATION', S, '1.00', rng(0, 2, .1), 'Saturation')
opt('VIBRANCE', S, '1.10', rng(0, 2, .1), 'Vibrance', 'Like saturation, but mostly for dull colours.')
opt('SWIZZLE', C, 'rgb', 'rgb rbg grb gbr brg bgr rrb rrg rgg rbb ggb ggr grr gbb bbg bbr brr bgg'.split(), 'Color Swizzle', 'Swaps the colour channels.')
opt('MONO', B, False, label='Monochrome')
rgb('MONO', 255, 105, 205, 'lens'); opt('MONO_A', S, '0.75', rng(.05, 1, .05), 'Alpha', 'How strong the lens is.')
# --- sky
opt('CUSTOM_SKY', B, False, label='Custom Sky'); rgb('SKY', 110, 180, 255, 'sky')
opt('SUNSET_STRENGTH', S, '1.00', rng(0, 1, .1), 'Sunset Colours')
opt('NIGHT_BRIGHTNESS', S, '1.00', ['0.50','0.75','1.00','1.50','2.00','3.00','4.00','6.00','8.00'], 'Night Brightness', 'Sky and ground at night. Higher is easier to see in.')
opt('SQUARE_SUN', B, True, label='Square Sun and Moon', tip='Off draws them round.')
opt('STARS', B, True, label='Stars')
opt('CLOUDS', C, '1', ['0','1','2'], 'Clouds', '', {'0':'Off','1':"Minecraft's",'2':'Drawn'})
opt('CLOUD_AMOUNT', S, '0.50', rng(0, 1, .1), 'Cloud Amount', 'Only for Drawn clouds.')
opt('CLOUD_SPEED', S, '1.00', rng(0, 4, .5), 'Cloud Speed', 'Only for Drawn clouds.')
opt('CUSTOM_CLOUDS', B, False, label='Custom Cloud Colour'); rgb('CLOUD', 255, 225, 240, 'clouds')
opt('CLOUD_ALPHA', S, '0.90', rng(.1, 1, .1), 'Alpha')
# --- water
opt('WATER_STYLE', C, '0', ['0','1'], 'Water Style', 'Simple is plain clear water. Realistic has moving waves that mirror the sky and the land.', {'0':'Simple','1':'Realistic'})
opt('WATER_COLOR', C, '0', ['0','1'], 'Water Colour', 'From the Biome: blue in most places, murky green in swamps and sewers. Custom: the same colour everywhere, set below.', {'0':'From the Biome','1':'Custom'}); rgb('WATER', 15, 80, 165, 'water')
opt('WATER_ALPHA', S, '0.65', rng(.05, 1, .05), 'Alpha', 'How solid the surface is.')
opt('WATER_TEXTURE', B, False, label='Water Texture', tip='Shows the texture of your resource pack on water.')
opt('WATER_DENSITY', S, '1.00', rng(.25, 8, .25), 'Underwater Density', 'Fog when you are under water.')
opt('WATER_DENSITY_ABOVE', S, '0.25', rng(0, 4, .25), 'Abovewater Density', 'How fast deep water hides the ground.')
opt('WATER_WAVES', B, True, label='Waves')
opt('WATER_WAVE_HEIGHT', S, '0.50', rng(.1, 2, .1), 'Wave Height')
opt('WATER_SWELL', S, '0.00', rng(0, 0.6, .1), 'Swell', 'Big rolling waves, height in blocks. 0 is off.')
opt('WATER_SPEED', S, '0.50', rng(.1, 2, .1), 'Wave Speed')
opt('WATER_REFLECTION', C, '0', ['0','1','2'], 'Reflections', 'For the Simple style. Realistic always reflects.', {'0':'Off','1':'Sky','2':'Sky and World'})
opt('REFLECTION_STRENGTH', S, '1.00', rng(.1, 1, .1), 'Reflection Strength')
opt('REFLECTION_STEPS', S, '16', ['10','16','24','32'], 'Reflection Quality')
opt('WATER_REFRACTION', S, '0.00', rng(0, 2, .1), 'Refraction', 'Bends what is behind the water. 0 is off.')
opt('WATER_FOAM', S, '0.00', rng(0, 2, .25), 'Shore Foam', '0 is off.')
opt('CAUSTICS', B, True, label='Light Patterns', tip='Moving light on the ground while you are under water.')
opt('LAVA_STYLE', C, '1', ['0','1'], 'Lava Style', 'Drawn is glowing melt with dark crust that moves. Texture shows the lava of your resource pack.', {'0':'Texture','1':'Drawn'})
opt('LAVA_CRUST', S, '0.50', rng(0, 1, .1), 'Crust', 'How much of the lava is dark. Only for the Drawn style.')
opt('LAVA_SPEED', S, '1.00', rng(0, 3, .25), 'Lava Speed', 'Only for the Drawn style.')
opt('LAVA_GLOW', S, '1.00', rng(.4, 2, .1), 'Lava Glow', 'Brightness of the lava. Only for the Drawn style.')
opt('GLASS_SHINE', B, True, label='Glass Shine')
opt('GLASS_JOINED', B, True, label='Joined Glass and Ice', tip='No borders between blocks: a group of the same glass or ice looks like one piece.')
opt('CLEAR_ICE', B, True, label='See-Through Ice', tip='Ice you can look through like glass. Not for packed and blue ice.')
opt('UNDERWATER_REFRACTION', B, True, label='Underwater Wobble')
opt('UNDERWATER_AMOUNT', S, '0.50', rng(.25, 3, .25), 'Wobble Amount')
opt('UNDERWATER_SPEED', S, '1.00', rng(0, 3, .25), 'Wobble Speed')
# --- wind
opt('WAVING_PLANTS', B, True, label='Waving Plants'); opt('WAVING_LEAVES', B, True, label='Waving Leaves')
opt('WAVE_SPEED', S, '0.80', rng(.1, 2, .1), 'Wind Speed'); opt('WAVE_AMOUNT', S, '1.00', rng(.1, 2, .1), 'Wind Strength')
# --- world
opt('WORLD_FOG', B, True, label='Fog'); opt('FOG_STRENGTH', S, '1.00', rng(.1, 5, .1), 'Strength')
opt('HEIGHT_FOG', B, True, label='Height Based Fog', tip='A little mist in low places.')
opt('CUSTOM_FOG', B, False, label='Custom Colour'); rgb('FOG', 110, 130, 145, 'fog')
opt('NETHER_FOG', B, True, label='Nether Fog'); rgb('NFOG', 205, 75, 25, 'Nether fog')
opt('NFOG_A', S, '0.80', rng(.1, 1, .1), 'Alpha', 'The most the fog can cover.'); opt('NFOG_STRENGTH', S, '1.00', rng(.1, 5, .1), 'Strength')
opt('END_FOG', B, True, label='End Fog'); rgb('EFOG', 90, 10, 155, 'End fog')
opt('EFOG_A', S, '0.80', rng(.1, 1, .1), 'Alpha', 'The most the fog can cover.'); opt('EFOG_STRENGTH', S, '1.00', rng(.1, 5, .1), 'Strength')
opt('NETHER_HEAT', B, True, label='Nether Heat', tip='Far things shimmer in the Nether.')
opt('HEAT_AMOUNT', S, '0.30', rng(.1, 2, .1), 'Heat Amount'); opt('HEAT_SPEED', S, '0.80', rng(0, 2, .1), 'Heat Speed')
opt('CUSTOM_BOX', B, False, label='Custom Selection Box'); rgb('BOX', 255, 255, 255, 'box')
# constants Iris itself understands
CONST = {'shadowMapResolution': ('int', '2048', ['1024','1536','2048','3072','4096'], 'Shadow Resolution', 'Sharper shadows, lower FPS.'),
         'shadowDistance': ('float', '96.0', ['48.0','64.0','96.0','128.0','160.0','224.0'], 'Shadow Distance', 'In blocks. Farther is slower.'),
         'sunPathRotation': ('float', '-30.0', [str(i) + '.0' for i in range(-60, 61, 10)], 'Sun Angle', 'Tilts the path of the sun, so shadows are not straight.')}

SCREENS = {   # menu; "-" is an empty cell
 '': '<profile> - [OUTLINES] [LIGHT] [SHADOW] [SKY] [WATER_S] [LAVA_S] [GLASS_S] [WIND] [FOG_S] [EFFECTS] [COLOR] [WORLD]',
 'OUTLINES': 'CELSHADING CEL_COLORED CEL_THICKNESS CEL_STRENGTH CEL_INNER CEL_DISTANCE CEL_GLASS WHITE_WORLD',
 'LIGHT': 'LIGHT_BANDS HAND_LIGHT SUN_STRENGTH AMBIENT_STRENGTH CAVE_LIGHT GLOW_STRENGTH TORCH_STRENGTH TORCH_WARMTH [AO] [EYE]',
 'AO': 'SSAO VANILLA_AO AO_AMOUNT AO_SAMPLES', 'EYE': 'NIGHT_EYE NIGHT_EYE_AMOUNT',
 'SHADOW': 'SHADOWS ENTITY_SHADOWS shadowMapResolution shadowDistance SHADOW_QUALITY SHADOW_SOFTNESS WAVING_SHADOWS sunPathRotation',
 'SKY': 'STARS SQUARE_SUN NIGHT_BRIGHTNESS SUNSET_STRENGTH [CLOUDS_S] [SKYCOLOR]', 'SKYCOLOR': 'CUSTOM_SKY SKY_R SKY_G SKY_B',
 'CLOUDS_S': 'CLOUDS CLOUD_ALPHA CLOUD_AMOUNT CLOUD_SPEED CUSTOM_CLOUDS CLOUD_R CLOUD_G CLOUD_B',
 'WATER_S': 'WATER_STYLE - [WCOLOR] [WAVES] [REFLECT] [UNDER] WATER_FOAM WATER_REFRACTION',
 'LAVA_S': 'LAVA_STYLE LAVA_CRUST LAVA_SPEED LAVA_GLOW',
 'GLASS_S': 'GLASS_JOINED CLEAR_ICE GLASS_SHINE',
 'WCOLOR': 'WATER_COLOR WATER_TEXTURE WATER_R WATER_ALPHA WATER_G WATER_DENSITY_ABOVE WATER_B',
 'WAVES': 'WATER_WAVES WATER_SWELL WATER_WAVE_HEIGHT WATER_SPEED', 'REFLECT': 'WATER_REFLECTION - REFLECTION_STRENGTH REFLECTION_STEPS',
 'UNDER': 'WATER_DENSITY CAUSTICS UNDERWATER_REFRACTION - UNDERWATER_AMOUNT UNDERWATER_SPEED',
 'WIND': 'WAVING_PLANTS WAVING_LEAVES WAVE_AMOUNT WAVE_SPEED',
 'FOG_S': '[OFOG] [NFOG] [EFOG]', 'OFOG': 'WORLD_FOG HEIGHT_FOG FOG_STRENGTH CUSTOM_FOG FOG_R FOG_G FOG_B',
 'NFOG': 'NETHER_FOG - NFOG_R NFOG_STRENGTH NFOG_G NFOG_A NFOG_B', 'EFOG': 'END_FOG - EFOG_R EFOG_STRENGTH EFOG_G EFOG_A EFOG_B',
 'EFFECTS': 'BLOOM BLOOM_STRENGTH SUN_RAYS RAY_STRENGTH AA VIGNETTE [DOF] [MBLUR] [GRAIN]',
 'DOF': 'DEPTH_OF_FIELD DOF_MODE DOF_STRENGTH DOF_RANGE', 'MBLUR': 'MOTION_BLUR MOTION_BLUR_NOISE MOTION_BLUR_STRENGTH', 'GRAIN': 'FILM_GRAIN GRAIN_STRENGTH',
 'COLOR': 'TONEMAP SWIZZLE EXPOSURE WARMTH CONTRAST SATURATION VIBRANCE [MONO_S]', 'MONO_S': 'MONO MONO_A MONO_R MONO_G MONO_B',
 'WORLD': '[HEAT] [BOX]', 'HEAT': 'NETHER_HEAT - HEAT_AMOUNT HEAT_SPEED', 'BOX': 'CUSTOM_BOX BOX_R BOX_G BOX_B'}
SCREEN_NAMES = dict(OUTLINES='Outlines', LIGHT='Light', AO='Ambient Occlusion', EYE='Night Eye', SHADOW='Shadows', SKY='Sky', SKYCOLOR='Sky Colour', CLOUDS_S='Clouds',
 WATER_S='Water', LAVA_S='Lava', GLASS_S='Glass and Ice', WCOLOR='Water Colour', WAVES='Waves', REFLECT='Reflections', UNDER='Under Water', WIND='Waving Blocks', FOG_S='Fog', OFOG='Overworld Fog', NFOG='Nether Fog',
 EFOG='End Fog', EFFECTS='Effects', DOF='Depth of Field', MBLUR='Motion Blur', GRAIN='Film Grain', COLOR='Colour', MONO_S='Monochrome', WORLD='World', HEAT='Nether Heat', BOX='Selection Box')
PROFILES = {
 'LOW': '!SHADOWS !ENTITY_SHADOWS !SSAO !SUN_RAYS BLOOM AA:1 shadowMapResolution:1024 shadowDistance:64.0 SHADOW_QUALITY:0 AO_SAMPLES:8 REFLECTION_STEPS:10',
 'MEDIUM': 'SHADOWS !ENTITY_SHADOWS !SSAO SUN_RAYS BLOOM AA:1 shadowMapResolution:1536 shadowDistance:64.0 SHADOW_QUALITY:1 AO_SAMPLES:8 REFLECTION_STEPS:10',
 'HIGH': 'SHADOWS ENTITY_SHADOWS SSAO SUN_RAYS BLOOM AA:1 shadowMapResolution:2048 shadowDistance:96.0 SHADOW_QUALITY:1 AO_SAMPLES:10 REFLECTION_STEPS:16',
 'ULTRA': 'SHADOWS ENTITY_SHADOWS SSAO SUN_RAYS BLOOM AA:2 shadowMapResolution:4096 shadowDistance:160.0 SHADOW_QUALITY:2 AO_SAMPLES:20 REFLECTION_STEPS:32'}

def settings():
    l = ['// Generated by build.py. Every option of the pack.']
    for n, (k, d, v, *_ ) in O.items():
        if k == B: l += [('' if d else '//') + '#define ' + n, '#ifdef %s\n#endif' % n]
        else:
            assert d in v, (n, d, v)
            l.append('#define %s %s //[%s]' % (n, d, ' '.join(v)))
    for n, (t, d, v, *_ ) in CONST.items():
        assert d in v; l.append('const %s %s = %s; //[%s]' % (t, n, d, ' '.join(v)))
    l += ['const float shadowDistanceRenderMul = 1.0;', 'const bool shadowHardwareFiltering = true;', 'const float centerDepthHalflife = 1.0;',
          'const float ambientOcclusionLevel = 1.0;', 'const float eyeBrightnessHalflife = 6.0;', '#define CEL_INNER_ON 1', '#define WATER_REFRACTION_ON 1',
          '#define WATER_MIRROR (WATER_STYLE == 1 ? 2 : WATER_REFLECTION) // the realistic style always reflects']
    return '\n'.join(l) + '\n'

def properties():
    def cell(x): return '<empty>' if x == '-' else x
    used = [x for s in SCREENS.values() for x in s.split() if x[0] not in '[<-']
    names = list(O) + list(CONST)
    assert sorted(used) == sorted(names), set(used) ^ set(names)
    assert {x[1:-1] for s in SCREENS.values() for x in s.split() if x[0] == '['} == set(SCREENS) - {''} == set(SCREEN_NAMES)
    l = [open(os.path.join(HERE, 'src', 'shaders.properties'), encoding='utf-8').read()]
    for n, p in PROFILES.items(): l.append('profile.%s=%s' % (n, p))
    l.append('screen.columns=2')
    for n, s in SCREENS.items(): l.append('screen%s=%s' % ('.' + n if n else '', ' '.join(map(cell, s.split()))))
    l.append('sliders=' + ' '.join([n for n in O if O[n][0] == S] + list(CONST)))
    return '\n'.join(l) + '\n'

def lang():
    l = ['profile.comment=Speed against quality. Your colours and outlines are not changed.'] + ['profile.%s=%s' % (p, p.title()) for p in PROFILES]
    l += ['screen.%s=%s' % x for x in SCREEN_NAMES.items()]
    for n, (k, d, v, label, tip, names) in O.items():
        assert label, n
        l.append('option.%s=%s' % (n, label))
        if tip: l.append('option.%s.comment=%s' % (n, tip))
        for a, b in (names or {}).items(): l.append('value.%s.%s=%s' % (n, a, b))
    for n, (t, d, v, label, tip) in CONST.items(): l += ['option.%s=%s' % (n, label), 'option.%s.comment=%s' % (n, tip)]
    return '\n'.join(l) + '\n'

GBUFFERS = {'gbuffers_terrain': ('lit', 'TERRAIN'), 'gbuffers_block': ('lit', ''), 'gbuffers_block_translucent': ('lit', ''),
 'gbuffers_entities': ('lit', 'ENTITY'), 'gbuffers_entities_translucent': ('lit', 'ENTITY'), 'gbuffers_hand': ('lit', 'HAND'), 'gbuffers_hand_water': ('lit', 'HAND'),
 'gbuffers_textured_lit': ('lit', 'PARTICLE'), 'gbuffers_particles_translucent': ('lit', 'PARTICLE'), 'gbuffers_textured': ('simple', ''),
 'gbuffers_water': ('water', ''), 'gbuffers_clouds': ('clouds', ''), 'gbuffers_skybasic': ('nothing', ''), 'gbuffers_skytextured': ('nothing', ''),
 'gbuffers_basic': ('simple', 'UNTEXTURED SELECTION'), # no gbuffers_line: with it Iris stops giving lines their width
 'gbuffers_lightning': ('simple', 'UNTEXTURED BEAM'), 'gbuffers_beaconbeam': ('simple', 'BEAM'),
 'gbuffers_armor_glint': ('simple', ''), 'gbuffers_spidereyes': ('simple', 'EYES'), 'gbuffers_damagedblock': ('simple', 'CRACKS'), 'gbuffers_weather': ('simple', 'WEATHER')}
SCREEN = {'deferred': 'ssao', 'deferred1': 'world', 'composite': 'late', 'composite1': 'dof', 'composite2': 'taa', 'composite3': 'motionblur', 'composite4': 'glow', 'composite5': 'grade', 'final': 'final'}

def files():
    f = {'shaders/lib/settings.glsl': settings(), 'shaders/shaders.properties': properties(), 'shaders/lang/en_us.lang': lang(),
         'README.txt': open(os.path.join(HERE, 'README.txt'), encoding='utf-8').read(),
         'LICENSE': open(os.path.join(HERE, 'LICENSE'), encoding='utf-8').read()}
    for d in ('lib', 'program'):
        for n in os.listdir(os.path.join(HERE, 'src', d)):
            if n != 'settings.glsl': f['shaders/%s/%s' % (d, n)] = open(os.path.join(HERE, 'src', d, n), encoding='utf-8').read()
    for n in ('block.properties', 'entity.properties', 'dimension.properties'): f['shaders/' + n] = open(os.path.join(HERE, 'src', n), encoding='utf-8').read()
    for folder, dim in (('world0/', ''), ('world-1/', 'NETHER'), ('world1/', 'END')):
        progs = dict(GBUFFERS)
        if not dim: progs['shadow'] = ('shadow', '')
        for n, (p, defs) in progs.items():
            head = '#version 330 compatibility\n' + ''.join('#define %s\n' % d for d in (dim + ' ' + defs).split())
            f['shaders/%s%s.vsh' % (folder, n)] = head + '#define VSH\n#include "/program/%s.glsl"\n' % p
            f['shaders/%s%s.fsh' % (folder, n)] = head + '#define FSH\n#include "/program/%s.glsl"\n' % p
        for n, p in SCREEN.items():
            head = '#version 330 compatibility\n' + ('#define %s\n' % dim if dim else '')
            f['shaders/%s%s.vsh' % (folder, n)] = head + '#include "/program/screen_vsh.glsl"\n'
            f['shaders/%s%s.fsh' % (folder, n)] = head + '#include "/program/%s.glsl"\n' % p
    return f

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, 'Matcha-%s.zip' % VERSION)
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        for n, t in sorted(files().items()): z.writestr(zipfile.ZipInfo(n, (2026, 12, 22, 0, 0, 0)), t, zipfile.ZIP_DEFLATED)
    print('wrote', os.path.basename(out), len(files()), 'files,', len(O) + len(CONST), 'options')
