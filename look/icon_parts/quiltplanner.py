def draw(i):                                             # a star block, sewn with a running stitch
    i.box(13, 13, 70, 70, 4)
    a, b, c, d, m = 21, 34.5, 61.5, 75, 48
    i.box(b, b, 27, 27, 0, 0)
    for p in ([(b, a), (b, b), (m, b)], [(c, a), (c, b), (m, b)], [(b, d), (b, c), (m, c)], [(c, d), (c, c), (m, c)],
              [(a, b), (b, b), (b, m)], [(a, c), (b, c), (b, m)], [(d, b), (c, b), (c, m)], [(d, c), (c, c), (c, m)]): i.poly(p, 0)
    i.poly([(m, 39), (57, m), (m, 57), (39, m)])
