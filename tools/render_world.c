/*
 * COLOSSUS ZERO 3D — High-Speed 3D Overworld Renderer & BX3D MMC5 Tile Codec
 *
 * Renders the Colossus Zero "Ashen Crossroads" 3D overworld across:
 *   - 32 yaw angles (full 360° orbit, 11.25° steps)
 *   - 3 pitch/zoom presets (High Tactical 52°, Mid Heroic 35°, Low Dramatic 23°)
 *   = 96 panoramic 3D views (56x48 tiles = 448x384 px each)
 *
 * Outputs:
 *   gen/bg_chr.bin          256 KiB (16,384 unique 8x8 NES 2bpp BG tiles)
 *   gen/views_prg.bin       768 KiB (96 x 8 KiB PRG banks: NT + ExRAM + Depth)
 *   gen/world_tables.bin    8 KiB PRG bank (64x64 heightmap + 64x64 collision + proj tables)
 *   gen/previews/view_*.png Visual preview stills for inspection
 */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <math.h>

#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif

#define NUM_PITCH   3
#define NUM_YAW     32
#define NUM_VIEWS   (NUM_PITCH * NUM_YAW)
#define VIEW_WT     56
#define VIEW_HT     48
#define VIEW_W      (VIEW_WT * 8)   /* 448 */
#define VIEW_H      (VIEW_HT * 8)   /* 384 */
#define VIEW_TILES  (VIEW_WT * VIEW_HT) /* 2688 */
#define MAX_BG_TILES 16384

#define U0 224.0f
#define V0 206.0f

/* Camera pitch presets */
static const float PITCH_DEG[NUM_PITCH]   = { 50.0f, 35.0f, 23.0f };
static const float PITCH_SCALE[NUM_PITCH] = { 1.05f, 1.32f, 1.62f };

/* Authentic NES 2C02 NTSC RGB values for our 4 BG palettes */
typedef struct { uint8_t r, g, b; } RGB;

/*
 * BG0: $0F,$00,$10,$30  (Obsidian Ash, Stone Causeway, Ruined Pillars)
 * BG1: $0F,$07,$17,$27  (Dark Shadow, Rust Cliffs, Cracked Boulders, Sunlit Ochre)
 * BG2: $0F,$0C,$1C,$3C  (Deep Teal, Cyan Drop Pod, Repair Core, Aqueduct, Cryo Spires)
 * BG3: $0F,$05,$16,$27  (Obsidian, Crimson Titan Vault, Energy Barrier, Caldera Magma)
 */
static const RGB BG_PALS[4][4] = {
    { {  0,  0,  0}, { 88, 88, 92}, {158,158,164}, {238,238,242} },
    { {  0,  0,  0}, { 96, 48, 12}, {168, 92, 24}, {238,168, 56} },
    { {  0,  0,  0}, {  8, 72,108}, { 20,148,176}, {168,242,248} },
    { {  0,  0,  0}, {116, 12, 36}, {204, 44, 24}, {238,168, 56} },
};

/* 4x4 Bayer ordered dithering matrix normalized to [-0.5, +0.5] */
static const float BAYER4[4][4] = {
    { -0.46875f,  0.03125f, -0.34375f,  0.15625f },
    {  0.28125f, -0.21875f,  0.40625f, -0.09375f },
    { -0.28125f,  0.21875f, -0.40625f,  0.09375f },
    {  0.46875f, -0.03125f,  0.34375f, -0.15625f },
};

/* =========================================================================
 * 3D WORLD GEOMETRY: COLOSSUS ZERO — ASHEN CROSSROADS & SURROUNDING WASTES
 * ========================================================================= */

typedef struct {
    float x, y, z;
} Vec3;

typedef struct {
    Vec3 v0, v1, v2;
    Vec3 n;
    float r, g, b;       /* base material linear/sRGB color [0..255] */
    float emissive;      /* 0..1 self-illumination */
    uint8_t pal_hint;    /* preferred palette (0..3) or 255 = auto */
} Tri;

static Tri *g_tris = NULL;
static int g_ntris = 0;
static int g_captris = 0;

static void add_tri(Vec3 a, Vec3 b, Vec3 c, float r, float g, float bl, float emissive, uint8_t hint) {
    if (g_ntris >= g_captris) {
        g_captris = g_captris ? g_captris * 2 : 65536;
        g_tris = (Tri *)realloc(g_tris, (size_t)g_captris * sizeof(Tri));
    }
    Vec3 e1 = { b.x - a.x, b.y - a.y, b.z - a.z };
    Vec3 e2 = { c.x - a.x, c.y - a.y, c.z - a.z };
    Vec3 n  = {
        e1.y * e2.z - e1.z * e2.y,
        e1.z * e2.x - e1.x * e2.z,
        e1.x * e2.y - e1.y * e2.x
    };
    float len = sqrtf(n.x*n.x + n.y*n.y + n.z*n.z);
    if (len < 1e-5f) return;
    n.x /= len; n.y /= len; n.z /= len;
    Tri t = { a, b, c, n, r, g, bl, emissive, hint };
    g_tris[g_ntris++] = t;
}

static void add_quad(Vec3 a, Vec3 b, Vec3 c, Vec3 d, float r, float g, float bl, float em, uint8_t hint) {
    add_tri(a, b, c, r, g, bl, em, hint);
    add_tri(a, c, d, r, g, bl, em, hint);
}

static void add_box(float x0, float y0, float z0, float x1, float y1, float z1,
                    float r, float g, float bl, float em, uint8_t hint) {
    Vec3 p000 = {x0,y0,z0}, p100 = {x1,y0,z0}, p110 = {x1,y1,z0}, p010 = {x0,y1,z0};
    Vec3 p001 = {x0,y0,z1}, p101 = {x1,y0,z1}, p111 = {x1,y1,z1}, p011 = {x0,y1,z1};
    /* Outward CCW normals (+Z, +Y, -Y, +X, -X) */
    /* Top (+Z)   */ add_quad(p001, p101, p111, p011, r, g, bl, em, hint);
    /* South (+Y) */ add_quad(p010, p011, p111, p110, r, g, bl, em, hint);
    /* North (-Y) */ add_quad(p100, p101, p001, p000, r, g, bl, em, hint);
    /* East (+X)  */ add_quad(p110, p111, p101, p100, r, g, bl, em, hint);
    /* West (-X)  */ add_quad(p000, p001, p011, p010, r, g, bl, em, hint);
}

static void add_prism(float cx, float cy, float z0, float z1, float rad0, float rad1, int sides,
                      float r, float g, float bl, float em, uint8_t hint, float rot0) {
    for (int i = 0; i < sides; i++) {
        float a0 = rot0 + (float)i * 2.0f * (float)M_PI / sides;
        float a1 = rot0 + (float)(i + 1) * 2.0f * (float)M_PI / sides;
        Vec3 b0 = { cx + cosf(a0)*rad0, cy + sinf(a0)*rad0, z0 };
        Vec3 b1 = { cx + cosf(a1)*rad0, cy + sinf(a1)*rad0, z0 };
        Vec3 t0 = { cx + cosf(a0)*rad1, cy + sinf(a0)*rad1, z1 };
        Vec3 t1 = { cx + cosf(a1)*rad1, cy + sinf(a1)*rad1, z1 };
        add_quad(b0, b1, t1, t0, r, g, bl, em, hint);
        if (rad1 > 0.05f) {
            Vec3 tc = { cx, cy, z1 };
            add_tri(tc, t0, t1, r, g, bl, em, hint);
        }
    }
}

