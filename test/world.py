"""Writes the commands that build the Matcha test world:  python test/world.py <scene folder> <houses folder>
The houses folder holds village house .nbt files taken from the game (only their size and doors are read here)."""
import sys, os, struct, gzip
OUT, HOUSES = sys.argv[1], sys.argv[2]
X0, X1, Z0, Z1, G = 0, 111, -228, -133, 66        # park area and height of its grass
P = {}                                            # part name -> commands
def part(n): P[n] = []; return P[n].append

def nbt(b):
    p = [0]
    def u(f, n): v = struct.unpack_from('>' + f, b, p[0]); p[0] += n; return v[0]
    def st(): n = u('H', 2); s = b[p[0]:p[0] + n]; p[0] += n; return s.decode('utf8')
    def rd(t):
        if t in (1, 2, 3, 4, 5, 6): return u(' bhiqfd'[t], (0, 1, 2, 4, 8, 4, 8)[t])
        if t == 8: return st()
        if t == 7: return [u('b', 1) for _ in range(u('i', 4))]
        if t == 11: return [u('i', 4) for _ in range(u('i', 4))]
        if t == 12: return [u('q', 8) for _ in range(u('i', 4))]
        if t == 9: k = u('b', 1); return [rd(k) for _ in range(u('i', 4))]
        d = {}
        while True:
            k = u('b', 1)
            if not k: return d
            n = st(); d[n] = rd(k)
    u('b', 1); st(); return rd(10)

def house(c, style, name, x, z):
    """Places a house with its smallest corner at x, z and its door to the south; returns its width and depth."""
    d = nbt(gzip.open(os.path.join(HOUSES, name + '.nbt')).read()); w, h, l = d['size']
    jig = [(b['pos'], b['nbt'], d['palette'][b['state']]['Properties']['orientation']) for b in d['blocks'] if 'final_state' in b.get('nbt', {})]
    door = next((o.split('_')[0] for _, n, o in jig if 'entrance' in n.get('name', '')), 'south')
    turn = {'south': 0, 'east': 1, 'north': 2, 'west': 3}[door] if door in ('south', 'east', 'north', 'west') else 0
    rot = lambda a, b: [(a, b), (-b, a), (-a, -b), (b, -a)][turn]
    cs = [rot(a, b) for a in (0, w - 1) for b in (0, l - 1)]; ox, oz = x - min(a for a, _ in cs), z - min(b for _, b in cs)
    c('place template minecraft:village/%s/houses/%s %d %d %d %s' % (style, name, ox, G, oz, ('none', 'clockwise_90', '180', 'counterclockwise_90')[turn]))
    for (a, y, b), n, _ in jig: # what the game would put there itself
        a, b = rot(a, b); s = n['final_state']
        if s.split('[')[0] in ('minecraft:structure_void',): s = 'minecraft:air'
        c('setblock %d %d %d %s' % (ox + a, G + y, oz + b, s if turn == 0 or '[' not in s else s.split('[')[0]))
    return (w, l) if turn % 2 == 0 else (l, w)

def sign(c, x, y, z, text, cmds=(), color='white', block='oak_wall_sign[facing=south]'):
    lines = (['', text] if len(text) < 15 else ['', text.rsplit(' ', 1)[0], text.rsplit(' ', 1)[1]]) + ['', '', '']
    out, cmds = [], list(cmds)
    for i in range(4):
        e = ',click_event:{action:"run_command",command:"%s"}' % cmds[i] if i < len(cmds) else ''
        out.append('{text:"%s",bold:true%s}' % (lines[i], e))
    c('setblock %d %d %d minecraft:%s{is_waxed:1b,front_text:{has_glowing_text:1b,color:"%s",messages:[%s]}}' % (x, y, z, block, color, ','.join(out)))

c = part('load')
for l in ('difficulty easy', 'gamemode creative @a', 'gamerule spawn_mobs false', 'gamerule advance_time false', 'gamerule advance_weather false', 'gamerule mob_griefing false',
          'gamerule random_tick_speed 0', 'gamerule fire_spread_radius_around_player 0', 'time set noon', 'weather clear', 'forceload add %d %d %d %d' % (X0 - 16, Z0 - 16, X1 + 16, Z1 + 16),
          'tp @a 56 110 -180 180 60'): c(l)

