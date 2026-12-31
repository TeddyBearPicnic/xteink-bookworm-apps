def draw(i):                                             # a button and a needle with its thread
    i.paper(); i.out(i.el, 40, 54, 27); i.el(40, 54, 20, v=0, lw=2.8)
    for x in (33, 47):
        for y in (47, 61): i.el(x, y, 3.8, v=0)
    i.line([(33, 47), (47, 61)], 0, 3); i.line([(47, 47), (33, 61)], 0, 3)
    i.line([(84, 14), (56, 84)], 1, 10); i.line([(84, 14), (56, 84)], 0, 5); i.line([(82.6, 17.5), (80.4, 23)], 1, 2)
