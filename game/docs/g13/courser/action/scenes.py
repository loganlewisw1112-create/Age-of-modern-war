"""Courser action scenes: choreography -> Godot actor jobs + FX/ground metadata for the compositor.
World metres, x/y ground, z up. Screen (k=1): sx = 8(x-y), sy = 4(x+y) - 9.8 z  (g7_cn_mesh / pix.proj)."""
import json, math, random

FPS = 10
DUR = 9.0
N = int(FPS * DUR)
CS = 1.15                  # Courser drawn scale


def ab(a, b, z=0.0):       # screen-aligned metres: a = screen right, b = screen down
    return [(a + b) / 2.0, (b - a) / 2.0, z]


def scr(o, k, p):
    return (o[0] + k * 8.0 * (p[0] - p[1]), o[1] + k * (4.0 * (p[0] + p[1]) - 9.8 * p[2]))


def clamp(x, a=0.0, b=1.0):
    return max(a, min(b, x))


def ramp(t, t0, t1):
    return clamp((t - t0) / (t1 - t0)) if t1 > t0 else float(t >= t0)


def ch(t, t0):
    return clamp((t - t0) / 0.3)


def ease(u):
    return u * u * (3 - 2 * u)


def wrap(a):
    while a > math.pi: a -= 2 * math.pi
    while a < -math.pi: a += 2 * math.pi
    return a


def lerp(a, b, u):
    return a + (b - a) * u


def lerpv(p, q, u):
    return [lerp(p[i], q[i], u) for i in range(3)]


def bearing(p, q):
    return math.atan2(q[1] - p[1], q[0] - p[0])


class Path:
    """Piecewise path of keyframes (t, pos, yaw or None=face travel)."""
    def __init__(self, keys):
        self.k = keys

    def at(self, t):
        k = self.k
        if t <= k[0][0]: return k[0][1], k[0][2]
        for i in range(len(k) - 1):
            t0, p0, y0 = k[i]
            t1, p1, y1 = k[i + 1]
            if t0 <= t <= t1:
                u = ease((t - t0) / (t1 - t0)) if t1 > t0 else 1.0
                return lerpv(p0, p1, u), (y0 if y1 is None else lerp(y0, y0 + wrap(y1 - y0), u))
        return k[-1][1], k[-1][2]


def world_off(pos, yaw, local, sc=CS):
    c, s = math.cos(yaw), math.sin(yaw)
    x, y, z = local
    return [pos[0] + sc * (x * c - y * s), pos[1] + sc * (x * s + y * c), pos[2] + sc * z]


def muzzle(pos, yaw, scan, side=0.0, drop=0.0, elev=0.0):
    # twin 25 mm tip: turret pivot (-0.1, 0), tip (1.98, side*0.12, 1.16) in body metres
    c, s = math.cos(scan), math.sin(scan)
    px, py = 0.3 + 0.1 + 1.68 * math.cos(elev), side * 0.12
    bx, by = -0.1 + px * c - py * s, px * s + py * c
    return world_off(pos, yaw, [bx, by, 1.16 + 1.68 * math.sin(elev) - drop])


def podpt(pos, yaw, scan, drop=0.0):
    c, s = math.cos(scan), math.sin(scan)
    px, py = 0.6 + 0.1, -0.53
    return world_off(pos, yaw, [-0.1 + px * c - py * s, px * s + py * c, 1.24 - drop])


class Scene:
    def __init__(self, name):
        self.name = name
        self.frames = [dict(actors=[], fx=[]) for _ in range(N)]

    def add(self, fi, actor):
        self.frames[fi]['actors'].append(actor)

    def fx(self, fi, **e):
        self.frames[fi]['fx'].append(e)


def courser_actor(pos, yaw, a):
    a = dict(a); a['hk'] = 2
    return dict(lib='courser', fn='courser', pos=pos, yaw=yaw, scale=CS, a=a)


def machine(fn, pos, yaw, pz=None, char=0.0):
    return dict(lib='machine', fn=fn, pos=pos, yaw=yaw, pz=pz or {}, char=char)


def prop(fn, pos, yaw=0.0, **a):
    return dict(lib='prop', fn=fn, pos=pos, yaw=yaw, a=a)


def mpz(kind, t, dist=0.0, stride=1.0):
    if kind == 'move':
        ph = (dist / stride) % 1.0
        return {'set': 'move', 'i': int(ph * 8) % 8, 'n': 8, 't': ph}
    if kind == 'fire':
        i = int(t * FPS) % 4
        return {'set': 'fire', 'i': i, 'n': 4, 't': i / 4}
    i = int(t * 2.5) % 4
    return {'set': 'idle', 'i': i, 'n': 4, 't': i / 4}


def kill(sc, fi, p, size=1.0, seed=0):
    sc.fx(fi, k='boom', p=p, size=size, seed=seed)


