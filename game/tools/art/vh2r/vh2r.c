// vh2r: smooth-shaded concept renderer for G18 Vhessar v2 concept sheets.
// Reads the scene dump written by tools/art/g18_vh2_export.gd (same geometry as the sprites) and renders it with
// smoothed vertex normals, a key-light shadow map, screen-space AO, procedural scale cells on skin, rim light and
// depth outlines. Orthographic camera at any azimuth / elevation. Output: raw RGBA8 (W*H*4), transparent background
// except the ground shadow.
// usage: vh2r scene.txt out.rgba W H px_per_m az_deg el_deg ox oy [team_hex]
// build: gcc -O3 -march=native -ffast-math -o vh2r vh2r.c -lm
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { float x, y, z; } V3;
static V3 v3(float x, float y, float z) { V3 r = {x, y, z}; return r; }
static V3 add(V3 a, V3 b) { return v3(a.x + b.x, a.y + b.y, a.z + b.z); }
static V3 sub(V3 a, V3 b) { return v3(a.x - b.x, a.y - b.y, a.z - b.z); }
static V3 mul(V3 a, float s) { return v3(a.x * s, a.y * s, a.z * s); }
static float dot(V3 a, V3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V3 cross(V3 a, V3 b) { return v3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x); }
static V3 nrm(V3 a) { float l = sqrtf(dot(a, a)); return l > 1e-9f ? mul(a, 1.0f / l) : a; }
static float clampf(float x, float a, float b) { return x < a ? a : (x > b ? b : x); }
static float mixf(float a, float b, float t) { return a + (b - a) * t; }
static float smooth(float a, float b, float x) { float t = clampf((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }

typedef struct { int part, mat, team, n, vo; V3 col, fn; } Face;
typedef struct { int k, n, vo; V3 col, nn; } Dec;   // k: 0 line 1 poly 2 px

static V3 *VP, *VN; static int nv, cv_;
static Face *F; static int nf, cf;
static V3 *DP; static int ndp, cdp;
static Dec *D; static int nd, cd;

static void push_v(V3 p) { if (nv == cv_) { cv_ = cv_ ? cv_ * 2 : 65536; VP = realloc(VP, cv_ * sizeof(V3)); VN = realloc(VN, cv_ * sizeof(V3)); } VP[nv++] = p; }
static void push_dp(V3 p) { if (ndp == cdp) { cdp = cdp ? cdp * 2 : 4096; DP = realloc(DP, cdp * sizeof(V3)); } DP[ndp++] = p; }

// ---------------------------------------------------------------- smoothing (group corners by part + position)
typedef struct { int part; int qx, qy, qz; int corner, face; } Key;
static int kcmp(const void *a, const void *b) {
  const Key *x = a, *y = b;
  if (x->part != y->part) return x->part - y->part;
  if (x->qx != y->qx) return x->qx - y->qx;
  if (x->qy != y->qy) return x->qy - y->qy;
  return x->qz - y->qz;
}
static float face_area(Face *f) {
  V3 s = v3(0, 0, 0);
  for (int i = 1; i + 1 < f->n; i++) s = add(s, cross(sub(VP[f->vo + i], VP[f->vo]), sub(VP[f->vo + i + 1], VP[f->vo])));
  return 0.5f * sqrtf(dot(s, s));
}
static void smooth_normals(void) {
  Key *ks = malloc(sizeof(Key) * nv);
  float *ar = malloc(sizeof(float) * nf);
  int m = 0;
  for (int i = 0; i < nf; i++) {
    ar[i] = face_area(&F[i]) + 1e-6f;
    for (int j = 0; j < F[i].n; j++) {
      V3 p = VP[F[i].vo + j];
      Key k = {F[i].part, (int)lrintf(p.x * 500), (int)lrintf(p.y * 500), (int)lrintf(p.z * 500), F[i].vo + j, i};
      ks[m++] = k;
    }
  }
  qsort(ks, m, sizeof(Key), kcmp);
  for (int a = 0; a < m;) {
    int b = a + 1;
    while (b < m && kcmp(&ks[a], &ks[b]) == 0) b++;
    for (int i = a; i < b; i++) {
      V3 fi = F[ks[i].face].fn, s = v3(0, 0, 0);
      for (int j = a; j < b; j++) {
        V3 fj = F[ks[j].face].fn;
        if (dot(fi, fj) > 0.55f) s = add(s, mul(fj, ar[ks[j].face]));
      }
      VN[ks[i].corner] = nrm(s);
    }
    a = b;
  }
  free(ks); free(ar);
}

// ---------------------------------------------------------------- parse
static void parse(const char *path) {
  FILE *fp = fopen(path, "r");
  if (!fp) { fprintf(stderr, "cannot open %s\n", path); exit(1); }
  static char ln[65536];
  while (fgets(ln, sizeof ln, fp)) {
    char *s = ln + 1;
    float v[4096]; int c = 0;
    char *e;
    for (;;) { float x = strtof(s, &e); if (e == s) break; v[c++] = x; s = e; if (c >= 4096) break; }
    if (ln[0] == 'F') {
      if (nf == cf) { cf = cf ? cf * 2 : 16384; F = realloc(F, cf * sizeof(Face)); }
      Face f; f.part = (int)v[0]; f.mat = (int)v[1]; f.team = (int)v[2];
      f.col = v3(v[3] / 255, v[4] / 255, v[5] / 255); f.fn = nrm(v3(v[6], v[7], v[8]));
      f.vo = nv; f.n = (c - 9) / 3;
      for (int i = 0; i < f.n; i++) push_v(v3(v[9 + 3 * i], v[10 + 3 * i], v[11 + 3 * i]));
      F[nf++] = f;
    } else if (ln[0] == 'L' || ln[0] == 'P' || ln[0] == 'X') {
      if (nd == cd) { cd = cd ? cd * 2 : 4096; D = realloc(D, cd * sizeof(Dec)); }
      Dec d; d.k = ln[0] == 'L' ? 0 : (ln[0] == 'P' ? 1 : 2);
      d.col = v3(v[0] / 255, v[1] / 255, v[2] / 255); d.nn = v3(v[3], v[4], v[5]);
      d.vo = ndp; d.n = (c - 6) / 3;
      for (int i = 0; i < d.n; i++) push_dp(v3(v[6 + 3 * i], v[7 + 3 * i], v[8 + 3 * i]));
      D[nd++] = d;
    }
  }
  fclose(fp);
}

// ---------------------------------------------------------------- camera + buffers
static int W, H, SS = 2, BW, BH;
static float PPM, OX, OY;
static V3 R, U, Dv, Ld;
static float *zb; static V3 *nb, *ab, *wb; static unsigned char *mb, *tb, *db; static int *pb;

static void proj(V3 p, float *sx, float *sy, float *sz) {
  *sx = (OX + dot(p, R) * PPM) * SS;
  *sy = (OY - dot(p, U) * PPM) * SS;
  *sz = dot(p, Dv);
}

// rasterise one triangle into the G-buffer (interpolated depth, normal, world position)
static void tri(V3 p0, V3 p1, V3 p2, V3 n0, V3 n1, V3 n2, Face *f, int fi) {
  float x0, y0, z0, x1, y1, z1, x2, y2, z2;
  proj(p0, &x0, &y0, &z0); proj(p1, &x1, &y1, &z1); proj(p2, &x2, &y2, &z2);
  float ar = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0);
  if (fabsf(ar) < 1e-8f) return;
  int xa = (int)floorf(fminf(x0, fminf(x1, x2))), xb = (int)ceilf(fmaxf(x0, fmaxf(x1, x2)));
  int ya = (int)floorf(fminf(y0, fminf(y1, y2))), yb = (int)ceilf(fmaxf(y0, fmaxf(y1, y2)));
  if (xa < 0) xa = 0; if (ya < 0) ya = 0; if (xb >= BW) xb = BW - 1; if (yb >= BH) yb = BH - 1;
  for (int y = ya; y <= yb; y++)
    for (int x = xa; x <= xb; x++) {
      float px = x + 0.5f, py = y + 0.5f;
      float w0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) / ar;
      float w1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) / ar;
      float w2 = 1 - w0 - w1;
      if (w0 < -1e-4f || w1 < -1e-4f || w2 < -1e-4f) continue;
      float z = w0 * z0 + w1 * z1 + w2 * z2;
      int i = y * BW + x;
      if (z <= zb[i]) continue;
      zb[i] = z;
      V3 n = nrm(add(add(mul(n0, w0), mul(n1, w1)), mul(n2, w2)));
      if (dot(n, Dv) < 0.05f) n = nrm(add(n, mul(Dv, 0.05f - dot(n, Dv))));   // smoothed normal can tip away at the rim
      nb[i] = n;
      wb[i] = add(add(mul(p0, w0), mul(p1, w1)), mul(p2, w2));
      ab[i] = f->col; mb[i] = (unsigned char)f->mat; tb[i] = (unsigned char)f->team; pb[i] = f->part; db[i] = 0;
      (void)fi;
    }
}

