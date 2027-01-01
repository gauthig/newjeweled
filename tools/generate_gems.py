"""
Jewel Cascade - Ultra-Polished 3D-Faceted Gemstone & FX Asset Generator
Generates original, commercial-grade, 4x supersampled faceted gemstone PNGs
with crisp dark-and-light crystalline facets, realistic internal pavilion fire,
glass table reflection streaks, specular glints, and clean alpha transparency.
"""
import math
import os
import numpy as np
from PIL import Image

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "images", "gems")
FX_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "images", "fx")
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(FX_DIR, exist_ok=True)

RENDER_SIZE = 512
FINAL_SIZE = 256


def normalize(v):
    norm = np.sqrt(np.sum(v * v, axis=-1, keepdims=True)) + 1e-8
    return v / norm


def ensure_screen_cw(verts):
    """Ensure polygon is clockwise in screen coords (y-down) so (e_y, -e_x) points outward."""
    area = 0.0
    n = len(verts)
    for i in range(n):
        x0, y0 = verts[i]
        x1, y1 = verts[(i + 1) % n]
        area += (x0 * y1 - x1 * y0)
    if area < 0:
        verts = list(reversed(verts))
    return verts


def poly_sdf_and_facets(x, y, vertices, table_scale=0.50, crown_slope=0.74, split_bevels=True):
    """
    Compute exact signed distance to a convex polygon and 3D polyhedral facet normals
    including flat table, bezel crown facets, AND subtle vertex kite sub-facets.
    """
    verts = np.array(ensure_screen_cw(vertices), dtype=np.float32)
    n = len(verts)

    edge_dists = []
    edge_normals = []
    edge_tangents = []
    for i in range(n):
        p0 = verts[i]
        p1 = verts[(i + 1) % n]
        e = p1 - p0
        el = np.linalg.norm(e) + 1e-8
        et = e / el
        en = np.array([e[1], -e[0]], dtype=np.float32) / el
        d = (x - p0[0]) * en[0] + (y - p0[1]) * en[1]
        edge_dists.append(d)
        edge_normals.append(en)
        edge_tangents.append(et)

    edge_dists = np.stack(edge_dists, axis=-1)
    edge_normals = np.array(edge_normals, dtype=np.float32)
    edge_tangents = np.array(edge_tangents, dtype=np.float32)

    sdf = np.max(edge_dists, axis=-1)
    closest_edge = np.argmax(edge_dists, axis=-1)

    table_verts = verts * table_scale
    t_dists = []
    for i in range(n):
        p0 = table_verts[i]
        p1 = table_verts[(i + 1) % n]
        e = p1 - p0
        en = np.array([e[1], -e[0]], dtype=np.float32)
        en /= (np.linalg.norm(en) + 1e-8)
        d = (x - p0[0]) * en[0] + (y - p0[1]) * en[1]
        t_dists.append(d)
    table_sdf = np.max(np.stack(t_dists, axis=-1), axis=-1)

    aa = 2.0 / RENDER_SIZE
    alpha = np.clip(0.5 - sdf / (aa * 2.2), 0.0, 1.0)
    is_table = table_sdf <= 0.0

    en_x = edge_normals[closest_edge, 0]
    en_y = edge_normals[closest_edge, 1]

    # Add alternating triangular star/kite sub-facet tilt along each crown edge!
    facet_id = closest_edge * 2
    if split_bevels and n <= 16:
        et_x = edge_tangents[closest_edge, 0]
        et_y = edge_tangents[closest_edge, 1]
        # Project position onto edge tangent relative to edge midpoint
        mids = 0.5 * (verts + np.roll(verts, -1, axis=0))
        mx = mids[closest_edge, 0]
        my = mids[closest_edge, 1]
        t_proj = (x - mx) * et_x + (y - my) * et_y
        # Tilt slightly left/right on outer halves to create jewel kite facets
        side_sign = np.where(t_proj >= 0.0, 1.0, -1.0)
        # Only split outer corner zone vs central bezel trapezoid
        outer_zone = np.abs(t_proj) > (0.24 * (1.0 - np.clip(-sdf * 1.4, 0.0, 0.6)))
        tilt = np.where(outer_zone, side_sign * 0.22, 0.0)
        nx = np.where(is_table, 0.0, en_x * crown_slope + et_x * tilt)
        ny = np.where(is_table, 0.0, en_y * crown_slope + et_y * tilt)
        facet_id = closest_edge * 3 + np.where(outer_zone, np.where(t_proj >= 0, 1, 2), 0)
    else:
        nx = np.where(is_table, 0.0, en_x * crown_slope)
        ny = np.where(is_table, 0.0, en_y * crown_slope)

    nz = np.where(is_table, 1.0, np.sqrt(np.clip(1.0 - nx * nx - ny * ny, 0.08, 1.0)))
    nvec = normalize(np.stack([nx, ny, nz], axis=-1))
    h = np.where(is_table, 1.0, np.clip(-sdf / (1.0 - table_scale + 1e-5), 0.0, 1.0))

    return alpha, nvec, sdf, table_sdf, facet_id, is_table, h