def burst(sc, t0, t1, pos_fn, tgt_fn, rate=1):
    """25 mm burst: tracers alternate barrels every frame between t0 and t1 (tgt_fn(t) -> world point)."""
    for fi in range(int(t0 * FPS), int(t1 * FPS)):
        t = fi / FPS
        side = 1.0 if fi % 2 else -1.0
        sc.fx(fi, k='tracer', a=pos_fn(t, side), b=tgt_fn(t), seed=fi)
        if fi % 2 == 0:
            sc.fx(fi + 1 if fi + 1 < N else fi, k='spark', p=tgt_fn(t), seed=fi)


def courser_fire_keys(t, t0, t1):
    if t0 <= t < t1:
        f = int(round(t * FPS))
        return {'rec': 1.0 if f % 2 == 0 else 0.5, 'flash': 1.0 if f % 2 == 0 else 0.0, 'smoke': 0.2}
    if t1 <= t < t1 + 0.6:
        return {'smoke': 0.2 + 0.6 * ramp(t, t1, t1 + 0.6)}
    return {}


def dust_from(sc, fi, pos, yaw, speed, drop=0.0):
    if speed < 2.0: return
    for s in (-1, 1):
        p = world_off(pos, yaw, [-1.05, s * 0.94, 0.1])
        sc.fx(fi, k='dust', p=p, n=1 + int(speed > 7), seed=fi * 7 + s)


# ---------------------------------------------------------------- scene 1: raid run (highland)
def raid():
    sc = Scene('raid')
    sc.ground = dict(kind='highland')
    mort = ab(14, -8); mort_yaw = bearing(mort, ab(-20, -10))
    brute0 = ab(8, -2)
    rocks = [(ab(-14, -6), 1.4, 1), (ab(-6, -14), 1.1, 2), (ab(20, 2), 1.6, 3), (ab(4, 8), 0.9, 4), (ab(-18, 9), 1.3, 5),
             (ab(18, -14), 1.2, 6), (ab(-3, 12), 0.8, 7), (ab(12, 10), 1.0, 0), (ab(22, -4), 0.9, 1)]
    stop = ab(-6, 4)
    path = Path([(0.0, ab(-26, 14), None), (2.4, stop, None)])
    # build travel yaw from the path direction
    y_in = bearing(ab(-26, 14), stop) + 0.25
    rev_end = ab(-22, 13)
    D = 0.0; prevp = None
    brute_dead = 5.0; mort_dead = 6.6
    p0 = ab(-26, 14); mid = ab(-12, 13)

    def cpos(t):
        if t < 2.4:
            u = ease(t / 2.4)
            return lerpv(lerpv(p0, mid, u), lerpv(mid, stop, u), u)
        if t < 7.4:
            return list(stop)
        return lerpv(stop, rev_end, ease(ramp(t, 7.4, 9.0)))
    arrive_yaw = bearing(cpos(2.25), stop)
    for fi in range(N):
        t = fi / FPS
        pos = cpos(t)
        yaw = bearing(pos, cpos(t + 0.1)) if t < 2.3 else arrive_yaw
        if prevp is not None:
            dd = math.dist(prevp[:2], pos[:2])
            D += (-dd if t >= 7.4 else dd) / CS
            speed = dd * FPS
        else:
            speed = 0.0
        prevp = pos
        hunch = ease(ramp(t, 2.8, 3.4)) * (1 - ease(ramp(t, 7.0, 7.4)))
        mast = ease(ramp(t, 3.0, 3.8)) * (1 - ease(ramp(t, 6.8, 7.3)))
        # brute: alerted at 3.2, charges toward the courser, dies at 5.0
        if t < 3.2:
            bp = brute0; byaw = bearing(brute0, mort) + 1.2; bpz = mpz('idle', t)
        elif t < brute_dead:
            u = ramp(t, 3.2, brute_dead)
            bp = lerpv(brute0, lerpv(brute0, stop, 0.3), u); byaw = bearing(brute0, stop); bpz = mpz('move', t, dist=math.dist(brute0[:2], bp[:2]), stride=0.9)
        else:
            bp = lerpv(brute0, stop, 0.3); byaw = bearing(brute0, stop); bpz = {}
        bchar = ch(t, brute_dead)
        # aim: brute until dead, then mortar
        tgt = [bp[0], bp[1], 1.4] if t < brute_dead + 0.2 else [mort[0], mort[1], 1.2]
        scan_t = wrap(bearing(pos, tgt) - yaw)
        scan = scan_t * ease(ramp(t, 3.2, 3.7)) if t < 7.0 else scan_t * (1 - ease(ramp(t, 7.0, 7.4)))
        if t > brute_dead and t < 5.6:
            sb = wrap(bearing(pos, [bp[0], bp[1]]) - yaw); sm = wrap(bearing(pos, mort) - yaw)
            scan = lerp(sb, sm, ease(ramp(t, brute_dead, 5.6)))
        a = dict(D=D, hunch=hunch, mast=mast, scan=scan, elev=0.03, t=t, exh=(t * 2) % 1.0)
        if speed > 0.5: a['move'] = 1
        if t < 2.4: a['steer'] = 0.35 * (1 - ramp(t, 1.6, 2.4)); a['turn'] = 0.5 * (1 - ramp(t, 1.6, 2.4))
        a.update(courser_fire_keys(t, 3.8, brute_dead))
        atf = ramp(t, 5.6, 5.9) if t < 6.0 else 0.0
        if atf > 0: a['atf'] = min(0.12, atf * 0.12)
        sc.add(fi, courser_actor(pos, yaw, a))
        drop = 0.2 * hunch
        dust_from(sc, fi, pos, yaw, speed)
        sc.add(fi, machine('brute', bp, byaw, bpz, bchar))
        # mortar: lobs a round every 1.6 s until the ATGM lands
        mpzv = mpz('fire', t) if (t < mort_dead and (t % 1.6) < 0.4) else mpz('idle', t)
        sc.add(fi, machine('gravity_mortar', mort, mort_yaw, mpzv if t < mort_dead else {}, ch(t, mort_dead)))
        if t < mort_dead and abs((t % 1.6) - 0.0) < 0.05:
            sc.fx(fi, k='puff', p=[mort[0], mort[1], 4.2], size=1.2, seed=fi)
        for rp, s, v in rocks:
            sc.add(fi, prop('rock', rp, v * 0.9, s=s, v=v))
        sc.courser = sc.__dict__.setdefault('courser', []) + [(pos, yaw, drop)]
    # weapons
    path_pos = [c[0] for c in sc.courser]; path_yaw = [c[1] for c in sc.courser]

    def mz(t, side):
        fi = min(N - 1, int(t * FPS)); f = sc.frames[fi]['actors'][0]
        return muzzle(f['pos'], f['yaw'], f['a']['scan'], side, 0.2 * f['a']['hunch'], elev=f['a'].get('elev', 0.0))

    def btgt(t):
        fi = min(N - 1, int(t * FPS)); b = sc.frames[fi]['actors'][1]['pos']
        return [b[0] + 0.3 * math.sin(t * 17), b[1] + 0.3 * math.cos(t * 13), 1.3 + 0.5 * math.sin(t * 11)]
    burst(sc, 3.8, brute_dead, mz, btgt)
    kill(sc, int(brute_dead * FPS), [*lerpv(brute0, stop, 0.3)[:2], 1.2], 1.3, 1)
    sc.fx(int(brute_dead * FPS), k='scorch', p=lerpv(brute0, stop, 0.3), size=1.2)
    for fi in range(int(brute_dead * FPS), N):
        sc.fx(fi, k='wreck', p=[*lerpv(brute0, stop, 0.3)[:2], 1.6], seed=fi)
    # ATGM: 5.9 -> 6.6 to the mortar
    fi0 = int(5.9 * FPS)
    f = sc.frames[fi0]['actors'][0]
    p0 = podpt(f['pos'], f['yaw'], f['a']['scan'], 0.2 * f['a']['hunch'])
    for fi in range(fi0, int(mort_dead * FPS)):
        u = (fi - fi0) / (mort_dead * FPS - fi0)
        q = lerpv(p0, [mort[0], mort[1], 1.4], u); q[2] += 1.5 * math.sin(math.pi * u)
        sc.fx(fi, k='missile', p=q, p0=p0, u=u)
    sc.fx(fi0, k='backblast', p=world_off(f['pos'], f['yaw'], [-1.0, -0.6, 1.2]))
    kill(sc, int(mort_dead * FPS), [mort[0], mort[1], 1.5], 1.8, 2)
    sc.fx(int(mort_dead * FPS), k='scorch', p=mort, size=1.8)
    for fi in range(int(mort_dead * FPS), N):
        sc.fx(fi, k='wreck', p=[mort[0], mort[1], 2.5], seed=fi + 99)
    return sc


