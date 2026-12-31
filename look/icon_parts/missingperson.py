def draw(i):                                             # a portrait under a magnifying glass
    i.paper(); i.out(i.box, 14, 12, 52, 68, 4); i.el(38, 33, 9.5, v=0); i.path([(22, 62), (22, 42, 54, 42, 54, 62)], 0, None)
    i.el(62, 60, 20); i.line([(75, 73), (85, 84)], 0, 9); i.out(i.el, 62, 60, 16.5, lw=5); i.text('?', 62, 60, 23)