// ---------------------------------------------------------------- shadow map (orthographic along the key light)
#define SM 2048
static float *sm; static V3 LR, LU; static float lx0, ly0, lsc;
static void sm_build(void) {
  LR = nrm(cross(v3(0, 0, 1), Ld)); if (dot(LR, LR) < 0.5f) LR = v3(1, 0, 0);
  LU = cross(Ld, LR);
  float x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9;
  for (int i = 0; i < nv; i++) { float a = dot(VP[i], LR), b = dot(VP[i], LU); x0 = fminf(x0, a); x1 = fmaxf(x1, a); y0 = fminf(y0, b); y1 = fmaxf(y1, b); }
  float span = fmaxf(x1 - x0, y1 - y0) * 1.1f + 0.2f;
  lsc = SM / span; lx0 = (x0 + x1) * 0.5f - span * 0.5f; ly0 = (y0 + y1) * 0.5f - span * 0.5f;
  sm = malloc(sizeof(float) * SM * SM);
  for (int i = 0; i < SM * SM; i++) sm[i] = -1e9f;
  for (int fi = 0; fi < nf; fi++) {
    Face *f = &F[fi];
    for (int t = 1; t + 1 < f->n; t++) {
      V3 P[3] = {VP[f->vo], VP[f->vo + t], VP[f->vo + t + 1]};
      float X[3], Y[3], Z[3];
      for (int k = 0; k < 3; k++) { X[k] = (dot(P[k], LR) - lx0) * lsc; Y[k] = (dot(P[k], LU) - ly0) * lsc; Z[k] = dot(P[k], Ld); }
      float ar = (X[1] - X[0]) * (Y[2] - Y[0]) - (X[2] - X[0]) * (Y[1] - Y[0]);
      if (fabsf(ar) < 1e-8f) continue;
      int xa = (int)floorf(fminf(X[0], fminf(X[1], X[2]))), xb = (int)ceilf(fmaxf(X[0], fmaxf(X[1], X[2])));
      int ya = (int)floorf(fminf(Y[0], fminf(Y[1], Y[2]))), yb = (int)ceilf(fmaxf(Y[0], fmaxf(Y[1], Y[2])));
      if (xa < 0) xa = 0; if (ya < 0) ya = 0; if (xb >= SM) xb = SM - 1; if (yb >= SM) yb = SM - 1;
      for (int y = ya; y <= yb; y++)
        for (int x = xa; x <= xb; x++) {
          float px = x + 0.5f, py = y + 0.5f;
          float w0 = ((X[1] - px) * (Y[2] - py) - (X[2] - px) * (Y[1] - py)) / ar;
          float w1 = ((X[2] - px) * (Y[0] - py) - (X[0] - px) * (Y[2] - py)) / ar;
          float w2 = 1 - w0 - w1;
          if (w0 < -1e-3f || w1 < -1e-3f || w2 < -1e-3f) continue;
          float z = w0 * Z[0] + w1 * Z[1] + w2 * Z[2];
          if (z > sm[y * SM + x]) sm[y * SM + x] = z;
        }
    }
  }
}
static float sm_lit(V3 p, float bias) {   // 1 = lit, PCF 5x5
  float a = (dot(p, LR) - lx0) * lsc, b = (dot(p, LU) - ly0) * lsc, z = dot(p, Ld) + bias;
  int cx = (int)a, cy = (int)b, lit = 0, tot = 0;
  for (int dy = -2; dy <= 2; dy++)
    for (int dx = -2; dx <= 2; dx++) {
      int x = cx + dx, y = cy + dy; tot++;
      if (x < 0 || y < 0 || x >= SM || y >= SM) { lit++; continue; }
      if (sm[y * SM + x] <= z) lit++;
    }
  return (float)lit / tot;
}