c = part('ground')
for y in range(G + 1, G + 46, 3): c('fill %d %d %d %d %d %d minecraft:air' % (X0, y, Z0, X1, y + 2, Z1))
c('fill %d %d %d %d %d %d minecraft:dirt' % (X0, G - 3, Z0, X1, G - 1, Z1)); c('fill %d %d %d %d %d %d minecraft:grass_block' % (X0, G, Z0, X1, G, Z1))
c('kill @e[type=item]')
c('fill 54 %d %d 58 %d %d minecraft:dirt_path' % (G, Z0 + 8, G, Z1)); c('fill 56 %d %d 56 %d %d minecraft:stone_bricks' % (G, Z0 + 8, G, Z1))
for z in (-183, -146): c('fill 2 %d %d 109 %d %d minecraft:dirt_path' % (G, z, G, z + 1))
for i, z in enumerate(range(Z0 + 14, Z1, 16)):
    for x in (52, 60): c('setblock %d %d %d minecraft:oak_fence' % (x, G + 1, z)); c('setblock %d %d %d minecraft:oak_fence' % (x, G + 2, z)); c('setblock %d %d %d minecraft:lantern' % (x, G + 3, z))

c = part('houses')
x = 3; z = -181; deep = 0
for s, n in (('plains', 'plains_small_house_1'), ('plains', 'plains_library_1'), ('desert', 'desert_small_house_1'), ('taiga', 'taiga_medium_house_1'), ('savanna', 'savanna_small_house_1'),
             ('snowy', 'snowy_small_house_1'), ('plains', 'plains_temple_4'), ('plains', 'plains_weaponsmith_1')):
    d = nbt(gzip.open(os.path.join(HOUSES, n + '.nbt')).read())['size']; m = max(d[0], d[2])
    if x + m > 52: x = 3; z += deep + 2; deep = 0
    w, l = house(c, s, n, x, z); print('%-24s %3d %4d  size %s -> z %d' % (n, x, z, d, z + l)); x += w + 2; deep = max(deep, l)
c('kill @e[type=item]'); c('kill @e[type=villager]'); c('kill @e[type=iron_golem]'); c('kill @e[type=cat]')

c = part('water')   # stairs of depth 1 to 20 on the right of the path, with a waterfall behind it
c('fill 63 %d -227 109 %d -187 minecraft:sandstone' % (G - 14, G - 1)); c('fill 63 %d -227 109 %d -187 minecraft:sandstone' % (G - 24, G - 15)); c('fill 63 %d -227 109 %d -187 minecraft:sand' % (G, G))
for i, d in enumerate((1, 2, 3, 4, 6, 9, 12, 16, 20)):
    a = 64 + 5 * i
    c('fill %d %d -222 %d %d -189 minecraft:water' % (a, G - d, a + 4, G - 1)); c('fill %d %d -222 %d %d -189 minecraft:air' % (a, G, a + 4, G))
    c('fill %d %d -222 %d %d -189 minecraft:sand' % (a, G - d - 1, a + 4, G - d - 1))
    c('setblock %d %d -195 minecraft:oak_log' % (a + 1, G - d)); c('setblock %d %d -200 minecraft:sea_lantern' % (a + 3, G - d - 1))
    if d > 2: c('fill %d %d -205 %d %d -205 minecraft:kelp_plant' % (a + 2, G - d, a + 2, G - 3)); c('setblock %d %d -205 minecraft:kelp' % (a + 2, G - 2))
    for k, t in enumerate(('tube', 'brain', 'bubble', 'fire', 'horn')): c('setblock %d %d %d minecraft:%s_coral_block' % (a + (k * 2) % 5, G - d - 1, -209 - k, t)); c('setblock %d %d %d minecraft:%s_coral%s' % (a + (k * 2) % 5, G - d, -209 - k, t, '' if d > 0 else '_fan'))
    sign(c, a + 2, G + 1, -188, '%d deep' % d, block='oak_sign[rotation=0]')
c('fill 74 %d -227 84 %d -223 minecraft:stone' % (G + 1, G + 9)); c('fill 76 %d -226 82 %d -224 minecraft:mossy_cobblestone' % (G + 8, G + 10)); c('fill 78 %d -225 80 %d -224 minecraft:air' % (G + 10, G + 10))
c('fill 78 %d -223 80 %d -223 minecraft:air' % (G + 9, G + 10)); c('fill 78 %d -224 80 %d -224 minecraft:water' % (G + 9, G + 9)); c('fill 78 %d -225 80 %d -225 minecraft:stone' % (G + 9, G + 9))
c('fill 63 %d -200 63 %d -196 minecraft:oak_planks' % (G, G)); c('fill 64 %d -199 72 %d -197 minecraft:oak_slab[type=top]' % (G, G))

