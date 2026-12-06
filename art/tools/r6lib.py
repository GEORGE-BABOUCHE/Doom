# R6 animation helpers for the user's "Blocky Rig" (Blender 4.5). exec() this file inside Blender.
# Roblox convention everywhere: x = right, y = up, z = back (character faces -z). Blender: x right, y forward, z up.
# Angles in degrees, applied as CFrame.Angles(rx, ry, rz) = Rx * Ry * Rz in the PARENT part's axes about the joint pivot,
# so +rx swings a limb forward; on the root +rx tips the chest back (use -rx to lean in).
import bpy, json, math
from mathutils import Matrix, Vector, Quaternion, Euler

RIG = "Blocky Rig"
A = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))  # Blender -> Roblox
AI = A.inverted()
BONE = {"Root": "Lowertorso", "Head": "Head", "RArm": "Upperarm.R", "LArm": "Upperarm.L", "RLeg": "Upperleg.R", "LLeg": "Upperleg.L"}
LOCKED = ["Lowerarm.R", "Lowerarm.L", "Hand.R", "Hand.L", "Lowerleg.R", "Lowerleg.L", "Foot.R", "Foot.L", "Uppertorso", "Hips", "Head.001"]
FPS = 30


def rig():
    return bpy.data.objects[RIG]


def r6_mode():
    """Rigid R6 behaviour: no IK / bends, extra heads hidden, quaternion bones."""
    arm = rig()
    for pb in arm.pose.bones:
        for c in pb.constraints:
            if c.type in ("IK", "COPY_ROTATION", "TRANSFORM", "LIMIT_ROTATION") and pb.name not in ("TorsoBendy",):
                c.mute = True
        pb.rotation_mode = "QUATERNION"
    for n in ("Man Head", "Woman Head"):
        o = bpy.data.objects.get(n)
        if o:
            o.hide_set(True); o.hide_render = True
    for n in LOCKED:
        pb = arm.pose.bones[n]
        pb.location = (0, 0, 0); pb.rotation_quaternion = (1, 0, 0, 0); pb.scale = (1, 1, 1)
    bpy.context.scene.render.fps = FPS


def rbx_rot(rx=0, ry=0, rz=0):
    """Roblox CFrame.Angles(rx, ry, rz) (degrees) as a Blender-space 3x3."""
    r = (Matrix.Rotation(math.radians(rx), 3, "X") @ Matrix.Rotation(math.radians(ry), 3, "Y") @ Matrix.Rotation(math.radians(rz), 3, "Z"))
    return AI.to_3x3() @ r @ A.to_3x3()


def rbx_vec(v):
    return (AI.to_3x3() @ Vector(v))


def aim_rot(d, twist=0):
    """Rotation turning a limb that hangs straight down (-y Roblox) to point along d (Roblox, parent space), then twist about it."""
    d = Vector(d).normalized()
    down = Vector((0, -1, 0))
    q = down.rotation_difference(d)
    r = q.to_matrix() @ Matrix.Rotation(math.radians(twist), 3, "Y")
    return AI.to_3x3() @ r @ A.to_3x3()


def set_pose(key, rot3=None, loc=None):
    """rot3: Blender-space 3x3 delta in parent axes (from rbx_rot / aim_rot); loc: Roblox offset (root only)."""
    pb = rig().pose.bones[BONE[key]]
    b = pb.bone
    Rb = b.matrix_local.to_3x3()
    R = rot3 if rot3 is not None else Matrix.Identity(3)
    q = (Rb.inverted() @ R @ Rb).to_quaternion()
    pb.rotation_quaternion = q
    if loc is not None:
        pb.location = Rb.inverted() @ rbx_vec(loc)


def rest():
    for k in BONE:
        set_pose(k, None, (0, 0, 0) if k == "Root" else None)


