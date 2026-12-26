def draw(i):                                             # a flower of eight petals in a ring
    i.el(48, 48, 36, v=1, lw=4)
    for k in range(8): i.turned(k * 45, 48, 48, lambda: (i.el(0, -21, 6.6, 11.5), i.el(0, -21, 2.4, 6, 0)))
    i.el(48, 48, 7, v=0); i.el(48, 48, 5)
