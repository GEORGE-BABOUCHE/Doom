# Toon particle textures (exec in Blender: uses its numpy). White shapes on transparent so ParticleEmitter.Color tints
# them; hard cel edges + a soft inner falloff, matching the flat SmoothPlastic look. Written to art/vfx/*.png (256 px).
# NOT uploaded: the game uses built-in rbxasset stand-ins (Client/Vfx.luau TEX) until the user uploads these.
import bpy, numpy as np, math, os

OUT = r"C:\Users\Abdellatif\Documents\RobloxGitProjects\projectDoom\art\vfx"
S = 256
yy, xx = np.mgrid[0:S, 0:S]
u = (xx + 0.5) / S * 2 - 1
v = (yy + 0.5) / S * 2 - 1
r = np.sqrt(u * u + v * v)
th = np.arctan2(v, u)
AA = 2.0 / S  # one pixel in uv units


def edge(d):
    """signed distance (negative inside) -> antialiased coverage"""
    return np.clip(0.5 - d / AA, 0, 1)


def save(name, alpha, shade=None):
    a = np.clip(alpha, 0, 1)
    c = np.ones_like(a) if shade is None else np.clip(shade, 0, 1)
    img = np.stack([c, c, c, a], axis=-1).astype(np.float32)
    im = bpy.data.images.get(name) or bpy.data.images.new(name, S, S, alpha=True)
    im.pixels.foreach_set(img.ravel())
    im.filepath_raw = os.path.join(OUT, name + ".png")
    im.file_format = "PNG"
    im.save()


def puff():  # cloud puff: hard rim, slightly darker lower-right for a cel-shaded ball
    d = r - 0.86
    shade = 1 - 0.2 * (1 - edge(np.hypot(u + 0.16, v - 0.16) - 0.8))  # darker crescent lower-right: cel-shaded ball (v > 0 = top of the PNG)
    save("puff", edge(d), shade)


def smoke():  # three overlapping puffs
    d = np.minimum(np.minimum(np.hypot(u + 0.32, v - 0.12) - 0.5, np.hypot(u - 0.3, v - 0.18) - 0.46), np.hypot(u, v + 0.28) - 0.52)
    lit = np.minimum(np.minimum(np.hypot(u + 0.4, v - 0.2) - 0.42, np.hypot(u - 0.22, v - 0.26) - 0.38), np.hypot(u + 0.08, v + 0.18) - 0.44)
    save("smoke", edge(d), 1 - 0.2 * (1 - edge(lit)))


def star(points, inner, name, round_=0.0):
    k = points / 2
    a = np.mod(th - math.pi / 2 + math.pi / points, 2 * math.pi / points) - math.pi / points  # angle from the nearest point (one points up)
    rad = inner + (1 - inner) * np.clip(1 - np.abs(a) / (math.pi / points), 0, 1) ** (2.6 if points == 4 else 1.6)
    save(name, edge(r - rad * 0.92 + round_))


def spark():  # tapered streak along x
    w = 0.16 * np.clip(1 - np.abs(u) / 0.95, 0, 1) ** 0.8
    save("spark", edge(np.abs(v) - w))


def ring():  # shockwave ring with a hard outer edge and a softer inner one
    outer = edge(r - 0.9)
    inner = np.clip((r - 0.55) / 0.25, 0, 1)
    save("ring", outer * inner)


def glow():
    save("glow", np.clip(1 - r, 0, 1) ** 2.2)


def bolt():  # lightning zigzag top -> bottom
    pts = [(0.1, -0.95), (-0.25, -0.35), (0.12, -0.25), (-0.18, 0.35), (0.08, 0.3), (-0.1, 0.95)]
    d = np.full(u.shape, 9.0)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        px, py = u - x0, v - y0
        bx, by = x1 - x0, y1 - y0
        h = np.clip((px * bx + py * by) / (bx * bx + by * by), 0, 1)
        d = np.minimum(d, np.hypot(px - bx * h, py - by * h))
    save("bolt", edge(d - 0.07), None)


def web():  # radial strands + 3 rings
    strands = np.min(np.stack([np.abs(np.sin(th - k * math.pi / 8)) * r for k in range(8)]), axis=0)
    rings = np.min(np.stack([np.abs(r - rr) for rr in (0.3, 0.55, 0.8)]), axis=0)
    a = np.maximum(edge(strands - 0.018), edge(rings - 0.016)) * edge(r - 0.95)
    save("web", a)


def square():  # chunky debris cube face with a dark outline
    d = np.maximum(np.abs(u), np.abs(v)) - 0.8
    outline = edge(d) * (1 - edge(d + 0.12))
    save("square", edge(d), 1 - 0.55 * outline)


def flame():  # teardrop flame, point up (v < 0 is the top row)
    d = np.hypot(u, (v - 0.25) * 1.0) - 0.55
    d = np.hypot(u, v + 0.25) - 0.55  # round bottom, point at the top (v > 0 = top of the PNG)
    tip = np.abs(u) - 0.55 * np.clip((0.95 - v) / 1.2, 0, 1)
    save("flame", edge(np.where(v > -0.25, tip, d)))


def hexes():  # energy-shield hex grid
    q = u * 4, v * 4
    x, y = q
    y2 = y / math.sqrt(3)
    a = np.abs(np.mod(x + y2, 2) - 1); b = np.abs(np.mod(x - y2, 2) - 1); c = np.abs(np.mod(2 * y2, 2) - 1)
    d = np.minimum(np.minimum(a, b), c)
    save("hex", edge(d - 0.06) * edge(r - 0.98))


def build_all():
    os.makedirs(OUT, exist_ok=True)
    puff(); smoke(); star(4, 0.1, "sparkle"); star(5, 0.42, "star"); spark(); ring(); glow(); bolt(); web(); square(); flame(); hexes()
    return sorted(os.listdir(OUT))
