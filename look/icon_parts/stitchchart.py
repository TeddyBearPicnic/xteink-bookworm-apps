def draw(i):                                             # a heart in cross-stitch squares
    rows = ['.##.##.', '#######', '#######', '.#####.', '..###..', '...#...']
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c == '#': i.box(11 + x * 10.7, 17 + y * 10.7, 9, 9, 1.5)
