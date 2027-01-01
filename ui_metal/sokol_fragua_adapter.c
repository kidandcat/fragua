/* Isolated Sokol Metal backend adapter for Fragua 2.0 (100% Kernite std/ui).
 * Translates sokol_app events <-> UiEvent and DrawCmd (0..8) <-> sokol_gfx (Metal).
 * Strict ISO C99 (-Wall -Wextra -Wconversion -Wsign-conversion -pedantic -Werror). */

#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>

#define SOKOL_METAL
#include "vendor/sokol_app.h"
#include "vendor/sokol_gfx.h"
#include "vendor/sokol_glue.h"
#include "vendor/sokol_log.h"

/* Pure Kernite Fragua UI compiled by kernc (0 backend deps, 0 extern). */
#include "fragua_ui_kn.c"

#define UI_MAX_VERTS 262144u
#define UI_MAX_RUNS  1024u
#define UI_CLIP_CAP  32u

enum {
    K_NONE = 0, K_BS = 8, K_TAB = 9, K_ENTER = 13, K_ESC = 27, K_SPACE = 32,
    K_DEL = 127, K_LEFT = 256, K_RIGHT = 257, K_UP = 258, K_DOWN = 259,
    K_HOME = 260, K_END = 261
};

typedef struct { float x, y, u, v; uint32_t abgr; } UiVertex;
typedef struct { int x, y, w, h; } UiClip;
typedef struct { uint32_t base, count; UiClip clip; } UiRun;

static struct {
    FraguaUiApp app;
    bool ready;
    sg_pipeline pip;
    sg_buffer vbuf;
    sg_image font_img;
    sg_view font_view;
    sg_sampler smp;
    UiVertex verts[UI_MAX_VERTS];
    uint32_t nverts, nruns, nclips;
    UiRun runs[UI_MAX_RUNS];
    UiClip clips[UI_CLIP_CAP];
    float dpi;
} g;

static const char* const FONT_BANKS[3] = {
    "0000000000000000183C3C18180018006666240000000000367F36367F360000183E603C067C18006264081026460000384C3876CCCC760018183000000000000C18303030180C0030180C0C0C18300000663CFF3C6600000018187E1818000000000000001818300000007E00000000000000000018180002040810204000003C666E7666663C001838181818187E003C66061C30607E003C66061C06663C000C1C3C6C7E0C0C007E607C0606663C003C607C6666663C007E060C18303030003C66663C66663C003C66663E060C3800001818001818000000181800181830000C18306030180C0000007E007E00000030180C060C1830003C66061C18001800",
    "3C666E6E60623C00183C66667E6666007C66667C66667C003C66606060663C00786C6666666C78007E60607860607E007E606078606060003C66606E66663E006666667E666666003C18181818183C001E0C0C0C6C6C3800666C7870786C66006060606060607E0063777F6B6363630066767E7E6E6666003C66666666663C007C66667C606060003C6666666A6C36007C66667C6C6666003C66603C06663C007E181818181818006666666666663C0066666666663C18006363636B7F77630066663C183C6666006666663C181818007E060C1830607E003C30303030303C0040201008040200003C0C0C0C0C0C3C00183C6600000000000000000000007E00",
    "30180C000000000000003C063E663E0060607C6666667C0000003C6060603C0006063E6666663E0000003C667E603C001C307C303030300000003E66663E063C60607C66666666001800381818183C000C001C0C0C0C6C386060666C786C66003818181818183C000000767F6B63630000007C666666660000003C6666663C0000007C66667C606000003E66663E060600007C666060600000003E603C067C0030307C3030301C000000666666663E0000006666663C1800000063636B7F36000000663C183C660000006666663E063C00007E0C18307E000E18187018180E0018181818181818007018180E18187000324C000000000000"
};

static uint8_t hex_nib(char c) {
    if (c >= '0' && c <= '9') return (uint8_t)(c - '0');
    if (c >= 'A' && c <= 'F') return (uint8_t)(c - 'A' + 10);
    return 0u;
}

static uint8_t font_row(uint32_t ch, uint32_t row) {
    if (ch < 32u || ch > 126u) ch = 63u;
    uint32_t idx = ch - 32u;
    const char* bank = FONT_BANKS[idx / 32u];
    uint32_t off = (idx % 32u) * 16u + row * 2u;
    return (uint8_t)((hex_nib(bank[off]) << 4) | hex_nib(bank[off + 1u]));
}

