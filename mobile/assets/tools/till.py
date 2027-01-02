"""The cash desk of Farm Rush: an old brass and wood cash register on a small counter, its keys towards the cashier (-y).
Usage: till.py outdir   (Blender's bpy module)"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import farm_models as F
from farm_models import Model, R, build
import mine_mill_models  # materials: gold

def till():
    m = Model()
    for x in (-.4, .4):
        for y in (-.19, .19): m.board((.07, .07, .84), (x, y, .42), 'old_board')
    for i in range(4): m.board((.82, .022, .17), (0, .2, .18 + i * .18), 'old_board')
    for e in (-1, 1):
        for i in range(4): m.board((.022, .38, .17), (e * .41, 0, .18 + i * .18), 'old_board')
    m.board((.8, .36, .03), (0, 0, .3), 'old_board')
    for i in range(3): m.board((.98, .17, .045), (0, -.175 + i * .175, .865), 'new_board')
    z = .89
    m.board((.5, .4, .13), (0, .02, z + .065), 'old_board', bevel=.012, tone=.8)            # the drawer box
    m.board((.43, .02, .085), (0, -.185, z + .065), 'new_board', tone=.9)                     # drawer front
    m.lathe([(.02, 0), (.014, .015), (.022, .03), (.001, .035)], (0, -.195, z + .065), 'gold', seg=12, rot=(math.pi / 2, 0, 0))
    m.board((.46, .2, .2), (0, .09, z + .23), 'iron_dark', bevel=.03, tone=1.5)              # body
    tilt = .62
    m.board((.44, .24, .05), (0, -.07, z + .185), 'iron_dark', rot=(tilt, 0, 0), bevel=.015, tone=1.5)  # key bed
    for r in range(4):
        for c in range(6):
            x = -.17 + c * .068; u = -.085 + r * .055
            y = -.07 + u * math.cos(tilt) - .03 * math.sin(tilt); h = z + .185 + u * math.sin(tilt) + .03 * math.cos(tilt)
            m.lathe([(.02, 0), (.023, .008), (.02, .016), (.001, .018)], (x, y, h), 'carton_red' if c == 5 else 'milk', seg=10, rot=(tilt, 0, 0))
    m.board((.4, .09, .15), (0, .12, z + .4), 'gold', bevel=.03, tone=.75)                    # the number window
    for s in (-1, 1):
        m.board((.32, .004, .085), (0, .12 + s * .047, z + .4), 'dark', bevel=0)
        for i in range(3): m.board((.06, .004, .06), (-.09 + i * .09, .12 + s * .05, z + .4), 'milk', bevel=0)
    m.board((.48, .23, .02), (0, .09, z + .335), 'gold', bevel=.006, tone=.8)
    F.R.seed(4)
    m.lathe([(.05, 0), (.05, .012), (.012, .014), (.012, .05), (.001, .052)], (-.36, -.12, z), 'gold', seg=14, tone=.9)   # a bell
    for i in range(5): m.board((.13, .06, .006), (.36, -.1 + R.uniform(-.006, .006), z + .004 + i * .006), 'paint_green', rot=(0, 0, 1.4 + R.uniform(-.1, .1)), bevel=0, tone=2.2)
    m.save('till', reach=.4, floor=.4)

if __name__ == '__main__': build(dict(till=till))