# ---------------------------------------------------------------- scene 2: convoy escort (road)
def convoy():
    sc = Scene('convoy')
    sc.ground = dict(kind='road', road_y=(-2.0, 6.0))      # road strip in world y
    # convoy drives along +x (screen down-right) at y = 2 (mule) and y = -0.6 (courser, upper side)
    ram0 = [-8.0, -26.0, 0]; brc0 = [20.0, 9.5, 0]
    ram_dead = 6.4; brc_dead = 4.9
    rocks = [([-14, -14, 0], 1.6, 1), ([-4, -20, 0], 1.2, 2), ([10, -12, 0], 1.0, 3), ([24, -16, 0], 1.3, 4), ([-20, 12, 0], 1.0, 5), ([6, 14, 0], 1.2, 6), ([26, 16, 0], 0.9, 7)]
    Dm = Dc = 0.0; prev = None; prevm = None
    for fi in range(N):
        t = fi / FPS
        # mule: 4 m/s, slows to stop 3.4-4.0, waits, resumes 6.8
        def mule_x(t):
            x = -20 + 4 * min(t, 3.4)
            if t > 3.4: x += 4 * (ease(ramp(t, 3.4, 4.2)) * 0.4)
            if t > 6.8: x += 4 * (t - 6.8) * ease(ramp(t, 6.8, 7.4))
            return x
        mp = [mule_x(t), 2.2, 0]
        # courser: alongside, then swings out ahead on the threat side at 3.0, holds, rejoins
        def cour(t):
            base_x = mule_x(t) + 1.5
            off = -0.6
            if t > 3.0:
                u = ease(ramp(t, 3.0, 4.0)) * (1 - ease(ramp(t, 7.0, 8.0)))
                base_x += 5.0 * u
                off = lerp(-0.6, -3.2, u)
            return [base_x, off, 0]
        cp = cour(t); cn = cour(t + 0.1)
        moving = math.dist(cp[:2], cn[:2]) > 0.02
        yaw = bearing(cp, cn) if moving else (sc.__dict__.get('lyaw', 0.0))
        if not moving and t > 4 and t < 7:
            yaw = sc.lyaw
        sc.lyaw = yaw
        speed = 0.0
        if prev is not None:
            dd = math.dist(prev[:2], cp[:2]); Dc += dd / CS; speed = dd * FPS
        if prevm is not None:
            Dm += math.dist(prevm[:2], mp[:2])
        mspeed = (math.dist(prevm[:2], mp[:2]) * FPS) if prevm else 4
        prev = cp; prevm = mp
        # threats: breacher crawls in on the road ahead 2.6-4.9; ram charges from the top 3.6-6.4
        if t < 2.6:
            bp = brc0; bpz = mpz('idle', t)
        elif t < brc_dead:
            bp = lerpv(brc0, [12.0, 4.0, 0], ramp(t, 2.6, brc_dead)); bpz = mpz('move', t, dist=t * 2.0, stride=0.6)
        else:
            bp = [12.0, 4.0, 0]; bpz = {}
        byaw = bearing(brc0, [12.0, 4.0, 0])
        rend = [-5.0, -14.0, 0]
        if t < 3.6:
            rp = ram0; rpz = mpz('idle', t)
        elif t < ram_dead:
            rp = lerpv(ram0, rend, ramp(t, 3.6, ram_dead)); rpz = mpz('move', t, dist=t * 6.0, stride=1.0)
        else:
            rp = rend; rpz = {}
        ryaw = bearing(ram0, rend)
        tgt = [bp[0], bp[1], 0.8] if t < brc_dead + 0.3 else [rp[0], rp[1], 1.2]
        scan_t = wrap(bearing(cp, tgt) - yaw)
        scan = scan_t * ease(ramp(t, 3.4, 3.9)) * (1 - ease(ramp(t, 7.0, 7.6)))
        a = dict(D=Dc, scan=scan, elev=0.02, t=t, exh=(t * 2) % 1)
        if speed > 0.5: a['move'] = 1
        if 3.0 < t < 4.0: a['steer'] = -0.4 * math.sin(math.pi * ramp(t, 3.0, 4.0)); a['turn'] = a['steer']
        if 7.0 < t < 8.0: a['steer'] = 0.4 * math.sin(math.pi * ramp(t, 7.0, 8.0)); a['turn'] = a['steer']
        a.update(courser_fire_keys(t, 4.0, brc_dead))
        if 5.3 <= t < 5.6: a['atf'] = 0.12
        sc.add(fi, courser_actor(cp, yaw, a))
        dust_from(sc, fi, cp, yaw, speed)
        mule = dict(lib='armor', fn='robot_mule', pos=mp, yaw=0.0, a={'D': Dm, 'move': 1} if mspeed > 0.5 else {'D': Dm})
        sc.add(fi, mule)
        sc.add(fi, machine('breacher_crawler', bp, byaw, bpz, ch(t, brc_dead)))
        sc.add(fi, machine('nanite_ram', rp, ryaw, rpz, ch(t, ram_dead)))
        if brc_dead > t > 2.6 or ram_dead > t > 3.6:
            pass
        if ram_dead > t > 3.6:
            dust_from(sc, fi, rp, ryaw, 6.0)
        for p, s, v in rocks:
            sc.add(fi, prop('rock', p, v, s=s, v=v))

    def mz(t, side):
        f = sc.frames[min(N - 1, int(t * FPS))]['actors'][0]
        return muzzle(f['pos'], f['yaw'], f['a']['scan'], side, elev=f['a'].get('elev', 0.0))

    def tb(t):
        b = sc.frames[min(N - 1, int(t * FPS))]['actors'][2]['pos']
        return [b[0] + 0.2 * math.sin(t * 19), b[1] + 0.2 * math.cos(t * 13), 0.6 + 0.3 * math.sin(t * 7)]
    burst(sc, 4.0, brc_dead, mz, tb)
    kill(sc, int(brc_dead * FPS), [12.0, 4.0, 0.8], 1.0, 3)
    sc.fx(int(brc_dead * FPS), k='scorch', p=[12.0, 4.0, 0], size=1.0)
    for fi in range(int(brc_dead * FPS), N):
        sc.fx(fi, k='wreck', p=[12.0, 4.0, 1.0], seed=fi)
    fi0 = int(5.6 * FPS)
    f = sc.frames[fi0]['actors'][0]
    p0 = podpt(f['pos'], f['yaw'], f['a']['scan'])
    sc.fx(fi0, k='backblast', p=world_off(f['pos'], f['yaw'], [-1.0, -0.6, 1.2]))
    for fi in range(fi0, int(ram_dead * FPS)):
        u = (fi - fi0) / (ram_dead * FPS - fi0)
        rp = sc.frames[fi]['actors'][3]['pos']
        q = lerpv(p0, [rp[0], rp[1], 1.2], u); q[2] += 1.0 * math.sin(math.pi * u)
        sc.fx(fi, k='missile', p=q, p0=p0, u=u)
    rend = [-5.0, -14.0, 0]
    kill(sc, int(ram_dead * FPS), [rend[0], rend[1], 1.4], 1.8, 4)
    sc.fx(int(ram_dead * FPS), k='scorch', p=rend, size=1.8)
    for fi in range(int(ram_dead * FPS), N):
        sc.fx(fi, k='wreck', p=[rend[0], rend[1], 2.0], seed=fi + 7)
    return sc


