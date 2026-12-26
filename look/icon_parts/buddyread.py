def draw(i):                                             # two books under one speech, joined by a sealed letter
    i.box(12, 16, 32, 44, 5); i.box(52, 16, 32, 44, 5)
    i.box(19, 16, 3, 44, 0, 0); i.box(74, 16, 3, 44, 0, 0)
    i.box(23, 46, 50, 36, 6, 0); i.box(27, 50, 42, 28, 4); i.line([(28, 53), (48, 67), (68, 53)], 0, 3.5); i.el(48, 67, 6.5, v=0)