def key(frame, pose, interp=None, only=False):
    """pose: {Root: (rx,ry,rz, x,y,z) | Head/RArm/...: (rx,ry,rz) or ('aim', (dx,dy,dz), twist)}. Unlisted bones = rest
    (only=True: unlisted bones are not keyed at all, e.g. to offset the arms a frame behind the legs)."""
    for k in BONE:
        v = pose.get(k)
        if only and v is None:
            continue
        loc = None
        if v is None:
            R = None; loc = (0, 0, 0) if k == "Root" else None
        elif v[0] == "aim":
            R = aim_rot(v[1], v[2] if len(v) > 2 else 0)
        else:
            R = rbx_rot(v[0], v[1], v[2])
            if k == "Root":
                loc = v[3:6] if len(v) >= 6 else (0, 0, 0)
        set_pose(k, R, loc)
        pb = rig().pose.bones[BONE[k]]
        q = pb.rotation_quaternion.copy()
        if k in LASTQ and q.dot(LASTQ[k]) < 0:  # keep the sign continuous: keys interpolate along the shortest arc
            q.negate(); pb.rotation_quaternion = q
        LASTQ[k] = q.copy()
        pb.keyframe_insert("rotation_quaternion", frame=frame, group=k)
        if k == "Root":
            pb.keyframe_insert("location", frame=frame, group=k)
    if interp:
        act = rig().animation_data.action
        for fc in act.fcurves:
            if only and fc.group and fc.group.name not in pose:
                continue
            for kp in fc.keyframe_points:
                if abs(kp.co.x - frame) < 0.01:
                    kp.interpolation = interp


LASTQ = {}


def new_clip(name, length, loop=True):
    LASTQ.clear()
    arm = rig()
    act = bpy.data.actions.get(name)
    if act:
        bpy.data.actions.remove(act)
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    act["loop"] = bool(loop)
    act["len"] = int(length)
    if not arm.animation_data:
        arm.animation_data_create()
    arm.animation_data.action = act
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 0, int(length)
    return act


def cycle_fix(act):
    """Make loops seamless: cyclic modifier on every curve."""
    for fc in act.fcurves:
        if not any(m.type == "CYCLES" for m in fc.modifiers):
            fc.modifiers.new("CYCLES")


def show(name):
    arm = rig()
    act = bpy.data.actions[name]
    arm.animation_data.action = act
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 0, int(act.get("len", act.frame_range[1]))


# ---- export --------------------------------------------------------------------------------------------------------
# R6 rest frames in Roblox studs (character space, HRP centre at y=3 above the ground).
PART_REST = {"HRP": (0, 3, 0), "Torso": (0, 3, 0), "Head": (0, 4.5, 0), "Right Arm": (1.5, 3, 0), "Left Arm": (-1.5, 3, 0), "Right Leg": (0.5, 1, 0), "Left Leg": (-0.5, 1, 0)}
PART_BONE = {"Torso": "Lowertorso", "Head": "Head", "Right Arm": "Upperarm.R", "Left Arm": "Upperarm.L", "Right Leg": "Upperleg.R", "Left Leg": "Upperleg.L"}


def cf(x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22):
    return Matrix(((r00, r01, r02, x), (r10, r11, r12, y), (r20, r21, r22, z), (0, 0, 0, 1)))


R6 = {  # joint: (part0, part1, C0, C1) — standard R6 values
    "RootJoint": ("HRP", "Torso", cf(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), cf(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)),
    "Neck": ("Torso", "Head", cf(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), cf(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)),
    "Right Shoulder": ("Torso", "Right Arm", cf(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), cf(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)),
    "Left Shoulder": ("Torso", "Left Arm", cf(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), cf(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)),
    "Right Hip": ("Torso", "Right Leg", cf(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), cf(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)),
    "Left Hip": ("Torso", "Left Leg", cf(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), cf(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)),
}


def part_world():
    """Roblox-space 4x4 of every R6 part at the current frame."""
    arm = rig()
    out = {"HRP": Matrix.Translation(PART_REST["HRP"])}
    for part, bone in PART_BONE.items():
        pb = arm.pose.bones[bone]
        D = pb.matrix @ pb.bone.matrix_local.inverted()  # armature-space delta (Blender)
        # Roblox world = A * D * A^-1 * T(rest) (part axes = Roblox axes at rest)
        out[part] = A @ D @ AI @ Matrix.Translation(PART_REST[part])
    return out


