def draw(i):                                             # a ball, the light on it, and its shadow
    i.paper(); i.el(62, 80, 26, 5.5, 0); i.out(i.el, 54, 53, 26)
    c = i.c; c.save(); c.new_path(); c.arc(54, 53, 24, 0, 6.2832); c.clip()
    for k in range(5): i.line([(40 + k * 7, 84 - k), (86, 40 + k * 8)], 0, 2.8)
    c.restore(); i.el(18, 19, 7.5, v=0)
    for a, b in ((31, 21), (28, 29), (20, 32), (31, 12)): i.line([(18 + (a - 18) * .75, 19 + (b - 19) * .75), (a, b)], 0, 3)