static uint32_t pack_abgr(uint32_t rgba) {
    return ((rgba & 0xFFu) << 24) | (((rgba >> 8) & 0xFFu) << 16)
         | (((rgba >> 16) & 0xFFu) << 8) | ((rgba >> 24) & 0xFFu);
}

static UiClip clip_intersect(UiClip a, UiClip b) {
    int x0 = a.x > b.x ? a.x : b.x, y0 = a.y > b.y ? a.y : b.y;
    int x1 = (a.x + a.w) < (b.x + b.w) ? (a.x + a.w) : (b.x + b.w);
    int y1 = (a.y + a.h) < (b.y + b.h) ? (a.y + a.h) : (b.y + b.h);
    return (UiClip){ x0, y0, x1 > x0 ? x1 - x0 : 0, y1 > y0 ? y1 - y0 : 0 };
}

static void push_quad(float x, float y, float w, float h,
                      float u0, float v0, float u1, float v1, uint32_t rgba) {
    if (w <= 0.0f || h <= 0.0f || (rgba & 0xFFu) == 0u || g.nverts + 6u > UI_MAX_VERTS) return;
    uint32_t c = pack_abgr(rgba);
    UiVertex* v = &g.verts[g.nverts];
    v[0] = (UiVertex){ x,     y,     u0, v0, c };
    v[1] = (UiVertex){ x + w, y,     u1, v0, c };
    v[2] = (UiVertex){ x + w, y + h, u1, v1, c };
    v[3] = (UiVertex){ x,     y,     u0, v0, c };
    v[4] = (UiVertex){ x + w, y + h, u1, v1, c };
    v[5] = (UiVertex){ x,     y + h, u0, v1, c };
    g.nverts += 6u;
}

static void push_solid(float x, float y, float w, float h, uint32_t rgba) {
    push_quad(x, y, w, h, 122.0f / 128.0f, 42.0f / 64.0f, 126.0f / 128.0f, 46.0f / 64.0f, rgba);
}

static void push_tri_solid(float x0, float y0, float x1, float y1, float x2, float y2, uint32_t rgba) {
    if ((rgba & 0xFFu) == 0u || g.nverts + 3u > UI_MAX_VERTS) return;
    float u = 124.0f / 128.0f, v = 44.0f / 64.0f;
    uint32_t c = pack_abgr(rgba);
    UiVertex* vt = &g.verts[g.nverts];
    vt[0] = (UiVertex){ x0, y0, u, v, c };
    vt[1] = (UiVertex){ x1, y1, u, v, c };
    vt[2] = (UiVertex){ x2, y2, u, v, c };
    g.nverts += 3u;
}

static void push_fill_circle(float cx, float cy, float r, uint32_t rgba) {
    if (r < 0.5f || (rgba & 0xFFu) == 0u) return;
    const int segs = 20;
    for (int i = 0; i < segs; i++) {
        float a0 = (float)i * (6.28318530718f / (float)segs);
        float a1 = (float)(i + 1) * (6.28318530718f / (float)segs);
        push_tri_solid(cx, cy,
                       cx + cosf(a0) * r, cy + sinf(a0) * r,
                       cx + cosf(a1) * r, cy + sinf(a1) * r, rgba);
    }
}

static void push_circle_ring(float cx, float cy, float r_out, float thick, uint32_t rgba) {
    if (r_out < 0.5f || (rgba & 0xFFu) == 0u) return;
    float r_in = r_out - (thick > 1.0f ? thick : 1.0f);
    if (r_in <= 0.5f) { push_fill_circle(cx, cy, r_out, rgba); return; }
    const int segs = 24;
    for (int i = 0; i < segs; i++) {
        float a0 = (float)i * (6.28318530718f / (float)segs);
        float a1 = (float)(i + 1) * (6.28318530718f / (float)segs);
        float c0 = cosf(a0), s0 = sinf(a0), c1 = cosf(a1), s1 = sinf(a1);
        float ox0 = cx + c0 * r_out, oy0 = cy + s0 * r_out;
        float ox1 = cx + c1 * r_out, oy1 = cy + s1 * r_out;
        float ix0 = cx + c0 * r_in,  iy0 = cy + s0 * r_in;
        float ix1 = cx + c1 * r_in,  iy1 = cy + s1 * r_in;
        push_tri_solid(ix0, iy0, ox0, oy0, ox1, oy1, rgba);
        push_tri_solid(ix0, iy0, ox1, oy1, ix1, iy1, rgba);
    }
}