def shade_gem(
    x, y, alpha, nvec, sdf, table_sdf, facet_id, is_table, h,
    base_color, deep_color, bright_color, caustic_color,
    pavilion_folds=8, is_diamond=False, rainbow_mode=False,
    glint_pos=(-0.28, -0.30), center_offset=(0.0, 0.0)
):
    H, W = x.shape
    cx, cy = center_offset
    rx = x - cx
    ry = y - cy

    base = np.array(base_color, dtype=np.float32)
    deep = np.array(deep_color, dtype=np.float32)
    bright = np.array(bright_color, dtype=np.float32)
    caustic = np.array(caustic_color, dtype=np.float32)

    L1 = normalize(np.array([-0.55, -0.64, 0.54], dtype=np.float32))
    L2 = normalize(np.array([0.58, 0.62, 0.53], dtype=np.float32))
    L3 = normalize(np.array([0.12, -0.84, 0.53], dtype=np.float32))
    V = np.array([0.0, 0.0, 1.0], dtype=np.float32)

    H1 = normalize(L1 + V)
    H2 = normalize(L2 + V)
    H3 = normalize(L3 + V)

    ndotl1 = np.clip(np.sum(nvec * L1, axis=-1), 0.0, 1.0)
    ndotl2 = np.clip(np.sum(nvec * L2, axis=-1), 0.0, 1.0)
    ndoth1 = np.clip(np.sum(nvec * H1, axis=-1), 0.0, 1.0)
    ndoth2 = np.clip(np.sum(nvec * H2, axis=-1), 0.0, 1.0)
    ndoth3 = np.clip(np.sum(nvec * H3, axis=-1), 0.0, 1.0)
    ndotv = np.clip(nvec[..., 2], 0.0, 1.0)

    r = np.sqrt(rx * rx + ry * ry) + 1e-6
    theta = np.arctan2(ry, rx)

    # Sharp, high-contrast internal pavilion crystalline facets!
    sec_w = 2.0 * math.pi / pavilion_folds
    pav_idx = np.floor((theta + math.pi) / sec_w)
    pav_u = ((theta + math.pi) % sec_w) / sec_w
    # Alternating crisp triangular shards inside the gem (real brilliant-cut sparkle!)
    inner_ring = (r < 0.23).astype(np.float32)
    pav_idx2 = np.floor((theta + math.pi + sec_w * 0.5) / sec_w)
    pav_active_idx = np.where(inner_ring > 0.5, pav_idx2, pav_idx)
    pav_a = (pav_active_idx + 0.5) * sec_w - math.pi

    # Deterministic per-facet crisp brilliance variation
    p_nx = np.cos(pav_a) * 0.72
    p_ny = np.sin(pav_a) * 0.72
    p_nz = np.sqrt(np.clip(1.0 - p_nx * p_nx - p_ny * p_ny, 0.08, 1.0))
    pav_n = np.stack([p_nx, p_ny, p_nz], axis=-1)

    p_l1 = np.clip(np.sum(pav_n * L1, axis=-1), 0.0, 1.0)
    p_l2 = np.clip(np.sum(pav_n * L2, axis=-1), 0.0, 1.0)
    # High contrast facet-to-facet alternation (some facets deep velvet, neighbors blazing bright!)
    alt = ((pav_active_idx.astype(np.int32) % 2) * 2 - 1) * 0.16
    pav_val = np.clip(0.18 + 0.65 * (p_l2 ** 1.35) + 0.35 * (p_l1 ** 1.6) + alt, 0.0, 1.0)

    # Crisp internal radial facet lines inside the table
    pav_seam = np.exp(-((np.minimum(pav_u, 1.0 - pav_u) * r) ** 2) / (0.0045 ** 2)) * 0.35

    if rainbow_mode:
        # Multi-faceted crystalline prism orb (NOT flat color wheel!)
        # Offset hue per crown/pavilion facet with strong dark-to-bright crystal contrast
        hue = ((pav_active_idx / float(pavilion_folds)) + 0.14 * (1.0 - is_table) + 0.22 * r) % 1.0
        h6 = hue * 6.0
        c = np.ones_like(hue)
        x_hsv = 1.0 - np.abs((h6 % 2.0) - 1.0)
        rc = np.select([h6 < 1, h6 < 2, h6 < 3, h6 < 4, h6 < 5], [c, x_hsv, 0, 0, x_hsv], default=c)
        gc = np.select([h6 < 1, h6 < 2, h6 < 3, h6 < 4, h6 < 5], [x_hsv, c, c, x_hsv, 0], default=0)
        bc = np.select([h6 < 1, h6 < 2, h6 < 3, h6 < 4, h6 < 5], [0, 0, x_hsv, c, c], default=x_hsv)
        spec_rgb = np.stack([rc, gc, bc], axis=-1)
        # Apply deep 3D crystal shading so it looks like a real faceted rainbow diamond!
        shade = np.where(is_table, 0.42 + 0.78 * pav_val, 0.28 + 0.92 * ndotl1 + 0.38 * ndotl2)
        body = spec_rgb * shade[..., None]
        # Crisp metallic white diamond heart
        core = np.exp(-(r * r) / (0.14 ** 2))
        body = body * (1.0 - 0.55 * core[..., None]) + np.array([1.0, 1.0, 1.0]) * (0.72 * core[..., None])
    else:
        # Deep jewel absorption gradient + high-contrast pavilion sparkle
        # Top-left shadow side is deeper velvet, bottom-right is radiant backlit crystal
        diag = np.clip((rx * 0.6 + ry * 0.7) * 0.5 + 0.45, 0.0, 1.0)
        body_base = deep[None, None, :] * (1.0 - diag[..., None]) + base[None, None, :] * diag[..., None]

        # Table shows crisp high-contrast refracted pavilion facets!
        table_color = (
            deep[None, None, :] * (1.0 - pav_val[..., None]) * 0.85
            + base[None, None, :] * (pav_val[..., None] * 0.88)
            + bright[None, None, :] * ((pav_val ** 2.6)[..., None] * 0.55)
        )
        # Crown facets have bold planar shading (distinct tones per facet!)
        crown_shade = 0.24 + 0.95 * (ndotl1 ** 1.15) + 0.38 * (ndotl2 ** 1.2)
        crown_color = body_base * crown_shade[..., None] + bright[None, None, :] * ((ndotl1 ** 3.2)[..., None] * 0.22)

        body = np.where(is_table[..., None], table_color, crown_color)

        # Focused internal caustic bloom (bottom-right backlit jewel glow, controlled so never washed out)
        caustic_spot = np.exp(-(((rx - 0.14) ** 2 + (ry - 0.18) ** 2) / 0.11))
        caustic_strength = 0.22 if is_diamond else 0.46
        body = body + caustic[None, None, :] * (caustic_spot * (0.4 + 0.6 * pav_val) * caustic_strength)[..., None]

        # Diagonal razor-sharp glass reflection sheen across upper-left of table!
        sheen_band = np.clip(1.0 - np.abs(rx * 0.72 + ry * 0.72 + 0.22) / 0.26, 0.0, 1.0) ** 2.4
        body += np.array([1.0, 1.0, 1.0]) * (sheen_band * is_table * (0.28 if is_diamond else 0.34))[..., None]

        if is_diamond:
            # Crisp icy sapphire & violet-cyan prismatic fire on facets!
            fire_blue = np.clip(np.sin(pav_active_idx * 2.1 + 0.5), 0.0, 1.0)
            fire_cyan = np.clip(np.cos(pav_active_idx * 1.7), 0.0, 1.0)
            fire_rose = np.clip(np.sin(pav_active_idx * 3.3 + 1.2), 0.0, 1.0)
            body += np.array([0.08, 0.32, 0.62]) * (fire_blue * (0.28 + 0.22 * (1.0 - is_table)))[..., None]
            body += np.array([0.14, 0.48, 0.56]) * (fire_cyan * 0.18)[..., None]
            body += np.array([0.42, 0.18, 0.44]) * (fire_rose * (1.0 - is_table) * 0.16)[..., None]

    # Specular highlights (mirror reflections)
    spec1 = (ndoth1 ** 64) * 1.20 + (ndoth1 ** 14) * 0.22
    spec2 = (ndoth2 ** 36) * 0.45
    spec3 = (ndoth3 ** 48) * 0.42
    rgb = body + np.array([1.0, 1.0, 1.0]) * (spec1 + spec2 + spec3)[..., None]

    # Crisp luminous facet ridges
    # 1. Table border bevel ridge
    table_ridge = np.exp(-((table_sdf) ** 2) / (0.011 ** 2))
    ridge_dir = np.clip((-rx * 0.65 - ry * 0.65) + 0.58, 0.22, 1.0)
    rgb += (bright[None, None, :] * 0.42 + 0.58) * (table_ridge * ridge_dir * 0.72)[..., None]

    # 2. Internal pavilion sparkle lines on table
    rgb += (bright[None, None, :] * 0.5 + 0.5) * (pav_seam * is_table * 0.45)[..., None]

    # 3. Crown facet creases
    fid_dx = (np.abs(np.diff(facet_id, axis=1, prepend=facet_id[:, :1])) > 0).astype(np.float32)
    fid_dy = (np.abs(np.diff(facet_id, axis=0, prepend=facet_id[:1, :])) > 0).astype(np.float32)
    seams = np.clip(fid_dx + fid_dy, 0.0, 1.0) * (~is_table).astype(np.float32)
    seams_blur = (
        seams + np.roll(seams, 1, 0) + np.roll(seams, -1, 0)
        + np.roll(seams, 1, 1) + np.roll(seams, -1, 1)
    ) / 5.0
    rgb += (bright[None, None, :] * 0.45 + 0.55) * (seams_blur * 0.68)[..., None]

    # 4. Crisp dark jewel outline + inner Fresnel rim light (makes silhouette POP!)
    rim_dark = np.exp(-((sdf + 0.010) ** 2) / (0.020 ** 2))
    rgb *= (1.0 - rim_dark[..., None] * 0.58)
    fresnel = ((1.0 - ndotv) ** 2.4) * np.exp(-((sdf + 0.032) ** 2) / (0.040 ** 2))
    rgb += (bright[None, None, :] * 0.45 + 0.55) * (fresnel * 0.52)[..., None]

    # 5. Signature crisp 4-point diamond star glint
    gx, gy = glint_pos
    dx = x - gx
    dy = y - gy
    gr = np.sqrt(dx * dx + dy * dy)
    star_core = np.exp(-(gr * gr) / (0.028 ** 2))
    star_h = np.exp(-(dy * dy) / (0.007 ** 2)) * np.exp(-(dx * dx) / (0.145 ** 2))
    star_v = np.exp(-(dx * dx) / (0.007 ** 2)) * np.exp(-(dy * dy) / (0.145 ** 2))
    glint = np.clip(star_core * 1.15 + (star_h + star_v) * 0.72, 0.0, 1.25)
    glint_mask = np.clip(alpha + 0.25 * np.exp(-np.maximum(sdf, 0.0) / 0.035), 0.0, 1.0)
    rgb += np.array([1.0, 1.0, 1.0]) * (glint * glint_mask * 0.95)[..., None]

    rgb = np.clip(rgb, 0.0, 1.0)
    out_alpha = np.clip(np.maximum(alpha, glint * glint_mask * 0.75), 0.0, 1.0)

    rgba = np.zeros((H, W, 4), dtype=np.uint8)
    rgba[..., :3] = (rgb * 255.0).astype(np.uint8)
    rgba[..., 3] = (out_alpha * 255.0).astype(np.uint8)

    img = Image.fromarray(rgba, mode="RGBA")
    return img.resize((FINAL_SIZE, FINAL_SIZE), Image.Resampling.LANCZOS)


