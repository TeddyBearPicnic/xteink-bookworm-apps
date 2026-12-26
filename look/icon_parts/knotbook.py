import math
def draw(i):                                             # an overhand knot
    P = [(10, 60), (35, 60), (58, 58), (74, 44), (70, 24), (50, 15), (30, 22), (24, 42), (27, 62), (38, 78), (50, 68), (57, 50), (72, 38), (87, 34)]
    def at(u):
        n = len(P); k = min(int(u), n - 2); t = u - k; q = lambda j: P[max(0, min(n - 1, j))]
        a, b, c, d = q(k - 1), q(k), q(k + 1), q(k + 2)
        return tuple(.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ** 3) for m in (0, 1))
    L = [at(u / 12) for u in range(12 * 13 + 1)]
    i.line(L, 1, 9)
    def nearest(p, lo, hi): return min(range(lo, hi), key=lambda j: math.dist(L[j], p))
    for p, lo, hi in (((26, 60), 84, 108), ((54, 59), 12, 36), ((73, 38), 132, 156)):      # the strand on top, drawn again
        m = nearest(p, lo, hi); s = L[max(0, m - 8):m + 9]; i.line(s, 0, 16); i.line(L[max(0, m - 13):m + 14], 1, 9)
