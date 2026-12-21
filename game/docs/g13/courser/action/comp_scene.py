"""Composite a rendered Courser scene into a GIF: game terrain tiles + actor layer (Godot) + pixel FX."""
import json, math, random, sys, os
from PIL import Image, ImageDraw, ImageEnhance

TER = '/home/claude/repo/game/assets/generated/terrain/'
VAR = dict(grass=4, dirt=3, road=2, forest=3, ridge=3)
_tiles = {}


def tile(name, v, k):
    key = (name, v, k)
    if key not in _tiles:
        im = Image.open(f'{TER}{name}_{v % VAR[name]}.png').convert('RGBA')
        _tiles[key] = im.resize((im.width * k, im.height * k), Image.NEAREST)
    return _tiles[key]


def scr(o, k, p):
    return (o[0] + k * 8.0 * (p[0] - p[1]), o[1] + k * (4.0 * (p[0] + p[1]) - 9.8 * p[2]))


def noise(i, j, s=0):
    return (math.sin(i * 0.55 + j * 0.8 + s) + math.sin(i * 0.3 - j * 0.45 + s * 2 + 1.3) + 0.5 * math.sin((i - j) * 0.9 + s)) / 2.5


def tile_kind(g, i, j):
    kind = g['kind']
    n = noise(i, j, 0.7)
    if kind == 'highland':
        return 'ridge' if n > 0.55 else ('dirt' if n > 0.25 else 'grass')
    if kind == 'road':
        if j in (-1, 0): return 'road'
        return 'dirt' if n > 0.5 else 'grass'
    if kind == 'forest':
        bb = 4 * i + 4 * j + 2
        a = 4 * i - 4 * j
        if bb < -10 - 0.15 * a: return 'forest'
        return 'dirt' if n > 0.6 else 'grass'
    if kind == 'fort':
        return 'dirt' if n > 0.0 else 'grass'
    return 'grass'