def make_grid():
    lin = np.linspace(-1.0, 1.0, RENDER_SIZE, dtype=np.float32)
    return np.meshgrid(lin, lin)


def regular_polygon(n, radius=0.81, rot_deg=0.0):
    verts = []
    for i in range(n):
        a = math.radians(rot_deg + i * (360.0 / n))
        verts.append((math.cos(a) * radius, math.sin(a) * radius))
    return ensure_screen_cw(verts)


def cushion_square(r=0.78, bevel=0.20):
    c = r - bevel
    return ensure_screen_cw([
        (-c, -r), (c, -r), (r, -c), (r, c),
        (c, r), (-c, r), (-r, c), (-r, -c)
    ])


def classic_diamond_profile():
    return ensure_screen_cw([
        (-0.48, -0.70), (0.48, -0.70),
        (0.84, -0.20), (0.0, 0.84), (-0.84, -0.20),
    ])


def teardrop_polygon():
    return ensure_screen_cw([
        (0.0, -0.84), (0.24, -0.58), (0.48, -0.24),
        (0.66, 0.08), (0.72, 0.34), (0.64, 0.56),
        (0.44, 0.72), (0.18, 0.80), (-0.18, 0.80),
        (-0.44, 0.72), (-0.64, 0.56), (-0.72, 0.34),
        (-0.66, 0.08), (-0.48, -0.24), (-0.24, -0.58),
    ])


