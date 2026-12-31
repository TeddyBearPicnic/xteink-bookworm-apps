def draw(i):                                             # a mandala, twelve petals
    i.paper(); i.out(i.el, 48, 48, 33); i.el(48, 48, 26, v=0, lw=2.4)
    for a in range(0, 360, 45): i.turned(a, 48, 48, lambda: (i.out(i.el, 0, -16, 4.6, 8.5, lw=3), i.el(0, -29.6, 1.9, v=0)))
    i.el(48, 48, 6, v=0); i.el(48, 48, 2.2)
