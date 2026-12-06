# Locomotion / state clips for the R6 rig (exec after r6lib.py). Angles in degrees (see r6lib header):
#   Root (rx, ry, rz, x, y, z): rx<0 leans forward, ry<0 turns right (right shoulder back), rz>0 leans left, y<0 = lower.
#   Limbs (rx, ry, rz): rx>0 swings forward; right limbs rz>0 = out to the side, left limbs rz<0 = out.
#   Head: rx>0 looks up, ry>0 looks left.
# P() takes LEG angles in WORLD terms (relative to the vertical) and removes the torso lean, so the legs stay planted
# when the torso pitches; arms stay relative to the torso (they ride the lean like a real body).
# Cycles share one normalized phase: frame 0 = right foot contact (strafes: lead-foot contact), half cycle = left.


def P(root, head=(0, 0, 0), ra=(0, 0, 0), la=(0, 0, 0), rl=(0, 0, 0), ll=(0, 0, 0), comp=True):
    r = tuple(root) + (0,) * (6 - len(root))
    c = -r[0] if comp else 0
    return {"Root": r, "Head": tuple(head), "RArm": tuple(ra), "LArm": tuple(la),
            "RLeg": (rl[0] + c, rl[1], rl[2]), "LLeg": (ll[0] + c, ll[1], ll[2])}