def ground(meta, R=34):
    k = meta['k']
    # fixed ground origin for the whole range
    span_x = int(k * 8 * 2 * R * 2) + 64 * k
    span_y = int(k * 4 * 2 * R * 2) + 64 * k
    go = (span_x / 2, span_y / 2 - k * 4 * 0)
    G = Image.new('RGBA', (span_x, span_y), (40, 44, 34, 255))
    T = range(-R // 4, R // 4 + 1)
    cells = sorted([(i, j) for i in T for j in T], key=lambda c: c[0] + c[1])
    for i, j in cells:
        kind = tile_kind(meta['ground'], i, j)
        im = tile(kind, (i * 7 + j * 13) & 7, k)
        s = scr(go, k, (4 * i, 4 * j, 0))
        G.alpha_composite(im, (int(s[0] - 32 * k), int(s[1])))
    return G, go


class Part:
    __slots__ = ('p', 'v', 'life', 'age', 'col', 'r', 'grow', 'g')

    def __init__(s, p, v, life, col, r, grow=0.0, g=0.0):
        s.p = list(p); s.v = list(v); s.life = life; s.age = 0.0; s.col = col; s.r = r; s.grow = grow; s.g = g


def main(name, cam):
    base = f'/home/claude/scene/{name}_{cam}'
    meta = json.load(open(base + '.meta.json'))
    k, W, H = meta['k'], meta['w'], meta['h']
    q = max(1, k // 2)             # FX pixel size
    G, go = ground(meta)
    parts = []
    booms = []
    scorches = []
    rng = random.Random(11)
    out = []
    shake = 0.0
    nfr = len(meta['o'])
    dt = 0.1
    for fi in range(nfr):
        o = meta['o'][fi]
        # ground crop for this camera
        dx, dy = go[0] - o[0], go[1] - o[1]
        fr = G.crop((int(dx), int(dy), int(dx) + W, int(dy) + H)).copy()
        ev = meta['fx'][fi]
        for e in ev:
            if e['k'] == 'scorch': scorches.append(e)
        dd = ImageDraw.Draw(fr)
        for e in scorches:
            c = scr(o, k, e['p']); r = 1.6 * e['size'] * k * 8
            dd.ellipse((c[0] - r, c[1] - r / 2, c[0] + r, c[1] + r / 2), fill=(30, 28, 24, 150))
            dd.ellipse((c[0] - r * 0.6, c[1] - r * 0.3, c[0] + r * 0.6, c[1] + r * 0.3), fill=(18, 16, 14, 190))
        act = Image.open(f'{base}/f{fi:04d}.png').convert('RGBA')
        fr.alpha_composite(act)
        # ---- FX on a q-pixel grid
        fx = Image.new('RGBA', (W // q + 1, H // q + 1), (0, 0, 0, 0))
        d = ImageDraw.Draw(fx)
        P = lambda p: (scr(o, k, p)[0] / q, scr(o, k, p)[1] / q)
        u = k / q   # FX px per (k=1) px

        def dot(xy, r, col):
            r = max(0.5, r)
            d.ellipse((xy[0] - r, xy[1] - r, xy[0] + r, xy[1] + r), fill=col)

        for e in ev:
            kk = e['k']
            if kk == 'tracer':
                a, b = P(e['a']), P(e['b'])
                f0, f1 = 0.3, 0.75
                p0 = (a[0] + (b[0] - a[0]) * f0, a[1] + (b[1] - a[1]) * f0)
                p1 = (a[0] + (b[0] - a[0]) * f1, a[1] + (b[1] - a[1]) * f1)
                d.line([p0, p1], fill=(255, 196, 90, 255), width=max(1, int(u)))
                d.line([((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2), p1], fill=(255, 250, 220, 255), width=1)
            elif kk == 'spark':
                cy = e.get('c') == 'cyan'
                r2 = random.Random(e['seed'])
                for _ in range(7):
                    ang = r2.uniform(0, 6.28); sp = r2.uniform(2, 5)
                    parts.append(Part(e['p'], [math.cos(ang) * sp, math.sin(ang) * sp, r2.uniform(1, 4)], 0.3, (150, 230, 255) if cy else (255, 220, 120), 0.5, g=9.8))
                parts.append(Part(e['p'], [0, 0, 0.6], 0.5, (120, 116, 106), 1.0, grow=2.0))
            elif kk == 'boom':
                booms.append(dict(p=e['p'], size=e['size'], age=0, seed=e['seed']))
                shake = 1.0
                r2 = random.Random(e['seed'])
                for _ in range(14):
                    ang = r2.uniform(0, 6.28); sp = r2.uniform(2, 7) * e['size']
                    parts.append(Part(e['p'], [math.cos(ang) * sp, math.sin(ang) * sp, r2.uniform(3, 9)], r2.uniform(0.6, 1.1), (40, 38, 34) if r2.random() < 0.5 else (255, 170, 60), 0.6, g=9.8))
            elif kk == 'wreck':
                r2 = random.Random(e['seed'])
                if fi % 2 == 0:
                    parts.append(Part([e['p'][0] + r2.uniform(-0.3, 0.3), e['p'][1] + r2.uniform(-0.3, 0.3), e['p'][2]],
                                      [0.6, -0.3, 1.6], 1.6, (58, 56, 52), 0.9, grow=1.4))
                if r2.random() < 0.7:
                    c = P(e['p']); dot((c[0] + r2.uniform(-2, 2) * u, c[1] + r2.uniform(0, 3) * u), 1.0 * u, (255, 150 + r2.randint(0, 80), 40, 255))
            elif kk == 'dust':
                r2 = random.Random(e['seed'])
                for _ in range(e.get('n', 1)):
                    parts.append(Part(e['p'], [r2.uniform(-1, 1), r2.uniform(-1, 1), r2.uniform(0.5, 1.2)], 0.9, (150, 136, 104), 0.7, grow=1.6))
            elif kk == 'puff':
                r2 = random.Random(e['seed'])
                dot(P(e['p']), 2.2 * u, (255, 220, 150, 255))
                for _ in range(5):
                    parts.append(Part(e['p'], [r2.uniform(-1, 1), r2.uniform(-1, 1), r2.uniform(1, 2.5)], 1.3, (170, 166, 156), 0.8, grow=1.8))
            elif kk == 'backblast':
                r2 = random.Random(fi)
                dot(P(e['p']), 2.5 * u, (255, 230, 160, 255))
                for _ in range(8):
                    parts.append(Part(e['p'], [r2.uniform(-3, 0), r2.uniform(-2, 2), r2.uniform(0, 1.5)], 1.1, (190, 186, 176), 0.7, grow=1.8))
            elif kk == 'missile':
                c = P(e['p'])
                dot(c, 1.2 * u, (40, 42, 40, 255))
                dot((c[0] - 1 * u, c[1] + 0.3 * u), 1.0 * u, (255, 220, 120, 255))
                parts.append(Part(e['p'], [0, 0, 0.2], 1.4, (214, 210, 200), 0.45, grow=1.0))
            elif kk == 'lock':
                c = P(e['p']); s = 7 * u
                col = (255, 70, 60, 255) if e['on'] and (fi // 2) % 2 == 0 else (120, 220, 255, 200)
                for sx in (-1, 1):
                    for sy in (-1, 1):
                        x0, y0 = c[0] + sx * s, c[1] + sy * s
                        d.line([(x0, y0), (x0 - sx * s * 0.45, y0)], fill=col, width=1)
                        d.line([(x0, y0), (x0, y0 - sy * s * 0.45)], fill=col, width=1)
                if e['on']:
                    dp = P(e['d'])
                    d.line([dp, c], fill=(255, 80, 70, 110), width=1)
            elif kk == 'jam':
                c = P(e['p']); r = (1.5 + 5 * e['u']) * 8 * u
                al = int(200 * (1 - e['u']))
                d.ellipse((c[0] - r, c[1] - r / 2, c[0] + r, c[1] + r / 2), outline=(110, 220, 255, al), width=1)
            elif kk == 'arc':
                r2 = random.Random(e['seed'])
                a, b = P(e['a']), P(e['b'])
                pts = [a]
                for i in range(1, 9):
                    t = i / 9
                    pts.append((a[0] + (b[0] - a[0]) * t + r2.uniform(-3, 3) * u, a[1] + (b[1] - a[1]) * t + r2.uniform(-3, 3) * u))
                pts.append(b)
                d.line(pts, fill=(110, 210, 255, 140), width=max(2, int(2 * u)))
                d.line(pts, fill=(235, 250, 255, 255), width=1)
            elif kk == 'impact':
                r2 = random.Random(5)
                shake = 0.8
                for _ in range(18):
                    ang = r2.uniform(0, 6.28); sp = r2.uniform(1, 4)
                    parts.append(Part(e['p'], [math.cos(ang) * sp, math.sin(ang) * sp, r2.uniform(0.5, 3)], 1.2, (170, 160, 140), 1.0, grow=1.5))
        # booms
        for bm in booms:
            a = bm['age']; s = bm['size'] * 1.6; c = P(bm['p'])
            r2 = random.Random(bm['seed'] * 31)
            blobs = [(r2.uniform(0, 6.28), r2.uniform(0.2, 1.0), r2.uniform(0.7, 1.2)) for _ in range(11)]
            if a < 9:
                life = 1 - a / 11
                outer = (255, 176, 60, 255) if a < 3 else ((226, 106, 34, 255) if a < 6 else (110, 60, 36, 235))
                inner = (255, 226, 130, 255) if a < 4 else (246, 150, 52, 255)
                for pas, col, fr_ in ((0, outer, 1.0), (1, inner, 0.62), (2, (255, 252, 230, 255), 0.3)):
                    if pas == 2 and a > 3: continue
                    if pas == 1 and a > 6: continue
                    for ang, rf, rb in blobs:
                        off = (1.0 + a * 0.9) * s * u * rf * 1.6
                        x = c[0] + math.cos(ang) * off; y = c[1] + math.sin(ang) * off * 0.6 - a * 0.9 * u
                        dot((x, y), (2.2 + a * 0.45) * s * u * rb * life * fr_ * 1.3, col)
            if a == 5:
                for j_ in range(9):
                    rr = random.Random(bm['seed'] * 7 + j_)
                    parts.append(Part([bm['p'][0] + rr.uniform(-0.6, 0.6), bm['p'][1] + rr.uniform(-0.6, 0.6), bm['p'][2] + rr.uniform(0, 1)],
                                      [rr.uniform(-0.5, 0.5), rr.uniform(-0.5, 0.5), rr.uniform(1.5, 3)], 2.4, (56, 52, 48), 1.6 * s, grow=1.4))
            bm['age'] += 1
        booms = [b for b in booms if b['age'] < 10]
        # particles
        keep = []
        for p in parts:
            p.age += dt
            if p.age > p.life: continue
            p.v[2] -= p.g * dt
            for i in range(3): p.p[i] += p.v[i] * dt
            if p.p[2] < 0: p.p[2] = 0; p.v[2] = 0; p.v[0] *= 0.5; p.v[1] *= 0.5
            fade = 1 - p.age / p.life
            r = (p.r + p.grow * p.age) * u * 1.6
            dot(P(p.p), r, (*p.col, int(255 * min(1, fade * 1.4))))
            keep.append(p)
        parts = keep
        fx = fx.resize((fx.width * q, fx.height * q), Image.NEAREST).crop((0, 0, W, H))
        fr.alpha_composite(fx)
        # camera shake (close-ups mostly; small on wide)
        if shake > 0.05:
            amp = shake * (3 if cam == 'close' else 1) * k / 2
            ox = int(round(math.sin(fi * 7.3) * amp)); oy = int(round(math.cos(fi * 5.1) * amp))
            bg = Image.new('RGBA', fr.size, (20, 20, 18, 255)); bg.alpha_composite(fr, (ox, oy)) if ox >= 0 and oy >= 0 else bg.paste(fr, (ox, oy))
            fr = bg
            shake *= 0.6
        # loop fades
        f_in = min(1.0, (fi + 1) / 4); f_out = min(1.0, (nfr - fi) / 5)
        f = min(f_in, f_out)
        img = fr.convert('RGB')
        if f < 1: img = ImageEnhance.Brightness(img).enhance(f)
        out.append(img)
    # one shared palette from sampled frames keeps colours stable across the loop and lets GIF optimise
    tw, th = W // 3, H // 3
    smp = Image.new('RGB', (tw * 10, th * ((nfr + 9) // 10)))
    for j, im in enumerate(out):
        smp.paste(im.resize((tw, th), Image.NEAREST), ((j % 10) * tw, (j // 10) * th))
    P0 = smp.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    pal = [im.quantize(palette=P0, dither=Image.Dither.NONE) for im in out]
    gif = f'/home/claude/scene/courser_{name}_{cam}.gif'
    pal[0].save(gif, save_all=True, append_images=pal[1:], duration=100, loop=0, optimize=True, disposal=1)
    out[int(nfr * 0.55)].save(f'/home/claude/scene/still_{name}_{cam}.png')
    print(gif, os.path.getsize(gif) // 1024, 'KB')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