static void add_dome(float cx, float cy, float z0, float rad, float h, int segs, int rings,
                     float r, float g, float bl, float em, uint8_t hint) {
    for (int j = 0; j < rings; j++) {
        float p0 = (float)j * (float)M_PI * 0.5f / rings;
        float p1 = (float)(j + 1) * (float)M_PI * 0.5f / rings;
        float r0 = cosf(p0) * rad, z_0 = z0 + sinf(p0) * h;
        float r1 = cosf(p1) * rad, z_1 = z0 + sinf(p1) * h;
        for (int i = 0; i < segs; i++) {
            float a0 = (float)i * 2.0f * (float)M_PI / segs;
            float a1 = (float)(i + 1) * 2.0f * (float)M_PI / segs;
            Vec3 q00 = { cx + cosf(a0)*r0, cy + sinf(a0)*r0, z_0 };
            Vec3 q10 = { cx + cosf(a1)*r0, cy + sinf(a1)*r0, z_0 };
            Vec3 q11 = { cx + cosf(a1)*r1, cy + sinf(a1)*r1, z_1 };
            Vec3 q01 = { cx + cosf(a0)*r1, cy + sinf(a0)*r1, z_1 };
            if (j < rings - 1) add_quad(q00, q10, q11, q01, r, g, bl, em, hint);
            else {
                Vec3 apex = { cx, cy, z0 + h };
                add_tri(q00, q10, apex, r, g, bl, em, hint);
            }
        }
    }
}

/* =========================================================================
 * CONTINUOUS HEIGHTMAP & COLLISION GENERATOR (64x64 grid over [0..255])
 * Collision codes:
 *   0 = open walkable
 *   1 = solid obstacle (cliff, boulder, pillar, drop pod, water/lava, barrier)
 *   2 = pilot-only canyon fissure (blocks Mech, walkable by Pilot Kael!)
 *   3 = cyan repair pad (heals Mech & Pilot)
 *   4 = crimson titan vault threshold (triggers Vault Resonance!)
 *   5 = pilot shrine crystal (south overlook HP upgrade!)
 * ========================================================================= */

static float   g_hmap[65][65];
static uint8_t g_col[64][64];
static uint8_t g_mat[64][64]; /* 0=ash, 1=road, 2=cliff, 3=magma, 4=water, 5=fissure, 6=ledge */

typedef struct { float x, y, r, h; int type; } Prop;
/* type: 0=pillar, 1=boulder, 2=cryo_spire */
static const Prop PROPS[] = {
    /* 6 Fluted Ruined Stone Pillars (tall -> strong 3D occlusion!) */
    {  70.0f,  92.0f, 6.5f, 26.0f, 0 },
    { 186.0f, 164.0f, 6.5f, 24.0f, 0 },
    {  74.0f, 168.0f, 6.5f, 22.0f, 0 },
    { 162.0f,  66.0f, 6.0f, 25.0f, 0 },
    {  96.0f,  66.0f, 6.0f, 23.0f, 0 },
    { 164.0f, 198.0f, 6.0f, 20.0f, 0 },
    /* 6 Faceted Rust Boulders */
    {  54.0f, 108.0f, 8.5f, 12.0f, 1 },
    { 204.0f, 110.0f, 8.5f, 13.0f, 1 },
    {  92.0f, 178.0f, 8.0f, 11.0f, 1 },
    { 166.0f, 174.0f, 8.0f, 12.0f, 1 },
    { 204.0f, 150.0f, 7.5f, 10.5f, 1 },
    {  56.0f, 152.0f, 7.5f, 10.5f, 1 },
    /* 4 Cryo-Spire Crystals (SE ridge landmark) */
    { 202.0f, 194.0f, 6.0f, 26.0f, 2 },
    { 216.0f, 184.0f, 5.0f, 20.0f, 2 },
    { 194.0f, 212.0f, 5.5f, 18.0f, 2 },
    { 214.0f, 208.0f, 6.5f, 30.0f, 2 },
};
static const int NUM_PROPS = sizeof(PROPS) / sizeof(PROPS[0]);

static float smoothstep(float e0, float e1, float x) {
    float t = (x - e0) / (e1 - e0);
    if (t < 0.0f) t = 0.0f;
    if (t > 1.0f) t = 1.0f;
    return t * t * (3.0f - 2.0f * t);
}

static float terrain_height(float x, float y, uint8_t *out_mat) {
    /* Base rolling ash hills */
    float h = 8.0f
        + 2.8f * sinf(x * 0.055f) * cosf(y * 0.055f)
        + 1.6f * sinf((x + y) * 0.042f);
    uint8_t mat = 0;

    /* Ancient Stone Crossroads (NS + EW raised causeway at z=10) */
    int on_ns = (x >= 108.0f && x <= 148.0f && y >= 24.0f && y <= 232.0f);
    int on_ew = (y >= 108.0f && y <= 148.0f && x >= 24.0f && x <= 232.0f);
    if (on_ns || on_ew) {
        h = 10.5f;
        mat = 1;
    }

    /* Jumpable stepped stone ledges at the 4 inner corners near crossroads! */
    if ((x >= 84.0f && x <= 104.0f && y >= 84.0f && y <= 104.0f) ||
        (x >= 152.0f && x <= 172.0f && y >= 152.0f && y <= 172.0f)) {
        h = 16.5f;
        mat = 6;
    }

    /* South Causeway: Pilot-Only Canyon Fissure (y in 182..196, x in 108..148) */
    if (x >= 108.0f && x <= 148.0f && y >= 182.0f && y <= 196.0f) {
        /* Narrow stepping stones in center (x in 122..134) at z=7, chasm sides at z=1 */
        if (x >= 121.0f && x <= 135.0f) h = 8.0f;
        else h = 1.0f;
        mat = 5;
    }

    /* Northeast Crimson Titan Vault Terrace (x in 168..214, y in 46..92) */
    if (x >= 166.0f && x <= 216.0f && y >= 48.0f && y <= 94.0f) {
        h = 13.5f;
        mat = 1;
    }

    /* Northwest Obsidian Caldera Lava Basin (centered at 52, 52) */
    float d_nw = hypotf(x - 52.0f, y - 52.0f);
    if (d_nw < 36.0f) {
        float t = 1.0f - smoothstep(18.0f, 36.0f, d_nw);
        h = h * (1.0f - t) + 3.0f * t;
        if (d_nw < 28.0f) mat = 3;
    }

    /* Southwest Drowned Aqueduct Water Basin (centered at 50, 206) */
    float d_sw = hypotf(x - 50.0f, y - 206.0f);
    if (d_sw < 36.0f) {
        float t = 1.0f - smoothstep(18.0f, 36.0f, d_sw);
        h = h * (1.0f - t) + 3.0f * t;
        if (d_sw < 28.0f) mat = 4;
    }

    /* Outer Stepped Rust Canyon Mesa Cliffs framing the 4 cardinal passes */
    float edge_x = fminf(x, 256.0f - x);
    float edge_y = fminf(y, 256.0f - y);
    float edge = fminf(edge_x, edge_y);

    /* Keep 4 wide canyon passes open on N, S, E, W */
    int in_pass = ((x >= 104.0f && x <= 152.0f) && (y < 36.0f || y > 220.0f)) ||
                  ((y >= 104.0f && y <= 152.0f) && (x < 36.0f || x > 220.0f));
    if (!in_pass && edge < 30.0f) {
        /* Skip lava & water basins so they stay open and visible */
        if (d_nw >= 30.0f && d_sw >= 30.0f) {
            float t = 1.0f - smoothstep(10.0f, 30.0f, edge);
            float mesa = 26.0f + 6.0f * sinf(x * 0.09f) * cosf(y * 0.08f);
            float h_cliff = h * (1.0f - t) + mesa * t;
            if (h_cliff > h + 3.0f) {
                h = h_cliff;
                mat = 2;
            }
        }
    }
    /* Hard outer canyon rim only away from water/lava pools */
    if (edge < 10.0f && !in_pass && d_nw >= 26.0f && d_sw >= 26.0f) {
        float t = 1.0f - smoothstep(2.0f, 10.0f, edge);
        h = fmaxf(h, 22.0f * t + 10.0f);
        mat = 2;
    }

    if (out_mat) *out_mat = mat;
    return h;
}