// ---------------------------------------------------------------- scale cells (3D cellular noise)
static unsigned hsh(int x, int y, int z) { unsigned h = (unsigned)x * 73856093u ^ (unsigned)y * 19349663u ^ (unsigned)z * 83492791u; h ^= h >> 13; h *= 0x5bd1e995u; h ^= h >> 15; return h; }
static float hf(unsigned h) { return (h & 0xffffff) / 16777215.0f; }
static float vnoise(V3 p) {   // trilinear value noise, 0..1
  int ix = (int)floorf(p.x), iy = (int)floorf(p.y), iz = (int)floorf(p.z);
  float fx = p.x - ix, fy = p.y - iy, fz = p.z - iz;
  fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy); fz = fz * fz * (3 - 2 * fz);
  float v[8];
  for (int k = 0; k < 8; k++) v[k] = hf(hsh(ix + (k & 1), iy + ((k >> 1) & 1), iz + ((k >> 2) & 1)));
  float a = mixf(mixf(v[0], v[1], fx), mixf(v[2], v[3], fx), fy);
  float b = mixf(mixf(v[4], v[5], fx), mixf(v[6], v[7], fx), fy);
  return mixf(a, b, fz);
}
static void cells(V3 p, float cs, float *f1, float *f2, V3 *fp, float *rnd) {
  V3 q = mul(p, 1.0f / cs);
  int ix = (int)floorf(q.x), iy = (int)floorf(q.y), iz = (int)floorf(q.z);
  *f1 = 9; *f2 = 9;
  for (int dz = -1; dz <= 1; dz++)
    for (int dy = -1; dy <= 1; dy++)
      for (int dx = -1; dx <= 1; dx++) {
        unsigned h = hsh(ix + dx, iy + dy, iz + dz);
        V3 c = v3(ix + dx + hf(h), iy + dy + hf(h * 2654435761u), iz + dz + hf(h * 40503u + 7));
        V3 d = sub(q, c); float l = sqrtf(dot(d, d));
        if (l < *f1) { *f2 = *f1; *f1 = l; *fp = mul(c, cs); *rnd = hf(h * 97u + 3); }
        else if (l < *f2) *f2 = l;
      }
}