def rounded_trillion():
    corners = [(0.0, -0.76), (0.81, 0.68), (-0.81, 0.68)]
    verts = []
    for i in range(3):
        p_prev = np.array(corners[(i - 1) % 3])
        p_curr = np.array(corners[i])
        p_next = np.array(corners[(i + 1) % 3])
        u1 = (p_prev - p_curr) / np.linalg.norm(p_prev - p_curr)
        u2 = (p_next - p_curr) / np.linalg.norm(p_next - p_curr)
        b = 0.17
        verts.append(tuple(p_curr + u1 * b))
        verts.append(tuple(p_curr + (u1 + u2) * (b * 0.28)))
        verts.append(tuple(p_curr + u2 * b))
    return ensure_screen_cw(verts)


def generate_nova_star():
    """Razor-sharp, crystalline 8-pointed celestial supernova star gem!"""
    x, y = make_grid()
    r = np.sqrt(x * x + y * y) + 1e-6
    theta = np.arctan2(y, x)

    # Sharp straight-edged 8-pointed star (2 overlapping rotated squares / octagram!)
    # Max radius at angles 0, 45, 90, ... (or 22.5 offset) using exact triangle-wave radius
    n_pts = 8
    sec = 2.0 * math.pi / n_pts
    a_local = np.abs(((theta + math.pi) % sec) - sec * 0.5) / (sec * 0.5)  # 0 at valley, 1 at tip
    # Alternate 4 major points (0.88) and 4 minor points (0.72) for iconic celestial compass star!
    pt_idx = np.floor((theta + math.pi + sec * 0.5) / sec).astype(np.int32)
    is_major = (pt_idx % 2) == 0
    tip_r = np.where(is_major, 0.88, 0.72)
    valley_r = 0.34
    # Sharp straight crystal rays
    t_sharp = 1.0 - np.abs(((theta + math.pi + sec * 0.5) % sec) / (sec * 0.5) - 1.0)
    # Exact polar line equation between valley (r=0.34) and tip (r=tip_r)
    star_r = valley_r + (tip_r - valley_r) * (t_sharp ** 1.65)

    sdf = r - star_r
    aa = 2.0 / RENDER_SIZE
    alpha = np.clip(0.5 - sdf / (aa * 2.5), 0.0, 1.0)

    # Crisp split crystal ridge down the spine of every single ray!
    ray_side = np.where((((theta + math.pi + sec * 0.5) % sec) / sec) < 0.5, -1.0, 1.0)
    nx = np.cos(theta) * 0.42 + (-np.sin(theta)) * ray_side * 0.62
    ny = np.sin(theta) * 0.42 + (np.cos(theta)) * ray_side * 0.62
    nz = np.sqrt(np.clip(1.0 - nx * nx - ny * ny, 0.08, 1.0))
    nvec = normalize(np.stack([nx, ny, nz], axis=-1))

    is_table = r < 0.23
    table_sdf = r - 0.23
    h = np.clip(1.0 - r / star_r, 0.0, 1.0)
    fid = pt_idx * 2 + (ray_side > 0).astype(np.int32)

    img = shade_gem(
        x, y, alpha, nvec, sdf, table_sdf, fid, is_table, h,
        base_color=(1.0, 0.66, 0.08),
        deep_color=(0.44, 0.08, 0.62),
        bright_color=(1.0, 0.96, 0.64),
        caustic_color=(0.35, 0.94, 1.0),
        pavilion_folds=8,
        is_diamond=False,
        rainbow_mode=False,
        glint_pos=(0.0, 0.0),
    )
    arr = np.array(img, dtype=np.float32) / 255.0
    lin = np.linspace(-1.0, 1.0, FINAL_SIZE, dtype=np.float32)
    gx, gy = np.meshgrid(lin, lin)
    gr = np.sqrt(gx * gx + gy * gy)
    core = np.exp(-(gr * gr) / (0.14 ** 2))
    arr[..., :3] = np.clip(arr[..., :3] + core[..., None] * np.array([1.0, 0.97, 0.85]) * 0.65, 0.0, 1.0)
    arr[..., 3] = np.clip(np.maximum(arr[..., 3], core * 0.65), 0.0, 1.0)
    return Image.fromarray((arr * 255).astype(np.uint8), mode="RGBA")