static void build_world_scene(void) {
    /* 1. Sample 65x65 heightfield & 64x64 collision map */
    for (int gy = 0; gy <= 64; gy++) {
        for (int gx = 0; gx <= 64; gx++) {
            float wx = gx * 4.0f;
            float wy = gy * 4.0f;
            uint8_t m = 0;
            g_hmap[gy][gx] = terrain_height(wx, wy, &m);
            if (gx < 64 && gy < 64) {
                g_mat[gy][gx] = m;
            }
        }
    }

    /* Compute collision codes per 4x4 world cell */
    for (int gy = 0; gy < 64; gy++) {
        for (int gx = 0; gx < 64; gx++) {
            float cx = gx * 4.0f + 2.0f;
            float cy = gy * 4.0f + 2.0f;
            uint8_t m = g_mat[gy][gx];
            uint8_t col = 0;

            /* Outer border & high mesa cliffs */
            if (cx < 20.0f || cx > 236.0f || cy < 20.0f || cy > 236.0f) col = 1;
            else if (m == 2 && g_hmap[gy][gx] > 18.0f) col = 1;
            else if (m == 3 || m == 4) col = 1; /* Lava / Aqueduct water */
            else if (m == 5) col = 2;           /* Pilot-only fissure */

            /* Northern Monolith Energy Barrier (y < 36, x in 108..148) */
            if (cy < 36.0f && cx >= 106.0f && cx <= 150.0f) col = 1;

            /* Drop Pod (84, 128, r=10) */
            if (hypotf(cx - 84.0f, cy - 128.0f) < 10.5f) col = 1;

            /* Repair Pad (172, 128, r=10) -> walkable healing pad! */
            if (hypotf(cx - 172.0f, cy - 128.0f) < 11.0f) col = 3;

            /* Crimson Titan Vault Building (center 192, 66) */
            if (cx >= 178.0f && cx <= 206.0f && cy >= 52.0f && cy <= 70.0f) col = 1;
            /* Vault Blast Lock Threshold directly in front (184..200, 70..80) */
            if (cx >= 184.0f && cx <= 200.0f && cy > 70.0f && cy <= 82.0f) col = 4;

            /* Pilot Shrine Pedestal at South Overlook (128, 216) */
            if (hypotf(cx - 128.0f, cy - 216.0f) < 9.5f) col = 5;

            /* Props (Pillars, Boulders, Cryo Spires) */
            for (int p = 0; p < NUM_PROPS; p++) {
                if (hypotf(cx - PROPS[p].x, cy - PROPS[p].y) < PROPS[p].r + 1.5f) {
                    col = 1;
                }
            }
            g_col[gy][gx] = col;
        }
    }

    /* 2. Emit Terrain Heightfield Triangles (64x64 grid = 8,192 triangles) */
    for (int gy = 0; gy < 64; gy++) {
        for (int gx = 0; gx < 64; gx++) {
            float x0 = gx * 4.0f, x1 = x0 + 4.0f;
            float y0 = gy * 4.0f, y1 = y0 + 4.0f;
            Vec3 p00 = { x0, y0, g_hmap[gy][gx] };
            Vec3 p10 = { x1, y0, g_hmap[gy][gx+1] };
            Vec3 p11 = { x1, y1, g_hmap[gy+1][gx+1] };
            Vec3 p01 = { x0, y1, g_hmap[gy+1][gx] };

            uint8_t m = g_mat[gy][gx];
            /* Subtle checkerboard modulation (BX3D-style spatial readability!) */
            int chk = ((gx >> 1) + (gy >> 1)) & 1;
            int slab = ((gx & 1) == 0 || (gy & 1) == 0) ? 1 : 0;
            float r = 130, g = 130, b = 136, em = 0.0f;
            uint8_t hint = 0;

            if (m == 0) {
                /* Ashen wastes: moody volcanic slate checkerboard for rich contrast */
                float v = chk ? 104.0f : 68.0f;
                r = v; g = v; b = v + 6.0f;
                hint = 0;
            } else if (m == 1) {
                /* Ancient carved stone crossroads: crisp medium-light slabs */
                float v = chk ? 176.0f : 142.0f;
                if (slab) v *= 0.90f;
                r = v; g = v; b = v + 4.0f;
                hint = 0;
            } else if (m == 2) {
                /* Rust canyon mesa cliffs: rich sunlit ochre/rust terraces */
                float v = chk ? 1.00f : 0.78f;
                r = 212.0f * v; g = 118.0f * v; b = 34.0f * v;
                hint = 1;
            } else if (m == 3) {
                /* Obsidian Caldera Magma: vivid glowing crimson-molten lava (BG3!) */
                float wave = sinf((gx + gy) * 1.1f);
                if (wave > 0.45f) {
                    r = 238.0f; g = 148.0f; b = 42.0f;
                } else {
                    r = 205.0f; g = 34.0f; b = 22.0f;
                }
                em = 0.88f;
                hint = 3;
            } else if (m == 4) {
                /* Drowned Aqueduct Water */
                float wave = 0.78f + 0.22f * sinf((gx * 1.1f - gy * 0.7f));
                r = 28.0f * wave; g = 168.0f * wave; b = 212.0f * wave;
                em = 0.40f;
                hint = 2;
            } else if (m == 5) {
                /* Pilot-Only Canyon Fissure */
                if (x0 >= 120.0f && x1 <= 136.0f) {
                    r = 196.0f; g = 122.0f; b = 42.0f; hint = 1;
                } else {
                    r = 44.0f; g = 16.0f; b = 8.0f; hint = 1;
                }
            } else if (m == 6) {
                /* Raised jumpable stone terrace ledges */
                float v = chk ? 216.0f : 182.0f;
                r = v; g = v; b = v + 6.0f;
                hint = 0;
            }

            /* Add steep cliff side tinting automatically */
            float max_h = fmaxf(fmaxf(p00.z, p10.z), fmaxf(p11.z, p01.z));
            float min_h = fminf(fminf(p00.z, p10.z), fminf(p11.z, p01.z));
            if (m == 0 && (max_h - min_h) > 3.2f) {
                r = 180.0f; g = 98.0f; b = 28.0f; hint = 1;
            }

            /* Outward +Z normals for heightfield terrain! */
            add_tri(p00, p11, p01, r, g, b, em, hint);
            add_tri(p00, p10, p11, r, g, b, em, hint);
        }
    }

    /* 2b. Outer Abyssal Cliff Skirts (gives thick floating island silhouette!) */
    for (int i = 0; i < 64; i++) {
        float c0 = i * 4.0f, c1 = c0 + 4.0f, zb = -16.0f;
        /* South skirt (y=256, +Y) */
        add_quad((Vec3){c0,256,zb}, (Vec3){c0,256,g_hmap[64][i]}, (Vec3){c1,256,g_hmap[64][i+1]}, (Vec3){c1,256,zb}, 115, 58, 16, 0, 1);
        /* North skirt (y=0, -Y) */
        add_quad((Vec3){c1,0,zb}, (Vec3){c1,0,g_hmap[0][i+1]}, (Vec3){c0,0,g_hmap[0][i]}, (Vec3){c0,0,zb}, 115, 58, 16, 0, 1);
        /* East skirt (x=256, +X) */
        add_quad((Vec3){256,c1,zb}, (Vec3){256,c1,g_hmap[i+1][64]}, (Vec3){256,c0,g_hmap[i][64]}, (Vec3){256,c0,zb}, 115, 58, 16, 0, 1);
        /* West skirt (x=0, -X) */
        add_quad((Vec3){0,c0,zb}, (Vec3){0,c0,g_hmap[i][0]}, (Vec3){0,c1,g_hmap[i+1][0]}, (Vec3){0,c1,zb}, 115, 58, 16, 0, 1);
    }

    /* 3. CYAN DROP POD (West Crossroads: 84, 128) */
    {
        float cx = 84.0f, cy = 128.0f, z0 = 9.0f;
        /* Scorched circular landing pad base */
        add_prism(cx, cy, z0, z0 + 2.0f, 11.5f, 10.5f, 10, 125, 125, 130, 0.0f, 0, 0.0f);
        /* 4 angled landing struts */
        for (int i = 0; i < 4; i++) {
            float a = (float)i * (float)M_PI * 0.5f + 0.785f;
            float sx = cx + cosf(a) * 8.0f, sy = cy + sinf(a) * 8.0f;
            add_box(sx - 1.8f, sy - 1.8f, z0 + 1.0f, sx + 1.8f, sy + 1.8f, z0 + 7.5f,
                    110, 115, 125, 0.0f, 0);
        }
        /* Main metallic cyan hull cylinder */
        add_prism(cx, cy, z0 + 2.5f, z0 + 12.0f, 8.2f, 7.6f, 12, 32, 168, 198, 0.15f, 2, 0.0f);
        /* Bright glowing dome top */
        add_dome(cx, cy, z0 + 12.0f, 7.6f, 7.5f, 12, 5, 155, 236, 245, 0.45f, 2);
        /* Glowing cyan rim band */
        add_prism(cx, cy, z0 + 10.2f, z0 + 12.5f, 8.6f, 8.6f, 12, 175, 245, 250, 0.65f, 2, 0.0f);
    }

    /* 4. CYAN REPAIR PAD (East Crossroads: 172, 128) */
    {
        float cx = 172.0f, cy = 128.0f, z0 = 9.5f;
        /* Outer octagonal armored base */
        add_prism(cx, cy, z0, z0 + 2.2f, 12.0f, 10.8f, 8, 155, 158, 165, 0.0f, 0, 0.39f);
        /* Glowing cyan energy floor ring */
        add_prism(cx, cy, z0 + 2.0f, z0 + 3.0f, 9.2f, 9.2f, 8, 42, 196, 224, 0.55f, 2, 0.39f);
        /* Bright inner healing core pad */
        add_prism(cx, cy, z0 + 2.8f, z0 + 3.5f, 5.2f, 5.2f, 8, 175, 246, 252, 0.85f, 2, 0.39f);
        /* 4 low corner energy pylons */
        for (int i = 0; i < 4; i++) {
            float a = (float)i * (float)M_PI * 0.5f + 0.785f;
            float px = cx + cosf(a) * 9.5f, py = cy + sinf(a) * 9.5f;
            add_box(px - 1.4f, py - 1.4f, z0 + 1.5f, px + 1.4f, py + 1.4f, z0 + 7.0f,
                    28, 158, 188, 0.35f, 2);
            add_box(px - 1.1f, py - 1.1f, z0 + 7.0f, px + 1.1f, py + 1.1f, z0 + 9.0f,
                    185, 248, 252, 0.85f, 2);
        }
    }

    /* 5. CRIMSON TITAN VAULT BLAST LOCK (Northeast Terrace: 192, 64) */
    {
        float cx = 192.0f, cy = 62.0f, z0 = 13.0f;
        /* Stepped obsidian monument dais */
        add_box(cx - 17, cy - 11, z0, cx + 17, cy + 16, z0 + 2.5f, 120, 120, 126, 0.0f, 0);
        /* Twin dark crimson-iron monolith gate towers */
        add_box(cx - 15, cy - 9, z0 + 2.5f, cx - 5, cy + 5, z0 + 26.0f, 138, 24, 34, 0.05f, 3);
        add_box(cx + 5,  cy - 9, z0 + 2.5f, cx + 15, cy + 5, z0 + 26.0f, 138, 24, 34, 0.05f, 3);
        /* Arch lintel & stepped crown */
        add_box(cx - 16, cy - 10, z0 + 24.0f, cx + 16, cy + 6, z0 + 30.0f, 188, 42, 26, 0.15f, 3);
        add_box(cx - 10, cy - 8,  z0 + 30.0f, cx + 10, cy + 4, z0 + 35.0f, 236, 158, 52, 0.35f, 3);
        /* Glowing Crimson-Gold Blast Lock Core recessed inside the arch */
        add_box(cx - 5.5f, cy - 5.0f, z0 + 3.0f, cx + 5.5f, cy + 2.5f, z0 + 23.5f, 212, 48, 24, 0.55f, 3);
        /* Center diamond seal emblem */
        add_prism(cx, cy + 3.0f, z0 + 10.0f, z0 + 18.0f, 4.2f, 4.2f, 4, 244, 178, 58, 0.90f, 3, 0.785f);
        /* Glowing threshold runes directly in front (y=70..79) */
        add_box(cx - 8, cy + 8, z0 + 2.3f, cx + 8, cy + 15, z0 + 3.1f, 232, 92, 32, 0.70f, 3);
    }

    /* 6. NORTH PASS MONOLITH ENERGY BARRIER (128, 30) */
    {
        float y = 28.0f, z0 = 10.0f;
        /* Left & right armored iron barrier pylons */
        add_box(104.0f, y - 4, z0, 112.0f, y + 4, z0 + 24.0f, 132, 132, 138, 0.0f, 0);
        add_box(144.0f, y - 4, z0, 152.0f, y + 4, z0 + 24.0f, 132, 132, 138, 0.0f, 0);
        add_box(105.0f, y - 3, z0 + 24.0f, 111.0f, y + 3, z0 + 28.0f, 238, 165, 52, 0.75f, 3);
        add_box(145.0f, y - 3, z0 + 24.0f, 151.0f, y + 3, z0 + 28.0f, 238, 165, 52, 0.75f, 3);
        /* Three crackling horizontal crimson energy beams */
        for (int b = 0; b < 3; b++) {
            float zb = z0 + 6.0f + b * 6.5f;
            add_box(111.5f, y - 1.2f, zb, 144.5f, y + 1.2f, zb + 2.2f, 238, 76, 36, 0.90f, 3);
        }
    }

    /* 7. SOUTH OVERLOOK PILOT SHRINE CRYSTAL (128, 216) */
    {
        float cx = 128.0f, cy = 216.0f, z0 = 10.5f;
        add_prism(cx, cy, z0, z0 + 4.0f, 8.5f, 6.5f, 6, 170, 172, 178, 0.0f, 0, 0.0f);
        /* Floating/pedestal cyan HP Core Crystal! */
        add_prism(cx, cy, z0 + 4.5f, z0 + 11.5f, 3.8f, 5.2f, 6, 36, 176, 206, 0.55f, 2, 0.52f);
        add_prism(cx, cy, z0 + 11.5f, z0 + 18.5f, 5.2f, 0.1f, 6, 175, 246, 252, 0.85f, 2, 0.52f);
    }

    /* 8. RUINED PILLARS, CRACKED BOULDERS & CRYO SPIRES */
    for (int i = 0; i < NUM_PROPS; i++) {
        float px = PROPS[i].x, py = PROPS[i].y, r = PROPS[i].r, h = PROPS[i].h;
        float z0 = terrain_height(px, py, NULL) - 1.0f;
        if (PROPS[i].type == 0) {
            /* Fluted Ruined Stone Pillar (base + shaft + capital) */
            add_box(px - r, py - r, z0, px + r, py + r, z0 + 3.5f, 165, 165, 170, 0.0f, 0);
            add_prism(px, py, z0 + 3.5f, z0 + h - 3.0f, r * 0.78f, r * 0.72f, 8, 208, 208, 214, 0.0f, 0, 0.39f);
            add_box(px - r * 0.92f, py - r * 0.92f, z0 + h - 3.0f,
                    px + r * 0.92f, py + r * 0.92f, z0 + h, 232, 232, 238, 0.0f, 0);
        } else if (PROPS[i].type == 1) {
            /* Faceted Cracked Rust Boulder (2-tier rocky polyhedron) */
            add_prism(px, py, z0, z0 + h * 0.62f, r, r * 0.82f, 7, 178, 96, 26, 0.0f, 1, (float)i * 0.7f);
            add_prism(px, py, z0 + h * 0.62f, z0 + h, r * 0.82f, r * 0.25f, 7, 224, 148, 46, 0.0f, 1, (float)i * 0.7f + 0.3f);
        } else {
            /* Glowing Cryo-Spire Crystal */
            add_prism(px, py, z0, z0 + h * 0.55f, r * 0.9f, r * 0.65f, 6, 24, 148, 178, 0.35f, 2, (float)i);
            add_prism(px, py, z0 + h * 0.55f, z0 + h, r * 0.65f, 0.1f, 6, 168, 242, 248, 0.75f, 2, (float)i);
        }
    }

    /* 9. Distant Silhouette Monolith Spires on the Rim (adds epic horizon framing!) */
    add_prism( 28.0f, 160.0f, 20.0f, 44.0f, 7.0f, 3.0f, 6, 155, 82, 24, 0.0f, 1, 0.2f);
    add_prism(228.0f,  58.0f, 22.0f, 48.0f, 8.0f, 3.5f, 6, 168, 92, 26, 0.0f, 1, 0.5f);
    add_prism( 84.0f,  20.0f, 22.0f, 46.0f, 7.5f, 2.5f, 6, 175, 45, 28, 0.12f, 3, 0.0f);

    printf("Built 3D Colossus Zero Overworld: %d triangles\n", g_ntris);
}

