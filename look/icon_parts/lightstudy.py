import math
def draw(i):                                             # a ball, a lamp, the shadow
    i.el(63, 77, 24, 6); i.el(50, 52, 29, v=0); i.el(50, 52, 26)
    c = i.c; c.save(); c.arc(50, 52, 23, 0, 2 * math.pi); c.clip()
    for k in range(7): i.line([(38 + k * 7, 86), (78 + k * 7, 38)], 0, 3.2)
    c.restore()
    i.el(20, 20, 8)
    for a in range(0, 360, 45): i.line([(20 + 11 * math.cos(math.radians(a)), 20 + 11 * math.sin(math.radians(a))), (20 + 15 * math.cos(math.radians(a)), 20 + 15 * math.sin(math.radians(a)))], 1, 3)