def joint_poses():
    W = part_world()
    res = {}
    for j, (p0, p1, C0, C1) in R6.items():
        rel = W[p0].inverted() @ W[p1]
        rot0 = C0.to_3x3().to_4x4()
        P = Matrix.Translation(-C0.to_translation()) @ rel @ C1 @ rot0.inverted()
        res[j] = P
    return res


def pack(P):
    t = P.to_translation(); q = P.to_quaternion().normalized()
    if q.w < 0:
        q = -q
    return [round(t.x, 4), round(t.y, 4), round(t.z, 4), round(q.x, 4), round(q.y, 4), round(q.z, 4), round(q.w, 4)]


def check_rest():
    arm = rig()
    keep = arm.animation_data.action if arm.animation_data else None
    if arm.animation_data:
        arm.animation_data.action = None
    rest()
    bpy.context.view_layer.update()
    bad = {}
    for j, P in joint_poses().items():
        err = max(abs(P[r][c] - (1 if r == c else 0)) for r in range(4) for c in range(4))
        if err > 1e-3:
            bad[j] = round(err, 4)
    if keep and arm.animation_data:
        arm.animation_data.action = keep
    return bad


def export(names, path="C:/Users/Abdellatif/Documents/RobloxGitProjects/projectDoom/art/anim_export.json", merge=True):
    arm = rig()
    sc = bpy.context.scene
    import os
    data = json.load(open(path)) if merge and os.path.exists(path) else {}
    for name in names:
        act = bpy.data.actions[name]
        arm.animation_data.action = act
        n = int(act.get("len", act.frame_range[1]))
        step = FPS // int(act.get("fps", FPS))  # slow clips (idles, hovers) are baked at a lower rate
        assert n % step == 0, name + ": length must be a multiple of the bake step"
        frames = {j: [] for j in R6}
        for f in range(0, n + (0 if act.get("loop", True) else 1), step):
            sc.frame_set(f)
            for j, P in joint_poses().items():
                frames[j].extend(pack(P))
        data[name] = {"fps": FPS // step, "n": n // step if act.get("loop", True) else n // step + 1, "loop": bool(act.get("loop", True)), "j": frames}
        if "stride" in act:
            data[name]["meta"] = {"stride": round(float(act["stride"]), 3)}
    with open(path, "w") as fh:
        json.dump(data, fh, separators=(",", ":"))
    return {k: v["n"] for k, v in data.items()}


def mirror_pose(p):
    """Left/right mirror of a key() pose dict (angles: rx same, ry and rz negated; x offset negated)."""
    out = {}
    swap = {"RArm": "LArm", "LArm": "RArm", "RLeg": "LLeg", "LLeg": "RLeg"}
    for k, v in p.items():
        if v[0] == "aim":
            d = v[1]
            nv = ("aim", (-d[0], d[1], d[2]), -(v[2] if len(v) > 2 else 0))
        elif k == "Root":
            nv = (v[0], -v[1], -v[2]) + ((-v[3], v[4], v[5]) if len(v) >= 6 else ())
        else:
            nv = (v[0], -v[1], -v[2])
        out[swap.get(k, k)] = nv
    return out


def clip(name, n, keys, loop=True, stride=None, interp=None, fps=None):
    """keys: list of (frame, pose[, only]) ; loops get their frame-0 pose repeated at frame n + a cycles modifier."""
    act = new_clip(name, n, loop)
    if stride:
        act["stride"] = stride
    if fps:
        act["fps"] = fps
    for k in keys:
        key(k[0], k[1], interp, only=(len(k) > 2 and k[2]))
    if loop:  # key 0 must be a full pose: repeated at n, every bone then cycles with period n
        assert keys[0][0] == 0 and not (len(keys[0]) > 2 and keys[0][2]), "loops start with a full key at frame 0"
        key(n, keys[0][1], interp)
        cycle_fix(act)
    return act