/* =========================================================================
 * SHADOW MAP + ORTHOGRAPHIC Z-BUFFERED SOFTWARE RASTERIZER
 * ========================================================================= */

#define SMAP_RES 256
static float g_smap[SMAP_RES * SMAP_RES];
static Vec3  g_sun_dir;  /* unit vector TOWARD sun */
static Vec3  g_sun_u, g_sun_v;

static void build_shadow_map(void) {
    /* Dramatic warm key light from West-Southwest elevation 48° */
    g_sun_dir.x = -0.52f;
    g_sun_dir.y =  0.42f;
    g_sun_dir.z =  0.743f;
    float sl = sqrtf(g_sun_dir.x*g_sun_dir.x + g_sun_dir.y*g_sun_dir.y + g_sun_dir.z*g_sun_dir.z);
    g_sun_dir.x /= sl; g_sun_dir.y /= sl; g_sun_dir.z /= sl;

    /* Orthonormal basis for shadow projection */
    Vec3 up = {0, 0, 1};
    g_sun_u.x = up.y * g_sun_dir.z - up.z * g_sun_dir.y;
    g_sun_u.y = up.z * g_sun_dir.x - up.x * g_sun_dir.z;
    g_sun_u.z = up.x * g_sun_dir.y - up.y * g_sun_dir.x;
    float ul = sqrtf(g_sun_u.x*g_sun_u.x + g_sun_u.y*g_sun_u.y + g_sun_u.z*g_sun_u.z);
    g_sun_u.x /= ul; g_sun_u.y /= ul; g_sun_u.z /= ul;

    g_sun_v.x = g_sun_dir.y * g_sun_u.z - g_sun_dir.z * g_sun_u.y;
    g_sun_v.y = g_sun_dir.z * g_sun_u.x - g_sun_dir.x * g_sun_u.z;
    g_sun_v.z = g_sun_dir.x * g_sun_u.y - g_sun_dir.y * g_sun_u.x;

    for (int i = 0; i < SMAP_RES * SMAP_RES; i++) g_smap[i] = -1e9f;

    /* Rasterize all triangles into shadow depth map */
    for (int t = 0; t < g_ntris; t++) {
        const Tri *tr = &g_tris[t];
        float sx[3], sy[3], sz[3];
        Vec3 vs[3] = { tr->v0, tr->v1, tr->v2 };
        for (int k = 0; k < 3; k++) {
            float dx = vs[k].x - 128.0f, dy = vs[k].y - 128.0f, dz = vs[k].z - 12.0f;
            sx[k] = (dx*g_sun_u.x + dy*g_sun_u.y + dz*g_sun_u.z) * 0.65f + SMAP_RES * 0.5f;
            sy[k] = (dx*g_sun_v.x + dy*g_sun_v.y + dz*g_sun_v.z) * 0.65f + SMAP_RES * 0.5f;
            sz[k] =  dx*g_sun_dir.x + dy*g_sun_dir.y + dz*g_sun_dir.z;
        }
        int x0 = (int)floorf(fminf(sx[0], fminf(sx[1], sx[2])));
        int x1 = (int)ceilf (fmaxf(sx[0], fmaxf(sx[1], sx[2])));
        int y0 = (int)floorf(fminf(sy[0], fminf(sy[1], sy[2])));
        int y1 = (int)ceilf (fmaxf(sy[0], fmaxf(sy[1], sy[2])));
        if (x0 < 0) x0 = 0;
        if (y0 < 0) y0 = 0;
        if (x1 >= SMAP_RES) x1 = SMAP_RES - 1;
        if (y1 >= SMAP_RES) y1 = SMAP_RES - 1;

        float denom = (sy[1]-sy[2])*(sx[0]-sx[2]) + (sx[2]-sx[1])*(sy[0]-sy[2]);
        if (fabsf(denom) < 1e-4f) continue;
        float inv_d = 1.0f / denom;
        for (int py = y0; py <= y1; py++) {
            for (int px = x0; px <= x1; px++) {
                float fx = px + 0.5f, fy = py + 0.5f;
                float w0 = ((sy[1]-sy[2])*(fx-sx[2]) + (sx[2]-sx[1])*(fy-sy[2])) * inv_d;
                float w1 = ((sy[2]-sy[0])*(fx-sx[2]) + (sx[0]-sx[2])*(fy-sy[2])) * inv_d;
                float w2 = 1.0f - w0 - w1;
                if (w0 >= -1e-4f && w1 >= -1e-4f && w2 >= -1e-4f) {
                    float z = w0*sz[0] + w1*sz[1] + w2*sz[2];
                    int idx = py * SMAP_RES + px;
                    if (z > g_smap[idx]) g_smap[idx] = z;
                }
            }
        }
    }
}

