"""The 3D models of Restaurant Empire.  Blender -b --factory-startup -P tools/build_models.py"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + '/../addons/bt_engine/tools')
from models_common import *
WOOD, DARK, STEEL, BRASS, CREAM, LEAFY, BANANA = '#a86a3c', '#6a3f24', '#cdd5da', '#e0a83a', '#fff3dc', ('#3f8f3a', '#8fce5c'), '#4fa548'
bit(); cloud(); slab(); disc(); star(); tree(); tree('round', leaf=('#4f9e4a', '#a8d86a'), wide=.85, seed=5); bush(flower='#ff9ab8'); flower(); rock(); grass(); lamp()

# ---- animals ----
FUR['cow'] = ('#f6f1ea', '#f5c4b4', '#6a4630')
def apron_cook(k): return dict(top='#ffffff', pants='#5a5f74', apron='#f3ead8', hat=chef)
def bow(c): return lambda m, h: [m.ball((.1, .07, .05), (.09 * k, h - .3, .25), c, r=(0, 0, 20 * k)) for k in (-1, 1)]
biped('bear', 'bear', '#3f7fc0', '#4a4f66'); biped('rabbit', 'rabbit', '#e06a94', '#e06a94', skirt=True); biped('cat', 'cat', '#4aa37a', '#5a4630'); biped('dog', 'dog', '#d0503c', '#3f5570', scarf='#ffd24a')
m = biped('cow', 'cow', '#5a78c8', '#5a78c8', skirt=True); [m.tube([(.14 * k, 1.44, 0), (.22 * k, 1.56, 0), (.2 * k, 1.64, .02)], [.05, .035, .01], '#d8c49a') for k in (-1, 1)]; m.ball((.13, .12, .1), (.17, 1.34, .17), '#5a3c2a')
biped('panda', 'panda', '#e8863a', '#3c4050'); biped('goat', 'goat', '#8a5ab8', '#4f4664', scarf='#f2efe6')
OWL = FUR['owl']; FUR['owl'] = ('#36b36a', '#f6e27a', '#e8442e'); m = biped('parrot', 'owl', '#e8a62c', '#37658a'); [m.ball((.05, .17, .04), (x, 1.52, -.03), c, r=(-20, 0, -x * 160)) for x, c in ((-.1, '#e8442e'), (0, '#ffd24a'), (.1, '#3f8fe0'))]
FUR['owl'] = ('#1f7fa8', '#bfe9f2', '#1a5f86'); m = biped('peacock', 'owl', '#ffffff', '#2b3348', apron='#c0392b')
for i in range(7): a = math.radians(-60 + i * 20); m.tube([(0, .5, -.24), (math.sin(a) * .5, .5 + math.cos(a) * .5, -.34)], [.05, .035], '#2f9c6a', n=6); m.ball((.13, .13, .03), (math.sin(a) * .62, .5 + math.cos(a) * .62, -.36), '#2f9c6a'); m.ball((.07, .07, .035), (math.sin(a) * .62, .5 + math.cos(a) * .62, -.345), '#2b55c8'); m.ball((.035, .035, .04), (math.sin(a) * .62, .5 + math.cos(a) * .62, -.335), '#ffd24a', n=1)
FUR['owl'] = OWL
biped('elephant', 'elephant', **apron_cook(0)); biped('tiger', 'tiger', **apron_cook(1)); biped('monkey', 'monkey', '#ffffff', '#2b3348', apron='#c0392b', hat=bow('#2b2b36'))

# ---- kitchen: every station is a counter 1.3 wide with its own top ----
def counter(name, c='#c8643c'):
    m = Model(name); m.box((1.24, .66, .78), (0, .04, 0), c, bevel=.05); m.box((1.32, .1, .86), (0, .68, 0), '#f4ead6', bevel=.035); m.box((1.1, .06, .7), (0, 0, 0), DARK, bevel=.02)
    for k in (-1, 1): m.box((.5, .44, .05), (.29 * k, .14, .385), '#ffffff' if c != '#f4ead6' else WOOD, bevel=.03); m.box((.44, .38, .07), (.29 * k, .17, .385), c, bevel=.03); m.ball(.03, (.1 * k, .38, .44), BRASS, n=1, mat=METAL)
    return m
m = counter('coffee', '#8a5136'); m.cyl(.2, .5, (-.3, .78, -.05), BRASS, n=20, mat=METAL); m.cyl(.21, .05, (-.3, 1.0, -.05), '#b8842a', n=20, mat=METAL); m.ball((.2, .13, .2), (-.3, 1.28, -.05), BRASS, cut=0.0, mat=METAL); m.ball(.04, (-.3, 1.43, -.05), DARK, n=1); m.cyl(.03, .12, (-.3, .92, .14), '#b8842a', n=8, r=(90, 0, 0), mat=METAL)
for i in range(3): m.cyl(.07, .12, (.08 + i * .2, .78, .14 - .12 * (i % 2)), STEEL, top=.085, n=14, mat=METAL); m.cyl(.07, .02, (.08 + i * .2, .885, .14 - .12 * (i % 2)), '#c98a50', n=14, bevel=0)
m.cyl(.14, .3, (.36, .78, -.2), '#ffffff', top=.11, n=14); m.ball((.08, .03, .08), (.36, 1.08, -.2), '#ffffff')
m = counter('steamer', '#3f8a6a')
for i in range(3): m.cyl(.34, .17, (-.08, .8 + i * .18, 0), ('#d8a860', '#ecc888'), n=22, bevel=.03); m.cyl(.36, .035, (-.08, .8 + i * .18, 0), '#b07a3c', n=22, bevel=0)
m.cyl(.36, .1, (-.08, 1.34, 0), '#ecc888', top=.24, n=22); m.ball(.055, (-.08, 1.47, 0), '#b07a3c', n=1)
for i in range(3): m.ball((.1, .05, .1), (.44, .81 + .07 * i, .18), '#ffffff')
m = counter('griddle', '#b8442c'); m.cyl(.46, .08, (-.06, .78, 0), '#35363e', n=26, mat=METAL); m.ball((.36, .025, .34), (-.06, .87, 0), '#e8b25a'); m.ball((.22, .03, .2), (-.06, .872, 0), '#f6d48a'); m.box((.05, .03, .4), (.3, .9, .2), DARK, bevel=.01, r=(0, 40, 0)); m.box((.16, .02, .14), (.16, .89, .04), STEEL, bevel=.005, r=(0, 40, 0), mat=METAL); m.cyl(.09, .16, (.5, .78, -.22), BRASS, n=12, mat=METAL)
m = counter('pot', '#d08a2c'); m.lathe([(0, .0), (.28, 0), (.38, .12), (.4, .28), (.33, .42), (.36, .47), (.3, .47), (.28, .4)], (-.1, .78, 0), BRASS, n=24, mat=METAL); m.cyl(.29, .03, (-.1, 1.15, 0), '#d8642a', n=20, bevel=0); [m.ball((.06, .04, .05), (-.1 + .15 * math.cos(a), 1.19, .15 * math.sin(a)), c, n=1) for a, c in ((0, '#5fae44'), (2, '#f2c94c'), (4, '#e8442e'))]; m.tube([(.05, 1.15, .05), (.2, 1.5, .1)], .02, STEEL, mat=METAL); m.ball((.09, .12, .09), (.46, .9, .12), '#e8d4a0')
m = counter('fryer', '#4a6a9a'); m.lathe([(0, 0), (.16, 0), (.36, .12), (.42, .26), (.37, .26), (.3, .16), (0, .14)], (-.08, .78, 0), '#3a3b44', n=24, mat=METAL); m.cyl(.33, .02, (-.08, .97, 0), '#e8b02c', n=22, bevel=0, mat=SHINY); [m.ball(.08, (-.08 + .18 * math.cos(a), 1.0, .18 * math.sin(a)), '#d8862c', lumps=.15, seed=int(a * 3)) for a in (0, 1.2, 2.5, 3.8, 5)]; [m.ring(.06, .02, (-.08 + .46 * k, 1.03, 0), '#3a3b44', n=12, m=6, mat=METAL) for k in (-1, 1)]; m.cyl(.16, .05, (.46, .78, .14), STEEL, n=16, mat=METAL); m.ball(.07, (.46, .86, .14), '#d8862c', lumps=.15)
m = counter('sweets', '#c85a8a')
for i, (r, y) in enumerate(((.36, .8), (.25, 1.06), (.15, 1.3))):
    m.cyl(.04, .24, (-.1, y, 0), '#ffffff', n=10); m.cyl(r, .03, (-.1, y, 0), '#ffffff', n=24, mat=SHINY)
    for j in range(9 - i * 2): a = j * math.tau / (9 - i * 2); m.ball(.07, (-.1 + math.cos(a) * r * .74, y + .08, math.sin(a) * r * .74), ('#ffa63d', '#fff3dc', '#f07a9a', '#9ad05a')[(i + j) % 4], n=1 if i else 2)
m.cyl(.1, .22, (.44, .78, .1), '#ffd9e6', n=14, mat=SHINY); m.ball((.11, .04, .11), (.44, 1.01, .1), '#c85a8a')

# ---- dining room ----
m = Model('table'); m.cyl(.07, .56, (0, 0, 0), DARK, n=12); m.cyl(.3, .06, (0, 0, 0), DARK, top=.22, n=18); m.cyl(.62, .07, (0, .55, 0), WOOD, n=30); m.cyl(.64, .045, (0, .59, 0), '#ffffff', n=30, bevel=.01); m.cyl(.4, .02, (0, .625, 0), '#e8b0a0', n=30, bevel=0)
m.cyl(.055, .1, (-.42, .62, -.1), '#bfe6f2', n=12, mat=SHINY); m.cyl(.04, .12, (.4, .62, -.18), '#c0392b', n=10); [m.ball(.04, (.4 + x, .8, -.18 + z), c, n=1) for x, z, c in ((0, .03, '#ffd24a'), (-.05, -.02, '#ff8fb0'), (.05, -.02, '#ffffff'))]
m = Model('stool'); m.cyl(.27, .08, (0, .3, 0), '#c8523a', n=20, bevel=.03); m.cyl(.06, .3, (0, 0, 0), DARK, n=10); m.cyl(.2, .05, (0, 0, 0), DARK, n=16); m.box((.5, .46, .06), (0, .48, -.27), WOOD, bevel=.05); [m.box((.06, .5, .06), (.19 * k, .1, -.27), DARK, bevel=.02) for k in (-1, 1)]
m = Model('plate', ao=.3); m.cyl(.3, .03, (0, 0, 0), BANANA, n=24, bevel=.01); m.cyl(.3, .012, (0, .025, 0), '#6fc25e', top=.27, n=24, bevel=0)
palm('leafpalm'); m = Model('palm'); m.cyl(.26, .4, (0, 0, 0), '#c8643c', top=.34, n=18); m.cyl(.35, .07, (0, .36, 0), '#e07a4c', n=18); m.cyl(.3, .03, (0, .4, 0), '#4a3424', n=16, bevel=0)
for i in range(11): a = i * 2.4; d = .5 + .12 * (i % 3); h = 1.0 + .35 * ((i * 7) % 5) / 4; m.tube([(0, .4, 0), (math.cos(a) * d * .35, h * .85, math.sin(a) * d * .35), (math.cos(a) * d, h, math.sin(a) * d), (math.cos(a) * d * 1.4, h * .74, math.sin(a) * d * 1.4)], [.025, .05, .1, .01], ('#2f7f35', '#8ad05a'), n=5, joint=sway(1, .5))
m = Model('hang', ground=False, ao=.3); m.cyl(.012, 1.2, (0, .2, 0), DARK, n=6, bevel=0); m.cyl(.26, .2, (0, 0, 0), '#e8863a', top=.08, n=20); m.ball(.1, (0, .0, 0), '#ffe9a8', mat=GLOW)
m = Model('crown', ground=False, ao=.2); m.cyl(.15, .07, (0, 0, 0), '#ffc93a', n=20, mat=METAL); [m.cyl(.05, .14, (.13 * math.sin(a), .05, .13 * math.cos(a)), '#ffc93a', top=.004, n=6, bevel=0, mat=METAL) for a in [i * math.tau / 6 for i in range(6)]]; [m.ball(.022, (.155 * math.sin(a), .035, .155 * math.cos(a)), '#e8305a', n=1, mat=GLOW) for a in [i * math.tau / 6 for i in range(6)]]
m = Model('heart', ground=False, ao=0); m.blob([((-.12, .08, 0), (.16, .15, .1), '#ff3f66'), ((.12, .08, 0), (.16, .15, .1), '#ff3f66'), ((0, -.06, 0), (.15, .17, .09), '#ff3f66'), ((0, -.16, 0), (.07, .1, .06), '#ff3f66')], voxel=.035)
m = Model('puff', ground=False, ao=0); m.ball(.2, (0, 0, 0), '#ffffff', lumps=.15)
m = Model('flame', ground=False, ao=0); m.ball((.06, .13, .06), (0, .1, 0), '#ff9a2a', mat=GLOW, n=1); m.ball((.035, .08, .035), (0, .07, .02), '#ffe36a', mat=GLOW, n=1)

# ---- food, about 0.45 wide, lies on a leaf plate ----
def dish(n): return Model('d_' + n, ground=False, ao=.6)
def cup(m, x, z, c, r=.09): m.cyl(r * .8, .1, (x, .03, z), STEEL, top=r, n=14, mat=METAL); m.cyl(r * .86, .012, (x, .115, z), c, n=14, bevel=0)
m = dish('coffee'); m.cyl(.2, .05, (0, .03, 0), STEEL, top=.22, n=20, mat=METAL); m.cyl(.11, .26, (0, .06, 0), STEEL, top=.14, n=18, mat=METAL); m.ball((.13, .07, .13), (0, .31, 0), '#e6c49a', lumps=.1); m.ball((.06, .03, .06), (.02, .36, .03), '#ffffff')
m = dish('idli'); [m.ball((.13, .07, .13), (.13 * math.cos(a), .09, .13 * math.sin(a) + .02), '#ffffff') for a in (.5, 2.6, 4.7)]; cup(m, .0, -.2, '#e8862c', .08); m.ball((.13, .07, .13), (0, .17, .02), '#ffffff')
m = dish('payasam'); m.lathe([(0, 0), (.1, 0), (.2, .1), (.22, .17), (.19, .17), (0, .13)], (0, .03, 0), BRASS, n=20, mat=METAL); m.cyl(.19, .02, (0, .17, 0), '#fff0d0', n=20, bevel=0); [m.ball((.035, .022, .025), (.1 * math.cos(a), .2, .1 * math.sin(a)), c, n=1) for a, c in ((0, '#d8a050'), (1.5, '#7a3c28'), (3, '#d8a050'), (4.4, '#7a3c28'))]
def rice(n, c, bits): 
    m = dish(n); m.ball((.24, .2, .24), (0, .03, 0), c, cut=0.0, lumps=.1); [m.ball((.03, .025, .03), (.17 * math.cos(i * 2.4), .1 + .1 * ((i * 3) % 4) / 3, .17 * math.sin(i * 2.4)), bits[i % len(bits)], n=1) for i in range(12)]; return m
rice('coconut_rice', '#fffdf4', ['#5fae44', '#c8643c', '#ffe0a0']); rice('tamarind_rice', '#d89a4a', ['#7a3c28', '#f0d090', '#4f8f3a']); m = rice('pongal', '#f2cf6a', ['#8a5a2c', '#4f8f3a', '#fff3c8']); m.ball((.07, .03, .07), (0, .23, 0), '#ffe98a', mat=SHINY)
m = dish('dosa'); m.cyl(.09, .74, (-.37, .11, 0), ('#e0a24a', '#f2c47a'), top=.09, n=16, r=(0, 0, -90)); [m.ring(.088, .008, (x, .11, 0), '#c8803a', r=(0, 90, 0), n=14, m=5) for x in (-.25, -.05, .15, .3)]; cup(m, -.13, .2, '#ffffff', .07); cup(m, .1, .2, '#e8642c', .07)
m = dish('bonda'); [m.ball(.11, (x, .11 + y, z), ('#b8642a', '#e8a04a'), lumps=.1, seed=i) for i, (x, y, z) in enumerate(((-.12, 0, .07), (.12, 0, .07), (0, 0, -.12), (0, .16, 0)))]
m = dish('sambar'); m.lathe([(0, 0), (.13, 0), (.24, .1), (.24, .2), (.21, .2), (0, .15)], (0, .03, 0), '#b8603c', n=20); m.cyl(.21, .02, (0, .19, 0), '#e8782c', n=20, bevel=0); [m.ball((.045, .03, .04), (.11 * math.cos(a), .22, .11 * math.sin(a)), c, n=1) for a, c in ((0, '#5fae44'), (1.3, '#f2c94c'), (2.6, '#e8442e'), (3.9, '#5fae44'), (5.2, '#8a4ab0'))]
m = dish('kesari'); m.cyl(.2, .15, (0, .03, 0), '#ff9a2c', top=.16, n=20, bevel=.04); [m.ball((.045, .02, .03), (.1 * math.cos(a), .19, .1 * math.sin(a)), '#f0d8a0', n=1, r=(0, a * 57, 0)) for a in (0, 2.1, 4.2)]; m.ball(.03, (0, .2, 0), '#7a3c28', n=1)
m = dish('bajji'); [m.ball((.21, .05, .08), (.02 * i, .08 + .06 * (i % 3), -.14 + .07 * i), ('#d8862c', '#f4b850'), r=(0, i * 23, 0), lumps=.12, seed=i) for i in range(5)]
m = dish('kozhukattai')
for x, y, z in ((-.13, 0, .08), (.13, 0, .08), (0, 0, -.13), (0, .17, .01)): m.lathe([(0, 0), (.1, .01), (.12, .07), (.08, .14), (.02, .21), (0, .22)], (x, .03 + y, z), '#fffaf0', n=12)

# ---- walls: panels 2 wide and 2.3 high that look to +z ----
def wall(name, c, band, trim, top=2.3):
    m = Model(name, ao=.6); m.box((2, top, .16), (0, 0, 0), c, bevel=0); m.box((2, .7, .2), (0, 0, 0), band, bevel=0); m.box((2, .07, .26), (0, .68, 0), trim, bevel=0); m.box((2, .1, .28), (0, top, 0), trim, bevel=0); return m
def pane(m, w=1.0, h=1.0, y=1.0, frame=WOOD, c='#bfe9f6'): m.box((w + .16, h + .16, .24), (0, y - .08, 0), frame, bevel=.03); m.box((w, h, .27), (0, y, 0), c, bevel=.01, mat=WINDOW); m.box((.05, h, .29), (0, y, 0), frame, bevel=0); m.box((w, .05, .29), (0, y + h * .5, 0), frame, bevel=0); m.box((w + .3, .06, .4), (0, y - .1, .02), frame, bevel=.02)
wall('w1', '#ffe3ae', '#4f9a86', '#fff6e2'); m = wall('w1w', '#ffe3ae', '#4f9a86', '#fff6e2'); pane(m)
wall('w2', '#f6c9a0', '#9a4a34', '#ffe9c8'); m = wall('w2w', '#f6c9a0', '#9a4a34', '#ffe9c8'); pane(m, .9, 1.1, .95, DARK); m.cyl(.45, .24, (0, 2.0, -.12), DARK, n=24, r=(90, 0, 0), bevel=0)
wall('w3', '#dfe3f2', '#35406e', '#e8b84a', 2.7); m = wall('w3w', '#dfe3f2', '#35406e', '#e8b84a', 2.7); pane(m, 1.1, 1.5, .9, '#e8b84a', '#cfe4ff')
for n, c in (('w1p', '#4f9a86'), ('w2p', '#9a4a34'), ('w3p', '#35406e')): m = Model(n); h = 2.75 if n == 'w3p' else 2.35; m.box((.34, h, .34), (0, 0, 0), c, bevel=.04); m.box((.44, .12, .44), (0, h, 0), '#fff6e2' if n != 'w3p' else '#e8b84a', bevel=.03); m.box((.42, .16, .42), (0, 0, 0), '#fff6e2', bevel=.03)
for i, (n, c, k) in enumerate((('art1', '#ffcf6a', '#e8583a'), ('art2', '#8fd6e8', '#2f8f6a'), ('art3', '#ffb3c4', '#8a5ab8'))): m = Model(n, ground=False, ao=.3); m.box((.8, .8, .08), (0, 0, 0), BRASS, bevel=.03, mat=METAL); m.box((.66, .66, .1), (0, .07, 0), c, bevel=0); m.ball((.2, .2, .03), (0, .4, .05), k); [m.ball((.07, .13, .025), (.26 * math.cos(a), .4 + .26 * math.sin(a), .05), k, r=(0, 0, math.degrees(a) - 90), n=1) for a in [j * math.tau / 8 for j in range(8)]]
m = Model('shelf', ground=False, ao=.6); m.box((1.3, .06, .3), (0, 0, .15), WOOD, bevel=.02); [m.cyl(.09, .2, (-.5 + i * .2, .06, .15), c, n=12) for i, c in enumerate(('#e8a62c', '#c8523a', '#5fae44', '#f2e2c0', '#8a5136', '#e8783a'))]; [m.cyl(.07, .04, (-.5 + i * .2, .25, .15), BRASS, n=12, mat=METAL) for i in range(6)]
# ---- the first place: a food cart in a lane ----
m = Model('cart'); m.box((3.2, .16, 1.3), (0, .36, 0), DARK, bevel=.04); [(m.ring(.34, .06, (x, .36, .66), DARK, n=24), m.ball(.09, (x, .36, .68), BRASS, n=1, mat=METAL), [m.box((.04, .32, .04), (x, .36, .66), WOOD, r=(0, 0, a), bevel=0) for a in range(0, 360, 60)]) for x in (-1.1, 1.1)]; [m.cyl(.045, 2.1, (x, .4, z), WOOD, n=8) for x in (-1.5, 1.5) for z in (-.56, .56)]
for i in range(10): m.box((.34, .07, 1.0), (-1.53 + i * .34, 2.5, .44), ('#e8483a', '#ffffff')[i % 2], bevel=.02, r=(17, 0, 0)); m.box((.34, .07, 1.0), (-1.53 + i * .34, 2.5, -.44), ('#e8483a', '#ffffff')[i % 2], bevel=.02, r=(-17, 0, 0)); m.ball((.17, .12, .05), (-1.53 + i * .34, 2.34, .94), ('#e8483a', '#ffffff')[i % 2])
m.box((1.7, .4, .08), (0, 2.62, .5), '#ffd24a', bevel=.05); [m.ball(.07, (-.6 + i * .24, 2.82, .56), '#e8483a', n=1) for i in range(6)]
def house(name, c, roof, h):
    m = Model(name); m.box((2.6, h, 1.8), (0, 0, 0), c, bevel=.05); m.roof((2.6, .8, 1.8), (0, h, 0), roof, over=.2); m.box((.5, .9, .1), (.6, 0, .9), DARK, bevel=.03)
    for x in (-.7, .05 if h > 2 else -.7, .8): (h > 2) and (m.box((.46, .56, .1), (x, h - .85, .9), '#ffffff', bevel=.02), m.box((.36, .46, .14), (x, h - .8, .9), '#9fdcf2', bevel=.01, mat=WINDOW))
    m.box((.56, .6, .1), (-.6, .5, .9), '#ffffff', bevel=.02); m.box((.44, .48, .14), (-.6, .56, .9), '#9fdcf2', bevel=.01, mat=WINDOW); m.roof((1.5, .2, .5), (-.1, 1.15, 1.1), '#e8a04a')
house('house1', '#ffd9a0', '#c8523a', 1.9); house('house2', '#a8d8d0', '#9a5a3a', 2.7); house('house3', '#f5b8a8', '#5a6aa0', 2.3)
m = Model('balloonlamp', ground=False, ao=.2); m.cyl(.015, .5, (0, .18, 0), DARK, n=5, bevel=0); m.ball((.17, .2, .17), (0, 0, 0), '#ffb43a', mat=GLOW); m.cyl(.07, .04, (0, .17, 0), '#c0392b', n=12); m.cyl(.07, .04, (0, -.21, 0), '#c0392b', n=12)
save(HERE + '/../assets/models.bin')