c = part('glass')   # stained glass, leaves and plain glass with something behind each
COL = 'white light_gray gray black brown red orange yellow lime green cyan light_blue blue purple magenta pink'.split()
c('fill 3 %d -226 50 %d -205 minecraft:smooth_stone' % (G, G))
for i, k in enumerate(COL): c('fill %d %d -210 %d %d -210 minecraft:%s_stained_glass' % (3 + i * 3, G + 1, 4 + i * 3, G + 3, k))
for i in range(8): c('summon %s %d.0 %d -212.0 {NoAI:1b,PersistenceRequired:1b,Silent:1b,Rotation:[0f,0f]}' % (('pig', 'cow', 'sheep', 'villager')[i % 4], 5 + i * 6, G + 1))
LEAF = 'oak spruce birch jungle acacia dark_oak cherry mangrove azalea flowering_azalea pale_oak'.split()
for i, k in enumerate(LEAF): c('fill %d %d -218 %d %d -217 minecraft:%s_leaves[persistent=true]' % (4 + i * 4, G + 1, 6 + i * 4, G + 3, k))
c('fill 6 %d -224 14 %d -224 minecraft:glass' % (G + 1, G + 4)); c('fill 18 %d -224 26 %d -224 minecraft:ice' % (G + 1, G + 4)); c('fill 30 %d -224 36 %d -224 minecraft:slime_block' % (G + 1, G + 3)); c('fill 40 %d -224 46 %d -224 minecraft:tinted_glass' % (G + 1, G + 3))
for i in (10, 22, 33, 43): c('summon mannequin %d %d -225.5 {NoGravity:1b,Rotation:[0f,0f],CustomNameVisible:1b,CustomName:{text:"Behind glass",color:"aqua"}}' % (i, G + 1))

c = part('mobs')    # standing still, with SkyBlock-like names
c('fill 3 %d -203 50 %d -185 minecraft:stone_bricks' % (G, G))
MOBS = ('zombie', 'Zombie', 'red'), ('skeleton', 'Skeleton', 'red'), ('creeper', 'Creeper', 'green'), ('spider', 'Spider', 'red'), ('enderman', 'Enderman', 'dark_purple'), ('iron_golem', 'Iron Golem', 'white'), ('witch', 'Witch', 'light_purple'), ('blaze', 'Blaze', 'gold'), ('slime', 'Slime', 'green'), \
       ('villager', 'Bazaar', 'gold'), ('horse', 'Horse', 'yellow'), ('wolf', 'Wolf', 'gray'), ('chicken', 'Chicken', 'yellow'), ('mooshroom', 'Mooshroom', 'red'), ('bee', 'Bee', 'yellow'), ('fox', 'Fox', 'gold'), ('allay', 'Allay', 'aqua'), ('panda', 'Panda', 'white')
for i, (m, n, k) in enumerate(MOBS):
    x, z = 6 + (i % 9) * 5, -199 if i < 9 else -193
    c('summon %s %d.5 %d %d.5 {NoAI:1b,PersistenceRequired:1b,Silent:1b,Rotation:[0f,0f],CustomNameVisible:1b,CustomName:[{text:"[Lv%d] ",color:"gray"},{text:"%s ",color:"%s"},{text:"100/100",color:"green"},{text:"\\u2764",color:"red"}]%s}' % (m, x, G + 1, z, 5 + i * 5, n, k, ',Size:2' if m == 'slime' else ''))
for i, (n, k) in enumerate((('Hub Selector', 'green'), ('Auction Master', 'gold'), ('Banker', 'yellow'), ('CLICK', 'yellow'))):
    c('summon mannequin %d.5 %d -187.5 {NoGravity:1b,Rotation:[0f,0f],CustomNameVisible:1b,CustomName:{text:"%s",color:"%s",bold:true}}' % (8 + i * 6, G + 1, n, k))
for i, a in enumerate(('leather', 'iron', 'golden', 'diamond', 'netherite')):
    c('summon armor_stand %d.5 %d -187.5 {ShowArms:1b,Rotation:[0f,0f],equipment:{%s,mainhand:{id:"minecraft:%s_sword"}}}' % (32 + i * 3, G + 1, ','.join('%s:{id:"minecraft:%s_%s"}' % (s, a, p) for s, p in (('head', 'helmet'), ('chest', 'chestplate'), ('legs', 'leggings'), ('feet', 'boots'))), {'leather': 'wooden'}.get(a, a)))
