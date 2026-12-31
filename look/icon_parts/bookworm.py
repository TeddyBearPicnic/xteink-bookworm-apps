"""The bookworm looks up from its book: round, a book's height, two dots for eyes."""
def draw(i):
    i.paper()
    c = i.c
    # the body goes round behind the book: three rings, back to front
    for x, y, r in ((79, 60, 9.5), (68, 52, 12.5)): i.out(i.el, x, y, r)
    for k, (a, b) in ((-1, (30, 14)), (1, (53, 12))): i.path([(a + 4, 27), (a + 3, 20, a, 17, a - 3 * k, b)], 0, 3.4); i.el(a - 3 * k, b, 3.6, v=0)
    i.out(i.el, 43, 46, 25)
    i.el(35, 45, 3.6, 4.6, 0); i.el(53, 45, 3.6, 4.6, 0); i.el(36.2, 43.2, 1.3); i.el(54.2, 43.2, 1.3)
    i.path([(38, 53), (41, 57.5, 47, 57.5, 50, 53)], 0, 3.2)
    for k in (-1, 1): i.out(i.poly, [(46, 67), (46 + k * 17, 62), (46 + k * 35, 67), (46 + k * 35, 86), (46 + k * 17, 81), (46, 86)])
    for k in (-1, 1): i.line([(46 + k * 9, 71.5), (46 + k * 18, 69), (46 + k * 27, 71.5)], 0, 2.6)
