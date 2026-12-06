# Prop definitions (exec after props.py). Each prop is built at the origin = its attach point (roblox axes):
#  Rifle: pistol grip, barrel toward -z, sights up (+y).        Grenade: centre.
#  Shield: centre of the back face, front faces -z, star point up.  Hammer: handle grip, head up (+y), faces +-z.
#  DoomMask / IronHelmet / SpiderEyes: R6 head centre, face toward -z.  Medkit: handle, box below.
# OFFSET spreads them apart in Blender only (export moves each back to the origin).
OFFSET = {"Rifle": 40, "Grenade": 46, "Shield": 50, "Hammer": 55, "DoomMask": 60, "IronHelmet": 64, "SpiderEyes": 68, "Medkit": 72}


def at(prop, x, y, z):
    return (x + OFFSET[prop], y, z)


def build_rifle():
    P = "Rifle"
    box("Rifle_Receiver", P, "gun", at(P, 0, 0.34, -0.25), (0.34, 0.5, 1.5), bevel=0.05)
    box("Rifle_Stock", P, "gun", at(P, 0, 0.26, 1.05), (0.28, 0.42, 1.1), rot=(-4, 0, 0), bevel=0.06)
    box("Rifle_StockToe", P, "gun", at(P, 0, 0.02, 1.25), (0.26, 0.3, 0.8), rot=(-22, 0, 0), bevel=0.05)
    box("Rifle_Rail", P, "gunDark", at(P, 0, 0.62, -0.95), (0.18, 0.06, 1.1), bevel=0.0)
    box("Rifle_Butt", P, "gunDark", at(P, 0, 0.2, 1.64), (0.32, 0.62, 0.12), rot=(-4, 0, 0), bevel=0.03)
    box("Rifle_Grip", P, "gunDark", at(P, 0, -0.18, 0.1), (0.24, 0.58, 0.26), rot=(-16, 0, 0), bevel=0.05)
    box("Rifle_Mag", P, "olive", at(P, 0, -0.26, -0.62), (0.24, 0.66, 0.34), rot=(12, 0, 0), bevel=0.05)
    box("Rifle_Guard", P, "olive", at(P, 0, 0.34, -1.42), (0.4, 0.44, 0.95), bevel=0.06)
    for i, z in enumerate((-1.2, -1.45, -1.7)):
        box(f"Rifle_Slot{i}", P, "gunDark", at(P, 0, 0.34, z), (0.42, 0.18, 0.08), bevel=0.0)
    cyl("Rifle_Barrel", P, "gunDark", at(P, 0, 0.38, -2.25), 0.085, 0.7, axis="z", verts=12)
    cyl("Rifle_Muzzle", P, "gunDark", at(P, 0, 0.38, -2.68), 0.13, 0.26, axis="z", verts=12)
    box("Rifle_FrontSight", P, "gunDark", at(P, 0, 0.66, -1.82), (0.08, 0.22, 0.1), bevel=0.0)
    box("Rifle_Optic", P, "gunDark", at(P, 0, 0.74, -0.32), (0.24, 0.26, 0.56), bevel=0.05)
    box("Rifle_Lens", P, "lens", at(P, 0, 0.76, -0.61), (0.16, 0.14, 0.03), bevel=0.0, neon=True)
    box("Rifle_Trigger", P, "gunDark", at(P, 0, 0.0, -0.12), (0.2, 0.08, 0.36), bevel=0.0)


def build_grenade():
    P = "Grenade"
    ball("Grenade_Body", P, "nade", at(P, 0, 0, 0), 0.3, scale=(1, 1.18, 1), seg=12, rings=8)
    cyl("Grenade_Band", P, "nadeDark", at(P, 0, 0.02, 0), 0.305, 0.08, verts=12, bevel=0)
    cyl("Grenade_Band2", P, "nadeDark", at(P, 0, 0.0, 0), 0.305, 0.08, axis="x", verts=12, bevel=0)
    cyl("Grenade_Fuse", P, "metal", at(P, 0, 0.4, 0), 0.11, 0.16, verts=10, bevel=0.01)
    box("Grenade_Spoon", P, "metal", at(P, 0, 0.18, 0.2), (0.12, 0.5, 0.05), rot=(-14, 0, 0), bevel=0.01)
    torus("Grenade_Pin", P, "pin", at(P, 0.17, 0.42, 0), 0.09, 0.022, axis="z")


