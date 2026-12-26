def draw(i):                                             # three word tiles, stuck on not quite straight
    def tile(a, x, y, w, t, px):
        i.turned(a, x, y, lambda: (i.box(-w / 2, -11.5, w, 23, 3.5), i.text(t, 0, 0, px)))
    tile(-5, 36, 25, 46, 'the', 17); tile(4, 58, 49, 56, 'moon', 17); tile(-3, 38, 73, 50, 'hums', 16)
