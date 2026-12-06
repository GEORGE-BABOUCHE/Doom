# Builds the cartoon props in Blender (exec inside Blender). Coordinates are written in ROBLOX studs/axes
# (x right, y up, z back; -z = forward) relative to each prop's attach point, then converted to Blender (x, -z, y).
# Every mesh is one flat colour (SmoothPlastic in game); bevel modifiers give soft toy-like edges.
import bpy, bmesh, math, json
from mathutils import Vector, Matrix, Euler

COL = "Props"
PALETTE = {
    "gun": (58, 62, 74), "gunDark": (32, 34, 42), "olive": (112, 124, 80), "lens": (255, 90, 60),
    "nade": (92, 112, 70), "nadeDark": (60, 72, 46), "metal": (150, 156, 170), "pin": (232, 184, 64),
    "capRed": (205, 40, 50), "capWhite": (240, 240, 245), "capBlue": (40, 72, 172), "strap": (92, 60, 38),
    "steel": (150, 156, 170), "steelLight": (186, 192, 206), "steelDark": (74, 78, 92), "leather": (122, 82, 52), "wrap": (88, 58, 36),
    "doomSteel": (170, 176, 190), "doomDark": (40, 42, 52), "doomGlow": (90, 255, 130),
    "ironRed": (178, 32, 38), "ironGold": (228, 178, 62), "ironGlow": (210, 245, 255), "ironDark": (60, 20, 24),
    "spiderBlack": (25, 25, 30), "spiderWhite": (240, 240, 245),
    "kitWhite": (236, 236, 240), "kitRed": (210, 44, 50),
}
SPEC = {}  # object name -> {prop, color, neon}
PRIMS = []  # primitive list for the Roblox part rebuild (roblox space, prop offset still in x)


def rb(v):
    return Vector((v[0], -v[2], v[1]))


def col():
    c = bpy.data.collections.get(COL)
    if not c:
        c = bpy.data.collections.new(COL)
        bpy.context.scene.collection.children.link(c)
    return c


def mat(key):
    m = bpy.data.materials.get("P_" + key)
    if not m:
        m = bpy.data.materials.new("P_" + key)
        m.use_nodes = True
        r, g, b = PALETTE[key]
        lin = [((c / 255) / 12.92 if c / 255 <= 0.04045 else ((c / 255 + 0.055) / 1.055) ** 2.4) for c in (r, g, b)]
        bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs[0].default_value = (*lin, 1)
        bsdf.inputs["Roughness"].default_value = 0.45
        m.diffuse_color = (*lin, 1)
    return m


def finish(obj, prop, key, bevel=0.03, neon=False, segs=2):
    obj.data.materials.clear()
    obj.data.materials.append(mat(key))
    for c in obj.users_collection:
        c.objects.unlink(obj)
    col().objects.link(obj)
    if bevel > 0:
        m = obj.modifiers.new("Bevel", "BEVEL")
        m.width, m.segments, m.limit_method = bevel, segs, "ANGLE"
        m.angle_limit = math.radians(40)
        m.harden_normals = False
    for p in obj.data.polygons:
        p.use_smooth = False
    SPEC[obj.name] = {"prop": prop, "color": PALETTE[key], "neon": neon}
    obj["prop"] = prop
    return obj


def mesh_from_bm(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def box(name, prop, key, c, s, rot=(0, 0, 0), bevel=0.03, neon=False):
    PRIMS.append({"n": name, "p": prop, "k": "box", "c": list(c), "s": list(s), "r": list(rot), "col": PALETTE[key], "neon": neon})
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))  # roblox-space local
    R = Euler([math.radians(a) for a in rot], "XYZ").to_matrix()
    for v in bm.verts:
        v.co = rb(R @ v.co + Vector(c))
    return finish(mesh_from_bm(name, bm), prop, key, bevel, neon)


def cyl(name, prop, key, c, r, h, axis="y", rot=(0, 0, 0), verts=24, bevel=0.02, neon=False, r2=None):
    """Cylinder along a roblox axis (y default); r2 = top radius for cones/tapers."""
    PRIMS.append({"n": name, "p": prop, "k": "cyl", "c": list(c), "rad": r, "h": h, "axis": axis, "r": list(rot), "col": PALETTE[key], "neon": neon})
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=verts, radius1=r, radius2=r2 if r2 is not None else r, depth=h)
    # created along local z; orient to roblox axis
    to = {"y": Matrix.Rotation(math.radians(-90), 3, "X"), "x": Matrix.Rotation(math.radians(90), 3, "Y"), "z": Matrix.Identity(3)}[axis]
    R = Euler([math.radians(a) for a in rot], "XYZ").to_matrix()
    for v in bm.verts:
        v.co = rb(R @ (to @ v.co) + Vector(c))
    return finish(mesh_from_bm(name, bm), prop, key, bevel, neon)


def ball(name, prop, key, c, r, scale=(1, 1, 1), bevel=0, neon=False, seg=16, rings=10):
    PRIMS.append({"n": name, "p": prop, "k": "ball", "c": list(c), "s": [2 * r * scale[0], 2 * r * scale[1], 2 * r * scale[2]], "r": [0, 0, 0], "col": PALETTE[key], "neon": neon})
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r)
    for v in bm.verts:
        v.co = rb(Vector((v.co.x * scale[0], v.co.z * scale[1], -v.co.y * scale[2])) + Vector(c))
    o = finish(mesh_from_bm(name, bm), prop, key, bevel, neon)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def torus(name, prop, key, c, R, r, axis="y", rot=(0, 0, 0), maj=20, mn=8):
    PRIMS.append({"n": name, "p": prop, "k": "torus", "c": list(c), "R": R, "rad": r, "axis": axis, "r": list(rot), "col": PALETTE[key], "neon": False})
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=maj, minor_segments=mn)
    o = bpy.context.active_object
    o.name = name
    to = {"y": Matrix.Rotation(math.radians(-90), 4, "X"), "x": Matrix.Rotation(math.radians(90), 4, "Y"), "z": Matrix.Identity(4)}[axis]
    Rm = Euler([math.radians(a) for a in rot], "XYZ").to_matrix().to_4x4()
    for v in o.data.vertices:
        p = Rm @ (to @ v.co)
        v.co = rb(p.to_3d() + Vector(c))
    o = finish(o, prop, key, 0)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def star(name, prop, key, c, ro, ri, depth, rot=(0, 0, 0)):
    """5-point star in the roblox XY plane, extruded along z, point up."""
    PRIMS.append({"n": name, "p": prop, "k": "star", "c": list(c), "ro": ro, "ri": ri, "h": depth, "r": list(rot), "col": PALETTE[key], "neon": False})
    bm = bmesh.new()
    pts = []
    for i in range(10):
        a = math.pi / 2 + i * math.pi / 5
        rr = ro if i % 2 == 0 else ri
        pts.append((math.cos(a) * rr, math.sin(a) * rr))
    R = Euler([math.radians(a) for a in rot], "XYZ").to_matrix()
    front = [bm.verts.new(rb(R @ Vector((x, y, -depth / 2)) + Vector(c))) for x, y in pts]
    back = [bm.verts.new(rb(R @ Vector((x, y, depth / 2)) + Vector(c))) for x, y in pts]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    for i in range(10):
        j = (i + 1) % 10
        bm.faces.new([front[i], back[i], back[j], front[j]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(mesh_from_bm(name, bm), prop, key, 0.012)


def clear():
    c = bpy.data.collections.get(COL)
    if c:
        for o in list(c.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    SPEC.clear()
    PRIMS.clear()
