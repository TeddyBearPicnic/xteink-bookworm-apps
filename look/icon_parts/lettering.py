def draw(i):                                             # a written letter on its lines
    i.paper(); i.line([(12, 22), (84, 22)], 0, 3); i.line([(12, 78), (84, 78)], 0, 3)
    i.text('a', 48, 50, 76, face='DejaVu Serif', bold=True)
