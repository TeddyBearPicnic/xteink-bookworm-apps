def draw(i):                                             # cards that fan out, a ball jumping on the front one
    for a in (-24, -16, -8, 0):
        i.turned(a, 22, 80, lambda: (i.box(-2, -44, 63, 46, 5, 0), i.box(0, -42, 59, 42, 4)))
    i.line([(30, 43), (30, 75)], 0, 3.5)
    i.el(61, 54, 9, v=0); i.line([(40, 71), (75, 71)], 0, 4)