c('fill 47 %d -189 49 %d -189 minecraft:stone_bricks' % (G + 1, G + 4)); c('summon armor_stand 48.5 %d -190.5 {Invisible:1b,NoGravity:1b,CustomNameVisible:1b,CustomName:{text:"Tag behind a wall",color:"yellow",bold:true}}' % (G + 1))
c('summon text_display 27 %d -186 {billboard:"center",text:[{text:"SKYBLOCK\\n",color:"yellow",bold:true},{text:"Floating text ",color:"aqua"},{text:"test",color:"light_purple"}]}' % (G + 5))

c = part('dark')    # a hall without daylight, one light per bay
c('fill 63 %d -181 109 %d -160 minecraft:deepslate_bricks' % (G, G + 9)); c('fill 64 %d -180 108 %d -161 minecraft:air' % (G + 1, G + 8)); c('fill 63 %d -172 63 %d -169 minecraft:air' % (G + 1, G + 4)); c('fill 64 %d -172 65 %d -169 minecraft:air' % (G + 1, G + 4))
c('fill 66 %d -173 66 %d -168 minecraft:deepslate_tiles' % (G + 1, G + 8))   # keeps the daylight out
for i, (b, y) in enumerate((('torch', 1), ('soul_torch', 1), ('lantern', 1), ('glowstone', 1), ('sea_lantern', 1), ('redstone_lamp[lit=true]', 1), ('shroomlight', 1), ('ochre_froglight', 1), ('campfire', 1), ('end_rod', 1))):
    a = 69 + i * 4; c('fill %d %d -180 %d %d -174 minecraft:%s' % (a + 1, G + 1, a + 1, G + 6, 'polished_blackstone' if i % 2 else 'stone')); c('setblock %d %d -177 minecraft:%s' % (a - 1, G + y, b))
c('fill 98 %d -168 106 %d -163 minecraft:lava' % (G, G)); c('fill 84 %d -168 92 %d -163 minecraft:water' % (G - 2, G)); c('fill 84 %d -168 92 %d -163 minecraft:stone' % (G - 3, G - 3))
c('fill 70 %d -166 74 %d -163 minecraft:amethyst_block' % (G + 1, G + 2)); 
for i, o in enumerate('coal iron gold redstone lapis diamond emerald copper'.split()): c('fill %d %d -161 %d %d -161 minecraft:deepslate_%s_ore' % (68 + i * 2, G + 2, 68 + i * 2, G + 3, o))
c('summon mannequin 80.5 %d -165.5 {NoGravity:1b,Rotation:[180f,0f],CustomNameVisible:1b,CustomName:{text:"In the dark",color:"red"}}' % (G + 1))

c = part('colours') # every colour as concrete, wool, terracotta and glazed terracotta; then building blocks
for i, k in enumerate(COL):
    for j, b in enumerate(('concrete', 'wool', 'terracotta', 'glazed_terracotta')): c('fill %d %d -156 %d %d -156 minecraft:%s_%s' % (62 + i * 3, G + 1 + 2 * j, 64 + i * 3, G + 2 + 2 * j, k, b))
for i, b in enumerate('stone cobblestone stone_bricks bricks andesite diorite granite quartz_block prismarine sandstone oak_planks spruce_planks birch_planks cherry_planks hay_block iron_block gold_block diamond_block emerald_block obsidian'.split()):
    c('fill %d %d -151 %d %d -150 minecraft:%s' % (62 + (i % 10) * 5 - (i % 10 == 9), G + 1 + 0, 64 + (i % 10) * 5 - (i % 10 == 9), G + 2, b) if i < 10 else 'fill %d %d -151 %d %d -151 minecraft:%s' % (62 + (i % 10) * 5 - (i % 10 == 9), G + 3, 64 + (i % 10) * 5 - (i % 10 == 9), G + 4, b))

c = part('plants')
for i, f in enumerate(('oak', 'birch', 'spruce', 'cherry', 'acacia', 'dark_oak', 'azalea_tree')):
    x = 5 + i * 7 if i < 6 else 66
    if f == 'dark_oak': c('fill %d %d -138 %d %d -137 minecraft:grass_block' % (x, G, x + 1, G))
    c('place feature minecraft:%s %d %d -138' % (f, x, G + 1))
