# Spider-Man prone wall crawl (exec after r6lib.py + clips_loco.py). The body lies flat against the wall (the game turns
# the HumanoidRootPart so the chest faces the wall and the head points along the walk), limbs spread lizard-style in the
# wall plane: arms reaching up and out, legs down and out, head lifted to look where he goes. In game the limbs are then
# aimed at planted points on the wall (IK); these clips give the rest spread, the breathing and the body sway.


def wall():
    spread = lambda b, sway=0, look=0: P((0, 0, sway, 0, 0, 0), (54 + b, 0, look), (0, 0, 132 + b), (0, 0, -132 - b), (0, 0, 26), (0, 0, -26), comp=False)
    clip("WallIdle", 60, fps=10, keys=[(0, spread(0)), (30, spread(3))])
    # moving: the body yaws side to side in the wall plane with the diagonal gait (one sway per step pair), head steady
    clip("WallCrawl", 24, keys=[(0, spread(0, 7, -5)), (6, spread(2, 0, 0)), (12, spread(0, -7, 5)), (18, spread(2, 0, 0))])


def build_all_wall():
    wall()
    return ["WallIdle", "WallCrawl"]