int main(int argc, char **argv) {
  if (argc < 10) { fprintf(stderr, "usage: vh2r scene out.rgba W H ppm az el ox oy [teamhex]\n"); return 1; }
  parse(argv[1]);
  W = atoi(argv[3]); H = atoi(argv[4]); PPM = atof(argv[5]);
  float az = atof(argv[6]) * (float)M_PI / 180, el = atof(argv[7]) * (float)M_PI / 180;
  OX = atof(argv[8]); OY = atof(argv[9]);
  unsigned th = argc > 10 ? (unsigned)strtoul(argv[10], 0, 16) : 0x3c6ebe;
  float cellmul = argc > 11 ? atof(argv[11]) : 1.0f;   // scale-cell size multiplier (big beasts have bigger scales)
  float mood = argc > 12 ? atof(argv[12]) : 0.0f;      // 0 = pilot-1 look; 1 = grim: grime, edge wear, harder light
  V3 team = v3(((th >> 16) & 255) / 255.0f, ((th >> 8) & 255) / 255.0f, (th & 255) / 255.0f);
  Dv = v3(cosf(el) * cosf(az), cosf(el) * sinf(az), sinf(el));
  R = nrm(v3(-Dv.y, Dv.x, 0)); U = cross(Dv, R);
  // studio key light: upper left of the frame, a little toward the camera
  Ld = nrm(add(add(mul(R, -0.62f), mul(v3(0, 0, 1), 0.95f)), mul(Dv, 0.42f)));
  smooth_normals();
  BW = W * SS; BH = H * SS;
  int N = BW * BH;
  zb = malloc(N * 4); nb = malloc(N * sizeof(V3)); ab = malloc(N * sizeof(V3)); wb = malloc(N * sizeof(V3));
  mb = calloc(N, 1); tb = calloc(N, 1); db = calloc(N, 1); pb = malloc(N * 4);
  for (int i = 0; i < N; i++) { zb[i] = -1e9f; pb[i] = -1; }
  for (int fi = 0; fi < nf; fi++) {
    Face *f = &F[fi];
    if (dot(f->fn, Dv) <= 0.0f) continue;
    for (int t = 1; t + 1 < f->n; t++)
      tri(VP[f->vo], VP[f->vo + t], VP[f->vo + t + 1], VN[f->vo], VN[f->vo + t], VN[f->vo + t + 1], f, fi);
  }
  // decals: painted onto the surface they sit on (albedo only; depth-tested with a small bias)
  for (int di = 0; di < nd; di++) {
    Dec *d = &D[di];
    if (dot(d->nn, d->nn) > 0.01f && dot(d->nn, Dv) <= 0.015f) continue;
    int glow = d->col.y > 0.75f && d->col.z < 0.45f;
    float rad = (d->k == 2 ? 1.1f : 0.7f) * SS * fmaxf(1.0f, PPM / 140.0f);
    if (d->k == 1) {
      for (int t = 1; t + 1 < d->n; t++) {
        V3 P[3] = {DP[d->vo], DP[d->vo + t], DP[d->vo + t + 1]};
        float X[3], Y[3], Z[3];
        for (int k = 0; k < 3; k++) proj(P[k], &X[k], &Y[k], &Z[k]);
        float ar = (X[1] - X[0]) * (Y[2] - Y[0]) - (X[2] - X[0]) * (Y[1] - Y[0]);
        if (fabsf(ar) < 1e-8f) continue;
        int xa = (int)floorf(fminf(X[0], fminf(X[1], X[2]))), xb = (int)ceilf(fmaxf(X[0], fmaxf(X[1], X[2])));
        int ya = (int)floorf(fminf(Y[0], fminf(Y[1], Y[2]))), yb = (int)ceilf(fmaxf(Y[0], fmaxf(Y[1], Y[2])));
        if (xa < 0) xa = 0; if (ya < 0) ya = 0; if (xb >= BW) xb = BW - 1; if (yb >= BH) yb = BH - 1;
        for (int y = ya; y <= yb; y++)
          for (int x = xa; x <= xb; x++) {
            float px = x + 0.5f, py = y + 0.5f;
            float w0 = ((X[1] - px) * (Y[2] - py) - (X[2] - px) * (Y[1] - py)) / ar;
            float w1 = ((X[2] - px) * (Y[0] - py) - (X[0] - px) * (Y[2] - py)) / ar;
            float w2 = 1 - w0 - w1;
            if (w0 < -1e-4f || w1 < -1e-4f || w2 < -1e-4f) continue;
            int i = y * BW + x;
            if (zb[i] < -1e8f) continue;
            float z = w0 * Z[0] + w1 * Z[1] + w2 * Z[2];
            if (z < zb[i] - 0.035f) continue;
            ab[i] = d->col; db[i] = glow ? 2 : 1;
          }
      }
    } else {
      V3 a = DP[d->vo], b = d->k == 0 ? DP[d->vo + 1] : DP[d->vo];
      float xa, ya, za, xb, yb, zb2;
      proj(a, &xa, &ya, &za); proj(b, &xb, &yb, &zb2);
      float len = hypotf(xb - xa, yb - ya); int steps = (int)(len / 0.5f) + 1;
      for (int s = 0; s <= steps; s++) {
        float t = (float)s / steps, cx = xa + (xb - xa) * t, cy = ya + (yb - ya) * t, cz = za + (zb2 - za) * t;
        for (int y = (int)(cy - rad); y <= (int)(cy + rad); y++)
          for (int x = (int)(cx - rad); x <= (int)(cx + rad); x++) {
            if (x < 0 || y < 0 || x >= BW || y >= BH) continue;
            if (hypotf(x + 0.5f - cx, y + 0.5f - cy) > rad) continue;
            int i = y * BW + x;
            if (zb[i] < -1e8f || cz < zb[i] - 0.035f) continue;
            ab[i] = d->col; db[i] = glow ? 2 : 1;
          }
      }
    }
  }
  sm_build();
  { // soften colour-region edges on skin (bands, belly line) so they read as pigment, not panels
    V3 *ab2 = malloc(N * sizeof(V3));
    int rad = (int)(0.035f * PPM * SS * cellmul); if (rad < 1) rad = 1; if (rad > 12) rad = 12;
    for (int y = 0; y < BH; y++)
      for (int x = 0; x < BW; x++) {
        int i = y * BW + x; ab2[i] = ab[i];
        if (zb[i] < -1e8f || db[i] || (mb[i] != 1 && mb[i] != 5)) continue;
        V3 s = v3(0, 0, 0); int c = 0;
        for (int dy = -rad; dy <= rad; dy += (rad > 3 ? 2 : 1))
          for (int dx = -rad; dx <= rad; dx += (rad > 3 ? 2 : 1)) {
            int sx = x + dx, sy = y + dy;
            if (sx < 0 || sy < 0 || sx >= BW || sy >= BH) continue;
            int j = sy * BW + sx;
            if (pb[j] != pb[i] || db[j] || (mb[j] != 1 && mb[j] != 5) || fabsf(zb[j] - zb[i]) > 0.1f) continue;
            s = add(s, ab[j]); c++;
          }
        if (c) ab2[i] = mul(s, 1.0f / c);
      }
    memcpy(ab, ab2, N * sizeof(V3)); free(ab2);
  }
  // shade
  float *out = calloc(N * 4, sizeof(float));
  float aor = 0.16f * PPM * SS;
  for (int y = 0; y < BH; y++)
    for (int x = 0; x < BW; x++) {
      int i = y * BW + x;
      float *o = out + 4 * i;
      if (zb[i] < -1e8f) {   // ground: shadow of the creature on z = 0
        V3 p0 = add(mul(R, ((x + 0.5f) / SS - OX) / PPM), mul(U, (OY - (y + 0.5f) / SS) / PPM));
        float t = -p0.z / Dv.z; V3 g = add(p0, mul(Dv, t));
        float lit = sm_lit(g, 0.02f);
        o[0] = 0.02f; o[1] = 0.03f; o[2] = 0.02f; o[3] = (1 - lit) * 0.5f;
        continue;
      }
      V3 n = nb[i], p = wb[i], alb = ab[i];
      int mat = db[i] ? 0 : mb[i];
      if (tb[i] && !db[i]) alb = team;
      float cav = 1;
      if (mat == 1 || mat == 5) {   // scales: cell borders dark, each scale domed and a little varied
        float cs = (mat == 5 ? 0.06f : 0.026f) * cellmul, f1, f2, rnd; V3 fp;
        cells(p, cs, &f1, &f2, &fp, &rnd);
        float edge = f2 - f1;
        cav = mixf(0.55f, 1.0f, smooth(0.0f, 0.16f, edge));
        alb = mul(alb, 0.9f + 0.2f * rnd);
        V3 g = mul(sub(p, fp), 1.0f / cs); g = sub(g, mul(n, dot(g, n)));
        n = nrm(add(n, mul(g, 0.55f)));
      }
      float kv = 0;   // screen-space curvature (edge wear on metal and bone)
      if (x > 2 && y > 2 && x < BW - 3 && y < BH - 3) {
        int j1 = i + 2, j2 = i + 2 * BW;
        if (zb[j1] > -1e8f && pb[j1] == pb[i]) kv += sqrtf(dot(sub(nb[j1], nb[i]), sub(nb[j1], nb[i])));
        if (zb[j2] > -1e8f && pb[j2] == pb[i]) kv += sqrtf(dot(sub(nb[j2], nb[i]), sub(nb[j2], nb[i])));
      }
      if (mood > 0 && mat != 4 && !db[i]) {
        float g1 = vnoise(mul(p, 2.6f)), g2 = vnoise(mul(p, 11.0f));
        alb = mul(alb, mixf(1.0f, 0.62f + 0.42f * g1 + 0.14f * (g2 - 0.5f), mood));
        if (mat == 6) alb = mul(alb, mixf(1.0f, 0.7f + 0.4f * vnoise(mul(p, 7.0f)), mood));
        if (mat == 2 && vnoise(mul(p, 38.0f)) > 0.78f) alb = mul(alb, 1.0f + 0.35f * mood);   // scratches
      }
      // screen-space ambient occlusion
      int occ = 0, cnt = 0;
      for (int s = 0; s < 16; s++) {
        float ang = s * 2.39996f, r = aor * (0.25f + 0.75f * (s + 0.5f) / 16);
        int sx = x + (int)(cosf(ang) * r), sy = y + (int)(sinf(ang) * r);
        if (sx < 0 || sy < 0 || sx >= BW || sy >= BH) continue;
        cnt++;
        float dz = zb[sy * BW + sx] - zb[i];
        if (dz > 0.03f && dz < 0.6f) occ++;
      }
      float ao = 1 - 0.75f * (cnt ? (float)occ / cnt : 0);
      float sh = sm_lit(add(p, mul(nb[i], 0.015f)), 0.03f);
      float ndl = dot(n, Ld);
      float dif = clampf((ndl + 0.25f) / 1.25f, 0, 1) * sh;
      float hemi = 0.5f + 0.5f * n.z;
      V3 amb = add(mul(v3(0.10f, 0.11f, 0.09f), 1 - hemi), mul(v3(0.24f, 0.27f, 0.27f), hemi));
      amb = mul(amb, 1.0f - 0.32f * mood);
      dif *= 1.0f + 0.18f * mood;
      V3 Hh = nrm(add(Ld, Dv));
      float gloss = mat == 2 ? 60 : (mat == 3 ? 6 : (mat == 6 ? 18 : 34)), ks = mat == 2 ? 0.55f : (mat == 3 ? 0.03f : (mat == 1 || mat == 5 ? 0.22f + 0.12f * mood : (mat == 6 ? 0.14f : 0.12f)));
      float spec = powf(fmaxf(0, dot(n, Hh)), gloss) * ks * sh * cav;
      float rim = powf(1 - fmaxf(0, dot(nb[i], Dv)), 3.0f) * 0.55f;
      V3 c;
      c.x = alb.x * (amb.x * ao + 1.05f * dif) * cav + spec + rim * 0.40f * ao;
      c.y = alb.y * (amb.y * ao + 1.05f * dif) * cav + spec + rim * 0.62f * ao;
      c.z = alb.z * (amb.z * ao + 1.00f * dif) * cav + spec * 0.85f + rim * 0.38f * ao;
      if (db[i] == 2) c = add(mul(alb, 1.15f), v3(0.08f, 0.1f, 0.02f));
      else if (mat == 4) {   // lit crystal / energy: glowing core seen through, dark glassy rim, hard highlight
        float inner = powf(fmaxf(0, dot(nb[i], Dv)), 1.6f);
        float hl = powf(fmaxf(0, dot(nb[i], Hh)), 60) * 1.1f;
        c = add(mul(alb, 0.18f + 1.05f * inner), v3(hl, hl, hl * 0.9f));
        c = add(c, mul(v3(0.4f, 0.9f, 0.3f), rim * 0.5f));
      }
      if (mat == 2) c = add(c, mul(alb, 0.15f * ao));
      if (mood > 0 && (mat == 2 || mat == 6) && !db[i]) {   // worn edges catch the light
        float w = clampf(kv * 1.6f - 0.15f, 0, 1) * mood * (mat == 2 ? 0.55f : 0.3f);
        c = add(c, mul(add(alb, v3(0.25f, 0.22f, 0.15f)), w));
      }
      if (mood > 0) { c.x += rim * 0.10f * mood * ao; c.y += rim * 0.2f * mood * ao; c.z += rim * 0.2f * mood * ao; }
      o[0] = c.x; o[1] = c.y; o[2] = c.z; o[3] = 1;
    }
  // depth outlines: silhouette (wide) and creases between separate pieces (thin)
  for (int y = 0; y < BH; y++)
    for (int x = 0; x < BW; x++) {
      int i = y * BW + x;
      if (zb[i] < -1e8f) continue;
      int sil = 0, cr = 0;
      for (int dy = -2; dy <= 2; dy++)
        for (int dx = -2; dx <= 2; dx++) {
          int sx = x + dx, sy = y + dy;
          if (sx < 0 || sy < 0 || sx >= BW || sy >= BH) { sil = 1; continue; }
          int j = sy * BW + sx;
          if (zb[j] < -1e8f) { if (dx * dx + dy * dy <= 5) sil = 1; continue; }
          if (abs(dx) <= 1 && abs(dy) <= 1 && zb[j] - zb[i] > 0.07f) cr = 1;
        }
      float *o = out + 4 * i;
      if (sil) { o[0] = 0.05f; o[1] = 0.06f; o[2] = 0.04f; }
      else if (cr) { o[0] *= 0.35f; o[1] *= 0.35f; o[2] *= 0.35f; }
    }
  // downsample + tone map
  unsigned char *img = malloc(W * H * 4);
  for (int y = 0; y < H; y++)
    for (int x = 0; x < W; x++) {
      float s[4] = {0, 0, 0, 0};
      for (int dy = 0; dy < SS; dy++)
        for (int dx = 0; dx < SS; dx++) {
          float *o = out + 4 * ((y * SS + dy) * BW + x * SS + dx);
          for (int k = 0; k < 3; k++) s[k] += o[k] * o[3];
          s[3] += o[3];
        }
      unsigned char *q = img + 4 * (y * W + x);
      float a = s[3] / (SS * SS);
      for (int k = 0; k < 3; k++) {
        float v = s[3] > 0 ? s[k] / s[3] : 0;
        v = 1 - expf(-v * 1.35f);
        q[k] = (unsigned char)clampf(powf(v, 0.92f) * 255 + 0.5f, 0, 255);
      }
      q[3] = (unsigned char)clampf(a * 255 + 0.5f, 0, 255);
    }
  FILE *fo = fopen(argv[2], "wb"); fwrite(img, 1, W * H * 4, fo); fclose(fo);
  fprintf(stderr, "vh2r faces=%d decals=%d\n", nf, nd);
  return 0;
}