for i, f in enumerate(('fancy_oak', 'jungle_tree', 'mangrove', 'huge_red_mushroom', 'huge_brown_mushroom')): c('place feature minecraft:%s %d %d -138' % (f, 74 + i * 8, G + 1))
FL = 'poppy dandelion blue_orchid allium azure_bluet red_tulip orange_tulip oxeye_daisy cornflower lily_of_the_valley fern short_grass short_grass short_grass short_grass'.split()
import random; random.seed(3)
for _ in range(260):
    x, z = random.randint(2, 109), random.choice((random.randint(-144, -134), random.randint(-144, -134), random.randint(-149, -147), random.randint(-159, -157)))
    if not 53 <= x <= 59 and (z > -146 or x > 60): c('fill %d %d %d %d %d %d minecraft:%s keep' % (x, G + 1, z, x, G + 1, z, random.choice(FL)))

def go(x, y, z, yaw=180, pitch=10, dim='overworld'): return ['execute in minecraft:%s run tp @s %s %s %s %s %s' % (dim, x, y, z, yaw, pitch)]
fall = 'effect give @s minecraft:slow_falling 12 0 true'
c = part('signs')   # the control walls beside the start
for a in (46, 61): c('fill %d %d -144 %d %d -144 minecraft:stone_bricks' % (a, G + 1, a + 5, G + 4)); c('fill %d %d -144 %d %d -144 minecraft:sea_lantern' % (a, G + 5, a + 5, G + 5))
def wall(a, title, rows, color):
    sign(c, a + 2, G + 4, -143, title, color='yellow'); sign(c, a + 3, G + 4, -143, 'click signs', color='yellow')
    for i, (t, cmds) in enumerate(rows): sign(c, a + i % 6, G + 3 - i // 6, -143, t, cmds, color)
wall(46, 'TIME', [(t, ['time set %d' % v]) for t, v in (('Sunrise', 23200), ('Morning', 1500), ('Noon', 6000), ('Afternoon', 9500), ('Sunset', 12600), ('Dusk', 13200), ('Evening', 14500), ('Night', 16500), ('Midnight', 18000))]
     + [('Clear', ['weather clear']), ('Rain', ['weather rain']), ('Thunder', ['weather thunder']), ('Time runs', ['gamerule advance_time true']), ('Time stops', ['gamerule advance_time false']),
        ('Night vision', ['effect give @s minecraft:night_vision infinite 0 true']), ('Effects off', ['effect clear @s']), ('Moon full', ['time set 18000']), ('Moon half', ['time set 66000'])], 'white')
wall(61, 'GO TO', [('Houses', go(28, G + 1, -147)), ('Mobs', go(27, G + 1, -183)), ('Glass', go(27, G + 1, -205)), ('Water', go(86, G + 1, -186, 180, 20)), ('Dark hall', go(68, G + 1, -170, -90, 5)), ('Colours', go(86, G + 1, -146)),
     ('Lake', go(100, 70, -236, 180, 5)), ('Mountain', go(-352, 145, -352, -60, 10)), ('Cherry trees', go(-250, 124, -300, 180, 5)), ('Real village', go(-928, 120, -1072) + [fall]), ('Deep ocean', go(192, 75, -928, 180, 20) + [fall]), ('Forest', go(56, 69, -118, 0, 0)),
     ('Nether', go(0.5, 81, -5, 0, 5, 'the_nether')), ('The End', go(0.5, 81, -5, 0, 5, 'the_end'))], 'aqua')
for d in ('nether', 'end'): sign(lambda s, d=d: c('execute in minecraft:the_%s run %s' % (d, s)), 2, 80, -6, 'Back', go(56.5, G + 1, -134.5), 'aqua', 'oak_sign[rotation=8]')
c('setworldspawn 56 %d -135 180 0' % (G + 1)); c('gamerule respawn_radius 0'); c('forceload remove all'); c('execute in minecraft:the_nether run forceload remove all'); c('execute in minecraft:the_end run forceload remove all')
c('kill @e[type=item]'); c('clear @a'); c('effect clear @a'); c('time set noon'); c('tp @a 56.5 %d -134.5 180 0' % (G + 1))
for n, l in P.items(): open(os.path.join(OUT, '_w_%s.txt' % n), 'w', encoding='utf-8', newline='\n').write('\n'.join(l) + '\n')
print({n: len(l) for n, l in P.items()})