static void push_line(float x1, float y1, float x2, float y2, float thick, uint32_t rgba) {
    if ((rgba & 0xFFu) == 0u) return;
    float hw = (thick > 1.0f ? thick : 1.0f) * 0.5f;
    float dx = x2 - x1, dy = y2 - y1;
    float len = sqrtf(dx * dx + dy * dy);
    if (len < 0.001f) { push_fill_circle(x1, y1, hw, rgba); return; }
    float nx = (-dy / len) * hw, ny = (dx / len) * hw;
    push_tri_solid(x1 + nx, y1 + ny, x1 - nx, y1 - ny, x2 - nx, y2 - ny, rgba);
    push_tri_solid(x1 + nx, y1 + ny, x2 - nx, y2 - ny, x2 + nx, y2 + ny, rgba);
    if (hw >= 1.5f) {
        push_fill_circle(x1, y1, hw, rgba);
        push_fill_circle(x2, y2, hw, rgba);
    }
}

/* Arc ring; angles in tenths of a degree, 0 = +X, clockwise on screen. */
static void push_arc(float cx, float cy, float r_out, float thick, int32_t start10, int32_t sweep10, uint32_t rgba) {
    if (r_out < 0.5f || (rgba & 0xFFu) == 0u || sweep10 == 0) return;
    float r_in = r_out - (thick > 1.0f ? thick : 1.0f);
    if (r_in < 0.0f) r_in = 0.0f;
    const float k = 6.28318530718f / 3600.0f;
    float a = (float)start10 * k, sweep = (float)sweep10 * k;
    int segs = (int)(fabsf(sweep) * 4.0f) + 2;
    for (int i = 0; i < segs; i++) {
        float a0 = a + sweep * (float)i / (float)segs, a1 = a + sweep * (float)(i + 1) / (float)segs;
        float c0 = cosf(a0), s0 = sinf(a0), c1 = cosf(a1), s1 = sinf(a1);
        push_tri_solid(cx + c0 * r_in, cy + s0 * r_in, cx + c0 * r_out, cy + s0 * r_out, cx + c1 * r_out, cy + s1 * r_out, rgba);
        push_tri_solid(cx + c0 * r_in, cy + s0 * r_in, cx + c1 * r_out, cy + s1 * r_out, cx + c1 * r_in, cy + s1 * r_in, rgba);
    }
}

/* Linear gradient from top (or left) colour to bottom (or right) colour. */
static void push_gradient(float x, float y, float w, float h, uint32_t from, uint32_t to, bool horizontal) {
    uint32_t first = g.nverts;
    push_solid(x, y, w, h, from | 1u);
    if (g.nverts == first) return;
    uint32_t a = pack_abgr(from), b = pack_abgr(to);
    for (uint32_t i = first; i < g.nverts; i++) {
        bool far = horizontal ? g.verts[i].x > x : g.verts[i].y > y;
        g.verts[i].abgr = far ? b : a;
    }
}

static void begin_run(UiClip clip) {
    if (g.nruns > 0u) {
        UiRun* prev = &g.runs[g.nruns - 1u];
        prev->count = g.nverts - prev->base;
        if (prev->count == 0u) { prev->clip = clip; return; }
    }
    if (g.nruns < UI_MAX_RUNS) g.runs[g.nruns++] = (UiRun){ g.nverts, 0u, clip };
}

static sg_image make_font_atlas(void) {
    static uint32_t pix[128 * 64];
    memset(pix, 0, sizeof(pix));
    for (uint32_t ch = 32u; ch <= 126u; ch++) {
        uint32_t tile = ch - 32u;
        uint32_t tx = (tile % 16u) * 8u, ty = (tile / 16u) * 8u;
        for (uint32_t r = 0u; r < 8u; r++) {
            uint8_t bits = font_row(ch, r);
            for (uint32_t b = 0u; b < 8u; b++) {
                if (bits & (uint8_t)(0x80u >> b)) {
                    pix[(ty + r) * 128u + (tx + b)] = 0xFFFFFFFFu;
                }
            }
        }
    }
    for (uint32_t y = 40u; y < 48u; y++) {
        for (uint32_t x = 120u; x < 128u; x++) pix[y * 128u + x] = 0xFFFFFFFFu;
    }
    sg_image_desc desc;
    memset(&desc, 0, sizeof(desc));
    desc.width = 128;
    desc.height = 64;
    desc.pixel_format = SG_PIXELFORMAT_RGBA8;
    desc.data.ptr = pix;
    desc.data.size = sizeof(pix);
    return sg_make_image(&desc);
}

