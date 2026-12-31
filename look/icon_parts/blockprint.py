def draw(i):                                             # a cut block and the knife
    i.paper(); i.out(i.box, 13, 28, 54, 54, 4); i.box(20, 35, 40, 40, 2, 0)
    for a in (0, 60, 120, 180, 240, 300): i.turned(a, 40, 55, lambda: i.el(0, -10.5, 3.6, 7))
    i.el(40, 55, 2.6)
    def knife(): i.poly([(-6, -26), (6, -26), (6, 8), (0, 24), (-6, 8)], 1, 9); i.out(i.box, -6, -27, 12, 26, 5); i.poly([(-4, 0), (4, 0), (0, 22)], 0)
    i.turned(45, 68, 28, knife)
