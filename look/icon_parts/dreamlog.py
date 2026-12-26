import math
def draw(i):                                             # a moon asleep over an open book
    i.el(42, 38, 27); i.el(55, 30, 23, v=0)
    for x, y, r in ((62, 28, 11), (80, 50, 7)):
        i.poly([(x + math.sin(k * math.pi / 4) * (r if k % 2 == 0 else r * .36), y - math.cos(k * math.pi / 4) * (r if k % 2 == 0 else r * .36)) for k in range(8)])
    i.poly([(48, 72), (34, 66), (14, 70), (14, 84), (34, 80), (48, 86), (62, 80), (82, 84), (82, 70), (62, 66)]); i.line([(48, 73), (48, 86)], 0, 3)
