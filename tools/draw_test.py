"""Every app with a drawing pad: while the finger moves, the reader gets two pictures' worth of commands instead of the whole
page; the new pens, shapes, undo and redo work and are kept.   python tools/draw_test.py <folder with the built apps> [pictures]"""
import os, sys
D = sys.argv[1]; OUT = sys.argv[2] if len(sys.argv) > 2 else None
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gamekit'))
from uitest import App
LAYERS = r'''
layers_open, layer_most, in_layer = 0, 0, 0
ctx.layers = { create = function(self, w, h)
  assert(w == 480 and h == 800); layers_open = layers_open + 1
  local l = { width = w, height = h, key = 'layer' }
  function l:draw(fn)
    local save, r, t, c, k = commands, rec, drawn, rects, circles
    commands, rec, drawn, rects, circles = 0, {}, {}, {}, {}
    fn(gg); layer_most = math.max(layer_most, commands); layer_rec = rec
    commands, rec, drawn, rects, circles = save, r, t, c, k
  end
  function l:release() layers_open = layers_open - 1 end
  return l
end }
'''
def go(a, *ts):
    def f(g, T):
        for t in ts:
            if t.startswith('"'): g.type(t[1:])
            else: T(t)
    return f
APPS = {
    'bookplate': go('', 'Make a bookplate', 'Picture', 'Draw my own'), 'fieldnotes': go('', '+ New', 'Bird'), 'guestbook': go('', 'Sign the book'),
    'lightstudy': go('', 'Draw it'), 'mendingbasket': go('', '"Boots', 'Put', 'Shoe', 'Sketch it'), 'museumnotes': go('', '"Museum', 'Start a visit', 'Something stopped'),
    'perspective': go('', '+ A new', 'One point', 'Draw'), 'storymap': go('', '"The marsh', '+ New map'), 'flipbook': go('', '"Snail', '+ New'),
    'mandala': go('', 'Draw a'), 'patterntile': go('', 'Draw the first'), 'blockprint': go('', '+ A new', 'Square'),
    'lettering': go('', 'Round', 'ABC'), 'comicmaker': go('', '"Moth', '+ Comic')}
OWN = {'blockprint', 'lettering'}
bad = 0
for a, nav in APPS.items():
    import render
    g = App(f'{D}/{a}', before=(lambda g: (render.before(g), g.L.execute(LAYERS))) if OUT else (lambda g: (g.L.execute('rec = {}'), g.L.execute(LAYERS))))
    G = g.L.globals()
    T = lambda s: g.tap_label(s if s in g.texts() else next(x for x in g.texts() if x.startswith(s)))
    try:
        nav(g, T)
        if a in ('lettering',): g.draw(); g.tap(60, 170)
        if a == 'comicmaker': g.tap(100, 200)
        g.check()
        ev = g.L.eval("function(ph, x, y) fake_ms = fake_ms + 25; asked_draw = false; local r = on_input(ctx, { type = 'pointer', phase = ph, x = x, y = y }); return r end")
        g.L.execute('ctx.invalidate = function() asked_draw = true end')
        y = 240 if a != 'lettering' else 200
        ev('down', 150, y); full = 0; most = 0; asked = 0
        for i in range(1, 30):
            ev('move', 150 + i * 5, y + (i * 13) % 60); asked += bool(G.asked_draw)
            n = g.commands(); most = max(most, n)
            assert n <= 40, ('not quick', n)
        if OUT:
            c = render._calls(g); i = next(k for k, v in enumerate(c) if v[0] == 'image')
            lay = [[v[k] for k in range(1, int(v['n']) + 1)] for v in G.layer_rec.values()]
            render.paint(lay + c[i + 1:]).save(f'{OUT}/{a}_live.png')
        ev('up', 300, y); full = g.commands(); g.check(); assert full < 950, full
        assert 3 <= asked <= 10, asked                                    # 750 ms of drawing: a screen now and then, the finger's points in between
        if OUT: render.shot(g, f'{OUT}/{a}.png')
        if a not in OWN:
            n = lambda: len(g.api.pad().strokes) if g.api.pad else None
            T('Tools'); t = g.check()
            for s in ('Marker', 'Straight line', 'Box', 'Circle', 'Close'): assert s in t, (s, t)
            if OUT: render.shot(g, f'{OUT}/{a}_menu.png')
            T('Circle'); g.stroke([(200, 200), (230, 220), (280, 270)]); g.check()
            T('Circle'); T('Straight'); g.stroke([(120, 200), (230, 220), (200, 330)]); T('Line'); T('Box'); g.stroke([(260, 120), (300, 130), (330, 170)]); T('Box'); T('Freehand')
            T('Tools'); 
            if 'Shade' in g.texts():
                T('Shade'); g.stroke([(100, 300), (200, 310), (330, 300)]); g.check(); T('Shade'); T('White'); g.stroke([(150, 280), (200, 330)]); g.check()
            else: T('Marker'); g.stroke([(100, 300), (200, 310), (330, 300)])
            g.check()
            if n(): k = n(); T('Undo'); assert n() == k - 1; T('Undo'); assert n() == k - 2; (T('Redo') if 'Redo' in g.texts() else (T('White' if 'White' in g.texts() else 'Marker'), T('Redo'))); assert n() == k - 1, (n(), k)
            if OUT: render.shot(g, f'{OUT}/{a}_new.png')
        G.on_leave(G.ctx); assert G.layers_open == 0, G.layers_open
        print('ok  ', a, 'moving', most, 'commands, whole page', full, 'page picture', G.layer_most)
    except Exception as e:
        bad += 1; print('FAIL', a, type(e).__name__, str(e)[:500])
sys.exit(bad)