static inline float sample_shadow(float wx, float wy, float wz) {
    float dx = wx - 128.0f, dy = wy - 128.0f, dz = wz - 12.0f;
    float u = (dx*g_sun_u.x + dy*g_sun_u.y + dz*g_sun_u.z) * 0.65f + SMAP_RES * 0.5f;
    float v = (dx*g_sun_v.x + dy*g_sun_v.y + dz*g_sun_v.z) * 0.65f + SMAP_RES * 0.5f;
    float z =  dx*g_sun_dir.x + dy*g_sun_dir.y + dz*g_sun_dir.z;
    int iu = (int)u, iv = (int)v;
    if (iu < 1 || iu >= SMAP_RES - 1 || iv < 1 || iv >= SMAP_RES - 1) return 1.0f;
    /* 2x2 PCF soft shadow */
    float lit = 0.0f;
    for (int oy = 0; oy <= 1; oy++) {
        for (int ox = 0; ox <= 1; ox++) {
            float sz = g_smap[(iv + oy) * SMAP_RES + (iu + ox)];
            if (z + 2.4f >= sz) lit += 0.25f;
        }
    }
    return lit;
}

static uint8_t g_fb_rgb[VIEW_W * VIEW_H * 3];
static uint8_t g_fb_hint[VIEW_W * VIEW_H];
static float   g_fb_z[VIEW_W * VIEW_H];