static const char* const UI_MSL_VS =
    "#include <metal_stdlib>\nusing namespace metal;\n"
    "struct P { float2 vp; float2 _pad; };\n"
    "struct In { float2 pos [[attribute(0)]]; float2 uv [[attribute(1)]]; float4 col [[attribute(2)]]; };\n"
    "struct Out { float4 pos [[position]]; float2 uv; float4 col; };\n"
    "vertex Out _main(In in [[stage_in]], constant P& p [[buffer(0)]]) {\n"
    "  Out o; o.pos = float4((in.pos.x / p.vp.x) * 2.0 - 1.0, 1.0 - (in.pos.y / p.vp.y) * 2.0, 0.0, 1.0);\n"
    "  o.uv = in.uv; o.col = in.col; return o;\n}\n";

static const char* const UI_MSL_FS =
    "#include <metal_stdlib>\nusing namespace metal;\n"
    "struct In { float2 uv; float4 col; };\n"
    "fragment float4 _main(In in [[stage_in]], texture2d<float> tex [[texture(0)]], sampler smp [[sampler(0)]]) {\n"
    "  return tex.sample(smp, in.uv) * in.col;\n}\n";

static void on_init(void) {
    sg_setup(&(sg_desc){ .environment = sglue_environment(), .logger.func = slog_func });
    g.font_img = make_font_atlas();
    g.font_view = sg_make_view(&(sg_view_desc){ .texture.image = g.font_img });
    g.smp = sg_make_sampler(&(sg_sampler_desc){ .min_filter = SG_FILTER_NEAREST, .mag_filter = SG_FILTER_NEAREST });
    g.vbuf = sg_make_buffer(&(sg_buffer_desc){
        .size = sizeof(g.verts), .usage = { .vertex_buffer = true, .write_transient = true },
    });
    sg_shader shd = sg_make_shader(&(sg_shader_desc){
        .vertex_func = { .source = UI_MSL_VS, .entry = "_main" },
        .fragment_func = { .source = UI_MSL_FS, .entry = "_main" },
        .uniform_blocks[0] = { .stage = SG_SHADERSTAGE_VERTEX, .size = 16, .msl_buffer_n = 0 },
        .views[0].texture = {
            .stage = SG_SHADERSTAGE_FRAGMENT, .image_type = SG_IMAGETYPE_2D,
            .sample_type = SG_IMAGESAMPLETYPE_FLOAT, .msl_texture_n = 0,
        },
        .samplers[0] = { .stage = SG_SHADERSTAGE_FRAGMENT, .sampler_type = SG_SAMPLERTYPE_FILTERING, .msl_sampler_n = 0 },
        .texture_sampler_pairs[0] = { .stage = SG_SHADERSTAGE_FRAGMENT, .view_slot = 0, .sampler_slot = 0 },
    });
    g.pip = sg_make_pipeline(&(sg_pipeline_desc){
        .shader = shd,
        .layout.attrs = {
            [0] = { .format = SG_VERTEXFORMAT_FLOAT2 },
            [1] = { .format = SG_VERTEXFORMAT_FLOAT2 },
            [2] = { .format = SG_VERTEXFORMAT_UBYTE4N },
        },
        .colors[0].blend = {
            .enabled = true,
            .src_factor_rgb = SG_BLENDFACTOR_SRC_ALPHA, .dst_factor_rgb = SG_BLENDFACTOR_ONE_MINUS_SRC_ALPHA,
            .src_factor_alpha = SG_BLENDFACTOR_ONE,     .dst_factor_alpha = SG_BLENDFACTOR_ONE_MINUS_SRC_ALPHA,
        },
    });
    g.dpi = sapp_dpi_scale();
    if (g.dpi < 1.0f) g.dpi = 1.0f;
    g.app = fragua_ui_init_demo((int32_t)(sapp_widthf() / g.dpi), (int32_t)(sapp_heightf() / g.dpi));
    g.ready = true;
}