def generate_all_gems():
    x, y = make_grid()

    specs = [
        dict(
            name="gem_ruby.png",
            verts=cushion_square(0.79, 0.21),
            table_scale=0.50,
            base=(0.94, 0.09, 0.22),
            deep=(0.34, 0.01, 0.07),
            bright=(1.00, 0.54, 0.60),
            caustic=(1.00, 0.30, 0.38),
            pavilion_folds=8,
            glint=(-0.29, -0.31),
        ),
        dict(
            name="gem_sapphire.png",
            verts=regular_polygon(16, radius=0.81, rot_deg=11.25),
            table_scale=0.50,
            base=(0.08, 0.44, 0.98),
            deep=(0.01, 0.09, 0.42),
            bright=(0.56, 0.86, 1.00),
            caustic=(0.24, 0.76, 1.00),
            pavilion_folds=12,
            glint=(-0.28, -0.28),
        ),
        dict(
            name="gem_emerald.png",
            verts=regular_polygon(6, radius=0.84, rot_deg=30.0),
            table_scale=0.52,
            base=(0.02, 0.78, 0.38),
            deep=(0.01, 0.22, 0.12),
            bright=(0.56, 1.00, 0.74),
            caustic=(0.22, 0.98, 0.58),
            pavilion_folds=12,
            glint=(-0.24, -0.32),
        ),
        dict(
            name="gem_amethyst.png",
            verts=rounded_trillion(),
            table_scale=0.46,
            base=(0.68, 0.16, 0.96),
            deep=(0.22, 0.02, 0.42),
            bright=(0.94, 0.62, 1.00),
            caustic=(0.88, 0.40, 1.00),
            pavilion_folds=9,
            glint=(-0.08, -0.30),
            center_offset=(0.0, 0.16),
        ),
        dict(
            name="gem_topaz.png",
            verts=ensure_screen_cw([(0.0, -0.86), (0.76, 0.0), (0.0, 0.86), (-0.76, 0.0)]),
            table_scale=0.48,
            base=(0.98, 0.66, 0.04),
            deep=(0.44, 0.18, 0.01),
            bright=(1.00, 0.94, 0.52),
            caustic=(1.00, 0.84, 0.22),
            pavilion_folds=8,
            glint=(-0.18, -0.26),
        ),
        dict(
            name="gem_diamond.png",
            verts=classic_diamond_profile(),
            table_scale=0.48,
            base=(0.66, 0.80, 0.94),
            deep=(0.24, 0.36, 0.56),
            bright=(1.00, 1.00, 1.00),
            caustic=(0.76, 0.94, 1.00),
            pavilion_folds=10,
            is_diamond=True,
            glint=(-0.30, -0.34),
            center_offset=(0.0, -0.08),
        ),
        dict(
            name="gem_aquamarine.png",
            verts=teardrop_polygon(),
            table_scale=0.46,
            base=(0.04, 0.82, 0.92),
            deep=(0.01, 0.26, 0.42),
            bright=(0.68, 1.00, 1.00),
            caustic=(0.30, 0.98, 1.00),
            pavilion_folds=10,
            glint=(-0.16, -0.18),
            center_offset=(0.0, 0.16),
        ),
        dict(
            name="gem_rainbow.png",
            verts=regular_polygon(12, radius=0.82, rot_deg=15.0),
            table_scale=0.48,
            base=(1.0, 1.0, 1.0),
            deep=(0.15, 0.15, 0.25),
            bright=(1.0, 1.0, 1.0),
            caustic=(1.0, 1.0, 1.0),
            pavilion_folds=12,
            rainbow_mode=True,
            glint=(-0.24, -0.24),
        ),
    ]

    for s in specs:
        alpha, nvec, sdf, table_sdf, fid, is_table, h = poly_sdf_and_facets(
            x, y, s["verts"], table_scale=s["table_scale"]
        )
        img = shade_gem(
            x, y, alpha, nvec, sdf, table_sdf, fid, is_table, h,
            base_color=s["base"],
            deep_color=s["deep"],
            bright_color=s["bright"],
            caustic_color=s["caustic"],
            pavilion_folds=s["pavilion_folds"],
            is_diamond=s.get("is_diamond", False),
            rainbow_mode=s.get("rainbow_mode", False),
            glint_pos=s["glint"],
            center_offset=s.get("center_offset", (0.0, 0.0)),
        )
        path = os.path.join(OUT_DIR, s["name"])
        img.save(path, "PNG")
        print(f"Saved {path}")

    nova = generate_nova_star()
    nova.save(os.path.join(OUT_DIR, "gem_nova.png"), "PNG")
    print("Saved gem_nova.png")


if __name__ == "__main__":
    generate_all_gems()