static void render_view(int pitch_idx, int yaw_idx) {
    float theta = (float)yaw_idx * (2.0f * (float)M_PI / (float)NUM_YAW);
    float ct = cosf(theta), st = sinf(theta);
    float elev = PITCH_DEG[pitch_idx] * (float)M_PI / 180.0f;
    float se = sinf(elev), ce = cosf(elev);
    float sc = PITCH_SCALE[pitch_idx];

    /* Clear framebuffer to atmospheric deep-space / volcanic twilight void */
    for (int py = 0; py < VIEW_H; py++) {
        /* Subtle dark horizon gradient at top of canvas */
        float sky_t = (py < 96) ? (float)(96 - py) / 96.0f : 0.0f;
        uint8_t sr = (uint8_t)(sky_t * 24.0f);
        uint8_t sg = (uint8_t)(sky_t * 14.0f);
        uint8_t sb = (uint8_t)(sky_t * 28.0f);
        for (int px = 0; px < VIEW_W; px++) {
            int idx = py * VIEW_W + px;
            g_fb_rgb[idx*3 + 0] = sr;
            g_fb_rgb[idx*3 + 1] = sg;
            g_fb_rgb[idx*3 + 2] = sb;
            g_fb_hint[idx] = 255;
            g_fb_z[idx] = -1e9f;
        }
    }

    for (int t = 0; t < g_ntris; t++) {
        const Tri *tr = &g_tris[t];
        float sx[3], sy[3], sz[3];
        Vec3 vs[3] = { tr->v0, tr->v1, tr->v2 };
        for (int k = 0; k < 3; k++) {
            float dx = vs[k].x - 128.0f;
            float dy = vs[k].y - 128.0f;
            float dz = vs[k].z - 10.0f;
            float xr =  ct * dx + st * dy;
            float yr = -st * dx + ct * dy;
            sx[k] = U0 + sc * xr;
            sy[k] = V0 + sc * (yr * se - dz * ce);
            /* Closeness along camera look ray: larger = closer to camera */
            sz[k] = yr * ce + dz * se;
        }

        /* Backface cull in screen space */
        float area = (sx[1]-sx[0])*(sy[2]-sy[0]) - (sy[1]-sy[0])*(sx[2]-sx[0]);
        /* Note: y points down on screen; accept both or cull negative? Let's check normal vs view dir! */
        Vec3 view_dir = { -st * ce, ct * ce, se }; /* vector FROM scene TOWARD camera */
        float ndotv = tr->n.x * view_dir.x + tr->n.y * view_dir.y + tr->n.z * view_dir.z;
        if (ndotv <= -0.05f) continue;

        int x0 = (int)floorf(fminf(sx[0], fminf(sx[1], sx[2])));
        int x1 = (int)ceilf (fmaxf(sx[0], fmaxf(sx[1], sx[2])));
        int y0 = (int)floorf(fminf(sy[0], fminf(sy[1], sy[2])));
        int y1 = (int)ceilf (fmaxf(sy[0], fmaxf(sy[1], sy[2])));
        if (x1 < 0 || y1 < 0 || x0 >= VIEW_W || y0 >= VIEW_H) continue;
        if (x0 < 0) x0 = 0;
        if (y0 < 0) y0 = 0;
        if (x1 >= VIEW_W) x1 = VIEW_W - 1;
        if (y1 >= VIEW_H) y1 = VIEW_H - 1;

        if (fabsf(area) < 1e-4f) continue;
        float inv_a = 1.0f / area;

        /* Precompute Lambertian directional + hemisphere lighting */
        float ndotl = tr->n.x * g_sun_dir.x + tr->n.y * g_sun_dir.y + tr->n.z * g_sun_dir.z;
        if (ndotl < 0.0f) ndotl = 0.0f;
        /* Subtle rim/fill light from camera side so silhouettes pop */
        float rim = fmaxf(0.0f, ndotv) * 0.14f;
        float hemi = 0.24f + 0.14f * fmaxf(0.0f, tr->n.z);

        for (int py = y0; py <= y1; py++) {
            float fy = py + 0.5f;
            for (int px = x0; px <= x1; px++) {
                float fx = px + 0.5f;
                float w0 = ((sx[1]-fx)*(sy[2]-fy) - (sy[1]-fy)*(sx[2]-fx)) * inv_a;
                float w1 = ((sx[2]-fx)*(sy[0]-fy) - (sy[2]-fy)*(sx[0]-fx)) * inv_a;
                float w2 = 1.0f - w0 - w1;
                if (w0 >= -1e-4f && w1 >= -1e-4f && w2 >= -1e-4f) {
                    float z = w0*sz[0] + w1*sz[1] + w2*sz[2];
                    int idx = py * VIEW_W + px;
                    if (z > g_fb_z[idx]) {
                        g_fb_z[idx] = z;
                        float wx = w0*tr->v0.x + w1*tr->v1.x + w2*tr->v2.x;
                        float wy = w0*tr->v0.y + w1*tr->v1.y + w2*tr->v2.y;
                        float wz = w0*tr->v0.z + w1*tr->v1.z + w2*tr->v2.z;
                        float sh = (tr->emissive > 0.5f) ? 1.0f : sample_shadow(wx, wy, wz);
                        float shade = hemi + rim + ndotl * (0.28f + 0.62f * sh);
                        if (tr->emissive > 0.0f) {
                            shade = shade * (1.0f - tr->emissive) + 1.08f * tr->emissive;
                        }
                        if (shade > 1.15f) shade = 1.15f;
                        int cr = (int)(tr->r * shade);
                        int cg = (int)(tr->g * shade);
                        int cb = (int)(tr->b * shade);
                        if (cr > 255) cr = 255;
                        if (cg > 255) cg = 255;
                        if (cb > 255) cb = 255;
                        g_fb_rgb[idx*3 + 0] = (uint8_t)cr;
                        g_fb_rgb[idx*3 + 1] = (uint8_t)cg;
                        g_fb_rgb[idx*3 + 2] = (uint8_t)cb;
                        g_fb_hint[idx] = tr->pal_hint;
                    }
                }
            }
        }
    }
}

/* =========================================================================
 * BX3D TILE ENCODER & 16,384-TILE VECTOR QUANTIZATION CODEC
 * ========================================================================= */

typedef struct {
    uint8_t chr[16];     /* 2bpp NES tile data */
    uint8_t px[64];      /* 0..3 index per pixel (for fast distance calc) */
    uint32_t count;      /* frequency across all 96 views */
    uint32_t hash;
    int32_t  mapped_id;  /* final 0..16383 tile index */
} RawTile;

/* All 96 views' initial references to unique raw tiles + chosen palette + depth */
static uint32_t g_view_raw[NUM_VIEWS][VIEW_TILES];
static uint8_t  g_view_pal[NUM_VIEWS][VIEW_TILES];
static uint8_t  g_view_dep[NUM_VIEWS][VIEW_TILES]; /* 0..15 quantized closeness */

/* Hash table for exact deduplication */
#define HT_SIZE (1 << 19) /* 524,288 slots */
static int32_t g_ht[HT_SIZE];
static RawTile *g_raw_tiles = NULL;
static int g_nraw = 0;
static int g_capraw = 0;

static uint32_t fnv1a_16(const uint8_t *b) {
    uint32_t h = 2166136261u;
    for (int i = 0; i < 16; i++) {
        h ^= b[i];
        h *= 16777619u;
    }
    return h;
}

static uint32_t intern_tile(const uint8_t px[64], const uint8_t chr[16]) {
    uint32_t h = fnv1a_16(chr);
    uint32_t slot = h & (HT_SIZE - 1);
    while (g_ht[slot] != -1) {
        int32_t id = g_ht[slot];
        if (g_raw_tiles[id].hash == h && memcmp(g_raw_tiles[id].chr, chr, 16) == 0) {
            g_raw_tiles[id].count++;
            return (uint32_t)id;
        }
        slot = (slot + 1) & (HT_SIZE - 1);
    }
    if (g_nraw >= g_capraw) {
        g_capraw = g_capraw ? g_capraw * 2 : 65536;
        g_raw_tiles = (RawTile *)realloc(g_raw_tiles, (size_t)g_capraw * sizeof(RawTile));
    }
    int32_t id = g_nraw++;
    memcpy(g_raw_tiles[id].chr, chr, 16);
    memcpy(g_raw_tiles[id].px, px, 64);
    g_raw_tiles[id].count = 1;
    g_raw_tiles[id].hash = h;
    g_raw_tiles[id].mapped_id = id;
    g_ht[slot] = id;
    return (uint32_t)id;
}

static inline int color_dist_sq(int r0, int g0, int b0, RGB c) {
    int dr = r0 - (int)c.r;
    int dg = g0 - (int)c.g;
    int db = b0 - (int)c.b;
    return 2*dr*dr + 4*dg*dg + 3*db*db;
}

