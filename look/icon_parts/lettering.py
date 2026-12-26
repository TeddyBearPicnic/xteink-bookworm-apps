import math
def draw(i):                                             # a broad-pen letter a on its lines
    i.line([(12, 24), (84, 24)], 1, 3); i.line([(12, 78), (84, 78)], 1, 3)
    n = (7 * math.cos(math.radians(38)), -7 * math.sin(math.radians(38)))
    def sweep(p):
        for a, b in zip(p, p[1:]): i.poly([(a[0] - n[0], a[1] - n[1]), (a[0] + n[0], a[1] + n[1]), (b[0] + n[0], b[1] + n[1]), (b[0] - n[0], b[1] - n[1])], 1); i.poly([(a[0] - n[0], a[1] - n[1]), (a[0] + n[0], a[1] + n[1]), (b[0] + n[0], b[1] + n[1]), (b[0] - n[0], b[1] - n[1])], 1, 1)
    sweep([(42 + 20 * math.cos(math.radians(t)), 51 - 21 * math.sin(math.radians(t))) for t in range(35, 330, 10)])
    sweep([(64, 30), (64, 70), (72, 73)])
