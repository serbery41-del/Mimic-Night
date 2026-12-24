# three less goofy night clerks, as Sculta models (preview candidates, not in the game yet)
# Needs the `sculta-3d` CLI (npm package `sculta-3d`) on PATH / via npx.
# Output goes to previews/clerks/ at the repo root (created if missing).
import math, subprocess, pathlib
OUT = pathlib.Path(__file__).resolve().parent.parent / 'previews' / 'clerks'; OUT.mkdir(parents=True, exist_ok=True)
def c(h): return tuple(round(int(h[i:i+2], 16) / 255, 3) for i in (0, 2, 4))
SKIN, SKIN2, BOOT = 'edb891', 'ddab87', '294d2e'
class M:
    def __init__(s): s.lines = []; s.n = 0
    def add(s, expr, col, group='', rough=0.7, glow=False):
        s.n += 1
        e = f', emissive={c(col)}, emissive_strength=1.5' if glow else ''
        s.lines.append(f'{group + "_" if group else ""}p{s.n} = {expr} | smooth(angle=60) | mat("m_{col}_{int(rough*10)}{int(glow)}", color={c(col)}, roughness={rough}, metallic=0.0{e})')
    def ball(s, p, r, col, g='', sc=(1, 1, 1), sub=2, **k):
        s.add(f'icosphere({r}, subdiv={sub}) | scale({sc[0]},{sc[1]},{sc[2]}) | move({p[0]},{p[1]},{p[2]})', col, g, **k)
    def tube(s, pts, r, col, g='', **k):
        s.add('tube([' + ','.join(f'({x},{y},{z})' for x, y, z in pts) + f'], r={r})', col, g, **k)
        for q in pts: s.ball(q, r, col, g, sub=2, **k)
    def box(s, p, size, col, g='', **k):
        s.add(f'box({size[0]},{size[1]},{size[2]}) | bevel(all, {round(min(size)*0.2, 4)}, segs=1) | move({p[0]},{p[1]},{p[2]})', col, g, **k)
    def loft(s, secs, col, g='', **k):
        rows = []
        for z, rx, ry in secs:
            ring = ','.join(f'({rx*math.cos(i*math.tau/24):.4f},{ry*math.sin(i*math.tau/24):.4f})' for i in range(24))
            rows.append(f'({z}, [{ring}])')
        s.add('loft([' + ', '.join(rows) + '], segs=24)', col, g, **k)
    def build(s, name):
        f = OUT / f'{name}.sculta'; f.write_text('\n'.join(s.lines) + '\n')
        r = subprocess.run(['npx', '--no-install', 'sculta-3d', 'eval', '--scene', '--no-strict', '--out', str(OUT / f'{name}.glb'), str(f)], capture_output=True, text=True)
        print(name, r.returncode, (r.stderr or r.stdout)[-300:] if r.returncode else '')

def body(m, pants, coat, trim, boot=BOOT, long=False):
    for side, g in ((-1, 'L'), (1, 'R')):
        m.tube([(side*.1, 0, .9), (side*.11, 0, .5), (side*.115, 0, .12)], .072, pants, 'L' + g)
        m.box((side*.115, -.05, .065), (.15, .28, .13), boot, 'L' + g, rough=0.4)
        m.tube([(side*.23, 0, 1.38), (side*.3, .01, 1.08), (side*.32, -.03, .82)], .062, coat, 'A' + g)
        m.ball((side*.322, -.035, .81), .066, trim, 'A' + g, sc=(1, 1, .5))
        m.ball((side*.325, -.04, .74), .052, SKIN, 'A' + g, sc=(.85, 1, 1.25))
    lo = .5 if long else .84
    m.loft([(lo, .235 if long else .185, .17 if long else .13), (.92, .18, .125), (1.14, .19, .13), (1.34, .235, .14), (1.43, .2, .12), (1.49, .08, .07)], coat)
    m.tube([(0, 0, 1.44), (0, 0, 1.54)], .058, SKIN2)

def face(m, eyes='160f14', brow='3a2616', stubble=False):
    m.ball((0, 0, 1.65), .135, SKIN, sc=(.93, .96, 1.1), sub=3)
    for side in (-1, 1):
        m.ball((side*.048, -.122, 1.665), .015, eyes, sc=(1.1, .6, .8))
        m.box((side*.05, -.128, 1.694), (.052, .012, .011), brow)
        m.ball((side*.126, .005, 1.648), .026, SKIN2, sc=(.5, .8, 1.2))
    m.ball((0, -.135, 1.627), .019, SKIN2, sc=(.8, 1, 1.2))
    m.box((0, -.122, 1.578), (.058, .012, .01), '8c2d33')
    if stubble: m.ball((0, -.03, 1.575), .11, 'a87d66', sc=(1.02, 1, .62))

# A: hooded drifter in a long raincoat
m = M(); body(m, '22252e', 'fab314', 'e08c0d', long=True); face(m)
m.add('icosphere(0.178, subdiv=4) | scale(1.0,1.04,1.12) | move(0,0.022,1.66) | cut(icosphere(0.135, subdiv=4) | scale(1.0,1.25,1.12) | move(0,-0.12,1.645))', 'fab314', rough=0.35)
m.tube([(0, -.145, 1.43), (0, -.2, .9), (0, -.215, .56)], .008, '2b2d38')
for z in (1.3, 1.14, .98, .82): m.ball((.035, -.15 - (1.3 - z)*.1, z), .017, '2b2d38', sc=(1, .6, 1))
for side in (-1, 1): m.box((side*.11, -.162, .88), (.1, .025, .025), 'e08c0d')
m.build('A_raincoat')

# B: tired station clerk: work jacket, cap
m = M(); body(m, '2b426d', 'fab314', 'e08c0d'); face(m, stubble=True)
m.ball((0, .012, 1.737), .14, '23263a', sc=(1.02, 1.05, .6), sub=3)
m.box((0, -.14, 1.748), (.17, .14, .022), '23263a')
m.box((0, -.132, 1.19), (.018, .02, .46), '23263a')
for side in (-1, 1):
    m.box((side*.095, -.128, 1.27), (.085, .025, .09), 'e08c0d')
    m.box((side*.06, -.1, 1.44), (.09, .06, .035), 'e08c0d')
m.box((-.095, -.143, 1.3), (.07, .012, .028), 'f2efe5')
m.box((0, 0, .9), (.385, .27, .05), '23263a')
m.build('B_clerk')

# C: night survivor: hair, scarf, headlamp, backpack
m = M(); body(m, '33362f', 'fab314', 'e08c0d'); face(m)
m.ball((0, .022, 1.715), .145, '2b1b12', sc=(1.02, 1.03, .82), sub=3)
for x, z in ((-.08, 1.752), (-.02, 1.775), (.05, 1.765), (.1, 1.732)): m.ball((x, -.085, z), .048, '2b1b12', sc=(1.2, 1, .7))
m.box((0, -.138, 1.74), (.075, .05, .05), '2b2d38'); m.ball((0, -.168, 1.74), .022, 'fff4b2', sc=(1, .5, 1), glow=True)
m.loft([(1.44, .11, .095), (1.485, .125, .11), (1.53, .09, .08)], 'b3242c')
m.box((.055, -.122, 1.35), (.07, .035, .2), 'b3242c')
m.box((0, .17, 1.17), (.29, .13, .38), '3d4a3a')
for side in (-1, 1): m.tube([(side*.12, -.1, 1.43), (side*.13, -.14, 1.25), (side*.14, -.12, 1.05)], .016, '3d4a3a')
m.build('C_survivor')
