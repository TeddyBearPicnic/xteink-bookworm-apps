"""A reader that does not see the finger while it draws its screen (150 ms), a touch every 12 ms: circles, waves and
loops drawn with a finger must still come out round.   python tools/touch_test.py <folder with the built apps> [picture]"""
import math, os, sys
from lupa import lua55
from PIL import Image, ImageDraw
def notes(path, B, paths):
    L = lua55.LuaRuntime(unpack_returned_tuples=True)
    L.execute(r'''now=0; asked=false; timers={}; store={}; calls={}; writes=0
    local rec
    gg=setmetatable({}, {__index=function(_,k) return function(_, ...) rec[#rec+1]={k,...} end end})
    local mk=function(t) return setmetatable(t,{}) end
    ctx={ invalidate=function() asked=true end, state={}, after=function(_,ms,fn) timers[#timers+1]={now+ms,fn}; return true end,
     clock={millis=function() return now end, now=function() return {hour=9,minute=5} end},
     storage={write=function(_,n,d) store[n]=d; writes=writes+1; now=now+40; return true end, read=function(_,n) return store[n] end},
     fonts={small={},medium={},large={}},
     layers={create=function() local l={cmds={}}; function l:draw(fn) local r=rec; rec=l.cmds; fn(gg); rec=r; now=now+15 end; function l:release() end; return l end} }
    function shot() rec={}; on_draw(ctx,gg); return rec end
    function fire() local t=timers; timers={}; for _,x in ipairs(t) do if x[1]<=now then x[2]() else timers[#timers+1]=x end end end
    ''')
    L.execute(open(path, encoding='utf-8').read()); g = L.globals(); g.on_load(g.ctx)
    shots = 0
    def screen():
        nonlocal shots
        g.fire()
        if g.asked: g.asked = False; g.now += B; g.shot(); shots += 1
    ev = L.eval("function(ph,x,y) on_input(ctx,{type='pointer',phase=ph,x=x,y=y,time_ms=now}) end")
    g.shot(); g.now += 1000; screen()
    seen = 0
    for f, ms in paths:
        t0 = g.now; x, y = f(0); ev('down', x, y); screen()
        while g.now - t0 < ms:
            g.now += 12; x, y = f(min(1, (g.now - t0) / ms)); ev('move', x, y); seen += 1; screen()
        ev('up', x, y); screen(); g.now += 250; screen()
    for _ in range(300): g.now += 12; screen()
    g.shot()
    pts = [ [tuple(map(int, p.split(','))) for p in l.split(' ', 1)[1].split(' ')] for l in g.store['page1.txt'].split('\n') if l]
    im = Image.new('L', (480, 700), 255); d = ImageDraw.Draw(im)
    for p in pts: d.line([(x, y - 90) for x, y in p], fill=0, width=3)
    return im, seen, shots, g.writes, pts

def pad(path, B, paths, nav, x0=0, y0=0):
    """the same finger on an app with the shared drawing pad"""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gamekit'))
    from uitest import App
    g = App(path); L = g.L; G = L.globals(); nav(g)
    L.execute('''asked=false; timers={}; ctx.invalidate=function() asked=true end; screens_quick=0
    ctx.after=function(_,ms,fn) timers[#timers+1]={fake_ms+ms,fn}; return true end
    ctx.layers={create=function() local l={}; function l:draw(fn) fn(gg); fake_ms=fake_ms+15 end; function l:release() end; return l end}
    function fire() local t=timers; timers={}; for _,x in ipairs(t) do if x[1]<=fake_ms then x[2]() else timers[#timers+1]=x end end end''')
    ev = L.eval("function(ph,x,y) on_input(ctx,{type='pointer',phase=ph,x=x,y=y,time_ms=fake_ms,gesture='swipe_left'}) end"); shots = 0
    def screen():
        nonlocal shots
        G.fire()
        if G.asked: G.asked = False; G.fake_ms += B; G.on_draw(G.ctx, G.gg); shots += 1
    G.on_draw(G.ctx, G.gg)
    for f, ms in paths:
        t0 = G.fake_ms; x, y = f(0); ev('down', x, y); screen()
        while G.fake_ms - t0 < ms: G.fake_ms += 12; x, y = f(min(1, (G.fake_ms - t0) / ms)); ev('move', x, y); screen()
        ev('up', x, y); screen(); G.fake_ms += 250; screen()
    for _ in range(300): G.fake_ms += 12; screen()
    p = g.api.pad(); return [[(s[i], s[i + 1]) for i in range(1, len(s), 2)] for s in p.strokes.values()], shots
def circle(cx, cy, r): return lambda t: (int(cx + r * math.cos(6.283 * t)), int(cy + r * math.sin(6.283 * t)))
def off(pts, cx, cy, r):
    """how far the drawn line is from the circle at its worst, along the whole line"""
    w = 0
    for a, b in zip(pts, pts[1:]):
        for k in range(5): w = max(w, abs(math.hypot(a[0] + (b[0] - a[0]) * k / 4 - cx, a[1] + (b[1] - a[1]) * k / 4 - cy) - r))
    return w
if __name__ == '__main__':
    D = sys.argv[1]; C = [(130, 250, 80), (330, 250, 100), (240, 420, 40)]; P = [(circle(*c), 900) for c in C]
    im, seen, shots, writes, lines = notes(f'{D}/notes/index.lua', 150, P)
    if len(sys.argv) > 2: im.save(sys.argv[2])
    worst = max(off(l, *c) for l, c in zip(lines, C)); print('notes: off by', round(worst, 1), 'px;', shots, 'screens;', writes, 'write'); assert worst < 8 and writes == 1 and len(lines) == 3, (worst, writes)
    # a letter M keeps its points
    M = [(100, 400), (130, 250), (180, 350), (230, 250), (260, 400)]
    def m(t): k = min(3, int(t * 4)); u = t * 4 - k; return tuple(int(M[k][i] + (M[k + 1][i] - M[k][i]) * u) for i in (0, 1))
    _, _, _, _, l = notes(f'{D}/notes/index.lua', 20, [(m, 1600)]); far = max(min(math.hypot(x - a, y - b) for x, y in l[0]) for a, b in M[:4]); assert far < 9, far
    T = lambda g, s: g.tap_label(s if s in g.texts() else next(x for x in g.texts() if x.startswith(s)))
    lines, shots = pad(f'{D}/guestbook', 150, P, lambda g: T(g, 'Sign the book'))
    worst = max(off(l, cx - 20, cy - 74, r) for l, (cx, cy, r) in zip(lines, C)); print('guestbook: off by', round(worst, 1), 'px;', shots, 'screens'); assert worst < 8 and len(lines) == 3, worst