# ---------------------------------------------------------------- scene 3: scout (forest edge)
def scout():
    sc = Scene('scout')
    sc.ground = dict(kind='forest')
    random.seed(3)
    trees = []
    for i in range(26):
        a_ = -26 + i * 2.1 + random.uniform(-0.6, 0.6)
        b_ = -10 + random.uniform(-3.5, 2.0) - 0.15 * a_
        trees.append((ab(a_, b_), random.uniform(0.8, 1.15), random.uniform(0, 6)))
    for i in range(10):
        trees.append((ab(-24 + i * 5 + random.uniform(-1, 1), -17 + random.uniform(-2, 2)), random.uniform(0.9, 1.2), random.uniform(0, 6)))
    ew = ab(14, -15)
    spider0 = ab(2, -9.5)
    stop = ab(-4, 6)
    spider_end = lerpv(spider0, stop, 0.33)
    leap0, spider_dead = 5.2, 6.1
    ew_dead = 7.3
    D = 0.0; prev = None
    yaw_in = bearing(ab(-22, 14), stop)
    drone_c = None
    for fi in range(N):
        t = fi / FPS
        u = ease(ramp(t, 0.0, 1.6))
        pos = lerpv(ab(-22, 14), stop, u)
        speed = 0.0
        if prev is not None:
            dd = math.dist(prev[:2], pos[:2]); D += dd / CS; speed = dd * FPS
        prev = pos
        yaw = yaw_in
        hunch = ease(ramp(t, 1.7, 2.2))
        mast = ease(ramp(t, 1.8, 2.6))
        lch = ease(ramp(t, 2.4, 3.3)) if t < 7.6 else 1 - ease(ramp(t, 8.2, 8.9))
        dout = 1.0 if 3.3 <= t < 8.2 else 0.0
        # spider: hidden, then leaps (5.2-6.1, parabola), dies mid-air at 6.1, falls
        if t < leap0:
            sp = spider0; spz = mpz('idle', t); sch = 0.0; spitch = 0.0
        elif t < spider_dead:
            uu = ramp(t, leap0, spider_dead)
            sp = lerpv(spider0, spider_end, uu); sp[2] = 2.6 * math.sin(math.pi * uu * 0.9); spz = mpz('move', t, dist=t * 6, stride=1.0); sch = 0.0; spitch = -0.25
        else:
            sp = list(spider_end); sp[2] = max(0.0, 2.6 * math.sin(math.pi * 0.9) - 9.8 * (t - spider_dead) ** 2 * 2); spz = {}; sch = 1.0; spitch = 0.0
        syaw = bearing(spider0, stop)
        if t < leap0 + 0.1:
            tgt = [spider0[0], spider0[1], 0.8]
        elif t < spider_dead + 0.2:
            tgt = [sp[0], sp[1], sp[2] + 0.6]
        else:
            tgt = [ew[0], ew[1], 2.0]
        scan_t = wrap(bearing(pos, tgt) - yaw)
        scan = scan_t * ease(ramp(t, 4.4, 5.0)) * (1 - ease(ramp(t, 8.0, 8.6)))
        elev = 0.02 + (0.25 * (sp[2] / 2.6) if leap0 < t < spider_dead else 0.0)
        a = dict(D=D, hunch=hunch * (1 - ease(ramp(t, 8.4, 8.9))), mast=mast * (1 - ease(ramp(t, 8.2, 8.8))), drone=1, lch=lch, dout=dout,
                 scan=scan, elev=elev, t=t, exh=(t * 2) % 1)
        if speed > 0.5: a['move'] = 1
        a.update(courser_fire_keys(t, 5.3, spider_dead))
        if 6.5 <= t < 6.8: a['atf'] = 0.12
        sc.add(fi, courser_actor(pos, yaw, a))
        dust_from(sc, fi, pos, yaw, speed)
        sc.add(fi, dict(machine('vault_spider', sp, syaw, spz, sch), pitch=spitch))
        sc.add(fi, machine('ew_node', ew, bearing(ew, stop), mpz('idle', t) if t < ew_dead else {}, ch(t, ew_dead)))
        # drone: leaves the launcher at 3.3, climbs over the trees, hovers above the spider, returns 7.6-8.2
        home = world_off(pos, yaw, [-1.22, 0.0, 2.3])
        over = [spider0[0] - 1.5, spider0[1] + 1.5, 6.5]
        over2 = [ew[0] - 4, ew[1] + 4, 7.5]
        if t < 3.3:
            dp = None
        elif t < 4.4:
            dp = lerpv(home, over, ease(ramp(t, 3.3, 4.4)))
        elif t < 6.2:
            dp = list(over); dp[2] += 0.15 * math.sin(t * 6)
        elif t < 7.0:
            dp = lerpv(over, over2, ease(ramp(t, 6.2, 7.0)))
        elif t < 7.6:
            dp = list(over2); dp[2] += 0.15 * math.sin(t * 6)
        elif t < 8.2:
            dp = lerpv(over2, home, ease(ramp(t, 7.6, 8.2)))
        else:
            dp = None
        if dp is not None:
            sc.add(fi, dict(lib='prop', fn='quad', pos=dp, yaw=yaw + t * 0.3, scale=CS, a={'ph': t * 40}))
            if 4.4 <= t < 6.2:
                sc.fx(fi, k='lock', p=[spider0[0], spider0[1], 1.0], d=dp, on=(t > 4.8))
            if 7.0 <= t < 7.6:
                sc.fx(fi, k='lock', p=[ew[0], ew[1], 2.0], d=dp, on=True)
        if t < ew_dead and (t % 1.2) < 0.9:
            sc.fx(fi, k='jam', p=[ew[0], ew[1], 3.2], u=(t % 1.2) / 0.9)
        for tp, s, sw in trees:
            sc.add(fi, prop('tree', tp, 0.0, s=s, sw=math.sin(t * 1.3 + sw)))

    def mz(t, side):
        f = sc.frames[min(N - 1, int(t * FPS))]['actors'][0]
        return muzzle(f['pos'], f['yaw'], f['a']['scan'], side, 0.2 * f['a']['hunch'], elev=f['a'].get('elev', 0.0))

    def ts(t):
        s = sc.frames[min(N - 1, int(t * FPS))]['actors'][1]['pos']
        return [s[0] + 0.2 * math.sin(t * 19), s[1], s[2] + 0.7]
    burst(sc, 5.3, spider_dead, mz, ts)
    kill(sc, int(spider_dead * FPS), [spider_end[0], spider_end[1], 1.5], 1.1, 5)
    sc.fx(int((spider_dead + 0.3) * FPS), k='scorch', p=spider_end, size=1.0)
    for fi in range(int((spider_dead + 0.4) * FPS), N):
        sc.fx(fi, k='wreck', p=[spider_end[0], spider_end[1], 0.8], seed=fi)
    fi0 = int(6.8 * FPS)
    f = sc.frames[fi0]['actors'][0]
    p0 = podpt(f['pos'], f['yaw'], f['a']['scan'], 0.2)
    sc.fx(fi0, k='backblast', p=world_off(f['pos'], f['yaw'], [-1.0, -0.6, 1.0]))
    for fi in range(fi0, int(ew_dead * FPS)):
        u = (fi - fi0) / (ew_dead * FPS - fi0)
        q = lerpv(p0, [ew[0], ew[1], 2.0], u); q[2] += 3.0 * math.sin(math.pi * u)
        sc.fx(fi, k='missile', p=q, p0=p0, u=u)
    kill(sc, int(ew_dead * FPS), [ew[0], ew[1], 2.2], 1.7, 6)
    sc.fx(int(ew_dead * FPS), k='scorch', p=ew, size=1.6)
    for fi in range(int(ew_dead * FPS), N):
        sc.fx(fi, k='wreck', p=[ew[0], ew[1], 3.0], seed=fi + 5)
    return sc


