import math
def draw(i):                                             # a round loaf with a leaf cut into it
    i.el(48, 52, 36, 30); i.box(12, 52, 72, 24, 12)
    i.line([(48, 30), (48, 70)], 0, 4)
    for k in (-1, 1):
        for y in (40, 51, 62): i.line([(48, y + 5), (48 + k * 15, y - 5)], 0, 4)
