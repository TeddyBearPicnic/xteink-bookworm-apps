def draw(i):                                             # a little house of books on a post
    i.poly([(48, 10), (84, 36), (12, 36)]); i.box(19, 39, 58, 32, 3); i.box(43, 71, 10, 15); i.box(30, 82, 36, 5, 2)
    i.box(24, 44, 48, 22, 2, 0)
    for x, h in ((28, 17), (36, 14), (43, 18)): i.box(x, 65 - h, 6, h)
    i.turned(-16, 62, 65, lambda: i.box(-3, -17, 6, 17))