def build_shield():
    P = "Shield"
    # tiers step forward (-z) toward the centre: a toy-like dished shield
    cyl("Shield_Outer", P, "capRed", at(P, 0, 0, -0.06), 1.3, 0.16, axis="z", verts=40, bevel=0.05)
    cyl("Shield_White", P, "capWhite", at(P, 0, 0, -0.12), 1.02, 0.14, axis="z", verts=40, bevel=0.04)
    cyl("Shield_Inner", P, "capRed", at(P, 0, 0, -0.17), 0.74, 0.14, axis="z", verts=36, bevel=0.035)
    cyl("Shield_Core", P, "capBlue", at(P, 0, 0, -0.22), 0.48, 0.14, axis="z", verts=32, bevel=0.03)
    star("Shield_Star", P, "capWhite", at(P, 0, 0, -0.3), 0.42, 0.17, 0.06)
    box("Shield_StrapA", P, "strap", at(P, 0, 0.32, 0.06), (0.9, 0.16, 0.1), bevel=0.02)
    box("Shield_StrapB", P, "strap", at(P, 0, -0.32, 0.06), (0.9, 0.16, 0.1), bevel=0.02)


def build_hammer():
    P = "Hammer"
    cyl("Hammer_Handle", P, "leather", at(P, 0, 0.15, 0), 0.11, 1.6, verts=12, bevel=0.02)
    for i, y in enumerate((-0.35, 0.05, 0.45)):
        cyl(f"Hammer_Wrap{i}", P, "wrap", at(P, 0, y, 0), 0.125, 0.07, verts=12, bevel=0.0)
    cyl("Hammer_Pommel", P, "steelDark", at(P, 0, -0.72, 0), 0.16, 0.16, verts=12, bevel=0.03)
    torus("Hammer_Strap", P, "wrap", at(P, 0, -0.98, 0), 0.17, 0.035, axis="x")
    cyl("Hammer_Collar", P, "steelDark", at(P, 0, 0.92, 0), 0.16, 0.14, verts=12, bevel=0.02)
    box("Hammer_Head", P, "steel", at(P, 0, 1.32, 0), (0.78, 0.7, 1.3), bevel=0.09)
    box("Hammer_FaceA", P, "steelLight", at(P, 0, 1.32, -0.665), (0.56, 0.5, 0.06), bevel=0.02)
    box("Hammer_FaceB", P, "steelLight", at(P, 0, 1.32, 0.665), (0.56, 0.5, 0.06), bevel=0.02)
    box("Hammer_BandTop", P, "steelDark", at(P, 0, 1.32, 0), (0.82, 0.12, 1.06), bevel=0.02)


def build_doom_mask():
    P = "DoomMask"
    box("DoomMask_Plate", P, "doomSteel", at(P, 0, -0.02, -0.66), (1.18, 1.12, 0.14), bevel=0.06)
    box("DoomMask_Brow", P, "doomSteel", at(P, 0, 0.27, -0.74), (1.22, 0.16, 0.12), rot=(-6, 0, 0), bevel=0.04)
    box("DoomMask_EyeR", P, "doomDark", at(P, 0.24, 0.12, -0.735), (0.32, 0.11, 0.04), bevel=0.0)
    box("DoomMask_EyeL", P, "doomDark", at(P, -0.24, 0.12, -0.735), (0.32, 0.11, 0.04), bevel=0.0)
    box("DoomMask_GlowR", P, "doomGlow", at(P, 0.24, 0.12, -0.75), (0.26, 0.07, 0.02), bevel=0.0, neon=True)
    box("DoomMask_GlowL", P, "doomGlow", at(P, -0.24, 0.12, -0.75), (0.26, 0.07, 0.02), bevel=0.0, neon=True)
    box("DoomMask_Nose", P, "doomSteel", at(P, 0, -0.06, -0.75), (0.14, 0.34, 0.08), bevel=0.03)
    box("DoomMask_CheekR", P, "doomSteel", at(P, 0.42, -0.2, -0.73), (0.26, 0.5, 0.06), rot=(0, 0, 8), bevel=0.02)
    box("DoomMask_CheekL", P, "doomSteel", at(P, -0.42, -0.2, -0.73), (0.26, 0.5, 0.06), rot=(0, 0, -8), bevel=0.02)
    for i, x in enumerate((-0.15, -0.05, 0.05, 0.15)):
        box(f"DoomMask_Grille{i}", P, "doomDark", at(P, x, -0.36, -0.735), (0.05, 0.2, 0.04), bevel=0.0)
    for i, (x, y) in enumerate(((0.5, 0.38), (-0.5, 0.38), (0.5, -0.5), (-0.5, -0.5))):
        cyl(f"DoomMask_Rivet{i}", P, "doomDark", at(P, x, y, -0.735), 0.04, 0.03, axis="z", verts=8, bevel=0)