def cycle_keys(half, n):
    """half: [(frame, pose)] for the first half cycle; the second half = mirrored poses shifted by n/2."""
    out = list(half)
    for f, p in half:
        out.append((f + n // 2, mirror_pose(p)))
    return out


def run_f():
    n = 18
    half = [
        (0, P((-12, -6, 0, 0, -0.18, 0), (4, 6, 0), (-34, 0, 6), (40, 0, -6), (40, 5, 0), (-38, 5, 0))),
        (2, P((-13, -4, 0, 0, -0.34, 0), (5, 4, 0), (-42, 0, 7), (46, 0, -7), (28, 3, 0), (-30, 3, 0))),
        (5, P((-10, 0, 0, 0, 0.12, 0), (3, 0, 0), (-10, 0, 6), (12, 0, -6), (-12, 0, 0), (20, 0, 0))),
    ]
    clip("RunF", n, cycle_keys(half, n), stride=9.6)


def run_b():
    n = 18
    half = [
        (0, P((5, -4, 0, 0, -0.15, 0), (-3, 4, 0), (20, 0, 8), (-16, 0, -8), (-30, 3, 0), (26, 3, 0))),
        (2, P((5, -3, 0, 0, -0.28, 0), (-3, 3, 0), (24, 0, 9), (-20, 0, -9), (-22, 2, 0), (18, 2, 0))),
        (5, P((4, 0, 0, 0, 0.06, 0), (-2, 0, 0), (6, 0, 8), (-4, 0, -8), (10, 0, 0), (-12, 0, 0))),
    ]
    clip("RunB", n, cycle_keys(half, n), stride=8.4)


def run_l():
    # side shuffle to the left: lead (left) leg reaches out, trail leg pushes, body leans and faces a little into the move
    n = 18
    step = [
        (0, P((-6, 10, 8, 0, -0.3, 0), (0, -8, -4), (10, 0, 16), (12, 0, -22), (-4, 0, 12), (4, 0, -26))),
        (2, P((-7, 10, 9, 0, -0.38, 0), (0, -8, -5), (12, 0, 18), (14, 0, -24), (-3, 0, 6), (3, 0, -20))),
        (5, P((-5, 9, 6, 0, 0.1, 0), (0, -7, -3), (8, 0, 12), (10, 0, -16), (2, 0, -6), (-2, 0, -10))),
    ]
    keys = list(step) + [(f + n // 2, p) for f, p in step]  # same lead leg both steps (shuffle)
    clip("RunL", n, keys, stride=8.0)
    keys_r = [(f, mirror_pose(p)) for f, p in keys]
    clip("RunR", n, keys_r, stride=8.0)


def walk_f():
    n = 26
    half = [
        (0, P((-4, -4, 0, 0, -0.12, 0), (1, 4, 0), (-18, 0, 5), (20, 0, -5), (24, 3, 0), (-22, 3, 0))),
        (3, P((-4, -3, 0, 0, -0.2, 0), (1, 3, 0), (-22, 0, 5), (24, 0, -5), (18, 2, 0), (-18, 2, 0))),
        (7, P((-3, 0, 0, 0, 0.05, 0), (0, 0, 0), (-4, 0, 5), (6, 0, -5), (-6, 0, 0), (10, 0, 0))),
    ]
    clip("WalkF", n, cycle_keys(half, n), stride=4.6)


def walk_b():
    n = 26
    half = [
        (0, P((3, -3, 0, 0, -0.1, 0), (-2, 3, 0), (12, 0, 6), (-10, 0, -6), (-20, 2, 0), (18, 2, 0))),
        (3, P((3, -2, 0, 0, -0.16, 0), (-2, 2, 0), (14, 0, 6), (-12, 0, -6), (-15, 2, 0), (13, 2, 0))),
        (7, P((2, 0, 0, 0, 0.04, 0), (-1, 0, 0), (3, 0, 6), (-2, 0, -6), (6, 0, 0), (-8, 0, 0))),
    ]
    clip("WalkB", n, cycle_keys(half, n), stride=4.0)


def walk_l():
    n = 26
    step = [
        (0, P((-3, 6, 4, 0, -0.16, 0), (0, -5, -2), (4, 0, 9), (6, 0, -12), (-2, 0, 8), (2, 0, -18))),
        (3, P((-3, 6, 5, 0, -0.22, 0), (0, -5, -3), (5, 0, 10), (7, 0, -13), (-2, 0, 4), (2, 0, -14))),
        (7, P((-2, 5, 3, 0, 0.04, 0), (0, -4, -2), (3, 0, 7), (4, 0, -9), (1, 0, -3), (-1, 0, -6))),
    ]
    keys = list(step) + [(f + n // 2, p) for f, p in step]
    clip("WalkL", n, keys, stride=4.0)
    clip("WalkR", n, [(f, mirror_pose(p)) for f, p in keys], stride=4.0)


def idles():
    clip("Idle", 72, fps=10, keys=[
        (0, P((0, 0, 0, 0, -0.03, 0), (0, 0, 0), (2, 0, 4), (2, 0, -4), (0, 0, 3), (0, 0, -3))),
        (36, P((1.5, 0, 0.6, 0, 0.02, 0), (1.5, 2, 0), (2, 0, 6), (2, 0, -6), (0, 0, 3), (0, 0, -3))),
    ])
    clip("DoomIdle", 90, fps=10, keys=[
        (0, P((2, 0, 0, 0, -0.12, 0), (-7, 0, 0), (8, 0, 14), (8, 0, -14), (0, 0, 7), (0, 0, -7))),
        (45, P((4, 0, 0, 0, -0.03, 0), (-5, 3, 0), (6, 0, 17), (6, 0, -17), (0, 0, 7), (0, 0, -7))),
    ])
    clip("HulkIdle", 60, fps=10, keys=[
        (0, P((-16, 0, 0, 0, -0.35, -0.15), (14, 0, 0), (16, 0, 18), (16, 0, -18), (0, 0, 10), (0, 0, -10))),
        (30, P((-13, 0, 0, 0, -0.27, -0.15), (16, 0, 0), (12, 0, 22), (12, 0, -22), (0, 0, 10), (0, 0, -10))),
    ])


def air():
    clip("Jump", 9, [
        (0, P((-4, 0, 0, 0, 0, 0), (0, 0, 0), (10, 0, 12), (10, 0, -12), (8, 0, 2), (-6, 0, -2))),
        (3, P((4, 0, 0, 0, 0.1, 0), (6, 0, 0), (28, 0, 30), (20, 0, -34), (38, 0, 3), (-12, 0, -3))),
        (9, P((4, 0, 0, 0, 0, 0), (5, 0, 0), (16, 0, 50), (12, 0, -54), (26, 0, 4), (-14, 0, -4))),
    ], loop=False)
    clip("Fall", 36, fps=10, keys=[
        (0, P((4, 0, 0), (4, 0, 0), (14, 0, 62), (8, 0, -66), (24, 0, 4), (-14, 0, -4))),
        (18, P((3, 0, 0), (6, 0, 0), (8, 0, 70), (14, 0, -60), (14, 0, 4), (-6, 0, -4))),
    ])
    clip("Land", 14, [
        (0, P((-6, 0, 0, 0, -0.1, 0), (0, 0, 0), (10, 0, 40), (10, 0, -40), (10, 0, 6), (-8, 0, -6))),
        (2, P((-15, 0, 0, 0, -0.42, 0), (-6, 0, 0), (24, 0, 30), (24, 0, -30), (20, 0, 16), (-16, 0, -16))),
        (6, P((-6, 0, 0, 0, -0.16, 0), (-2, 0, 0), (8, 0, 12), (8, 0, -12), (6, 0, 6), (-6, 0, -6))),
        (14, P((0, 0, 0), (0, 0, 0), (2, 0, 4), (2, 0, -4), (0, 0, 3), (0, 0, -3))),
    ], loop=False)


def flight():
    clip("Hover", 48, fps=10, keys=[
        (0, P((2, 0, 0, 0, 0, 0), (-2, 0, 0), (6, 0, 18), (6, 0, -18), (10, 0, 3), (-2, 0, -3), comp=False)),
        (24, P((1, 0, 0, 0, 0.14, 0), (-1, 0, 0), (10, 0, 22), (4, 0, -22), (4, 0, 3), (4, 0, -3), comp=False)),
    ])
    # pitch comes from the code (speed based), clips only hold the limbs
    clip("FlyDoom", 30, fps=10, keys=[
        (0, P((0, 0, 0), (42, 0, 0), (172, 0, 4), (-12, 0, -12), (-6, 0, 2), (-2, 0, -2), comp=False)),
        (15, P((0, 0, 0), (44, 0, 0), (170, 0, 6), (-14, 0, -12), (-2, 0, 2), (-7, 0, -2), comp=False)),
    ])
    clip("FlyIron", 30, fps=10, keys=[
        (0, P((0, 0, 0), (38, 0, 0), (-22, 0, 14), (-22, 0, -14), (-5, 0, 2), (-2, 0, -2), comp=False)),
        (15, P((0, 0, 0), (40, 0, 0), (-25, 0, 13), (-25, 0, -13), (-2, 0, 2), (-6, 0, -2), comp=False)),
    ])


def ground_states():
    clip("Slide", 20, fps=15, keys=[
        (0, P((40, 0, 0, 0, -1.1, 0), (-28, 0, 0), (50, 0, 6), (-30, 0, -22), (68, 0, 2), (38, 0, -6), comp=False)),
        (10, P((41, 0, 1, 0, -1.12, 0), (-28, 2, 0), (52, 0, 6), (-32, 0, -22), (70, 0, 2), (36, 0, -6), comp=False)),
    ])
    n = 36
    half = [
        (0, P((-86, -4, 3, 0, -2.45, 0), (70, 0, 0), (188, 0, 8), (142, 0, -10), (10, 0, 4), (-8, 0, -4), comp=False)),
        (9, P((-86, 0, 0, 0, -2.4, 0), (66, 0, 0), (165, 0, 8), (165, 0, -8), (2, 0, 4), (2, 0, -4), comp=False)),
    ]
    clip("Crawl", n, cycle_keys(half, n), stride=3.0, fps=15)


def build_all_loco():
    run_f(); run_b(); run_l(); walk_f(); walk_b(); walk_l(); idles(); air(); flight(); ground_states()
    return ["RunF", "RunB", "RunL", "RunR", "WalkF", "WalkB", "WalkL", "WalkR", "Idle", "DoomIdle", "HulkIdle", "Jump", "Fall", "Land", "Hover", "FlyDoom", "FlyIron", "Slide", "Crawl"]
