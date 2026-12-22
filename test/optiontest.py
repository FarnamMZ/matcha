"""Writes test plans that change every option once, or (with 'report') lists options whose picture did not change."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')); import build as b
S = sys.argv[2]
SC = {'day': 'c:scene.txt c:close.txt o:warm|', 'cloud': 'c:scene.txt look:0_-30', 'pool': 'c:scene.txt c:pool.txt', 'under': 'c:scene.txt c:under.txt c:spec.txt o:warm|', 'cave': 'c:scene.txt c:cave.txt',
      'night': 'c:scene.txt c:show.txt c:nite.txt', 'dusk': 'c:scene.txt c:show.txt c:dusk.txt', 'nether': 'c:scene.txt c:nether.txt c:nether.txt c:spec.txt o:warm|', 'end': 'c:scene.txt c:end.txt c:end.txt', 'box': 'gui:1 c:scene.txt c:box.txt', 'held': 'c:scene.txt c:cave.txt c:held.txt', 'move': 'c:scene.txt c:day.txt spin:-0.5 o:warm|'}
def scene(n):
    if n in ('CUSTOM_BOX',) or n.startswith('BOX_'): return 'box'
    if n == 'HAND_LIGHT': return 'held'
    if n.startswith(('MOTION',)): return 'move'
    if n in ('CAVE_LIGHT', 'TORCH_STRENGTH', 'TORCH_WARMTH', 'GLOW_STRENGTH'): return 'cave'
    if n.startswith('NIGHT_EYE') or n == 'STARS': return 'night'
    if n == 'SUNSET_STRENGTH': return 'dusk'
    if n.startswith(('CLOUD', 'CUSTOM_CLOUD', 'SKY_', 'CUSTOM_SKY', 'SUN_RAYS', 'RAY_')): return 'cloud'
    if n.startswith(('UNDERWATER', 'CAUST')) or n == 'WATER_DENSITY': return 'under'
    if n.startswith(('WATER', 'REFLECT')): return 'pool'
    if n.startswith(('NFOG', 'NETHER', 'HEAT')): return 'nether'
    if n.startswith(('EFOG', 'END_')): return 'end'
    return 'day'
NEED = {'CLOUD_R': 'CUSTOM_CLOUDS', 'CLOUD_G': 'CUSTOM_CLOUDS', 'CLOUD_B': 'CUSTOM_CLOUDS', 'SKY_R': 'CUSTOM_SKY', 'SKY_G': 'CUSTOM_SKY', 'SKY_B': 'CUSTOM_SKY', 'FOG_R': 'CUSTOM_FOG', 'FOG_G': 'CUSTOM_FOG', 'FOG_B': 'CUSTOM_FOG',
        'MONO_R': 'MONO', 'MONO_G': 'MONO', 'MONO_B': 'MONO', 'MONO_A': 'MONO', 'GRAIN_STRENGTH': 'FILM_GRAIN', 'BOX_R': 'CUSTOM_BOX', 'BOX_G': 'CUSTOM_BOX', 'BOX_B': 'CUSTOM_BOX',
        'DOF_MODE': 'DEPTH_OF_FIELD', 'DOF_RANGE': 'DEPTH_OF_FIELD', 'DOF_STRENGTH': 'DEPTH_OF_FIELD', 'MOTION_BLUR_STRENGTH': 'MOTION_BLUR', 'MOTION_BLUR_NOISE': 'MOTION_BLUR'}
def far_value(n, d, v):  # the value farthest from the default
    if n in ('TONEMAP',): return '4'
    try: return max(v, key=lambda x: abs(float(x) - float(d)))
    except ValueError: return v[-1]
ONLY = set(sys.argv[3].split(',')) if sys.argv[1] == 'plan' and len(sys.argv) > 3 else None
tests = {}
for n, (k, d, v, *_ ) in b.O.items(): tests.setdefault(scene(n), []).append((n, str(not d).lower() if k == b.B else far_value(n, d, v)))
for n, (t, d, v, *_ ) in b.CONST.items(): tests['day'].append((n, far_value(n, d, v)))
if ONLY: tests = {s: [x for x in l if x[0] in ONLY] for s, l in tests.items()}
def base(n): return 'b_%s_%s' % (scene(n) if n in b.O else 'day', NEED.get(n, ''))
if sys.argv[1] == 'plan':
    groups = [['day'], ['cloud', 'night', 'dusk', 'cave', 'held', 'box'], ['pool', 'under', 'end'], ['nether', 'move']]
    for g, names in enumerate(groups, 1):
        out = ['pack:PACK', 'gui:0']
        for s in names:
            if not tests.get(s): continue
            out += [x.replace('_', ' ') if x.startswith('look') else x for x in SC[s].split()]
            for r in ('', '2'):
                for need in sorted({NEED.get(n, '') for n, _ in tests[s]}):
                    if s == 'move': out.append('c:day.txt')
                    out.append('o:b_%s_%s%s|%s' % (s, need, r, need and need + '=true'))
                    if r == '' or True:
                        if r == '2': continue
                        for n, val in tests[s]:
                            if NEED.get(n, '') != need: continue
                            if s == 'move': out.append('c:day.txt')
                            out.append('o:t_%s|%s%s=%s' % (n, need and need + '=true,', n, val))
            if s in ('box', ): out.append('gui:0')
            if s == 'move': out.append('spin:0')
        open(S + '/plan%d.txt' % g, 'w', newline='\n').write('\n'.join(out) + '\n')
        print(g, len(out))
else:
    from PIL import Image, ImageChops
    import numpy as np
    d = sys.argv[3]
    def im(n): return np.asarray(Image.open('%s/%s/%s.png' % (S, d, n)).convert('RGB'), dtype=float)
    for s in tests:
        for n, val in tests[s]:
            try: a, a2, x = im(base(n)), im(base(n) + '2'), im('t_' + n)
            except FileNotFoundError as e:
                if len(sys.argv) < 5: print('MISSING', n)
                continue
            # pixels that differ from both normal pictures, against pixels that differ between those two
            new = (np.minimum(np.abs(x - a).max(2), np.abs(x - a2).max(2)) > 6).sum(); noise = (np.abs(a - a2).max(2) > 6).sum()
            print('%-9s %-22s=%-7s %7d changed, noise %6d' % ('ok' if new > 60 + noise * 0.35 else 'CHECK', n, val, new, noise))