def build_iron_helmet():
    P = "IronHelmet"
    box("IronHelmet_Shell", P, "ironRed", at(P, 0, 0.04, 0.04), (1.32, 1.3, 1.26), bevel=0.2)
    box("IronHelmet_Face", P, "ironGold", at(P, 0, -0.04, -0.62), (1.02, 1.0, 0.12), bevel=0.06)
    box("IronHelmet_Chin", P, "ironGold", at(P, 0, -0.44, -0.6), (0.62, 0.22, 0.14), bevel=0.05)
    box("IronHelmet_EyeR", P, "ironGlow", at(P, 0.24, 0.14, -0.69), (0.3, 0.08, 0.02), rot=(0, 0, -6), bevel=0.0, neon=True)
    box("IronHelmet_EyeL", P, "ironGlow", at(P, -0.24, 0.14, -0.69), (0.3, 0.08, 0.02), rot=(0, 0, 6), bevel=0.0, neon=True)
    box("IronHelmet_Mouth", P, "ironDark", at(P, 0, -0.3, -0.685), (0.34, 0.04, 0.02), bevel=0.0)
    cyl("IronHelmet_EarR", P, "ironGold", at(P, 0.67, 0.0, 0.02), 0.22, 0.06, axis="x", verts=16, bevel=0.015)
    cyl("IronHelmet_EarL", P, "ironGold", at(P, -0.67, 0.0, 0.02), 0.22, 0.06, axis="x", verts=16, bevel=0.015)


def build_spider_eyes():
    P = "SpiderEyes"
    for side, sx in (("R", 1), ("L", -1)):
        cyl(f"SpiderEyes_Rim{side}", P, "spiderBlack", at(P, 0.25 * sx, 0.16, -0.63), 0.24, 0.04, axis="z", verts=24, bevel=0.0)
        cyl(f"SpiderEyes_Lens{side}", P, "spiderWhite", at(P, 0.25 * sx, 0.16, -0.655), 0.18, 0.03, axis="z", verts=24, bevel=0.0)
    # squash the round lenses into the classic wide teardrop (scale x in the eye's own frame)
    for n in ("SpiderEyes_RimR", "SpiderEyes_RimL", "SpiderEyes_LensR", "SpiderEyes_LensL"):
        o = bpy.data.objects[n]
        sx = 1 if n.endswith("R") else -1
        cx = OFFSET[P] + 0.25 * sx
        a = math.radians(22 * sx)  # outer corner up, inner corner down toward the nose
        for v in o.data.vertices:
            # blender (x, y=-z, z=y): local offset around the eye centre in the face plane (x, z)
            dx, dz = v.co.x - cx, v.co.z - 0.16
            u = dx * math.cos(a) + dz * math.sin(a)      # along the eye's long axis
            w = -dx * math.sin(a) + dz * math.cos(a)
            u *= 1.18; w *= 0.72
            if u * sx < 0: w *= 0.75  # narrower toward the nose: teardrop
            v.co.x = cx + u * math.cos(a) - w * math.sin(a)
            v.co.z = 0.16 + u * math.sin(a) + w * math.cos(a)
    for pr in PRIMS:  # the Roblox rebuild draws the lenses as tilted ellipses (cylinder mesh, scaled)
        if pr["n"].startswith("SpiderEyes_"):
            sx = 1 if pr["n"].endswith("R") else -1
            pr["k"], pr["r"] = "ellipse", [0, 0, 22 * sx]
            pr["s"] = [2 * pr["rad"] * 1.18, 2 * pr["rad"] * 0.72 * 0.875, pr["h"]]


def build_medkit():
    P = "Medkit"
    box("Medkit_Box", P, "kitWhite", at(P, 0, -0.42, 0), (0.86, 0.6, 0.34), bevel=0.06)
    box("Medkit_CrossV", P, "kitRed", at(P, 0, -0.42, -0.18), (0.14, 0.38, 0.02), bevel=0.0)
    box("Medkit_CrossH", P, "kitRed", at(P, 0, -0.42, -0.18), (0.38, 0.14, 0.02), bevel=0.0)
    box("Medkit_Handle", P, "kitRed", at(P, 0, -0.04, 0), (0.44, 0.08, 0.1), bevel=0.02)


def build_all():
    clear()
    build_rifle(); build_grenade(); build_shield(); build_hammer(); build_doom_mask(); build_iron_helmet(); build_spider_eyes(); build_medkit()
    return len(SPEC)


ART = r"C:\Users\Abdellatif\Documents\RobloxGitProjects\projectDoom\art\props"


def dump_prims():
    """PRIMS (filled by build_all) -> props_prims.json with the viewing offset removed; then run node art/tools/gen_props.js."""
    import json
    out = []
    for pr in PRIMS:
        q = dict(pr)
        q["c"] = [round(pr["c"][0] - OFFSET[pr["p"]], 4), round(pr["c"][1], 4), round(pr["c"][2], 4)]
        out.append(q)
    json.dump(out, open(ART + r"\props_prims.json", "w"))
    return len(out)


def export_glb():
    """All prop meshes, each moved to its attach point (the origin), bevels applied -> props.glb (one Model upload)."""
    objs = [o for o in bpy.data.collections[COL].objects if o.type == "MESH" and "prop" in o]
    for o in objs:
        o.location.x -= OFFSET[o["prop"]]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.hide_set(False); o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=ART + r"\props.glb", export_format="GLB", use_selection=True, export_apply=True, export_yup=True, export_animations=False, export_skins=False)
    for o in objs:
        o.location.x += OFFSET[o["prop"]]
    return len(objs)