# ---------------------------------------------------------------- scene 4: ram (fortified line)
def ram():
    sc = Scene('ram')
    sc.ground = dict(kind='fort')
    # defence line along screen a (world x = -y), at b = 0
    segs = [ab(-15 + 2.7 * i, -1.0) for i in range(12)]
    line_yaw = bearing(ab(0, 0), ab(1, 0))
    hit_i = 5                                            # segment the Courser rams
    hedge = [ab(-16 + 3.3 * i, 2.4 + (i % 2) * 0.8) for i in range(11) if i not in (5, 6)]
    bags = [ab(-12, -4.5), ab(9, -4.5)]
    art = ab(10, -16); sk0 = ab(-9, -14); sk1 = ab(-3, -13)
    hitp = segs[hit_i]
    start = ab(-10, 16)
    yaw = bearing(start, hitp)
    beyond = [hitp[0] + (hitp[0] - start[0]) * 0.16, hitp[1] + (hitp[1] - start[1]) * 0.16, 0]
    t_hit = 2.4
    sk_dead, art_dead = 5.4, 6.8
    D = 0.0; prev = None
    rng = random.Random(4)
    chunks = [(rng.uniform(-1, 1), rng.uniform(0.5, 1.3), rng.uniform(2.5, 5), rng.uniform(0.25, 0.45)) for _ in range(7)]
    exitp = ab(2, -9)
    for fi in range(N):
        t = fi / FPS
        if t < t_hit:
            pos = lerpv(start, hitp, (t / t_hit) ** 1.3)
        elif t < 3.6:
            pos = lerpv(hitp, beyond, ease(ramp(t, t_hit, 3.6)) * 1.0)
            pos = lerpv(hitp, beyond, 1 - (1 - ramp(t, t_hit, 3.6)) ** 2)
        elif t < 7.3:
            pos = beyond
        else:
            pos = lerpv(beyond, exitp, ramp(t, 7.3, 9.0) ** 1.5)
        cyaw = yaw if t < 7.3 else lerp(yaw, yaw + wrap(bearing(beyond, exitp) - yaw), ease(ramp(t, 7.3, 7.9)))
        speed = 0.0
        if prev is not None:
            dd = math.dist(prev[:2], pos[:2]); D += dd / CS; speed = dd * FPS
        prev = pos
        # arc skimmer: patrols, turns to attack at 3.8, arcs 4.1-4.6, killed 5.4
        if t < 3.8:
            sp = lerpv(sk0, sk1, 0.5 + 0.5 * math.sin(t * 0.8)); syaw = bearing(sk0, sk1) + (0 if math.cos(t * 0.8) > 0 else math.pi); spz = mpz('move', t, dist=t * 3, stride=1.0)
        else:
            sp = lerpv(sk0, sk1, 0.5 + 0.5 * math.sin(3.8 * 0.8)); syaw = bearing(sp, beyond); spz = mpz('idle', t) if t < sk_dead else {}
        if 'skp' not in sc.__dict__ and t >= 3.8: sc.skp = sp
        tgt = [sp[0], sp[1], 0.8] if t < sk_dead + 0.2 else [art[0], art[1], 1.2]
        scan_t = wrap(bearing(pos, tgt) - cyaw)
        scan = scan_t * ease(ramp(t, 3.6, 4.2)) * (1 - ease(ramp(t, 7.0, 7.5)))
        pitch = 0.0
        if t_hit <= t < t_hit + 0.4:
            pitch = 0.08 * math.sin(math.pi * ramp(t, t_hit, t_hit + 0.4))
        a = dict(D=D, dozer=1, drone=1, scan=scan, elev=0.03, t=t, exh=(t * 2) % 1, bump=0.09 if t_hit - 0.1 < t < t_hit + 0.5 else 0.045)
        if speed > 0.5: a['move'] = 1
        a.update(courser_fire_keys(t, 4.7, sk_dead))
        if 5.9 <= t < 6.2: a['atf'] = 0.12
        act = courser_actor(pos, cyaw, a); act['pitch'] = -pitch
        sc.add(fi, act)
        dust_from(sc, fi, pos, cyaw, speed)
        sc.add(fi, machine('arc_skimmer', sp, syaw, spz, ch(t, sk_dead)))
        sc.add(fi, machine('artillery_node', art, bearing(art, ab(-20, 10)), (mpz('fire', t) if (t % 1.5) < 0.4 else mpz('idle', t)) if t < art_dead else {}, ch(t, art_dead)))
        if t < art_dead and (t % 1.5) < 0.05:
            sc.fx(fi, k='puff', p=[art[0], art[1], 2.4], size=1.0, seed=fi)
        for i, s in enumerate(segs):
            if i == hit_i and t >= t_hit:
                continue
            sc.add(fi, prop('barrier', s, line_yaw, haz=1 if i % 3 == 0 else 0))
        if t >= t_hit:
            tt = t - t_hit
            fwd = bearing(start, hitp)
            for j, (sd, up, out, sz) in enumerate(chunks):
                d = min(tt, 1.0)
                lat = sd * 2.5 * d
                fwdd = out * d
                z = max(0.0, up * 3 * d - 9.8 * 0.5 * d * d * 1.6)
                p = [hitp[0] + math.cos(fwd) * fwdd - math.sin(fwd) * lat, hitp[1] + math.sin(fwd) * fwdd + math.cos(fwd) * lat, z]
                sc.add(fi, prop('chunk', p, j * 1.3 + tt * (0 if z == 0 else 4), s=sz))
        for h in hedge:
            sc.add(fi, prop('hedgehog', h, 0.4))
        for b in bags:
            sc.add(fi, prop('sandbags', b, line_yaw, n=5))
    sc.fx(int(t_hit * FPS), k='impact', p=[hitp[0], hitp[1], 0.6])
    for fi in range(int(t_hit * FPS), int(t_hit * FPS) + 6):
        sc.fx(fi, k='dust', p=[hitp[0], hitp[1], 0.5], n=3, seed=fi)

    def mz(t, side):
        f = sc.frames[min(N - 1, int(t * FPS))]['actors'][0]
        return muzzle(f['pos'], f['yaw'], f['a']['scan'], side, elev=f['a'].get('elev', 0.0))
    skp = sc.skp
    for fi in range(int(4.1 * FPS), int(4.6 * FPS)):
        if fi % 2 == 0:
            f = sc.frames[fi]['actors'][0]['pos']
            sc.fx(fi, k='arc', a=[skp[0], skp[1], 1.0], b=[f[0] + 1.6, f[1] - 1.2, 0.0], seed=fi)
            sc.fx(fi, k='spark', p=[f[0] + 1.6, f[1] - 1.2, 0.1], seed=fi, c='cyan')
    burst(sc, 4.7, sk_dead, mz, lambda t: [skp[0] + 0.2 * math.sin(t * 19), skp[1], 0.8 + 0.2 * math.cos(t * 9)])
    kill(sc, int(sk_dead * FPS), [skp[0], skp[1], 0.9], 1.2, 7)
    sc.fx(int(sk_dead * FPS), k='scorch', p=skp, size=1.1)
    for fi in range(int(sk_dead * FPS), N):
        sc.fx(fi, k='wreck', p=[skp[0], skp[1], 1.2], seed=fi)
    fi0 = int(6.2 * FPS)
    f = sc.frames[fi0]['actors'][0]
    p0 = podpt(f['pos'], f['yaw'], f['a']['scan'])
    sc.fx(fi0, k='backblast', p=world_off(f['pos'], f['yaw'], [-1.0, -0.6, 1.2]))
    for fi in range(fi0, int(art_dead * FPS)):
        u = (fi - fi0) / (art_dead * FPS - fi0)
        q = lerpv(p0, [art[0], art[1], 1.2], u); q[2] += 1.6 * math.sin(math.pi * u)
        sc.fx(fi, k='missile', p=q, p0=p0, u=u)
    kill(sc, int(art_dead * FPS), [art[0], art[1], 1.3], 1.6, 8)
    sc.fx(int(art_dead * FPS), k='scorch', p=art, size=1.5)
    for fi in range(int(art_dead * FPS), N):
        sc.fx(fi, k='wreck', p=[art[0], art[1], 2.2], seed=fi + 3)
    return sc


