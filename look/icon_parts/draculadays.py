def draw(i):                                             # a bat over the moon
    i.paper(); i.out(i.el, 48, 48, 31)
    b = [(48, 44), (51, 44), (53, 38), (56, 45)]
    r = [(48, 43), (52, 43), (55, 36), (58, 45), (66, 41), (74, 41), (86, 34), (82, 48), (80, 59), (72, 54), (65, 62), (58, 57), (48, 68)]
    i.poly(r + [(96 - x, y) for x, y in reversed(r)], 0); i.poly(r + [(96 - x, y) for x, y in reversed(r)], 1, 2)
    i.poly(r + [(96 - x, y) for x, y in reversed(r)], 0); i.el(44.5, 49, 1.8); i.el(51.5, 49, 1.8)
