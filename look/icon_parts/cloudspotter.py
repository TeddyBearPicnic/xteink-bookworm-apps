import math
def draw(i):                                             # a heap cloud with the sun behind it
    i.el(66, 32, 13)
    for k in range(8):
        a = math.radians(-135 + k * 45)
        i.line([(66 + math.cos(a) * 18, 32 + math.sin(a) * 18), (66 + math.cos(a) * 24, 32 + math.sin(a) * 24)], 1, 4)
    for g, v in ((4, 0), (0, 1)):
        for x, y, r in ((26, 62, 14), (45, 50, 19), (66, 60, 16)): i.el(x, y, r + g, v=v)
        i.box(12 - g, 60 - g, 70 + 2 * g, 17 + 2 * g, 8, v)
    i.box(26, 81, 44, 4, 2)