static void encode_view_tiles(int view_idx) {
    for (int ty = 0; ty < VIEW_HT; ty++) {
        for (int tx = 0; tx < VIEW_WT; tx++) {
            int best_pal = 0;
            int64_t best_err = (int64_t)1 << 60;
            uint8_t best_px[64];

            /* Evaluate all 4 MMC5 BG palettes with ordered Bayer dithering */
            for (int p = 0; p < 4; p++) {
                uint8_t cur_px[64];
                int64_t err = 0;
                for (int ly = 0; ly < 8; ly++) {
                    int py = ty * 8 + ly;
                    for (int lx = 0; lx < 8; lx++) {
                        int px = tx * 8 + lx;
                        int idx = (py * VIEW_W + px) * 3;
                        float bv = BAYER4[py & 3][px & 3] * 42.0f;
                        int r = (int)g_fb_rgb[idx + 0] + (int)bv;
                        int g = (int)g_fb_rgb[idx + 1] + (int)bv;
                        int b = (int)g_fb_rgb[idx + 2] + (int)bv;
                        if (r < 0) r = 0; else if (r > 255) r = 255;
                        if (g < 0) g = 0; else if (g > 255) g = 255;
                        if (b < 0) b = 0; else if (b > 255) b = 255;

                        int best_c = 0;
                        int best_d = 1 << 30;
                        for (int c = 0; c < 4; c++) {
                            int d = color_dist_sq(r, g, b, BG_PALS[p][c]);
                            if (d < best_d) { best_d = d; best_c = c; }
                        }
                        cur_px[ly * 8 + lx] = (uint8_t)best_c;
                        /* Measure true undithered reconstruction error + mild dither agreement */
                        int true_d = color_dist_sq(g_fb_rgb[idx+0], g_fb_rgb[idx+1], g_fb_rgb[idx+2], BG_PALS[p][best_c]);
                        err += true_d;
                    }
                }
                if (err < best_err) {
                    best_err = err;
                    best_pal = p;
                    memcpy(best_px, cur_px, 64);
                }
            }

            /* Pack into 16-byte NES 2bpp planar CHR format */
            uint8_t chr[16];
            for (int row = 0; row < 8; row++) {
                uint8_t p0 = 0, p1 = 0;
                for (int col = 0; col < 8; col++) {
                    uint8_t v = best_px[row * 8 + col];
                    p0 = (uint8_t)((p0 << 1) | (v & 1));
                    p1 = (uint8_t)((p1 << 1) | ((v >> 1) & 1));
                }
                chr[row]     = p0;
                chr[row + 8] = p1;
            }

            /* Compute representative tile closeness (median of non-sky pixels) for 3D occlusion */
            float zs[64];
            int nz = 0;
            for (int ly = 0; ly < 8; ly++) {
                for (int lx = 0; lx < 8; lx++) {
                    float z = g_fb_z[(ty*8 + ly) * VIEW_W + (tx*8 + lx)];
                    if (z > -1e8f) zs[nz++] = z;
                }
            }
            uint8_t dq = 0;
            if (nz > 0) {
                /* Simple insertion sort on <=64 floats to get 50th percentile */
                for (int i = 1; i < nz; i++) {
                    float key = zs[i];
                    int j = i - 1;
                    while (j >= 0 && zs[j] > key) { zs[j+1] = zs[j]; j--; }
                    zs[j+1] = key;
                }
                float med = zs[nz / 2];
                /* Map closeness [-160..+160] -> [1..15], 0 = sky */
                int q = (int)floorf((med + 160.0f) * 14.0f / 320.0f) + 1;
                if (q < 1) q = 1;
                if (q > 15) q = 15;
                dq = (uint8_t)q;
            }

            int tidx = ty * VIEW_WT + tx;
            g_view_raw[view_idx][tidx] = intern_tile(best_px, chr);
            g_view_pal[view_idx][tidx] = (uint8_t)best_pal;
            g_view_dep[view_idx][tidx] = dq;
        }
    }
}

/* Fast Divisive Binary-Tree Vector Quantization (Split-Tree) down to <= 16,384 tiles!
 * Much faster & sharper than flat k-means for K=16,384 on 64D vectors! */
typedef struct {
    int start, count;
    float max_var;
    int split_dim;
    float split_val;
    int64_t err_score;
} Cluster;

static int32_t *g_order = NULL;
static uint8_t  g_final_chr[MAX_BG_TILES][16];
static int      g_nfinal = 0;

static void compute_cluster_split(Cluster *cl) {
    if (cl->count <= 1) {
        cl->err_score = 0;
        cl->split_dim = 0;
        cl->split_val = 0.0f;
        return;
    }
    double mean[64] = {0};
    double wsum = 0.0;
    for (int i = 0; i < cl->count; i++) {
        const RawTile *rt = &g_raw_tiles[g_order[cl->start + i]];
        double w = (double)rt->count;
        wsum += w;
        for (int d = 0; d < 64; d++) mean[d] += w * (double)rt->px[d];
    }
    for (int d = 0; d < 64; d++) mean[d] /= wsum;

    double best_v = -1.0;
    int best_d = 0;
    double total_err = 0.0;
    for (int d = 0; d < 64; d++) {
        double v = 0.0;
        for (int i = 0; i < cl->count; i++) {
            const RawTile *rt = &g_raw_tiles[g_order[cl->start + i]];
            double diff = (double)rt->px[d] - mean[d];
            v += (double)rt->count * diff * diff;
        }
        total_err += v;
        if (v > best_v) {
            best_v = v;
            best_d = d;
        }
    }
    cl->split_dim = best_d;
    cl->split_val = (float)mean[best_d];
    cl->err_score = (int64_t)(total_err * 100.0);
}

/* Binary max-heap of clusters by err_score */
static Cluster g_heap[MAX_BG_TILES + 16];
static int g_heap_n = 0;

static void heap_push(Cluster c) {
    int i = g_heap_n++;
    g_heap[i] = c;
    while (i > 0) {
        int p = (i - 1) >> 1;
        if (g_heap[p].err_score >= g_heap[i].err_score) break;
        Cluster tmp = g_heap[p]; g_heap[p] = g_heap[i]; g_heap[i] = tmp;
        i = p;
    }
}

static Cluster heap_pop(void) {
    Cluster top = g_heap[0];
    g_heap[0] = g_heap[--g_heap_n];
    int i = 0;
    while (1) {
        int l = 2*i + 1, r = 2*i + 2, best = i;
        if (l < g_heap_n && g_heap[l].err_score > g_heap[best].err_score) best = l;
        if (r < g_heap_n && g_heap[r].err_score > g_heap[best].err_score) best = r;
        if (best == i) break;
        Cluster tmp = g_heap[i]; g_heap[i] = g_heap[best]; g_heap[best] = tmp;
        i = best;
    }
    return top;
}

static void quantize_tiles_to_16k(void) {
    printf("Unique raw tiles before quantization: %d (budget: %d)\n", g_nraw, MAX_BG_TILES);
    if (g_nraw <= MAX_BG_TILES) {
        g_nfinal = g_nraw;
        for (int i = 0; i < g_nraw; i++) {
            memcpy(g_final_chr[i], g_raw_tiles[i].chr, 16);
            g_raw_tiles[i].mapped_id = i;
        }
        return;
    }

    g_order = (int32_t *)malloc((size_t)g_nraw * sizeof(int32_t));
    for (int i = 0; i < g_nraw; i++) g_order[i] = i;

    Cluster root = { 0, g_nraw, 0.0f, 0, 0.0f, 0 };
    compute_cluster_split(&root);
    heap_push(root);

    while (g_heap_n < MAX_BG_TILES) {
        Cluster cl = heap_pop();
        if (cl.count <= 1 || cl.err_score <= 0) {
            heap_push(cl);
            break;
        }
        int dim = cl.split_dim;
        float thresh = cl.split_val;
        int l = cl.start, r = cl.start + cl.count - 1;
        while (l <= r) {
            while (l <= r && (float)g_raw_tiles[g_order[l]].px[dim] <= thresh) l++;
            while (l <= r && (float)g_raw_tiles[g_order[r]].px[dim] >  thresh) r--;
            if (l < r) {
                int32_t tmp = g_order[l]; g_order[l] = g_order[r]; g_order[r] = tmp;
                l++; r--;
            }
        }
        int left_cnt = l - cl.start;
        if (left_cnt <= 0 || left_cnt >= cl.count) {
            /* Fallback split in half */
            left_cnt = cl.count / 2;
        }
        Cluster c1 = { cl.start, left_cnt, 0, 0, 0, 0 };
        Cluster c2 = { cl.start + left_cnt, cl.count - left_cnt, 0, 0, 0, 0 };
        compute_cluster_split(&c1);
        compute_cluster_split(&c2);
        heap_push(c1);
        heap_push(c2);
    }

    g_nfinal = g_heap_n;
    double total_mse = 0.0;
    double total_px = 0.0;

    for (int cid = 0; cid < g_nfinal; cid++) {
        Cluster cl = g_heap[cid];
        /* Compute weighted centroid rounded to 0..3 */
        double mean[64] = {0}, wsum = 0.0;
        for (int i = 0; i < cl.count; i++) {
            const RawTile *rt = &g_raw_tiles[g_order[cl.start + i]];
            double w = (double)rt->count;
            wsum += w;
            for (int d = 0; d < 64; d++) mean[d] += w * (double)rt->px[d];
        }
        uint8_t cpx[64];
        for (int d = 0; d < 64; d++) {
            int q = (int)lround(mean[d] / wsum);
            if (q < 0) q = 0;
            if (q > 3) q = 3;
            cpx[d] = (uint8_t)q;
        }
        /* Pack centroid into 16-byte NES 2bpp tile */
        for (int row = 0; row < 8; row++) {
            uint8_t p0 = 0, p1 = 0;
            for (int col = 0; col < 8; col++) {
                uint8_t v = cpx[row * 8 + col];
                p0 = (uint8_t)((p0 << 1) | (v & 1));
                p1 = (uint8_t)((p1 << 1) | ((v >> 1) & 1));
            }
            g_final_chr[cid][row]     = p0;
            g_final_chr[cid][row + 8] = p1;
        }
        for (int i = 0; i < cl.count; i++) {
            RawTile *rt = &g_raw_tiles[g_order[cl.start + i]];
            rt->mapped_id = cid;
            for (int d = 0; d < 64; d++) {
                double diff = (double)rt->px[d] - (double)cpx[d];
                total_mse += (double)rt->count * diff * diff;
            }
            total_px += (double)rt->count * 64.0;
        }
    }
    printf("Quantized to %d BG tiles (256 KiB CHR). RMS index error: %.4f (on 0..3 scale)\n",
           g_nfinal, sqrt(total_mse / total_px));
    free(g_order);
}