SCENES = dict(raid=raid, convoy=convoy, scout=scout, ram=ram)

# cameras: wide = fixed game view @2x; close = k 4 following the Courser
CAM = dict(wide=dict(k=2, w=640, h=420), close=dict(k=3, w=480, h=360))
CENTER = dict(raid=ab(2, -4), convoy=[-3, -4, 0], scout=ab(3, -7), ram=ab(0, -3.5))


def cam_o(name, cam, sc, fi):
    c = CAM[cam]; k = c['k']
    if cam == 'wide':
        cx = CENTER[name]
        s = scr((0, 0), k, cx)
        return [c['w'] / 2 - s[0], c['h'] / 2 - s[1] + 10]
    # follow a focus between the Courser and the nearest live enemy (smoothed), so both read in frame
    def focus(j):
        acts = sc.frames[j]['actors']
        cp = acts[0]['pos']
        best = None
        for ac in acts[1:]:
            if ac.get('lib') == 'machine' and ac.get('char', 0) < 1.0:
                dd = math.dist(cp[:2], ac['pos'][:2])
                if dd < 30 and (best is None or dd < best[0]):
                    best = (dd, ac['pos'])
        if best is None:
            return [cp[0], cp[1], 0.8]
        e = best[1]
        wgt = 0.42 * clamp((22 - best[0]) / 8.0)
        return [cp[0] + wgt * (e[0] - cp[0]), cp[1] + wgt * (e[1] - cp[1]), 1.0]
    pts = [focus(j) for j in range(max(0, fi - 9), min(N, fi + 4))]
    p = [sum(q[i] for q in pts) / len(pts) for i in range(3)]
    s = scr((0, 0), k, p)
    return [c['w'] / 2 - s[0], c['h'] / 2 - s[1] + 20]


LEAD = dict(raid=(-40, 40), convoy=(-40, 10), scout=(-30, 60), ram=(-10, 50))


def build(name, cam, outdir):
    sc = SCENES[name]()
    c = CAM[cam]
    frames = []
    os_ = []
    for fi in range(N):
        o = cam_o(name, cam, sc, fi)
        os_.append(o)
        frames.append(dict(o=o, actors=sc.frames[fi]['actors']))
    job = dict(w=c['w'], h=c['h'], o=os_[0], k=c['k'], out=outdir, frames=frames)
    meta = dict(name=name, cam=cam, k=c['k'], w=c['w'], h=c['h'], o=os_, fx=[f['fx'] for f in sc.frames], ground=sc.ground,
                courser=[f['actors'][0]['pos'] for f in sc.frames])
    return job, meta


if __name__ == '__main__':
    import sys, os
    name, cam = sys.argv[1], sys.argv[2]
    out = f'/home/claude/scene/{name}_{cam}'
    os.makedirs(out, exist_ok=True)
    job, meta = build(name, cam, out)
    json.dump(job, open(f'{out}.job.json', 'w'))
    json.dump(meta, open(f'{out}.meta.json', 'w'))
    print(name, cam, 'frames', len(job['frames']))