static uint32_t map_key(sapp_keycode k) {
    switch (k) {
        case SAPP_KEYCODE_BACKSPACE: return K_BS;
        case SAPP_KEYCODE_TAB:       return K_TAB;
        case SAPP_KEYCODE_ENTER:     return K_ENTER;
        case SAPP_KEYCODE_ESCAPE:    return K_ESC;
        case SAPP_KEYCODE_SPACE:     return K_SPACE;
        case SAPP_KEYCODE_DELETE:    return K_DEL;
        case SAPP_KEYCODE_LEFT:      return K_LEFT;
        case SAPP_KEYCODE_RIGHT:     return K_RIGHT;
        case SAPP_KEYCODE_UP:        return K_UP;
        case SAPP_KEYCODE_DOWN:      return K_DOWN;
        case SAPP_KEYCODE_HOME:      return K_HOME;
        case SAPP_KEYCODE_END:       return K_END;
        default:                     return K_NONE;
    }
}

static void on_event(const sapp_event* ev) {
    if (!g.ready) return;
    float d = g.dpi > 0.0f ? g.dpi : 1.0f;
    int32_t px = (int32_t)(ev->mouse_x / d), py = (int32_t)(ev->mouse_y / d);
    switch (ev->type) {
        case SAPP_EVENTTYPE_MOUSE_MOVE:
            fragua_ui_on_event(&g.app, ui_event_pointer_move(px, py)); break;
        case SAPP_EVENTTYPE_MOUSE_DOWN:
            fragua_ui_on_event(&g.app, ui_event_pointer_down(px, py, (uint32_t)ev->mouse_button)); break;
        case SAPP_EVENTTYPE_MOUSE_UP:
            fragua_ui_on_event(&g.app, ui_event_pointer_up(px, py, (uint32_t)ev->mouse_button)); break;
        case SAPP_EVENTTYPE_MOUSE_SCROLL:
            fragua_ui_on_event(&g.app, ui_event_scroll(px, py, (int32_t)(-ev->scroll_x * 24.0f),
                                                               (int32_t)(-ev->scroll_y * 24.0f))); break;
        case SAPP_EVENTTYPE_KEY_DOWN:
            fragua_ui_on_event(&g.app, ui_event_key_down(map_key(ev->key_code), ev->modifiers)); break;
        case SAPP_EVENTTYPE_KEY_UP:
            fragua_ui_on_event(&g.app, ui_event_key_up(map_key(ev->key_code), ev->modifiers)); break;
        case SAPP_EVENTTYPE_CHAR:
            fragua_ui_on_event(&g.app, ui_event_text(ev->char_code)); break;
        case SAPP_EVENTTYPE_RESIZED:
            g.dpi = sapp_dpi_scale();
            if (g.dpi < 1.0f) g.dpi = 1.0f;
            fragua_ui_on_event(&g.app, ui_event_resize((int32_t)(sapp_widthf() / g.dpi),
                                                       (int32_t)(sapp_heightf() / g.dpi))); break;
        default: break;
    }
}