/* Write a simple PPM preview of a quantized NES view so we can inspect exact NES output */
static void write_view_ppm(const char *path, int view_idx) {
    FILE *f = fopen(path, "wb");
    if (!f) return;
    fprintf(f, "P6\n%d %d\n255\n", VIEW_W, VIEW_H);
    uint8_t *img = (uint8_t *)malloc(VIEW_W * VIEW_H * 3);
    for (int ty = 0; ty < VIEW_HT; ty++) {
        for (int tx = 0; tx < VIEW_WT; tx++) {
            int tidx = ty * VIEW_WT + tx;
            int cid = g_raw_tiles[g_view_raw[view_idx][tidx]].mapped_id;
            int pal = g_view_pal[view_idx][tidx];
            const uint8_t *chr = g_final_chr[cid];
            for (int row = 0; row < 8; row++) {
                uint8_t b0 = chr[row], b1 = chr[row + 8];
                for (int col = 0; col < 8; col++) {
                    int shift = 7 - col;
                    int c = ((b0 >> shift) & 1) | (((b1 >> shift) & 1) << 1);
                    RGB rgb = BG_PALS[pal][c];
                    int o = ((ty*8 + row) * VIEW_W + (tx*8 + col)) * 3;
                    img[o + 0] = rgb.r;
                    img[o + 1] = rgb.g;
                    img[o + 2] = rgb.b;
                }
            }
        }
    }
    fwrite(img, 1, VIEW_W * VIEW_H * 3, f);
    free(img);
    fclose(f);
}

/* =========================================================================
 * MAIN: BUILD SCENE, RENDER 96 VIEWS, QUANTIZE, WRITE BINARY ROM PACKS
 * ========================================================================= */
int main(void) {
    memset(g_ht, -1, sizeof(g_ht));

    build_world_scene();
    build_shadow_map();

    for (int p = 0; p < NUM_PITCH; p++) {
        for (int y = 0; y < NUM_YAW; y++) {
            int vid = p * NUM_YAW + y;
            render_view(p, y);
            encode_view_tiles(vid);
        }
        printf("Rendered pitch %d (%g deg, %gx): 32 views complete (raw tiles so far: %d)\n",
               p, PITCH_DEG[p], PITCH_SCALE[p], g_nraw);
    }

    quantize_tiles_to_16k();

    /* 1. Write 256 KiB BG CHR-ROM (gen/bg_chr.bin) */
    {
        FILE *f = fopen("gen/bg_chr.bin", "wb");
        if (!f) { perror("gen/bg_chr.bin"); return 1; }
        uint8_t zero[16] = {0};
        for (int i = 0; i < MAX_BG_TILES; i++) {
            fwrite(i < g_nfinal ? g_final_chr[i] : zero, 1, 16, f);
        }
        fclose(f);
    }

    /* 2. Write 96 x 8 KiB = 768 KiB View PRG Banks (gen/views_prg.bin)
     *    Layout inside each 8 KiB bank ($8000-$9FFF):
     *      $8000..$8A7F : NT tile indices  (56*48 = 2688 bytes)
     *      $8A80..$94FF : ExRAM bytes      (56*48 = 2688 bytes: (pal<<6) | (tile_id>>8))
     *      $9500..$9A3F : Depth nibbles    (28*48 = 1344 bytes: lo=even tx, hi=odd tx)
     *      $9A40..$9FFF : 0x00 padding     (1472 bytes)
     */
    {
        FILE *f = fopen("gen/views_prg.bin", "wb");
        if (!f) { perror("gen/views_prg.bin"); return 1; }
        uint8_t bank[8192];
        for (int v = 0; v < NUM_VIEWS; v++) {
            memset(bank, 0, sizeof(bank));
            for (int i = 0; i < VIEW_TILES; i++) {
                int cid = g_raw_tiles[g_view_raw[v][i]].mapped_id;
                uint8_t pal = g_view_pal[v][i];
                bank[0x0000 + i] = (uint8_t)(cid & 0xFF);
                bank[0x0A80 + i] = (uint8_t)((pal << 6) | ((cid >> 8) & 0x3F));
            }
            for (int ty = 0; ty < VIEW_HT; ty++) {
                for (int tx = 0; tx < VIEW_WT; tx += 2) {
                    uint8_t d0 = g_view_dep[v][ty * VIEW_WT + tx] & 0x0F;
                    uint8_t d1 = g_view_dep[v][ty * VIEW_WT + tx + 1] & 0x0F;
                    bank[0x1500 + ty * (VIEW_WT / 2) + (tx / 2)] = (uint8_t)(d0 | (d1 << 4));
                }
            }
            fwrite(bank, 1, 8192, f);
        }
        fclose(f);
    }

    /* 3. Write 8 KiB World Heightmap + Collision Bank (gen/world_data.bin)
     *    $0000..$0FFF : 64x64 quantized heightmap (wz in world units, 0..63)
     *    $1000..$1FFF : 64x64 collision codes (0..5)
     */
    {
        FILE *f = fopen("gen/world_data.bin", "wb");
        if (!f) { perror("gen/world_data.bin"); return 1; }
        uint8_t bank[8192];
        memset(bank, 0, sizeof(bank));
        for (int gy = 0; gy < 64; gy++) {
            for (int gx = 0; gx < 64; gx++) {
                /* Center height of cell */
                float h = 0.25f * (g_hmap[gy][gx] + g_hmap[gy][gx+1] + g_hmap[gy+1][gx] + g_hmap[gy+1][gx+1]);
                int hi = (int)lroundf(h);
                if (hi < 0) hi = 0;
                if (hi > 63) hi = 63;
                bank[gy * 64 + gx] = (uint8_t)hi;
                bank[4096 + gy * 64 + gx] = g_col[gy][gx];
            }
        }
        fwrite(bank, 1, 8192, f);
        fclose(f);
    }

    /* 4. Write preview PPMs for pitch 0, 1, 2 at multiple yaw angles */
    write_view_ppm("gen/previews/p0_y00.ppm", 0 * 32 + 0);
    write_view_ppm("gen/previews/p1_y00.ppm", 1 * 32 + 0);
    write_view_ppm("gen/previews/p1_y04.ppm", 1 * 32 + 4);
    write_view_ppm("gen/previews/p1_y10.ppm", 1 * 32 + 10);
    write_view_ppm("gen/previews/p1_y20.ppm", 1 * 32 + 20);
    write_view_ppm("gen/previews/p2_y00.ppm", 2 * 32 + 0);
    write_view_ppm("gen/previews/p2_y08.ppm", 2 * 32 + 8);

    printf("SUCCESS! Wrote gen/bg_chr.bin (256 KiB), gen/views_prg.bin (768 KiB), gen/world_data.bin (8 KiB)\n");
    return 0;
}
