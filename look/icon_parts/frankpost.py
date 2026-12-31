def draw(i):                                             # a letter struck by lightning
    i.paper(); i.out(i.box, 12, 34, 72, 48, 6); i.line([(14, 38), (48, 63), (82, 38)], 0, 3.8)
    z = [(54, 9), (34, 41), (47, 41), (41, 66), (64, 32), (51, 32), (62, 9)]
    i.poly(z, 1, 9); i.poly(z, 0)
