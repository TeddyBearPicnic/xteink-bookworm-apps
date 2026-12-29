def draw(i):                                             # a corked bottle with a note, on two waves
    i.turned(50, 36, 28, lambda: (i.box(-12, -10, 24, 40, 7), i.poly([(-12, -4), (-5, -17), (5, -17), (12, -4)]), i.box(-5, -24, 10, 10, 1), i.box(-4, -32, 8, 6, 1), i.box(-7, 0, 14, 20, 1, 0)))
    for y, lw in ((68, 5), (82, 5)):
        p = [(6 + k * 12, y + (0 if k % 2 else 7)) for k in range(8)]
        i.line(p, 0, 13); i.line(p, 1, lw)