static void on_frame(void) {
    fragua_ui_frame(&g.app);
    float d = g.dpi;
    int lw = (int)(sapp_widthf() / d), lh = (int)(sapp_heightf() / d);
    g.nverts = 0u; g.nruns = 0u; g.nclips = 1u;
    g.clips[0] = (UiClip){ 0, 0, lw, lh };
    begin_run(g.clips[0]);

    uint32_t ncmds = fragua_ui_cmd_count(&g.app), tlen = fragua_ui_text_len(&g.app);
    for (uint32_t i = 0u; i < ncmds; i++) {
        DrawCmd c = fragua_ui_cmd_at(&g.app, i);
        switch (c.kind.tag) {
            case DrawCmdKind_DrawCmdRect:
                push_solid((float)c.x, (float)c.y, (float)c.width, (float)c.height, c.color);
                break;
            case DrawCmdKind_DrawCmdBorder: {
                float t = (float)c.thickness, x = (float)c.x, y = (float)c.y;
                float w = (float)c.width, h = (float)c.height;
                push_solid(x, y, w, t, c.color);
                push_solid(x, y + h - t, w, t, c.color);
                push_solid(x, y + t, t, h - 2.0f * t, c.color);
                push_solid(x + w - t, y + t, t, h - 2.0f * t, c.color);
                break;
            }
            case DrawCmdKind_DrawCmdText: {
                float cell = (float)(ui_font_scale(c.thickness) * 8);
                for (uint32_t j = 0u; j < c.data_len && c.data_off + j < tlen; j++) {
                    uint8_t ch = fragua_ui_text_byte(&g.app, c.data_off + j);
                    if (ch < 32u || ch > 126u) ch = 63u;
                    uint32_t tile = (uint32_t)(ch - 32u);
                    float u0 = (float)((tile % 16u) * 8u) / 128.0f;
                    float v0 = (float)((tile / 16u) * 8u) / 64.0f;
                    push_quad((float)c.x + (float)j * cell, (float)c.y, cell, cell,
                              u0, v0, u0 + 8.0f / 128.0f, v0 + 8.0f / 64.0f, c.color);
                }
                break;
            }
            case DrawCmdKind_DrawCmdClipPush: {
                UiClip nxt = clip_intersect(g.clips[g.nclips - 1u], (UiClip){ c.x, c.y, c.width, c.height });
                if (g.nclips < UI_CLIP_CAP) g.clips[g.nclips++] = nxt;
                begin_run(nxt);
                break;
            }
            case DrawCmdKind_DrawCmdClipPop:
                if (g.nclips > 1u) g.nclips--;
                begin_run(g.clips[g.nclips - 1u]);
                break;
            case DrawCmdKind_DrawCmdImage:
                push_solid((float)c.x, (float)c.y, (float)c.width, (float)c.height, c.color);
                break;
            case DrawCmdKind_DrawCmdLine:
                push_line((float)c.x, (float)c.y, (float)c.width, (float)c.height, (float)c.thickness, c.color);
                break;
            case DrawCmdKind_DrawCmdFillCircle:
                push_fill_circle((float)c.x, (float)c.y, (float)c.radius, c.color);
                break;
            case DrawCmdKind_DrawCmdCircle:
                push_circle_ring((float)c.x, (float)c.y, (float)c.radius, (float)c.thickness, c.color);
                break;
            case DrawCmdKind_DrawCmdArc:
                push_arc((float)c.x, (float)c.y, (float)c.radius, (float)c.thickness, c.width, c.height, c.color);
                break;
            case DrawCmdKind_DrawCmdGradientRect:
                push_gradient((float)c.x, (float)c.y, (float)c.width, (float)c.height, c.color, c.data_off, c.data_len != 0u);
                break;
            case DrawCmdKind_DrawCmdTriangle:
                push_tri_solid((float)c.x, (float)c.y, (float)c.width, (float)c.height,
                               (float)(int32_t)c.data_off, (float)(int32_t)c.data_len, c.color);
                break;
        }
    }
    if (g.nruns > 0u) g.runs[g.nruns - 1u].count = g.nverts - g.runs[g.nruns - 1u].base;

    if (g.nverts > 0u) {
        sg_write_buffer_transient(&(sg_write_buffer_desc){
            .src.data = { .ptr = g.verts, .size = (size_t)g.nverts * sizeof(UiVertex) },
            .dst.buffer = g.vbuf,
        });
    }
    sg_begin_pass(&(sg_pass){ .swapchain = sglue_swapchain() });
    sg_apply_pipeline(g.pip);
    sg_apply_bindings(&(sg_bindings){
        .vertex_buffers[0] = g.vbuf, .views[0] = g.font_view, .samplers[0] = g.smp,
    });
    float params[4] = { (float)lw, (float)lh, 0.0f, 0.0f };
    sg_apply_uniforms(0, &SG_RANGE(params));
    for (uint32_t r = 0u; r < g.nruns; r++) {
        if (g.runs[r].count == 0u) continue;
        UiClip cl = g.runs[r].clip;
        sg_apply_scissor_rect((int)((float)cl.x * d), (int)((float)cl.y * d),
                              (int)((float)cl.w * d), (int)((float)cl.h * d), true);
        sg_draw((int)g.runs[r].base, (int)g.runs[r].count, 1);
    }
    sg_end_pass();
    sg_commit();
}

static void on_cleanup(void) {
    if (g.ready) { fragua_ui_free(g.app); g.ready = false; }
    sg_shutdown();
}

sapp_desc sokol_main(int argc, char* argv[]) {
    (void)argc; (void)argv;
    return (sapp_desc){
        .init_cb = on_init, .frame_cb = on_frame, .cleanup_cb = on_cleanup, .event_cb = on_event,
        .width = 1440, .height = 900, .high_dpi = true,
        .window_title = "Fragua 2.0 — 100% Pure Kernite PCB CAD (Metal)",
        .logger.func = slog_func,
    };
}
