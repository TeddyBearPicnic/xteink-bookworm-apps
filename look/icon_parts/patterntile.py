def draw(i):                                             # four squares, each with the same leaf; one is lifted out
    for x, y in ((13, 13), (50, 13), (13, 50), (50, 50)):
        i.box(x, y, 33, 33, 4)
        i.turned(45, x + 16.5, y + 16.5, lambda: (i.el(0, 0, 6.5, 13, 0), i.line([(0, 11), (0, -7)], 1, 2.6)))
